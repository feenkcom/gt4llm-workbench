"
I am what happened in a work session over time, as rows of bars: each conversation, its runs, its turns and tool calls, and its subagents.

{{gtMethod:GtLWorkSessionTimeline class>>#of:}} builds me once from the work session's conversations, their runs and their activity, including the turn the agent is working on before its transcript shows it. I do not follow later changes. The work session's Timeline view ({{gtClass:GtLTimelineElement}}) builds me again when what my rows show changes.

Each row is a {{gtClass:GtLTimelineLane}} of {{gtClass:GtLTimelineBar}}s. To draw a row on a track of a given width, I group its bars into spans ({{gtMethod:GtLWorkSessionTimeline>>#spansOf:width:}}, {{gtClass:GtLTimelineSpan}}). Bars of one kind that overlap there are drawn as one, so a row of thousands of tool calls stays cheap to draw.
"
Class {
	#name : 'GtLWorkSessionTimeline',
	#superclass : 'Object',
	#instVars : [
		'lanes',
		'start',
		'end',
		'workingTurn'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'printing' }
GtLWorkSessionTimeline class >> count: anInteger of: aNoun [
	^ anInteger printString , ' ' , (aNoun asPluralBasedOn: anInteger)
]

{ #category : 'printing' }
GtLWorkSessionTimeline class >> durationText: aDuration [
	aDuration totalSeconds < 60
		ifTrue: [ ^ aDuration totalSeconds rounded printString , ' s' ].
	aDuration totalSeconds < 3600
		ifTrue: [ ^ (aDuration totalSeconds / 60) rounded printString , ' min' ].
	^ (aDuration totalSeconds / 3600 printShowingDecimalPlaces: 1) , ' h'
]

{ #category : 'instance creation' }
GtLWorkSessionTimeline class >> of: aWorkSession [
	^ self new setWorkSession: aWorkSession
]

{ #category : 'axis' }
GtLWorkSessionTimeline class >> tickSteps [
	^ {1 second.
		5 seconds.
		15 seconds.
		30 seconds.
		1 minute.
		5 minutes.
		15 minutes.
		30 minutes.
		1 hour.
		2 hours.
		6 hours.
		12 hours.
		1 day.
		7 days}
]

{ #category : 'building' }
GtLWorkSessionTimeline >> addConversation: aConversation turns: theTurns number: anInteger [
	"theTurns are aConversation's turns, with the one the agent works on before its transcript shows it (GtLWorkSession>>#turnsOf:). The tool calls lane is there only when a turn called a tool other than a subagent."

	| aLabel aTurnsLane aToolsLane theToolCalls |
	aLabel := 'Conversation ' , anInteger printString
			, (aConversation title ifNil: [ '' ] ifNotNil: [ :aTitle | ': ' , aTitle ]).
	(self
		addLane: aLabel
		depth: 0
		object: aConversation)
		addBar: (GtLTimelineBar
				label: aLabel
				start: (self startOf: aConversation)
				end: (self endOf: aConversation)
				object: aConversation
				kind: GtLTimelineBarKind conversation).
	aConversation runs do: [ :each | self addRun: each ].
	theTurns ifEmpty: [ ^ self ].
	aTurnsLane := self
			addLane: (self class count: theTurns size of: 'turn')
			depth: 1
			object: theTurns asArray.
	theToolCalls := theTurns
			flatCollect: [ :each | each toolCalls reject: [ :aCall | aCall isSubagent ] ].
	aToolsLane := theToolCalls
			ifEmpty: [ nil ]
			ifNotEmpty: [ self
					addLane: (self class count: theToolCalls size of: 'tool call')
					depth: 1
					object: theToolCalls asArray ].
	theTurns
		withIndexDo: [ :each :anIndex | 
			self
				addTurn: each
				number: anIndex
				onto: aTurnsLane
				tools: aToolsLane ]
]

{ #category : 'building' }
GtLWorkSessionTimeline >> addLane: aString depth: anInteger object: anObject [
	^ lanes
		add: (GtLTimelineLane
				label: aString
				depth: anInteger
				object: anObject)
]

{ #category : 'building' }
GtLWorkSessionTimeline >> addRun: aRun [
	| aLabel |
	aLabel := aRun launchId asString , ' · '
			, (aRun startedAt
					ifNil: [ 'not started' ]
					ifNotNil: [ :aTime | aTime asLocal asTime print24 ])
			, (aRun endedAt
					ifNil: [ ', running' ]
					ifNotNil: [ :aTime | ' – ' , aTime asLocal asTime print24 ]).
	(self
		addLane: aLabel
		depth: 1
		object: aRun)
		addBar: (GtLTimelineBar
				label: aRun launchId asString , ' · ' , aRun outcomeText
				start: aRun startedAt
				end: aRun endedAt
				object: aRun
				kind: GtLTimelineBarKind run)
]

{ #category : 'building' }
GtLWorkSessionTimeline >> addSubagent: aToolCall [
	| aLabel |
	aLabel := 'subagent: ' , aToolCall summary.
	(self
		addLane: aLabel
		depth: 2
		object: aToolCall)
		addBar: (GtLTimelineBar
				label: aLabel
				start: aToolCall startedAt
				end: aToolCall endedAt
				object: aToolCall
				kind: GtLTimelineBarKind subagent)
]

{ #category : 'building' }
GtLWorkSessionTimeline >> addTurn: aTurn number: anInteger onto: aTurnsLane tools: aToolsLane [
	"The bar of the turn the agent works on runs on to now (no end). Turn and tool call labels are computed when shown: a prompt's preview costs."

	aTurnsLane
		addBar: (GtLTimelineBar
				labelComputedBy: [ 'Turn ' , anInteger printString , ': '
						, (GtLAgentAnswer previewOf: aTurn promptTitle size: 80) ]
				start: aTurn promptTime
				end: (aTurn == workingTurn ifTrue: [ nil ] ifFalse: [ aTurn lastTime ])
				object: aTurn
				kind: GtLTimelineBarKind turn).
	(aTurn toolCalls reject: [ :each | each isSubagent ])
		do: [ :each | 
			aToolsLane
				addBar: (GtLTimelineBar
						labelComputedBy: [ each printString ]
						start: each startedAt
						end: each endedAt
						object: each
						kind: (each isFailed
								ifTrue: [ GtLTimelineBarKind failedTool ]
								ifFalse: [ GtLTimelineBarKind tool ])) ].
	aTurn subagentCalls do: [ :each | self addSubagent: each ]
]

{ #category : 'building' }
GtLWorkSessionTimeline >> computeSpan [
	"A little room after the latest time, so a bar that is still running shows at the right end."

	| theBars theTimes aLatest |
	theBars := lanes flatCollect: [ :each | each bars ].
	theTimes := (theBars collect: [ :each | each start ])
			, (theBars collect: [ :each | each end ] thenReject: [ :each | each isNil ]).
	theTimes ifEmpty: [ ^ self ].
	start := theTimes min.
	aLatest := theTimes max max: start + 1 second.
	end := aLatest + ((aLatest - start) / 25)
]

{ #category : 'accessing' }
GtLWorkSessionTimeline >> countOf: aKind [
	^ lanes
		inject: 0
		into: [ :aSum :each | aSum + (each bars count: [ :aBar | aBar kind = aKind ]) ]
]

{ #category : 'accessing' }
GtLWorkSessionTimeline >> end [
	^ end
]

{ #category : 'building' }
GtLWorkSessionTimeline >> endOf: aConversation [
	"Nil while a run of it has not ended: the bar lasts to the timeline's end."

	| theTimes |
	(aConversation runs
		anySatisfy: [ :each | each startedAt notNil and: [ each endedAt isNil ] ])
		ifTrue: [ ^ nil ].
	theTimes := (aConversation runs collect: [ :each | each endedAt ])
			, (aConversation activity turns collect: [ :each | each lastTime ])
			reject: [ :each | each isNil ].
	^ theTimes ifEmpty: [ nil ] ifNotEmpty: [ theTimes max ]
]

{ #category : 'accessing' }
GtLWorkSessionTimeline >> fractionOf: aDateAndTime [
	"Where aDateAndTime lies on the axis, from 0 (start) to 1 (end)."

	^ (((aDateAndTime - start) asMilliSeconds / (end - start) asMilliSeconds)
		asFloat max: 0.0) min: 1.0
]

{ #category : 'gt-extensions' }
GtLWorkSessionTimeline >> gtLanesFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Rows';
		priority: 20;
		question: 'Which rows does the timeline draw, when does each start and how long does it last?';
		items: [ lanes ];
		column: 'Row'
			text: [ :each | (String new: each depth * 4 withAll: Character space) , each label ];
		column: 'Start'
			text: [ :each | 
				each bars
					ifEmpty: [ '' ]
					ifNotEmpty: [ :theBars | theBars first start asLocal asTime print24 ] ]
			width: 70;
		column: 'Bars'
			text: [ :each | each bars size ]
			width: 40;
		send: [ :each | each object ]
]

{ #category : 'gt-extensions' }
GtLWorkSessionTimeline >> gtTimelineFor: aView [
	<gtView>
	^ aView explicit
		title: 'Timeline';
		priority: 10;
		question: 'How many conversations were there, who worked when, and how long did each turn, tool call and subagent take?';
		stencil: [ GtLTimelineElement new timeline: self ]
]

{ #category : 'testing' }
GtLWorkSessionTimeline >> isEmpty [
	^ start isNil
]

{ #category : 'accessing' }
GtLWorkSessionTimeline >> lanes [
	^ lanes
]

{ #category : 'printing' }
GtLWorkSessionTimeline >> printOn: aStream [
	aStream
		nextPutAll: 'Timeline: ';
		nextPutAll: self spanText
]

{ #category : 'building' }
GtLWorkSessionTimeline >> setWorkSession: aWorkSession [
	"Each conversation is read under its transcript's lock, as the monitor appends to its activity."

	lanes := OrderedCollection new.
	workingTurn := aWorkSession chat workingTurn.
	aWorkSession agent conversations
		withIndexDo: [ :each :anIndex | 
			each transcript
				critical: [ self
						addConversation: each
						turns: (aWorkSession turnsOf: each)
						number: anIndex ] ].
	self computeSpan
]

{ #category : 'printing' }
GtLWorkSessionTimeline >> spanText [
	self isEmpty ifTrue: [ ^ 'nothing happened yet' ].
	^ start asLocal asTime print24 , ' – ' , end asLocal asTime print24 , ' · '
		, (self class durationText: end - start) , ' · '
		, (', '
				join: ({GtLTimelineBarKind conversation.
						GtLTimelineBarKind run.
						GtLTimelineBarKind turn.
						GtLTimelineBarKind subagent}
						collect: [ :each | self class count: (self countOf: each) of: each name ]))
]

{ #category : 'drawing' }
GtLWorkSessionTimeline >> spansOf: aLane width: anInteger [
	"What aLane draws on a track anInteger pixels wide: bars of one kind that overlap or touch there are one span. The spans come in the order of GtLTimelineBarKind class>>#all, the order a track draws them."

	^ GtLTimelineBarKind all
		flatCollect: [ :aKind | 
			self
				spansOfBars: (aLane bars select: [ :each | each kind = aKind ])
				width: anInteger ]
]

{ #category : 'drawing' }
GtLWorkSessionTimeline >> spansOfBars: theBars width: anInteger [
	"Each bar is drawn on its pixels, at least GtLTimelineSpan class>>#minimumWidth of them, and a bar that starts on a span joins it: a span covers the pixels its bars cover, so spans of one kind never overlap and a dense stretch of bars is one span. The span also keeps each bar's own pixels, which the pointer means."

	| theSpans |
	theSpans := OrderedCollection new.
	(theBars asSortedCollection: [ :a :b | a start <= b start ])
		do: [ :each | 
			| aLeft aTimeRight aRight |
			aLeft := (self fractionOf: each start) * anInteger.
			aTimeRight := (self fractionOf: (each endIn: self)) * anInteger.
			aRight := aTimeRight max: aLeft + GtLTimelineSpan minimumWidth.
			(theSpans notEmpty and: [ aLeft <= theSpans last right ])
				ifTrue: [ theSpans last
						add: each
						left: aLeft
						right: aRight
						timeRight: aTimeRight ]
				ifFalse: [ theSpans
						add: (GtLTimelineSpan
								bar: each
								left: aLeft
								right: aRight
								timeRight: aTimeRight) ] ].
	^ theSpans
]

{ #category : 'accessing' }
GtLWorkSessionTimeline >> start [
	^ start
]

{ #category : 'building' }
GtLWorkSessionTimeline >> startOf: aConversation [
	| theTimes |
	theTimes := (aConversation runs collect: [ :each | each startedAt ])
			, (aConversation activity turns collect: [ :each | each promptTime ])
			reject: [ :each | each isNil ].
	^ theTimes ifEmpty: [ nil ] ifNotEmpty: [ theTimes min ]
]

{ #category : 'axis' }
GtLWorkSessionTimeline >> tickStep [
	^ self class tickSteps
		detect: [ :each | (end - start) asSeconds / each asSeconds <= 6 ]
		ifNone: [ self class tickSteps last ]
]

{ #category : 'axis' }
GtLWorkSessionTimeline >> tickTextOf: aDateAndTime step: aStep [
	| aText |
	aText := aDateAndTime asLocal asTime print24.
	^ aStep < 1 minute ifTrue: [ aText ] ifFalse: [ aText first: 5 ]
]

{ #category : 'axis' }
GtLWorkSessionTimeline >> ticks [
	"The axis' marks: fraction -> local time, at a round step (5 min, 1 h, ...) so that at most six fall on the axis."

	| aStep aMidnight aTime theTicks |
	self isEmpty ifTrue: [ ^ #() ].
	aStep := self tickStep.
	aMidnight := start asLocal midnight.
	aTime := aMidnight
			+ (aStep * ((start asLocal - aMidnight) asSeconds / aStep asSeconds) ceiling).
	theTicks := OrderedCollection new.
	[ aTime <= end ]
		whileTrue: [ theTicks add: (self fractionOf: aTime) -> (self tickTextOf: aTime step: aStep).
			aTime := aTime + aStep ].
	^ theTicks
]
