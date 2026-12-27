"
I am one event of an operation, as one line of its journal holds it.

The events are those of {{gtMethod:GtLJournal class>>#knownEvents}}: started, refused, stepChecked, compensationRecorded, stepStarted, progress, stepEnded, committed, cancelRequested, compensationStarted, compensated and ended. I keep the operation's id, my sequence number, my time, my step and my data. An operation's state, each step's state, its pending undo and its outcome are computed from its events, so a live operation and one read back from the journal show the same.
"
Class {
	#name : 'GtLOperationEvent',
	#superclass : 'Object',
	#instVars : [
		'operationId',
		'sequence',
		'name',
		'time',
		'step',
		'data'
	],
	#category : 'Gt4Llm-Operations-Running',
	#package : 'Gt4Llm-Operations',
	#tag : 'Running'
}

{ #category : 'instance creation' }
GtLOperationEvent class >> fromDictionary: aDictionary [
	^ self new
		operationId: (aDictionary at: 'operation')
		sequence: (aDictionary at: 'seq')
		name: (aDictionary at: 'event') asSymbol
		time: (DateAndTime fromString: (aDictionary at: 'time'))
		step: (aDictionary at: 'step')
		data: (aDictionary at: 'data' ifAbsent: [ Dictionary new ])
]

{ #category : 'converting' }
GtLOperationEvent >> asDictionary [
	^ OrderedDictionary new
		at: 'operation' put: operationId;
		at: 'seq' put: sequence;
		at: 'event' put: name asString;
		at: 'time' put: time asString;
		at: 'step' put: step;
		at: 'data' put: data;
		yourself
]

{ #category : 'accessing' }
GtLOperationEvent >> data [
	^ data
]

{ #category : 'gt-extensions' }
GtLOperationEvent >> gtEventFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Event';
		priority: 10;
		question: 'Which fact of which operation does this event append, when, and with which data?';
		items: [ {'Operation' -> operationId.
				'#' -> sequence.
				'Event' -> name.
				'Step' -> step.
				'Time' -> time} , (data associations collect: [ :each | ('data ' , each key) -> each value ]) ];
		column: 'Property' text: [ :each | each key ] width: 120;
		column: 'Value' text: [ :each | GtLOperation displayTextOf: each value ]
]

{ #category : 'testing' }
GtLOperationEvent >> isEnd [
	^ #(#ended #refused) includes: name
]

{ #category : 'accessing' }
GtLOperationEvent >> name [
	^ name
]

{ #category : 'accessing' }
GtLOperationEvent >> operationId [
	^ operationId
]

{ #category : 'initialization' }
GtLOperationEvent >> operationId: anId sequence: anInteger name: aSymbol time: aTime step: anIndex data: aDictionary [
	operationId := anId.
	sequence := anInteger.
	name := aSymbol.
	time := aTime.
	step := anIndex.
	data := aDictionary
]

{ #category : 'printing' }
GtLOperationEvent >> printOn: aStream [
	aStream print: sequence; space; nextPutAll: name.
	step ifNotNil: [ aStream nextPutAll: ' step '; print: step ]
]

{ #category : 'accessing' }
GtLOperationEvent >> sequence [
	^ sequence
]

{ #category : 'accessing' }
GtLOperationEvent >> step [
	^ step
]

{ #category : 'accessing' }
GtLOperationEvent >> time [
	^ time
]
