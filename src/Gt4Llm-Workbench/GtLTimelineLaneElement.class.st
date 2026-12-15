"
I draw one lane of a timeline: its indented label and its bars placed on the timeline's axis. Hovering a bar shows its label; a click opens its object.
"
Class {
	#name : 'GtLTimelineLaneElement',
	#superclass : 'BrHorizontalPane',
	#instVars : [
		'lane',
		'label',
		'track'
	],
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'accessing' }
GtLTimelineLaneElement class >> labelWidth [
	^ 230
]

{ #category : 'accessing' }
GtLTimelineLaneElement class >> trackWidth [
	^ 520
]

{ #category : 'accessing' }
GtLTimelineLaneElement >> barElements [
	^ track children asArray
]

{ #category : 'initialization' }
GtLTimelineLaneElement >> initialize [
	super initialize.
	self
		hMatchParent;
		vFitContent;
		alignCenterLeft;
		padding: (BlInsets top: 1 bottom: 1).
	label := BrLabel new
			aptitude: (BrGlamorousLabelAptitude new fontSize: 11);
			hExact: self class labelWidth;
			id: #laneLabel.
	label when: BlClickEvent do: [ :anEvent | self phlow spawnObject: lane object ].
	track := BlElement new
			size: self class trackWidth @ 18;
			background: (Color gray alpha: 0.05);
			id: #laneTrack.
	self
		addChildren: {label.
				track}
]

{ #category : 'accessing' }
GtLTimelineLaneElement >> lane [
	^ lane
]

{ #category : 'accessing' }
GtLTimelineLaneElement >> lane: aLane timeline: aTimeline [
	| aText |
	lane := aLane.
	aText := (aLane label truncateWithElipsisTo: 40) asRopedText.
	aLane depth = 0 ifTrue: [ aText bold ].
	label
		text: aText;
		padding: (BlInsets left: aLane depth * 12).
	track removeChildren.
	aLane bars do: [ :each | track addChild: (self newBarFor: each in: aTimeline) ]
]

{ #category : 'building' }
GtLTimelineLaneElement >> newBarFor: aBar in: aTimeline [
	"Tool calls are thin bars drawn over their turn's bar."

	| aLeft aRight isThin |
	aLeft := (aTimeline fractionOf: aBar start) * self class trackWidth.
	aRight := (aTimeline fractionOf: (aBar endIn: aTimeline))
			* self class trackWidth.
	isThin := #(#tool #failedTool) includes: aBar kind.
	^ BlElement new
		size: (aRight - aLeft max: 3) @ (isThin ifTrue: [ 8 ] ifFalse: [ 16 ]);
		relocate: aLeft @ (isThin ifTrue: [ 5 ] ifFalse: [ 1 ]);
		background: aBar color;
		geometry: (BlRoundedRectangleGeometry cornerRadius: 2);
		addAptitude: (BrGlamorousWithExplicitTooltipAptitude new text: aBar printString);
		when: BlClickEvent
			do: [ :anEvent | 
				anEvent consumed: true.
				anEvent currentTarget phlow spawnObject: aBar object ];
		yourself
]
