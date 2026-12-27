"
I plan Shut down: the work session's live agent run stops, then its agent image stops as Stop image stops it.

My kind is {{gtMethod:GtLOperationKind class>>#shutdown}}, shown with its plan first; Stop all runs one Shut down per live work session. The agent's stop ({{gtMethod:GtLStopAgentAction class>>#ifAlive}}) notes an agent that is not alive as nothing to stop, not a failure. The image's stop is {{gtClass:GtLShutdownImagePlanner}}'s, which finds the image process when its step runs, so Shut down also ends an image the work session lost track of.
"
Class {
	#name : 'GtLShutdownPlanner',
	#superclass : 'GtLWorkSessionPlanner',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'planning' }
GtLShutdownPlanner >> addStepsTo: aPlan for: aRequest from: aFacts [
	self
		add: GtLStopAgentAction ifAlive
		to: aPlan
		from: aFacts.
	GtLShutdownImagePlanner new
		addStepsTo: aPlan
		for: aRequest
		from: aFacts.
	^ aPlan
]

{ #category : 'accessing' }
GtLShutdownPlanner >> kindKey [
	^ #shutdown
]
