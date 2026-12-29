"
I plan Answer the agent: the agent gets the answer the user chose for a permission it asked for.

My kind is {{gtMethod:GtLOperationKind class>>#answerAgent}}, which needs a pending permission request. The steps are the run mode's answer actions for that answer ({{gtMethod:GtLAgentRunMode>>#addAnswerActionsTo:answer:host:}}); the run mode is read as a fact. I plan from the answer I was asked with, which the journal does not keep, so Plan again refuses my kind.
"
Class {
	#name : 'GtLAnswerAgentPlanner',
	#superclass : 'GtLWorkSessionPlanner',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'testing' }
GtLAnswerAgentPlanner class >> plansFromItsArguments [
	^ true
]

{ #category : 'planning' }
GtLAnswerAgentPlanner >> addStepsTo: aPlan for: anAnswer from: aFacts [
	"The run mode is read as a fact: its answer actions are the plan's."

	aFacts at: 'runMode'.
	aFacts target workSession runMode
		addAnswerActionsTo: aPlan
		answer: anAnswer
		host: aFacts target environment host.
	^ aPlan
]

{ #category : 'accessing' }
GtLAnswerAgentPlanner >> kindKey [
	^ #answerAgent
]
