"
I am the planner of an operation kind on the workbench target ({{gtClass:GtLWorkbenchOperationTarget}}), not on one work session: Stop all, Delete unused, Change a setting.

My gate is the workbench's own ({{gtMethod:GtLWorkbench>>#refusalOfWorkbenchOperation:}}), asked when the plan is made and again at its admission: the lease, and while the workbench is being disabled only the kinds of its quit policy. My kinds are marked {{gtMethod:GtLOperationKind>>#beOnTheWorkbench}}, so the operation environment finds a planner of mine by its kind ({{gtMethod:GtLWorkbench>>#workbenchPlannerAt:}}) and an interrupted workbench operation can be planned again.

My subclasses act on work sessions only through actions that run each work session's own operation as a child ({{gtClass:GtLRunWorkSessionChildAction}}).
"
Class {
	#name : 'GtLWorkbenchPlanner',
	#superclass : 'GtLPlanner',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'testing' }
GtLWorkbenchPlanner class >> isAbstract [
	^ self == GtLWorkbenchPlanner
]

{ #category : 'planning' }
GtLWorkbenchPlanner >> refusalOf: aRequest from: aFacts [
	"The workbench's own gate, when the plan is made and again at admission."

	^ (self workbenchOf: aFacts) refusalOfWorkbenchOperation: self kindKey
]

{ #category : 'accessing' }
GtLWorkbenchPlanner >> workbenchOf: aFacts [
	^ aFacts target environment workbench
]
