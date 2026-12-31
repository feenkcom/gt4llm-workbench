"
I am the processes service of a fake host: fake processes on which the rules of the real processes service run.

I am the only fake of processes: a fake host sends its process calls to me as a real host does. My leaves answer from my {{gtClass:GtLFakeHostProcess}} objects (identities, listings, argument lines, open files, working directories, process groups), so what {{gtClass:GtLProcessService}} decides from them (whether a process is still the one named, its tree, the image processes of an installation) runs as it runs on a real system.

How an example uses me:
- {{gtMethod:GtLFakeProcesses>>#add:arguments:}} adds a process that started outside the host, such as a VM started by hand or Spotlight's mds; {{gtMethod:GtLFakeProcesses>>#reusePid:name:}} gives the pid of an ended process to another one
- a short command is recorded ({{gtMethod:GtLFakeProcesses>>#commands}}) and answers exit code 0 with no output, and a capturing one the output an example gives for its program ({{gtMethod:GtLFakeProcesses>>#output:ofProgram:}}), such as a login shell's; a spawned command becomes a fake process, which ends at once when the host lacks its program, and the host answers that process itself ({{gtMethod:GtLFakeProcesses>>#hostProcessOf:name:on:}}), so an example can script it; a liveness read of its identity is a read of the process ({{gtMethod:GtLFakeProcesses>>#isAlive:}})
- after {{gtMethod:GtLFakeProcesses>>#playFileCommands}} my long commands that unpack, clone or download are played on the fake host's memory files, so a plan of installation actions runs whole

The examples of the packages built on this one use me through {{gtClass:GtLFakeHost}}, and some subclass me to fake other failures; a client may fake processes its own way instead.
"
Class {
	#name : 'GtLFakeProcesses',
	#superclass : 'GtLProcessService',
	#instVars : [
		'processes',
		'nextPid',
		'commands',
		'playsFileCommands',
		'outputs',
		'outputGate'
	],
	#category : 'Gt4Llm-Host-Examples-Support',
	#package : 'Gt4Llm-Host-Examples',
	#tag : 'Support'
}

{ #category : 'scripting' }
GtLFakeProcesses >> add: aName arguments: anArgumentLine [
	"A process that started outside the host (a VM started by hand, Spotlight's mds), with its argument line; its program is the argument line's first word."

	^ self add: aName executable: (anArgumentLine substrings ifEmpty: [ nil ] ifNotEmpty: [ :theWords | theWords first ]) arguments: anArgumentLine
]

{ #category : 'scripting' }
GtLFakeProcesses >> add: aName executable: aPath arguments: anArgumentLine [
	"A process that started outside the host, with the path of its program, which may hold spaces."

	^ (self newProcessNamed: aName)
		executable: aPath;
		arguments: anArgumentLine;
		yourself
]

{ #category : 'private' }
GtLFakeProcesses >> argumentLineOf: aProcess [
	| theArguments |
	theArguments := aProcess arguments ifNil: [ ^ '' ].
	^ theArguments isString
		ifTrue: [ theArguments ]
		ifFalse: [ ' ' join: theArguments ]
]

{ #category : 'running' }
GtLFakeProcesses >> basicRun: aCommand [
	self commands add: aCommand.
	^ GtLCommandResult
		exitCode: 0
		output: ''
		errorOutput: ''
]

{ #category : 'running' }
GtLFakeProcesses >> basicRunCapturing: aCommand timeout: aDuration [
	"Recorded; exit code 0 and the output an example gave for its program (output:ofProgram:), else none."

	self commands add: aCommand.
	outputGate ifNotNil: [ :aGate | aGate wait ].
	^ GtLCommandResult
		exitCode: 0
		output: (self outputs at: aCommand executable ifAbsent: [ '' ])
		errorOutput: ''
]

{ #category : 'processes' }
GtLFakeProcesses >> basicSignal: aSignalName pid: aPid [
	(self processWithPid: aPid) ifNotNil: [ :aProcess | aProcess signal: aSignalName ]
]

{ #category : 'running' }
GtLFakeProcesses >> basicSpawnDetached: aCommand [
	"A process of the command; one whose program my host's system lacks (GtLFakeHost>>#withoutProgram:) ends right after its spawn, as a VM that cannot run."

	| aProcess |
	self commands add: aCommand.
	aProcess := (self newProcessNamed: aCommand commandString)
			workingDirectory: (aCommand workingDirectory ifNotNil: [ :aDirectory | aDirectory fullName ]);
			yourself.
	(self host hasProgram: aCommand executable)
		ifFalse: [ aProcess signal: 'KILL' ].
	^ aProcess asProcessIdentity
]

{ #category : 'running' }
GtLFakeProcesses >> basicStartLong: aCommand exitCodeFile: anExitFile [
	"A detached process; once told to play the files commands (playFileCommands), the long commands of the files service have their effect on my fake host's memory files (GtLFakeHost>>#playLong:exitCodeFile:)."

	| anIdentity |
	anIdentity := self basicSpawnDetached: aCommand.
	playsFileCommands == true ifTrue: [ self host playLong: aCommand exitCodeFile: anExitFile ].
	^ anIdentity
]

{ #category : 'accessing' }
GtLFakeProcesses >> commands [
	^ commands ifNil: [ commands := OrderedCollection new ]
]

{ #category : 'processes' }
GtLFakeProcesses >> currentProcessId [
	^ 4000
]

{ #category : 'startup script' }
GtLFakeProcesses >> currentProcessIdSource [
	^ '4000'
]

{ #category : 'querying' }
GtLFakeProcesses >> executablePathOf: aPid [
	^ (self processWithPid: aPid) ifNotNil: [ :aProcess | aProcess executable ]
]

{ #category : 'views' }
GtLFakeProcesses >> gtCommandsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Commands';
		question: 'Which short commands were run on these fake processes, in order?';
		priority: 10;
		items: [ self commands withIndexCollect: [ :each :anIndex | anIndex -> each ] ];
		column: '#'
			text: [ :each | each key ]
			width: 40;
		column: 'Command' text: [ :each | each value printString ];
		send: [ :each | each value ]
]

{ #category : 'views' }
GtLFakeProcesses >> gtProcessesFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Processes';
		question: 'Which fake processes exist, which still run, which signals did each get, and with which arguments was each started?';
		priority: 5;
		items: [ self processes asArray ];
		column: 'Pid'
			text: [ :each | each pid ]
			width: 60;
		column: 'Name'
			text: [ :each | each name ]
			width: 140;
		column: 'Running'
			text: [ :each | each isRunning ifTrue: [ 'yes' ] ifFalse: [ 'no' ] ]
			width: 60;
		column: 'Signals'
			text: [ :each | ', ' join: (each signals ifNil: [ #() ]) ]
			width: 80;
		column: 'Arguments' text: [ :each | self argumentLineOf: each ]
]

{ #category : 'testing' }
GtLFakeProcesses >> holdsFilesOf: aFileSystem [
	^ true
]

{ #category : 'processes' }
GtLFakeProcesses >> hostProcessOf: anIdentity name: aName on: aHost [
	"My own fake process, so an example can script it (signals, pollsAfterTerm:), or a host process of the identity when it ended at once."

	^ (self processOfIdentity: anIdentity)
		ifNil: [ super
				hostProcessOf: anIdentity
				name: aName
				on: aHost ]
]

{ #category : 'processes' }
GtLFakeProcesses >> hostProcessWithPid: anInteger on: aHost [
	"My own fake process, so an example can script it (signals, pollsAfterTerm:)."

	^ self processWithPid: anInteger
]

{ #category : 'processes' }
GtLFakeProcesses >> identityOf: aPid [
	^ (self processWithPid: aPid) ifNotNil: [ :aProcess | aProcess asProcessIdentity ]
]

{ #category : 'testing' }
GtLFakeProcesses >> isAlive: aProcessOrIdentity [
	"A fake process answers itself, counting the read (GtLFakeHostProcess>>#isAlive); an identity asks the fake process it still names, so every liveness read, through the host or not, is one of the process."

	| aProcess |
	aProcess := (aProcessOrIdentity isKindOf: GtLFakeHostProcess)
			ifTrue: [ aProcessOrIdentity ]
			ifFalse: [ self processOfIdentity: aProcessOrIdentity ].
	^ aProcess
		ifNil: [ super isAlive: aProcessOrIdentity ]
		ifNotNil: [ aProcess isAlive ]
]

{ #category : 'scripting' }
GtLFakeProcesses >> newProcessNamed: aName [
	"A start time as ps prints it, one second after the start of the one before, so that an identity reads as a real one and two processes never share it."

	| aProcess |
	nextPid := (nextPid ifNil: [ 1000 ]) + 1.
	aProcess := GtLFakeHostProcess
			pid: nextPid
			name: aName
			startTime: (self startTimeTextAfter: self processes size).
	self processes add: aProcess.
	^ aProcess
]

{ #category : 'scripting' }
GtLFakeProcesses >> output: aString ofProgram: aPath [
	"A capturing run of the program aPath answers aString as its output (basicRunCapturing:timeout:)."

	self outputs at: aPath put: aString
]

{ #category : 'scripting' }
GtLFakeProcesses >> outputGate: aSemaphore [
	"A capturing run waits on aSemaphore first, so an example can start other callers while one runs."

	outputGate := aSemaphore
]

{ #category : 'accessing' }
GtLFakeProcesses >> outputs [
	^ outputs ifNil: [ outputs := Dictionary new ]
]

{ #category : 'querying' }
GtLFakeProcesses >> pidsHolding: theFiles [
	| thePaths |
	thePaths := theFiles collect: [ :each | each fullName ].
	^ (self runningProcesses
		select: [ :each | each openFiles anySatisfy: [ :aPath | thePaths includes: aPath ] ])
		collect: [ :each | each pid ]
]

{ #category : 'scripting' }
GtLFakeProcesses >> playFileCommands [
	"My long commands that unpack, clone or download are played by my fake host on its memory files, so a plan of the actions of Gt4Llm-Operations-Images runs whole."

	playsFileCommands := true
]

{ #category : 'querying' }
GtLFakeProcesses >> processArguments [
	| theArguments |
	theArguments := Dictionary new.
	self runningProcesses do: [ :each | theArguments at: each pid put: each arguments ].
	^ theArguments
]

{ #category : 'processes' }
GtLFakeProcesses >> processGroupListing [
	| theListing |
	theListing := Dictionary new.
	self runningProcesses
		do: [ :each | theListing at: each pid put: each processGroup -> each startTime ].
	^ theListing
]

{ #category : 'processes' }
GtLFakeProcesses >> processListing [
	| theListing |
	theListing := Dictionary new.
	self runningProcesses
		do: [ :each | theListing at: each pid put: each parentPid -> each startTime ].
	^ theListing
]

{ #category : 'accessing' }
GtLFakeProcesses >> processOfIdentity: anIdentity [
	"The fake process anIdentity names, while it holds the pid with the same start time."

	^ self processes
		detect: [ :each | each pid = anIdentity pid and: [ each startTime = anIdentity startTime ] ]
		ifNone: [ nil ]
]

{ #category : 'processes' }
GtLFakeProcesses >> processWithPid: anInteger [
	"The running process with that pid now: after a restart it may be another process than the one that had it."

	^ self runningProcesses reverse detect: [ :each | each pid = anInteger ] ifNone: [ nil ]
]

{ #category : 'accessing' }
GtLFakeProcesses >> processes [
	^ processes ifNil: [ processes := OrderedCollection new ]
]

{ #category : 'scripting' }
GtLFakeProcesses >> reusePid: anInteger name: aName [
	"The OS gave the pid of an ended process to another one (after a restart, say): it has another start time."

	| aProcess |
	(self processWithPid: anInteger) ifNotNil: [ :anOld | anOld kill ].
	aProcess := GtLFakeHostProcess
			pid: anInteger
			name: aName
			startTime: 'reused ' , anInteger printString.
	self processes add: aProcess.
	^ aProcess
]

{ #category : 'accessing' }
GtLFakeProcesses >> runningProcesses [
	^ self processes select: [ :each | each isRunning ]
]

{ #category : 'processes' }
GtLFakeProcesses >> spawnNamed: aName [
	^ self newProcessNamed: aName
]

{ #category : 'processes' }
GtLFakeProcesses >> startTimeOf: aPid [
	"This image's own process started with the image; the others as listed."

	aPid = self currentProcessId ifTrue: [ ^ 'image started' ].
	^ super startTimeOf: aPid
]

{ #category : 'scripting' }
GtLFakeProcesses >> startTimeTextAfter: aNumberOfSeconds [
	| aTime |
	aTime := (DateAndTime
			year: 2026
			month: 12
			day: 29
			hour: 10
			minute: 0
			second: 0) + aNumberOfSeconds seconds.
	^ String
		streamContents: [ :aStream | 
			aStream
				nextPutAll: aTime dayOfWeekAbbreviation;
				space;
				nextPutAll: aTime monthAbbreviation;
				space;
				print: aTime dayOfMonth;
				space.
			aTime asTime print24: true on: aStream.
			aStream
				space;
				print: aTime year ]
]

{ #category : 'querying' }
GtLFakeProcesses >> workingDirectoryOf: aPid [
	^ (self processWithPid: aPid) ifNotNil: [ :aProcess | aProcess workingDirectory ]
]
