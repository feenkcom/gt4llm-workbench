"
I am announced by a GtLConversationChat when its source changed; my aspect says what changed (#activity when the transcript was read, #status, #agent, …).
"
Class {
	#name : 'GtLConversationChatChanged',
	#superclass : 'Announcement',
	#instVars : [
		'chat',
		'aspect'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'accessing' }
GtLConversationChatChanged >> aspect [
	"What changed in the source: #activity (the transcript was read), #status, #agent, #settings, …, or #lastAnswer."

	^ aspect
]

{ #category : 'accessing' }
GtLConversationChatChanged >> aspect: aSymbol [
	aspect := aSymbol
]

{ #category : 'accessing' }
GtLConversationChatChanged >> chat [
	^ chat
]

{ #category : 'accessing' }
GtLConversationChatChanged >> chat: aChat [
	chat := aChat
]
