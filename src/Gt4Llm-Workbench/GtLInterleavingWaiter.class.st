"
I am a fake waiter that runs an action at my first wait, in the waiting process, as another process would while that wait goes on: an example sees what a user can do in the middle of a long wait, such as the quit policy's Stop all, without a fork. Every wait then polls the fake clock as my superclass does.
"
Class {
	#name : 'GtLInterleavingWaiter',
	#superclass : 'GtLFakeWaiter',
	#instVars : [
		'firstWaitAction'
	],
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
}

{ #category : 'instance creation' }
GtLInterleavingWaiter class >> clock: aFakeClock atFirstWait: aBlock [
	^ (self clock: aFakeClock)
		setFirstWaitAction: aBlock;
		yourself
]

{ #category : 'initialization' }
GtLInterleavingWaiter >> setFirstWaitAction: aBlock [
	firstWaitAction := aBlock
]

{ #category : 'waiting' }
GtLInterleavingWaiter >> waitUntil: aConditionBlock timeout: aDuration cancelIf: aCancelBlock [
	firstWaitAction
		ifNotNil: [ :anAction | 
			firstWaitAction := nil.
			anAction value ].
	^ super
		waitUntil: aConditionBlock
		timeout: aDuration
		cancelIf: aCancelBlock
]
