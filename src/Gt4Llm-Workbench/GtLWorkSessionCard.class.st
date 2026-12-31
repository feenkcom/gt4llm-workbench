"
I am one card of a work session's At a glance view: a title, one figure, a line of detail and the object a click opens; a wide card also draws a chart, such as the context over time.

Cards are made by class-side methods marked with the pragma gtLWorkSessionCard: and a priority, which take the work session and answer a card or nil ({{gtMethod:GtLWorkSessionCard class>>#cardsFor:}}), so a client package adds a card with a method of its own. A card method that fails gives a card that names the error and opens it, so one broken card never hides the others.
"
Class {
	#name : 'GtLWorkSessionCard',
	#superclass : 'Object',
	#instVars : [
		'title',
		'figure',
		'detail',
		'target',
		'priority',
		'color',
		'chart',
		'figureFontSize'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'cards' }
GtLWorkSessionCard class >> agentCardFor: aWorkSession [
	<gtLWorkSessionCard: 12>
	(aWorkSession capabilities at: #hasAgent ifAbsent: [ false ])
		ifFalse: [ ^ nil ].
	^ (self
		title: 'Agent'
		figure: aWorkSession status agentStateLabel
		detail: aWorkSession nowDisplayText
		target: aWorkSession agent)
		beFigureAPhrase;
		yourself
]

{ #category : 'collecting' }
GtLWorkSessionCard class >> cardOf: aPragma for: aWorkSession [
	"A card method is a class-side method that takes the work session."

	^ [ (aPragma methodClass instanceSide
		perform: aPragma methodSelector
		with: aWorkSession)
		ifNotNil: [ :aCard | aCard priority: aPragma arguments first ] ]
		on: Error
		do: [ :anError | 
			(self
				title: 'Card failed'
				figure: aPragma methodSelector
				detail: anError messageText
				target: anError)
				priority: aPragma arguments first;
				color: BrGlamorousColors errorBackgroundColor;
				yourself ]
]

{ #category : 'collecting' }
GtLWorkSessionCard class >> cardsFor: aWorkSession [
	"The cards of every <gtLWorkSessionCard:> method of the image, by priority; a method answering nil adds no card."

	^ ((((Pragma allNamed: #gtLWorkSessionCard:) reject: [ :aPragma | aPragma methodClass isObsolete ])
		collect: [ :aPragma | self cardOf: aPragma for: aWorkSession ]
		thenSelect: [ :each | each notNil ])
		asSortedCollection: [ :a :b | a priority <= b priority ]) asArray
]

{ #category : 'printing' }
GtLWorkSessionCard class >> compact: aNumber [
	aNumber ifNil: [ ^ '–' ].
	aNumber >= 1000000
		ifTrue: [ ^ (aNumber / 1000000 printShowingDecimalPlaces: 1) , 'M' ].
	aNumber >= 1000
		ifTrue: [ ^ (aNumber / 1000 printShowingDecimalPlaces: 1) , 'k' ].
	^ aNumber printString
]

{ #category : 'cards' }
GtLWorkSessionCard class >> contextCardFor: aWorkSession [
	"Before a message the card keeps its place, with a dash, as the Last answer card does."

	<gtLWorkSessionCard: 10>
	^ aWorkSession activity
		ifNotNil: [ :anActivity | 
			anActivity messageCount = 0
				ifTrue: [ self
						title: 'Context'
						figure: nil
						detail: 'no messages yet'
						target: anActivity ]
				ifFalse: [ self
						title: 'Context'
						figure: (self contextSizeText: anActivity contextSize)
						detail: 'after ' , anActivity messageCount printString , ' messages'
						target: anActivity ] ]
]

{ #category : 'cards' }
GtLWorkSessionCard class >> contextChartCardFor: aWorkSession [
	<gtLWorkSessionCard: 100>
	| anActivity |
	anActivity := aWorkSession activity ifNil: [ ^ nil ].
	^ (self
		title: 'Context over time'
		figure: (self contextSizeText: anActivity contextSize) , ' now'
		detail: 'a column per message, as high as the context after it'
		target: anActivity contextSamples asArray)
		chart: [ GtLWorkSessionCharts contextChartFor: anActivity ];
		yourself
]

{ #category : 'printing' }
GtLWorkSessionCard class >> contextSizeText: aNumber [
	"The context size as every view shows it (the At a glance cards, the list row, the workbench Overview): compact, in tokens; a dash without one."

	aNumber ifNil: [ ^ '–' ].
	^ (self compact: aNumber) , ' tokens'
]

{ #category : 'cards' }
GtLWorkSessionCard class >> conversationsCardFor: aWorkSession [
	<gtLWorkSessionCard: 35>
	(aWorkSession capabilities at: #hasAgent ifAbsent: [ false ])
		ifFalse: [ ^ nil ].
	^ self
		title: 'Conversations'
		figure: aWorkSession agent conversations size printString
		detail: aWorkSession agent conversationsText
		target: aWorkSession agent
]

{ #category : 'cards' }
GtLWorkSessionCard class >> imageCardFor: aWorkSession [
	<gtLWorkSessionCard: 40>
	^ self
		title: 'Image'
		figure: aWorkSession status state label
		detail: aWorkSession portsText
		target: aWorkSession status
]

{ #category : 'cards' }
GtLWorkSessionCard class >> lastAnswerCardFor: aWorkSession [
	"Without an answer yet the card keeps its place, with a dash, as the Context card does."

	<gtLWorkSessionCard: 14>
	(aWorkSession capabilities at: #hasAgent ifAbsent: [ false ])
		ifFalse: [ ^ nil ].
	^ aWorkSession lastAnswer
		ifNil: [ self
				title: 'Last answer'
				figure: nil
				detail: 'no answer yet'
				target: aWorkSession ]
		ifNotNil: [ :anAnswer | 
			self
				title: 'Last answer'
				figure: (anAnswer time
						ifNil: [ 'from the Stop hook' ]
						ifNotNil: [ :aTime | aTime asLocal asTime print24 ])
				detail: (anAnswer preview: 90)
				target: anAnswer ]
]

{ #category : 'cards' }
GtLWorkSessionCard class >> operationsCardFor: aWorkSession [
	<gtLWorkSessionCard: 45>
	| theOperations |
	theOperations := aWorkSession operations.
	^ self
		title: 'Operations'
		figure: theOperations size printString
		detail: (aWorkSession lastOutcome ifNil: [ 'none yet' ])
		target: theOperations asArray
]

{ #category : 'cards' }
GtLWorkSessionCard class >> subagentsCardFor: aWorkSession [
	"None for an agent kind without subagents (no subagents folder, as Codex). One sub-agent per Agent or Task call, and each agent of a Workflow call."

	<gtLWorkSessionCard: 25>
	(aWorkSession spec agentKind
		ifNil: [ ^ nil ]
		ifNotNil: [ :aKind | aKind subAgentsFolder ]) ifNil: [ ^ nil ].
	^ aWorkSession activity
		ifNotNil: [ :anActivity | 
			| theCalls theTasks |
			aWorkSession
				readChat: [ theCalls := aWorkSession subagentCalls.
					theTasks := theCalls flatCollect: [ :each | each subagentTasks ].
					self
						title: 'Subagents'
						figure: theTasks size printString
						detail: (', ' join: theTasks)
						target: theCalls asArray ] ]
]

{ #category : 'instance creation' }
GtLWorkSessionCard class >> title: aTitle figure: aValue detail: aDetail target: anObject [
	^ self new
		setTitle: aTitle
		figure: aValue
		detail: aDetail
		target: anObject
]

{ #category : 'cards' }
GtLWorkSessionCard class >> tokensCardFor: aWorkSession [
	<gtLWorkSessionCard: 30>
	^ aWorkSession activity
		ifNotNil: [ :anActivity | 
			self
				title: 'Output tokens'
				figure: (self compact: anActivity outputTokens)
				detail: (anActivity totalTokens = 0
						ifTrue: [ 'no tokens yet' ]
						ifFalse: [ (self compact: anActivity totalTokens)
								, ' tokens of the main conversation (input and output), '
								, anActivity tokensByModel size printString , ' '
								, ('model' asPluralBasedOn: anActivity tokensByModel size) ])
				target: anActivity ]
]

{ #category : 'cards' }
GtLWorkSessionCard class >> toolCallsCardFor: aWorkSession [
	<gtLWorkSessionCard: 20>
	^ aWorkSession activity
		ifNotNil: [ :anActivity | 
			| theCalls theKinds |
			aWorkSession
				readChat: [ theCalls := aWorkSession toolCalls.
					theKinds := (theCalls collect: [ :each | each toolKind ]) asBag
							sortedCounts ].
			self
				title: 'Tool calls'
				figure: theCalls size printString
				detail: (' · '
						join: ((theKinds first: (theKinds size min: 4))
								collect: [ :each | each value , ' ' , each key printString ]))
				target: theCalls asArray ]
]

{ #category : 'cards' }
GtLWorkSessionCard class >> toolKindsCardFor: aWorkSession [
	<gtLWorkSessionCard: 110>
	| theCalls |
	aWorkSession activity ifNil: [ ^ nil ].
	theCalls := aWorkSession toolCalls.
	^ (self
		title: 'Tool calls by kind'
		figure: theCalls size printString , ' calls'
		detail: 'a bar per kind, red when one failed; a bar opens its calls'
		target: theCalls asArray)
		chart: [ aWorkSession readChat: [ GtLWorkSessionCharts toolBarsFor: theCalls ] ];
		yourself
]

{ #category : 'initialization' }
GtLWorkSessionCard >> beFigureAPhrase [
	"A figure that is a phrase (an agent state), not a number, is drawn smaller, so that it fits its card."

	figureFontSize := 14
]

{ #category : 'accessing' }
GtLWorkSessionCard >> chart [
	"Nil for a small card; a block answering the element of a wide card."

	^ chart
]

{ #category : 'accessing' }
GtLWorkSessionCard >> chart: aBlock [
	chart := aBlock
]

{ #category : 'accessing' }
GtLWorkSessionCard >> color [
	^ color ifNil: [ BrGlamorousColors primaryBorderColor ]
]

{ #category : 'accessing' }
GtLWorkSessionCard >> color: aColor [
	color := aColor
]

{ #category : 'accessing' }
GtLWorkSessionCard >> detail [
	^ detail ifNil: [ '' ]
]

{ #category : 'accessing' }
GtLWorkSessionCard >> figure [
	^ figure ifNil: [ '–' ] ifNotNil: [ :aValue | aValue asString ]
]

{ #category : 'accessing' }
GtLWorkSessionCard >> figureFontSize [
	^ figureFontSize ifNil: [ 20 ]
]

{ #category : 'testing' }
GtLWorkSessionCard >> isWide [
	^ chart notNil
]

{ #category : 'printing' }
GtLWorkSessionCard >> printOn: aStream [
	aStream
		nextPutAll: title asString;
		nextPutAll: ': ';
		nextPutAll: self figure
]

{ #category : 'accessing' }
GtLWorkSessionCard >> priority [
	^ priority ifNil: [ 100 ]
]

{ #category : 'accessing' }
GtLWorkSessionCard >> priority: aNumber [
	priority := aNumber
]

{ #category : 'initialization' }
GtLWorkSessionCard >> setTitle: aTitle figure: aValue detail: aDetail target: anObject [
	title := aTitle.
	figure := aValue.
	detail := aDetail.
	target := anObject
]

{ #category : 'accessing' }
GtLWorkSessionCard >> target [
	^ target
]

{ #category : 'accessing' }
GtLWorkSessionCard >> title [
	^ title
]
