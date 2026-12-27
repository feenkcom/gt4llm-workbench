"
I am the source of a Chat ({{gtClass:GtLConversationChat}}) that shows a transcript file alone, without a work session or a run.

{{gtMethod:GtLConversationChat class>>#onTranscript:}} makes such a Chat. Without a run, no turn is working or waiting for permission, and a turn ends only when its transcript ends it. Nothing reads the file for me: whoever made the transcript calls {{gtMethod:GtLTranscript>>#readWith:maxChunks:}} as often as the Chat should follow the file, and the Chat hears each read ({{gtClass:GtLTranscriptRead}}). My conversation has no id and no run; I print as my transcript file.
"
Class {
	#name : 'GtLTranscriptOnlyChatSource',
	#superclass : 'Object',
	#instVars : [
		'conversation'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'instance creation' }
GtLTranscriptOnlyChatSource class >> transcript: aTranscript [
	^ self new setTranscript: aTranscript
]

{ #category : 'chat source' }
GtLTranscriptOnlyChatSource >> chatAgentText [
	^ 'no agent: only the transcript'
]

{ #category : 'chat source' }
GtLTranscriptOnlyChatSource >> chatConversation [
	^ conversation
]

{ #category : 'chat source' }
GtLTranscriptOnlyChatSource >> chatIsAgentWorking [
	^ false
]

{ #category : 'chat source' }
GtLTranscriptOnlyChatSource >> chatIsWaitingForPermission [
	^ false
]

{ #category : 'chat source' }
GtLTranscriptOnlyChatSource >> chatNoAgentText [
	^ nil
]

{ #category : 'chat source' }
GtLTranscriptOnlyChatSource >> chatNoAnswerText [
	^ GtLTurnState noAnswerText
]

{ #category : 'chat source' }
GtLTranscriptOnlyChatSource >> chatNow [
	^ DateAndTime now
]

{ #category : 'chat source' }
GtLTranscriptOnlyChatSource >> chatRun [
	^ nil
]

{ #category : 'printing' }
GtLTranscriptOnlyChatSource >> printOn: aStream [
	aStream nextPutAll: 'Transcript file '.
	conversation transcript file
		ifNil: [ aStream nextPutAll: '(none)' ]
		ifNotNil: [ :aFile | aStream nextPutAll: aFile basename ]
]

{ #category : 'initialization' }
GtLTranscriptOnlyChatSource >> setTranscript: aTranscript [
	conversation := (GtLAgentConversation id: nil identityMode: #preAssigned)
			transcript: aTranscript;
			yourself
]

{ #category : 'chat source' }
GtLTranscriptOnlyChatSource >> subscribeChat: aChat [
	conversation transcript announcer weak
		when: GtLTranscriptRead
		send: #sourceChanged:
		to: aChat
]
