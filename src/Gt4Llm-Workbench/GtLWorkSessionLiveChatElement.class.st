"
I am the full chat of a work session's Chat tab: gt4llm's chat element ({{gtClass:GtLSessionChatElement}}) on the chat of the work session's current conversation ({{gtMethod:GtLWorkSession>>#sessionChat}}), which I keep up to date.

The monitor reads the transcript in its own process and grows its chat ({{gtMethod:GtLTranscript>>#chat}}). I follow the work session's changes ({{gtClass:GtLAnnouncementUpdater}}, at most one update waiting, run once I am shown): after each one, the chat of another conversation (a new one, after /clear) is shown at its end ({{gtMethod:GtLWorkSessionLiveChatElement>>#chat:}}), else what changed is shown in place ({{gtMethod:GtLSessionChatElement>>#update}}), at the end again when the end was in view when the change came. A Chat opens at its end, and a prompt sent from its composer shows the end ({{gtMethod:GtLAgentComposerElement>>#whenSent:}}, {{gtMethod:GtLWorkSessionChatElement>>#showTheEndOfTheChat}}). Before each update, the run takes again the facts of the calls' extras ({{gtMethod:GtLSessionChatRun>>#refreshFacts}}). {{gtClass:GtLWorkSessionChatElement}} shows me or the condensed chat.

{{gtExample:GtLWorkSessionViewsExamples>>#chatFollowsTheTranscriptWhileTheAgentWorks|codeExpanded=false|previewExpanded=true|previewHeight=500}}
"
Class {
	#name : 'GtLWorkSessionLiveChatElement',
	#superclass : 'GtLSessionChatElement',
	#instVars : [
		'workSession',
		'updater'
	],
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'accessing' }
GtLWorkSessionLiveChatElement >> chat: aChat [
	"Shows aChat at its end (GtLSessionChatElement>>#showTheEnd), as a Chat that follows the agent opens; from then on an update follows the end when the user sees it."

	super chat: aChat.
	self showTheEnd
]

{ #category : 'gt-extensions' }
GtLWorkSessionLiveChatElement >> gtUpdatesFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Updates';
		priority: 50;
		question: 'Which work session does this Chat follow, which chat and run does it show, is the end in view or being reached, and does an update wait?';
		items: [ {'Work session' -> workSession.
				'Chat' -> chat.
				'Run' -> (chat ifNotNil: [ :aChat | aChat run ]).
				'Shows the end' -> self isAtTheEnd.
				'Reaches the end' -> self isReachingTheEnd.
				'Update waiting' -> self hasPendingUpdate} ];
		column: 'Property'
			text: [ :each | each key ]
			width: 160;
		column: 'Value'
			text: [ :each | (each value ifNil: [ '' ]) gtDisplayString ifEmpty: [ '—' ] ];
		send: [ :each | each value ]
]

{ #category : 'testing' }
GtLWorkSessionLiveChatElement >> hasPendingUpdate [
	^ updater isUpdateRequested
]

{ #category : 'initialization' }
GtLWorkSessionLiveChatElement >> initialize [
	super initialize.
	updater := GtLAnnouncementUpdater new
			element: self
			selector: #updateFromWorkSession
]

{ #category : 'updating' }
GtLWorkSessionLiveChatElement >> updateFromWorkSession [
	"After a change of my work session (its transcript was read, its agent's state changed): the chat of its current conversation, at its end, when that is another chat (a new conversation, /clear), else what changed in it: its run takes the facts of the tool calls' extras again (GtLSessionChatRun>>#refreshFacts), then GtLSessionChatElement>>#update."

	| aChat |
	aChat := workSession sessionChat.
	aChat == chat ifFalse: [ ^ self chat: aChat ].
	aChat run refreshFacts.
	self update
]

{ #category : 'accessing' }
GtLWorkSessionLiveChatElement >> updater [
	^ updater
]

{ #category : 'accessing' }
GtLWorkSessionLiveChatElement >> workSession [
	^ workSession
]

{ #category : 'accessing' }
GtLWorkSessionLiveChatElement >> workSession: aWorkSession [
	workSession := aWorkSession.
	updater follow: aWorkSession announcer on: GtLWorkSessionChanged.
	self chat: aWorkSession sessionChat
]
