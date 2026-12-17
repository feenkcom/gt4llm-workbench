"
I am one bar of a timeline lane: a span of time, a label for the tooltip, a kind (GtLTimelineBarKind: conversation, run, turn, tool call, failed tool call, sub-agent) that picks the colour, and the object a click opens. A label that costs (a turn's prompt preview, a tool call's) is computed when it is first asked (a tooltip, the Bars views), not when the timeline is built. A bar without an end lasts until the timeline's end (it is still running).
"
Class {
	#name : 'GtLTimelineBar',
	#superclass : 'Object',
	#instVars : [
		'label',
		'start',
		'end',
		'object',
		'kind',
		'labelBlock'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'instance creation' }
GtLTimelineBar class >> label: aString start: aStart end: anEndOrNil object: anObject kind: aKind [
	^ self new
		setLabel: aString
		start: aStart
		end: anEndOrNil
		object: anObject
		kind: aKind
]

{ #category : 'instance creation' }
GtLTimelineBar class >> labelComputedBy: aBlock start: aStart end: anEndOrNil object: anObject kind: aKind [
	"A bar whose label costs: aBlock computes it when it is first asked."

	^ (self
		label: nil
		start: aStart
		end: anEndOrNil
		object: anObject
		kind: aKind)
		setLabelBlock: aBlock;
		yourself
]

{ #category : 'accessing' }
GtLTimelineBar class >> maximumListedBars [
	^ 5
]

{ #category : 'accessing' }
GtLTimelineBar class >> objectOf: theBars [
	"What a click on theBars opens: one bar's object, or the list of their objects."

	theBars size = 1 ifTrue: [ ^ theBars first object ].
	^ (theBars collect: [ :each | each object ]) asArray
]

{ #category : 'printing' }
GtLTimelineBar class >> timeTextOf: theBars [
	| anEnd |
	anEnd := (theBars anySatisfy: [ :each | each end isNil ])
			ifTrue: [ 'running' ]
			ifFalse: [ (theBars detectMax: [ :each | each end ]) end asLocal asTime print24 ].
	^ (theBars detectMin: [ :each | each start ]) start asLocal asTime print24
		, '–' , anEnd
]

{ #category : 'printing' }
GtLTimelineBar class >> tooltipTextOf: theBars [
	"What a tooltip says of theBars: one bar's print string, or how many they are, their time and the first few."

	| theListed |
	theBars size = 1 ifTrue: [ ^ theBars first printString ].
	theListed := theBars first: (theBars size min: self maximumListedBars).
	^ String
		streamContents: [ :aStream | 
			aStream
				nextPutAll: (GtLWorkSessionTimeline count: theBars size of: theBars first kindName);
				nextPutAll: ' · ';
				nextPutAll: (self timeTextOf: theBars).
			theListed
				do: [ :each | 
					aStream
						cr;
						print: each ].
			theBars size > theListed size
				ifTrue: [ aStream
						cr;
						nextPutAll: 'and ';
						print: theBars size - theListed size;
						nextPutAll: ' more' ] ]
]

{ #category : 'accessing' }
GtLTimelineBar >> color [
	^ kind color
]

{ #category : 'accessing' }
GtLTimelineBar >> end [
	^ end
]

{ #category : 'accessing' }
GtLTimelineBar >> endIn: aTimeline [
	^ end ifNil: [ aTimeline end ]
]

{ #category : 'testing' }
GtLTimelineBar >> isLabelComputed [
	^ labelBlock isNil
]

{ #category : 'accessing' }
GtLTimelineBar >> kind [
	^ kind
]

{ #category : 'accessing' }
GtLTimelineBar >> kindName [
	^ kind name
]

{ #category : 'accessing' }
GtLTimelineBar >> label [
	^ label
		ifNil: [ label := labelBlock value.
			labelBlock := nil.
			label ]
]

{ #category : 'accessing' }
GtLTimelineBar >> object [
	^ object
]

{ #category : 'printing' }
GtLTimelineBar >> printOn: aStream [
	aStream
		nextPutAll: self label;
		nextPutAll: ' · ';
		nextPutAll: (end
				ifNil: [ 'still running' ]
				ifNotNil: [ (end - start) totalSeconds rounded printString , ' s' ])
]

{ #category : 'initialization' }
GtLTimelineBar >> setLabel: aString start: aStart end: anEndOrNil object: anObject kind: aKind [
	label := aString.
	start := aStart.
	end := anEndOrNil.
	object := anObject.
	kind := aKind
]

{ #category : 'initialization' }
GtLTimelineBar >> setLabelBlock: aBlock [
	labelBlock := aBlock
]

{ #category : 'accessing' }
GtLTimelineBar >> start [
	^ start
]
