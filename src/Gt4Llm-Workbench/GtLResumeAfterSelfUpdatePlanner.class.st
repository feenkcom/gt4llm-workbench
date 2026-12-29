"
I plan Resume after a self-update: the workbench takes up again an agent image that restarted itself, and the lifecycle hooks do what they do after such a restart.

My kind is {{gtMethod:GtLOperationKind class>>#resumeAfterSelfUpdate}}, for an adopted image. A guard first ({{gtClass:GtLCheckImageRestartedAction}}: the restarted image is adopted and its control channel verified), then the lifecycle hooks' actions at #resumeAfterSelfUpdate. Those actions get the ports the work session persisted, read as the fact servicePorts, so a plan shown before a port changed is stale.
"
Class {
	#name : 'GtLResumeAfterSelfUpdatePlanner',
	#superclass : 'GtLWorkSessionPlanner',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'planning' }
GtLResumeAfterSelfUpdatePlanner >> addStepsTo: aPlan for: aRequest from: aFacts [
	"The hooks' actions get the ports the work session persisted (a daemon's port that a hook bound before the start, say): a value of an earlier operation, read as a fact, so a plan shown before it changed is stale."

	(aPlan add: GtLCheckImageRestartedAction new)
		role: #guard.
	aFacts at: 'servicePorts'.
	self
		addLifecycleHookActionsAt: #resumeAfterSelfUpdate
		to: aPlan
		from: aFacts.
	^ aPlan
]

{ #category : 'accessing' }
GtLResumeAfterSelfUpdatePlanner >> kindKey [
	^ #resumeAfterSelfUpdate
]
