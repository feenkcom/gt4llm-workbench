"
I plan Start and continue: a stopped work session's agent image starts, then its agent continues the conversation with the prompt I was asked with.

My kind is {{gtMethod:GtLOperationKind class>>#continueFromStopped}}. I compose the start steps of {{gtClass:GtLStartImagePlanner}} with the launch of {{gtClass:GtLContinueConversationPlanner}}, from the same facts. The plan has two commit points: the connection of the image's control channel and the start of the agent. I plan from the prompt, which the journal does not keep, so Plan again refuses my kind.
"
Class {
	#name : 'GtLStartAndContinuePlanner',
	#superclass : 'GtLWorkSessionPlanner',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'testing' }
GtLStartAndContinuePlanner class >> plansFromItsArguments [
	^ true
]

{ #category : 'planning' }
GtLStartAndContinuePlanner >> addStepsTo: aPlan for: anAgentLaunch from: aFacts [
	GtLStartImagePlanner new addStartStepsTo: aPlan from: aFacts.
	(GtLAgentLaunchPlanner forLaunch: anAgentLaunch)
		addLaunchActionsTo: aPlan
		launch: anAgentLaunch
		from: aFacts.
	^ aPlan
]

{ #category : 'accessing' }
GtLStartAndContinuePlanner >> kindKey [
	^ #continueFromStopped
]
