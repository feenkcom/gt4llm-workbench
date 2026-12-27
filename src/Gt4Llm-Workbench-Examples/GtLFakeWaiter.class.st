"
I am a waiter for examples that polls a condition a few times without waiting, so a timeout in an example takes no time.

I stand for the real {{gtClass:GtLWaiter}}, which waits in real time. My {{gtMethod:GtLFakeWaiter>>#waitUntil:timeout:cancelIf:}} checks the condition up to five times, moving the fake clock ({{gtClass:GtLFakeClock}}) by a fifth of the timeout after each failed check, and once more at the end, so a condition that never holds ends as a timeout at once, with the clock where a real timeout would leave it; a cancel condition that holds signals {{gtClass:GtLOperationCancelled}}. {{gtMethod:GtLFakeWaiter>>#polls}} counts the failed checks.

I am the waiter of the examples' fake environment ({{gtMethod:GtLWorkbenchExamples>>#fakeEnvironmentWithHome:host:}}), so most workbench examples wait through me. {{gtClass:GtLInterleavingWaiter}} and {{gtClass:GtLPausingWaiter}} subclass me.
"
Class {
	#name : 'GtLFakeWaiter',
	#superclass : 'GtLWaiter',
	#instVars : [
		'clock',
		'maxPolls',
		'polls'
	],
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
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
