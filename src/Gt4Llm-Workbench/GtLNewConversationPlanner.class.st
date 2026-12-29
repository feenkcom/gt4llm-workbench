"
I plan New conversation: the work session's agent starts a new conversation with the prompt it was asked with.

My kind is {{gtMethod:GtLOperationKind class>>#newConversation}}, allowed while the image runs and no agent run is alive. My steps are those of my superclass {{gtClass:GtLAgentLaunchPlanner}}; Create plans the same steps for a request without a conversation to continue.
"
Class {
	#name : 'GtLNewConversationPlanner',
	#superclass : 'GtLAgentLaunchPlanner',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'accessing' }
GtLNewConversationPlanner >> kindKey [
	^ #newConversation
]
