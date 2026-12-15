"
I poll a condition a fixed number of times without waiting, advancing the fake clock, so timeouts in examples take no time.
"
Class {
	#name : 'GtLFakeWaiter',
	#superclass : 'GtLWaiter',
	#instVars : [
		'clock',
		'maxPolls',
		'polls'
	],
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
}

{ #category : 'instance creation' }
GtLFakeWaiter class >> clock: aFakeClock [
	^ self new setClock: aFakeClock
]

{ #category : 'accessing' }
GtLFakeWaiter >> polls [
	^ polls
]

{ #category : 'initialization' }
GtLFakeWaiter >> setClock: aFakeClock [
	clock := aFakeClock.
	maxPolls := 5.
	polls := 0
]

{ #category : 'waiting' }
GtLFakeWaiter >> waitUntil: aConditionBlock timeout: aDuration cancelIf: aCancelBlock [
	maxPolls
		timesRepeat: [ aConditionBlock value ifTrue: [ ^ true ].
			aCancelBlock value ifTrue: [ GtLOperationCancelled signal: 'cancelled' ].
			polls := polls + 1.
			clock advance: aDuration / maxPolls ].
	^ aConditionBlock value
]
