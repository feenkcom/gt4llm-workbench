"
I am the condensed chat of a work session's Chat tab: a bar per message, so that a long conversation can be seen at once.

Each prompt and each answer of the conversation is a bar whose length grows with the size of the message. Each bar is a {{gtClass:GtLCondensedMessageElement}} with a line of time, characters, tokens, tools and the turn's state; a click on it opens the turn. I show the turns of the chat the full chat shows, with what its run says of each ({{gtMethod:GtLCondensedChatElement>>#chat:}}, {{gtMethod:GtLSessionChat>>#stateOf:}}): the same answers, tokens, states, agent name and times. I follow my work session ({{gtMethod:GtLCondensedChatElement>>#workSession:}}), take the chat of its current conversation when that is another, rebuild only when the bars changed, and scroll to the end only when the user saw the last bar. The Condensed toggle of the Chat tab ({{gtClass:GtLWorkSessionChatElement}}) switches between me and the full chat ({{gtClass:GtLWorkSessionLiveChatElement}}).
"
Class {
	#name : 'GtLCondensedChatElement',
	#superclass : 'BrVerticalPane',
	#instVars : [
		'chat',
		'list',
		'shownSignature',
		'updater',
		'workSession'
	],
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'accessing' }
GtLCondensedChatElement >> chat [
	^ chat
]

{ #category : 'accessing' }
GtLCondensedChatElement >> chat: aChat [
	"Shows aChat (a GtLSessionChat) with what its run says of each turn (GtLSessionChat>>#stateOf:)."

	chat := aChat.
	shownSignature := nil.
	self updateMessages
]

{ #category : 'accessing' }
GtLCondensedChatElement >> hasPendingUpdate [
	^ updater isUpdateRequested
]

{ #category : 'initialization' }
GtLCondensedChatElement >> initialize [
	super initialize.
	updater := GtLAnnouncementUpdater new
			element: self
			selector: #updateFromWorkSession.
	self
		matchParent;
		padding: (BlInsets all: 6).
	list := BrSimpleList new
			matchParent;
			itemStencil: [ GtLCondensedMessageElement new ];
			itemDataBinder: [ :anElement :aMessage :anIndex | 
				chat
					critical: [ anElement
							turn: aMessage key
							role: aMessage value
							at: anIndex
							state: (chat stateOf: aMessage key) ] ].
	self
		addChildren: {BrLabel new
					id: #condensedEmpty;
					aptitude: GtLTextStyles greyLabelAptitude;
					margin: (BlInsets all: 6);
					text: 'No messages yet: each prompt and answer becomes a bar when the agent writes its transcript.'.
				list}
]

{ #category : 'testing' }
GtLCondensedChatElement >> isShowingTheLastMessage [
	| theElements |
	theElements := self messageElements.
	theElements ifEmpty: [ ^ true ].
	^ theElements anySatisfy: [ :each | each index = list items size ]
]

{ #category : 'accessing' }
GtLCondensedChatElement >> messageElements [
	^ (list query // GtLCondensedMessageElement) all
]

{ #category : 'accessing' }
GtLCondensedChatElement >> messages [
	"Each turn's prompt (#user) and answer (#agent), in order, as the full chat shows them (GtLSessionChat>>#shownTurns): with the turn of a prompt the transcript does not show yet; a turn without a prompt (before the first prompt, or started by a background task's notification) has only an answer."

	^ (chat shownTurns
		flatCollect: [ :each | 
			each prompt isNil
				ifTrue: [ {each -> #agent} ]
				ifFalse: [ {each -> #user.
						each -> #agent} ] ]) asArray
]

{ #category : 'accessing' }
GtLCondensedChatElement >> signatureOf: theMessages [
	"What the bars show changes: their number, the run's version, and the size, tokens, tools, time and state of the last answer."

	| aTurn |
	theMessages ifEmpty: [ ^ #() ].
	aTurn := theMessages last key.
	^ {theMessages size.
		chat run version.
		aTurn shownAnswerText size.
		aTurn outputTokens.
		aTurn toolCalls size.
		aTurn lastTime.
		chat stateOf: aTurn}
]

{ #category : 'updating' }
GtLCondensedChatElement >> updateFromWorkSession [
	"After a change of my work session: the chat of its current conversation, when that is another chat (a new conversation, /clear), else what changed in it."

	| aChat |
	aChat := workSession sessionChat.
	aChat == chat ifFalse: [ ^ self chat: aChat ].
	self updateMessages
]

{ #category : 'updating' }
GtLCondensedChatElement >> updateMessages [
	"As the full chat: rebinds only when the bars changed, and follows the end only when the user saw the last bar before."

	| theMessages aSignature isAtTheEnd |
	chat
		critical: [ theMessages := self messages.
			aSignature := self signatureOf: theMessages ].
	aSignature = shownSignature ifTrue: [ ^ self ].
	isAtTheEnd := self isShowingTheLastMessage.
	shownSignature := aSignature.
	(self childWithId: #condensedEmpty)
		visibility: (theMessages isEmpty
				ifTrue: [ BlVisibility visible ]
				ifFalse: [ BlVisibility gone ]).
	list items: theMessages.
	(isAtTheEnd and: [ theMessages notEmpty ])
		ifTrue: [ list scrollToIndex: theMessages size ]
]

{ #category : 'accessing' }
GtLCondensedChatElement >> workSession [
	^ workSession
]

{ #category : 'accessing' }
GtLCondensedChatElement >> workSession: aWorkSession [
	"Shows the chat of aWorkSession's current conversation (GtLWorkSession>>#sessionChat), the one the full chat shows, and follows aWorkSession's changes."

	workSession := aWorkSession.
	updater follow: aWorkSession announcer on: GtLWorkSessionChanged.
	self chat: aWorkSession sessionChat
]
