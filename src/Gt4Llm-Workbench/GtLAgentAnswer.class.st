"
I am the agent's last answer in a conversation: its Markdown text, when it was written, and the turn it ends.

The conversation decides me ({{gtMethod:GtLAgentConversation>>#lastAnswer}}), and the work session answers me as its last answer ({{gtMethod:GtLWorkSession>>#lastAnswer}}). I am the one source for the Last answer view, the card, the Chat and the workbench MCP tools. My turn is nil when the answer comes from the run's event (a Stop hook, an ACP turn end) before the transcript shows it. An answer without text ({{gtMethod:GtLAgentAnswer class>>#none}}) says that the agent has not answered yet.

My class side turns Markdown into one line of plain text for previews and comparisons ({{gtMethod:GtLAgentAnswer class>>#plainTextOf:}}).
"
Class {
	#name : 'GtLAgentAnswer',
	#superclass : 'Object',
	#instVars : [
		'text',
		'time',
		'turn',
		'conversation'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'accessing' }
GtLAgentAnswer class >> firstLineOf: aString [
	"The first line of a prompt or an answer, for a one-line text such as now's."

	^ aString lines ifEmpty: [ '' ] ifNotEmpty: [ :theLines | theLines first ]
]

{ #category : 'instance creation' }
GtLAgentAnswer class >> none [
	^ self new
]

{ #category : 'preview' }
GtLAgentAnswer class >> plainTextOf: aMarkdownString [
	"A Markdown text as plain text on one line: no code fences, emphasis, inline code marks, headings, list marks or link targets."

	^ ' '
		join: ((aMarkdownString ifNil: [ '' ]) lines
				collect: [ :each | self plainTextOfLine: each trimBoth ]
				thenReject: [ :each | each isEmpty ])
]

{ #category : 'preview' }
GtLAgentAnswer class >> plainTextOfLine: aLine [
	| aText |
	(aLine beginsWith: '```') ifTrue: [ ^ '' ].
	aText := aLine copyWithRegex: '^(#+|[-*+>]|\d+\.)\s+' matchesReplacedWith: ''.
	aText := aText
			copyWithRegex: '\[[^]]*\]\([^)]*\)'
			matchesTranslatedUsing: [ :aLink | aLink copyFrom: 2 to: (aLink indexOf: $]) - 1 ].
	#('**' '__' '`' '*')
		do: [ :aMark | aText := aText copyReplaceAll: aMark with: '' ].
	^ aText trimBoth
]

{ #category : 'preview' }
GtLAgentAnswer class >> previewOf: aMarkdownString size: aSize [
	"The start of a Markdown text as plain text on one line (plainTextOf:)."

	| aLine |
	aLine := self plainTextOf: aMarkdownString.
	^ aLine size > aSize ifTrue: [ (aLine first: aSize) , '…' ] ifFalse: [ aLine ]
]

{ #category : 'instance creation' }
GtLAgentAnswer class >> text: aString time: aDateAndTime turn: aTurnOrNil conversation: aConversation [
	^ self new
		setText: aString
		time: aDateAndTime
		turn: aTurnOrNil
		conversation: aConversation
]

{ #category : 'accessing' }
GtLAgentAnswer >> conversation [
	^ conversation
]

{ #category : 'gt-extensions' }
GtLAgentAnswer >> gtAnswerFor: aView [
	<gtView>
	^ aView textEditor
		title: 'Answer';
		priority: 10;
		question: 'What did the agent answer last, when, and in which turn?';
		aptitude: BrGlamorousRegularEditorAptitude;
		text: [ self styledText ];
		actionButtonIcon: BrGlamorousVectorIcons inspect
			id: #'answer-inspect-turn'
			tooltip: 'Inspect the turn this answer ends'
			action: [ :aButton | turn ifNotNil: [ aButton phlow spawnObject: turn ] ]
]

{ #category : 'testing' }
GtLAgentAnswer >> hasText [
	^ self text notEmpty
]

{ #category : 'printing' }
GtLAgentAnswer >> headerText [
	"When and in which turn, on one line."

	| theParts |
	theParts := OrderedCollection new.
	time
		ifNotNil: [ theParts add: time asLocal asTime print24 , ' ' , time asLocal asDate yyyymmdd ].
	theParts
		add: (self turnNumber
				ifNil: [ 'reported by the agent''s Stop hook' ]
				ifNotNil: [ :aNumber | 'turn ' , aNumber printString ]).
	turn
		ifNotNil: [ turn prompt
				ifNotNil: [ :aPrompt | 
					theParts
						add: '“' , ((aPrompt lines ifEmpty: [ #('') ]) first truncateWithElipsisTo: 60) , '”' ] ].
	^ ' · ' join: theParts
]

{ #category : 'accessing' }
GtLAgentAnswer >> preview: aSize [
	"The start of the answer as plain text on one line, for a collapsed expander or a card."

	^ self class previewOf: self text size: aSize
]

{ #category : 'printing' }
GtLAgentAnswer >> printOn: aStream [
	self hasText ifFalse: [ ^ aStream nextPutAll: 'No answer yet' ].
	aStream
		nextPutAll: self headerText;
		nextPutAll: ': ';
		nextPutAll: (self preview: 60)
]

{ #category : 'initialization' }
GtLAgentAnswer >> setText: aString time: aDateAndTime turn: aTurnOrNil conversation: aConversation [
	text := aString.
	time := aDateAndTime.
	turn := aTurnOrNil.
	conversation := aConversation
]

{ #category : 'printing' }
GtLAgentAnswer >> styledText [
	"The header line in grey, then the answer as Markdown."

	| aText |
	self hasText
		ifFalse: [ ^ 'No answer yet: the agent has not finished a turn.' asRopedText italic
				foreground: GtLTextStyles hintColor ].
	aText := GtLAnswerStyler
			styledTextOf: self headerText , String cr , String cr , self text.
	(aText from: 1 to: self headerText size)
		foreground: GtLTextStyles hintColor;
		fontSize: 11.
	^ aText
]

{ #category : 'accessing' }
GtLAgentAnswer >> text [
	^ text ifNil: [ '' ]
]

{ #category : 'accessing' }
GtLAgentAnswer >> time [
	^ time
]

{ #category : 'accessing' }
GtLAgentAnswer >> turn [
	^ turn
]

{ #category : 'accessing' }
GtLAgentAnswer >> turnNumber [
	"The position of my turn in its conversation, nil when only a hook reported me."

	| anIndex |
	(turn isNil or: [ conversation isNil ]) ifTrue: [ ^ nil ].
	anIndex := conversation activity turns indexOf: turn.
	^ anIndex = 0 ifTrue: [ nil ] ifFalse: [ anIndex ]
]
