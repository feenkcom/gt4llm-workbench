"
I build the steps of Create from a work session request: check the requested ports, create the session folder with its descriptor, provision and start the image (GtLImageStartStepBuilder), bring a conversation the request continues into the agent folder (GtLConversationImportStepBuilder), and launch the agent with the request's prompt (GtLAgentStartStepBuilder), continuing that conversation if there is one. The folder is named by the request's naming policy: the folder name the user gave, else the profile's policy.
"
Class {
	#name : 'GtLWorkSessionCreationStepBuilder',
	#superclass : 'GtLOperationStepBuilder',
	#instVars : [
		'request'
	],
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'instance creation' }
GtLWorkSessionCreationStepBuilder class >> workSession: aWorkSession request: aRequest [
	^ (self workSession: aWorkSession) setRequest: aRequest
]

{ #category : 'building' }
GtLWorkSessionCreationStepBuilder >> addStepsTo: anOperation [
	| aNamingPolicy aFolderTitle |
	aNamingPolicy := request namingPolicy.
	aFolderTitle := self folderTitle.
	(anOperation
		addStep: 'Check the requested ports'
		do: [ :aStep | 
			(workSession workbench portAllocator
				probeProblemsForServicesOf: workSession spec
				for: workSession name)
				ifNotEmpty: [ :theProblems | self error: ('; ' join: theProblems) ].
			aStep message: 'free' ])
		beGuard: 'refuses when a requested port is taken; nothing is created yet'.
	(anOperation
		addStep: 'Create session folder'
		do: [ :aStep | 
			workSession
				createFolderWith: aNamingPolicy
				title: aFolderTitle
				step: aStep.
			workSession writeDescriptor ])
		beCommitPoint: 'creates the folder with its session.json: from here on a failure or a cancel leaves a visible, incomplete work session to retry or delete'.
	(anOperation
		addStep: 'Write descriptor'
		do: [ :aStep | 
			workSession writeDescriptor.
			aStep
				message: (workSession fileNamed: GtLWorkSessionDescriptor fileName) fullName ])
		intent: 'writes session.json again with what the folder step recorded'.
	request conversationToContinue
		ifNotNil: [ :aConversation | 
			(GtLConversationImportStepBuilder
				workSession: workSession
				conversation: (aConversation keepingOriginalTranscript: request keepsOriginalTranscript))
				addStepsTo: anOperation ].
	(GtLImageStartStepBuilder workSession: workSession)
		addProvisionAndStartStepsTo: anOperation.
	(GtLAgentStartStepBuilder workSession: workSession)
		addLaunchStepsTo: anOperation
		launch: self agentLaunch
]

{ #category : 'accessing' }
GtLWorkSessionCreationStepBuilder >> agentLaunch [
	^ request conversationToContinue
		ifNil: [ GtLAgentLaunch newConversationWith: request prompt ]
		ifNotNil: [ GtLAgentLaunch continueConversationWith: request prompt ]
]

{ #category : 'accessing' }
GtLWorkSessionCreationStepBuilder >> folderTitle [
	"The title a client naming policy may use: the user's title, else the first line of the prompt. Only the user's title is persisted as the title."

	^ request title
		ifNil: [ GtLWorkSessionRequest titleFromPrompt: (request prompt ifNil: [ '' ]) ]
]

{ #category : 'accessing' }
GtLWorkSessionCreationStepBuilder >> label [
	^ 'Creation'
]

{ #category : 'accessing' }
GtLWorkSessionCreationStepBuilder >> request [
	^ request
]

{ #category : 'initialization' }
GtLWorkSessionCreationStepBuilder >> setRequest: aRequest [
	request := aRequest
]
