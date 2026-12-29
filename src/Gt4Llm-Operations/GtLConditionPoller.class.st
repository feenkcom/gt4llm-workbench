"
I wait in real time until a condition holds or a timeout passes, polling every 200 ms unless set.

{{gtMethod:GtLConditionPoller>>#waitUntil:timeout:cancelIf:}} answers whether the condition held, and signals {{gtClass:GtLOperationCancelled}} when the cancel block says so. It is the one way operations wait: a step's wait and the wait for the ends of operations ({{gtMethod:GtLOperationEnvironment>>#waitForTheEndsOf:within:}}, which polls whether each end is settled) go through the poller of their environment, so examples can give one that does not sleep.
"
Class {
	#name : 'GtLConditionPoller',
	#superclass : 'Object',
	#instVars : [
		'pollInterval'
	],
	#category : 'Gt4Llm-Operations-Running',
	#package : 'Gt4Llm-Operations',
	#tag : 'Running'
}

{ #category : 'accessing' }
GtLConditionPoller >> pollInterval [
	^ pollInterval ifNil: [ 200 milliSeconds ]
]

{ #category : 'examples' }
GtLConditionPoller >> pollInterval: aDuration [
	pollInterval := aDuration
]

{ #category : 'printing' }
GtLConditionPoller >> printOn: aStream [
	aStream nextPutAll: 'condition poller'.
	pollInterval
		ifNotNil: [ aStream
				nextPutAll: ', every ';
				nextPutAll: pollInterval humanReadablePrintString ]
]

{ #category : 'waiting' }
GtLConditionPoller >> waitUntil: aConditionBlock timeout: aDuration [
	^ self
		waitUntil: aConditionBlock
		timeout: aDuration
		cancelIf: [ false ]
]

{ #category : 'waiting' }
GtLConditionPoller >> waitUntil: aConditionBlock timeout: aDuration cancelIf: aCancelBlock [
	| aDeadline |
	aDeadline := DateAndTime now + aDuration.
	[ aConditionBlock value ifTrue: [ ^ true ].
	aCancelBlock value ifTrue: [ GtLOperationCancelled signal: 'cancelled' ].
	DateAndTime now < aDeadline ] whileTrue: [ self pollInterval wait ].
	^ aConditionBlock value
]
