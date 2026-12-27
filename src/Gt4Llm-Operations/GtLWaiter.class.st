"
I wait in real time until a condition holds or a timeout passes, polling every 200 ms unless set.

{{gtMethod:GtLWaiter>>#waitUntil:timeout:cancelIf:}} answers whether the condition held, and signals {{gtClass:GtLOperationCancelled}} when the cancel block says so. Steps wait through their environment's waiter, so examples can give one that does not sleep.
"
Class {
	#name : 'GtLWaiter',
	#superclass : 'Object',
	#instVars : [
		'pollInterval'
	],
	#category : 'Gt4Llm-Operations-Running',
	#package : 'Gt4Llm-Operations',
	#tag : 'Running'
}

{ #category : 'accessing' }
GtLWaiter >> pollInterval [
	^ pollInterval ifNil: [ 200 milliSeconds ]
]

{ #category : 'accessing' }
GtLWaiter >> pollInterval: aDuration [
	pollInterval := aDuration
]

{ #category : 'waiting' }
GtLWaiter >> waitUntil: aConditionBlock timeout: aDuration [
	^ self
		waitUntil: aConditionBlock
		timeout: aDuration
		cancelIf: [ false ]
]

{ #category : 'waiting' }
GtLWaiter >> waitUntil: aConditionBlock timeout: aDuration cancelIf: aCancelBlock [
	| aDeadline |
	aDeadline := DateAndTime now + aDuration.
	[ aConditionBlock value ifTrue: [ ^ true ].
	aCancelBlock value ifTrue: [ GtLOperationCancelled signal: 'cancelled' ].
	DateAndTime now < aDeadline ] whileTrue: [ self pollInterval wait ].
	^ aConditionBlock value
]
