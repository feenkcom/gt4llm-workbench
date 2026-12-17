"
I am one kind of operation of a workbench's registry: my key and label, my gate (the states that allow me and the conditions I need), my builder (a block that adds the steps of an operation), my default arguments when I take some (a prompt, a checkpoint), what the toolbar does for me, whether I start an image, and whether my menu item shows my plan first. Built-in and client kinds are class-side methods with the pragma <gtLWorkbenchOperationKind:>.
"
Class {
	#name : 'GtLOperationKind',
	#superclass : 'Object',
	#instVars : [
		'key',
		'label',
		'stateKeys',
		'conditions',
		'builder',
		'defaultArguments',
		'userAction',
		'isToolbarAction',
		'startsImage',
		'isDestructive',
		'isLifecycleAction',
		'showsItsPlan'
	],
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'built-in kinds' }
GtLOperationKind class >> answerPermission [
	"In the Actions menu: its own action lists the pending requests with their options (GtLPermissionsPage); the operation takes the chosen answer."

	<gtLWorkbenchOperationKind: 91>
	^ (self
		key: #answerPermission
		label: 'Answer permission'
		states: #(#running #adopted))
		needs: GtLOperationCondition needsAgent;
		needs: GtLOperationCondition needsPendingPermission;
		defaultArguments: [ :aWorkSession | nil ];
		builder: [ :anOperation :aWorkSession :aPermissionAnswer | 
			aWorkSession launchMode
				addAnswerPermissionStepsTo: anOperation
				for: aWorkSession
				answer: aPermissionAnswer ];
		userAction: [ :aWorkSession :anElement | anElement phlow spawnObject: (GtLPermissionsPage workSession: aWorkSession) ];
		yourself
]

{ #category : 'kinds' }
GtLOperationKind class >> applyGatheredChanges [
	"In the Lifecycle menu next to Gather changes and in the gathered changes' view, not the toolbar: it applies the selection of the latest Gather."

	<gtLWorkbenchOperationKind: 112>
	^ (self
		key: #applyGatheredChanges
		label: 'Apply gathered changes'
		states: #(#running #adopted #stopped #startupFailed #unresponsive #imageDownAgentAlive))
		needs: GtLOperationCondition needsGatheredChanges;
		defaultArguments: [ :aWorkSession | aWorkSession latestGatheredChanges ];
		builder: [ :anOperation :aWorkSession :aGatheredChanges | 
			(GtLChangesApplyStepBuilder workSession: aWorkSession changes: aGatheredChanges)
				addStepsTo: anOperation ];
		beLifecycleAction;
		yourself
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> changeCodeSync [
	"In the Lifecycle menu of a stopped work session: its own action lists the code syncs with what each would do (GtLCodeSyncPage); the operation takes the chosen one."

	<gtLWorkbenchOperationKind: 155>
	^ (self
		key: #changeCodeSync
		label: 'Change workbench code'
		states: #(#stopped #incomplete))
		defaultArguments: [ :aWorkSession | nil ];
		builder: [ :anOperation :aWorkSession :aCodeSync | 
			(GtLCodeSyncChangeStepBuilder workSession: aWorkSession codeSync: aCodeSync)
				addStepsTo: anOperation ];
		userAction: [ :aWorkSession :anElement | anElement phlow spawnObject: (GtLCodeSyncPage workSession: aWorkSession) ];
		beToolbarAction;
		beLifecycleAction;
		yourself
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> closeWorlds [
	<gtLWorkbenchOperationKind: 96>
	^ (self
		key: #closeWorlds
		label: 'Close all worlds'
		states: #(#running #adopted))
		needs: GtLOperationCondition needsWindowedVm;
		builder: [ :anOperation :aWorkSession :theArguments | (GtLImageWorldsStepBuilder workSession: aWorkSession) addCloseWorldsStepsTo: anOperation ];
		yourself
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> continueFromStopped [
	<gtLWorkbenchOperationKind: 85>
	^ (self
		key: #continueFromStopped
		label: 'Start and continue'
		states: #(#stopped))
		needs: GtLOperationCondition needsAgent;
		needs: GtLOperationCondition needsContinuableConversation;
		defaultArguments: [ :aWorkSession | GtLAgentLaunch continueConversationWith: '' ];
		builder: [ :anOperation :aWorkSession :anAgentLaunch | 
			(GtLImageStartStepBuilder workSession: aWorkSession)
				addStartImageStepsTo: anOperation.
			(GtLAgentStartStepBuilder workSession: aWorkSession)
				addLaunchStepsTo: anOperation
				launch: anAgentLaunch ];
		beToolbarAction;
		beImageStart;
		yourself
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> create [
	<gtLWorkbenchOperationKind: 10>
	^ (self
		key: #create
		label: 'Create'
		states: #())
		builder: [ :anOperation :aWorkSession :aRequest | 
			(GtLWorkSessionCreationStepBuilder workSession: aWorkSession request: aRequest)
				addStepsTo: anOperation ];
		beImageStart;
		yourself
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> debugStartup [
	<gtLWorkbenchOperationKind: 135>
	^ (self
		key: #debugStartup
		label: 'Debug'
		states: #(#startupFailed))
		builder: [ :anOperation :aWorkSession :theArguments | 
			(GtLProblemInspectionStepBuilder workSession: aWorkSession)
				addDebugStartupStepsTo: anOperation ];
		userAction: [ :aWorkSession :anElement | 
			| anOperation |
			anOperation := aWorkSession submitOperation: #debugStartup.
			anElement phlow spawnObject: aWorkSession startupFailure.
			anOperation ];
		beToolbarAction;
		yourself
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> delete [
	<gtLWorkbenchOperationKind: 160>
	^ (self
		key: #delete
		label: 'Delete'
		states: #(#stopped #incomplete #descriptorProblem))
		builder: [ :anOperation :aWorkSession :theArguments | 
			(GtLWorkSessionDeletion workSession: aWorkSession withAgentFolder: false)
				addStepsTo: anOperation ];
		beToolbarAction;
		beLifecycleAction;
		beShowingItsPlan;
		beDestructive;
		yourself
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> deleteWithAgentFolder [
	<gtLWorkbenchOperationKind: 170>
	^ (self
		key: #deleteWithAgentFolder
		label: 'Delete with agent folder'
		states: #(#stopped #incomplete))
		builder: [ :anOperation :aWorkSession :theArguments | 
			(GtLWorkSessionDeletion workSession: aWorkSession withAgentFolder: true)
				addStepsTo: anOperation ];
		beToolbarAction;
		beLifecycleAction;
		beShowingItsPlan;
		beDestructive;
		yourself
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> gatherChanges [
	"Its action opens the gathered changes next to the element once the operation is done, where the user applies the selected ones."

	<gtLWorkbenchOperationKind: 110>
	^ (self
		key: #gatherChanges
		label: 'Gather changes'
		states: #(#running #adopted #stopped #startupFailed #unresponsive #imageDownAgentAlive))
		builder: [ :anOperation :aWorkSession :theArguments | aWorkSession codeTransfer addGatherStepsTo: anOperation for: aWorkSession ];
		userAction: [ :aWorkSession :anElement | 
			aWorkSession gatherChanges
				whenEnded: [ :anEndedOperation | 
					anEndedOperation isDone
						ifTrue: [ BlTaskAction
								enqueueElement: anElement
								action: [ anElement phlow spawnObject: anEndedOperation result ] ] ];
				yourself ];
		beToolbarAction;
		beLifecycleAction;
		yourself
]

{ #category : 'kinds' }
GtLOperationKind class >> interruptImage [
	<gtLWorkbenchOperationKind: 45>
	^ (self
		key: #interruptImage
		label: 'Interrupt the busy process'
		states: #(#unresponsive))
		needs: GtLOperationCondition needsLiveImage;
		builder: [ :anOperation :aWorkSession :theArguments | 
			(GtLImageInterruptStepBuilder workSession: aWorkSession)
				addInterruptImageStepsTo: anOperation ];
		beLifecycleAction;
		yourself
]

{ #category : 'instance creation' }
GtLOperationKind class >> key: aSymbol label: aString states: anArray [
	^ self new
		setKey: aSymbol
		label: aString
		states: anArray
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> killImage [
	<gtLWorkbenchOperationKind: 50>
	^ (self
		key: #killImage
		label: 'Kill image'
		states: #(#running #adopted #starting #startupFailed #unresponsive #descriptorProblem))
		needs: GtLOperationCondition needsLiveImage;
		builder: [ :anOperation :aWorkSession :theArguments | (GtLImageStopStepBuilder workSession: aWorkSession) addKillImageStepsTo: anOperation ];
		beToolbarAction;
		beLifecycleAction;
		beDestructive;
		yourself
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> launchAgent [
	<gtLWorkbenchOperationKind: 70>
	^ (self
		key: #launchAgent
		label: 'New conversation'
		states: #(#running #adopted))
		needs: GtLOperationCondition needsAgent;
		needs: GtLOperationCondition needsNoLiveAgentRun;
		defaultArguments: [ :aWorkSession | GtLAgentLaunch newConversationWith: '' ];
		builder: [ :anOperation :aWorkSession :anAgentLaunch | 
			(GtLAgentStartStepBuilder workSession: aWorkSession)
				addLaunchStepsTo: anOperation
				launch: anAgentLaunch ];
		yourself
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> openFolder [
	<gtLWorkbenchOperationKind: 165>
	^ (self
		key: #openFolder
		label: 'Open folder'
		states: #(#descriptorProblem))
		builder: [ :anOperation :aWorkSession :theArguments | 
			(GtLProblemInspectionStepBuilder workSession: aWorkSession)
				addOpenFolderStepsTo: anOperation ];
		userAction: [ :aWorkSession :anElement | 
			| anOperation |
			anOperation := aWorkSession submitOperation: #openFolder.
			anElement phlow spawnObject: aWorkSession directory.
			anOperation ];
		beToolbarAction;
		yourself
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> openWorld [
	"In the Actions menu, not the toolbar: a running image's toolbar is full. The launch mode adds what shows in the new world (the ACP tab)."

	<gtLWorkbenchOperationKind: 95>
	^ (self
		key: #openWorld
		label: 'Open a GT window'
		states: #(#running #adopted))
		needs: (GtLOperationCondition
				needsWindowedVmHinting: 'stop it and use Start with a GT window');
		builder: [ :anOperation :aWorkSession :theArguments | (GtLImageWorldsStepBuilder workSession: aWorkSession) addOpenWorldStepsTo: anOperation ];
		yourself
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> reallocatePorts [
	<gtLWorkbenchOperationKind: 60>
	^ (self
		key: #reallocatePorts
		label: 'Reallocate ports'
		states: #(#conflict))
		builder: [ :anOperation :aWorkSession :theArguments | 
			(GtLServiceChangeStepBuilder workSession: aWorkSession)
				addReallocatePortsStepsTo: anOperation ];
		beToolbarAction;
		beLifecycleAction;
		yourself
]

{ #category : 'kinds' }
GtLOperationKind class >> refreshConfiguration [
	<gtLWorkbenchOperationKind: 115>
	^ (self
		key: #refreshConfiguration
		label: 'Refresh configuration'
		states: #(#running #adopted #stopped #startupFailed #unresponsive #imageDownAgentAlive))
		needs: GtLOperationCondition needsAgent;
		builder: [ :anOperation :aWorkSession :theArguments | (GtLAgentFolderRefresh workSession: aWorkSession) addStepsTo: anOperation ];
		yourself
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> refreshImage [
	<gtLWorkbenchOperationKind: 140>
	^ (self
		key: #refreshImage
		label: 'Refresh image'
		states: #(#stopped))
		needs: GtLOperationCondition needsOwnedImage;
		builder: [ :anOperation :aWorkSession :theArguments | 
			(GtLImageRefreshStepBuilder workSession: aWorkSession)
				addRefreshStepsTo: anOperation ];
		beToolbarAction;
		beLifecycleAction;
		beShowingItsPlan;
		yourself
]

{ #category : 'accessing' }
GtLOperationKind class >> registeredPragmas [
	^ ((Pragma allNamed: #gtLWorkbenchOperationKind: in: self class)
		asSortedCollection: [ :a :b | 
			(a argumentAt: 1) < (b argumentAt: 1)
				or: [ (a argumentAt: 1) = (b argumentAt: 1)
						and: [ a methodSelector <= b methodSelector ] ] ]) asArray
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> resumeAfterSelfUpdate [
	"In the Actions menu, not the toolbar: an adopted image's toolbar is full."

	<gtLWorkbenchOperationKind: 97>
	^ (self
		key: #resumeAfterSelfUpdate
		label: 'Resume after a self-update'
		states: #(#adopted))
		builder: [ :anOperation :aWorkSession :theArguments | 
			(GtLImageStartStepBuilder workSession: aWorkSession)
				addResumeAfterSelfUpdateStepsTo: anOperation ];
		yourself
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> resumeAgent [
	<gtLWorkbenchOperationKind: 80>
	^ (self
		key: #resumeAgent
		label: 'Continue the conversation'
		states: #(#running #adopted))
		needs: GtLOperationCondition needsAgent;
		needs: GtLOperationCondition needsContinuableConversation;
		defaultArguments: [ :aWorkSession | GtLAgentLaunch continueConversationWith: '' ];
		builder: [ :anOperation :aWorkSession :anAgentLaunch | 
			(GtLAgentStartStepBuilder workSession: aWorkSession)
				addLaunchStepsTo: anOperation
				launch: anAgentLaunch ];
		yourself
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> retry [
	<gtLWorkbenchOperationKind: 20>
	^ (self
		key: #retry
		label: 'Retry'
		states: #(#incomplete))
		builder: [ :anOperation :aWorkSession :theArguments | 
			(GtLConversationImportStepBuilder pendingIn: aWorkSession)
				ifNotNil: [ :anImport | anImport addStepsTo: anOperation ].
			(GtLImageStartStepBuilder workSession: aWorkSession)
				addProvisionAndStartStepsTo: anOperation ];
		beToolbarAction;
		beImageStart;
		yourself
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> shutdown [
	<gtLWorkbenchOperationKind: 130>
	^ (self
		key: #shutdown
		label: 'Shut down'
		states: #(#running #adopted #starting #startupFailed #unresponsive #imageDownAgentAlive))
		builder: [ :anOperation :aWorkSession :theArguments | (GtLImageStopStepBuilder workSession: aWorkSession) addShutdownStepsTo: anOperation ];
		beToolbarAction;
		beLifecycleAction;
		beShowingItsPlan;
		yourself
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> startImage [
	<gtLWorkbenchOperationKind: 30>
	^ (self
		key: #startImage
		label: 'Start image'
		states: #(#stopped #imageDownAgentAlive))
		needs: GtLOperationCondition needsFreeInstallation;
		builder: [ :anOperation :aWorkSession :theArguments | (GtLImageStartStepBuilder workSession: aWorkSession) addStartImageStepsTo: anOperation ];
		beToolbarAction;
		beLifecycleAction;
		beImageStart;
		yourself
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> startMcpServer [
	<gtLWorkbenchOperationKind: 100>
	^ (self
		key: #startMcpServer
		label: 'Start MCP server'
		states: #(#running #adopted))
		builder: [ :anOperation :aWorkSession :theArguments | 
			(GtLServiceChangeStepBuilder workSession: aWorkSession)
				addStartMcpServerStepsTo: anOperation ];
		beToolbarAction;
		beLifecycleAction;
		yourself
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> startWithWindow [
	"A headless image cannot show a window later: it starts again with one, in the states of Start image."

	<gtLWorkbenchOperationKind: 31>
	^ (self
		key: #startWithWindow
		label: 'Start with a GT window'
		states: #(#stopped #imageDownAgentAlive))
		needs: GtLOperationCondition needsHeadlessVm;
		needs: GtLOperationCondition needsFreeInstallation;
		builder: [ :anOperation :aWorkSession :theArguments | 
			(GtLImageStartStepBuilder workSession: aWorkSession)
				addStartWithAGtWindowStepsTo: anOperation ];
		beToolbarAction;
		beLifecycleAction;
		beImageStart;
		yourself
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> stopAgent [
	<gtLWorkbenchOperationKind: 90>
	^ (self
		key: #stopAgent
		label: 'Stop agent'
		states: #(#running #adopted #imageDownAgentAlive))
		needs: GtLOperationCondition needsAgent;
		needs: GtLOperationCondition needsLiveAgentRun;
		builder: [ :anOperation :aWorkSession :theArguments | (GtLAgentStopStepBuilder workSession: aWorkSession) addStopAgentStepTo: anOperation ];
		beToolbarAction;
		yourself
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> stopImage [
	<gtLWorkbenchOperationKind: 40>
	^ (self
		key: #stopImage
		label: 'Stop image'
		states: #(#running #adopted #starting #startupFailed #unresponsive #descriptorProblem))
		needs: GtLOperationCondition needsLiveImage;
		builder: [ :anOperation :aWorkSession :theArguments | (GtLImageStopStepBuilder workSession: aWorkSession) addStopImageStepsTo: anOperation ];
		beToolbarAction;
		beLifecycleAction;
		yourself
]

{ #category : 'kinds' }
GtLOperationKind class >> suspendRestoredProcesses [
	<gtLWorkbenchOperationKind: 46>
	^ (self
		key: #suspendRestoredProcesses
		label: 'Suspend the restored processes'
		states: #(#running))
		needs: GtLOperationCondition needsLiveImage;
		needs: GtLOperationCondition needsRunningRestoredProcess;
		builder: [ :anOperation :aWorkSession :theArguments | 
			(GtLRestoredProcessSuspensionStepBuilder workSession: aWorkSession)
				addSuspendStepsTo: anOperation ];
		beLifecycleAction;
		yourself
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> syncChanges [
	<gtLWorkbenchOperationKind: 120>
	^ (self
		key: #syncChanges
		label: 'Sync changes'
		states: #(#running #adopted))
		defaultArguments: [ :aWorkSession | GtLChangesSelection allChanges ];
		builder: [ :anOperation :aWorkSession :aSelection | 
			aWorkSession codeTransfer
				addSyncStepsTo: anOperation
				for: aWorkSession
				after: aSelection checkpoint ];
		userAction: [ :aWorkSession :anElement | anElement phlow spawnObject: (GtLSyncChangesPage workSession: aWorkSession) ];
		beToolbarAction;
		beLifecycleAction;
		yourself
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> updateImage [
	<gtLWorkbenchOperationKind: 150>
	^ (self
		key: #updateImage
		label: 'Update image'
		states: #(#stopped))
		needs: GtLOperationCondition needsOwnedImage;
		builder: [ :anOperation :aWorkSession :theArguments | 
			(GtLImageRefreshStepBuilder workSession: aWorkSession)
				addUpdateStepsTo: anOperation ];
		beToolbarAction;
		beLifecycleAction;
		beShowingItsPlan;
		beImageStart;
		yourself
]

{ #category : 'building' }
GtLOperationKind >> addStepsTo: anOperation for: aWorkSession with: theArguments [
	builder
		value: anOperation
		value: aWorkSession
		value: theArguments
]

{ #category : 'initialization' }
GtLOperationKind >> beDestructive [
	isDestructive := true
]

{ #category : 'building' }
GtLOperationKind >> beImageStart [
	startsImage := true
]

{ #category : 'accessing' }
GtLOperationKind >> beLifecycleAction [
	isLifecycleAction := true
]

{ #category : 'building' }
GtLOperationKind >> beShowingItsPlan [
	showsItsPlan := true
]

{ #category : 'building' }
GtLOperationKind >> beToolbarAction [
	isToolbarAction := true
]

{ #category : 'building' }
GtLOperationKind >> builder: aBlock [
	"aBlock adds the steps of an operation of this kind: [ :anOperation :aWorkSession :theArguments | ... ]. It runs once, inside the operation's process."

	builder := aBlock
]

{ #category : 'gate' }
GtLOperationKind >> conditions [
	^ conditions
]

{ #category : 'arguments' }
GtLOperationKind >> defaultArguments: aBlock [
	"A kind that takes arguments (a prompt, a checkpoint) answers its default arguments for a work session: [ :aWorkSession | ... ]."

	defaultArguments := aBlock
]

{ #category : 'arguments' }
GtLOperationKind >> defaultArgumentsFor: aWorkSession [
	^ defaultArguments ifNotNil: [ :aBlock | aBlock value: aWorkSession ]
]

{ #category : 'gate' }
GtLOperationKind >> gateText [
	^ String
		streamContents: [ :aStream | 
			aStream
				nextPutAll: (stateKeys isEmpty ifTrue: [ 'a new work session' ] ifFalse: [ self statesText ]).
			conditions
				ifNotEmpty: [ aStream
						nextPutAll: '; needs ';
						nextPutAll: (', ' join: (conditions collect: [ :each | each label ])) ] ]
]

{ #category : 'building' }
GtLOperationKind >> hasBuilder [
	^ builder notNil
]

{ #category : 'accessing' }
GtLOperationKind >> hasUserAction [
	^ userAction notNil
]

{ #category : 'testing' }
GtLOperationKind >> isAllowedIn: aState [
	^ stateKeys includes: aState key
]

{ #category : 'testing' }
GtLOperationKind >> isDestructive [
	"A destructive kind is confirmed by showing its plan before it runs."

	^ isDestructive == true
]

{ #category : 'testing' }
GtLOperationKind >> isLifecycleAction [
	"A lifecycle kind (start, stop, kill, gather, sync, update, delete) is offered by the Lifecycle menu, not by the toolbar's buttons."

	^ isLifecycleAction == true
]

{ #category : 'testing' }
GtLOperationKind >> isToolbarAction [
	^ isToolbarAction
]

{ #category : 'accessing' }
GtLOperationKind >> key [
	^ key
]

{ #category : 'accessing' }
GtLOperationKind >> label [
	^ label
]

{ #category : 'gate' }
GtLOperationKind >> needs: aCondition [
	conditions add: aCondition
]

{ #category : 'user action' }
GtLOperationKind >> performOn: aWorkSession from: anElement [
	^ userAction
		ifNil: [ aWorkSession submitOperation: key ]
		ifNotNil: [ :aBlock | aBlock value: aWorkSession value: anElement ]
]

{ #category : 'printing' }
GtLOperationKind >> printOn: aStream [
	aStream
		nextPutAll: label;
		nextPutAll: ' (';
		nextPutAll: self gateText;
		nextPutAll: ')'
]

{ #category : 'gate' }
GtLOperationKind >> refusalReasonIn: aStatus [
	^ self refusalReasonIn: aStatus inTheActionsRow: false
]

{ #category : 'gate' }
GtLOperationKind >> refusalReasonIn: aStatus inTheActionsRow: aBoolean [
	"The conditions that hold whatever the state (GtLOperationCondition>>#precedesTheState) come first: a work session without an agent says so in every state. In a row of the Actions view (aBoolean), beside my label and the badge that shows the state, both are left out: needs Incomplete."

	(self
		refusingConditionAmong: (conditions select: [ :each | each precedesTheState ])
		in: aStatus) ifNotNil: [ :aCondition | ^ aCondition refusalReasonIn: aStatus ].
	(self isAllowedIn: aStatus state)
		ifFalse: [ ^ aBoolean
				ifTrue: [ 'needs ' , self statesText ]
				ifFalse: [ label , ' needs ' , self statesText , ' (now ' , aStatus label , ')' ] ].
	^ (self refusingConditionAmong: conditions in: aStatus)
		ifNotNil: [ :aCondition | aCondition refusalReasonIn: aStatus ]
]

{ #category : 'private' }
GtLOperationKind >> refusingConditionAmong: theConditions in: aStatus [
	^ theConditions
		detect: [ :each | (each refusalReasonIn: aStatus) notNil ]
		ifNone: [ nil ]
]

{ #category : 'initialization' }
GtLOperationKind >> setKey: aSymbol label: aString states: anArray [
	key := aSymbol.
	label := aString.
	stateKeys := anArray.
	conditions := OrderedCollection new.
	isToolbarAction := false.
	startsImage := false
]

{ #category : 'refusal' }
GtLOperationKind >> shortRefusalReasonIn: aStatus [
	"refusalReasonIn: in a few words: the one state it needs, or for a kind several states allow the state it is refused in (GtLWorkSessionState>>#shortLabel, #notWhileText); else what a condition misses."

	(self
		refusingConditionAmong: (conditions select: [ :each | each precedesTheState ])
		in: aStatus) ifNotNil: [ :aCondition | ^ aCondition shortRefusalIn: aStatus ].
	(self isAllowedIn: aStatus state)
		ifFalse: [ ^ stateKeys size = 1
				ifTrue: [ 'needs '
						, (GtLWorkSessionState all detect: [ :each | each key = stateKeys anyOne ])
								shortLabel ]
				ifFalse: [ aStatus state notWhileText ] ].
	^ (self refusingConditionAmong: conditions in: aStatus)
		ifNotNil: [ :aCondition | aCondition shortRefusalIn: aStatus ]
]

{ #category : 'testing' }
GtLOperationKind >> showsItsPlan [
	"Its menu item is a submenu with the plan, where the user runs it or inspects it first, as GT previews a refactoring."

	^ showsItsPlan == true
]

{ #category : 'testing' }
GtLOperationKind >> startsImage [
	^ startsImage
]

{ #category : 'accessing' }
GtLOperationKind >> stateKeys [
	^ stateKeys
]

{ #category : 'accessing' }
GtLOperationKind >> statesText [
	"The labels of the states that allow me, as a person reads them: 'Stopped, Incomplete or Descriptor problem'."

	| theLabels |
	theLabels := stateKeys
			collect: [ :aKey | (GtLWorkSessionState all detect: [ :each | each key = aKey ]) label ].
	theLabels size = 1 ifTrue: [ ^ theLabels first ].
	^ (', ' join: theLabels allButLast) , ' or ' , theLabels last
]

{ #category : 'arguments' }
GtLOperationKind >> takesArguments [
	^ defaultArguments notNil
]

{ #category : 'user action' }
GtLOperationKind >> userAction: aBlock [
	"What the toolbar does for this kind when it does more than submit it: [ :aWorkSession :anElement | ... ], anElement being the button."

	userAction := aBlock
]
