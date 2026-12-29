"
I plan Refresh configuration: the agent configuration is rendered again, and a running agent image writes it into the agent folder at once.

My kind is {{gtMethod:GtLOperationKind class>>#refreshConfiguration}}. When the image answers (the fact imageAnswers), three steps: the render ({{gtClass:GtLRenderAgentConfigurationAction}}), a dry run that shows what the image would write, and the write itself ({{gtClass:GtLRewriteAgentConfigurationAction}}), which also writes again the keys the user removed since the image wrote them. Any other image gets the render only and writes it at its next start, where the keys the user removed stay removed. I refuse while the image runs but does not answer.
"
Class {
	#name : 'GtLRefreshConfigurationPlanner',
	#superclass : 'GtLWorkSessionPlanner',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'accessing' }
GtLRefreshConfigurationPlanner class >> notRunningNote [
	^ 'the agent image is not running: it writes the agent configuration at its next start, without writing again the keys the user removed'
]

{ #category : 'planning' }
GtLRefreshConfigurationPlanner >> addStepsTo: aPlan for: aRequest from: aFacts [
	"A running image writes the file just rendered at once; any other is left to write it at its next start."
	(aFacts at: 'imageAnswers')
		ifFalse: [ aPlan
				add: (GtLRenderAgentConfigurationAction note: self class notRunningNote).
			^ aPlan ].
	aPlan add: GtLRenderAgentConfigurationAction new.
	aPlan add: (GtLRewriteAgentConfigurationAction dryRun: true).
	aPlan add: (GtLRewriteAgentConfigurationAction dryRun: false).
	^ aPlan
]

{ #category : 'accessing' }
GtLRefreshConfigurationPlanner >> kindKey [
	^ #refreshConfiguration
]

{ #category : 'planning' }
GtLRefreshConfigurationPlanner >> refusalOf: aRequest from: aFacts [
	(aFacts at: 'imageNotResponding')
		ifTrue: [ ^ 'the image does not answer: Refresh configuration neither renders nor writes until it answers again' ].
	^ nil
]
