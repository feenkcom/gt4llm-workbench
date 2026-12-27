"
I plan Create: a new work session from a request, from its folder to the first launch of its agent.

My kind is {{gtMethod:GtLOperationKind class>>#create}}; it makes the work session's folder, so it journals in the workbench target's journal. My steps, in order:
- a guard on the requested ports ({{gtClass:GtLCheckRequestedPortsAction}}), the work session's name ({{gtClass:GtLChooseSessionNameAction}}) and its folder with its descriptor ({{gtClass:GtLCreateFolderAction}}, the commit point)
- when the request continues a conversation, its transcript brought in ({{gtClass:GtLImportConversationAction}}, a second commit point)
- the provisioning of the installation and the start of the image, as {{gtClass:GtLStartImagePlanner}} plans them
- the launch of the agent with the request's prompt, as {{gtClass:GtLAgentLaunchPlanner}} plans it: a new conversation, or the one the request continues

I plan from the request, which the journal does not keep, so Plan again refuses a Create; an incomplete work session is repaired by Retry ({{gtClass:GtLRetryPlanner}}).
"
Class {
	#name : 'GtLCreatePlanner',
	#superclass : 'GtLWorkSessionPlanner',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'testing' }
GtLCreatePlanner class >> plansFromItsArguments [
	^ true
]

{ #category : 'planning' }
GtLCreatePlanner >> addStepsTo: aPlan for: aRequest from: aFacts [
	| aStart aLaunch |
	(self
		add: GtLCheckRequestedPortsAction new
		to: aPlan
		from: aFacts) role: #guard.
	self
		add: (GtLChooseSessionNameAction
				namingPolicy: aRequest namingPolicy
				title: (self folderTitleOf: aRequest))
		to: aPlan
		from: aFacts.
	(self
		add: GtLCreateFolderAction new
		to: aPlan
		from: aFacts) beCommitPoint.
	aRequest conversationToContinue
		ifNotNil: [ :aConversation |
			(self
				add: (GtLImportConversationAction
						conversation: (aConversation keepingOriginalTranscript: aRequest keepsOriginalTranscript))
				to: aPlan
				from: aFacts) beCommitPoint ].
	aStart := GtLStartImagePlanner new.
	aStart addInstallationStepsTo: aPlan from: aFacts.
	aStart addStartStepsTo: aPlan from: aFacts.
	aLaunch := self agentLaunchOf: aRequest.
	(GtLAgentLaunchPlanner forLaunch: aLaunch)
		addLaunchActionsTo: aPlan
		launch: aLaunch
		from: aFacts.
	^ aPlan
]

{ #category : 'planning' }
GtLCreatePlanner >> agentLaunchOf: aRequest [
	^ aRequest conversationToContinue
		ifNil: [ GtLAgentLaunch newConversationWith: aRequest prompt ]
		ifNotNil: [ GtLAgentLaunch continueConversationWith: aRequest prompt ]
]

{ #category : 'planning' }
GtLCreatePlanner >> folderTitleOf: aRequest [
	"The title a client naming policy may use: the user's title, else the first line of the prompt. Only the user's title is persisted as the title."

	^ aRequest title
		ifNil: [ GtLWorkSessionRequest titleFromPrompt: (aRequest prompt ifNil: [ '' ]) ]
]

{ #category : 'accessing' }
GtLCreatePlanner >> kindKey [
	^ #create
]
