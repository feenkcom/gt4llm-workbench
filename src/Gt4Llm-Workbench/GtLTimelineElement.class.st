"
I draw a GtLWorkSessionTimeline: a time axis on top and one GtLTimelineLaneElement per lane in a list, so many lanes stay fast. I rebuild the timeline when the work session changes.
"
Class {
	#name : 'GtLTimelineElement',
	#superclass : 'BrVerticalPane',
	#instVars : [
		'workSession',
		'timeline',
		'list',
		'axis',
		'ticks'
	],
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'initialization' }
GtLTimelineElement >> initialize [
	super initialize.
	self
		matchParent;
		padding: (BlInsets all: 8);
		cellSpacing: 6.
	axis := BrLabel new
			aptitude: (BrGlamorousLabelAptitude new foreground: Color gray);
			id: #timelineAxis.
	ticks := BlElement new
			size: GtLTimelineLaneElement trackWidth @ 16;
			margin: (BlInsets left: GtLTimelineLaneElement labelWidth);
			id: #timelineTicks.
	list := BrSimpleList new
			matchParent;
			itemStencil: [ GtLTimelineLaneElement new ];
			itemDataBinder: [ :anElement :aLane | anElement lane: aLane timeline: timeline ].
	self
		addChildren: {axis.
				self newLegend.
				ticks.
				list}
]

{ #category : 'accessing' }
GtLTimelineElement >> laneElements [
	^ (list query // GtLTimelineLaneElement) all
]

{ #category : 'initialization' }
GtLTimelineElement >> newLegend [
	^ BrHorizontalPane new
		hMatchParent;
		vFitContent;
		cellSpacing: 10;
		padding: (BlInsets left: GtLTimelineLaneElement labelWidth);
		addChildren: (GtLTimelineBar kindNames associations
				collect: [ :aKindAndName | 
					BrHorizontalPane new
						fitContent;
						alignCenterLeft;
						cellSpacing: 3;
						addChildren: {BlElement new
									size: 10 @ 10;
									background: (GtLTimelineBar
											label: ''
											start: nil
											end: nil
											object: nil
											kind: aKindAndName key) color.
								BrLabel new
									aptitude: (BrGlamorousLabelAptitude new
											fontSize: 10;
											foreground: Color gray);
									text: aKindAndName value} ])
]

{ #category : 'instance creation' }
GtLTimelineElement >> newTick: aFractionAndText [
	^ BrLabel new
		aptitude: (BrGlamorousLabelAptitude new
				fontSize: 10;
				foreground: Color gray);
		text: '│' , aFractionAndText value;
		relocate: (aFractionAndText key * GtLTimelineLaneElement trackWidth) rounded @ 0;
		id: #timelineTick
]

{ #category : 'updating' }
GtLTimelineElement >> onWorkSessionChanged: anAnnouncement [
	BlTaskAction
		enqueueElement: self
		action: [ self timeline: (GtLWorkSessionTimeline of: workSession) ]
]

{ #category : 'accessing' }
GtLTimelineElement >> timeline: aTimeline [
	timeline := aTimeline.
	axis text: aTimeline spanText.
	ticks removeChildren.
	ticks addChildren: (aTimeline ticks collect: [ :each | self newTick: each ]).
	list
		items: (aTimeline isEmpty ifTrue: [ #() ] ifFalse: [ aTimeline lanes asArray ])
]

{ #category : 'accessing' }
GtLTimelineElement >> workSession: aWorkSession [
	workSession ifNotNil: [ workSession announcer unsubscribe: self ].
	workSession := aWorkSession.
	aWorkSession announcer weak
		when: GtLWorkSessionChanged
		send: #onWorkSessionChanged:
		to: self.
	self timeline: (GtLWorkSessionTimeline of: aWorkSession)
]
