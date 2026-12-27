"
I am what one timeline row draws at one place of its track: a range of pixels of one kind, and the bars it stands for.

{{gtMethod:GtLWorkSessionTimeline>>#spansOf:width:}} makes me. Each bar is drawn at least three pixels wide, and bars of one kind that overlap or touch on the track become one span. So a row has at most one span of a kind per three pixels, however many bars it has. For each bar I keep, in whole pixel columns, where it is drawn ({{gtMethod:GtLTimelineSpan>>#drawnColumns}}) and which columns its time touches ({{gtMethod:GtLTimelineSpan>>#realColumns}}). The track ({{gtClass:GtLTimelineTrackElement}}) asks me which bars the pointer means in a column ({{gtMethod:GtLTimelineSpan>>#barsAtColumn:}}).
"
Class {
	#name : 'GtLTimelineSpan',
	#superclass : 'Object',
	#instVars : [
		'kind',
		'left',
		'right',
		'bars',
		'drawnColumns',
		'realColumns'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'instance creation' }
GtLTimelineSpan class >> bar: aBar left: aLeft right: aRight timeRight: aTimeRight [
	^ self new
		setKind: aBar kind;
		add: aBar
			left: aLeft
			right: aRight
			timeRight: aTimeRight;
		yourself
]

{ #category : 'instance creation' }
GtLTimelineSpan class >> kind: aKind [
	^ self new
		setKind: aKind;
		yourself
]

{ #category : 'accessing' }
GtLTimelineSpan class >> minimumWidth [
	^ 3
]

{ #category : 'adding' }
GtLTimelineSpan >> add: aBar left: aLeft right: aRight timeRight: aTimeRight [
	"aBar starts on me (or is my first bar). It is drawn from aLeft to aRight, at least my minimum width; its time ends at aTimeRight. In whole pixel columns, both start at aLeft's column: the drawn ones reach aRight, the real ones aTimeRight, at least one column."

	| aColumn |
	aColumn := aLeft floor.
	bars isEmpty
		ifTrue: [ left := aLeft.
			right := aRight ]
		ifFalse: [ right := right max: aRight ].
	bars add: aBar.
	drawnColumns add: (aColumn to: (aRight ceiling - 1 max: aColumn)).
	realColumns add: (aColumn to: (aTimeRight ceiling - 1 max: aColumn))
]

{ #category : 'accessing' }
GtLTimelineSpan >> barNearestToColumn: anInteger [
	"The bar whose time lies nearest to the pixel column anInteger; of two as near, the later, which is drawn over the other."

	| aBar aDistance |
	bars
		withIndexDo: [ :each :anIndex | 
			| theColumns eachDistance |
			theColumns := realColumns at: anIndex.
			eachDistance := (theColumns first - anInteger
					max: anInteger - theColumns last) max: 0.
			(aDistance isNil or: [ eachDistance <= aDistance ])
				ifTrue: [ aBar := each.
					aDistance := eachDistance ] ].
	^ aBar
]

{ #category : 'accessing' }
GtLTimelineSpan >> bars [
	^ bars
]

{ #category : 'accessing' }
GtLTimelineSpan >> barsAtColumn: anInteger [
	"My bars whose time touches the pixel column anInteger."

	^ (1 to: bars size)
		select: [ :each | (realColumns at: each) includes: anInteger ]
		thenCollect: [ :each | bars at: each ]
]

{ #category : 'accessing' }
GtLTimelineSpan >> color [
	^ kind color
]

{ #category : 'printing' }
GtLTimelineSpan >> columnsText: anInterval [
	anInterval size = 1 ifTrue: [ ^ anInterval first printString ].
	^ anInterval first printString , '–' , anInterval last printString
]

{ #category : 'accessing' }
GtLTimelineSpan >> drawnColumns [
	"The pixel columns each of my bars is drawn on, in the order of my bars."

	^ drawnColumns
]

{ #category : 'gt-extensions' }
GtLTimelineSpan >> gtBarsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Bars';
		priority: 10;
		question: 'Which bars does this span draw, on which pixel columns, and on which columns does the pointer mean each?';
		items: [ (1 to: bars size) asArray ];
		column: 'Bar' text: [ :each | (bars at: each) label ];
		column: 'Start'
			text: [ :each | (bars at: each) start asLocal asTime print24 ]
			width: 70;
		column: 'Drawn'
			text: [ :each | self columnsText: (drawnColumns at: each) ]
			width: 70;
		column: 'Real'
			text: [ :each | self columnsText: (realColumns at: each) ]
			width: 70;
		send: [ :each | (bars at: each) object ]
]

{ #category : 'testing' }
GtLTimelineSpan >> includesColumn: anInteger [
	^ anInteger between: left floor and: (right ceiling - 1 max: left floor)
]

{ #category : 'accessing' }
GtLTimelineSpan >> kind [
	^ kind
]

{ #category : 'accessing' }
GtLTimelineSpan >> kindName [
	^ kind name
]

{ #category : 'accessing' }
GtLTimelineSpan >> left [
	^ left
]

{ #category : 'printing' }
GtLTimelineSpan >> printOn: aStream [
	aStream
		nextPutAll: self kindName;
		nextPutAll: ' at ';
		print: left rounded;
		nextPutAll: '–';
		print: right rounded;
		nextPutAll: ' px'.
	bars size > 1
		ifTrue: [ aStream
				nextPutAll: ' (';
				print: bars size;
				nextPutAll: ' bars)' ]
]

{ #category : 'accessing' }
GtLTimelineSpan >> realColumns [
	"The pixel columns each of my bars' time touches, in the order of my bars: the pointer means a bar there."

	^ realColumns
]

{ #category : 'accessing' }
GtLTimelineSpan >> right [
	^ right
]

{ #category : 'initialization' }
GtLTimelineSpan >> setKind: aKind [
	kind := aKind.
	bars := OrderedCollection new.
	drawnColumns := OrderedCollection new.
	realColumns := OrderedCollection new
]
