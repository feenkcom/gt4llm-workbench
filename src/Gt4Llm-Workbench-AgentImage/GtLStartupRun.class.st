"
I am the startup of an agent image, which runs the startup steps of its work session once per VM session.

The image's startup script calls {{gtMethod:GtLStartupRun class>>#runFromDescriptorFile:heartbeatPeriod:}} with the work session's session.json ({{gtClass:GtLWorkSessionDescriptor}}). {{gtMethod:GtLStartupRun>>#runOnce}} runs the startup once per VM session and session folder for the whole image: a second run, from any object, runs no step and answers the first one's operation. {{gtMethod:GtLStartupRun>>#run}} does the duties of a start in a fixed order:
- it stops the previous run's heartbeat, watchdog and Beacon log, which a snapshot brought back;
- it makes a new operation environment for this VM session, with this VM session's Beacon log when the image has Beacon;
- it notes the processes the snapshot brought back, records the Epicea baseline unless a step replays the session's own work (a baseline it cannot record is the first row of the status, with the reason), writes the pending status and guards the socket table;
- then it runs the spec's startup steps as one operation of the agent image, on the target {{gtClass:GtLAgentImageTarget}} with its journal logs/agent-image-journal.jsonl, by the plan of {{gtClass:GtLStartupPlanner}}, one action per step.

The heartbeat and the watchdog ({{gtClass:GtLImageWatchdog}}) start only after a startup that was not refused.

{{gtClass:GtLStartupStatusWriter}} writes what the workbench image reads: startup-status.json ({{gtClass:GtLImageStatus}}) after every step event, and logs/startup.jsonl, one line per step; logs/startup.log is my own log. Ready means every fatal step is done; a fatal failure fails the startup and skips the remaining steps. A refused startup writes a failed status that says why and is not kept, so a later startup of the same VM session tries again.

While the image runs, I am what the workbench image reaches through the control channel, as {{gtMethod:GtLStartupRun class>>#current}}. {{gtMethod:GtLStartupRun>>#startAddedServiceNamed:causedBy:}} and {{gtMethod:GtLStartupRun>>#rewriteAgentConfigurationDryRun:causedBy:}} run one step each as a single-step run ({{gtMethod:GtLStartupRun>>#runSingle:causedBy:}}) and answer plain values. A single step asked again with the same cause answers its earlier run, also one of an earlier VM session, so a retried workbench step never runs twice.

Services bind on the requested port or, when it is taken, on a free port of the range of the service's kind in the descriptor's port plan ({{gtMethod:GtLStartupRun>>#candidatePortsFor:}}). {{gtMethod:GtLStartupRun class>>#codeVersion}} numbers what the workbench image relies on in this code; the code policies compare it. What I do to the image (servers, worlds, Epicea) goes through a {{gtClass:GtLAgentImageEnvironment}}. A run given a {{gtClass:GtLStartupScope}} of its own (in an example, or an image of fake processes) has its own current run, so it never stops or replaces the startup of the image it runs in.
"
Class {
	#name : 'GtLStartupRun',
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
		'beaconObserver'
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
GtLStartupRun class >> baselineLabel [
	"The label of the status row that says why a start without the replay step recorded no Epicea baseline."

	^ 'Record the Epicea baseline'
]

{ #category : 'accessing' }
GtLStartupRun class >> codeVersion [
	"The version of the image-side protocol of this agent-image package: what the workbench image relies on in the image (the descriptor it reads, the status and the files it writes, the sources the workbench image evaluates through the channel). Raise it by one when that changes; the digest of the loaded code stays its identity (loadedCodeDigest). Take it if newer compares it (GtLNewerCodePolicy), and Keep its own code keeps only code of version 5 or above (GtLOwnCodePolicy class>>#oldestOwnCodeVersion); code from before code versions counts as 0. Version 5 reads the start time of a process in UTC (GtLPosixProcesses>>#inTheReadingLocale:), so the identity in the status it writes is the one the workbench image reads; code of version 4 wrote it in the local time of the machine, so its image is never found ready. Version 4 is the code of this package, Gt4Llm-Workbench-AgentImage: it reads session.json format 2, with the names of the agent image rename. Code of version 3 or lower read an older session.json; the workbench image loads its own code over it, or refuses to keep it."

	^ 5
]

{ #category : 'accessing' }
GtLStartupRun class >> current [
	^ self scope current
]

{ #category : 'running' }
GtLStartupRun class >> forDescriptorFile: aFile portOverrides: aDictionary heartbeatPeriod: aDuration [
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

{ #category : 'accessing' }
GtLStartupRun class >> guard [
	"Taken while a startup runs, so that two startups of one VM session and folder never run at once."

	^ Guard ifNil: [ Guard := Mutex new ]
]

{ #category : 'constants' }
GtLStartupRun class >> heartbeatPeriod [
	^ 10 seconds
]

{ #category : 'accessing' }
GtLStartupRun class >> loadedCodeDigest [
	^ LoadedCodeDigest
]

{ #category : 'accessing' }
GtLStartupRun class >> loadedCodeDigest: aString [
	LoadedCodeDigest := aString
]

{ #category : 'running' }
GtLStartupRun class >> runFromDescriptorFile: aFile [
	^ self runFromDescriptorFile: aFile portOverrides: Dictionary new
]

{ #category : 'running' }
GtLStartupRun class >> runFromDescriptorFile: aFile heartbeatPeriod: aDuration [
	"The startup script's entry: the period is the workbench image's setting."

	^ self
		runFromDescriptorFile: aFile
		portOverrides: Dictionary new
		heartbeatPeriod: aDuration
]

{ #category : 'running' }
GtLStartupRun class >> runFromDescriptorFile: aFile portOverrides: aDictionary [
	^ self
		runFromDescriptorFile: aFile
		portOverrides: aDictionary
		heartbeatPeriod: self heartbeatPeriod
]

{ #category : 'running' }
GtLStartupRun class >> runFromDescriptorFile: aFile portOverrides: aDictionary heartbeatPeriod: aDuration [
	"The startup of this VM session, then, once it ended, its heartbeat and watchdog (runOnceThenBeat)."

	^ (self
		forDescriptorFile: aFile
		portOverrides: aDictionary
		heartbeatPeriod: aDuration)
		runOnceThenBeat;
		noteQuittingAtShutDown;
		yourself
]

{ #category : 'accessing' }
GtLStartupRun class >> scope [
	"The startups of this image (GtLStartupScope): that of each VM session and session folder, and the current one."

	^ Scope ifNil: [ Scope := GtLStartupScope new ]
]

{ #category : 'system startup' }
GtLStartupRun class >> shutDown: isImageQuitting [
	isImageQuitting ifFalse: [ ^ self ].
	self scope current
		ifNotNil: [ :aRun | aRun isOfThisVmSession ifTrue: [ aRun noteQuitting ] ]
]

{ #category : 'constants' }
GtLStartupRun class >> singleStepTimeout [
	^ 5 minutes
]

{ #category : 'remote' }
GtLStartupRun class >> sourceToRewriteAgentConfigurationDryRun: aBoolean causedBy: aCause [
	^ 'GtLStartupRun current rewriteAgentConfigurationDryRun: '
		, aBoolean printString , ' causedBy: ' , aCause printString
]

{ #category : 'remote' }
GtLStartupRun class >> sourceToStartAddedServiceNamed: aName causedBy: aCause [
	^ 'GtLStartupRun current startAddedServiceNamed: ' , aName printString
		, ' causedBy: ' , aCause printString
]

{ #category : 'running' }
GtLStartupRun >> answerOf: anOperation [
	"The operation as plain data, once it ended: the outputs of its steps as its journal keeps them (outputsOfStep:), so an earlier run read back after a restart answers them too. An earlier run read back without an end (its image stopped during it) is answered as it reads back, interrupted, since it never ends here."

	| theOutputs |
	(anOperation isEnded or: [ anOperation isReadBack ])
		ifFalse: [ anOperation waitWithin: self class singleStepTimeout ].
	theOutputs := Dictionary new.
	(1 to: anOperation plan steps size)
		do: [ :anIndex | 
			(anOperation outputsOfStep: anIndex)
				ifNotEmpty: [ :aDictionary | theOutputs at: anIndex printString put: aDictionary ] ].
	^ GtLAtomicFile
		jsonStringOf: (OrderedDictionary new
				at: 'operation' put: anOperation id;
				at: 'state' put: anOperation state;
				at: 'reason' put: anOperation reason;
				at: 'outputs' put: theOutputs;
				yourself)
]

{ #category : 'logging' }
GtLStartupRun >> appendTraceOf: aPlanStep record: aRecord [
	"One line of logs/startup.jsonl for a step that ended: its row of the status and its record (times and entries) as the stepEnded event holds it."

	| aLine |
	aLine := OrderedDictionary new
			at: 'vmSession' put: vmSessionId;
			at: 'step' put: aPlanStep label;
			at: 'state' put: (self statusOf: aPlanStep label at: 'state');
			at: 'message' put: (self statusOf: aPlanStep label at: 'message');
			addAll: aRecord;
			yourself.
	[ self traceFile
		writeStreamDo: [ :aStream | 
			aStream setToEnd.
			(NeoJSONWriter on: aStream) nextPut: aLine.
			aStream lf ] ]
		on: Error
		do: [ :anError | self logLines add: 'trace file not writable: ' , anError messageText ]
]

{ #category : 'accessing' }
GtLStartupRun >> beCurrent [
	self scope current: self
]

{ #category : 'beacon' }
GtLStartupRun >> beaconLogFile [
	^ sessionDirectory / 'logs' / ('beacon-agent-' , vmSessionId , '.jsonl')
]

{ #category : 'beacon' }
GtLStartupRun >> beaconObserver [
	^ beaconObserver
]

{ #category : 'testing' }
GtLStartupRun >> beatsInThisVmSession [
	^ status notNil
		and: [ status isReady
				and: [ self currentRun == self and: [ vmSessionId = Smalltalk session id asString ] ] ]
]

{ #category : 'services' }
GtLStartupRun >> bindService: aName with: aBlock [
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
GtLStartupRun >> candidatePortsFor: aName [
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
GtLStartupRun >> cause: aCause part: anIndex [
	aCause ifNil: [ ^ nil ].
	anIndex = 1 ifTrue: [ ^ aCause ].
	^ aCause , '.' , anIndex printString
]

{ #category : 'accessing' }
GtLStartupRun >> currentRun [
	"The current startup of my scope: the image's own for a run that keeps its startups on the class side; for a run given a scope of its own (an example, the fake processes service's images) the current one of that, so such a run never stops or replaces the startup of the image it runs in."

	^ self scope current
]

{ #category : 'accessing' }
GtLStartupRun >> descriptor [
	^ descriptor
]

{ #category : 'accessing' }
GtLStartupRun >> descriptor: aDescriptor [
	descriptor := aDescriptor
]

{ #category : 'private - single steps' }
GtLStartupRun >> earlierRunCausedBy: aCause [
	aCause ifNil: [ ^ nil ].
	^ target operations reverse
		detect: [ :each | 
			each causeId = aCause
				and: [ each isRefused not and: [ each plan kindKey = GtLStartupPlanner kindKey ] ] ]
		ifNone: [ nil ]
]

{ #category : 'accessing' }
GtLStartupRun >> environment [
	^ environment
]

{ #category : 'services' }
GtLStartupRun >> fallbackPortsFor: aService [
	"The range of the service's kind without the ports of other work sessions, from the port plan the workbench image wrote at Reserve ports; none without a plan."

	^ descriptor portPlan
		ifNil: [ #() ]
		ifNotNil: [ :aPlan | aPlan candidatePortsForKind: (aService ifNotNil: [ aService kind ]) ]
]

{ #category : 'gt-extensions' }
GtLStartupRun >> gtLogFor: aView [
	<gtView>
	^ aView list
		title: 'Log';
		priority: 20;
		question: 'What did the startup run do, in order?';
		items: [ self logLines ]
]

{ #category : 'gt-extensions' }
GtLStartupRun >> gtStepsFor: aView [
	<gtView>
	operation ifNil: [ ^ aView empty ].
	^ aView forward
		title: 'Steps';
		priority: 10;
		object: [ operation ];
		view: #gtStepsFor:
]

{ #category : 'accessing' }
GtLStartupRun >> heartbeatPeriod [
	^ heartbeatPeriod ifNil: [ self class heartbeatPeriod ]
]

{ #category : 'accessing' }
GtLStartupRun >> heartbeatPeriod: aDuration [
	heartbeatPeriod := aDuration
]

{ #category : 'accessing' }
GtLStartupRun >> heartbeatProcess [
	^ heartbeatProcess
]

{ #category : 'accessing' }
GtLStartupRun >> host [
	"The operating system of this agent image: the host a client set, else the VM's (GtLHost class>>current)."

	^ host ifNil: [ host := GtLHost current ]
]

{ #category : 'accessing' }
GtLStartupRun >> host: aHost [
	host := aHost
]

{ #category : 'accessing' }
GtLStartupRun >> imageEnvironment [
	^ imageEnvironment ifNil: [ imageEnvironment := GtLAgentImageEnvironment new ]
]

{ #category : 'accessing' }
GtLStartupRun >> imageEnvironment: anImageEnvironment [
	imageEnvironment := anImageEnvironment
]

{ #category : 'shut down' }
GtLStartupRun >> isOfThisVmSession [
	^ vmSessionId = Smalltalk session id asString
]

{ #category : 'testing' }
GtLStartupRun >> isStarted [
	"Whether this object ran the startup of its VM session and it was not refused: only then does it beat and watch."

	^ status notNil
		and: [ operation notNil
				and: [ operation isRefused not and: [ operation id = self startupOperationId ] ] ]
]

{ #category : 'accessing' }
GtLStartupRun >> journalFile [
	"The agent image's journal: what its operations did, in this VM session and before."

	^ sessionDirectory / 'logs' / 'agent-image-journal.jsonl'
]

{ #category : 'services' }
GtLStartupRun >> keep: anObject as: aName [
	self keptObjects at: aName put: anObject.
	^ anObject
]

{ #category : 'accessing' }
GtLStartupRun >> keptObjects [
	^ keptObjects ifNil: [ keptObjects := OrderedDictionary new ]
]

{ #category : 'logging' }
GtLStartupRun >> log: aString [
	| aLine |
	aLine := DateAndTime now printString , ' ' , aString.
	self logLines add: aLine.
	GtLCurrentStepRecord value ifNotNil: [ :aRecord | aRecord note: aString ].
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
GtLStartupRun >> logLines [
	^ logLines ifNil: [ logLines := OrderedCollection new ]
]

{ #category : 'running' }
GtLStartupRun >> newOperationEnvironment [
	"A new environment for each start, from the image's VM session id: an agent image saved and started again takes the ids of its new VM session. The session folder is this image's alone, so it holds the lease of its own journal; a startup of an earlier VM session reads back interrupted."

	environment := GtLOperationEnvironment
			role: 'agent-' , descriptor name
			vmSession: vmSessionId
			host: self host
			imageIdentity: (processIdentity
					ifNil: [ self host currentProcessIdentity ]
					ifNotNil: [ :anIdentity | 
						Dictionary new
							at: 'pid' put: anIdentity pid;
							at: 'startTime' put: anIdentity startTime;
							yourself ]).
	environment noteLeaseHolder: vmSessionId.
	target := GtLAgentImageTarget startupRun: self.
	environment register: GtLStartupPlanner new.
	statusWriter := GtLStartupStatusWriter startupRun: self.
	environment addObserver: statusWriter.
	self startBeaconLog
]

{ #category : 'shut down' }
GtLStartupRun >> noteQuitting [
	"The workbench image reads this state of an ended image process as a quit, not a crash."

	status ifNil: [ ^ self ].
	[ status beQuitting.
	self writeStatus ]
		on: Error
		do: [ :anError | self log: 'quitting not noted: ' , anError messageText ]
]

{ #category : 'shut down' }
GtLStartupRun >> noteQuittingAtShutDown [
	"The session manager sends shutDown: to my class before an image quits; registering again replaces the earlier registration."

	SessionManager default registerUserClassNamed: self class name
]

{ #category : 'restored processes' }
GtLStartupRun >> noteRestoredProcesses [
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
GtLStartupRun >> operation [
	"The startup operation of this VM session (also for a second startup object, which ran none)."

	^ operation
]

{ #category : 'accessing' }
GtLStartupRun >> portOverrides [
	^ portOverrides ifNil: [ portOverrides := Dictionary new ]
]

{ #category : 'accessing' }
GtLStartupRun >> portOverrides: aDictionary [
	portOverrides := aDictionary
]

{ #category : 'accessing' }
GtLStartupRun >> processIdentity [
	^ processIdentity
]

{ #category : 'accessing' }
GtLStartupRun >> processIdentity: aProcessIdentity [
	processIdentity := aProcessIdentity
]

{ #category : 'restored processes' }
GtLStartupRun >> restoredDescriptionOf: aProcess [
	^ (GtLImageWatchdog descriptionOf: aProcess)
		at: 'state' put: 'running';
		yourself
]

{ #category : 'restored processes' }
GtLStartupRun >> restoredProcesses [
	^ self keptObjects at: 'restoredProcesses' ifAbsent: [ #() ]
]

{ #category : 'restored processes' }
GtLStartupRun >> restoredProcessesIn: aState become: aNewState by: aBlock [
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
GtLStartupRun >> resumeRestoredProcesses [
	^ self
		restoredProcessesIn: 'suspended'
		become: 'running'
		by: [ :aProcess | aProcess resume ]
]

{ #category : 'agent configuration' }
GtLStartupRun >> rewriteAgentConfigurationDryRun: aBoolean [
	^ self rewriteAgentConfigurationDryRun: aBoolean causedBy: nil
]

{ #category : 'agent configuration' }
GtLStartupRun >> rewriteAgentConfigurationDryRun: aBoolean causedBy: aCause [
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
	^ GtLAtomicFile jsonStringOf: theRows asArray
]

{ #category : 'private' }
GtLStartupRun >> rowStepsOf: aPlan [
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
GtLStartupRun >> run [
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
	status := GtLImageStatus new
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
GtLStartupRun >> runOnce [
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
GtLStartupRun >> runOnceThenBeat [
	"The startup of this VM session, then, once it ended, its heartbeat and watchdog."

	self
		runOnce;
		startHeartbeat;
		startWatchdog
]

{ #category : 'running' }
GtLStartupRun >> runSingle: aRecord causedBy: aCause [
	"The one path of a single-step run (startAddedServiceNamed:causedBy:, rewriteAgentConfigurationDryRun:causedBy:): the step of aRecord runs as an operation of this agent image, with the next id of its environment, and the status gets its row and bound ports. Answers plain data, as JSON text: the operation, its state, its reason and the outputs of its step. aCause is the workbench step that asks (<operation id>#<step index>): a run with the cause of an earlier run that was admitted, in this VM session or an earlier one (the agent journal holds it, with its outputs), answers that run as it ended, so a retried workbench step never runs twice; an earlier refusal is no answer, so the step runs."

	^ self
		answerOf: ((self earlierRunCausedBy: aCause)
				ifNil: [ self submitSingle: aRecord causedBy: aCause ])
]

{ #category : 'accessing' }
GtLStartupRun >> scope [
	"Where my startup is kept and which startup is current: the image's own on my class side, unless an example gives one of its own."

	^ scope ifNil: [ self class scope ]
]

{ #category : 'accessing' }
GtLStartupRun >> scope: aStartupScope [
	scope := aStartupScope
]

{ #category : 'accessing' }
GtLStartupRun >> sessionDirectory [
	^ sessionDirectory
]

{ #category : 'accessing' }
GtLStartupRun >> sessionDirectory: aDirectory [
	sessionDirectory := aDirectory
]

{ #category : 'accessing' }
GtLStartupRun >> spec [
	^ descriptor spec
]

{ #category : 'running' }
GtLStartupRun >> startAddedServiceNamed: aName [
	^ self startAddedServiceNamed: aName causedBy: nil
]

{ #category : 'running' }
GtLStartupRun >> startAddedServiceNamed: aName causedBy: aCause [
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
GtLStartupRun >> startBeaconLog [
	"With Beacon in the image (Gt4Llm-Operations-Beacon is loaded when the image has Beacon), the events of this VM session's operations go to logs/beacon-agent-<VM session>.jsonl, which the workbench never deletes. The class is named through the image environment, so an image without that package starts as well."

	self imageEnvironment beaconObserverClass
		ifNotNil: [ :aClass | 
			beaconObserver := aClass origin: environment.
			beaconObserver accept: environment host.
			environment addObserver: beaconObserver.
			beaconObserver writeTo: self beaconLogFile ]
]

{ #category : 'running' }
GtLStartupRun >> startHeartbeat [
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
GtLStartupRun >> startWatchdog [
	"Like the heartbeat, only a startup that ran and was not refused watches the image."

	self isStarted ifFalse: [ ^ self ].
	(self
		keep: (GtLImageWatchdog sessionDirectory: sessionDirectory)
		as: 'watchdog') start
]

{ #category : 'private' }
GtLStartupRun >> startupOperationAt: anId [
	"The operation of the first startup of my VM session and folder: the current run's, else as my journal reads it back."

	self currentRun
		ifNotNil: [ :aRun | 
			(aRun operation notNil and: [ aRun operation id = anId ])
				ifTrue: [ ^ aRun operation ] ].
	^ (GtLJournal file: self journalFile) operationAt: anId
]

{ #category : 'accessing' }
GtLStartupRun >> startupOperationId [
	^ environment ids role , '-' , environment ids vmSession , '-startup'
]

{ #category : 'running' }
GtLStartupRun >> startupPlan [
	"The plan of spec.startupSteps; its id names the agent image, the VM session and the startup: a second startup of this VM session names the same operation, a later VM session another."

	^ (GtLStartupPlanner new planFor: Dictionary new on: target)
		id: self startupOperationId;
		yourself
]

{ #category : 'accessing' }
GtLStartupRun >> status [
	^ status
]

{ #category : 'accessing' }
GtLStartupRun >> statusOf: aLabel at: aKey [
	^ status steps
		detect: [ :each | (each at: 'label') = aLabel ]
		ifFound: [ :anEntry | anEntry at: aKey ifAbsent: [ nil ] ]
		ifNone: [ nil ]
]

{ #category : 'accessing' }
GtLStartupRun >> steps [
	^ descriptor spec startupSteps
]

{ #category : 'beacon' }
GtLStartupRun >> stopBeaconLog [
	beaconObserver ifNotNil: [ :anObserver | anObserver stop ]
]

{ #category : 'running' }
GtLStartupRun >> stopHeartbeat [
	heartbeatProcess ifNotNil: [ :aProcess | GtLOperation terminateProcess: aProcess ].
	heartbeatProcess := nil
]

{ #category : 'running' }
GtLStartupRun >> stopWatchdog [
	(self keptObjects removeKey: 'watchdog' ifAbsent: [ nil ])
		ifNotNil: [ :aWatchdog | aWatchdog stop ]
]

{ #category : 'private - single steps' }
GtLStartupRun >> submitSingle: aRecord causedBy: aCause [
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
GtLStartupRun >> suspendRestored: aProcess [
	"Primitive 88 takes a waiting process off its semaphore: resumed as it is, its wait would return as if signalled. Its pc is backed up to the send of #wait, so that it waits again when resumed."

	| aList aContext |
	aList := aProcess suspend.
	(aList isNil or: [ aList == (Processor waitingProcessesAt: aProcess priority) ])
		ifTrue: [ ^ self ].
	aContext := aProcess suspendedContext.
	aContext pc: (aContext method pcPreviousTo: aContext pc)
]

{ #category : 'restored processes' }
GtLStartupRun >> suspendRestoredProcesses [
	"They stay in the image, held for Resume or Terminate."

	^ self
		restoredProcessesIn: 'running'
		become: 'suspended'
		by: [ :aProcess | self suspendRestored: aProcess ]
]

{ #category : 'accessing' }
GtLStartupRun >> target [
	^ target
]

{ #category : 'restored processes' }
GtLStartupRun >> terminateRestoredProcesses [
	^ self
		restoredProcessesIn: 'suspended'
		become: 'terminated'
		by: [ :aProcess | GtLOperation terminateProcess: aProcess ]
]

{ #category : 'accessing' }
GtLStartupRun >> traceFile [
	^ sessionDirectory / 'logs' / 'startup.jsonl'
]

{ #category : 'private - single steps' }
GtLStartupRun >> valueOfSingle: aJsonString [
	"The outputs of the step of a single-step run that ended done; one that did not signals its reason, as a failed step always has."

	| anAnswer |
	anAnswer := GtLAtomicFile jsonFromString: aJsonString.
	(anAnswer at: 'state') = 'done'
		ifFalse: [ ^ self
				error: ((anAnswer at: 'reason') ifNil: [ 'the step ended ' , (anAnswer at: 'state') ]) ].
	^ (anAnswer at: 'outputs') at: '1' ifAbsent: [ Dictionary new ]
]

{ #category : 'accessing' }
GtLStartupRun >> vmSessionId [
	^ vmSessionId
]

{ #category : 'accessing' }
GtLStartupRun >> vmSessionId: aString [
	vmSessionId := aString
]

{ #category : 'accessing' }
GtLStartupRun >> watchdog [
	^ self keptObjects at: 'watchdog' ifAbsent: [ nil ]
]

{ #category : 'writing' }
GtLStartupRun >> writeStatus [
	status heartbeat: DateAndTime now.
	status writeToDirectory: sessionDirectory
]
