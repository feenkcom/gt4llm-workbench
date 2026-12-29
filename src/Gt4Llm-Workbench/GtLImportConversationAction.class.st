"
I am the step of Create that brings a conversation the agent kept in its own store into the new work session's agent folder, so that the agent launch continues it.

My parameter is the record of the conversation ({{gtClass:GtLConversationToContinue}}). When I run, the work session first records the conversation as still to bring in and writes session.json; then the agent kind copies its latest transcript into the agent folder ({{gtMethod:GtLAgentKind>>#importConversation:into:}}), and the work session records the conversation with its origin. So a copy that fails leaves the record, and Retry brings the conversation in again ({{gtClass:GtLRetryPlanner}}).

Nothing is deleted: other copies of the transcript are set aside where the run mode needs it, and a different file already at the target fails me, before any process starts. I am a commit point ({{gtMethod:GtLPlanStep>>#beCommitPoint}}, the step past which the operation goes forward, not back), and my check is satisfied once the work session holds the conversation brought in.
"
Class {
	#name : 'GtLImportConversationAction',
	#superclass : 'GtLWorkSessionAction',
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'instance creation' }
GtLImportConversationAction class >> conversation: aConversationToContinue [
	^ self
		with: (Dictionary new
				at: 'conversation' put: aConversationToContinue asSpecDictionary;
				yourself)
]

{ #category : 'declaring' }
GtLImportConversationAction class >> jsonType [
	^ 'agent.importConversation'
]

{ #category : 'declaring' }
GtLImportConversationAction class >> parameters [
	^ {GtLActionParameter named: #conversation kind: #json}
]

{ #category : 'running' }
GtLImportConversationAction >> checkIn: aContext [
	| aWorkSession aConversation anId |
	aWorkSession := self workSessionIn: aContext.
	aConversation := self conversationIn: aWorkSession.
	anId := aConversation conversationId.
	(aWorkSession agent notNil
		and: [ aWorkSession agent conversations
				anySatisfy: [ :each | each conversationId = anId and: [ each isAwaitingImport not ] ] ])
		ifTrue: [ ^ GtLCheckResult
				satisfied: 'the conversation ' , anId , ' is in the agent folder already' ].
	^ GtLCheckResult needed: 'the conversation ' , anId , ' is not brought in yet'
]

{ #category : 'running' }
GtLImportConversationAction >> conversationIn: aWorkSession [
	"The conversation my record holds, read back, its paths resolved in the workbench's file system."

	| aConversation |
	aConversation := GtLConversationToContinue
			fromSpecDictionary: (self at: #conversation).
	aConversation isResolved ifFalse: [ self error: aConversation problem ].
	^ aConversation
		layout: aWorkSession workbench layout;
		yourself
]

{ #category : 'accessing' }
GtLImportConversationAction >> intent [
	^ 'records the conversation, then the agent kind brings its latest transcript into the new agent folder, and sets the other copies aside where the run mode needs it; nothing is deleted, a different file already at the target stops Create before any process starts, and Retry brings the conversation in again'
]

{ #category : 'accessing' }
GtLImportConversationAction >> label [
	^ 'Bring the conversation into the agent folder'
]

{ #category : 'running' }
GtLImportConversationAction >> performIn: aContext [
	"The conversation is recorded, still to bring in, before the copy: a Retry after a failed copy brings it in."

	| aWorkSession aConversation anImported |
	aWorkSession := self workSessionIn: aContext.
	aConversation := self conversationIn: aWorkSession.
	aWorkSession agent
		awaitImportOf: aConversation
		identityMode: (aWorkSession spec agentKind identityModeIn: aWorkSession).
	aWorkSession writeDescriptor.
	anImported := aWorkSession spec agentKind
			importConversation: aConversation
			into: aWorkSession.
	aWorkSession agent addContinued: anImported.
	aWorkSession writeDescriptor.
	aWorkSession workbench refreshContinuableConversations.
	aContext
		message: anImported origin transferText , ' · transcript '
				, anImported transcriptFile fullName
]
