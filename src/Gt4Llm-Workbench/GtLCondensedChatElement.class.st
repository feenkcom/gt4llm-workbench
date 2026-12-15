"
I show a conversation condensed: each prompt and each answer is a bar whose length grows with the size of the message, coloured by who wrote it, with one line of time, tokens and tools. A click opens the turn.
"
Class {
	#name : 'GtLCondensedChatElement',
	#superclass : 'BrVerticalPane',
	#instVars : [
		'workSession',
		'list'
	],
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'initialization' }
GtLCondensedChatElement >> initialize [
	super initialize.
	self
		matchParent;
		padding: (BlInsets all: 6).
	list := BrSimpleList new
			matchParent;
			itemStencil: [ GtLCondensedMessageElement new ];
			itemDataBinder: [ :anElement :aMessage :anIndex | anElement turn: aMessage key role: aMessage value ].
	self
		addChildren: {BrLabel new
					id: #condensedEmpty;
					aptitude: (BrGlamorousLabelAptitude new foreground: Color gray);
					margin: (BlInsets all: 6);
					text: 'No messages yet: each prompt and answer becomes a bar when the agent writes its transcript.'.
				list}
]

{ #category : 'accessing' }
GtLCondensedChatElement >> messageElements [
	^ (list query // GtLCondensedMessageElement) all
]

{ #category : 'accessing' }
GtLCondensedChatElement >> messages [
	"Each turn's prompt (#user) and answer (#agent), in order; a turn before the first prompt has only an answer."

	^ ((workSession activity
		ifNil: [ #() ]
		ifNotNil: [ :anActivity | anActivity turns ])
		flatCollect: [ :each | 
			each prompt
				ifNil: [ {each -> #agent} ]
				ifNotNil: [ {each -> #user.
						each -> #agent} ] ]) asArray
]

{ #category : 'updating' }
GtLCondensedChatElement >> onWorkSessionChanged: anAnnouncement [
	BlTaskAction enqueueElement: self action: [ self updateMessages ]
]

{ #category : 'updating' }
GtLCondensedChatElement >> updateMessages [
	| theMessages |
	theMessages := self messages.
	(self childWithId: #condensedEmpty)
		visibility: (theMessages isEmpty
				ifTrue: [ BlVisibility visible ]
				ifFalse: [ BlVisibility gone ]).
	list items: theMessages.
	theMessages ifNotEmpty: [ list scrollToIndex: theMessages size ]
]

{ #category : 'accessing' }
GtLCondensedChatElement >> workSession: aWorkSession [
	workSession ifNotNil: [ workSession announcer unsubscribe: self ].
	workSession := aWorkSession.
	aWorkSession announcer weak
		when: GtLWorkSessionChanged
		send: #onWorkSessionChanged:
		to: self.
	self updateMessages
]
