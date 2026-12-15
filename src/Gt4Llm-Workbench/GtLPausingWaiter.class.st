"
I am a fake waiter whose first wait pauses until the example releases it, like an operation that sits in its ready wait while another process runs. Every later wait polls the fake clock as my superclass does.
"
Class {
	#name : 'GtLPausingWaiter',
	#superclass : 'GtLFakeWaiter',
	#instVars : [
		'entered',
		'release',
		'calls'
	],
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
}

{ #category : 'accessing' }
GtLPausingWaiter >> entered [
	^ entered
]

{ #category : 'actions' }
GtLPausingWaiter >> release [
	release signal
]

{ #category : 'initialization' }
GtLPausingWaiter >> setClock: aFakeClock [
	super setClock: aFakeClock.
	entered := Semaphore new.
	release := Semaphore new.
	calls := 0
]

{ #category : 'waiting' }
GtLPausingWaiter >> waitUntil: aConditionBlock timeout: aDuration cancelIf: aCancelBlock [
	calls := calls + 1.
	calls = 1
		ifTrue: [ entered signal.
			release waitTimeoutMilliseconds: 2000 ].
	^ super
		waitUntil: aConditionBlock
		timeout: aDuration
		cancelIf: aCancelBlock
]
