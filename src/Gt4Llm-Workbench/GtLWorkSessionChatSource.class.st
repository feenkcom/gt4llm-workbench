"
I am the source of the facts of a work session's run for the chat of its current conversation ({{gtClass:GtLWorkSessionChatRun}}): its current conversation, the run of it, and what the work session's status says of its agent.

I answer the small protocol the chat's run asks (chatConversation, chatRun, chatIsAgentWorking, chatIsWaitingForPermission, chatAgentText, chatNoAnswerText, chatNoAgentText, chatNow). For the Last answer view I announce a {{gtClass:GtLLastAnswerChanged}} when the work session's last answer is another ({{gtMethod:GtLWorkSessionChatSource>>#announcer}}); a change of an aspect that cannot change it does not compute it ({{gtMethod:GtLWorkSessionChatSource class>>#aspectsThatKeepTheLastAnswer}}).
"
Class {
	#name : 'GtLWorkSessionChatSource',
	#superclass : 'Object',
	#instVars : [
		'workSession',
		'announcer',
		'lastAnswerSignature'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'accessing' }
GtLWorkSessionChatSource class >> aspectsThatKeepTheLastAnswer [
	"The aspects of a work session's change that cannot change its last answer: a change of them computes it not again."

	^ #(#settings #agentSessionProperties #imageToolCall #title #codePolicy #pendingRequests)
]

{ #category : 'instance creation' }
GtLWorkSessionChatSource class >> workSession: aWorkSession [
	^ self new setWorkSession: aWorkSession
]

{ #category : 'announcing' }
GtLWorkSessionChatSource >> announcer [
	"Announces a GtLLastAnswerChanged when my work session's last answer changed, its text or its turn, for the Last answer view (GtLWorkSession>>#gtLastAnswerFor:); made the first time a view asks, then I follow my work session's changes."

	^ announcer
		ifNil: [ lastAnswerSignature := self lastAnswerSignature.
			workSession announcer weak
				when: GtLWorkSessionChanged
				send: #workSessionChanged:
				to: self.
			announcer := Announcer new ]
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

{ #category : 'chat source' }
GtLWorkSessionChatSource >> chatToolCallFacts [
	"What the extras of the Chat's tool calls depend on (GtLWorkSessionChatRun>>#extrasOfToolCall:): when each run of my work session was live and which MCP servers it gave the agent, and which of my work session's MCP servers the agent image serves."

	^ {(workSession agent conversations flatCollect: [ :each | each runs ])
			collect: [ :aRun | 
				{aRun startedAt.
					aRun endedAt.
					aRun mcpServers ifNotNil: [ :theServers | theServers givenNames ]} ].
		workSession mcpServers
			collect: [ :aServer | 
				{aServer name.
					aServer isServedByTheAgentImage} ]}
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

{ #category : 'accessing' }
GtLWorkSessionChatSource >> lastAnswerSignature [
	"What says that the last answer is another: its text and its turn; #chatNotMade while the chat of my work session's current conversation is not made (GtLAgentConversation>>#liveChat), as I am asked in the monitor's tick, which never makes a chat (GtLTranscriptChat>>#buildInTheBackground makes it, and the transcript announces it: GtLTranscript>>#announceChatMade)."

	(workSession agent currentConversation
		ifNotNil: [ :aConversation | aConversation transcript notNil and: [ aConversation liveChat isNil ] ]
		ifNil: [ false ]) ifTrue: [ ^ #chatNotMade ].
	^ workSession lastAnswer
		ifNotNil: [ :anAnswer | 
			{anAnswer text.
				anAnswer turn} ]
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

{ #category : 'accessing' }
GtLWorkSessionChatSource >> workSession [
	^ workSession
]

{ #category : 'announcing' }
GtLWorkSessionChatSource >> workSessionChanged: anAnnouncement [
	"My work session changed: when its last answer is another, its text or its turn, I announce it; an aspect that cannot change it (aspectsThatKeepTheLastAnswer) does not compute it."

	| aSignature |
	(self class aspectsThatKeepTheLastAnswer includes: anAnnouncement aspect)
		ifTrue: [ ^ self ].
	aSignature := self lastAnswerSignature.
	aSignature = lastAnswerSignature ifTrue: [ ^ self ].
	lastAnswerSignature := aSignature.
	announcer
		announce: (GtLLastAnswerChanged new
				workSession: workSession;
				yourself)
]
