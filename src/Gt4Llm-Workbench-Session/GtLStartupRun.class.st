"
I run the image-side startup steps of a work session's spec in a session image, once per VM session. I write logs/startup.log and the image status file (startup-status.json). Ready means all fatal steps are done; a fatal failure fails the run and skips the remaining steps.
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
		'completedRuns',
		'portOverrides',
		'heartbeatProcess',
		'stepRecords',
		'heartbeatPeriod',
		'platform',
		'imageEnvironment'
	],
	#classVars : [
		'CompletedRuns',
		'Current',
		'LoadedCodeDigest'
	],
	#category : 'Gt4Llm-Workbench-Session-Image',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'Image'
}

{ #category : 'accessing' }
GtLStartupRun class >> codeVersion [
	"The version of the image-side protocol of this session package: what the manager relies on in the image (the descriptor it reads, the status and the files it writes, the sources the manager evaluates through the channel). Raise it by one when that changes; the digest of the loaded code stays its identity (loadedCodeDigest). A push when older compares it (GtLPushWhenOlderCodeSync); code from before it counts as 0. Version 3 reads session.json format 1, the shape of the format reset; code of version 2 or lower reads an older session.json and is pushed over by a push when older."

	^ 3
]

{ #category : 'accessing' }
GtLStartupRun class >> completedRuns [
	^ CompletedRuns ifNil: [ CompletedRuns := Set new ]
]

{ #category : 'constants' }
GtLStartupRun class >> copiedStackDepth [
	^ 40
]

{ #category : 'accessing' }
GtLStartupRun class >> current [
	^ Current
]

{ #category : 'running' }
GtLStartupRun class >> forDescriptorFile: aFile portOverrides: aDictionary heartbeatPeriod: aDuration [
	"A run of the descriptor that has not run yet: its identity is the current process as the platform tells it (GtLPlatform class>>current)."

	| aRun |
	aRun := self new.
	^ aRun
		descriptor: (GtLWorkSessionDescriptor readFromDirectory: aFile parent);
		sessionDirectory: aFile parent;
		vmSessionId: Smalltalk session id asString;
		processIdentity: (GtLProcessIdentity ofCurrentImageOn: aRun platform);
		portOverrides: aDictionary;
		heartbeatPeriod: aDuration;
		yourself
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
	"The startup script's entry: the period is the manager's setting."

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
	^ (self
		forDescriptorFile: aFile
		portOverrides: aDictionary
		heartbeatPeriod: aDuration)
		runOnce;
		startHeartbeat;
		startWatchdog;
		noteQuittingAtShutDown;
		yourself
]

{ #category : 'system startup' }
GtLStartupRun class >> shutDown: isImageQuitting [
	isImageQuitting ifFalse: [ ^ self ].
	Current
		ifNotNil: [ :aRun | aRun isOfThisVmSession ifTrue: [ aRun noteQuitting ] ]
]

{ #category : 'remote' }
GtLStartupRun class >> sourceToRewriteAgentConfigurationDryRun: aBoolean [
	^ 'GtLStartupRun current rewriteAgentConfigurationDryRun: '
		, aBoolean printString
]

{ #category : 'remote' }
GtLStartupRun class >> sourceToStartAddedServiceNamed: aName [
	^ 'GtLStartupRun current startAddedServiceNamed: ' , aName printString
]

{ #category : 'logging' }
GtLStartupRun >> appendTraceOf: aStep [
	| aLine |
	aLine := OrderedDictionary new
			at: 'vmSession' put: vmSessionId;
			at: 'step' put: aStep label;
			at: 'state' put: (self statusOf: aStep at: 'state');
			at: 'message' put: (self statusOf: aStep at: 'message');
			addAll: (self recordOf: aStep) asDictionary;
			yourself.
	[ self traceFile parent ensureCreateDirectory.
	self traceFile
		writeStreamDo: [ :aStream | 
			aStream setToEnd.
			(NeoJSONWriter on: aStream) nextPut: aLine.
			aStream lf ] ]
		on: Error
		do: [ :anError | self logLines add: 'trace file not writable: ' , anError messageText ]
]

{ #category : 'testing' }
GtLStartupRun >> beatsInThisVmSession [
	^ status notNil
		and: [ status isReady
				and: [ Current == self and: [ vmSessionId = Smalltalk session id asString ] ] ]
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

{ #category : 'accessing' }
GtLStartupRun >> completedRuns [
	^ completedRuns ifNil: [ self class completedRuns ]
]

{ #category : 'accessing' }
GtLStartupRun >> completedRuns: aSet [
	completedRuns := aSet
]

{ #category : 'running' }
GtLStartupRun >> copiedStackOf: anError [
	"The manager runs in another image: it gets the stack as lines, as GtLWorkSessionOperation>>recordFailure: copies it."

	^ (anError signalerContext
		ifNil: [ #() ]
		ifNotNil: [ :aContext | (aContext stackOfSize: self class copiedStackDepth) collect: [ :each | each printString ] ])
		asArray
]

{ #category : 'accessing' }
GtLStartupRun >> currentEpiceaHead [
	^ [ | aReference |
	aReference := EpMonitor current log headReference.
	aReference globalName , ':' , aReference localName printString ]
		on: Error
		do: [ :anError | nil ]
]

{ #category : 'accessing' }
GtLStartupRun >> descriptor [
	^ descriptor
]

{ #category : 'accessing' }
GtLStartupRun >> descriptor: aDescriptor [
	descriptor := aDescriptor
]

{ #category : 'services' }
GtLStartupRun >> fallbackPortsFor: aService [
	"The range of the service's kind without the ports of other work sessions, from the port plan the manager wrote at Reserve ports; none without a plan."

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
	status ifNil: [ ^ aView empty ].
	^ aView columnedTree
		title: 'Steps';
		priority: 10;
		question: 'Which startup steps did the session image run, when, for how long, how did each end and what did it do?';
		items: [ self steps collect: [ :each | GtLStartupStepTrace of: each in: self ] ];
		children: [ :each | each traceChildren ];
		column: 'Step / entry'
			text: [ :each | each traceLabel ]
			width: 200;
		column: 'Started'
			text: [ :each | each traceTimeText ]
			width: 70;
		column: 'Duration'
			text: [ :each | each traceDurationText ]
			width: 70;
		column: 'What' text: [ :each | each traceDetailText ]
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
GtLStartupRun >> imageEnvironment [
	^ imageEnvironment ifNil: [ imageEnvironment := GtLSessionImageEnvironment new ]
]

{ #category : 'accessing' }
GtLStartupRun >> imageEnvironment: anImageEnvironment [
	imageEnvironment := anImageEnvironment
]

{ #category : 'shut down' }
GtLStartupRun >> isOfThisVmSession [
	^ vmSessionId = Smalltalk session id asString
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

{ #category : 'private - running' }
GtLStartupRun >> markStep: aStep as: aState message: aMessageOrNil [
	^ status
		step: aStep label
		state: aState
		fatal: aStep isFatal
		message: aMessageOrNil
]

{ #category : 'private - running' }
GtLStartupRun >> markStep: aStep failed: anError [
	self
		markStep: aStep
		as: #failed
		message: anError messageText.
	status step: aStep label stack: (self copiedStackOf: anError).
	self log: aStep label , ': failed: ' , anError messageText.
	aStep isFatal ifTrue: [ status state: #failed ]
]

{ #category : 'shut down' }
GtLStartupRun >> noteQuitting [
	"The manager reads this state of an ended image process as a quit, not a crash."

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
GtLStartupRun >> platform [
	^ platform ifNil: [ platform := GtLPlatform current ]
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

{ #category : 'accessing' }
GtLStartupRun >> recordOf: aStep [
	^ self stepRecords at: aStep ifAbsentPut: [ GtLStepRecord new ]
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
	"Refresh configuration of the manager, through the control channel: the descriptor is read again and each step that writes the agent configuration plans its contributions, writing again what the user removed since the session image wrote it, as the manager's Refresh does (a start does not); a dry run answers the rows only, otherwise they are applied too and the plan is kept. Answers the rows as a JSON string."

	| theRows |
	descriptor := GtLWorkSessionDescriptor readFromDirectory: sessionDirectory.
	theRows := (self steps select: [ :each | each isAgentConfigurationStep ])
			flatCollect: [ :aStep | 
				| aPlan |
				aPlan := (aStep planIn: self)
						beRestoringRemoved;
						yourself.
				aBoolean
					ifTrue: [ aPlan rows ]
					ifFalse: [ self keep: aPlan as: aStep label.
						self log: 'Refresh configuration: ' , aStep label.
						aStep apply: aPlan vmSession: vmSessionId ] ].
	^ GtLAtomicFile
		jsonStringOf: (theRows collect: [ :each | each asDictionary ]) asArray
]

{ #category : 'running' }
GtLStartupRun >> run [
	"The image confirms its identity and VM session id in its status file only; workbench.lock is the manager's. The heartbeat and the watchdog of the previous run, brought back by a snapshot, end before this run writes. Every start records the gather baseline of its VM session: the step that applies sent changes records it after the replay, otherwise it is recorded before the steps, so every work session can be gathered."

	Current
		ifNotNil: [ :aPrevious | 
			aPrevious == self
				ifFalse: [ aPrevious
						stopHeartbeat;
						stopWatchdog ] ].
	status := GtLImageStatus new
			state: #starting;
			identity: processIdentity;
			imageDirectory: Smalltalk imageDirectory fullName;
			codeDigest: self class loadedCodeDigest;
			codeVersion: self class codeVersion;
			epiceaHead: self currentEpiceaHead;
			heartbeat: DateAndTime now;
			yourself.
	self log: 'startup of ' , descriptor name , ' in VM session ' , vmSessionId.
	self noteRestoredProcesses.
	self steps
		do: [ :each | 
			status
				step: each label
				state: #pending
				fatal: each isFatal
				message: nil ].
	(self steps anySatisfy: [ :each | each appliesSentChanges ])
		ifFalse: [ GtLApplySentChangesStep
				recordBaselineOf: self
				with: self imageEnvironment epiceaLogAccess ].
	self writeStatus.
	self imageEnvironment guardSocketsFor: self.
	self steps do: [ :each | self runStep: each ].
	status isFailed ifFalse: [ status state: #ready ].
	self log: 'startup ' , status state.
	self writeStatus.
	Current := self
]

{ #category : 'running' }
GtLStartupRun >> runOnce [
	| aKey |
	aKey := vmSessionId , '|' , sessionDirectory fullName.
	(self completedRuns includes: aKey)
		ifTrue: [ ^ self log: 'skipped a second run in VM session ' , vmSessionId ].
	self completedRuns add: aKey.
	self run
]

{ #category : 'running' }
GtLStartupRun >> runStep: aStep [
	| aRecord |
	status isFailed
		ifTrue: [ ^ self
				markStep: aStep
				as: #skipped
				message: 'an earlier fatal step failed' ].
	self
		markStep: aStep
		as: #running
		message: nil.
	self writeStatus.
	aRecord := (self recordOf: aStep)
			start;
			yourself.
	[ aRecord during: [ aStep runIn: self ].
	self
		markStep: aStep
		as: #done
		message: nil.
	self log: aStep label , ': done' ]
		on: Error
		do: [ :anError | self markStep: aStep failed: anError ].
	aRecord end.
	self appendTraceOf: aStep.
	self writeStatus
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
	"The manager added the service and its startup step to session.json while this image runs: the descriptor is read again and only that step runs. Answers the bound port."

	descriptor := GtLWorkSessionDescriptor readFromDirectory: sessionDirectory.
	self
		runStep: (self spec startupSteps detect: [ :each | each startsService: aName ]).
	^ status boundPorts at: aName
]

{ #category : 'running' }
GtLStartupRun >> startHeartbeat [
	"The heartbeat belongs to its VM session: a snapshot brings the process back in the next VM session, where it ends at its first beat without writing, and the next run ends it too."

	status ifNil: [ ^ self ].
	heartbeatProcess := [ [ [ self heartbeatPeriod wait.
		self beatsInThisVmSession ] whileTrue: [ self writeStatus ] ]
			on: Error
			do: [ :anError | self log: 'heartbeat stopped: ' , anError messageText ] ]
			forkAt: Processor userBackgroundPriority
			named: 'GtL work session heartbeat'
]

{ #category : 'running' }
GtLStartupRun >> startWatchdog [
	"Like the heartbeat, only a run that wrote its status watches the image."

	status ifNil: [ ^ self ].
	(self
		keep: (GtLImageWatchdog sessionDirectory: sessionDirectory)
		as: 'watchdog') start
]

{ #category : 'accessing' }
GtLStartupRun >> status [
	^ status
]

{ #category : 'accessing' }
GtLStartupRun >> statusOf: aStep at: aKey [
	^ status steps
		detect: [ :each | (each at: 'label') = aStep label ]
		ifFound: [ :anEntry | anEntry at: aKey ifAbsent: [ nil ] ]
		ifNone: [ nil ]
]

{ #category : 'accessing' }
GtLStartupRun >> stepRecords [
	^ stepRecords ifNil: [ stepRecords := IdentityDictionary new ]
]

{ #category : 'accessing' }
GtLStartupRun >> steps [
	^ descriptor spec startupSteps
]

{ #category : 'running' }
GtLStartupRun >> stopHeartbeat [
	heartbeatProcess ifNotNil: [ :aProcess | aProcess terminate ].
	heartbeatProcess := nil
]

{ #category : 'running' }
GtLStartupRun >> stopWatchdog [
	(self keptObjects removeKey: 'watchdog' ifAbsent: [ nil ])
		ifNotNil: [ :aWatchdog | aWatchdog stop ]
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

{ #category : 'restored processes' }
GtLStartupRun >> terminateRestoredProcesses [
	^ self
		restoredProcessesIn: 'suspended'
		become: 'terminated'
		by: [ :aProcess | aProcess terminate ]
]

{ #category : 'accessing' }
GtLStartupRun >> traceFile [
	^ sessionDirectory / 'logs' / 'startup.jsonl'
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
