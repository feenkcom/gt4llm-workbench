"
I am a poller for examples that polls a condition a few times without waiting, so a timeout in an example takes no time.

I stand for the real {{gtClass:GtLConditionPoller}}, which waits in real time. My {{gtMethod:GtLFakeConditionPoller>>#waitUntil:timeout:cancelIf:}} checks the condition up to five times, moving the fake clock ({{gtClass:GtLFakeClock}}) by a fifth of the timeout after each failed check, and once more at the end, so a condition that never holds ends as a timeout at once, with the clock where a real timeout would leave it; a cancel condition that holds signals {{gtClass:GtLOperationCancelled}}. A wait for the ends of operations is the same wait, on whether they are all settled. {{gtMethod:GtLFakeConditionPoller>>#polls}} counts the failed checks.

I am the poller of the examples' fake environment ({{gtMethod:GtLWorkbenchExamples>>#fakeEnvironmentWithHome:host:}}), so most workbench examples wait through me. {{gtClass:GtLInterleavingConditionPoller}} and {{gtClass:GtLPausingConditionPoller}} subclass me.
"
Class {
	#name : 'GtLFakeConditionPoller',
	#superclass : 'GtLConditionPoller',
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
GtLFakeConditionPoller class >> clock: aFakeClock [
	^ self new setClock: aFakeClock
]

{ #category : 'accessing' }
GtLFakeConditionPoller >> polls [
	^ polls
]

{ #category : 'initialization' }
GtLFakeConditionPoller >> setClock: aFakeClock [
	clock := aFakeClock.
	maxPolls := 5.
	polls := 0
]

{ #category : 'waiting' }
GtLFakeConditionPoller >> waitUntil: aConditionBlock timeout: aDuration cancelIf: aCancelBlock [
	maxPolls
		timesRepeat: [ aConditionBlock value ifTrue: [ ^ true ].
			aCancelBlock value ifTrue: [ GtLOperationCancelled signal: 'cancelled' ].
			polls := polls + 1.
			clock advance: aDuration / maxPolls ].
	^ aConditionBlock value
]
