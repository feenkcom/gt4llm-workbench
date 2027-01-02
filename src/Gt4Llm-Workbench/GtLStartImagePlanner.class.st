"
I plan Start image: a work session's agent image starts from its installation, up to a verified control channel.

My kind is {{gtMethod:GtLOperationKind class>>#startImage}}. I am also the planner of the start and of the provisioning that other kinds compose: Create, Retry, Update image and Start and continue.

The start ({{gtMethod:GtLStartImagePlanner>>#addStartStepsTo:from:}}), in order:
- a guard that no image of the installation runs ({{gtClass:GtLCheckNoLiveImageAction}})
- the ports reserved ({{gtClass:GtLReservePortsAction}}) and the lifecycle hooks' actions before every start
- for a work session with an agent, its agent configuration rendered ({{gtClass:GtLRenderAgentConfigurationAction}}), or kept for a shared or existing agent folder
- the startup script written ({{gtClass:GtLWriteStartupScriptAction}}), the image started, waited for until ready, and its control channel connected ({{gtClass:GtLConnectImageChannelAction}}, the commit point: from here the image is handed over, and stopping it means quitting or killing it)
- the lifecycle hooks' actions after the image is ready

The provisioning ({{gtMethod:GtLStartImagePlanner>>#addInstallationStepsTo:from:}}) brackets the image source's own fragment by the work session's steps ({{gtClass:GtLBeginProvisioningAction}} before, {{gtClass:GtLRecordInstallationAction}} and, with an agent, the agent folder's preparation after), so no image source can forget them.
"
Class {
	#name : 'GtLStartImagePlanner',
	#superclass : 'GtLWorkSessionPlanner',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'planning' }
GtLStartImagePlanner >> addInstallationStepsTo: aPlan from: aFacts [
	"The provisioning is the work session's: it is noted before the image source's first step and recorded after its last one, so no source can forget them; the source adds its own fragment between them (GtLImageSource>>#addProvisioningActionsTo:from:planner:)."

	| aWorkSession |
	aWorkSession := aFacts target workSession.
	self
		add: GtLBeginProvisioningAction new
		to: aPlan
		from: aFacts.
	aWorkSession spec imageSource
		addProvisioningActionsTo: aPlan
		from: aFacts
		planner: self.
	self
		add: GtLRecordInstallationAction new
		to: aPlan
		from: aFacts.
	aWorkSession spec agentKind
		ifNotNil: [ self
				add: GtLPrepareAgentFolderAction new
				to: aPlan
				from: aFacts ].
	^ aPlan
]

{ #category : 'planning' }
GtLStartImagePlanner >> addNoLiveImageGuardTo: aPlan from: aFacts [
	(self
		add: GtLCheckNoLiveImageAction new
		to: aPlan
		from: aFacts)
		role: #guard;
		intent: 'refuses while an image of this installation still runs; nothing is changed yet'
]

{ #category : 'planning' }
GtLStartImagePlanner >> addStartStepsAfterTheGuardTo: aPlan from: aFacts [
	self
		add: GtLReservePortsAction new
		to: aPlan
		from: aFacts.
	self
		addLifecycleHookActionsAt: #beforeEveryStart
		to: aPlan
		from: aFacts.
	(aFacts at: 'agentKind')
		ifNotNil: [ self
				add: GtLRenderAgentConfigurationAction atStart
				to: aPlan
				from: aFacts ].
	self
		add: GtLWriteStartupScriptAction new
		to: aPlan
		from: aFacts.
	self
		add: GtLStartImageAction new
		to: aPlan
		from: aFacts.
	self
		add: GtLWaitUntilImageReadyAction new
		to: aPlan
		from: aFacts.
	(self
		add: GtLConnectImageChannelAction new
		to: aPlan
		from: aFacts)
		beCommitPoint;
		intent: 'connects to the image''s control service and checks it answers; from here the image is handed over: stopping it means quitting or killing it'.
	self
		addLifecycleHookActionsAt: #afterImageReady
		to: aPlan
		from: aFacts
]

{ #category : 'planning' }
GtLStartImagePlanner >> addStartStepsTo: aPlan from: aFacts [
	self addNoLiveImageGuardTo: aPlan from: aFacts.
	self addStartStepsAfterTheGuardTo: aPlan from: aFacts.
	^ aPlan
]

{ #category : 'planning' }
GtLStartImagePlanner >> addStepsTo: aPlan for: aRequest from: aFacts [
	^ self addStartStepsTo: aPlan from: aFacts
]

{ #category : 'accessing' }
GtLStartImagePlanner >> kindKey [
	^ #startImage
]
