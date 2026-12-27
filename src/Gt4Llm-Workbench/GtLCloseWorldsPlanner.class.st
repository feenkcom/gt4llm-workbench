"
I plan Close all worlds: the running agent image closes every GT world it shows and keeps running headless, with its services up.

My kind is {{gtMethod:GtLOperationKind class>>#closeWorlds}}, for an image started with a window. One step, the commit point: {{gtClass:GtLMarkWorldsAction}} asks the image to close its worlds.
"
Class {
	#name : 'GtLCloseWorldsPlanner',
	#superclass : 'GtLWorkSessionPlanner',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'planning' }
GtLCloseWorldsPlanner >> addStepsTo: aPlan for: aRequest from: aFacts [
	(aPlan
		add: (GtLMarkWorldsAction
				label: 'Close all worlds'
				worlds: #closeAll
				marking: (aFacts at: 'worldMarking')
				of: aFacts target workSession imageController))
		beCommitPoint;
		intent: 'the agent image closes every world it shows and keeps running headless; its services stay up'.
	^ aPlan
]

{ #category : 'accessing' }
GtLCloseWorldsPlanner >> kindKey [
	^ #closeWorlds
]
