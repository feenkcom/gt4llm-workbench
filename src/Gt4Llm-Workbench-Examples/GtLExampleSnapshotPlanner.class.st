"
I am the planner of the example client's operation kind Snapshot daemon, as a client package would add one to the registry.

I am a {{gtClass:GtLWorkSessionPlanner}} whose plan is one block step that says what it snapshots ({{gtMethod:GtLExampleSnapshotPlanner>>#addStepsTo:for:from:}}). {{gtMethod:GtLWorkbenchRegistryExamples>>#snapshotKind}} names me as the planner of its kind, so the examples of {{gtClass:GtLWorkbenchRegistryExamples}} show how a client's kind plugs into the workbench.
"
Class {
	#name : 'GtLExampleSnapshotPlanner',
	#superclass : 'GtLWorkSessionPlanner',
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'planning' }
GtLExampleSnapshotPlanner >> addStepsTo: aPlan for: aRequest from: aFacts [
	| aWorkSession |
	aWorkSession := aFacts target workSession.
	self
		add: (GtLBlockAction
				label: 'Snapshot the daemon'
				do: [ :aStep | aStep decided: 'snapshot of ' , aWorkSession name ])
		to: aPlan
		from: aFacts.
	^ aPlan
]

{ #category : 'accessing' }
GtLExampleSnapshotPlanner >> kindKey [
	^ #snapshotDaemon
]
