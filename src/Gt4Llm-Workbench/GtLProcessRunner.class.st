"
I run external commands in three ways: short (blocking; only for commands that end at once: GtExternalProcessBuilder>>output freezes the whole VM until the child closes its pipes), long (detached with an exit-code file, polled) and detached spawn (servers, VMs, terminals: reparented to launchd, answering the process identity). I check identities (pid + start time) and terminate process trees.
"
Class {
	#name : 'GtLProcessRunner',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'querying' }
GtLProcessRunner class >> queryToolNames [
	"The OS tools this runner asks about processes; their command lines name the files they ask about."

	^ #('lsof' 'ps')
]

{ #category : 'querying' }
GtLProcessRunner >> argumentLine: anArgumentLine namesRelatively: anImageFile [
	^ anArgumentLine substrings
		anySatisfy: [ :each | 
			(each beginsWith: '/') not
				and: [ each = anImageFile basename or: [ each endsWith: '/' , anImageFile basename ] ] ]
]

{ #category : 'private' }
GtLProcessRunner >> builderFor: aCommand [
	| aBuilder |
	aBuilder := GtExternalProcessBuilder new
			command: aCommand executable;
			args: aCommand arguments;
			yourself.
	aCommand workingDirectory
		ifNotNil: [ :aDirectory | aBuilder workingDirectory: aDirectory fullName ].
	aCommand removedVariables do: [ :each | aBuilder removeEnv: each ].
	aCommand environment
		keysAndValuesDo: [ :aKey :aValue | aBuilder env: aKey value: aValue ].
	^ aBuilder
]

{ #category : 'processes' }
GtLProcessRunner >> descendantsOf: aPid [
	"All processes below aPid, children before grandchildren, from one ps listing."

	^ self descendantsOf: aPid in: self processListing
]

{ #category : 'processes' }
GtLProcessRunner >> descendantsOf: aPid in: aListing [
	"All processes below aPid, children before grandchildren."

	| theChildren theDescendants aQueue |
	theChildren := Dictionary new.
	aListing
		keysAndValuesDo: [ :aChild :anEntry | (theChildren at: anEntry key ifAbsentPut: [ OrderedCollection new ]) add: aChild ].
	theDescendants := OrderedCollection new.
	aQueue := OrderedCollection with: aPid.
	[ aQueue isEmpty ]
		whileFalse: [ (theChildren at: aQueue removeFirst ifAbsent: [ #() ]) asSortedCollection
				do: [ :aChild | 
					theDescendants add: aChild.
					aQueue add: aChild ] ].
	^ theDescendants
]

{ #category : 'files' }
GtLProcessRunner >> freeBytesAt: aDirectory [
	| anExistingDirectory aResult |
	anExistingDirectory := aDirectory.
	[ anExistingDirectory exists ]
		whileFalse: [ anExistingDirectory := anExistingDirectory parent ].
	aResult := self
			runShort: (GtLCommand
					executable: '/bin/df'
					arguments: {'-k'.
							anExistingDirectory fullName}).
	^ (aResult output lines last substrings at: 4) asNumber * 1024
]

{ #category : 'processes' }
GtLProcessRunner >> identityOf: aPid [
	| aResult |
	aPid isInteger ifFalse: [ ^ nil ].
	aResult := self
			runShort: (GtLCommand
					executable: '/bin/ps'
					arguments: {'-o'.
							'lstart='.
							'-p'.
							aPid printString}).
	^ (aResult isSuccess and: [ aResult output trimBoth notEmpty ])
		ifTrue: [ GtLProcessIdentity pid: aPid startTime: aResult output trimBoth ]
		ifFalse: [ nil ]
]

{ #category : 'processes' }
GtLProcessRunner >> imageProcessesNaming: anImageFile [
	"An image runs from this installation when a process has its .image or .changes open, or names its .image by the absolute path, or runs in its folder and names the image relatively, as a GT started by hand does (./GlamorousToolkit.app/…/GlamorousToolkit-cli GlamorousToolkit.image). Our own queries name it too and are left out. Blocking OS queries (lsof, ps): only in an operation's fresh precondition or in the monitor."

	| thePids aFolder |
	anImageFile ifNil: [ ^ #() ].
	thePids := Set new.
	thePids
		addAll: (self
				pidsHolding: {anImageFile.
						anImageFile withExtension: 'changes'}).
	self processArguments
		keysAndValuesDo: [ :aPid :anArgumentLine | 
			((thePids includes: aPid) not
				and: [ (self isOwnQuery: anArgumentLine) not
						and: [ (anArgumentLine includesSubstring: anImageFile fullName)
								or: [ (self argumentLine: anArgumentLine namesRelatively: anImageFile)
										and: [ (self workingDirectoryOf: aPid)
												= (aFolder ifNil: [ aFolder := (self realPathOf: anImageFile parent) fullName ]) ] ] ] ])
				ifTrue: [ thePids add: aPid ] ].
	^ (thePids asSortedCollection asArray
		collect: [ :each | self identityOf: each ]) reject: [ :each | each isNil ]
]

{ #category : 'querying' }
GtLProcessRunner >> isOwnQuery: anArgumentLine [
	"lsof forks a child with its own command line, and the next ps listing may still see it: a query that names the image is no image."

	| theWords |
	theWords := anArgumentLine substrings.
	theWords ifEmpty: [ ^ false ].
	^ self class queryToolNames includes: (theWords first substrings: '/') last
]

{ #category : 'processes' }
GtLProcessRunner >> osStateOf: anIdentity [
	| aResult |
	aResult := self
			runShort: (GtLCommand
					executable: '/bin/ps'
					arguments: {'-o'.
							'stat=,%cpu='.
							'-p'.
							anIdentity pid printString}).
	^ aResult isSuccess
		ifTrue: [ GtLImageOsState fromPsLine: aResult output ]
		ifFalse: [ nil ]
]

{ #category : 'querying' }
GtLProcessRunner >> pidsHolding: theFiles [
	"The processes that have one of theFiles open (lsof -t; it exits 1 when none has)."

	| theExisting aResult |
	theExisting := theFiles select: [ :each | each exists ].
	theExisting ifEmpty: [ ^ #() ].
	aResult := self
			runShort: (GtLCommand
					executable: '/usr/sbin/lsof'
					arguments: #('-t' '--') , (theExisting collect: [ :each | each fullName ]) asArray).
	^ (aResult output lines collect: [ :each | each trimBoth ])
		select: [ :each | each notEmpty and: [ each isAllDigits ] ]
		thenCollect: [ :each | each asNumber ]
]

{ #category : 'querying' }
GtLProcessRunner >> processArguments [
	"pid -> argument line of every process, from one ps listing."

	| aResult theArguments |
	aResult := self
			runShort: (GtLCommand executable: '/bin/ps' arguments: #('-A' '-ww' '-o' 'pid=,args=')).
	theArguments := Dictionary new.
	aResult output lines
		do: [ :each | 
			| aLine aSpace |
			aLine := each trimBoth.
			aSpace := aLine indexOf: Character space.
			(aSpace > 1 and: [ (aLine first: aSpace - 1) isAllDigits ])
				ifTrue: [ theArguments
						at: (aLine first: aSpace - 1) asNumber
						put: (aLine allButFirst: aSpace) trimBoth ] ].
	^ theArguments
]

{ #category : 'processes' }
GtLProcessRunner >> processListing [
	"pid -> (ppid -> start time) of every process, from one ps listing; the start time reads as identityOf: reads it."

	| aResult theProcesses |
	aResult := self
			runShort: (GtLCommand executable: '/bin/ps' arguments: #('-A' '-o' 'pid=,ppid=,lstart=')).
	theProcesses := Dictionary new.
	aResult output lines
		do: [ :each | 
			| aStream aPid aParent |
			aStream := each trimBoth readStream.
			aPid := (aStream upTo: Character space) asNumber.
			aStream skipSeparators.
			aParent := (aStream upTo: Character space) asNumber.
			(aPid isInteger and: [ aParent isInteger ])
				ifTrue: [ theProcesses at: aPid put: aParent -> aStream upToEnd trimBoth ] ].
	^ theProcesses
]

{ #category : 'files' }
GtLProcessRunner >> readPidFile: aFile [
	aFile exists ifFalse: [ ^ nil ].
	^ (aFile contents trimBoth ifEmpty: [ nil ])
		ifNotNil: [ :aString | aString asNumber ]
]

{ #category : 'files' }
GtLProcessRunner >> realPathOf: aFile [
	"The real target, all links resolved (realpath(3)); the path itself when it cannot be resolved."

	| aResult |
	aResult := self
			runShort: (GtLCommand executable: '/bin/realpath' arguments: {aFile fullName}).
	^ (aResult isSuccess and: [ aResult output trimBoth notEmpty ])
		ifTrue: [ aFile fileSystem referenceTo: aResult output trimBoth ]
		ifFalse: [ aFile ]
]

{ #category : 'running' }
GtLProcessRunner >> runShort: aCommand [
	"Blocks the whole VM until the child closes its pipes: only for commands that end at once."

	| anOutput |
	anOutput := (self builderFor: aCommand) output.
	^ GtLProcessResult
		command: aCommand
		exitCode: anOutput status code
		output: anOutput stdout
		errorOutput: anOutput stderr
]

{ #category : 'files' }
GtLProcessRunner >> sha256Of: aFile [
	^ ((self
		runShort: (GtLCommand
				executable: '/usr/bin/shasum'
				arguments: {'-a'.
						'256'.
						aFile fullName})) output substrings: ' ') first
]

{ #category : 'processes' }
GtLProcessRunner >> signal: aSignalName identity: anIdentity [
	"Only while the pid is still the process we know (pid and start time)."

	(anIdentity isAliveIn: self)
		ifTrue: [ self signal: aSignalName pid: anIdentity pid ]
]

{ #category : 'processes' }
GtLProcessRunner >> signal: aSignalName pid: aPid [
	self
		runShort: (GtLCommand
				executable: '/bin/kill'
				arguments: {'-' , aSignalName.
						aPid printString})
]

{ #category : 'processes' }
GtLProcessRunner >> signal: aSignalName treeOf: anIdentity [
	"The whole tree, deepest first: an installer's own children (git, the build VM) are stopped with it."

	(self descendantsOf: anIdentity pid)
		reverseDo: [ :aPid | self signal: aSignalName pid: aPid ].
	self signal: aSignalName pid: anIdentity pid
]

{ #category : 'running' }
GtLProcessRunner >> spawnDetached: aCommand [
	| aResult aPid |
	aCommand logFile ifNotNil: [ :aFile | aFile parent ensureCreateDirectory ].
	aResult := self
			runShort: (GtLCommand
					executable: '/bin/sh'
					arguments: {'-c'.
							aCommand detachedShellString}).
	aPid := aResult output trimBoth asNumber.
	(aResult isSuccess and: [ aPid isInteger ])
		ifFalse: [ self
				error: 'could not start ' , aCommand commandString , ': ' , aResult errorOutput ].
	^ (self identityOf: aPid)
		ifNil: [ GtLProcessIdentity pid: aPid startTime: nil ]
]

{ #category : 'running' }
GtLProcessRunner >> startLong: aCommand exitCodeFile: anExitFile [
	| aWrapped |
	anExitFile ensureDelete.
	aWrapped := GtLCommand
			executable: '/bin/sh'
			arguments: {'-c'.
					aCommand commandString , '; echo $? > '
						, (GtLCommand shellQuoted: anExitFile fullName)}.
	aWrapped
		workingDirectory: aCommand workingDirectory;
		environment: aCommand environment;
		logFile: aCommand logFile.
	^ self spawnDetached: aWrapped
]

{ #category : 'processes' }
GtLProcessRunner >> terminate: anIdentity waiter: aWaiter timeout: aDuration [
	"The tree is snapshotted first, TERM goes to all of it, the wait is for all of it, and the survivors are KILLed by identity: a grandchild that ignores TERM outlives its parent."

	| theTree |
	theTree := self treeOf: anIdentity.
	theTree ifEmpty: [ ^ #notAlive ].
	theTree reverseDo: [ :each | self signal: 'TERM' identity: each ].
	(aWaiter
		waitUntil: [ theTree noneSatisfy: [ :each | each isAliveIn: self ] ]
		timeout: aDuration) ifTrue: [ ^ #terminated ].
	theTree reverseDo: [ :each | self signal: 'KILL' identity: each ].
	^ #killed
]

{ #category : 'processes' }
GtLProcessRunner >> treeOf: anIdentity [
	"The live identities of a process tree, root first, from one listing of pid, ppid and start time: each member is named by the start time it had when its parent was listed, so a pid the OS gave again meanwhile is never taken for it. Taken before any signal: once the root is gone its children belong to launchd and a new listing no longer finds them."

	| theListing theTree |
	(anIdentity isAliveIn: self) ifFalse: [ ^ #() ].
	theListing := self processListing.
	theTree := OrderedCollection with: anIdentity.
	(self descendantsOf: anIdentity pid in: theListing)
		do: [ :each | 
			theTree
				add: (GtLProcessIdentity pid: each startTime: (theListing at: each) value) ].
	^ theTree
]

{ #category : 'querying' }
GtLProcessRunner >> workingDirectoryOf: aPid [
	"The cwd of a process as a real path (lsof -a -p <pid> -d cwd -Fn), nil when unknown."

	| aResult |
	aResult := self
			runShort: (GtLCommand
					executable: '/usr/sbin/lsof'
					arguments: {'-a'.
							'-p'.
							aPid printString.
							'-d'.
							'cwd'.
							'-Fn'}).
	^ (aResult output lines
		detect: [ :each | each beginsWith: 'n' ]
		ifNone: [ nil ]) ifNotNil: [ :aLine | aLine allButFirst ]
]
