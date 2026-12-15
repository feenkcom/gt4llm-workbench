"
I am one question and answer of an agent conversation: the user's prompt, what the agent wrote (the last text is the answer), and the tool calls it made in between. A turn without a prompt holds what the agent did before the first prompt that the transcript shows (for example after a resume).
"
Class {
	#name : 'GtLAgentTurn',
	#superclass : 'Object',
	#instVars : [
		'prompt',
		'promptTime',
		'texts',
		'toolCalls',
		'lastTime',
		'outputTokens',
		'contextSize',
		'styledTextsCache'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'instance creation' }
GtLAgentTurn class >> prompt: aString at: aDateAndTime [
	^ self new setPrompt: aString at: aDateAndTime
]

{ #category : 'accessing' }
GtLAgentTurn >> addOutputTokens: anInteger contextSize: aContextSize [
	outputTokens := self outputTokens + anInteger.
	contextSize := aContextSize
]

{ #category : 'consuming' }
GtLAgentTurn >> addText: aString [
	aString trimBoth ifNotEmpty: [ texts add: aString ]
]

{ #category : 'consuming' }
GtLAgentTurn >> addToolCall: aToolCall [
	toolCalls add: aToolCall
]

{ #category : 'accessing' }
GtLAgentTurn >> addUsage: aUsage contextSize: anInteger [
	self
		addOutputTokens: (aUsage at: 'output_tokens' ifAbsent: [ 0 ])
		contextSize: anInteger
]

{ #category : 'accessing' }
GtLAgentTurn >> answer [
	^ texts ifEmpty: [ '' ] ifNotEmpty: [ texts last ]
]

{ #category : 'accessing' }
GtLAgentTurn >> answerSize [
	^ self answer size
]

{ #category : 'accessing' }
GtLAgentTurn >> contextSize [
	^ contextSize
]

{ #category : 'accessing' }
GtLAgentTurn >> duration [
	(promptTime isNil or: [ lastTime isNil ]) ifTrue: [ ^ nil ].
	^ lastTime - promptTime
]

{ #category : 'accessing' }
GtLAgentTurn >> durationText [
	^ self duration
		ifNil: [ '' ]
		ifNotNil: [ :aDuration | 
			aDuration totalSeconds < 60
				ifTrue: [ aDuration totalSeconds rounded printString , ' s' ]
				ifFalse: [ (aDuration totalSeconds / 60) rounded printString , ' min' ] ]
]

{ #category : 'accessing' }
GtLAgentTurn >> failedToolCalls [
	^ toolCalls select: [ :each | each isFailed ]
]

{ #category : 'gt-extensions' }
GtLAgentTurn >> gtAnswerFor: aView [
	<gtView>
	^ aView textEditor
		title: 'Texts';
		priority: 20;
		question: 'What did the agent write in this turn, the answer last?';
		aptitude: BrGlamorousRegularEditorAptitude;
		text: [ self styledTexts ]
]

{ #category : 'gt-extensions' }
GtLAgentTurn >> gtToolCallsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Tool calls';
		priority: 10;
		question: 'Which tools did the agent call in this turn, with what, and did they work?';
		items: [ toolCalls ];
		column: 'Tool'
			text: [ :each | each shortName ]
			width: 220;
		column: 'Input' text: [ :each | each summary ];
		column: 'Status'
			text: [ :each | 
				each isFailed
					ifTrue: [ each statusText asRopedText foreground: Color red ]
					ifFalse: [ each statusText ] ]
			width: 70
]

{ #category : 'testing' }
GtLAgentTurn >> hasAnswer [
	^ texts notEmpty and: [ toolCalls isEmpty or: [ toolCalls last hasResult ] ]
]

{ #category : 'initialization' }
GtLAgentTurn >> initialize [
	super initialize.
	texts := OrderedCollection new.
	toolCalls := OrderedCollection new
]

{ #category : 'testing' }
GtLAgentTurn >> isWorking [
	^ self hasAnswer not
]

{ #category : 'accessing' }
GtLAgentTurn >> lastTime [
	^ lastTime
]

{ #category : 'consuming' }
GtLAgentTurn >> noteTime: aDateAndTime [
	aDateAndTime ifNotNil: [ lastTime := aDateAndTime ]
]

{ #category : 'accessing' }
GtLAgentTurn >> outputTokens [
	^ outputTokens ifNil: [ 0 ]
]

{ #category : 'printing' }
GtLAgentTurn >> printOn: aStream [
	aStream nextPutAll: (prompt ifNil: [ '(before the first prompt)' ])
]

{ #category : 'accessing' }
GtLAgentTurn >> prompt [
	^ prompt
]

{ #category : 'accessing' }
GtLAgentTurn >> promptSize [
	^ prompt ifNil: [ 0 ] ifNotNil: [ :aString | aString size ]
]

{ #category : 'accessing' }
GtLAgentTurn >> promptTime [
	^ promptTime
]

{ #category : 'initialization' }
GtLAgentTurn >> setPrompt: aString at: aDateAndTime [
	prompt := aString.
	promptTime := aDateAndTime.
	lastTime := aDateAndTime
]

{ #category : 'printing' }
GtLAgentTurn >> styledTexts [
	"Each text a paragraph of Markdown, styled as the Chat styles the answer (GtLAgentTurnElement class>>#markdownTextOf:). The styled text is kept with the texts it was made of, so the view styles again only after the turn got a new text; each view gets its own copy, as the Chat's cache gives."

	(styledTextsCache notNil and: [ styledTextsCache key = texts asArray ])
		ifFalse: [ styledTextsCache := texts asArray
					-> (GtLAgentTurnElement markdownTextOf: (String cr , String cr join: texts)) ].
	^ styledTextsCache value copy
]

{ #category : 'accessing' }
GtLAgentTurn >> subagentCalls [
	^ toolCalls select: [ :each | each isSubagent ]
]

{ #category : 'accessing' }
GtLAgentTurn >> texts [
	^ texts
]

{ #category : 'accessing' }
GtLAgentTurn >> toolCallWithId: anId [
	^ toolCalls detect: [ :each | each id = anId ] ifNone: [ nil ]
]

{ #category : 'accessing' }
GtLAgentTurn >> toolCalls [
	^ toolCalls
]

{ #category : 'accessing' }
GtLAgentTurn >> workSummary [
	"One line on the work done: tool calls by tool, failures, duration."

	| theCounts theParts |
	toolCalls
		ifEmpty: [ ^ self durationText
				ifEmpty: [ 'no tool calls' ]
				ifNotEmpty: [ :aText | 'no tool calls · ' , aText ] ].
	theCounts := (toolCalls collect: [ :each | each shortName ]) asBag.
	theParts := OrderedCollection new.
	theParts
		add: toolCalls size printString
				, (toolCalls size = 1 ifTrue: [ ' tool call' ] ifFalse: [ ' tool calls' ]).
	theParts
		addAll: ((theCounts sortedCounts
				collect: [ :each | each value , ' ' , each key printString ])
				first: (theCounts sortedCounts size min: 4)).
	self failedToolCalls
		ifNotEmpty: [ :theFailed | theParts add: theFailed size printString , ' failed' ].
	self durationText ifNotEmpty: [ :aText | theParts add: aText ].
	^ ' · ' join: theParts
]
