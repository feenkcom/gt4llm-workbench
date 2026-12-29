"
I am one kind of operation a work session or the workbench can be asked for, such as Stop image or Delete: an entry of the workbench's registry.

A kind says what can be asked and when; it does not run anything. I hold my key and label, my gate (the states of a work session that allow me and the conditions I need besides them, {{gtClass:GtLOperationCondition}}), and the typed planner that plans my operations from their facts ({{gtMethod:GtLOperationKind>>#planner:}}). My flags say how the UI and the rules treat me: a toolbar or a lifecycle action, starts or replaces the image, destructive, shows its plan before it runs, offered by no menu ({{gtMethod:GtLOperationKind>>#beWithoutMenuItem}}: Rename, which only a script asks for, and the held processes, which the Processes view offers with its buttons), or a kind of the workbench target rather than of a work session ({{gtMethod:GtLOperationKind>>#beOnTheWorkbench}}: Stop all, Delete unused, a change of a setting).

Each built-in kind is a class-side method marked with the pragma {{gtPragma:gtLWorkbenchOperationKind:}}, as {{gtMethod:GtLOperationKind class>>#stopImage}}; a client package adds a kind the same way, as an extension method with a planner of its own, and {{gtClass:GtLOperationRegistry}} finds it. {{gtMethod:GtLOperationKind>>#refusalReasonIn:}} answers why a work session's status refuses me now, or nil; the menus, the Gates view and the submissions all ask it.
"
Class {
	#name : 'GtLOperationKind',
	#superclass : 'Object',
	#instVars : [
		'key',
		'label',
		'stateKeys',
		'conditions',
		'defaultArguments',
		'userAction',
		'isToolbarAction',
		'startsImage',
		'isDestructive',
		'isLifecycleAction',
		'showsItsPlan',
		'journalsInParent',
		'plannerClass',
		'hasMenuItem',
		'isOnTheWorkbench',
		'replacesTheImage'
	],
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'built-in kinds' }
GtLOperationKind class >> answerAgent [
	"In the Actions menu: its own action lists the pending requests with their options (GtLPendingAgentRequests); the operation takes the chosen answer."

	<gtLWorkbenchOperationKind: 91>
	^ (self
		key: #answerAgent
		label: 'Answer the agent'
		states: #(#running #adopted))
		needs: GtLOperationCondition needsAgent;
		needs: GtLOperationCondition needsPendingRequest;
		defaultArguments: [ :aWorkSession | nil ];
		planner: GtLAnswerAgentPlanner;
		userAction: [ :aWorkSession :anElement | anElement phlow spawnObject: (GtLPendingAgentRequests workSession: aWorkSession) ];
		yourself
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> changeCodePolicy [
	"In the Lifecycle menu of a stopped work session: its own action lists the code policies with what each would do (GtLCodePolicyPage); the operation takes the chosen one."

	<gtLWorkbenchOperationKind: 155>
	^ (self
		key: #changeCodePolicy
		label: 'Change agent image code'
		states: #(#stopped #incomplete))
		defaultArguments: [ :aWorkSession | nil ];
		planner: GtLChangeCodePolicyPlanner;
		userAction: [ :aWorkSession :anElement | anElement phlow spawnObject: (GtLCodePolicyPage workSession: aWorkSession) ];
		beToolbarAction;
		beLifecycleAction;
		yourself
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> changeSetting [
	"An operation on the workbench target (GtLWorkbench>>#change:to:)."

	<gtLWorkbenchOperationKind: 220>
	^ (self
		key: #changeSetting
		label: 'Change a setting'
		states: #())
		planner: GtLChangeSettingPlanner;
		beOnTheWorkbench;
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
		planner: GtLCloseWorldsPlanner;
		yourself
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> continueConversation [
	<gtLWorkbenchOperationKind: 80>
	^ (self
		key: #continueConversation
		label: 'Continue the conversation'
		states: #(#running #adopted))
		needs: GtLOperationCondition needsAgent;
		needs: GtLOperationCondition needsContinuableConversation;
		defaultArguments: [ :aWorkSession | GtLAgentLaunch continueConversationWith: '' ];
		planner: GtLContinueConversationPlanner;
		yourself
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> create [
	<gtLWorkbenchOperationKind: 10>
	^ (self
		key: #create
		label: 'Create'
		states: #())
		planner: GtLCreatePlanner;
		beImageStart;
		beJournalingInParent;
		yourself
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> debugStartup [
	<gtLWorkbenchOperationKind: 135>
	^ (self
		key: #debugStartup
		label: 'Debug startup'
		states: #(#startupFailed))
		planner: GtLDebugStartupPlanner;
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
		planner: GtLDeletePlanner;
		beToolbarAction;
		beLifecycleAction;
		beShowingItsPlan;
		beDestructive;
		beJournalingInParent;
		yourself
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> deleteUnused [
	"An operation on the workbench target (GtLWorkbench>>#deleteUnusedSince:)."

	<gtLWorkbenchOperationKind: 210>
	^ (self
		key: #deleteUnused
		label: 'Delete unused'
		states: #())
		planner: GtLDeleteUnusedPlanner;
		beOnTheWorkbench;
		yourself
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> deleteWithAgentFolder [
	<gtLWorkbenchOperationKind: 170>
	^ (self
		key: #deleteWithAgentFolder
		label: 'Delete with agent folder'
		states: #(#stopped #incomplete))
		planner: GtLDeleteWithAgentFolderPlanner;
		beToolbarAction;
		beLifecycleAction;
		beShowingItsPlan;
		beDestructive;
		beJournalingInParent;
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
		planner: GtLInterruptImagePlanner;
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
		planner: GtLKillImagePlanner;
		beToolbarAction;
		beLifecycleAction;
		beDestructive;
		yourself
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> newConversation [
	<gtLWorkbenchOperationKind: 70>
	^ (self
		key: #newConversation
		label: 'New conversation'
		states: #(#running #adopted))
		needs: GtLOperationCondition needsAgent;
		needs: GtLOperationCondition needsNoLiveAgentRun;
		defaultArguments: [ :aWorkSession | GtLAgentLaunch newConversationWith: '' ];
		planner: GtLNewConversationPlanner;
		yourself
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> openAGtWindow [
	"In the Actions menu, not the toolbar: a running image's toolbar is full. The run mode adds what shows in the new world (the ACP tab)."

	<gtLWorkbenchOperationKind: 95>
	^ (self
		key: #openAGtWindow
		label: 'Open a GT window'
		states: #(#running #adopted))
		needs: (GtLOperationCondition
				needsWindowedVmHinting: 'stop it and use Start with a GT window');
		planner: GtLOpenAGtWindowPlanner;
		yourself
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> openFolder [
	<gtLWorkbenchOperationKind: 165>
	^ (self
		key: #openFolder
		label: 'Open folder'
		states: #(#descriptorProblem))
		planner: GtLOpenFolderPlanner;
		userAction: [ :aWorkSession :anElement | 
			| anOperation |
			anOperation := aWorkSession submitOperation: #openFolder.
			anElement phlow spawnObject: aWorkSession directory.
			anOperation ];
		beToolbarAction;
		yourself
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> reallocatePorts [
	<gtLWorkbenchOperationKind: 60>
	^ (self
		key: #reallocatePorts
		label: 'Reallocate ports'
		states: #(#conflict))
		planner: GtLReallocatePortsPlanner;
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
		planner: GtLRefreshConfigurationPlanner;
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
		planner: GtLRefreshImagePlanner;
		beToolbarAction;
		beLifecycleAction;
		beShowingItsPlan;
		beReplacingTheImage;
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
GtLOperationKind class >> rename [
	"Not offered by the UI: a script renames a work session (GtLWorkSession>>#rename:), in any state, unless its session.json is read-only, where the new title could not be written."

	<gtLWorkbenchOperationKind: 175>
	^ (self
		key: #rename
		label: 'Rename'
		states: (GtLWorkSessionState all collect: [ :each | each key ]))
		needs: GtLOperationCondition needsWritableDescriptor;
		planner: GtLRenameWorkSessionPlanner;
		beWithoutMenuItem;
		yourself
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> resumeAfterSelfUpdate [
	"In the Actions menu, not the toolbar: an adopted image's toolbar is full."

	<gtLWorkbenchOperationKind: 97>
	^ (self
		key: #resumeAfterSelfUpdate
		label: 'Resume after a self-update'
		states: #(#adopted))
		planner: GtLResumeAfterSelfUpdatePlanner;
		yourself
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> resumeHeldProcesses [
	"Not in a menu: the buttons of the image processes' view offer it (GtLWorkSession>>#newHeldProcessesButton:tooltip:action:); it needs a live image, and its planner refuses it while the image holds no process."

	<gtLWorkbenchOperationKind: 47>
	^ (self
		key: #resumeHeldProcesses
		label: 'Resume held processes'
		states: (GtLWorkSessionState all collect: [ :each | each key ]))
		needs: GtLOperationCondition needsLiveImage;
		planner: GtLResumeHeldProcessesPlanner;
		beWithoutMenuItem;
		yourself
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> retry [
	<gtLWorkbenchOperationKind: 20>
	^ (self
		key: #retry
		label: 'Retry'
		states: #(#incomplete))
		planner: GtLRetryPlanner;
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
		planner: GtLShutdownPlanner;
		beToolbarAction;
		beLifecycleAction;
		beShowingItsPlan;
		yourself
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> startAndContinue [
	<gtLWorkbenchOperationKind: 85>
	^ (self
		key: #startAndContinue
		label: 'Start and continue'
		states: #(#stopped))
		needs: GtLOperationCondition needsAgent;
		needs: GtLOperationCondition needsContinuableConversation;
		defaultArguments: [ :aWorkSession | GtLAgentLaunch continueConversationWith: '' ];
		planner: GtLStartAndContinuePlanner;
		beToolbarAction;
		beImageStart;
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
		planner: GtLStartImagePlanner;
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
		planner: GtLStartMcpServerPlanner;
		beToolbarAction;
		beLifecycleAction;
		yourself
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> startWithAGtWindow [
	"A headless image cannot show a window later: it starts again with one, in the states of Start image."

	<gtLWorkbenchOperationKind: 31>
	^ (self
		key: #startWithAGtWindow
		label: 'Start with a GT window'
		states: #(#stopped #imageDownAgentAlive))
		needs: GtLOperationCondition needsHeadlessVm;
		needs: GtLOperationCondition needsFreeInstallation;
		planner: GtLStartWithAGtWindowPlanner;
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
		planner: GtLStopAgentPlanner;
		beToolbarAction;
		yourself
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> stopAll [
	"An operation on the workbench target (GtLStopAll is its one behaviour), or beside an operation that holds it."

	<gtLWorkbenchOperationKind: 200>
	^ (self
		key: #stopAll
		label: 'Stop all'
		states: #())
		planner: GtLStopAllPlanner;
		beOnTheWorkbench;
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
		planner: GtLStopImagePlanner;
		beToolbarAction;
		beLifecycleAction;
		yourself
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> stopWithoutSaving [
	<gtLWorkbenchOperationKind: 41>
	^ (self
		key: #stopWithoutSaving
		label: 'Stop without saving'
		states: #(#running #adopted #starting #startupFailed #unresponsive #descriptorProblem))
		needs: GtLOperationCondition needsLiveImage;
		planner: GtLStopWithoutSavingPlanner;
		beLifecycleAction;
		beShowingItsPlan;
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
		planner: GtLSuspendRestoredProcessesPlanner;
		beLifecycleAction;
		yourself
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> terminateHeldProcesses [
	"Not in a menu, as resumeHeldProcesses."

	<gtLWorkbenchOperationKind: 48>
	^ (self
		key: #terminateHeldProcesses
		label: 'Terminate held processes'
		states: (GtLWorkSessionState all collect: [ :each | each key ]))
		needs: GtLOperationCondition needsLiveImage;
		planner: GtLTerminateHeldProcessesPlanner;
		beWithoutMenuItem;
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
		planner: GtLUpdateImagePlanner;
		beToolbarAction;
		beLifecycleAction;
		beShowingItsPlan;
		beReplacingTheImage;
		beImageStart;
		yourself
]

{ #category : 'initialization' }
GtLOperationKind >> beDestructive [
	isDestructive := true
]

{ #category : 'building' }
GtLOperationKind >> beImageStart [
	startsImage := true
]

{ #category : 'initialization' }
GtLOperationKind >> beJournalingInParent [
	"My operations make or remove their work session's folder (Create, the Deletes), so they journal in the parent's journal: the workbench target's."

	journalsInParent := true

]

{ #category : 'accessing' }
GtLOperationKind >> beLifecycleAction [
	isLifecycleAction := true
]

{ #category : 'initialization' }
GtLOperationKind >> beOnTheWorkbench [
	"A kind of the workbench target, not of a work session: no state of a work session gates it; its planner's gate is the workbench's (GtLWorkbenchPlanner), and the operation environment finds its planner here (GtLWorkbench>>#workbenchPlannerAt:)."

	isOnTheWorkbench := true
]

{ #category : 'initialization' }
GtLOperationKind >> beReplacingTheImage [
	replacesTheImage := true
]

{ #category : 'building' }
GtLOperationKind >> beShowingItsPlan [
	showsItsPlan := true
]

{ #category : 'building' }
GtLOperationKind >> beToolbarAction [
	isToolbarAction := true
]

{ #category : 'initialization' }
GtLOperationKind >> beWithoutMenuItem [
	"A kind neither the Actions nor the Lifecycle menu offers: a view of its own does (the buttons of the held processes), or only a script (Rename)."

	hasMenuItem := false
]

{ #category : 'gate' }
GtLOperationKind >> conditions [
	^ conditions
]

{ #category : 'arguments' }
GtLOperationKind >> defaultArguments: aBlock [
	"A kind that takes arguments (a prompt) answers its default arguments for a work session: [ :aWorkSession | ... ]."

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
			aStream nextPutAll: self statesText.
			conditions
				ifNotEmpty: [ aStream
						nextPutAll: '; needs ';
						nextPutAll: (', ' join: (conditions collect: [ :each | each label ])) ] ]
]

{ #category : 'views' }
GtLOperationKind >> gtKindFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Kind';
		priority: 5;
		question: 'Which states and conditions allow this kind, which planner plans it, and how is it offered and run?';
		items: [ {'Key' -> key.
				'Label' -> label.
				'Allowed in' -> self statesText.
				'Needs' -> conditions.
				'Planner' -> plannerClass.
				'Destructive (a person confirms its plan)' -> self isDestructive.
				'Starts the image' -> self startsImage.
				'Replaces the image' -> self replacesTheImage.
				'On the workbench, not a work session' -> self isOnTheWorkbench.
				'Journals in the parent journal' -> self journalsInParent.
				'Lifecycle menu (else Actions)' -> self isLifecycleAction.
				'Has a menu item' -> self hasMenuItem.
				'Toolbar action' -> self isToolbarAction.
				'Shows its plan' -> self showsItsPlan} ];
		column: 'Fact'
			text: [ :each | each key ]
			width: 240;
		column: 'Value' text: [ :each | GtLViewText of: each value ];
		send: [ :each | each value ]
]

{ #category : 'testing' }
GtLOperationKind >> hasMenuItem [
	^ hasMenuItem ~~ false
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
	"A lifecycle kind (start, stop, kill, update, delete) is offered by the Lifecycle menu, not by the toolbar's buttons."

	^ isLifecycleAction == true
]

{ #category : 'testing' }
GtLOperationKind >> isOnTheWorkbench [
	^ isOnTheWorkbench == true
]

{ #category : 'testing' }
GtLOperationKind >> isReadOnly [
	"A kind whose planner changes nothing: it is judged on the state its work session is in under the operation that holds it, and its plan is admitted while that operation runs."

	^ plannerClass notNil and: [ plannerClass isReadOnly ]
]

{ #category : 'testing' }
GtLOperationKind >> isToolbarAction [
	^ isToolbarAction
]

{ #category : 'testing' }
GtLOperationKind >> journalsInParent [
	^ journalsInParent == true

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

{ #category : 'building' }
GtLOperationKind >> planner: aPlannerClass [
	"The one way a kind names its typed planner. A work session's kind names a subclass of GtLWorkSessionPlanner: an operation of the kind is planned by a new instance from the operation's facts, for the operation's arguments (GtLWorkSessionOperation>>#addStepsOf:for:). A kind of the workbench target (beOnTheWorkbench) names a subclass of GtLWorkbenchPlanner, which plans on that target. The kind keeps its key, label, states, flags and the API selector that submits it."

	plannerClass := aPlannerClass
]

{ #category : 'accessing' }
GtLOperationKind >> plannerClass [
	"The typed planner that plans my operations (planner:)."

	^ plannerClass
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
	^ self refusalReasonIn: aStatus inTheMenuItemsRow: false
]

{ #category : 'gate' }
GtLOperationKind >> refusalReasonIn: aStatus inTheMenuItemsRow: aBoolean [
	"The conditions that hold whatever the state (GtLOperationCondition>>#precedesTheState) come first: a work session without an agent says so in every state. In a row of the Menu items view (aBoolean), beside my label and the badge that shows the state, both are left out: needs Incomplete. A read-only kind is judged on the state under the operation that holds the work session."

	(self isReadOnly and: [ aStatus isBusy ])
		ifTrue: [ ^ self
				refusalReasonIn: aStatus withoutBusyOperation
				inTheMenuItemsRow: aBoolean ].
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

{ #category : 'testing' }
GtLOperationKind >> replacesTheImage [
	"A kind that replaces the image (Refresh, Update): once a later one swapped in a newer image, an Undo of an earlier one is refused."

	^ replacesTheImage == true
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
	"The labels of the states that allow me, as a person reads them: 'Stopped, Incomplete or Descriptor problem', or any state; a kind that no state allows, such as Create, needs a new work session, and a kind of the workbench target needs the workbench."

	| theLabels |
	self isOnTheWorkbench ifTrue: [ ^ 'the workbench' ].
	stateKeys isEmpty ifTrue: [ ^ 'a new work session' ].
	stateKeys size = GtLWorkSessionState all size ifTrue: [ ^ 'any state' ].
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
