"
I plan the image part of Shut down: I find the agent image's process when my step runs, then stop it as Stop image does.

I am no kind of my own: {{gtClass:GtLShutdownPlanner}} composes me. My first step, {{gtClass:GtLFindLiveImageAction}}, finds the image process on fresh state (read when the step runs, not the monitor's latest probe; see {{gtClass:GtLWorkSession}}), also one the work session lost track of; the stop steps of {{gtClass:GtLStopImagePlanner}} then name no process of the plan and act on the one found.
"
Class {
	#name : 'GtLShutdownImagePlanner',
	#superclass : 'GtLStopImagePlanner',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'planning' }
GtLShutdownImagePlanner >> addStepsTo: aPlan for: aRequest from: aFacts [
	self
		add: GtLFindLiveImageAction new
		to: aPlan
		from: aFacts.
	self
		addStopStepsTo: aPlan
		for: nil
		from: aFacts.
	^ aPlan
]
