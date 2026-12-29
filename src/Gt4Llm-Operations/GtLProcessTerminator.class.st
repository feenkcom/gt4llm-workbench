"
I terminate a Pharo process once, on my class side ({{gtMethod:GtLProcessTerminator class>>#terminate:}}): never one that ended or is already terminating, and of two callers only the first sends terminate. A second terminate of a process that is terminating cuts its unwinding short or fails at its bottom, which quits a headless image, so every terminate of a process in the workbench packages goes through me, and an operation through {{gtMethod:GtLOperation>>#terminate}}.
"
Class {
	#name : 'GtLProcessTerminator',
	#superclass : 'Object',
	#classVars : [
		'ClaimMutex',
		'Claimed'
	],
	#category : 'Gt4Llm-Operations-Running',
	#package : 'Gt4Llm-Operations',
	#tag : 'Running'
}

{ #category : 'private' }
GtLProcessTerminator class >> claim: aProcess [
	"An atomic test-and-set: answers true for the first caller only, so of two terminators, also one that preempts the other between its check and its terminate, only one sends terminate."

	^ self mutex
		critical: [ (Claimed includes: aProcess)
				ifTrue: [ false ]
				ifFalse: [ Claimed add: aProcess.
					true ] ]
]

{ #category : 'class initialization' }
GtLProcessTerminator class >> initialize [
	ClaimMutex := Mutex new.
	Claimed := WeakIdentitySet new
]

{ #category : 'private' }
GtLProcessTerminator class >> mutex [
	ClaimMutex ifNil: [ self initialize ].
	^ ClaimMutex
]

{ #category : 'private' }
GtLProcessTerminator class >> releaseClaimOf: aProcess [
	self mutex critical: [ Claimed remove: aProcess ifAbsent: [ nil ] ]
]

{ #category : 'terminating' }
GtLProcessTerminator class >> terminate: aProcess [
	"Terminates aProcess once: never one that ended or is already terminating, also one that ends itself (ProcessorScheduler>>#terminateRealActive, then Process>>#doTerminationFromYourself). Answers whether it terminated it.
	Invariant: a second terminate of a process that is terminating resumes it later in Process>>endProcess, whose return signals 'computation has been terminated' at the bottom of that process, which quits a headless image. The check and the terminate run above aProcess's priority (at it for a process at the highest priority, which then cannot preempt them either), so aProcess cannot start terminating in between, and only the first caller gets that far (claim:), so a second terminator never sends terminate either. A call that sends no terminate, also one that fails before it, gives up its claim (releaseClaimOf:).
	The core has no ^ inside a critical:, ensure: or ifCurtailed: block: a terminate that lands while such a return unwinds can fail to stop the process."

	| anActive aPriority isSent |
	aProcess ifNil: [ ^ false ].
	anActive := Processor activeProcess.
	aProcess == anActive ifTrue: [ ^ false ].
	(self claim: aProcess) ifFalse: [ ^ false ].
	aPriority := anActive priority.
	isSent := false.
	[ anActive
		priority: (aPriority max: (aProcess priority + 1 min: Processor highestPriority)).
	(aProcess isTerminated or: [ aProcess isTerminating ])
		ifFalse: [ isSent := true.
			aProcess terminate ] ]
		ensure: [ anActive priority: aPriority.
			isSent ifFalse: [ self releaseClaimOf: aProcess ] ].
	^ isSent
]
