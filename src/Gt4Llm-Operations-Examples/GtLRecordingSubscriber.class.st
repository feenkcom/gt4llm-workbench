"
I am a subscriber of an operation environment that records every event I am told, and that can be made to fail.

An example reads my {{gtMethod:GtLRecordingSubscriber>>#events}}. After {{gtMethod:GtLRecordingSubscriber>>#beFailing}} I signal an error for each event, to show that a failing subscriber changes nothing in the operation. {{gtClass:GtLInstallReleaseExamples}} uses me.
"
Class {
	#name : 'GtLRecordingSubscriber',
	#superclass : 'Object',
	#instVars : [
		'events',
		'failing'
	],
	#category : 'Gt4Llm-Operations-Examples-Support',
	#package : 'Gt4Llm-Operations-Examples',
	#tag : 'Support'
}

{ #category : 'accessing' }
GtLRecordingSubscriber >> beFailing [
	failing := true
]

{ #category : 'accessing' }
GtLRecordingSubscriber >> events [
	^ events ifNil: [ events := OrderedCollection new ]
]

{ #category : 'observing' }
GtLRecordingSubscriber >> operation: anOperation appended: anEvent [
	failing = true ifTrue: [ ^ self error: 'the recorder fails' ].
	self events add: anEvent
]

{ #category : 'subscribing' }
GtLRecordingSubscriber >> value: anOperationEventAppended [
	self
		operation: anOperationEventAppended operation
		appended: anOperationEventAppended event
]
