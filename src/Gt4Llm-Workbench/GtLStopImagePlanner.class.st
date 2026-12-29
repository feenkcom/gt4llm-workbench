"
I plan Stop image: the agent image saves and quits when it can, else it quits without saving and keeps its own work for its next start.

My kind is {{gtMethod:GtLOperationKind class>>#stopImage}}. First the lifecycle hooks' actions before the stop (best effort: Stop always goes on). Then, when the image can save (it is ready and its control channel, the connection through which the workbench image talks to it, was verified, so the fact saveRefusal is nil), {{gtClass:GtLSaveAndQuitImageAction}}; otherwise the quit without saving of {{gtClass:GtLEndImagePlanner}}, whose plan says why the image cannot save. The choice is made from the facts the plan shows, so the step never does less than its plan says.

Shut down uses the same stop through {{gtClass:GtLShutdownImagePlanner}}, which finds the image process when its step runs, so it also stops a process the work session lost track of.
"
Class {
	#name : 'GtLStopImagePlanner',
	#superclass : 'GtLEndImagePlanner',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'planning' }
GtLStopImagePlanner >> addStepsTo: aPlan for: aRequest from: aFacts [
	"An agent run that is alive keeps running without the image and its MCP server: the step that ends the image says so, and that Shut down stops both."

	self
		addStopStepsTo: aPlan
		for: (self identityFrom: aFacts)
		from: aFacts.
	(aFacts at: 'agentRunAlive') == true
		ifTrue: [ (aPlan steps reversed detect: [ :each | each intent notNil ] ifNone: [ nil ])
				ifNotNil: [ :aStep | 
					aStep
						intent: aStep intent
								, '; the agent run keeps running without its image and its MCP server (Image down, agent alive): Shut down stops both' ] ].
	^ aPlan
]

{ #category : 'planning' }
GtLStopImagePlanner >> addStopStepsTo: aPlan for: anIdentityOrNil from: aFacts [
	"Whether the image saves is decided here, from the facts the plan shows: it saves when it can, and the step does not do less than its plan says. Both ways keep the session's own work. The stop actions name anIdentityOrNil, the process the plan is for, or nil when the plan finds it when it runs (Shut down)."

	self
		addLifecycleHookActionsAt: #beforeStop
		to: aPlan
		from: aFacts.
	(self savesFrom: aFacts)
		ifTrue: [ (self
				add: (GtLSaveAndQuitImageAction identity: anIdentityOrNil)
				to: aPlan
				from: aFacts)
				beCommitPoint;
				intent: 'the image saves itself through the control channel and quits; its own work is in the image at its next start'.
			self
				addWaitForExitTo: aPlan
				for: anIdentityOrNil
				from: aFacts ]
		ifFalse: [ self
				addQuitKeepingTheWorkTo: aPlan
				because: (self quitReasonFrom: aFacts)
				for: anIdentityOrNil
				from: aFacts ]
]

{ #category : 'accessing' }
GtLStopImagePlanner >> kindKey [
	^ #stopImage
]

{ #category : 'accessing' }
GtLStopImagePlanner >> quitReasonFrom: aFacts [
	"Stop image quits without saving only when the image cannot save."

	^ (self quitWithoutSavingReasonFrom: aFacts)
		ifNil: [ 'cannot save: ' , (aFacts at: 'saveRefusal') ]
]

{ #category : 'testing' }
GtLStopImagePlanner >> savesFrom: aFacts [
	^ (aFacts at: 'saveRefusal') isNil
]
