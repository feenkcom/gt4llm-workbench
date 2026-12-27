"
I show one turn of an agent conversation ({{gtClass:GtLAgentTurn}}) in the full chat.

As the ACP chat does, the user's prompt is on the right and the agent's answer on the left, each in a card. The prompt and the answer are expanders whose collapsed header is a one-line preview; between them, in the answer's card, the tool calls are an expander whose header is the turn's work summary (tool calls by tool, failures). The prompt and the answer start expanded and the tool calls collapsed; the full chat ({{gtClass:GtLFullChatElement}}) keeps what the user changed per turn and the styled Markdown, so a turn element rebuilt while scrolling looks the same. I show at most the last eight tool calls, each a {{gtClass:GtLAgentToolCallElement}}; Open the work opens the turn with all of them.

The caption of the answer says who wrote it, how long the turn lasted, its output tokens and what the turn says of its answer ({{gtClass:GtLTurnState}}: working, waiting for your permission, interrupted, no answer). Texts that are not an answer yet are grey. Build me with {{gtMethod:GtLAgentTurnElement>>#turn:at:state:}}.
"
Class {
	#name : 'GtLAgentTurnElement',
	#superclass : 'BrVerticalPane',
	#instVars : [
		'turn',
		'index',
		'promptLabel',
		'promptPreview',
		'promptText',
		'promptExpander',
		'answerLabel',
		'answerPreview',
		'answerText',
		'answerExpander',
		'workSummary',
		'openWorkButton',
		'toolCallsPane',
		'workPane',
		'workExpander',
		'markdownSource',
		'expansionSource'
	],
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'accessing' }
GtLAgentTurnElement class >> isSectionExpandedByDefault: aName [
	"The prompt and the answer are open, the tool calls closed: the summary says what they were."

	^ aName ~= #work

]

{ #category : 'accessing' }
GtLAgentTurnElement >> answerCaptionOf: aTurn state: aTurnState [
	"Who wrote, how long the turn lasted (until now while the agent works on it), its tokens, and what the turn says of its answer when it has texts; a turn without a text says it in its body."

	| theParts |
	theParts := OrderedCollection with: 'Agent'.
	(aTurnState durationTextOf: aTurn) ifNotEmpty: [ :aText | theParts add: aText ].
	aTurn outputTokens > 0
		ifTrue: [ theParts add: aTurn outputTokens printString , ' output tokens' ].
	aTurn answer
		ifNotEmpty: [ aTurnState text ifNotEmpty: [ :aText | theParts add: aText ] ].
	^ ' · ' join: theParts
]

{ #category : 'accessing' }
GtLAgentTurnElement >> answerCaptionString [
	^ answerLabel text asString
]

{ #category : 'accessing' }
GtLAgentTurnElement >> answerEditorText [
	^ answerText text
]

{ #category : 'accessing' }
GtLAgentTurnElement >> answerPreviewText [
	^ answerPreview text asString

]

{ #category : 'accessing' }
GtLAgentTurnElement >> answerString [
	^ answerText text asString
]

{ #category : 'private' }
GtLAgentTurnElement >> detached: anElement [
	anElement hasParent ifTrue: [ anElement removeFromParent ].
	^ anElement

]

{ #category : 'accessing' }
GtLAgentTurnElement >> expanders [
	^ {promptExpander.
		workExpander.
		answerExpander}

]

{ #category : 'accessing' }
GtLAgentTurnElement >> expansionSource: anObject [
	"Keeps which sections of each turn are expanded (isSection:ofTurn:at:, section:ofTurn:at:expanded:), so a rebind while scrolling restores them."

	expansionSource := anObject

]

{ #category : 'accessing' }
GtLAgentTurnElement >> index [
	^ index
]

{ #category : 'initialization' }
GtLAgentTurnElement >> initialize [
	super initialize.
	self
		hMatchParent;
		vFitContent;
		padding: (BlInsets
				top: 4
				left: 12
				bottom: 8
				right: 12);
		cellSpacing: 8.
	promptLabel := self newCaption.
	promptPreview := self newPreview id: #'prompt-preview'.
	promptText := self newMarkdownEditor id: #prompt.
	answerLabel := self newWrappingCaption.
	answerPreview := self newPreview id: #'answer-preview'.
	answerText := self newMarkdownEditor id: #answer.
	workSummary := BrLabel new
			aptitude: (BrGlamorousLabelAptitude new
					fontSize: 11;
					foreground: Color gray);
			id: #work;
			text: ''.
	openWorkButton := BrButton new
			aptitude: BrGlamorousButtonWithLabelAptitude new;
			id: #'open-work';
			beTinySize;
			label: 'Open the work';
			action: [ self phlow spawnObject: turn ].
	toolCallsPane := BrVerticalPane new
			hMatchParent;
			vFitContent;
			id: #toolCalls.
	workPane := BrVerticalPane new
			hMatchParent;
			vFitContent;
			cellSpacing: 2;
			addChildren: {toolCallsPane.
					openWorkButton}.
	promptExpander := self
			newExpanderNamed: #prompt
			header: promptPreview
			content: promptText.
	workExpander := self
			newExpanderNamed: #work
			header: workSummary
			content: workPane.
	answerExpander := self
			newExpanderNamed: #answer
			header: answerPreview
			content: answerText.
	self
		addChildren: {(self
					newCardWith: {promptLabel.
							promptExpander})
					background: (BrGlamorousColors primaryBorderColor alpha: 0.12);
					margin: (BlInsets left: 80);
					id: #userMessage.
				(self
					newCardWith: {answerLabel.
							workExpander.
							answerExpander})
					background: Color white;
					margin: (BlInsets right: 80);
					id: #agentMessage}
]

{ #category : 'accessing' }
GtLAgentTurnElement >> markdownSource: anObject [
	"Answers markdownTextOf: with a styled text; the turns element caches them, so a rebind does not parse again."

	markdownSource := anObject
]

{ #category : 'accessing' }
GtLAgentTurnElement >> markdownTextOf: aString [
	^ markdownSource
		ifNil: [ GtLAnswerStyler styledTextOf: aString ]
		ifNotNil: [ :aSource | aSource markdownTextOf: aString ]
]

{ #category : 'accessing' }
GtLAgentTurnElement >> maxToolCalls [
	^ 8
]

{ #category : 'initialization' }
GtLAgentTurnElement >> newCaption [
	^ BrLabel new
		aptitude: (BrGlamorousLabelAptitude new
				fontSize: 11;
				foreground: Color gray);
		text: ''
]

{ #category : 'initialization' }
GtLAgentTurnElement >> newCardWith: theChildren [
	^ BrVerticalPane new
		hMatchParent;
		vFitContent;
		padding: (BlInsets all: 6);
		cellSpacing: 2;
		geometry: (BlRoundedRectangleGeometry cornerRadius: 4);
		border: (BlBorder paint: (Color gray alpha: 0.2) width: 1);
		addChildren: theChildren
]

{ #category : 'initialization' }
GtLAgentTurnElement >> newExpanderNamed: aName header: aHeaderElement content: aContentElement [
	"As the ACP chat collapses a prompt, the work and the reply: the header is a one-line preview, hidden while expanded, and a click on it toggles; the elements are made once and kept across rebinds."

	| anExpander |
	anExpander := BrExpander new
			aptitude: (BrGlamorousExpanderSubtleAptitude new
					padding: (BlInsets
							top: 0
							left: 4
							bottom: 0
							right: 4);
					sidebarExtraPadding: (BlInsets top: 4);
					yourself);
			id: (aName , '-expander') asSymbol;
			hMatchParent;
			vFitContent;
			header: [ self detached: aHeaderElement ];
			content: [ self detached: aContentElement ];
			yourself.
	aHeaderElement
		when: BlClickEvent
		do: [ :anEvent | 
			anEvent consumed: true.
			anExpander toggleExpanded ].
	anExpander
		whenExpandedDo: [ self section: aName expanded: true ];
		whenCollapsedDo: [ self section: aName expanded: false ].
	^ anExpander

]

{ #category : 'initialization' }
GtLAgentTurnElement >> newMarkdownEditor [
	^ BrEditor new
		aptitude: BrGlamorousRegularEditorAptitude new;
		beReadOnlyWithSelection;
		hMatchParent;
		vFitContent;
		padding: (BlInsets
				top: 2
				left: 4
				bottom: 2
				right: 4);
		text: ''
]

{ #category : 'initialization' }
GtLAgentTurnElement >> newPreview [
	^ BrLabel new
		aptitude: (BrGlamorousLabelAptitude new foreground: Color darkGray);
		hMatchParent;
		padding: (BlInsets top: 2 left: 4 bottom: 2 right: 4);
		text: ''

]

{ #category : 'initialization' }
GtLAgentTurnElement >> newWrappingCaption [
	"A caption that wraps when it is wider than its message, as the agent's caption with a long state."

	^ BrEditor new
		aptitude: (BrGlamorousRegularEditorAptitude new
				fontSize: 11;
				foreground: Color gray);
		beReadOnlyWithoutSelection;
		hMatchParent;
		vFitContent;
		text: ''
]

{ #category : 'accessing' }
GtLAgentTurnElement >> previewOf: aString limit: anInteger [
	| aLine |
	aLine := ((aString ifNil: [ '' ]) copyReplaceAll: String cr with: ' ') copyReplaceAll: String lf with: ' '.
	^ aLine size > anInteger ifTrue: [ (aLine first: anInteger) , '…' ] ifFalse: [ aLine ]

]

{ #category : 'private' }
GtLAgentTurnElement >> previewOfSection: aName [
	aName = #prompt ifTrue: [ ^ promptPreview ].
	aName = #answer ifTrue: [ ^ answerPreview ].
	^ nil

]

{ #category : 'accessing' }
GtLAgentTurnElement >> promptString [
	^ promptText text asString
]

{ #category : 'private' }
GtLAgentTurnElement >> restoreExpansion [
	{#prompt -> promptExpander.
		#work -> workExpander.
		#answer -> answerExpander}
		do: [ :each | 
			| isExpanded |
			isExpanded := expansionSource
					ifNil: [ self class isSectionExpandedByDefault: each key ]
					ifNotNil: [ :aSource | aSource isSection: each key ofTurn: turn at: index ].
			each value expanded: isExpanded.
			self section: each key expanded: isExpanded ]

]

{ #category : 'private' }
GtLAgentTurnElement >> section: aName expanded: aBoolean [
	"The one-line preview of the prompt or the answer is hidden while its full text shows; the work summary stays."

	(self previewOfSection: aName)
		ifNotNil: [ :aPreview | 
			aPreview
				visibility: (aBoolean ifTrue: [ BlVisibility gone ] ifFalse: [ BlVisibility visible ]) ].
	(expansionSource notNil and: [ turn notNil ])
		ifTrue: [ expansionSource section: aName ofTurn: turn at: index expanded: aBoolean ]

]

{ #category : 'private' }
GtLAgentTurnElement >> showToolCallsOf: aTurn [
	"At most maxToolCalls lines: a turn with hundreds of calls stays one element; Open the work shows them all."

	| theShown |
	theShown := aTurn toolCalls size > self maxToolCalls
			ifTrue: [ aTurn toolCalls last: self maxToolCalls ]
			ifFalse: [ aTurn toolCalls ].
	toolCallsPane removeChildren.
	aTurn toolCalls size > self maxToolCalls
		ifTrue: [ toolCallsPane
				addChild: (self newCaption
						text: (aTurn toolCalls size - self maxToolCalls) printString
								, ' earlier tool calls: Open the work shows them all') ].
	theShown
		do: [ :each | toolCallsPane addChild: (GtLAgentToolCallElement new toolCall: each) ]

]

{ #category : 'accessing' }
GtLAgentTurnElement >> timeTextOf: aDateAndTime [
	aDateAndTime ifNil: [ ^ '' ].
	^ ' · ' , aDateAndTime asLocal asTime print24 , ' '
		, aDateAndTime asLocal asDate yyyymmdd
]

{ #category : 'accessing' }
GtLAgentTurnElement >> toolCallElements [
	^ (toolCallsPane query // GtLAgentToolCallElement) all
]

{ #category : 'accessing' }
GtLAgentTurnElement >> turn [
	^ turn
]

{ #category : 'accessing' }
GtLAgentTurnElement >> turn: aTurn at: anIndex state: aTurnState [
	"aTurnState is what aTurn says of its answer (GtLConversationChat>>#stateOf:): the body says its text when the turn has no text, else the caption says it. The texts of a turn that is not answered are not an answer: they are gray, as the caption."

	turn := aTurn.
	index := anIndex.
	promptLabel text: 'You' , (self timeTextOf: aTurn promptTime).
	promptText
		text: (aTurn prompt
				ifNil: [ aTurn promptTitle asRopedText foreground: Color gray ]
				ifNotNil: [ :aPrompt | self markdownTextOf: aPrompt ]).
	promptPreview text: (self previewOf: aTurn prompt limit: 100).
	answerLabel text: (self answerCaptionOf: aTurn state: aTurnState).
	answerText
		text: (aTurn answer
				ifEmpty: [ aTurnState text asRopedText foreground: Color gray ]
				ifNotEmpty: [ :anAnswer | 
					aTurnState isAnswer
						ifTrue: [ self markdownTextOf: anAnswer ]
						ifFalse: [ (self markdownTextOf: anAnswer) copy foreground: Color gray ] ]).
	answerPreview
		text: (self previewOf: (aTurn answer ifEmpty: [ aTurnState text ]) limit: 180).
	workSummary text: aTurn toolCallsSummary.
	workExpander
		visibility: (aTurn toolCalls
				ifEmpty: [ BlVisibility gone ]
				ifNotEmpty: [ BlVisibility visible ]).
	self showToolCallsOf: aTurn.
	self restoreExpansion
]

{ #category : 'accessing' }
GtLAgentTurnElement >> workString [
	^ workSummary text asString

]
