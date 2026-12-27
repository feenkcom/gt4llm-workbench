"
I am the condensed chat of a work session's Chat tab: a bar per message, so that a long conversation can be seen at once.

Each prompt and each answer of the conversation is a bar whose length grows with the size of the message. Each bar is a {{gtClass:GtLCondensedMessageElement}} with a line of time, characters, tokens, tools and the turn's state; a click on it opens the turn. Like the full chat ({{gtClass:GtLFullChatElement}}) I show a chat model ({{gtClass:GtLConversationChat}}, {{gtMethod:GtLCondensedChatElement>>#chat:}}), rebuild only when the bars changed, and scroll to the end only when the user saw the last bar. The Condensed toggle of the Chat tab ({{gtClass:GtLWorkSessionChatElement}}) switches between us.
"
Class {
	#name : 'GtLCondensedChatElement',
	#superclass : 'BrVerticalPane',
	#traits : 'TGtLUpdatesOnAnnouncements',
	#classTraits : 'TGtLUpdatesOnAnnouncements classTrait',
	#instVars : [
		'chat',
		'list',
		'shownSignature'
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
	chat := aChat.
	self follow: aChat announcer on: GtLConversationChatChanged.
	self updateMessages
]

{ #category : 'initialization' }
GtLCondensedChatElement >> initialize [
	super initialize.
	self initializePendingUpdates.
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
					aptitude: (BrGlamorousLabelAptitude new foreground: Color gray);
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
	"Each turn's prompt (#user) and answer (#agent), in order, with the turn the agent works on (GtLConversationChat>>#turns); a turn before the first prompt has only an answer."

	^ (chat turns
		flatCollect: [ :each | 
			each isBeforeFirstPrompt
				ifTrue: [ {each -> #agent} ]
				ifFalse: [ {each -> #user.
						each -> #agent} ] ]) asArray
]

{ #category : 'accessing' }
GtLCondensedChatElement >> signatureOf: theMessages [
	"What the bars show changes: their number, and the size, tokens, tools and state of the last answer; the state of an earlier one changes only with the text a turn the agent did not end says (chatNoAnswerText)."

	| aTurn |
	theMessages ifEmpty: [ ^ #() ].
	aTurn := theMessages last key.
	^ {theMessages size.
		aTurn answerSize.
		aTurn outputTokens.
		aTurn toolCalls size.
		aTurn lastTime.
		chat stateOf: aTurn.
		chat source chatNoAnswerText}
]

{ #category : 'updating' }
GtLCondensedChatElement >> updateFor: theAspects [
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
