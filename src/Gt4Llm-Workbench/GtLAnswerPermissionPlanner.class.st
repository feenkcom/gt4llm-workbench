"
I plan Answer permission: the agent gets the answer the user chose for a permission it asked for.

My kind is {{gtMethod:GtLOperationKind class>>#answerPermission}}, which needs a pending permission request. The steps are the launch mode's answer actions for that answer ({{gtMethod:GtLAgentLaunchMode>>#addAnswerActionsTo:answer:host:}}); the launch mode is read as a fact. I plan from the answer I was asked with, which the journal does not keep, so Plan again refuses my kind.
"
Class {
	#name : 'GtLAnswerPermissionPlanner',
	#superclass : 'GtLWorkSessionPlanner',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'testing' }
GtLAnswerPermissionPlanner class >> plansFromItsArguments [
	^ true
]

{ #category : 'planning' }
GtLAnswerPermissionPlanner >> addStepsTo: aPlan for: anAnswer from: aFacts [
	"The launch mode is read as a fact: its answer actions are the plan's."

	aFacts at: 'launchMode'.
	aFacts target workSession launchMode
		addAnswerActionsTo: aPlan
		answer: anAnswer
		host: aFacts target environment host.
	^ aPlan
]

{ #category : 'accessing' }
GtLAnswerPermissionPlanner >> kindKey [
	^ #answerPermission
]
