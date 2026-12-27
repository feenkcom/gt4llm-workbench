"
I am the Timeline view of a work session: what happened in it over time, drawn on one time axis.

I draw a {{gtClass:GtLWorkSessionTimeline}}: its time span, a legend of the kinds of bars, the ticks of the axis, and one {{gtClass:GtLTimelineLaneElement}} per lane (per conversation: the conversation, each run, its turns, its tool calls, each sub-agent) in a list, so that many lanes stay fast. Built with {{gtMethod:GtLTimelineElement>>#workSession:}} (the work session's Timeline view) I follow the work session and build the timeline again only when what the lanes show changed: the runs and how they ended, the turns, the last turn's tool calls and whether the agent still works on it. Built with {{gtMethod:GtLTimelineElement>>#timeline:}} (the Timeline view of a timeline) I show that timeline only.
"
Class {
	#name : 'GtLTimelineElement',
	#superclass : 'BrVerticalPane',
	#traits : 'TGtLUpdatesOnAnnouncements',
	#classTraits : 'TGtLUpdatesOnAnnouncements classTrait',
	#instVars : [
		'workSession',
		'timeline',
		'list',
		'axis',
		'ticks',
		'shownSignature'
	],
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'initialization' }
GtLTimelineElement >> initialize [
	super initialize.
	self initializePendingUpdates.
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

{ #category : 'initialization' }
GtLTimelineElement >> newLegend [
	^ BrHorizontalFlow new
		hMatchParent;
		vFitContent;
		padding: (BlInsets left: GtLTimelineLaneElement labelWidth);
		addChildren: (GtLTimelineBarKind all
				collect: [ :aKind | 
					BrHorizontalPane new
						fitContent;
						alignCenterLeft;
						margin: (BlInsets right: 10);
						cellSpacing: 3;
						addChildren: {BlElement new
									size: 10 @ 10;
									background: aKind color.
								BrLabel new
									aptitude: (BrGlamorousLabelAptitude new
											fontSize: 10;
											foreground: Color gray);
									text: aKind name} ])
]

{ #category : 'instance creation' }
GtLTimelineElement >> newTick: aFractionAndText [
	^ BrLabel new
		aptitude: (BrGlamorousLabelAptitude new
				fontSize: 10;
				foreground: Color gray);
		text: '|' , aFractionAndText value;
		relocate: (aFractionAndText key * GtLTimelineLaneElement trackWidth) rounded @ 0;
		id: #timelineTick
]

{ #category : 'accessing' }
GtLTimelineElement >> signatureOf: aWorkSession [
	"What the lanes show: per conversation its runs and how they ended, its turns, and the last turn's time, its tool calls and whether the agent works on it (its bar lasts until now). Each conversation is read under its transcript's lock, as the monitor appends to it."

	| aWorkingTurn |
	aWorkingTurn := aWorkSession chat workingTurn.
	^ aWorkSession conversations asArray
		collect: [ :each | 
			each transcript
				critical: [ | theTurns |
					theTurns := aWorkSession turnsOf: each.
					{each runs size.
						(each runs collect: [ :aRun | aRun outcomeText ]) asArray.
						theTurns size.
						theTurns
							ifEmpty: [ nil ]
							ifNotEmpty: [ {theTurns last lastTime.
									theTurns last toolCalls size.
									theTurns last toolCalls count: [ :aCall | aCall hasResult ].
									theTurns last == aWorkingTurn} ]} ] ]
]

{ #category : 'accessing' }
GtLTimelineElement >> timeline [
	^ timeline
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

{ #category : 'updating' }
GtLTimelineElement >> updateFor: theAspects [
	"Builds the timeline again only when what it shows changed."

	| aSignature |
	aSignature := self signatureOf: workSession.
	aSignature = shownSignature ifTrue: [ ^ self ].
	shownSignature := aSignature.
	self timeline: (GtLWorkSessionTimeline of: workSession)
]

{ #category : 'accessing' }
GtLTimelineElement >> workSession: aWorkSession [
	workSession := aWorkSession.
	self follow: aWorkSession announcer on: GtLWorkSessionChanged.
	shownSignature := self signatureOf: aWorkSession.
	self timeline: (GtLWorkSessionTimeline of: aWorkSession)
]
