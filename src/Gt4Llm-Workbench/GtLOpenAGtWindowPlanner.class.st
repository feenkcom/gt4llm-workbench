"
I plan Open a GT window: the running agent image opens one GT world marked with the work session's title and colour.

My kind is {{gtMethod:GtLOperationKind class>>#openWorld}}. One step, the commit point ({{gtClass:GtLMarkWorldsAction}}): the image opens the world, or only marks the one it shows already; the marking is read as the fact worldMarking. Then the launch mode adds what it shows in that world, such as the ACP tab ({{gtMethod:GtLAgentLaunchMode>>#addOpenGtWindowActionsTo:host:}}).
"
Class {
	#name : 'GtLOpenAGtWindowPlanner',
	#superclass : 'GtLWorkSessionPlanner',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'planning' }
GtLOpenAGtWindowPlanner >> addStepsTo: aPlan for: aRequest from: aFacts [
	"The world is marked with the title and colour of the fact worldMarking; the launch mode then adds what it shows there."

	| aWorkSession |
	aWorkSession := aFacts target workSession.
	(aPlan
		add: (GtLMarkWorldsAction
				label: 'Open one marked world'
				worlds: #openOneWorld
				marking: (aFacts at: 'worldMarking')
				of: aWorkSession imageController))
		beCommitPoint;
		intent: 'the agent image opens one GT world with the session''s title and colour; if a world is open already, it only marks it'.
	aWorkSession launchMode
		addOpenGtWindowActionsTo: aPlan
		host: aFacts target environment host.
	^ aPlan
]

{ #category : 'accessing' }
GtLOpenAGtWindowPlanner >> kindKey [
	^ #openWorld
]
