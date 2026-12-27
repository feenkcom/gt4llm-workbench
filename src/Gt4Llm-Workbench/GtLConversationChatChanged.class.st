"
I am the announcement that the source of a {{gtClass:GtLConversationChat}} changed.

My aspect says what changed, as the work session announced it: #activity when the transcript was read, #status, #agent, #settings, …. The chat elements hear me and update only when what they show changed.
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
