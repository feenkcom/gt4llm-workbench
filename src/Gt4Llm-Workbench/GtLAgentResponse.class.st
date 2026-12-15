"
I am the agent's latest answer in a conversation: its Markdown text, when it was written, and the turn it ends (nil when only the run's Stop hook reported it, before the transcript was read). The work session answers me as lastResponse for its views and its header. A response without text (none) says that the agent has not answered yet.
"
Class {
	#name : 'GtLAgentResponse',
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

{ #category : 'instance creation' }
GtLAgentResponse class >> none [
	^ self new
]

{ #category : 'preview' }
GtLAgentResponse class >> plainTextOfLine: aLine [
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
GtLAgentResponse class >> previewOf: aMarkdownString size: aSize [
	"The start of a Markdown text as plain text on one line: no code fences, emphasis, inline code marks, headings, list marks or link targets."

	| aLine |
	aLine := ' '
			join: ((aMarkdownString ifNil: [ '' ]) lines
					collect: [ :each | self plainTextOfLine: each trimBoth ]
					thenReject: [ :each | each isEmpty ]).
	^ aLine size > aSize ifTrue: [ (aLine first: aSize) , '…' ] ifFalse: [ aLine ]
]

{ #category : 'instance creation' }
GtLAgentResponse class >> text: aString time: aDateAndTime turn: aTurnOrNil conversation: aConversation [
	^ self new
		setText: aString
		time: aDateAndTime
		turn: aTurnOrNil
		conversation: aConversation
]

{ #category : 'accessing' }
GtLAgentResponse >> conversation [
	^ conversation
]

{ #category : 'gt-extensions' }
GtLAgentResponse >> gtResponseFor: aView [
	<gtView>
	^ aView textEditor
		title: 'Response';
		priority: 10;
		question: 'What did the agent answer last, when, and in which turn?';
		aptitude: BrGlamorousRegularEditorAptitude;
		text: [ self styledText ];
		actionButtonIcon: BrGlamorousVectorIcons inspect
			id: #'response-inspect-turn'
			tooltip: 'Inspect the turn this answer ends'
			action: [ :aButton | turn ifNotNil: [ aButton phlow spawnObject: turn ] ]
]

{ #category : 'testing' }
GtLAgentResponse >> hasText [
	^ self text notEmpty
]

{ #category : 'printing' }
GtLAgentResponse >> headerText [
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
GtLAgentResponse >> preview: aSize [
	"The start of the answer as plain text on one line, for a collapsed expander or a card."

	^ self class previewOf: self text size: aSize
]

{ #category : 'printing' }
GtLAgentResponse >> printOn: aStream [
	self hasText ifFalse: [ ^ aStream nextPutAll: 'No answer yet' ].
	aStream
		nextPutAll: self headerText;
		nextPutAll: ': ';
		nextPutAll: (self preview: 60)
]

{ #category : 'initialization' }
GtLAgentResponse >> setText: aString time: aDateAndTime turn: aTurnOrNil conversation: aConversation [
	text := aString.
	time := aDateAndTime.
	turn := aTurnOrNil.
	conversation := aConversation
]

{ #category : 'printing' }
GtLAgentResponse >> styledText [
	"The header line in grey, then the answer as Markdown."

	| aText |
	self hasText
		ifFalse: [ ^ 'No answer yet: the agent has not finished a turn.' asRopedText italic
				foreground: Color gray ].
	aText := GtLAgentTurnElement
			markdownTextOf: self headerText , String cr , String cr , self text.
	(aText from: 1 to: self headerText size)
		foreground: Color gray;
		fontSize: 11.
	^ aText
]

{ #category : 'accessing' }
GtLAgentResponse >> text [
	^ text ifNil: [ '' ]
]

{ #category : 'accessing' }
GtLAgentResponse >> time [
	^ time
]

{ #category : 'accessing' }
GtLAgentResponse >> turn [
	^ turn
]

{ #category : 'accessing' }
GtLAgentResponse >> turnNumber [
	"The position of my turn in its conversation, nil when only a hook reported me."

	| anIndex |
	(turn isNil or: [ conversation isNil ]) ifTrue: [ ^ nil ].
	anIndex := conversation activity turns indexOf: turn.
	^ anIndex = 0 ifTrue: [ nil ] ifFalse: [ anIndex ]
]
