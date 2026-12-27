"
I am one lane of a timeline ({{gtClass:GtLTimelineElement}}).

I show its label, indented by its depth, and its track ({{gtClass:GtLTimelineTrackElement}}), which draws the lane's bars on the timeline's axis.

A click on my label opens what the lane stands for (a conversation, a run, its turns or tool calls, a sub-agent call); hovering and clicking the track tell and open the bars under the pointer. My class side gives the widths of the label and of the track that the axis of {{gtClass:GtLTimelineElement}} lines up with.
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
	track := GtLTimelineTrackElement new.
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
	track spans: (aTimeline spansOf: aLane width: self class trackWidth)
]

{ #category : 'accessing' }
GtLTimelineLaneElement >> track [
	^ track
]
