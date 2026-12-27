"
I decide where the admitted operations of a workbench run: in a background process, or as an example needs them.

The workbench's environment holds one of me, and its operation environment schedules every admitted operation through me ({{gtMethod:GtLWorkbenchOperationEnvironment>>#schedule:}}). The real one is {{gtClass:GtLBackgroundScheduler}}; the examples have schedulers that run an operation in the caller, step by step or later, so they can drive concurrency deterministically. {{gtMethod:GtLOperationScheduler>>#newProcessFor:named:priority:}} gives a process for other background work, such as a probe, or nil when the work runs in the caller.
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
