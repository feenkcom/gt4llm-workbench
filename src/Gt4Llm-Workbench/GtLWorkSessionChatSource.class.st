"
I am the source of the Chat ({{gtClass:GtLConversationChat}}) of a work session: its current conversation, the run of it, and what the work session's status says of its agent.

{{gtMethod:GtLWorkSession>>#chat}} makes the Chat on me. I answer the small protocol a chat source answers (chatConversation, chatRun, chatIsAgentWorking, chatIsWaitingForPermission, chatAgentText, chatNoAnswerText, chatNoAgentText, chatNow, subscribeChat:), as {{gtClass:GtLTranscriptOnlyChatSource}} answers it for a transcript file alone, and the Chat hears every change of the work session ({{gtClass:GtLWorkSessionChanged}}).
"
Class {
	#name : 'GtLWorkSessionChatSource',
	#superclass : 'Object',
	#instVars : [
		'workSession'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'instance creation' }
GtLWorkSessionChatSource class >> workSession: aWorkSession [
	^ self new setWorkSession: aWorkSession
]

{ #category : 'chat source' }
GtLWorkSessionChatSource >> chatAgentText [
	^ workSession status agentLabel
]

{ #category : 'chat source' }
GtLWorkSessionChatSource >> chatConversation [
	^ workSession agent currentConversation
]

{ #category : 'chat source' }
GtLWorkSessionChatSource >> chatIsAgentWorking [
	^ workSession status isAgentWorking
]

{ #category : 'chat source' }
GtLWorkSessionChatSource >> chatIsWaitingForPermission [
	^ workSession status agentState = #needsPermission
]

{ #category : 'chat source' }
GtLWorkSessionChatSource >> chatNoAgentText [
	"Why my work session has no agent, as the Chat says it, or nil. A session.json that cannot be read says nothing of it: the composer below says why and what to do (GtLWorkSession>>#imageRefusalTextIn:), so the Chat says only what it lacks, and the page says the sentence once."

	| aStatus |
	aStatus := workSession status.
	aStatus state key = #descriptorProblem
		ifTrue: [ ^ 'No conversation to show: the agent is not known.' ].
	^ (aStatus capability: #hasAgent)
		ifTrue: [ nil ]
		ifFalse: [ 'This work session has no agent, so it has no conversation.' ]
]

{ #category : 'chat source' }
GtLWorkSessionChatSource >> chatNoAnswerText [
	^ workSession status noAnswerText
]

{ #category : 'chat source' }
GtLWorkSessionChatSource >> chatNow [
	^ workSession now
]

{ #category : 'chat source' }
GtLWorkSessionChatSource >> chatRun [
	^ workSession agent currentRun
]

{ #category : 'views' }
GtLWorkSessionChatSource >> gtChatSourceFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Chat source';
		priority: 5;
		question: 'What does the Chat of this work session show now: which conversation and run, and what does it say of the agent?';
		items: [ {'Work session' -> workSession.
				'Conversation' -> self chatConversation.
				'Run' -> self chatRun.
				'Agent working' -> self chatIsAgentWorking.
				'Waiting for permission' -> self chatIsWaitingForPermission.
				'Agent' -> self chatAgentText.
				'No agent' -> self chatNoAgentText.
				'No answer' -> self chatNoAnswerText} ];
		column: 'What'
			text: [ :each | each key ]
			width: 150;
		column: 'Value' text: [ :each | each value ifNil: [ '' ] ];
		send: [ :each | each value ]
]

{ #category : 'printing' }
GtLWorkSessionChatSource >> printOn: aStream [
	aStream nextPutAll: 'Current conversation of '.
	workSession printOn: aStream
]

{ #category : 'initialization' }
GtLWorkSessionChatSource >> setWorkSession: aWorkSession [
	workSession := aWorkSession
]

{ #category : 'chat source' }
GtLWorkSessionChatSource >> subscribeChat: aChat [
	workSession announcer weak
		when: GtLWorkSessionChanged
		send: #sourceChanged:
		to: aChat
]

{ #category : 'accessing' }
GtLWorkSessionChatSource >> workSession [
	^ workSession
]
