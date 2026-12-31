"
I am the processes service of a host: I run commands, and start, identify, list and signal processes.

A process is known by its identity, its pid and its start time ({{gtClass:GtLProcessIdentity}}), never by its pid alone, since the system gives a pid again to a later process: a signal goes only to a process that still has the identity it was known by. I hold the rules that are the same on every system; the native reads and effects (the basic methods) are my subclasses' ({{gtClass:GtLPosixProcesses}}, {{gtClass:GtLLinuxProcesses}}), and here they refuse with the host's reason.

The rules a caller relies on:
- {{gtMethod:GtLProcessService>>#runShort:}} is for a command that ends at once, {{gtMethod:GtLProcessService>>#runCapturing:timeout:}} for a longer one, {{gtMethod:GtLProcessService>>#spawnDetached:}} and {{gtMethod:GtLProcessService>>#startLong:exitCodeFile:}} for a process that outlives the call;
- every effect goes through the host's gate ({{gtMethod:GtLHost>>#change:do:}}); the one way past it is {{gtMethod:GtLProcessService>>#query:}} (and query:timeout:), which runs a reading tool (ps, lsof, df, du) on a read-only host too, as {{gtMethod:GtLProcessService>>#readingCommandOf:}} makes it;
- {{gtMethod:GtLProcessService>>#terminate:poller:timeout:}} lists the tree first ({{gtMethod:GtLProcessService>>#treeOf:}}), sends TERM to all of it, then stops the survivors so none starts a child ({{gtMethod:GtLProcessService>>#frozenTreeOf:}}) and kills them, so a grandchild that ignores TERM does not outlive its parent;
- {{gtMethod:GtLProcessService>>#imageProcessesNaming:}} counts only GT VMs: a process that only has the image file open, as Spotlight has, is none.

A fake service answers its own process objects ({{gtMethod:GtLProcessService>>#hostProcessOf:name:on:}}, {{gtMethod:GtLProcessService>>#hostProcessWithPid:on:}}), so a fake host fakes no process call itself.
"
Class {
	#name : 'GtLProcessService',
	#superclass : 'GtLHostService',
	#classVars : [
		'Executables',
		'ExecutablesSession'
	],
	#category : 'Gt4Llm-Host-Processes',
	#package : 'Gt4Llm-Host',
	#tag : 'Processes'
}

{ #category : 'accessing' }
GtLProcessService class >> executableNamed: aName usually: aPathString [
	"The path of the program aName, found once per image start through the PATH of a login shell (GtOsSystemInfo>>#findExecutable:): not every system has it at its usual place aPathString (NixOS and its sandboxes do not). Where the search finds none, aPathString, so that the command that needs it says what is missing."

	(Executables notNil and: [ ExecutablesSession == Smalltalk session ])
		ifFalse: [ Executables := Dictionary new.
			ExecutablesSession := Smalltalk session ].
	^ Executables
		at: aName
		ifAbsentPut: [ [ (GtOsSystemInfo current findExecutable: aName) fullName ]
				on: Error
				do: [ :anError | anError return: aPathString ] ]
]

{ #category : 'querying' }
GtLProcessService class >> readingToolNames [
	"The programs that only read, which query: runs on a read-only host too."

	^ #('ps' 'lsof' 'df' 'du')
]

{ #category : 'querying' }
GtLProcessService >> argumentLine: anArgumentLine namesRelatively: anImageFile [
	^ anArgumentLine substrings
		anySatisfy: [ :each | 
			(each beginsWith: '/') not
				and: [ each = anImageFile basename or: [ each endsWith: '/' , anImageFile basename ] ] ]
]

{ #category : 'running' }
GtLProcessService >> basicRun: aCommand [
	"The native run of a command that ends at once; only runShort: and query: send it."

	^ self refused: #runCommand
]

{ #category : 'running' }
GtLProcessService >> basicRunCapturing: aCommand timeout: aDuration [
	^ self refused: #runCommand
]

{ #category : 'running' }
GtLProcessService >> basicSignal: aSignalName pid: aPid [
	^ self refused: #terminateTree
]

{ #category : 'running' }
GtLProcessService >> basicSignal: aSignalName treeOf: anIdentity [
	"The whole tree, deepest first, each member by identity (treeOf:); nothing is signalled when the root is no longer the process anIdentity names."

	(self treeOf: anIdentity)
		reverseDo: [ :each | (each isAliveIn: self) ifTrue: [ self basicSignal: aSignalName pid: each pid ] ]
]

{ #category : 'running' }
GtLProcessService >> basicSpawnDetached: aCommand [
	^ self refused: #spawnDetached
]

{ #category : 'running' }
GtLProcessService >> basicStartLong: aCommand exitCodeFile: anExitFile [
	^ self refused: #spawnDetached
]

{ #category : 'commands' }
GtLProcessService >> commandRemoving: theNames from: aCommand [
	"aCommand as a launcher that can only set variables runs it without theNames."

	^ self refused: #runCommand
]

{ #category : 'processes' }
GtLProcessService >> currentProcessId [
	^ self refused: #identifyProcess
]

{ #category : 'startup script' }
GtLProcessService >> currentProcessIdSource [
	"The expression a startup script evaluates in an agent image for its pid, before any workbench code is loaded there."

	^ self refused: #identifyProcess
]

{ #category : 'processes' }
GtLProcessService >> descendantsOf: aPid in: aListing [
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

{ #category : 'querying' }
GtLProcessService >> executablePathOf: aPid [
	"The path of the program the process runs, as the system tells it (not the first word of its argument line, which a path with a space splits), or nil."

	^ self refused: #identifyProcess
]

{ #category : 'processes' }
GtLProcessService >> frozenTreeOf: theIdentities [
	"STOP for every live member of theIdentities and of their trees, listed again after each round until a round finds no new member: a stopped process starts no child, so the answer is every process the tree has, none of which can run on. Answers the members found, the given ones first."

	| theKnown theNew aRound |
	theKnown := OrderedCollection withAll: theIdentities.
	aRound := 0.
	[ theNew := OrderedCollection new.
	theKnown
		do: [ :each | (each isAliveIn: self) ifTrue: [ self signal: 'STOP' identity: each ] ].
	theKnown copy
		do: [ :each |
			(self treeOf: each)
				do: [ :aMember |
					(theKnown anySatisfy: [ :aKnown | aKnown isSameProcessAs: aMember ])
						ifFalse: [ theKnown add: aMember.
							theNew add: aMember ] ] ].
	aRound := aRound + 1.
	theNew notEmpty and: [ aRound < 20 ] ] whileTrue.
	^ theKnown
]

{ #category : 'accessing' }
GtLProcessService >> gitExecutable [
	^ GtLProcessService executableNamed: 'git' usually: '/usr/bin/git'
]

{ #category : 'processes' }
GtLProcessService >> groupMembersOf: anIdentity [
	"The live members of the process group that anIdentity's process leads, but that process, from one listing. None when another process has its pid now, and none for the group of this image's own process. Asked only through GtLHost>>#processGroupLeftBy:."

	| theListing aHolder |
	theListing := self processGroupListing.
	aHolder := theListing at: anIdentity pid ifAbsent: [ nil ].
	(aHolder notNil and: [ aHolder value ~= anIdentity startTime ])
		ifTrue: [ ^ #() ].
	(theListing at: self currentProcessId ifAbsent: [ nil ])
		ifNotNil: [ :anOwn | anOwn key = anIdentity pid ifTrue: [ ^ #() ] ].
	^ (theListing keys
		select: [ :each | each ~= anIdentity pid and: [ (theListing at: each) key = anIdentity pid ] ])
		asSortedCollection asArray
		collect: [ :each | GtLProcessIdentity pid: each startTime: (theListing at: each) value ]
]

{ #category : 'testing' }
GtLProcessService >> holdsFilesOf: aFileSystem [
	"Whether my processes can hold files of aFileSystem: those of a machine hold only disk files; a fake holds the files of its own."

	^ aFileSystem isDiskFileSystem
]

{ #category : 'processes' }
GtLProcessService >> hostProcessOf: anIdentity name: aName on: aHost [
	"The process of a command aHost started (GtLHost>>#spawn:), as aHost answers it."

	^ GtLHostProcess
		identity: anIdentity
		name: aName
		host: aHost
]

{ #category : 'processes' }
GtLProcessService >> hostProcessWithPid: anInteger on: aHost [
	"The process that has the pid now, as aHost answers it (GtLHost>>#processWithPid:)."

	^ (self identityOf: anInteger)
		ifNotNil: [ :anIdentity |
			GtLHostProcess
				identity: anIdentity
				name: (self processArguments at: anInteger ifAbsent: [ nil ])
				host: aHost ]
]

{ #category : 'processes' }
GtLProcessService >> identityOf: aPid [
	"The identity (pid and start time) of the process that has aPid now, or nil."

	^ self refused: #identifyProcess
]

{ #category : 'processes' }
GtLProcessService >> imageProcessesNaming: anImageFile [
	"The GT VMs that run an image of this installation: a VM that has its .image or .changes open, names its .image by the absolute path, or runs in its folder and names it relatively. Only a VM of the host's layout counts, so a tool that opens or names the image does not. Blocking OS queries: only in an operation's fresh precondition or in the monitor."

	| thePids theArguments |
	anImageFile ifNil: [ ^ #() ].
	(self holdsFilesOf: anImageFile fileSystem)
		ifFalse: [ ^ self
				error: 'the processes of this machine were asked about a file in memory: '
						, anImageFile fullName ].
	thePids := Set new.
	theArguments := self processArguments.
	(self
		pidsHolding: {anImageFile.
				anImageFile withExtension: 'changes'})
		do: [ :aPid | 
			(self isVmExecutable: (self executablePathOf: aPid))
				ifTrue: [ thePids add: aPid ] ].
	theArguments
		keysAndValuesDo: [ :aPid :anArgumentLine | 
			((thePids includes: aPid) not
				and: [ ((anArgumentLine includesSubstring: anImageFile fullName)
						or: [ (self argumentLine: anArgumentLine namesRelatively: anImageFile)
								and: [ self isWorkingDirectoryOf: aPid theFolder: anImageFile parent ] ])
						and: [ self isVmExecutable: (self executablePathOf: aPid) ] ])
				ifTrue: [ thePids add: aPid ] ].
	^ (thePids asSortedCollection asArray
		collect: [ :each | self identityOf: each ]) reject: [ :each | each isNil ]
]

{ #category : 'testing' }
GtLProcessService >> isAlive: anIdentity [
	"Only while the pid is still the process it names (pid and start time)."

	^ anIdentity isAliveIn: self
]

{ #category : 'querying' }
GtLProcessService >> isVmExecutable: aPathOrNil [
	"Whether a program path is a GT VM of the host's layout; a path may hold spaces (a folder GT Images)."

	(aPathOrNil isNil or: [ aPathOrNil isEmpty ]) ifTrue: [ ^ false ].
	^ self host layout isVmExecutableName: (aPathOrNil substrings: '/') last
]

{ #category : 'processes' }
GtLProcessService >> isWorkingDirectoryOf: aPid theFolder: aFolder [
	"Whether the process runs in aFolder. The system may answer its working directory in another Unicode normalization than the image wrote the folder's name (macOS answers é as e and a combining accent): it is then the same folder on the disk."

	| aDirectory |
	aDirectory := (self workingDirectoryOf: aPid) ifNil: [ ^ false ].
	aDirectory = (self realPathOf: aFolder) fullName ifTrue: [ ^ true ].
	^ self host files
		is: (aFolder fileSystem referenceTo: aDirectory)
		theSameFileAs: aFolder
]

{ #category : 'processes' }
GtLProcessService >> killTree: theIdentities [
	"The survivors of a TERM: stopped first with every member they have now (frozenTreeOf:), then KILLed root first, by identity; a member still alive after that is KILLed again."

	| theMembers |
	theMembers := self frozenTreeOf: theIdentities.
	theMembers do: [ :each | self signal: 'KILL' identity: each ].
	(theMembers select: [ :each | each isAliveIn: self ])
		do: [ :each | self signal: 'KILL' identity: each ].
	^ theMembers
]

{ #category : 'processes' }
GtLProcessService >> osStateOf: anIdentity [
	"What the OS says of a process: its state letters and CPU share (GtLImageOsState), or nil."

	^ nil
]

{ #category : 'processes' }
GtLProcessService >> ownIdentity [
	"This image's own process: pid, start time and VM session id."

	| aPid |
	aPid := self currentProcessId.
	^ (GtLProcessIdentity pid: aPid startTime: (self startTimeOf: aPid))
		vmSessionId: Smalltalk session id asString;
		yourself
]

{ #category : 'querying' }
GtLProcessService >> pidsHolding: theFiles [
	"The processes that have one of theFiles open."

	^ self refused: #identifyProcess
]

{ #category : 'querying' }
GtLProcessService >> processArguments [
	"pid -> argument line of every process."

	^ self refused: #identifyProcess
]

{ #category : 'processes' }
GtLProcessService >> processGroupListing [
	"pid -> (process group id -> start time) of every process; the start time reads as identityOf: reads it."

	^ self refused: #identifyProcess
]

{ #category : 'processes' }
GtLProcessService >> processListing [
	"pid -> (ppid -> start time) of every process; the start time reads as identityOf: reads it."

	^ self refused: #identifyProcess
]

{ #category : 'running' }
GtLProcessService >> query: aCommand [
	"A command that only reads and ends at once: a read-only host runs it too, when its program is one of the reading tools (readingToolNames); any other goes through the gate as a change (runShort:). Both run as readingCommandOf: makes them."

	| aReading |
	aReading := self readingCommandOf: aCommand.
	(self class readingToolNames
		includes: (aCommand executable substrings: '/') last)
		ifFalse: [ ^ self runShort: aReading ].
	self host refuseUnless: #runCommand.
	^ self basicRun: aReading
]

{ #category : 'querying' }
GtLProcessService >> query: aCommand timeout: aDuration [
	"A reading tool (readingToolNames) that may take a while, as du of a large tree: the VM collects its output on its own thread, so only the calling process waits; nil when it did not end within aDuration (basicRunCapturing:timeout:). A read-only host runs it too, as readingCommandOf: makes it."

	(self class readingToolNames
		includes: (aCommand executable substrings: '/') last)
		ifFalse: [ ^ self error: aCommand executable , ' is not a reading tool' ].
	self host refuseUnless: #runCommand.
	^ self basicRunCapturing: (self readingCommandOf: aCommand) timeout: aDuration
]

{ #category : 'files' }
GtLProcessService >> readPidFile: aFile [
	"The pid a wrapper wrote into aFile, or nil."

	aFile exists ifFalse: [ ^ nil ].
	^ (aFile contents trimBoth ifEmpty: [ nil ])
		ifNotNil: [ :aString | aString asNumber ]
]

{ #category : 'running' }
GtLProcessService >> readingCommandOf: aCommand [
	"aCommand as a reading tool runs it: as it is, unless the system's tools read in a locale of their own."

	^ aCommand
]

{ #category : 'files' }
GtLProcessService >> realPathOf: aFile [
	^ self host files realPathOf: aFile
]

{ #category : 'processes' }
GtLProcessService >> residentKilobytesOf: anIdentity [
	"The resident memory of a process in kilobytes, or nil."

	^ nil
]

{ #category : 'running' }
GtLProcessService >> runCapturing: aCommand timeout: aDuration [
	"A command that may change something (codex mcp list writes into its home), whose output is kept in memory; it does not block the VM, and answers nil when it did not end within aDuration."

	^ self
		change: #runCommand
		do: [ self basicRunCapturing: aCommand timeout: aDuration ]
]

{ #category : 'running' }
GtLProcessService >> runShort: aCommand [
	"A command that may change something and ends at once, answering its result (GtLCommandResult)."

	^ self change: #runCommand do: [ self basicRun: aCommand ]
]

{ #category : 'processes' }
GtLProcessService >> signal: aSignalName identity: anIdentity [
	"Only while the pid is still the process we know (pid and start time)."

	^ self
		change: #terminateTree
		do: [ (anIdentity isAliveIn: self)
				ifTrue: [ self basicSignal: aSignalName pid: anIdentity pid ] ]
]

{ #category : 'processes' }
GtLProcessService >> signal: aSignalName treeOf: anIdentity [
	^ self change: #terminateTree do: [ self basicSignal: aSignalName treeOf: anIdentity ]
]

{ #category : 'running' }
GtLProcessService >> spawnDetached: aCommand [
	"A process that outlives its parent, answering its identity."

	^ self change: #spawnDetached do: [ self basicSpawnDetached: aCommand ]
]

{ #category : 'running' }
GtLProcessService >> startLong: aCommand exitCodeFile: anExitFile [
	"A detached command that writes its exit code into anExitFile when it ends; polled. The file's folder is made first."

	^ self
		change: #spawnDetached
		do: [ anExitFile parent ensureCreateDirectory.
			self basicStartLong: aCommand exitCodeFile: anExitFile ]
]

{ #category : 'processes' }
GtLProcessService >> startTimeOf: aPid [
	"The start time of the process as the system tells it, or nil: with the pid it tells a process from a later one with the same pid."

	^ (self identityOf: aPid) ifNotNil: [ :anIdentity | anIdentity startTime ]
]

{ #category : 'processes' }
GtLProcessService >> terminate: anIdentity poller: aPoller timeout: aDuration [
	"The tree is snapshotted first, TERM goes to all of it, the wait is for all of it, and the survivors are KILLed by identity: a grandchild that ignores TERM outlives its parent. Before the KILLs the survivors are stopped (frozenTreeOf:), so a member that ignores TERM cannot start a new child that outlives them."

	^ self
		change: #terminateTree
		do: [ | theTree |
			theTree := self treeOf: anIdentity.
			theTree isEmpty
				ifTrue: [ #notAlive ]
				ifFalse: [ theTree reverseDo: [ :each | self signal: 'TERM' identity: each ].
					(aPoller
						waitUntil: [ theTree noneSatisfy: [ :each | each isAliveIn: self ] ]
						timeout: aDuration)
						ifTrue: [ #terminated ]
						ifFalse: [ self killTree: theTree.
							#killed ] ] ]
]

{ #category : 'processes' }
GtLProcessService >> treeOf: anIdentity [
	"The live identities of a process tree, root first, from one listing of pid, ppid and start time: each member is named by the start time it had when its parent was listed, so a pid the OS gave again meanwhile is never taken for it. Taken before any signal: once the root is gone its children belong to launchd or init and a new listing no longer finds them."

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
GtLProcessService >> workingDirectoryOf: aPid [
	"The cwd of a process as a real path, nil when unknown."

	^ nil
]
