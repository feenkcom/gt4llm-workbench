"
I simulate the operating system for examples: spawning an image writes its status file and holds its ports; opening a terminal or a detached wrapper writes the agent's pid file; long commands write their exit file. Behaviours make images fail or hang, agents not start, long commands hang. With the agent behaviour #real, agent wrappers run as real processes.
"
Class {
	#name : 'GtLFakeProcessRunner',
	#superclass : 'GtLProcessRunner',
	#instVars : [
		'processes',
		'nextPid',
		'commands',
		'imageBehavior',
		'agentBehavior',
		'longBehavior',
		'foreignPorts',
		'realRunner',
		'realPids',
		'evaluationResults',
		'fileSystem',
		'programs',
		'freeBytes',
		'exitFiles',
		'shortOutputs',
		'lateWrappers',
		'unacceptingPorts',
		'imageRunClass',
		'writesNewerFiles',
		'imagePackageNames',
		'loadedPackageNames'
	],
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
}

{ #category : 'installations' }
GtLFakeProcessRunner class >> createInstallationIn: aDirectory [
	| aVm |
	(aDirectory / 'GlamorousToolkit.app' / 'Contents' / 'MacOS')
		ensureCreateDirectory.
	aVm := (aDirectory / 'GlamorousToolkit.app' / 'Contents' / 'MacOS'
			/ 'GlamorousToolkit-cli') ensureCreateFile.
	aVm fileSystem store gtlMakeExecutable: aVm path.
	(aDirectory / 'GlamorousToolkit.image') ensureCreateFile.
	^ aDirectory
]

{ #category : 'ports' }
GtLFakeProcessRunner >> acceptsConnectionsOn: aPort [
	^ (self isPortHeld: aPort) and: [ (self unacceptingPorts includes: aPort) not ]
]

{ #category : 'programs' }
GtLFakeProcessRunner >> addProgram: aFakeProgram [
	self programs addFirst: aFakeProgram.
	^ aFakeProgram
]

{ #category : 'behaviours' }
GtLFakeProcessRunner >> agentBehavior: aSymbol [
	"#starts, #noPidFile, #late (the wrapper runs only at startLateAgents), #exitsAtOnce or #real (detached wrappers run as real processes)"

	agentBehavior := aSymbol
]

{ #category : 'simulation' }
GtLFakeProcessRunner >> answer: anObject toEvaluationsIncluding: aString [
	"The fake control channels of my images answer anObject to a source containing aString."

	self evaluationResults at: aString put: anObject
]

{ #category : 'simulation' }
GtLFakeProcessRunner >> answer: anOutputString toShortCommandsIncluding: anArgumentsString [
	"A short command whose arguments, joined by spaces, include anArgumentsString prints anOutputString (git status, git rev-list)."

	self shortOutputs at: anArgumentsString put: anOutputString
]

{ #category : 'image behaviour' }
GtLFakeProcessRunner >> answerRestoredProcessRequestsIn: aSessionDirectory [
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
GtLFakeProcessRunner >> applyCodeSyncTo: aStatus in: aSessionDirectory [
	"The code sync block of the written startup.st, with the image's code (imageRunClass:) and packages (imagePackageNames:), as the script runs it: the packages it loads are recorded (loadedPackageNames); loaded workbench code runs as the manager's, kept code as the image's own; a refusal signals its reason."

	| theNames |
	theNames := (self codeSyncBlockIn: aSessionDirectory)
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

{ #category : 'behaviours' }
GtLFakeProcessRunner >> beNewerSessionImage [
	"The spawned images are of a newer GT release with newer workbench code of their own: their code version is one above the manager's, and their status and agent folder manifest are of newer formats with additive keys only (rewriteAsANewerImageIn:)."

	imageRunClass := GtLFakeVersionedImageRunClass
			version: GtLStartupRun codeVersion + 1.
	writesNewerFiles := true
]

{ #category : 'images' }
GtLFakeProcessRunner >> blockedEvaluationDescription [
	"As a saved image's startup run describes a channel request that waited on a semaphore when the image was saved."

	^ OrderedDictionary new
		at: 'name' put: 'agent request';
		at: 'priority' put: 40;
		at: 'frames' put: #('Semaphore>>wait' 'UndefinedObject>>DoIt');
		at: 'state' put: 'running';
		yourself
]

{ #category : 'processes' }
GtLFakeProcessRunner >> childrenOf: aPid [
	^ processes values select: [ :each | each parentPid = aPid ]
]

{ #category : 'image behaviour' }
GtLFakeProcessRunner >> codeSyncBlockIn: aSessionDirectory [
	"The block the written startup.st evaluates to know which packages to load (GtLStartupScript>>codeSyncSource), taken from the script's text."

	| anAssignment |
	anAssignment := (RBParser
			parseExpression: (aSessionDirectory / 'startup.st') contents) allChildren
			detect: [ :each | each isAssignment and: [ each variable name asString = 'thePackagesToLoad' ] ]
			ifNone: [ ^ self error: 'startup.st asks no code sync which packages to load' ].
	^ self class compiler evaluate: anAssignment value receiver sourceCode
]

{ #category : 'accessing' }
GtLFakeProcessRunner >> commands [
	^ commands
]

{ #category : 'simulating' }
GtLFakeProcessRunner >> crash: anIdentity [
	processes removeKey: anIdentity pid ifAbsent: [ nil ]
]

{ #category : 'processes' }
GtLFakeProcessRunner >> endProcess: aFakeProcess [
	(self childrenOf: aFakeProcess pid) do: [ :each | self endProcess: each ].
	processes removeKey: aFakeProcess pid ifAbsent: [ nil ]
]

{ #category : 'simulation' }
GtLFakeProcessRunner >> evaluationResultFor: aSourceString [
	"An answer may be a block: it plays the image's side with the source it got."

	self evaluationResults
		keysAndValuesDo: [ :aKey :aValue | 
			(aSourceString includesSubstring: aKey)
				ifTrue: [ ^ aValue isBlock ifTrue: [ aValue value: aSourceString ] ifFalse: [ aValue ] ] ].
	^ true
]

{ #category : 'simulation' }
GtLFakeProcessRunner >> evaluationResults [
	^ evaluationResults ifNil: [ evaluationResults := OrderedDictionary new ]
]

{ #category : 'long commands' }
GtLFakeProcessRunner >> exitFiles [
	^ exitFiles ifNil: [ exitFiles := Dictionary new ]
]

{ #category : 'image behaviour' }
GtLFakeProcessRunner >> exportDigestIn: aSessionDirectory [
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
GtLFakeProcessRunner >> failedLoadStatusOf: aProcess message: aString [
	"The status the startup script writes when it cannot load or keep the workbench code."

	^ GtLImageStatus new
		identity: (GtLProcessIdentity pid: aProcess pid startTime: nil);
		step: 'Load the workbench code'
			state: #failed
			fatal: true
			message: aString;
		state: #failed;
		yourself
]

{ #category : 'accessing' }
GtLFakeProcessRunner >> fileSystem [
	^ fileSystem ifNil: [ FileSystem disk ]
]

{ #category : 'accessing' }
GtLFakeProcessRunner >> fileSystem: aFileSystem [
	fileSystem := aFileSystem
]

{ #category : 'files' }
GtLFakeProcessRunner >> freeBytes: anInteger [
	freeBytes := anInteger
]

{ #category : 'files' }
GtLFakeProcessRunner >> freeBytesAt: aDirectory [
	commands
		add: (GtLCommand
				executable: '/bin/df'
				arguments: {'-k'.
						aDirectory fullName}).
	^ freeBytes ifNil: [ 100 * 1024 * 1024 * 1024 ]
]

{ #category : 'simulating' }
GtLFakeProcessRunner >> holdPortByForeignProcess: aPort [
	foreignPorts add: aPort
]

{ #category : 'ports' }
GtLFakeProcessRunner >> holdPortWithoutAccepting: aPort [
	self unacceptingPorts add: aPort
]

{ #category : 'running' }
GtLFakeProcessRunner >> identityOf: aPid [
	(realPids includes: aPid) ifTrue: [ ^ realRunner identityOf: aPid ].
	^ (processes at: aPid ifAbsent: [ nil ])
		ifNotNil: [ :aProcess | aProcess identity ]
]

{ #category : 'accessing' }
GtLFakeProcessRunner >> imageBehavior [
	^ imageBehavior
]

{ #category : 'behaviours' }
GtLFakeProcessRunner >> imageBehavior: aSymbol [
	"#ready, #failsStartup, #neverReady, #startupPending (alive, but its startup has not run: no lock, no status), #unresponsive or #exitsAtOnce"

	imageBehavior := aSymbol
]

{ #category : 'private' }
GtLFakeProcessRunner >> imageDirectoryOf: aCommand [
	^ (aCommand arguments
		detect: [ :each | each endsWith: '.image' ]
		ifNone: [ nil ])
		ifNil: [ aCommand workingDirectory / 'image' ]
		ifNotNil: [ :aPath | (aCommand workingDirectory fileSystem referenceTo: aPath) parent ]
]

{ #category : 'querying' }
GtLFakeProcessRunner >> imageHoldingPort: aPort [
	^ processes values
		detect: [ :each | each kind = #image and: [ each ports includes: aPort ] ]
		ifNone: [ nil ]
]

{ #category : 'images' }
GtLFakeProcessRunner >> imagePackageNames [
	"The packages the spawned images have before their startup script runs: by default the workbench's own when they have workbench code (imageRunClass:), else none."

	^ imagePackageNames
		ifNil: [ imageRunClass
				ifNil: [ #() ]
				ifNotNil: [ {GtLStartupRun package name asString.
						GtLWorkbench package name asString} ] ]
]

{ #category : 'images' }
GtLFakeProcessRunner >> imagePackageNames: aCollection [
	imagePackageNames := aCollection
]

{ #category : 'behaviours' }
GtLFakeProcessRunner >> imageRunClass: aFakeRunClassOrNil [
	"The workbench code the spawned images have before their startup script runs, as the GtLStartupRun class they hold (GtLFakeImageRunClass); nil, the default, is an image without workbench code, as a GT release from before the workbench."

	imageRunClass := aFakeRunClassOrNil
]

{ #category : 'initialization' }
GtLFakeProcessRunner >> initialize [
	super initialize.
	processes := OrderedDictionary new.
	nextPid := 1000.
	commands := OrderedCollection new.
	imageBehavior := #ready.
	agentBehavior := #starts.
	longBehavior := #succeeds.
	foreignPorts := Set new.
	realRunner := GtLProcessRunner new.
	realPids := Set new.
	lateWrappers := OrderedCollection new
]

{ #category : 'querying' }
GtLFakeProcessRunner >> isPortHeld: aPort [
	^ (foreignPorts includes: aPort)
		or: [ (self unacceptingPorts includes: aPort)
				or: [ processes anySatisfy: [ :each | each ports includes: aPort ] ] ]
]

{ #category : 'images' }
GtLFakeProcessRunner >> loadedPackageNames [
	"The packages the startup script of the last image start loaded."

	^ loadedPackageNames
]

{ #category : 'behaviours' }
GtLFakeProcessRunner >> longBehavior: aSymbol [
	"#succeeds, #fails or #hangs"

	longBehavior := aSymbol
]

{ #category : 'processes' }
GtLFakeProcessRunner >> newChildOf: aFakeProcess kind: aKind [
	^ (self newProcess: aKind command: nil)
		parentPid: aFakeProcess pid;
		yourself
]

{ #category : 'simulating' }
GtLFakeProcessRunner >> newProcess: aKind command: aCommand [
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
GtLFakeProcessRunner >> pidsHolding: theFiles [
	| thePaths |
	thePaths := theFiles collect: [ :each | each fullName ].
	^ (processes values
		select: [ :each | each openFiles anySatisfy: [ :aPath | thePaths includes: aPath ] ])
		collect: [ :each | each pid ]
]

{ #category : 'processes' }
GtLFakeProcessRunner >> processArguments [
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
GtLFakeProcessRunner >> processes [
	^ processes
]

{ #category : 'querying' }
GtLFakeProcessRunner >> processesOfKind: aSymbol [
	^ processes values select: [ :each | each kind = aSymbol ]
]

{ #category : 'programs' }
GtLFakeProcessRunner >> programFor: aCommand [
	^ self programs detect: [ :each | each handles: aCommand ] ifNone: [ nil ]
]

{ #category : 'programs' }
GtLFakeProcessRunner >> programs [
	^ programs
		ifNil: [ programs := OrderedCollection with: GtLFakeCopyProgram new ]
]

{ #category : 'image behaviour' }
GtLFakeProcessRunner >> restoredProcessesIn: aSessionDirectory from: aState to: aNewState [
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
GtLFakeProcessRunner >> reusePid: aPid [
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
GtLFakeProcessRunner >> rewriteAsANewerImageIn: aSessionDirectory [
	"What a newer image writes for the manager, under the contract's rule: newer formats, additive keys, no shape changed; its agent folder manifest says that format 1 readers may write it."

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

{ #category : 'running' }
GtLFakeProcessRunner >> runShort: aCommand [
	"Links are made and resolved by the real ln and realpath on the disk directories of the link examples. Without a set answer the fake answers as the real tools do on a clean state: ps rss a size, a count ('git rev-list --count') 0, anything else nothing."

	| theArguments |
	commands add: aCommand.
	(#('/bin/ln' '/bin/realpath') includes: aCommand executable)
		ifTrue: [ ^ realRunner runShort: aCommand ].
	theArguments := ' ' join: aCommand arguments.
	self shortOutputs
		keysAndValuesDo: [ :aKey :anOutput | 
			(theArguments includesSubstring: aKey)
				ifTrue: [ ^ GtLProcessResult
						command: aCommand
						exitCode: 0
						output: anOutput
						errorOutput: '' ] ].
	^ GtLProcessResult
		command: aCommand
		exitCode: 0
		output: ((aCommand arguments includes: 'rss=')
				ifTrue: [ '524288' ]
				ifFalse: [ (aCommand arguments includes: '--count') ifTrue: [ '0' ] ifFalse: [ '' ] ])
		errorOutput: ''
]

{ #category : 'running' }
GtLFakeProcessRunner >> sha256Of: aFile [
	^ (SHA256 hashMessage: aFile binaryReadStream upToEnd) hex
]

{ #category : 'simulation' }
GtLFakeProcessRunner >> shortOutputs [
	^ shortOutputs ifNil: [ shortOutputs := OrderedDictionary new ]
]

{ #category : 'running' }
GtLFakeProcessRunner >> signal: aSignalName pid: aPid [
	"One process, not its tree; a pid neither faked nor started for real is never signalled."

	| aProcess |
	(realPids includes: aPid)
		ifTrue: [ ^ realRunner signal: aSignalName pid: aPid ].
	aProcess := processes at: aPid ifAbsent: [ ^ self ].
	aProcess signals add: aSignalName.
	(aSignalName = 'KILL' or: [ aProcess isHanging not ])
		ifTrue: [ processes removeKey: aPid.
			self wrapperOf: aPid endedBy: aSignalName ]
]

{ #category : 'running' }
GtLFakeProcessRunner >> signal: aSignalName treeOf: anIdentity [
	"A hanging process ignores TERM. The signal reaches the whole tree, as the real runner's does."

	| aProcess |
	(realPids includes: anIdentity pid)
		ifTrue: [ ^ realRunner signal: aSignalName treeOf: anIdentity ].
	aProcess := processes at: anIdentity pid ifAbsent: [ ^ self ].
	(self childrenOf: aProcess pid)
		do: [ :each | self signal: aSignalName treeOf: each identity ].
	aProcess signals add: aSignalName.
	(aSignalName = 'KILL' or: [ aProcess isHanging not ])
		ifTrue: [ processes removeKey: anIdentity pid.
			self wrapperOf: anIdentity pid endedBy: aSignalName ]
]

{ #category : 'running' }
GtLFakeProcessRunner >> spawnDetached: aCommand [
	commands add: aCommand.
	(aCommand executable endsWith: 'GlamorousToolkit-cli')
		ifTrue: [ ^ self startImage: aCommand ].
	(self wrapperFileOf: aCommand)
		ifNotNil: [ :aWrapper | ^ self startAgent: aWrapper command: aCommand ].
	^ (self newProcess: #other command: aCommand) identity
]

{ #category : 'running' }
GtLFakeProcessRunner >> startAgent: aWrapper command: aCommand [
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
GtLFakeProcessRunner >> startImage: aCommand [
	"As exec(2): a missing VM or one without the execute bit does not start; a relative VM path is resolved in the working directory. A ready image has written its agent configuration when its spec says so."

	| aDirectory aProcess aVm aStatus |
	aVm := (aCommand executable beginsWith: '/')
			ifTrue: [ self fileSystem referenceTo: aCommand executable ]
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
	aStatus isFailed
		ifFalse: [ self
				writeAgentConfigurationIn: aDirectory
				status: aStatus
				vmSession: aProcess identity vmSessionId ].
	aStatus writeToDirectory: aDirectory.
	writesNewerFiles == true ifTrue: [ self rewriteAsANewerImageIn: aDirectory ].
	^ aProcess identity
]

{ #category : 'agents' }
GtLFakeProcessRunner >> startLateAgents [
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
GtLFakeProcessRunner >> startLong: aCommand exitCodeFile: anExitFile [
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
	aCommand executable = '/usr/bin/ditto'
		ifTrue: [ self class
				createInstallationIn: (anExitFile fileSystem referenceTo: aCommand arguments last) ].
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

{ #category : 'running' }
GtLFakeProcessRunner >> startRealAgent: aCommand [
	| anIdentity |
	aCommand executable = '/usr/bin/osascript'
		ifTrue: [ self error: 'examples never open a real terminal' ].
	anIdentity := realRunner spawnDetached: aCommand.
	realPids add: anIdentity pid.
	^ anIdentity
]

{ #category : 'images' }
GtLFakeProcessRunner >> statusOfImage: aProcess startedFrom: aSessionDirectory [
	| aSpec aStatus |
	imageBehavior = #failsLoadingTheCode
		ifTrue: [ ^ self failedLoadStatusOf: aProcess message: 'simulated load failure' ].
	aSpec := (GtLWorkSessionDescriptor readFromDirectory: aSessionDirectory) spec.
	aStatus := GtLImageStatus new.
	[ self applyCodeSyncTo: aStatus in: aSessionDirectory ]
		on: Error
		do: [ :anError | ^ self failedLoadStatusOf: aProcess message: anError messageText ].
	aStatus
		identity: (imageBehavior = #reportsAnEarlierProcessWithItsPid
				ifTrue: [ GtLProcessIdentity pid: aProcess pid startTime: 'an earlier start' ]
				ifFalse: [ aProcess identity ]);
		imageDirectory: aProcess imageDirectory.
	aSpec startupSteps
		do: [ :each | 
			aStatus
				step: each label
				state: #done
				fatal: each isFatal
				message: nil ].
	imageBehavior = #failsStartup
		ifTrue: [ aStatus
				step: aSpec startupSteps first label
				state: #failed
				fatal: true
				message: 'simulated failure'.
			^ aStatus
				state: #failed;
				yourself ].
	imageBehavior = #restoresABlockedEvaluation
		ifTrue: [ aStatus restoredProcesses: {self blockedEvaluationDescription}.
			self answerRestoredProcessRequestsIn: aSessionDirectory ].
	aSpec services do: [ :each | aStatus boundPorts at: each name put: each port ].
	aProcess
		ports: (imageBehavior = #servesNoControlChannel
				ifTrue: [ #() ]
				ifFalse: [ aSpec services collect: [ :each | each port ] ]).
	^ aStatus
		state: #ready;
		yourself
]

{ #category : 'running' }
GtLFakeProcessRunner >> treeOf: anIdentity [
	| theTree aQueue |
	(realPids includes: anIdentity pid)
		ifTrue: [ theTree := realRunner treeOf: anIdentity.
			realPids addAll: (theTree collect: [ :each | each pid ]).
			^ theTree ].
	(processes includesKey: anIdentity pid) ifFalse: [ ^ #() ].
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
GtLFakeProcessRunner >> unacceptingPorts [
	^ unacceptingPorts ifNil: [ unacceptingPorts := Set new ]
]

{ #category : 'processes' }
GtLFakeProcessRunner >> workingDirectoryOf: aPid [
	^ (processes at: aPid ifAbsent: [ ^ nil ]) command
		ifNotNil: [ :aCommand | aCommand workingDirectory ifNotNil: [ :aDirectory | aDirectory fullName ] ]
]

{ #category : 'running' }
GtLFakeProcessRunner >> wrapperFileOf: aCommand [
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
GtLFakeProcessRunner >> wrapperOf: aPid endedBy: aSignalName [
	"The real long-command wrapper is `sh -c 'cmd; echo $? > exit'`: the tree signal stops the command first, so the wrapper writes the command's status, 128 + the signal number (live check 19:09: 143)."

	(self exitFiles removeKey: aPid ifAbsent: [ nil ])
		ifNotNil: [ :anExitFile | 
			(anExitFile exists and: [ anExitFile contents trimBoth notEmpty ])
				ifFalse: [ anExitFile
						ensureDelete;
						writeStreamDo: [ :aStream | aStream nextPutAll: (aSignalName = 'KILL' ifTrue: [ '137' ] ifFalse: [ '143' ]) ] ] ]
]

{ #category : 'image behaviour' }
GtLFakeProcessRunner >> writeAgentConfigurationIn: aSessionDirectory status: anImageStatus vmSession: anId [
	"What the image's steps that write the agent configuration (GtLWriteAgentConfigurationStep) do at its start, in process, before the manager launches an agent, under the rule of a real start (GtLStartupRun>>markStep:failed:): a failure becomes the step's state with its message, and only a fatal one fails the start."

	| aDescriptor |
	aDescriptor := GtLWorkSessionDescriptor readFromDirectory: aSessionDirectory.
	(aDescriptor spec startupSteps
		select: [ :each | each isAgentConfigurationStep ])
		do: [ :aStep | 
			[ aStep
				writeWith: (GtLAgentConfigurationContext
						descriptor: aDescriptor
						sessionDirectory: aSessionDirectory
						boundPorts: anImageStatus boundPorts
						vmSessionId: anId) ]
				on: Error
				do: [ :anError | 
					anImageStatus
						step: aStep label
						state: #failed
						fatal: aStep isFatal
						message: anError messageText.
					aStep isFatal ifTrue: [ anImageStatus state: #failed ] ] ]
]
