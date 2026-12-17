"
I draw one lane of a timeline: its indented label and its track (GtLTimelineTrackElement), which draws the lane's bars as spans on the timeline's axis. Hovering the track shows the tooltip of the bars under the pointer; a click opens them. A click on the label opens what the lane stands for.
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
