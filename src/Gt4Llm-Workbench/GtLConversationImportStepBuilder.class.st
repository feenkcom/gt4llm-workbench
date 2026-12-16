"
I build the step of Create that brings a conversation of an agent's own store into the new work session before any process starts. The conversation is recorded first, still to bring in, so a Retry after a failed copy runs me again; then the agent kind copies it into the agent folder (GtLAgentKind>>#importConversation:into:), and the work session records it with its origin, so the agent launch continues it.
"
Class {
	#name : 'GtLConversationImportStepBuilder',
	#superclass : 'GtLOperationStepBuilder',
	#instVars : [
		'conversation'
	],
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'instance creation' }
GtLConversationImportStepBuilder class >> pendingIn: aWorkSession [
	"The import a failed Create left to do: Retry runs it before it starts the image."

	^ (aWorkSession agent
		ifNotNil: [ :anAgent | anAgent conversationAwaitingImport ])
		ifNotNil: [ :aConversation | self workSession: aWorkSession conversation: aConversation origin ]
]

{ #category : 'instance creation' }
GtLConversationImportStepBuilder class >> workSession: aWorkSession conversation: aConversationToContinue [
	^ (self workSession: aWorkSession) setConversation: aConversationToContinue
]

{ #category : 'building' }
GtLConversationImportStepBuilder >> addStepsTo: anOperation [
	(anOperation
		addStep: 'Bring the conversation into the agent folder'
		do: [ :aStep | self importWith: aStep ])
		beCommitPoint: 'records the conversation, then the agent kind brings its latest transcript into the new agent folder, and sets the other copies aside where the run mode needs it; nothing is deleted, a different file already at the target stops Create before any process starts, and Retry brings the conversation in again'
]

{ #category : 'private' }
GtLConversationImportStepBuilder >> importWith: aStep [
	"The conversation is recorded, still to bring in, before the copy: a Retry after a failed copy brings it in."

	| aConversation |
	workSession agent
		awaitImportOf: conversation
		identityMode: (workSession spec agentKind identityModeIn: workSession).
	workSession writeDescriptor.
	aConversation := workSession spec agentKind
			importConversation: conversation
			into: workSession.
	workSession agent addContinued: aConversation.
	workSession writeDescriptor.
	workSession workbench refreshContinuableConversations.
	aStep
		message: aConversation origin transferText , ' · transcript ' , aConversation transcriptFile fullName
]

{ #category : 'accessing' }
GtLConversationImportStepBuilder >> label [
	^ 'Conversation import'
]

{ #category : 'initialization' }
GtLConversationImportStepBuilder >> setConversation: aConversationToContinue [
	conversation := aConversationToContinue
]
