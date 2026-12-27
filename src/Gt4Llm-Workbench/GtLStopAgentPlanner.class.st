"
I plan Stop agent: the work session's live agent run stops, through its launch mode.

My kind is {{gtMethod:GtLOperationKind class>>#stopAgent}}, which needs a live agent run. One step, the commit point: {{gtMethod:GtLStopAgentAction class>>#liveRun}}. I read no fact, so my plan's basis is empty and cannot go stale; the step's check asks again whether a run is alive when it runs, and is impossible when none is.
"
Class {
	#name : 'GtLStopAgentPlanner',
	#superclass : 'GtLWorkSessionPlanner',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'planning' }
GtLStopAgentPlanner >> addStepsTo: aPlan for: theArguments from: aFacts [
	(aPlan add: GtLStopAgentAction liveRun)
		beCommitPoint.
	^ aPlan
]

{ #category : 'accessing' }
GtLStopAgentPlanner >> kindKey [
	^ #stopAgent
]
