"
I am the processes service of macOS, and the base of Linux's where it does not differ.

I read pids from LibC, start times and parents from one ps listing and argument lines from another, open files and working directories from lsof, send signals with kill, and start detached processes through /bin/sh with the line of {{gtMethod:GtLPosixShell>>#detachedLineOf:}}.

The rules to know:
- Before a detached spawn every descriptor above 2 that the image has open is marked close-on-exec ({{gtMethod:GtLPosixProcesses>>#markDescriptorsCloseOnExec}}), so the child inherits none of the image's files and sockets; a VM without the fcntl primitive marks none.
- A reading tool, run by {{gtMethod:GtLProcessService>>#query:}} or {{gtMethod:GtLProcessService>>#query:timeout:}}, runs in the reading locale ({{gtMethod:GtLPosixProcesses>>#readingCommandOf:}}, {{gtMethod:GtLPosixProcesses>>#inTheReadingLocale:}}): dates and numbers of the C locale, times in UTC, characters in UTF-8, so a start time reads the same under any locale and time zone and a path with accents reads as it is.
- A short command ({{gtMethod:GtLPosixProcesses>>#basicRun:}}) blocks the whole VM until the child closes its pipes, so it is only for commands that end at once. A capturing run ({{gtMethod:GtLPosixProcesses>>#basicRunCapturing:timeout:}}) lets only the calling process wait, and kills the child's tree when it takes too long or the caller is stopped.
- A pid above the largest one macOS gives ({{gtMethod:GtLPosixProcesses>>#largestPid}}) names no process and is never asked of ps; a ps that fails otherwise is an error, never a process that is gone ({{gtMethod:GtLPosixProcesses>>#identityOf:}}).
"
Class {
	#name : 'GtLPosixProcesses',
	#superclass : 'GtLProcessService',
	#category : 'Gt4Llm-Host-Processes',
	#package : 'Gt4Llm-Host',
	#tag : 'Processes'
}

{ #category : 'private' }
GtLPosixProcesses >> basicRun: aCommand [
	"Blocks the whole VM until the child closes its pipes: only for commands that end at once."

	^ self runNative: (self nativeCommandOf: aCommand) of: aCommand
]

{ #category : 'running' }
GtLPosixProcesses >> basicRunCapturing: aCommand timeout: aDuration [
	"The VM collects the output on its own thread and signals its end, so only the calling process waits. Past aDuration, or when the caller is stopped while it waits (a cancelled step), the child and its tree are killed by identity through the host (killTree:), as a child that a process waits for no longer answers its own kill; the answer is then nil. The poller handles its errors (an unhandled one would quit a headless image) and the caller signals them."

	| aChild anIdentity aKill anOutput aDone aTimedOut aFailure |
	aChild := (self builderFor: aCommand)
			pipeStdout;
			pipeStderr;
			spawn.
	anIdentity := self identityOf: aChild id.
	aKill := [ anIdentity
			ifNotNil: [ [ self killTree: {anIdentity} ] on: Error do: [ :anError | anError return: nil ] ] ].
	aDone := Semaphore new.
	[ [ anOutput := aChild waitAsyncWithOutput ]
		on: Error
		do: [ :anError |
			aFailure := anError messageText asString.
			anError return: nil ].
	aDone signal ]
		forkAt: Processor activePriority
		named: 'GtL output of ' , aCommand executable.
	aTimedOut := [ aDone waitTimeoutMilliseconds: aDuration asMilliSeconds ]
			ifCurtailed: aKill.
	aTimedOut
		ifTrue: [ aKill value.
			^ nil ].
	aFailure
		ifNotNil: [ ^ self
				error: 'the output of ' , aCommand executable , ' could not be read: ' , aFailure ].
	^ GtLCommandResult
		exitCode: anOutput status code
		output: anOutput stdout
		errorOutput: anOutput stderr
]

{ #category : 'processes' }
GtLPosixProcesses >> basicSignal: aSignalName pid: aPid [
	self
		basicRun: (GtLCommand
				executable: (self host programNamed: 'kill' usually: '/bin/kill')
				arguments: {'-' , aSignalName.
						aPid printString})
]

{ #category : 'running' }
GtLPosixProcesses >> basicSpawnDetached: aCommand [
	^ self basicSpawnDetached: aCommand withShell: '/bin/sh'
]

{ #category : 'private' }
GtLPosixProcesses >> basicSpawnDetached: aCommand withShell: aShellPath [
	"aShellPath runs the shell's detached line (GtLPosixShell>>#detachedLineOf:): /bin/sh, which is dash on Debian and Ubuntu and bash on macOS. The native command of the line is made first, as it may wait (GtLPosixProcesses>>#nativeCommandOf:). Then, with no wait in between, the image's descriptors are marked close-on-exec and the spawn runs (it blocks the whole VM until the shell ends), above the priority of every process that may open a file and below the timer's: no descriptor is opened in between, and none leaks into the child."

	| aShellCommand aNativeCommand aProcess aPriority aResult aPid |
	aCommand logFile ifNotNil: [ :aFile | aFile parent ensureCreateDirectory ].
	aShellCommand := GtLCommand
			executable: aShellPath
			arguments: {'-c'.
					self host shell detachedLineOf: aCommand}.
	aNativeCommand := self nativeCommandOf: aShellCommand.
	aProcess := Processor activeProcess.
	aPriority := aProcess priority.
	aProcess priority: Processor timingPriority - 1.
	[ self markDescriptorsCloseOnExec.
	aResult := self runNative: aNativeCommand of: aShellCommand ]
		ensure: [ aProcess priority: aPriority ].
	aPid := aResult output trimBoth asNumber.
	(aResult isSuccess and: [ aPid isInteger ])
		ifFalse: [ self
				error: 'could not start ' , aCommand commandString , ': ' , aResult errorOutput ].
	^ (self identityOf: aPid)
		ifNil: [ GtLProcessIdentity pid: aPid startTime: nil ]
]

{ #category : 'running' }
GtLPosixProcesses >> basicStartLong: aCommand exitCodeFile: anExitFile [
	| aWrapped |
	anExitFile ensureDelete.
	aWrapped := GtLCommand
			executable: '/bin/sh'
			arguments: {'-c'.
					(self host shell commandLineOf: aCommand) , '; echo $? > '
						, (self host shell quoted: anExitFile fullName)}.
	aWrapped
		workingDirectory: aCommand workingDirectory;
		environment: aCommand environment;
		logFile: aCommand logFile.
	^ self basicSpawnDetached: aWrapped
]

{ #category : 'private' }
GtLPosixProcesses >> builderFor: aCommand [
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

{ #category : 'commands' }
GtLPosixProcesses >> commandRemoving: theNames from: aCommand [
	"aCommand run through env -u, for a launcher that can only set variables (an agent image's own gt4llm sets them and removes none): the fallback for removing them."

	^ (GtLCommand
		executable: '/usr/bin/env'
		arguments: (theNames asArray flatCollect: [ :each | {'-u'. each} ])
				, {aCommand executable} , aCommand arguments)
		environment: aCommand environment;
		workingDirectory: aCommand workingDirectory;
		removedVariables: #();
		yourself
]

{ #category : 'processes' }
GtLPosixProcesses >> currentProcessId [
	^ LibC uniqueInstance getpid
]

{ #category : 'startup script' }
GtLPosixProcesses >> currentProcessIdSource [
	^ 'LibC uniqueInstance getpid'
]

{ #category : 'querying' }
GtLPosixProcesses >> executablePathOf: aPid [
	"ps -o comm= names the program by its whole path on macOS, spaces included."

	| aResult |
	aPid isInteger ifFalse: [ ^ nil ].
	aResult := self
			query: (GtLCommand
					executable: self psExecutable
					arguments: {'-o'.
							'comm='.
							'-p'.
							aPid printString}).
	^ aResult isSuccess
		ifTrue: [ aResult output trimBoth ifEmpty: [ nil ] ]
		ifFalse: [ nil ]
]

{ #category : 'processes' }
GtLPosixProcesses >> identityOf: aPid [
	"nil when no process has aPid (ps exits 1 and says nothing, or the pid is above the largest one a process can have); a ps that failed otherwise is an error, never a process that is gone."

	| aResult |
	aPid isInteger ifFalse: [ ^ nil ].
	aPid > self largestPid ifTrue: [ ^ nil ].
	aResult := self
			query: (GtLCommand
					executable: self psExecutable
					arguments: {'-o'.
							'lstart='.
							'-p'.
							aPid printString}).
	(aResult isSuccess and: [ aResult output trimBoth notEmpty ])
		ifTrue: [ ^ GtLProcessIdentity pid: aPid startTime: aResult output trimBoth ].
	(aResult isSuccess
		or: [ aResult exitCode = 1 and: [ aResult errorOutput trimBoth isEmpty ] ])
		ifTrue: [ ^ nil ].
	^ self
		error: 'ps could not tell whether pid ' , aPid printString , ' lives (exit code '
				, aResult exitCode printString , '): ' , aResult errorOutput trimBoth
]

{ #category : 'private' }
GtLPosixProcesses >> inTheReadingLocale: aCommand [
	"A copy of aCommand whose dates and numbers are those of the C locale (LANG, LC_TIME and LC_NUMERIC C, LC_ALL removed) and whose times are in UTC (TZ), while its characters stay UTF-8 (LC_CTYPE), so that a path with an accented or non-Latin character reads as it is, and a start time reads the same when the time zone of the machine changes."

	| anEnvironment |
	anEnvironment := OrderedDictionary newFrom: aCommand environment associations.
	anEnvironment
		at: 'LANG' put: 'C';
		at: 'LC_CTYPE' put: self utf8CharacterLocale;
		at: 'LC_NUMERIC' put: 'C';
		at: 'LC_TIME' put: 'C';
		at: 'TZ' put: 'UTC'.
	^ (GtLCommand executable: aCommand executable arguments: aCommand arguments)
		workingDirectory: aCommand workingDirectory;
		environment: anEnvironment;
		removedVariables: (aCommand removedVariables asArray copyWith: 'LC_ALL');
		logFile: aCommand logFile;
		yourself
]

{ #category : 'accessing' }
GtLPosixProcesses >> largestPid [
	"No process of macOS, whose processes ps reads, has a larger pid (PID_MAX of its kernel); ps refuses a larger one as too large, so a lock or a row that names one, written on another host or by hand, names a process that is gone"

	^ 99999
]

{ #category : 'private' }
GtLPosixProcesses >> listingOf: aColumnName [
	"pid -> (the number of aColumnName -> start time) of every process, from one ps listing."

	| aResult theProcesses |
	aResult := self
			query: (GtLCommand
					executable: self psExecutable
					arguments: {'-A'.
							'-o'.
							'pid=,' , aColumnName , '=,lstart='}).
	theProcesses := Dictionary new.
	aResult output lines
		do: [ :each | 
			| aStream aPid aNumber |
			aStream := each trimBoth readStream.
			aPid := (aStream upTo: Character space) asNumber.
			aStream skipSeparators.
			aNumber := (aStream upTo: Character space) asNumber.
			(aPid isInteger and: [ aNumber isInteger ])
				ifTrue: [ theProcesses at: aPid put: aNumber -> aStream upToEnd trimBoth ] ].
	^ theProcesses
]

{ #category : 'running' }
GtLPosixProcesses >> markDescriptorsCloseOnExec [
	"The image's descriptors are not all close-on-exec (its .changes and .sources files, sockets of other code), so a detached process would inherit them: every descriptor above 2 that the image has open (/dev/fd) is marked close-on-exec (fcntl F_SETFD FD_CLOEXEC, a primitive of the GT VM since fcntl is variadic). A descriptor closed meanwhile is skipped; a VM without the primitive marks none."

	| theDescriptors |
	theDescriptors := [ (FileSystem disk root / 'dev' / 'fd') children
			select: [ :each | each basename isAllDigits ]
			thenCollect: [ :each | each basename asNumber ] ]
			on: Error
			do: [ :anError | anError return: #() ].
	theDescriptors
		do: [ :each | 
			each > 2
				ifTrue: [ [ LibC uniqueInstance
						fcntl: each
						_: 2
						_: 1 ] on: Error do: [ :anError | anError return: -1 ] ] ]
]

{ #category : 'private' }
GtLPosixProcesses >> nativeCommandOf: aCommand [
	"Making the native command registers its resources for finalization, so it may wait: a spawn makes it before it marks the descriptors."

	^ (self builderFor: aCommand) createNativeCommand
]

{ #category : 'processes' }
GtLPosixProcesses >> osStateOf: anIdentity [
	| aResult |
	aResult := self
			query: (GtLCommand
					executable: self psExecutable
					arguments: {'-o'.
							'stat=,%cpu='.
							'-p'.
							anIdentity pid printString}).
	^ aResult isSuccess
		ifTrue: [ GtLImageOsState fromPsLine: aResult output ]
		ifFalse: [ nil ]
]

{ #category : 'querying' }
GtLPosixProcesses >> pidsHolding: theFiles [
	"The processes that have one of theFiles open (lsof -t; it exits 1 when none has)."

	| theExisting aResult |
	theExisting := theFiles select: [ :each | each exists ].
	theExisting ifEmpty: [ ^ #() ].
	aResult := self
			query: (GtLCommand
					executable: '/usr/sbin/lsof'
					arguments: #('-t' '--') , (theExisting collect: [ :each | each fullName ]) asArray).
	^ (aResult output lines collect: [ :each | each trimBoth ])
		select: [ :each | each notEmpty and: [ each isAllDigits ] ]
		thenCollect: [ :each | each asNumber ]
]

{ #category : 'querying' }
GtLPosixProcesses >> processArguments [
	"pid -> argument line of every process, from one ps listing."

	| aResult theArguments |
	aResult := self
			query: (GtLCommand
					executable: self psExecutable
					arguments: #('-A' '-ww' '-o' 'pid=,args=')).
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
GtLPosixProcesses >> processGroupListing [
	"pid -> (process group id -> start time) of every process, from one ps listing."

	^ self listingOf: 'pgid'
]

{ #category : 'processes' }
GtLPosixProcesses >> processListing [
	"pid -> (ppid -> start time) of every process, from one ps listing."

	^ self listingOf: 'ppid'
]

{ #category : 'accessing' }
GtLPosixProcesses >> psExecutable [
	^ self host programNamed: 'ps' usually: '/bin/ps'
]

{ #category : 'running' }
GtLPosixProcesses >> readingCommandOf: aCommand [
	"A reading tool's output is parsed, so it runs in the reading locale: ps formats start times and numbers with its locale, and an identity read under another locale would name no process."

	^ self inTheReadingLocale: aCommand
]

{ #category : 'processes' }
GtLPosixProcesses >> residentKilobytesOf: anIdentity [
	| aResult |
	aResult := self
			query: (GtLCommand
					executable: self psExecutable
					arguments: {'-o'.
							'rss='.
							'-p'.
							anIdentity pid printString}).
	^ aResult isSuccess
		ifTrue: [ aResult output trimBoth asInteger ]
		ifFalse: [ nil ]
]

{ #category : 'running' }
GtLPosixProcesses >> resultOf: aNativeOutput [
	^ GtLCommandResult
		exitCode: aNativeOutput status code
		output: aNativeOutput stdout
		errorOutput: aNativeOutput stderr
]

{ #category : 'private' }
GtLPosixProcesses >> runNative: aNativeCommand of: aCommand [
	"Blocks the whole VM until the child closes its pipes."

	^ self resultOf: aNativeCommand output
]

{ #category : 'processes' }
GtLPosixProcesses >> startTimeOf: aPid [
	"ps ends at once, so the blocking call does not freeze the VM for long."

	^ (self
		query: (GtLCommand
				executable: self psExecutable
				arguments: {'-o'.
						'lstart='.
						'-p'.
						aPid printString})) output trimBoth ifEmpty: [ nil ]
]

{ #category : 'private' }
GtLPosixProcesses >> utf8CharacterLocale [
	^ 'UTF-8'
]

{ #category : 'querying' }
GtLPosixProcesses >> workingDirectoryOf: aPid [
	"The cwd of a process as a real path (lsof -a -p <pid> -d cwd -Fn), nil when unknown."

	| aResult |
	aResult := self
			query: (GtLCommand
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
