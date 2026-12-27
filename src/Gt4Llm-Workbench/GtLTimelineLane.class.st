"
I am one row of a work session timeline: a label, an indentation depth, and the bars drawn in me.

The depth is 0 for a conversation, 1 for its runs, its turns and its tool calls, and 2 for a sub-agent. My object is what the row stands for: a conversation, a run, the turns or the tool calls of a conversation, or a sub-agent call. A bar without a start is not added, because the transcript did not say when it began.
"
Class {
	#name : 'GtLTimelineLane',
	#superclass : 'Object',
	#instVars : [
		'label',
		'depth',
		'bars',
		'object'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'instance creation' }
GtLTimelineLane class >> label: aString depth: anInteger object: anObject [
	^ self new
		setLabel: aString
		depth: anInteger
		object: anObject
]

{ #category : 'adding' }
GtLTimelineLane >> addBar: aBar [
	"A bar without a start is not drawn: the transcript did not say when it began."

	aBar start ifNotNil: [ bars add: aBar ].
	^ aBar
]

{ #category : 'accessing' }
GtLTimelineLane >> bars [
	^ bars
]

{ #category : 'accessing' }
GtLTimelineLane >> depth [
	^ depth
]

{ #category : 'gt-extensions' }
GtLTimelineLane >> gtBarsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Bars';
		priority: 10;
		question: 'Which spans of time does this row draw, and what does each stand for?';
		items: [ bars ];
		column: 'Bar' text: [ :each | each label ];
		column: 'Start'
			text: [ :each | each start asLocal asTime print24 ]
			width: 70;
		column: 'Length'
			text: [ :each | 
				each end
					ifNil: [ 'running' ]
					ifNotNil: [ :anEnd | (anEnd - each start) totalSeconds rounded printString , ' s' ] ]
			width: 70;
		send: [ :each | each object ]
]

{ #category : 'accessing' }
GtLTimelineLane >> label [
	^ label
]

{ #category : 'accessing' }
GtLTimelineLane >> object [
	^ object
]

{ #category : 'printing' }
GtLTimelineLane >> printOn: aStream [
	aStream
		nextPutAll: label;
		nextPutAll: ' (';
		print: bars size;
		nextPutAll: ' bars)'
]

{ #category : 'initialization' }
GtLTimelineLane >> setLabel: aString depth: anInteger object: anObject [
	label := aString.
	depth := anInteger.
	object := anObject.
	bars := OrderedCollection new
]
