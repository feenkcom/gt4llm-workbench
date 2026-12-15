"
I build the steps of Create from a work session request: check the requested ports, create the session folder with its descriptor, provision and start the image (GtLImageStart), bring a conversation the request continues into the agent folder (GtLConversationImport), and launch the agent with the request's prompt (GtLAgentStart), continuing that conversation if there is one. The folder is named by the request's naming policy: the folder name the user gave, else the profile's policy.
"
Class {
	#name : 'GtLWorkSessionCreation',
	#superclass : 'GtLWorkSessionPlan',
	#instVars : [
		'request'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'instance creation' }
GtLWorkSessionCreation class >> workSession: aWorkSession request: aRequest [
	^ (self workSession: aWorkSession) setRequest: aRequest
]

{ #category : 'building' }
GtLWorkSessionCreation >> addStepsTo: anOperation [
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
			(GtLConversationImport
				workSession: workSession
				conversation: (aConversation keepingOriginalTranscript: request keepsOriginalTranscript))
				addStepsTo: anOperation ].
	(GtLImageStart workSession: workSession)
		addProvisionAndStartStepsTo: anOperation.
	(GtLAgentStart workSession: workSession)
		addLaunchStepsTo: anOperation
		launch: self agentLaunch
]

{ #category : 'accessing' }
GtLWorkSessionCreation >> agentLaunch [
	^ request conversationToContinue
		ifNil: [ GtLAgentLaunch newConversationWith: request prompt ]
		ifNotNil: [ GtLAgentLaunch resumeWith: request prompt ]
]

{ #category : 'accessing' }
GtLWorkSessionCreation >> folderTitle [
	"The title a client naming policy may use: the user's title, else the first line of the prompt. Only the user's title is persisted as the title."

	^ request title
		ifNil: [ GtLWorkSessionRequest titleFromPrompt: (request prompt ifNil: [ '' ]) ]
]

{ #category : 'accessing' }
GtLWorkSessionCreation >> label [
	^ 'Creation'
]

{ #category : 'accessing' }
GtLWorkSessionCreation >> request [
	^ request
]

{ #category : 'initialization' }
GtLWorkSessionCreation >> setRequest: aRequest [
	request := aRequest
]
