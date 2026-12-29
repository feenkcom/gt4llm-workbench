"
I plan Continue the conversation: the work session's current conversation goes on with the prompt I was asked with.

My kind is {{gtMethod:GtLOperationKind class>>#continueConversation}}. When the run mode has a live run it can prompt (an ACP session that waits for the user), the prompt goes into that run; otherwise a new run continues the conversation. My steps are those of my superclass {{gtClass:GtLAgentLaunchPlanner}}; Start and continue and a Create that continues a conversation plan the same.
"
Class {
	#name : 'GtLContinueConversationPlanner',
	#superclass : 'GtLAgentLaunchPlanner',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'accessing' }
GtLContinueConversationPlanner >> kindKey [
	^ #continueConversation
]
