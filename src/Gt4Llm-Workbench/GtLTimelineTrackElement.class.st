"
I am the track of a timeline lane: I draw the lane's bars on the timeline's axis.

I draw the lane's spans ({{gtClass:GtLTimelineSpan}}) myself, without an element per bar, so a lane of thousands of tool calls stays cheap to build and to lay out. The pointer means the bars under it, in whole pixel columns ({{gtMethod:GtLTimelineTrackElement>>#barsAt:}}), not the span drawn there, since one span may draw many bars. Hovering shows their tooltip with GT's tooltip delays, and changes it at once when the pointer reaches other bars; a click opens their object, or the list of their objects. The lanes are built again while the agent works; a shown tooltip then follows what lies under the pointer. My Spans view lists what I draw where.
"
Class {
	#name : 'GtLTimelineTrackElement',
	#superclass : 'BlElement',
	#instVars : [
		'spans',
		'hoveredBars',
		'pointerPosition',
		'tooltip',
		'tooltipTask',
		'tooltipContent'
	],
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'accessing' }
GtLTimelineTrackElement class >> height [
	^ 18
]

{ #category : 'accessing' }
GtLTimelineTrackElement >> barsAt: aPoint [
	"The bars the pointer at aPoint means, in aPoint's pixel column: those whose time touches the column, of the topmost kind that has some; else, in the topmost span drawn there, the bar whose time lies nearest; else none."

	| aColumn theSpans |
	aColumn := aPoint x floor.
	theSpans := spans select: [ :each | each includesColumn: aColumn ].
	GtLTimelineBarKind all
		reverseDo: [ :aKind | 
			| theBars |
			theBars := (theSpans select: [ :each | each kind = aKind ])
					flatCollect: [ :each | each barsAtColumn: aColumn ].
			theBars ifNotEmpty: [ ^ theBars asArray ] ].
	^ theSpans
		ifEmpty: [ #() ]
		ifNotEmpty: [ {theSpans last barNearestToColumn: aColumn} ]
]

{ #category : 'accessing' }
GtLTimelineTrackElement >> boundsOf: aSpan [
	^ aSpan kind isThin
		ifTrue: [ aSpan left @ 5 corner: aSpan right @ (self class height - 5) ]
		ifFalse: [ aSpan left @ 1 corner: aSpan right @ (self class height - 1) ]
]

{ #category : 'accessing' }
GtLTimelineTrackElement >> centerOf: aSpan [
	^ (self boundsOf: aSpan) center
]

{ #category : 'event handling' }
GtLTimelineTrackElement >> doTooltip: aBlock after: aDuration [
	tooltipTask := BlDelayedTaskAction new
			delay: aDuration;
			action: [ tooltipTask := nil.
				aBlock value ];
			yourself.
	self enqueueTask: tooltipTask
]

{ #category : 'drawing' }
GtLTimelineTrackElement >> drawOnSpartaCanvas: aCanvas [
	super drawOnSpartaCanvas: aCanvas.
	spans
		do: [ :each | 
			aCanvas fill
				paint: each color;
				path: (aCanvas shape roundedRectangle: (self boundsOf: each) radii: #(2 2 2 2));
				draw ]
]

{ #category : 'gt-extensions' }
GtLTimelineTrackElement >> gtSpansFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Spans';
		priority: 5;
		question: 'What does this track draw where, of which kind, and how many bars of which time does each span draw?';
		items: [ spans ];
		column: 'Left'
			text: [ :each | each left rounded ]
			width: 45;
		column: 'Right'
			text: [ :each | each right rounded ]
			width: 45;
		column: 'Kind'
			text: [ :each | each kindName ]
			width: 110;
		column: 'Bars'
			text: [ :each | each bars size ]
			width: 40;
		column: 'Time' text: [ :each | GtLTimelineBar timeTextOf: each bars ];
		send: [ :each | each ]
]

{ #category : 'event handling' }
GtLTimelineTrackElement >> hover: theBars dueTo: anEventOrNil [
	"As GT's tooltips: the first one shows after GT's delay and leaving hides it after a short one. While one is shown, other bars show their tooltip at once (in the next frame: a hide and a show in one frame leave it hidden); the same things keep it, its text refreshed."

	| isSame |
	isSame := self pointsAtTheSameAs: theBars.
	hoveredBars := theBars.
	isSame ifTrue: [ ^ self refreshTooltip ].
	tooltipTask ifNotNil: [ :aTask | aTask stop ].
	theBars
		ifEmpty: [ ^ self
				doTooltip: [ tooltip hide ]
				after: BrPopoverMouseHoverEventHandler defaultHideDelay ].
	tooltip visible
		ifFalse: [ ^ self
				doTooltip: [ tooltip showDueTo: anEventOrNil ]
				after: BrPopoverMouseHoverEventHandler defaultShowDelay ].
	tooltip hide.
	self doTooltip: [ tooltip showDueTo: anEventOrNil ] after: 0 seconds
]

{ #category : 'initialization' }
GtLTimelineTrackElement >> initialize [
	super initialize.
	spans := #().
	hoveredBars := #().
	self
		size: GtLTimelineLaneElement trackWidth @ self class height;
		background: (Color gray alpha: 0.05);
		id: #laneTrack.
	tooltip := BrGlamorousWithExplicitTooltipAptitude new
			content: [ self newTooltip ];
			withoutMouseEventHandler;
			withClickPositionRelocator.
	self addAptitude: tooltip.
	self
		when: BlMouseMoveEvent
			do: [ :anEvent | 
				pointerPosition := anEvent localPosition.
				self hover: (self barsAt: pointerPosition) dueTo: anEvent ];
		when: BlMouseLeaveEvent
			do: [ :anEvent | 
				pointerPosition := nil.
				self hover: #() dueTo: anEvent ];
		when: BlClickEvent do: [ :anEvent | self onClick: anEvent ]
]

{ #category : 'building' }
GtLTimelineTrackElement >> newTooltip [
	^ tooltipContent := BrVerticalPane new
			fitContent;
			padding: (BlInsets all: 5);
			id: #timelineTooltip;
			addChildren: self newTooltipLabels
]

{ #category : 'building' }
GtLTimelineTrackElement >> newTooltipLabels [
	"One label per line: a label shows one line."

	hoveredBars ifEmpty: [ ^ #() ].
	^ (GtLTimelineBar tooltipTextOf: hoveredBars) lines
		collect: [ :each | 
			BrLabel new
				aptitude: BrGlamorousLabelAptitude new;
				text: each ]
]

{ #category : 'event handling' }
GtLTimelineTrackElement >> onClick: anEvent [
	(self barsAt: anEvent localPosition)
		ifNotEmpty: [ :theBars | 
			anEvent consumed: true.
			self phlow spawnObject: (GtLTimelineBar objectOf: theBars) ]
]

{ #category : 'accessing' }
GtLTimelineTrackElement >> pendingTooltipDelay [
	"The delay of the tooltip's show or hide that waits, nil when none waits."

	^ tooltipTask ifNotNil: [ :aTask | aTask delay ]
]

{ #category : 'testing' }
GtLTimelineTrackElement >> pointsAtTheSameAs: theBars [
	"The lanes are built again while the agent works: what lies under the pointer is then new bars of the same objects."

	^ (theBars collect: [ :each | each object ]) asArray
		= (hoveredBars collect: [ :each | each object ]) asArray
]

{ #category : 'building' }
GtLTimelineTrackElement >> refreshTooltip [
	tooltipContent
		ifNotNil: [ :anElement | 
			anElement
				removeChildren;
				addChildren: self newTooltipLabels ]
]

{ #category : 'accessing' }
GtLTimelineTrackElement >> spanAt: aPoint [
	"The topmost span drawn on aPoint's pixel column."

	| aColumn |
	aColumn := aPoint x floor.
	spans reverseDo: [ :each | (each includesColumn: aColumn) ifTrue: [ ^ each ] ].
	^ nil
]

{ #category : 'accessing' }
GtLTimelineTrackElement >> spans [
	^ spans
]

{ #category : 'accessing' }
GtLTimelineTrackElement >> spans: theSpans [
	"Built again while the agent works: the tooltip follows what now lies under the pointer."

	spans := theSpans.
	self invalidate.
	self
		hover: (pointerPosition ifNil: [ #() ] ifNotNil: [ :aPoint | self barsAt: aPoint ])
		dueTo: nil
]
