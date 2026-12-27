"
I am an operation observer that records every event I am told, and that can be made to fail.

An example reads my {{gtMethod:GtLRecordingObserver>>#events}}; after {{gtMethod:GtLRecordingObserver>>#beFailing}} I signal an error for each event, to show that a failing observer changes nothing in the operation. The examples of Gt4Llm-Operations-Images use me.
"
Class {
	#name : 'GtLRecordingObserver',
	#superclass : 'GtLOperationObserver',
	#instVars : [
		'events',
		'failing'
	],
	#category : 'Gt4Llm-Operations-Examples-Support',
	#package : 'Gt4Llm-Operations-Examples',
	#tag : 'Support'
}

{ #category : 'accessing' }
GtLRecordingObserver >> beFailing [
	failing := true
]

{ #category : 'accessing' }
GtLRecordingObserver >> events [
	^ events ifNil: [ events := OrderedCollection new ]
]

{ #category : 'observing' }
GtLRecordingObserver >> operation: anOperation appended: anEvent [
	failing = true ifTrue: [ ^ self error: 'the recorder fails' ].
	self events add: anEvent
]
