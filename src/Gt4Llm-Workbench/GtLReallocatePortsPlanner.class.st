"
I plan Reallocate ports: the services of a work session in Conflict take new free ports.

Conflict means that a process the workbench does not know holds one of the work session's ports. My kind is {{gtMethod:GtLOperationKind class>>#reallocatePorts}}, offered only in that state. One step, {{gtClass:GtLReallocatePortsAction}}, which holds the ports the services have (the fact servicePorts): its check refuses when they changed since the plan, and its undo puts them back.
"
Class {
	#name : 'GtLReallocatePortsPlanner',
	#superclass : 'GtLWorkSessionPlanner',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'planning' }
GtLReallocatePortsPlanner >> addStepsTo: aPlan for: aRequest from: aFacts [
	aPlan
		add: (GtLReallocatePortsAction from: (aFacts at: 'servicePorts')).
	^ aPlan
]

{ #category : 'accessing' }
GtLReallocatePortsPlanner >> kindKey [
	^ #reallocatePorts
]
