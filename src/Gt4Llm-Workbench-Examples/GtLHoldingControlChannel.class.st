"
I am a fake control channel whose close holds the process that closes me, as a close blocked in the system would.

My {{gtMethod:GtLHoldingControlChannel>>#close}} signals {{gtMethod:GtLHoldingControlChannel>>#closeEntered}} and waits until its process is terminated; its unwinding then signals {{gtMethod:GtLHoldingControlChannel>>#closeUnwinding}} and waits again until {{gtMethod:GtLHoldingControlChannel>>#releaseTheClose}} (each wait at most five seconds). So an example keeps a probe inside the work session's lock, stops it there and checks what its terminate does; {{gtMethod:GtLHoldingControlChannel>>#isClosedAfterRelease}} tells whether the unwinding ran to its end. Made by {{gtMethod:GtLWorkbenchResilienceExamples>>#workSessionWhoseProbeIsHeldInItsLock}}, which other examples of {{gtClass:GtLWorkbenchResilienceExamples}} build on.
"
Class {
	#name : 'GtLHoldingControlChannel',
	#superclass : 'GtLFakeControlChannel',
	#instVars : [
		'closeEntered',
		'closeUnwinding',
		'release',
		'isReleased',
		'isClosedAfterRelease'
	],
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'connecting' }
GtLHoldingControlChannel >> close [
	"Holds my closer until it is terminated (at most 5 s); its unwinding then waits until releaseTheClose (at most 5 s), and closes me."

	[ closeEntered signal.
	Semaphore new waitTimeoutMilliseconds: 5000 ]
		ensure: [ closeUnwinding signal.
			release waitTimeoutMilliseconds: 5000.
			isClosedAfterRelease := isReleased.
			super close ]
]

{ #category : 'accessing' }
GtLHoldingControlChannel >> closeEntered [
	^ closeEntered
]

{ #category : 'accessing' }
GtLHoldingControlChannel >> closeUnwinding [
	^ closeUnwinding
]

{ #category : 'initialization' }
GtLHoldingControlChannel >> initialize [
	super initialize.
	closeEntered := Semaphore new.
	closeUnwinding := Semaphore new.
	release := Semaphore new.
	isReleased := false.
	isClosedAfterRelease := false
]

{ #category : 'testing' }
GtLHoldingControlChannel >> isClosedAfterRelease [
	"Whether the unwinding of my close ran to its end after releaseTheClose, not cut short before it."

	^ isClosedAfterRelease
]

{ #category : 'connecting' }
GtLHoldingControlChannel >> releaseTheClose [
	isReleased := true.
	release signal
]
