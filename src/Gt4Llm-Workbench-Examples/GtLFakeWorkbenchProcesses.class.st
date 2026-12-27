"
I am the fake operating system of the workbench examples: they start agent images, agents and commands through me instead of real processes.

I stand for {{gtClass:GtLPosixProcesses}}, the processes service of a {{gtClass:GtLHost}}. {{gtMethod:GtLWorkbenchExamples>>#fakeEnvironmentWithHome:on:}} puts me in a {{gtClass:GtLFakeHost}} of a macOS, Linux or Windows host, so every ps, lsof, kill or spawn a step asks for comes to me; the environment's port probe ({{gtClass:GtLFakePortProbe}}) and channel connector ({{gtClass:GtLFakeChannelConnector}}) ask me which ports are held. An example reaches me as `anEnvironment host processes`.

What I simulate, by the kind of command:
- agent images: {{gtMethod:GtLFakeWorkbenchProcesses>>#startImage:}} checks the VM as exec would, then runs the agent image's real startup ({{gtClass:GtLStartupRun}}) in this image with a fake agent image environment (statusOfImage:startedFrom:, startupRunOf:in:); it writes the status file, and its servers are recorded, not opened;
- agents: {{gtMethod:GtLFakeWorkbenchProcesses>>#startAgent:command:}} plays the wrapper a terminal or a detached launch runs and writes its pid file; startLateAgents runs the wrappers a terminal ran late;
- long commands (unpack, du, copy, download): I write their exit file at once, or hand the command to a fake program ({{gtClass:GtLFakeProgram}}, addProgram:);
- short commands and evaluations on an image's control channel: {{gtMethod:GtLFakeWorkbenchProcesses>>#answer:toEvaluationsIncluding:}} and answer:toShortCommandsIncluding: set what they answer;
- signals: TERM and KILL end a process and its tree by identity, as the real service does; crash: ends one without a signal.

An example makes things go wrong with {{gtMethod:GtLFakeWorkbenchProcesses>>#imageBehavior:}} (an image that fails its startup, never gets ready, hangs, exits at once…), agentBehavior: (an agent that writes no pid file, starts late, exits at once, or `#real`, where the wrapper runs as a real process), longBehavior:, imageRunClass: and beNewerAgentImage (the workbench code an image already has). It reads what happened in commands and {{gtMethod:GtLFakeWorkbenchProcesses>>#processesOfKind:}}.

Real commands run only where an example checks the real thing: links (ln, realpath) in a disk temp folder, and the processes of the `#real` agent behaviour. createInstallationIn:on: (class side) makes the fake GT installation that an image source or an unpack lays out.

Almost every example class of the workbench uses me, through the environment of {{gtClass:GtLWorkbenchExamples}}; {{gtClass:GtLExampleOtherProcesses}} specialises me for another host, and the fake programs, {{gtClass:GtLFakeAcpImage}} and {{gtClass:GtLFakeProcess}} work with me. A change to what I answer by default changes what most workbench examples see.
"
Class {
	#name : 'GtLFakeWorkbenchProcesses',
	#superclass : 'GtLPosixProcesses',
	#instVars : [
		'processes',
		'nextPid',
		'commands',
		'imageBehavior',
		'agentBehavior',
		'longBehavior',
		'foreignPorts',
		'realProcesses',
		'realPids',
		'evaluationResults',
		'fileSystem',
		'programs',
		'exitFiles',
		'shortOutputs',
		'lateWrappers',
		'unacceptingPorts',
		'imageRunClass',
		'writesNewerFiles',
		'imagePackageNames',
		'loadedPackageNames',
		'termHooks',
		'startupRuns',
		'agentImagesWriteBeaconLogs'
	],
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'installations' }
GtLFakeWorkbenchProcesses class >> createInstallationIn: aDirectory [
	"A GT installation as macOS lays it out."

	^ self createInstallationIn: aDirectory on: GtLHost macOS
]

{ #category : 'installations' }
GtLFakeWorkbenchProcesses class >> createInstallationIn: aDirectory on: aHost [
	"A GT installation as aHost's layout lays it out: its VM, executable, and an image."

	| aVm |
	aVm := aHost layout vmExecutableIn: aDirectory.
	aVm parent ensureCreateDirectory.
	aVm ensureCreateFile.
	aVm fileSystem store gtlMakeExecutable: aVm path.
	(aDirectory / 'GlamorousToolkit.image') ensureCreateFile.
	^ aDirectory
]

{ #category : 'ports' }
GtLFakeWorkbenchProcesses >> acceptsConnectionsOn: aPort [
	^ (self isPortHeld: aPort) and: [ (self unacceptingPorts includes: aPort) not ]
]

{ #category : 'programs' }
GtLFakeWorkbenchProcesses >> addProgram: aFakeProgram [
	self programs addFirst: aFakeProgram.
	^ aFakeProgram
]

{ #category : 'behaviours' }
GtLFakeWorkbenchProcesses >> agentBehavior: aSymbol [
	"#starts, #noPidFile, #late (the wrapper runs only at startLateAgents), #exitsAtOnce or #real (detached wrappers run as real processes)"

	agentBehavior := aSymbol
]

{ #category : 'behaviours' }
GtLFakeWorkbenchProcesses >> agentImagesWriteBeaconLogs [
	"The images I start have Beacon: their startup writes logs/beacon-agent-<VM session>.jsonl, as a real agent image with Beacon does."

	agentImagesWriteBeaconLogs := true
]

{ #category : 'simulation' }
GtLFakeWorkbenchProcesses >> answer: anObject toEvaluationsIncluding: aString [
	"The fake control channels of my images answer anObject to a source containing aString."

	self evaluationResults at: aString put: anObject
]

{ #category : 'simulation' }
GtLFakeWorkbenchProcesses >> answer: anOutputString toShortCommandsIncluding: anArgumentsString [
	"A short command whose arguments, joined by spaces, include anArgumentsString prints anOutputString (git status, git rev-list)."

	self shortOutputs at: anArgumentsString put: anOutputString
]

{ #category : 'image behaviour' }
GtLFakeWorkbenchProcesses >> answerRestoredProcessRequestsIn: aSessionDirectory [
	"Plays the image's startup run: each request moves the restored processes from one state to the next in the status file."

	#(#('suspendRestoredProcesses' 'running' 'suspended') #('resumeRestoredProcesses' 'suspended' 'running') #('terminateRestoredProcesses' 'suspended' 'terminated'))
		do: [ :each | 
			self
				answer: [ :aSource | 
					self
						restoredProcessesIn: aSessionDirectory
						from: each second
						to: each third ]
				toEvaluationsIncluding: each first ]
]

{ #category : 'image behaviour' }
GtLFakeWorkbenchProcesses >> applyCodePolicyTo: aStatus in: aSessionDirectory [
	"The code policy block of the written startup.st, with the image's code (imageRunClass:) and packages (imagePackageNames:), as the script runs it: the packages it loads are recorded (loadedPackageNames); loaded workbench code runs as the workbench image's, kept code as the image's own; a refusal signals its reason."

	| theNames |
	theNames := (self codePolicyBlockIn: aSessionDirectory)
			value: imageRunClass
			value: [ :aName | self imagePackageNames includes: aName ].
	loadedPackageNames := theNames asArray.
	(theNames includes: GtLStartupRun package name asString)
		ifTrue: [ ^ aStatus
				codeVersion: GtLStartupRun codeVersion;
				codeDigest: (self exportDigestIn: aSessionDirectory) ].
	aStatus
		codeVersion: ((imageRunClass respondsTo: #codeVersion)
				ifTrue: [ imageRunClass codeVersion ]
				ifFalse: [ nil ]);
		codeDigest: imageRunClass loadedCodeDigest
]

{ #category : 'running' }
GtLFakeWorkbenchProcesses >> basicRun: aCommand [
	"Links are made and resolved by the real ln and realpath on the disk directories of the link examples; a link in a folder that is not on the disk (a memory installation) fails, as a memory file system has no links. Without a set answer the fake answers as the real tools do on a clean state: ps rss a size, a count ('git rev-list --count') 0, anything else nothing."

	| theArguments |
	commands add: aCommand.
	(#('/bin/ln' '/bin/realpath') includes: aCommand executable)
		ifTrue: [ ^ (FileSystem disk referenceTo: aCommand arguments last) parent exists
				ifTrue: [ realProcesses runShort: aCommand ]
				ifFalse: [ GtLProcessResult
						exitCode: 1
						output: ''
						errorOutput: 'not on the disk: a memory file system has no links' ] ].
	theArguments := ' ' join: aCommand arguments.
	self shortOutputs
		keysAndValuesDo: [ :aKey :anOutput | 
			(theArguments includesSubstring: aKey)
				ifTrue: [ ^ GtLProcessResult
						exitCode: 0
						output: anOutput
						errorOutput: '' ] ].
	^ GtLProcessResult
		exitCode: 0
		output: ((aCommand arguments includes: 'rss=')
				ifTrue: [ '524288' ]
				ifFalse: [ (aCommand arguments includes: '--count') ifTrue: [ '0' ] ifFalse: [ '' ] ])
		errorOutput: ''
]

{ #category : 'running' }
GtLFakeWorkbenchProcesses >> basicRunCapturing: aCommand timeout: aDuration [
	"As a short command (answer:toShortCommandsIncluding: sets the output), except that a set answer #neverEnds is a command that does not end in time, and a listing (mcp list) without a set answer lists nothing. An executable that is not a String fails, as with the real processes service."

	| theArguments |
	aCommand executable isString
		ifFalse: [ ^ self
				error: 'the executable is not a path: ' , aCommand executable printString ].
	theArguments := ' ' join: aCommand arguments.
	self shortOutputs
		keysAndValuesDo: [ :aKey :anOutput | 
			((theArguments includesSubstring: aKey) and: [ anOutput = #neverEnds ])
				ifTrue: [ commands add: aCommand.
					^ nil ] ].
	((theArguments includesSubstring: 'mcp list')
		and: [ self shortOutputs keys
				noneSatisfy: [ :aKey | theArguments includesSubstring: aKey ] ])
		ifTrue: [ commands add: aCommand.
			^ GtLProcessResult
				exitCode: 0
				output: '[]'
				errorOutput: '' ].
	^ self basicRun: aCommand
]

{ #category : 'running' }
GtLFakeWorkbenchProcesses >> basicSignal: aSignalName pid: aPid [
	"One process, not its tree; a pid neither faked nor started for real is never signalled."

	| aProcess |
	(realPids includes: aPid)
		ifTrue: [ ^ realProcesses signal: aSignalName pid: aPid ].
	aProcess := processes at: aPid ifAbsent: [ ^ self ].
	aProcess signals add: aSignalName.
	aSignalName = 'TERM' ifTrue: [ self termReached: aProcess ].
	(aSignalName = 'KILL' or: [ aProcess isHanging not ])
		ifTrue: [ processes removeKey: aPid.
			self wrapperOf: aPid endedBy: aSignalName ]
]

{ #category : 'running' }
GtLFakeWorkbenchProcesses >> basicSignal: aSignalName treeOf: anIdentity [
	"A hanging process ignores TERM. The signal reaches the whole tree by identity, as the real service's does: a process that reused the pid of an ended root gets nothing."

	| aProcess |
	(realPids includes: anIdentity pid)
		ifTrue: [ ^ realProcesses signal: aSignalName treeOf: anIdentity ].
	(anIdentity isAliveIn: self) ifFalse: [ ^ self ].
	aProcess := processes at: anIdentity pid.
	(self childrenOf: aProcess pid)
		do: [ :each | self basicSignal: aSignalName treeOf: each identity ].
	aProcess signals add: aSignalName.
	aSignalName = 'TERM' ifTrue: [ self termReached: aProcess ].
	(aSignalName = 'KILL' or: [ aProcess isHanging not ])
		ifTrue: [ processes removeKey: anIdentity pid.
			self wrapperOf: anIdentity pid endedBy: aSignalName ]
]

{ #category : 'running' }
GtLFakeWorkbenchProcesses >> basicSpawnDetached: aCommand [
	commands add: aCommand.
	(aCommand executable endsWith: 'GlamorousToolkit-cli')
		ifTrue: [ ^ self startImage: aCommand ].
	(self wrapperFileOf: aCommand)
		ifNotNil: [ :aWrapper | ^ self startAgent: aWrapper command: aCommand ].
	^ (self newProcess: #other command: aCommand) identity
]

{ #category : 'running' }
GtLFakeWorkbenchProcesses >> basicStartLong: aCommand exitCodeFile: anExitFile [
	| aProcess |
	commands add: aCommand.
	(self programFor: aCommand)
		ifNotNil: [ :aProgram | 
			| anIdentity |
			anIdentity := aProgram
					start: aCommand
					exitCodeFile: anExitFile
					in: self.
			(processes includesKey: anIdentity pid)
				ifTrue: [ self exitFiles at: anIdentity pid put: anExitFile ].
			^ anIdentity ].
	aProcess := self newProcess: #long command: aCommand.
	longBehavior = #hangs
		ifTrue: [ self exitFiles at: aProcess pid put: anExitFile.
			^ aProcess identity ].
	(#('/usr/bin/ditto' '/usr/bin/bsdtar' '/usr/bin/unzip') includes: aCommand executable)
		ifTrue: [ self class
				createInstallationIn: (anExitFile fileSystem referenceTo: aCommand arguments last)
				on: self host ].
	aCommand executable = '/usr/bin/du'
		ifTrue: [ aCommand logFile
				ensureDelete;
				writeStreamDo: [ :aStream | aStream nextPutAll: '614400' , String tab , aCommand arguments last ] ].
	anExitFile
		ensureDelete;
		writeStreamDo: [ :aStream | aStream nextPutAll: (longBehavior = #fails ifTrue: [ '1' ] ifFalse: [ '0' ]) ].
	processes removeKey: aProcess pid.
	^ aProcess identity
]

{ #category : 'behaviours' }
GtLFakeWorkbenchProcesses >> beNewerAgentImage [
	"The spawned images are of a newer GT release with newer workbench code of their own: their code version is one above the workbench image's, and their status and agent folder manifest are of newer formats with additive keys only (rewriteAsANewerImageIn:)."

	imageRunClass := GtLFakeVersionedImageRunClass
			version: GtLStartupRun codeVersion + 1.
	writesNewerFiles := true
]

{ #category : 'images' }
GtLFakeWorkbenchProcesses >> blockedEvaluationDescription [
	"As a saved image's startup run describes a channel request that waited on a semaphore when the image was saved."

	^ OrderedDictionary new
		at: 'name' put: 'agent request';
		at: 'priority' put: 40;
		at: 'frames' put: #('Semaphore>>wait' 'UndefinedObject>>DoIt');
		at: 'state' put: 'running';
		yourself
]

{ #category : 'processes' }
GtLFakeWorkbenchProcesses >> childrenOf: aPid [
	^ processes values select: [ :each | each parentPid = aPid ]
]

{ #category : 'image behaviour' }
GtLFakeWorkbenchProcesses >> codePolicyBlockIn: aSessionDirectory [
	"The block the written startup.st evaluates to know which packages to load (GtLStartupScript>>codePolicySource), taken from the script's text."

	| anAssignment |
	anAssignment := (RBParser
			parseExpression: (aSessionDirectory / 'startup.st') contents) allChildren
			detect: [ :each | each isAssignment and: [ each variable name asString = 'thePackagesToLoad' ] ]
			ifNone: [ ^ self error: 'startup.st asks no code policy which packages to load' ].
	^ self class compiler evaluate: anAssignment value receiver sourceCode
]

{ #category : 'accessing' }
GtLFakeWorkbenchProcesses >> commands [
	^ commands
]

{ #category : 'simulating' }
GtLFakeWorkbenchProcesses >> crash: anIdentity [
	processes removeKey: anIdentity pid ifAbsent: [ nil ]
]

{ #category : 'processes' }
GtLFakeWorkbenchProcesses >> currentProcessId [
	"The workbench image's own process as an example's host tells it: a fake pid, which no fake process of mine takes, so making an environment runs no ps."

	^ 999
]

{ #category : 'programs' }
GtLFakeWorkbenchProcesses >> downloadProgram [
	"What plays curl and wget, which an example tells how the published checksum answers."

	^ self programFor: (GtLCommand executable: '/usr/bin/curl' arguments: #())
]

{ #category : 'processes' }
GtLFakeWorkbenchProcesses >> endProcess: aFakeProcess [
	(self childrenOf: aFakeProcess pid) do: [ :each | self endProcess: each ].
	processes removeKey: aFakeProcess pid ifAbsent: [ nil ]
]

{ #category : 'simulation' }
GtLFakeWorkbenchProcesses >> evaluationResultFor: aSourceString [
	"An answer may be a block: it plays the image's side with the source it got. A source that image.evaluate wrapped (GtLImageController class>>#plainValueSourceOf:) gets its answer as the image's writer gives it, as JSON, unless the answer already is that JSON (a block that evaluates the whole source)."

	| anAnswer |
	anAnswer := self registeredAnswerFor: aSourceString.
	(self isPlainValueRequest: aSourceString) ifFalse: [ ^ anAnswer ].
	^ self plainValueAnswerOf: anAnswer
]

{ #category : 'simulation' }
GtLFakeWorkbenchProcesses >> evaluationResults [
	^ evaluationResults ifNil: [ evaluationResults := OrderedDictionary new ]
]

{ #category : 'processes' }
GtLFakeWorkbenchProcesses >> executablePathOf: aPid [
	^ (processes at: aPid ifAbsent: [ nil ])
		ifNotNil: [ :aProcess | aProcess command ifNotNil: [ :aCommand | aCommand executable ] ]
]

{ #category : 'long commands' }
GtLFakeWorkbenchProcesses >> exitFiles [
	^ exitFiles ifNil: [ exitFiles := Dictionary new ]
]

{ #category : 'image behaviour' }
GtLFakeWorkbenchProcesses >> exportDigestIn: aSessionDirectory [
	"The digest of the code the startup script loads, as it names it."

	| aScript aContents aKey anIndex |
	aScript := aSessionDirectory / 'startup.st'.
	aScript exists ifFalse: [ ^ nil ].
	aContents := aScript contents.
	aKey := 'loadedCodeDigest: '''.
	anIndex := aContents indexOfSubCollection: aKey.
	anIndex = 0 ifTrue: [ ^ nil ].
	^ (aContents allButFirst: anIndex + aKey size - 1) copyUpTo: $'
]

{ #category : 'image behaviour' }
GtLFakeWorkbenchProcesses >> failedLoadStatusOf: aProcess message: aString causedBy: anOperationId [
	"The status the startup script's failure handler writes when it cannot load or keep the workbench code: no start time, and the descriptor's startOperation as its cause."

	^ GtLImageStatus new
		identity: (GtLProcessIdentity pid: aProcess pid startTime: nil);
		step: 'Load the workbench code'
			state: #failed
			fatal: true
			message: aString;
		state: #failed;
		cause: anOperationId;
		yourself
]

{ #category : 'files' }
GtLFakeWorkbenchProcesses >> fileAtNativePath: aString in: aFileSystem [
	"A path as a host wrote it into a command: GtLExampleOtherHost writes C:\ paths (GtLExampleOtherFiles)."

	^ aFileSystem
		referenceTo: ((aString beginsWith: 'C:\')
				ifTrue: [ (aString allButFirst: 2) copyReplaceAll: '\' with: '/' ]
				ifFalse: [ aString ])
]

{ #category : 'accessing' }
GtLFakeWorkbenchProcesses >> fileSystem [
	^ fileSystem ifNil: [ FileSystem disk ]
]

{ #category : 'accessing' }
GtLFakeWorkbenchProcesses >> fileSystem: aFileSystem [
	fileSystem := aFileSystem
]

{ #category : 'processes' }
GtLFakeWorkbenchProcesses >> groupMembersOf: anIdentity [
	"As the real processes service for a real process; my fake processes have no groups of their own."

	(realPids includes: anIdentity pid)
		ifTrue: [ ^ realProcesses groupMembersOf: anIdentity ].
	^ #()
]

{ #category : 'simulating' }
GtLFakeWorkbenchProcesses >> holdPortByForeignProcess: aPort [
	foreignPorts add: aPort
]

{ #category : 'ports' }
GtLFakeWorkbenchProcesses >> holdPortWithoutAccepting: aPort [
	self unacceptingPorts add: aPort
]

{ #category : 'querying' }
GtLFakeWorkbenchProcesses >> holds: aFakeProcess [
	"Whether aFakeProcess still runs: a crash or a kill removes it."

	^ aFakeProcess notNil
		and: [ (processes at: aFakeProcess pid ifAbsent: [ nil ]) == aFakeProcess ]
]

{ #category : 'testing' }
GtLFakeWorkbenchProcesses >> holdsFilesOf: aFileSystem [
	^ true
]

{ #category : 'running' }
GtLFakeWorkbenchProcesses >> identityOf: aPid [
	(realPids includes: aPid) ifTrue: [ ^ realProcesses identityOf: aPid ].
	^ (processes at: aPid ifAbsent: [ nil ])
		ifNotNil: [ :aProcess | aProcess identity ]
]

{ #category : 'accessing' }
GtLFakeWorkbenchProcesses >> imageBehavior [
	^ imageBehavior
]

{ #category : 'simulation' }
GtLFakeWorkbenchProcesses >> imageBehavior: aSymbol [
	"#ready, #failsStartup, #neverReady, #hangsInItsLastStartupStep (its status says starting, with its last startup step running, and stays so), #startupPending (alive, but its startup has not run: no lock, no status), #unresponsive, #exitsAtOnce, #failsLoadingTheCode, #reportsAnEarlierProcessWithItsPid, #reportsAnEarlierStart (a ready status whose cause is another Start) or #restoresABlockedEvaluation"

	imageBehavior := aSymbol
]

{ #category : 'private' }
GtLFakeWorkbenchProcesses >> imageDirectoryOf: aCommand [
	^ (aCommand arguments
		detect: [ :each | each endsWith: '.image' ]
		ifNone: [ nil ])
		ifNil: [ aCommand workingDirectory / 'image' ]
		ifNotNil: [ :aPath | (self fileAtNativePath: aPath in: aCommand workingDirectory fileSystem) parent ]
]

{ #category : 'querying' }
GtLFakeWorkbenchProcesses >> imageHoldingPort: aPort [
	^ processes values
		detect: [ :each | each kind = #image and: [ each ports includes: aPort ] ]
		ifNone: [ nil ]
]

{ #category : 'images' }
GtLFakeWorkbenchProcesses >> imagePackageNames [
	"The packages the spawned images have before their startup script runs: by default those an agent image loads of the workbench (GtLWorkbenchPackages class>>agentImagePackageNames) when they have workbench code (imageRunClass:), else none."

	^ imagePackageNames
		ifNil: [ imageRunClass ifNil: [ #() ] ifNotNil: [ GtLWorkbenchPackages agentImagePackageNames ] ]
]

{ #category : 'images' }
GtLFakeWorkbenchProcesses >> imagePackageNames: aCollection [
	imagePackageNames := aCollection
]

{ #category : 'behaviours' }
GtLFakeWorkbenchProcesses >> imageRunClass: aFakeRunClassOrNil [
	"The workbench code the spawned images have before their startup script runs, as the GtLStartupRun class they hold (GtLFakeImageRunClass); nil, the default, is an image without workbench code, as a GT release from before the workbench."

	imageRunClass := aFakeRunClassOrNil
]

{ #category : 'initialization' }
GtLFakeWorkbenchProcesses >> initialize [
	super initialize.
	processes := OrderedDictionary new.
	nextPid := 1000.
	commands := OrderedCollection new.
	imageBehavior := #ready.
	agentBehavior := #starts.
	longBehavior := #succeeds.
	foreignPorts := Set new.
	realProcesses := GtLHost current processes.
	realPids := Set new.
	lateWrappers := OrderedCollection new
]

{ #category : 'simulation' }
GtLFakeWorkbenchProcesses >> isPlainValueJson: aString [
	| aDictionary |
	aDictionary := [ STONJSON fromString: aString ]
			on: Error
			do: [ :anError | anError return: nil ].
	^ aDictionary isDictionary
		and: [ aDictionary size = 1
				and: [ (aDictionary includesKey: 'value') or: [ aDictionary includesKey: 'notPlain' ] ] ]
]

{ #category : 'simulation' }
GtLFakeWorkbenchProcesses >> isPlainValueRequest: aSourceString [
	^ aSourceString includesSubstring: '''notPlain'''
]

{ #category : 'querying' }
GtLFakeWorkbenchProcesses >> isPortHeld: aPort [
	^ (foreignPorts includes: aPort)
		or: [ (self unacceptingPorts includes: aPort)
				or: [ processes anySatisfy: [ :each | each ports includes: aPort ] ] ]
]

{ #category : 'images' }
GtLFakeWorkbenchProcesses >> loadedPackageNames [
	"The packages the startup script of the last image start loaded."

	^ loadedPackageNames
]

{ #category : 'behaviours' }
GtLFakeWorkbenchProcesses >> longBehavior: aSymbol [
	"#succeeds, #fails or #hangs"

	longBehavior := aSymbol
]

{ #category : 'processes' }
GtLFakeWorkbenchProcesses >> newChildOf: aFakeProcess kind: aKind [
	^ (self newProcess: aKind command: nil)
		parentPid: aFakeProcess pid;
		yourself
]

{ #category : 'simulating' }
GtLFakeWorkbenchProcesses >> newProcess: aKind command: aCommand [
	nextPid := nextPid + 1.
	^ processes
		at: nextPid
		put: (GtLFakeProcess
				identity: (GtLProcessIdentity
						pid: nextPid
						startTime: 'fake start ' , nextPid printString)
				kind: aKind
				command: aCommand)
]

{ #category : 'processes' }
GtLFakeWorkbenchProcesses >> pidsHolding: theFiles [
	| thePaths |
	thePaths := theFiles collect: [ :each | each fullName ].
	^ (processes values
		select: [ :each | each openFiles anySatisfy: [ :aPath | thePaths includes: aPath ] ])
		collect: [ :each | each pid ]
]

{ #category : 'simulation' }
GtLFakeWorkbenchProcesses >> plainValueAnswerOf: anAnswer [
	(anAnswer isString and: [ self isPlainValueJson: anAnswer ])
		ifTrue: [ ^ anAnswer ].
	^ [ STONJSON
		toString: (Dictionary new
				at: 'value' put: anAnswer;
				yourself) ]
		on: Error
		do: [ :anError | 
			anError
				return: (STONJSON
						toString: (Dictionary new
								at: 'notPlain' put: anAnswer class name asString;
								yourself)) ]
]

{ #category : 'processes' }
GtLFakeWorkbenchProcesses >> processArguments [
	| theArguments |
	theArguments := Dictionary new.
	processes values
		do: [ :each | 
			each command
				ifNotNil: [ :aCommand | 
					theArguments
						at: each pid
						put: (' ' join: {aCommand executable} , aCommand arguments asArray) ] ].
	^ theArguments
]

{ #category : 'accessing' }
GtLFakeWorkbenchProcesses >> processes [
	^ processes
]

{ #category : 'querying' }
GtLFakeWorkbenchProcesses >> processesOfKind: aSymbol [
	^ processes values select: [ :each | each kind = aSymbol ]
]

{ #category : 'programs' }
GtLFakeWorkbenchProcesses >> programFor: aCommand [
	^ self programs detect: [ :each | each handles: aCommand ] ifNone: [ nil ]
]

{ #category : 'programs' }
GtLFakeWorkbenchProcesses >> programs [
	^ programs
		ifNil: [ programs := OrderedCollection
					with: GtLFakeCopyProgram new
					with: GtLFakeDownloadProgram new ]
]

{ #category : 'simulation' }
GtLFakeWorkbenchProcesses >> registeredAnswerFor: aSourceString [
	"An evaluation no example registered an answer for answers true, but Refresh configuration's: the fake agent image has nothing to write again, so it answers no rows."

	self evaluationResults
		keysAndValuesDo: [ :aKey :aValue | 
			(aSourceString includesSubstring: aKey)
				ifTrue: [ ^ aValue isBlock ifTrue: [ aValue value: aSourceString ] ifFalse: [ aValue ] ] ].
	(aSourceString includesSubstring: 'rewriteAgentConfigurationDryRun:')
		ifTrue: [ ^ '[]' ].
	^ true
]

{ #category : 'image behaviour' }
GtLFakeWorkbenchProcesses >> restoredProcessesIn: aSessionDirectory from: aState to: aNewState [
	| aStatus theNames |
	aStatus := GtLImageStatus readFromDirectory: aSessionDirectory.
	theNames := (aStatus restoredProcesses
			select: [ :each | (each at: 'state') = aState ])
			collect: [ :each | 
				each at: 'state' put: aNewState.
				each at: 'name' ].
	aStatus writeToDirectory: aSessionDirectory.
	theNames ifEmpty: [ ^ 'no restored process is ' , aState ].
	^ aNewState , ' ' , theNames size printString , ': ' , (', ' join: theNames)
]

{ #category : 'simulating' }
GtLFakeWorkbenchProcesses >> reusePid: aPid [
	^ (processes
		at: aPid
		put: (GtLFakeProcess
				identity: (GtLProcessIdentity
						pid: aPid
						startTime: 'reused by another program')
				kind: #other
				command: nil)) identity
]

{ #category : 'simulation' }
GtLFakeWorkbenchProcesses >> rewriteAsANewerImageIn: aSessionDirectory [
	"What a newer image writes for the workbench image, under the contract's rule: newer formats, additive keys, no shape changed; its agent folder manifest says that format 1 readers may write it."

	| aStatusFile aStatus theContract aSpec aManifestFile aManifest |
	aStatusFile := aSessionDirectory / GtLImageStatus fileName.
	aStatus := (GtLAtomicFile on: aStatusFile) readJson.
	theContract := GtLImageContract current statusDictionary.
	theContract
		keysAndValuesDo: [ :aKey :aVersion | theContract at: aKey put: aVersion + 1 ].
	theContract at: 'telemetry' put: 1.
	aStatus
		at: 'protocolVersion' put: GtLImageStatus protocolVersion + 1;
		at: 'descriptorFormat' put: GtLWorkSessionDescriptor currentFormatVersion + 1;
		at: 'contract' put: theContract;
		at: 'newerImageNote' put: 'kept'.
	(aStatus at: 'steps') do: [ :each | each at: 'newerStepKey' put: 'kept' ].
	(GtLAtomicFile on: aStatusFile) writeJson: aStatus.
	aSpec := (GtLWorkSessionDescriptor readFromDirectory: aSessionDirectory) spec.
	aSpec agentFolder ifNil: [ ^ self ].
	aManifestFile := (aSessionDirectory fileSystem referenceTo: aSpec agentFolder)
			/ GtLImageAgentFolderRecord fileName.
	aManifestFile exists ifFalse: [ ^ self ].
	aManifest := (GtLAtomicFile on: aManifestFile) readJson.
	aManifest
		at: 'formatVersion' put: GtLImageAgentFolderRecord jsonFormat version + 1;
		at: 'compatibleFormat' put: GtLImageAgentFolderRecord jsonFormat version;
		at: 'newerImageNote' put: 'kept'.
	(aManifest at: 'records') do: [ :each | each at: 'newerRecordKey' put: 'kept' ].
	(GtLAtomicFile on: aManifestFile) writeJson: aManifest
]

{ #category : 'simulation' }
GtLFakeWorkbenchProcesses >> shortOutputs [
	^ shortOutputs ifNil: [ shortOutputs := OrderedDictionary new ]
]

{ #category : 'running' }
GtLFakeWorkbenchProcesses >> startAgent: aWrapper command: aCommand [
	| aLaunchId aProcess aPidFile |
	agentBehavior = #real ifTrue: [ ^ self startRealAgent: aCommand ].
	agentBehavior = #noPidFile
		ifTrue: [ ^ (self newProcess: #terminal command: aCommand) identity ].
	agentBehavior = #late
		ifTrue: [ lateWrappers add: aWrapper -> aCommand.
			^ (self newProcess: #terminal command: aCommand) identity ].
	aLaunchId := (aWrapper basename copyAfter: $-) copyUpTo: $..
	aProcess := self newProcess: #agent command: aCommand.
	aProcess identity launchId: aLaunchId.
	aPidFile := aWrapper parent / ('run-' , aLaunchId , '.pid').
	aPidFile
		ensureDelete;
		writeStreamDo: [ :aStream | aStream nextPutAll: aProcess pid printString ].
	agentBehavior = #exitsAtOnce ifTrue: [ processes removeKey: aProcess pid ].
	^ aProcess identity
]

{ #category : 'running' }
GtLFakeWorkbenchProcesses >> startImage: aCommand [
	"As exec(2): a missing VM or one without the execute bit does not start; a relative VM path is resolved in the working directory. A ready image has run its startup, which wrote its agent configuration when its spec says so."

	| aDirectory aProcess aVm aStatus |
	aVm := ((aCommand executable beginsWith: '/')
			or: [ aCommand executable beginsWith: 'C:\' ])
			ifTrue: [ self fileAtNativePath: aCommand executable in: self fileSystem ]
			ifFalse: [ (aCommand workingDirectory ifNil: [ self fileSystem workingDirectory ])
					resolveString: aCommand executable ].
	aVm exists
		ifFalse: [ ^ self
				error: 'could not start ' , aCommand executable , ': No such file or directory' ].
	aVm permissions ownerExecute
		ifFalse: [ ^ self error: 'could not start ' , aCommand executable , ': Permission denied' ].
	imageBehavior = #exitsAtOnce
		ifTrue: [ ^ GtLProcessIdentity pid: (nextPid := nextPid + 1) startTime: nil ].
	aDirectory := aCommand workingDirectory.
	aProcess := self newProcess: #image command: aCommand.
	aProcess identity vmSessionId: 'vm-' , aProcess pid printString.
	aProcess imageDirectory: (self imageDirectoryOf: aCommand) fullName.
	imageBehavior = #startupPending ifTrue: [ ^ aProcess identity ].
	imageBehavior = #neverReady ifTrue: [ ^ aProcess identity ].
	imageBehavior = #unresponsive ifTrue: [ aProcess beHanging ].
	aStatus := self statusOfImage: aProcess startedFrom: aDirectory.
	imageBehavior = #hangsInItsLastStartupStep
		ifTrue: [ aStatus state: #starting.
			aStatus steps last at: 'state' put: 'running'.
			aStatus writeToDirectory: aDirectory.
			^ aProcess identity ].
	aStatus writeToDirectory: aDirectory.
	writesNewerFiles == true ifTrue: [ self rewriteAsANewerImageIn: aDirectory ].
	^ aProcess identity
]

{ #category : 'agents' }
GtLFakeWorkbenchProcesses >> startLateAgents [
	"What the wrappers do when Terminal runs them late: write the pid file, then exit if the launch was given up (its cancelled marker exists), else exec the agent. Answers the identities of the agents that run."

	| theStarted |
	theStarted := OrderedCollection new.
	lateWrappers
		do: [ :each | 
			| aLaunchId aProcess aPidFile |
			aLaunchId := (each key basename copyAfter: $-) copyUpTo: $..
			aProcess := self newProcess: #agent command: each value.
			aProcess identity launchId: aLaunchId.
			aPidFile := each key parent / ('run-' , aLaunchId , '.pid').
			aPidFile
				ensureDelete;
				writeStreamDo: [ :aStream | aStream nextPutAll: aProcess pid printString ].
			(each key parent / ('cancelled-' , aLaunchId)) exists
				ifTrue: [ aPidFile ensureDelete.
					processes removeKey: aProcess pid ]
				ifFalse: [ theStarted add: aProcess identity ] ].
	lateWrappers removeAll.
	^ theStarted asArray
]

{ #category : 'running' }
GtLFakeWorkbenchProcesses >> startRealAgent: aCommand [
	| anIdentity |
	aCommand executable = '/usr/bin/osascript'
		ifTrue: [ self error: 'examples never open a real terminal' ].
	anIdentity := realProcesses spawnDetached: aCommand.
	realPids add: anIdentity pid.
	^ anIdentity
]

{ #category : 'processes' }
GtLFakeWorkbenchProcesses >> startTimeOf: aPid [
	aPid = self currentProcessId ifTrue: [ ^ 'workbench image started' ].
	^ super startTimeOf: aPid
]

{ #category : 'images' }
GtLFakeWorkbenchProcesses >> startupRunOf: aProcess in: aSessionDirectory [
	"The agent image's startup of this process's VM session, on my host and a fake agent image environment: its servers are recorded, not opened; its Epicea log is off, so it records no baseline of its own (the examples of the session's own work write theirs) and its status begins with the row that says so; it writes its Beacon file only when agentImagesWriteBeaconLogs was asked. Each image's startups are its own, apart from the image's own and from those of my other images (startupRuns)."

	^ self startupRuns
		add: (GtLStartupRun new
				descriptor: (GtLWorkSessionDescriptor readFromDirectory: aSessionDirectory);
				sessionDirectory: aSessionDirectory;
				vmSessionId: aProcess identity vmSessionId;
				processIdentity: aProcess identity;
				host: self host;
				imageEnvironment: (GtLFakeAgentImageEnvironment new
						epiceaLogAccess: (GtLFakeEpiceaLogAccess new
								beOff;
								yourself);
						beaconObserverClass: (agentImagesWriteBeaconLogs == true
								ifTrue: [ Smalltalk globals at: #GtLBeaconObserver ifAbsent: [ nil ] ]
								ifFalse: [ nil ]);
						yourself);
				scope: GtLStartupScope new;
				yourself)
]

{ #category : 'image behaviour' }
GtLFakeWorkbenchProcesses >> startupRuns [
	"The startups of the images I spawned, each with startups of its own (a GtLStartupScope), as a separate image has."

	^ startupRuns ifNil: [ startupRuns := OrderedCollection new ]
]

{ #category : 'images' }
GtLFakeWorkbenchProcesses >> statusOfImage: aProcess startedFrom: aSessionDirectory [
	"The status the agent image writes: the code policy block of its startup.st decides which code it runs (applyCodePolicyTo:in:), then the agent image's own startup runs, as an operation of the agent image with a fake image environment (startupRunOf:in:), so every example that starts an image goes through it: its steps, its agent configuration writer, its journal and its status, whose cause is the descriptor's startOperation. Image behaviours change the status afterwards: #reportsAnEarlierStart leaves the ready status of an earlier Start of this very process, #failsStartup fails the first step."

	| aDescriptor aCause aCode aRun aStatus |
	aDescriptor := GtLWorkSessionDescriptor readFromDirectory: aSessionDirectory.
	aCause := aDescriptor startOperation.
	imageBehavior = #failsLoadingTheCode
		ifTrue: [ ^ self
				failedLoadStatusOf: aProcess
				message: 'simulated load failure'
				causedBy: aCause ].
	aCode := GtLImageStatus new.
	[ self applyCodePolicyTo: aCode in: aSessionDirectory ]
		on: Error
		do: [ :anError | 
			^ self
				failedLoadStatusOf: aProcess
				message: anError messageText
				causedBy: aCause ].
	aRun := self startupRunOf: aProcess in: aSessionDirectory.
	aRun runOnce.
	aStatus := aRun status.
	aStatus
		codeVersion: aCode codeVersion;
		codeDigest: aCode codeDigest;
		imageDirectory: aProcess imageDirectory.
	imageBehavior = #reportsAnEarlierProcessWithItsPid
		ifTrue: [ aStatus
				identity: (GtLProcessIdentity pid: aProcess pid startTime: 'an earlier start') ].
	imageBehavior = #reportsAnEarlierStart
		ifTrue: [ aStatus cause: 'an earlier start' ].
	imageBehavior = #failsStartup
		ifTrue: [ aStatus
				step: aDescriptor spec startupSteps first label
				state: #failed
				fatal: true
				message: 'simulated failure'.
			aStatus state: #failed ].
	imageBehavior = #restoresABlockedEvaluation
		ifTrue: [ aStatus restoredProcesses: {self blockedEvaluationDescription}.
			self answerRestoredProcessRequestsIn: aSessionDirectory ].
	aProcess
		ports: (imageBehavior = #servesNoControlChannel
				ifTrue: [ #() ]
				ifFalse: [ aStatus boundPorts values asArray ]).
	^ aStatus
]

{ #category : 'behaviours' }
GtLFakeWorkbenchProcesses >> termReached: aFakeProcess [
	(termHooks ifNil: [ ^ self ]) at: aFakeProcess pid ifPresent: [ :aBlock | aBlock value ]
]

{ #category : 'running' }
GtLFakeWorkbenchProcesses >> treeOf: anIdentity [
	"As the real processes service: only while anIdentity is still the process it names, its tree by identity."

	| theTree aQueue |
	(realPids includes: anIdentity pid)
		ifTrue: [ theTree := realProcesses treeOf: anIdentity.
			realPids addAll: (theTree collect: [ :each | each pid ]).
			^ theTree ].
	(anIdentity isAliveIn: self) ifFalse: [ ^ #() ].
	theTree := OrderedCollection with: anIdentity.
	aQueue := OrderedCollection with: anIdentity pid.
	[ aQueue isEmpty ]
		whileFalse: [ (self childrenOf: aQueue removeFirst)
				do: [ :each | 
					theTree add: each identity.
					aQueue add: each pid ] ].
	^ theTree
]

{ #category : 'ports' }
GtLFakeWorkbenchProcesses >> unacceptingPorts [
	^ unacceptingPorts ifNil: [ unacceptingPorts := Set new ]
]

{ #category : 'behaviours' }
GtLFakeWorkbenchProcesses >> whenTermReaches: aFakeProcess do: aBlock [
	"aBlock runs each time aFakeProcess gets TERM, as a script that ignores TERM and goes on with its next command (it may start a new child then)."

	(termHooks ifNil: [ termHooks := Dictionary new ]) at: aFakeProcess pid put: aBlock
]

{ #category : 'processes' }
GtLFakeWorkbenchProcesses >> workingDirectoryOf: aPid [
	^ (processes at: aPid ifAbsent: [ ^ nil ]) command
		ifNotNil: [ :aCommand | aCommand workingDirectory ifNotNil: [ :aDirectory | aDirectory fullName ] ]
]

{ #category : 'running' }
GtLFakeWorkbenchProcesses >> wrapperFileOf: aCommand [
	"A terminal names the wrapper inside its script lines, a detached launch or a client terminal runs it with sh: either way an argument holds the wrapper's full path, on the examples' file system. No log file is assumed."

	| anArgument aPath |
	anArgument := aCommand arguments
			detect: [ :each | each includesSubstring: 'launch-' ]
			ifNone: [ ^ nil ].
	aPath := (anArgument includes: $')
			ifTrue: [ (anArgument copyAfter: $') copyUpTo: $' ]
			ifFalse: [ anArgument ].
	^ self fileSystem referenceTo: aPath
]

{ #category : 'long commands' }
GtLFakeWorkbenchProcesses >> wrapperOf: aPid endedBy: aSignalName [
	"The real long-command wrapper is `sh -c 'cmd; echo $? > exit'`: the tree signal stops the command first, so the wrapper writes the command's status, 128 + the signal number (live check 19:09: 143)."

	(self exitFiles removeKey: aPid ifAbsent: [ nil ])
		ifNotNil: [ :anExitFile | 
			(anExitFile exists and: [ anExitFile contents trimBoth notEmpty ])
				ifFalse: [ anExitFile
						ensureDelete;
						writeStreamDo: [ :aStream | aStream nextPutAll: (aSignalName = 'KILL' ifTrue: [ '137' ] ifFalse: [ '143' ]) ] ] ]
]
