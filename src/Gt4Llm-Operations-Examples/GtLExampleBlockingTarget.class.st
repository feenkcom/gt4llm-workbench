"
I am a target that an example can hold at two points of the runner, to show what happens while another process is there.

- {{gtMethod:GtLExampleBlockingTarget>>#holdOperationsUntil:}} holds the next restore while it reads the target's operations from the journal, before the merge, with no lock held.
- {{gtMethod:GtLExampleBlockingTarget>>#holdAdmissionUntil:}} holds the next submit right after the target noted its admission.
- {{gtMethod:GtLExampleBlockingTarget>>#restoreHook:}} runs a block when a restore merges, inside the runner's mutex.

A hold lasts until the named gate of {{gtClass:GtLExampleGateAction}} opens, at most 3 s. {{gtMethod:GtLOperationExampleFixtures>>#blockingTargetIn:}} makes me; {{gtClass:GtLOperationJournalExamples}} uses me.
"
Class {
	#name : 'GtLExampleBlockingTarget',
	#superclass : 'GtLTarget',
	#instVars : [
		'operationsGate',
		'admissionGate',
		'isHeld',
		'restoreHook'
	],
	#category : 'Gt4Llm-Operations-Examples-Support',
	#package : 'Gt4Llm-Operations-Examples',
	#tag : 'Support'
}

{ #category : 'holding' }
GtLExampleBlockingTarget >> holdAdmissionUntil: aGate [
	admissionGate := aGate.
	isHeld := false
]

{ #category : 'holding' }
GtLExampleBlockingTarget >> holdOperationsUntil: aGate [
	operationsGate := aGate.
	isHeld := false
]

{ #category : 'holding' }
GtLExampleBlockingTarget >> holdUntil: aGate [
	| aDeadline |
	isHeld := true.
	aDeadline := Time millisecondClockValue + 3000.
	[ (GtLExampleGateAction isOpen: aGate) or: [ Time millisecondClockValue > aDeadline ] ]
		whileFalse: [ (Delay forMilliseconds: 2) wait ]
]

{ #category : 'holding' }
GtLExampleBlockingTarget >> isHeld [
	^ isHeld = true
]

{ #category : 'running' }
GtLExampleBlockingTarget >> noteAdmitted: anOperation [
	| aGate |
	super noteAdmitted: anOperation.
	aGate := admissionGate.
	admissionGate := nil.
	aGate ifNotNil: [ self holdUntil: aGate ]
]

{ #category : 'running' }
GtLExampleBlockingTarget >> noteRestored: theOperations epoch: anInteger generation: aGeneration [
	super noteRestored: theOperations epoch: anInteger generation: aGeneration.
	restoreHook ifNotNil: [ :aBlock | aBlock value ]
]

{ #category : 'accessing' }
GtLExampleBlockingTarget >> operationsFrom: theReadings [
	| aGate |
	aGate := operationsGate.
	operationsGate := nil.
	aGate ifNotNil: [ self holdUntil: aGate ].
	^ super operationsFrom: theReadings
]

{ #category : 'holding' }
GtLExampleBlockingTarget >> restoreHook: aBlock [
	restoreHook := aBlock
]
