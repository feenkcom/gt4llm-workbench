"
I am the startup of an agent image: I run the startup steps of its work session once per VM session, as one operation of the image, and I am what the workbench image reaches in the running image.

The image's startup script calls {{gtMethod:GtLAgentImageStartup class>>#runFromDescriptorFile:heartbeatPeriod:}} with the work session's session.json ({{gtClass:GtLWorkSessionDescriptor}}). {{gtMethod:GtLAgentImageStartup>>#run}} prepares the image and runs the spec's startup steps as one operation on {{gtClass:GtLAgentImageOperationTarget}}, planned by {{gtClass:GtLStartupPlanner}}; {{gtClass:GtLStartupStatusWriter}} writes startup-status.json ({{gtClass:GtLStartupStatus}}) after every step event, and logs/startup.jsonl. What I do to the image (servers, worlds, Epicea) goes through a {{gtClass:GtLAgentImageEnvironment}}.

Rules:
- One startup per VM session and session folder ({{gtMethod:GtLAgentImageStartup>>#runOnce}}): a second run runs no step and answers the first one's operation. A refused startup writes a failed status that says why and is not kept, so a later startup of the same VM session tries again.
- Ready means every fatal step is done; a fatal failure fails the startup and skips the remaining steps. The heartbeat and the watchdog ({{gtClass:GtLImageWatchdog}}) start only after a startup that was not refused.
- A single step the workbench image asks for ({{gtMethod:GtLAgentImageStartup>>#runSingle:causedBy:}}) runs as a run of its own and answers plain values; asked again with the same cause, also from an earlier VM session, it answers its first run, so a retried workbench step never runs twice.
- A service binds on its requested port or, when that is taken, on a free port of its kind's range in the port plan ({{gtMethod:GtLAgentImageStartup>>#candidatePortsFor:}}).
- The workbench image reaches me as {{gtMethod:GtLAgentImageStartup class>>#current}}, through the sources of my class side's protocol remote ({{gtClass:GtLRemoteSource}}); {{gtMethod:GtLAgentImageStartup class>>#codeVersion}} numbers what it relies on in this code.
- A run with a {{gtClass:GtLStartupScope}} of its own, as in an example, never stops or replaces the startup of the image it runs in.
"
Class {
	#name : 'GtLAgentImageStartup',
	#superclass : 'Object',
	#instVars : [
		'descriptor',
		'sessionDirectory',
		'status',
		'vmSessionId',
		'processIdentity',
		'logLines',
		'keptObjects',
		'scope',
		'portOverrides',
		'heartbeatProcess',
		'heartbeatPeriod',
		'host',
		'imageEnvironment',
		'environment',
		'target',
		'operation',
		'statusWriter',
		'beaconEmitter'
	],
	#classVars : [
		'Guard',
		'LoadedCodeDigest',
		'Scope'
	],
	#category : 'Gt4Llm-Workbench-AgentImage-Image',
	#package : 'Gt4Llm-Workbench-AgentImage',
	#tag : 'Image'
}

{ #category : 'accessing' }
GtLAgentImageStartup class >> baselineLabel [
	"The label of the status row that says why a start without the replay step recorded no Epicea baseline."

	^ 'Record the Epicea baseline'
]

{ #category : 'accessing' }
GtLAgentImageStartup class >> codeVersion [
	"The version of the image-side protocol of the agent-image packages: what the workbench image relies on in the image (the descriptor it reads, the status and the files it writes, the sources the workbench image evaluates through the channel). Raise it by one when that changes; the digest of the loaded code stays its identity (loadedCodeDigest). It compares the code of two images, so it only grows. Take it if newer compares it (GtLNewerCodePolicy), and Keep its own code keeps only code of GtLOwnCodePolicy class>>#oldestOwnCodeVersion or above; code that names no code version counts as 0."

	^ 7
]

{ #category : 'accessing' }
GtLAgentImageStartup class >> current [
	^ self scope current
]

{ #category : 'private' }
GtLAgentImageStartup class >> currentSends: aSelector with: theArguments [
	^ GtLRemoteSource
		to: 'GtLAgentImageStartup current'
		send: aSelector
		with: theArguments
]

{ #category : 'running' }
GtLAgentImageStartup class >> forDescriptorFile: aFile portOverrides: aDictionary heartbeatPeriod: aDuration [
	"A run of the descriptor that has not run yet: its identity is the current process as the host tells it (GtLHost class>>current)."

	| aRun |
	aRun := self new.
	^ aRun
		descriptor: (GtLWorkSessionDescriptor readFromDirectory: aFile parent);
		sessionDirectory: aFile parent;
		vmSessionId: Smalltalk session id asString;
		processIdentity: aRun host processes ownIdentity;
		portOverrides: aDictionary;
		heartbeatPeriod: aDuration;
		yourself
]

{ #category : 'private' }
GtLAgentImageStartup class >> forkedSourceOf: theStatements [
	^ '[ [ ' , theStatements
		, ' ] forkAt: Processor userBackgroundPriority. true ] value'
]

{ #category : 'accessing' }
GtLAgentImageStartup class >> guard [
	"Taken while a startup runs, so that two startups of one VM session and folder never run at once."

	^ Guard ifNil: [ Guard := Mutex new ]
]

{ #category : 'constants' }
GtLAgentImageStartup class >> heartbeatPeriod [
	^ 10 seconds
]

{ #category : 'accessing' }
GtLAgentImageStartup class >> loadedCodeDigest [
	^ LoadedCodeDigest
]

{ #category : 'accessing' }
GtLAgentImageStartup class >> loadedCodeDigest: aString [
	LoadedCodeDigest := aString
]

{ #category : 'remote' }
GtLAgentImageStartup class >> quitSourceAfterMilliseconds: aNumber [
	"The image quits without saving in a process of its own after aNumber milliseconds, so that its answer, true, reaches the workbench image first."

	^ self
		forkedSourceOf: (self waitSourceOf: aNumber) , '. '
				, (GtLRemoteSource
						to: 'Smalltalk'
						send: #snapshot:andQuit:
						with: #(false true))
]

{ #category : 'remote' }
GtLAgentImageStartup class >> resumeInterruptedSource [
	^ self watchdogSends: #resumeInterrupted
]

{ #category : 'remote' }
GtLAgentImageStartup class >> resumeRestoredProcessesSource [
	^ self currentSends: #resumeRestoredProcesses with: #()
]

{ #category : 'remote' }
GtLAgentImageStartup class >> rewriteAgentConfigurationDryRunSource: aBoolean causedBy: aCause [
	^ self
		currentSends: #rewriteAgentConfigurationDryRun:causedBy:
		with: {aBoolean.
				aCause}
]

{ #category : 'running' }
GtLAgentImageStartup class >> runFromDescriptorFile: aFile [
	^ self runFromDescriptorFile: aFile portOverrides: Dictionary new
]

{ #category : 'running' }
GtLAgentImageStartup class >> runFromDescriptorFile: aFile heartbeatPeriod: aDuration [
	"The startup script's entry: the period is the workbench image's setting."

	^ self
		runFromDescriptorFile: aFile
		portOverrides: Dictionary new
		heartbeatPeriod: aDuration
]

{ #category : 'running' }
GtLAgentImageStartup class >> runFromDescriptorFile: aFile portOverrides: aDictionary [
	^ self
		runFromDescriptorFile: aFile
		portOverrides: aDictionary
		heartbeatPeriod: self heartbeatPeriod
]

{ #category : 'running' }
GtLAgentImageStartup class >> runFromDescriptorFile: aFile portOverrides: aDictionary heartbeatPeriod: aDuration [
	"The startup of this VM session, then, once it ended, its heartbeat and watchdog (runOnceThenBeat)."

	^ (self
		forDescriptorFile: aFile
		portOverrides: aDictionary
		heartbeatPeriod: aDuration)
		runOnceThenBeat;
		noteQuittingAtShutDown;
		yourself
]

{ #category : 'remote' }
GtLAgentImageStartup class >> saveAndQuitSourceAfterMilliseconds: aNumber [
	"The image saves and quits in a process of its own after aNumber milliseconds, so that its answer, true, reaches the workbench image first. It collects its garbage before it saves: the finalizers of what is already garbage then run in this session, whose handles they hold. Otherwise the snapshot's own collection finds that garbage after the finalization process stopped, and the next start runs those finalizers with stale handles: the Bloc surface of a world closed at startup is destroyed in a VM that has no surface yet, and the VM crashes before the image reports ready."

	^ self
		forkedSourceOf: '[ '
				, (GtLRemoteSource
						to: 'Smalltalk'
						send: #garbageCollect
						with: #()) , '. ' , (self waitSourceOf: aNumber) , '. '
				, (GtLRemoteSource
						to: 'Smalltalk'
						send: #snapshot:andQuit:
						with: #(true true))
				, ' ] on: Error do: [ :anError | anError description traceCr ]'
]

{ #category : 'accessing' }
GtLAgentImageStartup class >> scope [
	"The startups of this image (GtLStartupScope): that of each VM session and session folder, and the current one."

	^ Scope ifNil: [ Scope := GtLStartupScope new ]
]

{ #category : 'system startup' }
GtLAgentImageStartup class >> shutDown: isImageQuitting [
	isImageQuitting ifFalse: [ ^ self ].
	self scope current
		ifNotNil: [ :aRun | aRun isOfThisVmSession ifTrue: [ aRun noteQuitting ] ]
]

{ #category : 'constants' }
GtLAgentImageStartup class >> singleStepTimeout [
	^ 5 minutes
]

{ #category : 'remote' }
GtLAgentImageStartup class >> startAddedServiceNamedSource: aName causedBy: aCause [
	^ self
		currentSends: #startAddedServiceNamed:causedBy:
		with: {aName.
				aCause}
]

{ #category : 'remote' }
GtLAgentImageStartup class >> suspendRestoredProcessesSource [
	^ self currentSends: #suspendRestoredProcesses with: #()
]

{ #category : 'remote' }
GtLAgentImageStartup class >> terminateInterruptedSource [
	^ self watchdogSends: #terminateInterrupted
]

{ #category : 'remote' }
GtLAgentImageStartup class >> terminateRestoredProcessesSource [
	^ self currentSends: #terminateRestoredProcesses with: #()
]

{ #category : 'remote' }
GtLAgentImageStartup class >> vmSessionAndImageDirectorySource [
	"What the control channel asks first: the id of the image's VM session and its folder, as one text joined by |."

	^ 'Smalltalk session id asString , ''|'' , Smalltalk imageDirectory fullName'
]

{ #category : 'private' }
GtLAgentImageStartup class >> waitSourceOf: aNumberOfMilliseconds [
	^ GtLRemoteSource
		to: (GtLRemoteSource
				expression: (GtLRemoteSource
						to: 'Delay'
						send: #forMilliseconds:
						with: {aNumberOfMilliseconds}))
		send: #wait
		with: #()
]

{ #category : 'private' }
GtLAgentImageStartup class >> watchdogSends: aSelector [
	^ GtLRemoteSource
		to: 'GtLAgentImageStartup current watchdog'
		send: aSelector
		with: #()
]

{ #category : 'running' }
GtLAgentImageStartup >> answerOf: anOperation [
	"The operation as plain data, once it ended: the outputs of its steps as its journal keeps them (outputsOfStep:), so an earlier run read back after a restart answers them too. An earlier run read back without an end (its image stopped during it) is answered as it reads back, interrupted, since it never ends here."

	| theOutputs |
	(anOperation isEnded or: [ anOperation isReadBack ])
		ifFalse: [ anOperation waitWithin: self class singleStepTimeout ].
	theOutputs := Dictionary new.
	(1 to: anOperation plan steps size)
		do: [ :anIndex | 
			(anOperation outputsOfStep: anIndex)
				ifNotEmpty: [ :aDictionary | theOutputs at: anIndex printString put: aDictionary ] ].
	^ GtLCanonicalJson
		textOf: (OrderedDictionary new
				at: 'operation' put: anOperation id;
				at: 'state' put: anOperation state;
				at: 'reason' put: anOperation reason;
				at: 'outputs' put: theOutputs;
				yourself)
]

{ #category : 'logging' }
GtLAgentImageStartup >> appendTraceOf: aPlanStep trace: aTrace [
	"One line of logs/startup.jsonl for a step that ended: its row of the status and its trace (times and entries) as the stepEnded event holds it."

	| aLine |
	aLine := OrderedDictionary new
			at: 'vmSession' put: vmSessionId;
			at: 'step' put: aPlanStep label;
			at: 'state' put: (self statusOf: aPlanStep label at: 'state');
			at: 'message' put: (self statusOf: aPlanStep label at: 'message');
			addAll: aTrace;
			yourself.
	[ self traceFile
		writeStreamDo: [ :aStream | 
			aStream
				setToEnd;
				nextPutAll: (GtLCanonicalJson lineOf: aLine);
				lf ] ]
		on: Error
		do: [ :anError | self logLines add: 'trace file not writable: ' , anError messageText ]
]

{ #category : 'accessing' }
GtLAgentImageStartup >> beCurrent [
	self scope current: self
]

{ #category : 'beacon' }
GtLAgentImageStartup >> beaconEmitter [
	^ beaconEmitter
]

{ #category : 'beacon' }
GtLAgentImageStartup >> beaconLogFile [
	^ sessionDirectory / 'logs' / ('beacon-agent-' , vmSessionId , '.jsonl')
]

{ #category : 'testing' }
GtLAgentImageStartup >> beatsInThisVmSession [
	^ status notNil
		and: [ status isReady
				and: [ self currentRun == self and: [ vmSessionId = Smalltalk session id asString ] ] ]
]

{ #category : 'services' }
GtLAgentImageStartup >> bindService: aName with: aBlock [
	(self candidatePortsFor: aName)
		do: [ :aPort | 
			([ aBlock value: aPort.
			true ]
				on: Error
				do: [ :anError | 
					self
						log: 'could not bind ' , aName , ' on ' , aPort printString , ': '
								, anError messageText.
					false ])
				ifTrue: [ status boundPorts at: aName put: aPort.
					self log: aName , ' bound on ' , aPort printString.
					^ aPort ] ].
	self error: 'no port could be bound for ' , aName
]

{ #category : 'services' }
GtLAgentImageStartup >> candidatePortsFor: aName [
	| aService aRequested theOthers |
	aService := descriptor spec serviceNamed: aName.
	aRequested := self portOverrides
			at: aName
			ifAbsent: [ aService ifNotNil: [ aService port ] ].
	theOthers := (descriptor spec services collect: [ :each | each port ])
			, status boundPorts values.
	^ ((aRequested ifNil: [ #() ] ifNotNil: [ {aRequested} ])
		, ((self fallbackPortsFor: aService) reject: [ :each | theOthers includes: each ]))
		asOrderedCollection removeDuplicates
]

{ #category : 'private - single steps' }
GtLAgentImageStartup >> cause: aCause part: anIndex [
	aCause ifNil: [ ^ nil ].
	anIndex = 1 ifTrue: [ ^ aCause ].
	^ aCause , '.' , anIndex printString
]

{ #category : 'accessing' }
GtLAgentImageStartup >> currentRun [
	"The current startup of my scope: the image's own for a run that keeps its startups on the class side; for a run given a scope of its own (an example, the fake processes service's images) the current one of that, so such a run never stops or replaces the startup of the image it runs in."

	^ self scope current
]

{ #category : 'accessing' }
GtLAgentImageStartup >> descriptor [
	^ descriptor
]

{ #category : 'accessing' }
GtLAgentImageStartup >> descriptor: aDescriptor [
	descriptor := aDescriptor
]

{ #category : 'private - single steps' }
GtLAgentImageStartup >> earlierRunCausedBy: aCause [
	aCause ifNil: [ ^ nil ].
	^ target operations reverse
		detect: [ :each | 
			each causeId = aCause
				and: [ each isRefused not and: [ each plan kindKey = GtLStartupPlanner kindKey ] ] ]
		ifNone: [ nil ]
]

{ #category : 'accessing' }
GtLAgentImageStartup >> environment [
	^ environment
]

{ #category : 'services' }
GtLAgentImageStartup >> fallbackPortsFor: aService [
	"The range of the service's kind without the ports of other work sessions, from the port plan the workbench image wrote at Reserve ports; none without a plan."

	^ descriptor portPlan
		ifNil: [ #() ]
		ifNotNil: [ :aPlan | aPlan candidatePortsForKind: (aService ifNotNil: [ aService kind ]) ]
]

{ #category : 'gt-extensions' }
GtLAgentImageStartup >> gtLogFor: aView [
	<gtView>
	^ aView list
		title: 'Log';
		priority: 20;
		question: 'What did the startup do, in order?';
		items: [ self logLines ]
]

{ #category : 'gt-extensions' }
GtLAgentImageStartup >> gtStepsFor: aView [
	<gtView>
	operation ifNil: [ ^ aView empty ].
	^ aView forward
		title: 'Steps';
		priority: 10;
		object: [ operation ];
		view: #gtStepsFor:
]

{ #category : 'accessing' }
GtLAgentImageStartup >> heartbeatPeriod [
	^ heartbeatPeriod ifNil: [ self class heartbeatPeriod ]
]

{ #category : 'accessing' }
GtLAgentImageStartup >> heartbeatPeriod: aDuration [
	heartbeatPeriod := aDuration
]

{ #category : 'accessing' }
GtLAgentImageStartup >> heartbeatProcess [
	^ heartbeatProcess
]

{ #category : 'accessing' }
GtLAgentImageStartup >> host [
	"The operating system of this agent image: the host a client set, else the VM's (GtLHost class>>current)."

	^ host ifNil: [ host := GtLHost current ]
]

{ #category : 'accessing' }
GtLAgentImageStartup >> host: aHost [
	host := aHost
]

{ #category : 'accessing' }
GtLAgentImageStartup >> imageEnvironment [
	^ imageEnvironment ifNil: [ imageEnvironment := GtLAgentImageEnvironment new ]
]

{ #category : 'accessing' }
GtLAgentImageStartup >> imageEnvironment: anImageEnvironment [
	imageEnvironment := anImageEnvironment
]

{ #category : 'shut down' }
GtLAgentImageStartup >> isOfThisVmSession [
	^ vmSessionId = Smalltalk session id asString
]

{ #category : 'testing' }
GtLAgentImageStartup >> isStarted [
	"Whether this object ran the startup of its VM session and it was not refused: only then does it beat and watch."

	^ status notNil
		and: [ operation notNil
				and: [ operation isRefused not and: [ operation id = self startupOperationId ] ] ]
]

{ #category : 'accessing' }
GtLAgentImageStartup >> journalFile [
	"The agent image's journal: what its operations did, in this VM session and before."

	^ sessionDirectory / 'logs' / 'agent-image-journal.jsonl'
]

{ #category : 'services' }
GtLAgentImageStartup >> keep: anObject as: aName [
	self keptObjects at: aName put: anObject.
	^ anObject
]

{ #category : 'accessing' }
GtLAgentImageStartup >> keptObjects [
	^ keptObjects ifNil: [ keptObjects := OrderedDictionary new ]
]

{ #category : 'logging' }
GtLAgentImageStartup >> log: aString [
	| aLine |
	aLine := DateAndTime now printString , ' ' , aString.
	self logLines add: aLine.
	GtLCurrentStepTrace value ifNotNil: [ :aRecord | aRecord note: aString ].
	[ (sessionDirectory / 'logs') ensureCreateDirectory.
	sessionDirectory / 'logs' / 'startup.log'
		writeStreamDo: [ :aStream | 
			aStream
				setToEnd;
				nextPutAll: aLine;
				lf ] ]
		on: Error
		do: [ :anError | self logLines add: 'log file not writable: ' , anError messageText ]
]

{ #category : 'accessing' }
GtLAgentImageStartup >> logLines [
	^ logLines ifNil: [ logLines := OrderedCollection new ]
]

{ #category : 'running' }
GtLAgentImageStartup >> newOperationEnvironment [
	"A new environment for each start, from the image's VM session id: an agent image saved and started again takes the ids of its new VM session. The session folder is this image's alone, so it holds the lease of its own journal; a startup of an earlier VM session reads back interrupted."

	environment := GtLOperationEnvironment
			role: 'agent-' , descriptor name
			vmSession: vmSessionId
			host: self host
			imageIdentity: (processIdentity
					ifNil: [ self host processes ownIdentity asDictionary ]
					ifNotNil: [ :anIdentity | 
						Dictionary new
							at: 'pid' put: anIdentity pid;
							at: 'startTime' put: anIdentity startTime;
							yourself ]).
	environment noteLeaseHolder: vmSessionId.
	target := GtLAgentImageOperationTarget agentImageStartup: self.
	environment register: GtLStartupPlanner new.
	statusWriter := GtLStartupStatusWriter agentImageStartup: self.
	environment subscribe: statusWriter.
	self startBeaconLog
]

{ #category : 'shut down' }
GtLAgentImageStartup >> noteQuitting [
	"The workbench image reads this state of an ended image process as a quit, not a crash."

	status ifNil: [ ^ self ].
	[ status beQuitting.
	self writeStatus ]
		on: Error
		do: [ :anError | self log: 'quitting not noted: ' , anError messageText ]
]

{ #category : 'shut down' }
GtLAgentImageStartup >> noteQuittingAtShutDown [
	"The session manager sends shutDown: to my class before an image quits; registering again replaces the earlier registration."

	SessionManager default registerUserClassNamed: self class name
]

{ #category : 'restored processes' }
GtLAgentImageStartup >> noteRestoredProcesses [
	| theProcesses |
	theProcesses := self
			keep: (self imageEnvironment restoredProcessesFor: self) asArray
			as: 'restoredProcesses'.
	status
		restoredProcesses: (theProcesses collect: [ :each | self restoredDescriptionOf: each ]).
	status restoredProcesses
		do: [ :each | 
			self
				log: 'restored from the snapshot: ' , (each at: 'name') , ' at priority '
						, (each at: 'priority') printString ]
]

{ #category : 'accessing' }
GtLAgentImageStartup >> operation [
	"The startup operation of this VM session (also for a second startup object, which ran none)."

	^ operation
]

{ #category : 'accessing' }
GtLAgentImageStartup >> portOverrides [
	^ portOverrides ifNil: [ portOverrides := Dictionary new ]
]

{ #category : 'accessing' }
GtLAgentImageStartup >> portOverrides: aDictionary [
	portOverrides := aDictionary
]

{ #category : 'accessing' }
GtLAgentImageStartup >> processIdentity [
	^ processIdentity
]

{ #category : 'accessing' }
GtLAgentImageStartup >> processIdentity: aProcessIdentity [
	processIdentity := aProcessIdentity
]

{ #category : 'restored processes' }
GtLAgentImageStartup >> restoredDescriptionOf: aProcess [
	^ (GtLImageWatchdog descriptionOf: aProcess)
		at: 'state' put: 'running';
		yourself
]

{ #category : 'restored processes' }
GtLAgentImageStartup >> restoredProcesses [
	^ self keptObjects at: 'restoredProcesses' ifAbsent: [ #() ]
]

{ #category : 'restored processes' }
GtLAgentImageStartup >> restoredProcessesIn: aState become: aNewState by: aBlock [
	| theNames |
	theNames := OrderedCollection new.
	self restoredProcesses
		with: status restoredProcesses
		do: [ :aProcess :aDescription | 
			((aDescription at: 'state' ifAbsent: [ 'running' ]) = aState
				and: [ aProcess isTerminated not ])
				ifTrue: [ aBlock value: aProcess.
					aDescription at: 'state' put: aNewState.
					theNames add: (aDescription at: 'name') ] ].
	theNames ifEmpty: [ ^ 'no restored process is ' , aState ].
	self log: aNewState , ' the restored ' , (', ' join: theNames).
	self writeStatus.
	^ aNewState , ' ' , theNames size printString , ': ' , (', ' join: theNames)
]

{ #category : 'restored processes' }
GtLAgentImageStartup >> resumeRestoredProcesses [
	^ self
		restoredProcessesIn: 'suspended'
		become: 'running'
		by: [ :aProcess | aProcess resume ]
]

{ #category : 'agent configuration' }
GtLAgentImageStartup >> rewriteAgentConfigurationDryRun: aBoolean [
	^ self rewriteAgentConfigurationDryRun: aBoolean causedBy: nil
]

{ #category : 'agent configuration' }
GtLAgentImageStartup >> rewriteAgentConfigurationDryRun: aBoolean causedBy: aCause [
	"Refresh configuration of the workbench image, through the control channel: the descriptor is read again and each step that writes the agent configuration plans its contributions, writing again what the user removed since the agent image wrote it (a start does not). A dry run answers the rows only and changes nothing; otherwise each step runs as a single-step run (runSingle:causedBy:, the second one with the cause aCause.2, and so on), its row of the status becomes done, so a failed write of an earlier start is no longer the work session's problem, and a step that fails signals its reason. Answers the rows as a JSON string."

	| theRows theSteps |
	descriptor := GtLWorkSessionDescriptor readFromDirectory: sessionDirectory.
	theSteps := self steps select: [ :each | each isAgentConfigurationStep ].
	theRows := aBoolean
			ifTrue: [ theSteps
					flatCollect: [ :aStep | 
						((aStep planIn: self)
							beRestoringRemoved;
							yourself) rows collect: [ :each | each asDictionary ] ] ]
			ifFalse: [ (1 to: theSteps size)
					flatCollect: [ :anIndex | 
						(self
							valueOfSingle: (self
									runSingle: (theSteps at: anIndex) asSpecDictionary
									causedBy: (self cause: aCause part: anIndex))) at: 'rows' ] ].
	^ GtLCanonicalJson textOf: theRows asArray
]

{ #category : 'private' }
GtLAgentImageStartup >> rowStepsOf: aPlan [
	"The plan steps the status lists: the plan's own; a plan refused before its steps were added (its journal could not be read) lists those the planner would add, so the refused status still shows every step of the descriptor."

	| aRowPlan |
	(aPlan steps isEmpty and: [ aPlan refusal notNil ]) ifFalse: [ ^ aPlan steps ].
	aRowPlan := GtLPlan new.
	aPlan planner
		addStepsTo: aRowPlan
		for: aPlan request
		from: target facts.
	^ aRowPlan steps
]

{ #category : 'running' }
GtLAgentImageStartup >> run [
	"The startup of this VM session as an operation of the agent image, in the order of duties the startup has always had: the heartbeat, the watchdog and the Beacon log of the previous run (brought back by a snapshot) stop, logs/ exists, a new operation environment is made for this VM session (with this VM session's Beacon log, when the image has Beacon), the restored processes are noted, the Epicea baseline is recorded unless a step replays sent changes (a baseline it cannot record is the first row of the status, with the reason), the pending rows are set (the status names the startup operation and, as its cause, the workbench operation that started the image: the descriptor's startOperation), the pending status is written, the sockets are guarded; then the plan of spec.startupSteps runs (GtLStartupPlanner), and the status writer (GtLStartupStatusWriter) writes the status after every step event. A startup that was not refused becomes the current one (beCurrent), which the workbench image's sources reach; a refused one writes a failed status that says why (GtLStartupStatusWriter>>#refused:) and stops its Beacon log. Answers the operation."

	| aPlan |
	self currentRun
		ifNotNil: [ :aPrevious | 
			aPrevious == self
				ifFalse: [ aPrevious
						stopHeartbeat;
						stopWatchdog;
						stopBeaconLog ] ].
	(sessionDirectory / 'logs') ensureCreateDirectory.
	self newOperationEnvironment.
	status := GtLStartupStatus new
			state: #starting;
			identity: processIdentity;
			imageDirectory: Smalltalk imageDirectory fullName;
			codeDigest: self class loadedCodeDigest;
			codeVersion: self class codeVersion;
			heartbeat: DateAndTime now;
			cause: descriptor startOperation;
			yourself.
	self log: 'startup of ' , descriptor name , ' in VM session ' , vmSessionId.
	self noteRestoredProcesses.
	aPlan := self startupPlan.
	status operation: aPlan id.
	(self steps anySatisfy: [ :each | each appliesSentChanges ])
		ifFalse: [ (GtLApplySentChangesAction
				recordBaselineOf: self
				with: self imageEnvironment epiceaLogAccess)
				ifNotNil: [ :aReason | 
					status
						step: self class baselineLabel
						state: #done
						fatal: false
						message: aReason ] ].
	(self rowStepsOf: aPlan)
		do: [ :each | 
			status
				step: each label
				state: #pending
				fatal: each action isFatal
				message: nil ].
	self writeStatus.
	self imageEnvironment guardSocketsFor: self.
	operation := environment runner
			submit: aPlan
			confirmed: nil
			requester: 'startup.st'
			cause: descriptor startOperation
			parent: nil.
	operation isRefused
		ifTrue: [ statusWriter refused: operation.
			self stopBeaconLog ]
		ifFalse: [ self beCurrent ].
	self log: 'startup ' , status state.
	^ operation
]

{ #category : 'running' }
GtLAgentImageStartup >> runOnce [
	"Once per VM session and session folder for the whole image (my scope, the class side's unless an example gives its own): a second startup, from any object, writes no status and answers the first one's operation. A refused startup is not kept, so a later one in the same VM session tries again."

	| aKey aFirst |
	aKey := vmSessionId , '|' , sessionDirectory fullName.
	self class guard
		critical: [ aFirst := self scope startupAt: aKey.
			aFirst
				ifNil: [ self run.
					operation isRefused
						ifFalse: [ self scope
								note: operation id
								at: aKey
								ofVmSession: vmSessionId ] ] ].
	aFirst ifNil: [ ^ operation ].
	self log: 'skipped a second run in VM session ' , vmSessionId.
	operation := self startupOperationAt: aFirst.
	^ operation
]

{ #category : 'running' }
GtLAgentImageStartup >> runOnceThenBeat [
	"The startup of this VM session, then, once it ended, its heartbeat and watchdog."

	self
		runOnce;
		startHeartbeat;
		startWatchdog
]

{ #category : 'running' }
GtLAgentImageStartup >> runSingle: aRecord causedBy: aCause [
	"The one path of a single-step run (startAddedServiceNamed:causedBy:, rewriteAgentConfigurationDryRun:causedBy:): the step of aRecord runs as an operation of this agent image, with the next id of its environment, and the status gets its row and bound ports. Answers plain data, as JSON text: the operation, its state, its reason and the outputs of its step. aCause is the workbench step that asks (<operation id>#<step index>): a run with the cause of an earlier run that was admitted, in this VM session or an earlier one (the agent journal holds it, with its outputs), answers that run as it ended, so a retried workbench step never runs twice; an earlier refusal is no answer, so the step runs."

	^ self
		answerOf: ((self earlierRunCausedBy: aCause)
				ifNil: [ self submitSingle: aRecord causedBy: aCause ])
]

{ #category : 'accessing' }
GtLAgentImageStartup >> scope [
	"Where my startup is kept and which startup is current: the image's own on my class side, unless an example gives one of its own."

	^ scope ifNil: [ self class scope ]
]

{ #category : 'accessing' }
GtLAgentImageStartup >> scope: aStartupScope [
	scope := aStartupScope
]

{ #category : 'accessing' }
GtLAgentImageStartup >> sessionDirectory [
	^ sessionDirectory
]

{ #category : 'accessing' }
GtLAgentImageStartup >> sessionDirectory: aDirectory [
	sessionDirectory := aDirectory
]

{ #category : 'accessing' }
GtLAgentImageStartup >> spec [
	^ descriptor spec
]

{ #category : 'running' }
GtLAgentImageStartup >> startAddedServiceNamed: aName [
	^ self startAddedServiceNamed: aName causedBy: nil
]

{ #category : 'running' }
GtLAgentImageStartup >> startAddedServiceNamed: aName causedBy: aCause [
	"The workbench image added the service and its startup step to session.json while this image runs: the descriptor is read again and only that step runs, as a single-step run (runSingle:causedBy:). Answers the bound port."

	| aStep |
	descriptor := GtLWorkSessionDescriptor readFromDirectory: sessionDirectory.
	aStep := self spec startupSteps
			detect: [ :each | each startsService: aName ]
			ifNone: [ ^ self error: 'session.json has no step that starts ' , aName ].
	^ ((self
		valueOfSingle: (self runSingle: aStep asSpecDictionary causedBy: aCause))
		at: 'boundPorts') at: aName
]

{ #category : 'beacon' }
GtLAgentImageStartup >> startBeaconLog [
	"With Beacon in the image (Gt4Llm-Operations-Beacon is loaded when the image has Beacon), the events of this VM session's operations go to logs/beacon-agent-<VM session>.jsonl, which the workbench never deletes. The class is named through the image environment, so an image without that package starts as well."

	self imageEnvironment beaconEmitterClass
		ifNotNil: [ :aClass | 
			beaconEmitter := aClass origin: environment.
			beaconEmitter accept: environment host.
			environment subscribe: beaconEmitter.
			beaconEmitter writeTo: self beaconLogFile ]
]

{ #category : 'running' }
GtLAgentImageStartup >> startHeartbeat [
	"The heartbeat belongs to its VM session: a snapshot brings the process back in the next VM session, where it ends at its first beat without writing, and the next run ends it too. It starts once the startup operation ended, and not after a refused startup."

	self isStarted ifFalse: [ ^ self ].
	heartbeatProcess := [ [ [ self heartbeatPeriod wait.
		self beatsInThisVmSession ] whileTrue: [ self writeStatus ] ]
			on: Error
			do: [ :anError | self log: 'heartbeat stopped: ' , anError messageText ] ]
			forkAt: Processor userBackgroundPriority
			named: 'GtL work session heartbeat'
]

{ #category : 'running' }
GtLAgentImageStartup >> startWatchdog [
	"Like the heartbeat, only a startup that ran and was not refused watches the image."

	self isStarted ifFalse: [ ^ self ].
	(self
		keep: (GtLImageWatchdog sessionDirectory: sessionDirectory)
		as: 'watchdog') start
]

{ #category : 'private' }
GtLAgentImageStartup >> startupOperationAt: anId [
	"The operation of the first startup of my VM session and folder: the current run's, else as my journal reads it back."

	self currentRun
		ifNotNil: [ :aRun | 
			(aRun operation notNil and: [ aRun operation id = anId ])
				ifTrue: [ ^ aRun operation ] ].
	^ (GtLJournal file: self journalFile) operationAt: anId
]

{ #category : 'accessing' }
GtLAgentImageStartup >> startupOperationId [
	^ environment ids tenure , '-startup'
]

{ #category : 'running' }
GtLAgentImageStartup >> startupPlan [
	"The plan of spec.startupSteps; its id names the lease tenure of the agent image (its role, its VM session and t1: an agent image notes itself as the holder once, so its tenure stays) and the startup: a second startup of this VM session names the same operation, a later VM session another."

	^ (GtLStartupPlanner new planFor: Dictionary new on: target)
		id: self startupOperationId;
		yourself
]

{ #category : 'accessing' }
GtLAgentImageStartup >> status [
	^ status
]

{ #category : 'accessing' }
GtLAgentImageStartup >> statusOf: aLabel at: aKey [
	^ status steps
		detect: [ :each | (each at: 'label') = aLabel ]
		ifFound: [ :anEntry | anEntry at: aKey ifAbsent: [ nil ] ]
		ifNone: [ nil ]
]

{ #category : 'accessing' }
GtLAgentImageStartup >> steps [
	^ descriptor spec startupSteps
]

{ #category : 'beacon' }
GtLAgentImageStartup >> stopBeaconLog [
	beaconEmitter ifNotNil: [ :anEmitter | anEmitter stop ]
]

{ #category : 'running' }
GtLAgentImageStartup >> stopHeartbeat [
	heartbeatProcess
		ifNotNil: [ :aProcess | GtLProcessTerminator terminate: aProcess ].
	heartbeatProcess := nil
]

{ #category : 'running' }
GtLAgentImageStartup >> stopWatchdog [
	(self keptObjects removeKey: 'watchdog' ifAbsent: [ nil ])
		ifNotNil: [ :aWatchdog | aWatchdog stop ]
]

{ #category : 'private - single steps' }
GtLAgentImageStartup >> submitSingle: aRecord causedBy: aCause [
	^ environment runner
		submit: (GtLStartupPlanner new
				planFor: (Dictionary new
						at: 'single' put: aRecord;
						yourself)
				on: target)
		confirmed: nil
		requester: 'workbench image'
		cause: aCause
		parent: nil
]

{ #category : 'restored processes' }
GtLAgentImageStartup >> suspendRestored: aProcess [
	"Primitive 88 takes a waiting process off its semaphore: resumed as it is, its wait would return as if signalled. Its pc is backed up to the send of #wait, so that it waits again when resumed."

	| aList aContext |
	aList := aProcess suspend.
	(aList isNil or: [ aList == (Processor waitingProcessesAt: aProcess priority) ])
		ifTrue: [ ^ self ].
	aContext := aProcess suspendedContext.
	aContext pc: (aContext method pcPreviousTo: aContext pc)
]

{ #category : 'restored processes' }
GtLAgentImageStartup >> suspendRestoredProcesses [
	"They stay in the image, held for Resume or Terminate."

	^ self
		restoredProcessesIn: 'running'
		become: 'suspended'
		by: [ :aProcess | self suspendRestored: aProcess ]
]

{ #category : 'accessing' }
GtLAgentImageStartup >> target [
	^ target
]

{ #category : 'restored processes' }
GtLAgentImageStartup >> terminateRestoredProcesses [
	^ self
		restoredProcessesIn: 'suspended'
		become: 'terminated'
		by: [ :aProcess | GtLProcessTerminator terminate: aProcess ]
]

{ #category : 'accessing' }
GtLAgentImageStartup >> traceFile [
	^ sessionDirectory / 'logs' / 'startup.jsonl'
]

{ #category : 'private - single steps' }
GtLAgentImageStartup >> valueOfSingle: aJsonString [
	"The outputs of the step of a single-step run that ended done; one that did not signals its reason, as a failed step always has."

	| anAnswer |
	anAnswer := GtLCanonicalJson read: aJsonString.
	(anAnswer at: 'state') = 'done'
		ifFalse: [ ^ self
				error: ((anAnswer at: 'reason') ifNil: [ 'the step ended ' , (anAnswer at: 'state') ]) ].
	^ (anAnswer at: 'outputs') at: '1' ifAbsent: [ Dictionary new ]
]

{ #category : 'accessing' }
GtLAgentImageStartup >> vmSessionId [
	^ vmSessionId
]

{ #category : 'accessing' }
GtLAgentImageStartup >> vmSessionId: aString [
	vmSessionId := aString
]

{ #category : 'accessing' }
GtLAgentImageStartup >> watchdog [
	^ self keptObjects at: 'watchdog' ifAbsent: [ nil ]
]

{ #category : 'writing' }
GtLAgentImageStartup >> writeStatus [
	status heartbeat: DateAndTime now.
	status writeToDirectory: sessionDirectory
]
