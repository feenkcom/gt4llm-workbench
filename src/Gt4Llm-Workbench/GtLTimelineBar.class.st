"
I am one bar of a timeline row: a span of time, a label, a kind, and the object a click opens.

My kind ({{gtClass:GtLTimelineBarKind}}) chooses my colour and how I am drawn. A bar without an end is still running and lasts until the timeline's end. Some labels cost time to compute, such as a turn's prompt preview or a tool call's. Such a label is computed when it is first asked for (by a tooltip or a Bars view), not when the timeline is built ({{gtMethod:GtLTimelineBar class>>#labelComputedBy:start:end:object:kind:}}). My class side says what a tooltip shows and what a click opens when several bars are under the pointer ({{gtMethod:GtLTimelineBar class>>#tooltipTextOf:}}, {{gtMethod:GtLTimelineBar class>>#objectOf:}}).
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
