"
I am a target that an example can hold at two points of the runner, to show what happens while another process is there.

- {{gtMethod:GtLExampleBlockingOperationTarget>>#holdOperationsUntil:}} holds the next restore while it reads the target's operations from the journal, before the merge, with no lock held.
- {{gtMethod:GtLExampleBlockingOperationTarget>>#holdAdmissionUntil:}} holds the next submit right after the target counted its admission in its epoch ({{gtMethod:GtLExampleBlockingOperationTarget>>#countInEpoch:}}).
- {{gtMethod:GtLExampleBlockingOperationTarget>>#restoreHook:}} runs a block when a restore merges, inside the runner's mutex.

A hold lasts until the named gate of {{gtClass:GtLExampleGateAction}} opens, at most 3 s. {{gtMethod:GtLOperationExampleFixtures>>#blockingTargetIn:}} makes me; {{gtClass:GtLOperationJournalExamples}} uses me.
"
Class {
	#name : 'GtLExampleBlockingOperationTarget',
	#superclass : 'GtLOperationTarget',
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

{ #category : 'running' }
GtLExampleBlockingOperationTarget >> countInEpoch: anOperation [
	"My first count of an operation is its admission, where an admission gate holds."

	| aGate |
	super countInEpoch: anOperation.
	aGate := admissionGate.
	admissionGate := nil.
	aGate ifNotNil: [ self holdUntil: aGate ]
]

{ #category : 'holding' }
GtLExampleBlockingOperationTarget >> holdAdmissionUntil: aGate [
	admissionGate := aGate.
	isHeld := false
]

{ #category : 'holding' }
GtLExampleBlockingOperationTarget >> holdOperationsUntil: aGate [
	operationsGate := aGate.
	isHeld := false
]

{ #category : 'holding' }
GtLExampleBlockingOperationTarget >> holdUntil: aGate [
	| aDeadline |
	isHeld := true.
	aDeadline := Time millisecondClockValue + 3000.
	[ (GtLExampleGateAction isOpen: aGate) or: [ Time millisecondClockValue > aDeadline ] ]
		whileFalse: [ (Delay forMilliseconds: 2) wait ]
]

{ #category : 'holding' }
GtLExampleBlockingOperationTarget >> isHeld [
	^ isHeld = true
]

{ #category : 'running' }
GtLExampleBlockingOperationTarget >> noteRestored: theOperations epoch: anInteger generation: aGeneration [
	super noteRestored: theOperations epoch: anInteger generation: aGeneration.
	restoreHook ifNotNil: [ :aBlock | aBlock value ]
]

{ #category : 'accessing' }
GtLExampleBlockingOperationTarget >> operationsFrom: theReadings [
	| aGate |
	aGate := operationsGate.
	operationsGate := nil.
	aGate ifNotNil: [ self holdUntil: aGate ].
	^ super operationsFrom: theReadings
]

{ #category : 'holding' }
GtLExampleBlockingOperationTarget >> restoreHook: aBlock [
	restoreHook := aBlock
]
