"
I run admitted operations: in the background (default), synchronously (examples) or step by step (deterministic concurrency examples).
"
Class {
	#name : 'GtLOperationScheduler',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'scheduling' }
GtLOperationScheduler >> newProcessFor: aBlock named: aString priority: aPriority [
	"A suspended process for background work such as a probe, or nil when this scheduler runs work in the caller (examples)."

	^ nil
]

{ #category : 'scheduling' }
GtLOperationScheduler >> schedule: anOperation [
	self subclassResponsibility
]
