"
I build the steps that provision a work session's installation and start its image, for Create, Retry, Start image, Start and continue, and Update. Provisioning is bracketed by the core's own steps so that no image source can forget them; a start checks that no image of the installation runs, reserves ports, writes the startup script, spawns the image, waits until it is ready and connects its control channel, with the manager hooks and the code transfer around it.
"
Class {
	#name : 'GtLImageStartStepBuilder',
	#superclass : 'GtLOperationStepBuilder',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'steps' }
GtLImageStartStepBuilder >> addInstallationStepsTo: anOperation [
	"Provisioning is a fact of the core: it is written before the image source's first step and recorded as done after its last one, so no source can forget it."

	(anOperation
		addStep: 'Begin provisioning'
		do: [ :aStep | workSession beginProvisioning: aStep ])
		intent: 'notes that provisioning began: if it stops here, the work session is incomplete and can be retried'.
	workSession spec imageSource
		addProvisioningStepsTo: anOperation
		for: workSession.
	(anOperation
		addStep: 'Record the installation'
		do: [ :aStep | workSession recordProvisioned: aStep ])
		intent: 'checks that the installation is complete (an image file and the VM) and records it; an incomplete one stops Create before any process starts'.
	workSession codeTransfer addStepsBeforeStartTo: anOperation for: workSession.
	workSession spec agentKind
		ifNotNil: [ :anAgentKind | 
			(anOperation
				addStep: 'Prepare agent folder'
				do: [ :aStep | workSession prepareAgentFolder: aStep ])
				intent: 'creates the agent folder with its settings, or reuses it' ]
]

{ #category : 'steps' }
GtLImageStartStepBuilder >> addNoLiveImageGuardTo: anOperation [
	(anOperation
		addStep: 'Check that no image of the installation runs'
		do: [ :aStep | 
			self imageController checkNoLiveImage.
			aStep message: 'no live image process' ])
		beGuard: 'refuses while an image of this installation still runs; nothing is changed yet'
]

{ #category : 'steps' }
GtLImageStartStepBuilder >> addProvisionAndStartStepsTo: anOperation [
	self addInstallationStepsTo: anOperation.
	self addStartImageStepsTo: anOperation
]

{ #category : 'building' }
GtLImageStartStepBuilder >> addResumeAfterSelfUpdateStepsTo: anOperation [
	(anOperation
		addStep: 'Check the restarted image'
		do: [ :aStep | 
			(workSession controlChannel notNil
				and: [ workSession controlChannel isVerified ])
				ifFalse: [ self error: 'no verified control channel to the restarted image' ].
			aStep message: 'adopted ' , workSession imageIdentity printString ])
		beGuard: 'refuses unless the manager adopted the restarted image and its control channel answers; nothing is changed yet'.
	workSession spec managerHooks
		do: [ :each | each addResumeAfterSelfUpdateStepsTo: anOperation for: workSession ]
]

{ #category : 'steps' }
GtLImageStartStepBuilder >> addStartImageStepsTo: anOperation [
	self addNoLiveImageGuardTo: anOperation.
	self addStartStepsAfterTheGuardTo: anOperation
]

{ #category : 'steps' }
GtLImageStartStepBuilder >> addStartStepsAfterTheGuardTo: anOperation [
	(anOperation
		addStep: 'Reserve ports'
		do: [ :aStep | workSession reservePorts: aStep ])
		intent: 'keeps the recorded ports no live work session took, takes new ones from the range of each service''s kind, and writes the port plan for the image''s bind fallback'.
	workSession spec managerHooks
		do: [ :each | each addBeforeEveryStartStepsTo: anOperation for: workSession ].
	workSession spec agentConfigurationSource
		addStartStepsTo: anOperation
		for: workSession.
	(anOperation
		addStep: 'Write startup script'
		do: [ :aStep | aStep message: (GtLStartupScript workSession: workSession) write fullName ])
		intent: 'writes the script the image runs at startup (ports, MCP services)'.
	(anOperation
		addStep: 'Start image'
		do: [ :aStep | self imageController spawn: aStep ])
		intent: 'spawns the image process; until its control channel is verified, a failure or a cancel stops it again'.
	(anOperation
		addStep: 'Wait until the image is ready'
		do: [ :aStep | self imageController waitForReady: aStep ])
		intent: 'waits for the startup script''s ready file'.
	(anOperation
		addStep: 'Connect control channel'
		do: [ :aStep | self imageController connectChannel: aStep ])
		beCommitPoint: 'connects to the image''s control service and checks it answers; from here the image is handed over: stopping it means quitting or killing it'.
	workSession codeTransfer
		addStepsAfterEveryStartTo: anOperation
		for: workSession.
	workSession spec managerHooks
		do: [ :each | each addAfterImageReadyStepsTo: anOperation for: workSession ]
]

{ #category : 'steps' }
GtLImageStartStepBuilder >> addStartWithAGtWindowStepsTo: anOperation [
	self addNoLiveImageGuardTo: anOperation.
	(anOperation
		addStep: 'Choose a GT window'
		do: [ :aStep | 
			workSession useAGtWindow.
			aStep
				message: 'the image starts with a GT VM and one marked world from now on' ])
		intent: 'writes an interactive VM and one marked world into the descriptor; the image keeps them for its next starts'.
	self addStartStepsAfterTheGuardTo: anOperation
]

{ #category : 'accessing' }
GtLImageStartStepBuilder >> label [
	^ 'Image start'
]
