"
I wait in real time until a condition holds or a timeout passes, polling; a cancel check can interrupt me.
"
Class {
	#name : 'GtLWaiter',
	#superclass : 'Object',
	#instVars : [
		'pollInterval'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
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
