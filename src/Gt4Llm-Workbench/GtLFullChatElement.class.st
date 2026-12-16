"
I show the conversation of a chat model (a GtLConversationChat) as questions and answers, one GtLAgentTurnElement per turn with its state (GtLTurnState), the latest last. I update when the chat announces a change (TGtLUpdatesOnAnnouncements), only when what the turns show changed, and I follow the end only when the user saw the last turn.
"
Class {
	#name : 'GtLFullChatElement',
	#superclass : 'BrVerticalPane',
	#traits : 'TGtLUpdatesOnAnnouncements',
	#classTraits : 'TGtLUpdatesOnAnnouncements classTrait',
	#instVars : [
		'chat',
		'list',
		'emptyLabel',
		'markdownCache',
		'shownSignature',
		'expansions'
	],
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'accessing' }
GtLFullChatElement >> chat [
	^ chat
]

{ #category : 'accessing' }
GtLFullChatElement >> chat: aChat [
	chat := aChat.
	self follow: aChat announcer on: GtLConversationChatChanged.
	self updateTurns
]

{ #category : 'accessing' }
GtLFullChatElement >> expansionKeyOf: aTurn at: anIndex [
	"A turn is known by its prompt time, so what the user expanded does not carry over to the turn at the same index of another conversation."

	^ aTurn promptTime ifNil: [ anIndex ]

]

{ #category : 'gt-extensions' }
GtLFullChatElement >> gtUpdatesFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Updates';
		priority: 50;
		question: 'Which chat model does this element follow, what did it last show (its signature), does an update wait, and which sections did the user expand or collapse?';
		items: [ {'Chat' -> chat.
				'Shown signature' -> (self labelledSignatureOf: shownSignature).
				'Shows the last turn' -> self isShowingTheLastTurn.
				'Update waiting' -> self hasPendingUpdate.
				'Expansions by turn' -> expansions.
				'Styled texts cached' -> markdownCache size} ];
		column: 'Property'
			text: [ :each | each key ]
			width: 160;
		column: 'Value'
			text: [ :each | (each value ifNil: [ '' ]) gtDisplayString ifEmpty: [ '—' ] ];
		send: [ :each | each value ]
]

{ #category : 'initialization' }
GtLFullChatElement >> initialize [
	super initialize.
	self initializePendingUpdates.
	self matchParent.
	markdownCache := Dictionary new.
	expansions := Dictionary new.
	emptyLabel := BrEditor new
			aptitude: (BrGlamorousRegularEditorAptitude new foreground: Color gray);
			beReadOnlyWithoutSelection;
			hMatchParent;
			vFitContent;
			margin: (BlInsets all: 12);
			text: 'No conversation yet: the transcript is read when the agent writes it.'.
	list := BrSimpleList new
			matchParent;
			itemStencil: [ GtLAgentTurnElement new ];
			itemDataBinder: [ :anElement :aTurn :anIndex | 
				chat
					critical: [ anElement
							markdownSource: self;
							expansionSource: self;
							turn: aTurn
								at: anIndex
								state: (chat stateOf: aTurn) ] ].
	self
		addChildren: {emptyLabel.
				list}
]

{ #category : 'accessing' }
GtLFullChatElement >> isSection: aName ofTurn: aTurn at: anIndex [
	^ (expansions at: (self expansionKeyOf: aTurn at: anIndex) ifAbsent: [ Dictionary new ])
		at: aName
		ifAbsent: [ GtLAgentTurnElement isSectionExpandedByDefault: aName ]

]

{ #category : 'testing' }
GtLFullChatElement >> isShowingTheLastTurn [
	"Whether the user sees the last turn, so the chat follows the end; before the list showed anything, it does."

	| theElements |
	theElements := self turnElements.
	theElements ifEmpty: [ ^ true ].
	^ theElements anySatisfy: [ :each | each index = list items size ]
]

{ #category : 'gt-extensions' }
GtLFullChatElement >> labelledSignatureOf: aSignature [
	"aSignature (signatureOf:) with what each of its items is (signatureLabels), or its notice before the first turn."

	| aDictionary |
	aSignature ifNil: [ ^ nil ].
	aDictionary := OrderedDictionary new.
	aSignature size = 1
		ifTrue: [ ^ aDictionary
				at: 'Notice' put: aSignature first;
				yourself ].
	self signatureLabels
		with: aSignature
		do: [ :aLabel :aValue | aDictionary at: aLabel put: aValue ].
	^ aDictionary
]

{ #category : 'accessing' }
GtLFullChatElement >> markdownTextOf: aString [
	^ (markdownCache
		at: aString
		ifAbsentPut: [ GtLAnswerStyler styledTextOf: aString ]) copy
]

{ #category : 'accessing' }
GtLFullChatElement >> section: aName ofTurn: aTurn at: anIndex expanded: aBoolean [
	(expansions at: (self expansionKeyOf: aTurn at: anIndex) ifAbsentPut: [ Dictionary new ])
		at: aName
		put: aBoolean

]

{ #category : 'accessing' }
GtLFullChatElement >> signatureLabels [
	"What each item of a signature of turns (signatureOf:) is, for the Updates view."

	^ #('Turns' 'Texts of the last turn' 'Tool calls of the last turn' 'Tool calls with a result' 'Duration of the last turn' 'Prompt of the last turn' 'Output tokens of the last turn' 'State of the last turn' 'No-answer text' 'Reading text')
]

{ #category : 'accessing' }
GtLFullChatElement >> signatureOf: theTurns [
	"What the turns show changes when the transcript grows or the agent's state changes: a monitor tick that changed nothing rebinds nothing. The last turn's caption shows its duration (until now while the agent works on it), tokens and state; the state of an earlier turn changes only with the text a turn the agent did not end says (chatNoAnswerText); the notice above the turns says how far the transcript is read while it catches up."

	| aState |
	theTurns ifEmpty: [ ^ {chat noticeText} ].
	aState := chat stateOf: theTurns last.
	^ {theTurns size.
		theTurns last texts size.
		theTurns last toolCalls size.
		theTurns last toolCalls count: [ :each | each hasResult ].
		aState durationTextOf: theTurns last.
		theTurns last prompt.
		theTurns last outputTokens.
		aState.
		chat source chatNoAnswerText.
		chat readingText}
]

{ #category : 'accessing' }
GtLFullChatElement >> turnElements [
	^ (list query // GtLAgentTurnElement) all
]

{ #category : 'accessing' }
GtLFullChatElement >> turns [
	^ chat turns
]

{ #category : 'updating' }
GtLFullChatElement >> updateFor: theAspects [
	self updateTurns
]

{ #category : 'updating' }
GtLFullChatElement >> updateTurns [
	"Follows the end only when the user saw the last turn before: a user who scrolled up keeps the turn they read while the agent writes."

	| theTurns aSignature isAtTheEnd |
	chat
		critical: [ theTurns := chat turns asArray.
			aSignature := self signatureOf: theTurns ].
	aSignature = shownSignature ifTrue: [ ^ self ].
	isAtTheEnd := self isShowingTheLastTurn.
	shownSignature := aSignature.
	chat noticeText
		ifNil: [ emptyLabel visibility: BlVisibility gone ]
		ifNotNil: [ :aText | 
			emptyLabel
				text: aText;
				visibility: BlVisibility visible ].
	list items: theTurns.
	(isAtTheEnd and: [ theTurns notEmpty ])
		ifTrue: [ list scrollToIndex: theTurns size ]
]
