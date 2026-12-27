"
I plan Stop without saving: the agent image quits without saving, and its own work since its latest start is kept for its next start.

My kind is {{gtMethod:GtLOperationKind class>>#stopImageWithoutSaving}}, shown with its plan first. After the lifecycle hooks' actions before the stop come the quit, the wait for the exit and the keeping of the work, as {{gtClass:GtLEndImagePlanner}} plans them. Everything else that changed in the image since its latest save is lost, and the plan says so.
"
Class {
	#name : 'GtLStopWithoutSavingPlanner',
	#superclass : 'GtLEndImagePlanner',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'planning' }
GtLStopWithoutSavingPlanner >> addStepsTo: aPlan for: aRequest from: aFacts [
	self
		addLifecycleHookActionsAt: #beforeStop
		to: aPlan
		from: aFacts.
	self
		addQuitKeepingTheWorkTo: aPlan
		because: (self quitWithoutSavingReasonFrom: aFacts)
		for: (self identityFrom: aFacts)
		from: aFacts.
	^ aPlan
]

{ #category : 'accessing' }
GtLStopWithoutSavingPlanner >> kindKey [
	^ #stopImageWithoutSaving
]
