"
I am a fake poller whose first wait pauses until the example releases it, like an operation that sits in a wait while another process runs.

At my first wait I signal {{gtMethod:GtLPausingConditionPoller>>#entered}} and wait for {{gtMethod:GtLPausingConditionPoller>>#release}}, for at most two seconds; my later waits poll as {{gtClass:GtLFakeConditionPoller}} does. The example runs the operation in another process, waits on entered, acts while the operation is held in its wait, then releases it. Used by {{gtMethod:GtLWorkbenchOperationExamples>>#twoWorkSessionsOnOneInstallationNeverRunTwoImages}}.
"
Class {
	#name : 'GtLPausingConditionPoller',
	#superclass : 'GtLFakeConditionPoller',
	#instVars : [
		'entered',
		'release',
		'calls'
	],
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'accessing' }
GtLPausingConditionPoller >> entered [
	^ entered
]

{ #category : 'actions' }
GtLPausingConditionPoller >> release [
	release signal
]

{ #category : 'initialization' }
GtLPausingConditionPoller >> setClock: aFakeClock [
	super setClock: aFakeClock.
	entered := Semaphore new.
	release := Semaphore new.
	calls := 0
]

{ #category : 'waiting' }
GtLPausingConditionPoller >> waitUntil: aConditionBlock timeout: aDuration cancelIf: aCancelBlock [
	calls := calls + 1.
	calls = 1
		ifTrue: [ entered signal.
			release waitTimeoutMilliseconds: 2000 ].
	^ super
		waitUntil: aConditionBlock
		timeout: aDuration
		cancelIf: aCancelBlock
]
