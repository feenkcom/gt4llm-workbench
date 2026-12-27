"
I am the announcement that the last answer of a {{gtClass:GtLConversationChat}} changed: its text or its turn.

The Last answer view updates on me alone ({{gtMethod:GtLWorkSession>>#gtLastAnswerFor:}}), so it is not rebuilt for the changes that leave the answer as it was. My aspect is #lastAnswer.
"
Class {
	#name : 'GtLConversationLastAnswerChanged',
	#superclass : 'GtLConversationChatChanged',
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}
