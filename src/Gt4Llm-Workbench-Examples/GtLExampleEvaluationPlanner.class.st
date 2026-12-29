"
I am a typed planner for examples, of an operation kind only an example registry has: my plan is one step that evaluates the given source in the agent image.

I am a {{gtClass:GtLWorkSessionPlanner}} that plans from the operation's arguments: one {{gtClass:GtLEvaluateInImageAction}} of the source ({{gtMethod:GtLExampleEvaluationPlanner>>#addStepsTo:for:from:}}), and a refusal of an empty source ({{gtMethod:GtLExampleEvaluationPlanner>>#refusalOf:from:}}). {{gtMethod:GtLImageActionExamples>>#evaluationKind}} names me with {{gtMethod:GtLOperationKind>>#planner:}}, the way each kind gets its typed planner; {{gtMethod:GtLImageActionExamples>>#aTypedPlannerPlugsIntoItsKind}} runs it.
"
Class {
	#name : 'GtLExampleEvaluationPlanner',
	#superclass : 'GtLWorkSessionPlanner',
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'testing' }
GtLExampleEvaluationPlanner class >> plansFromItsArguments [
	^ true
]

{ #category : 'planning' }
GtLExampleEvaluationPlanner >> addStepsTo: aPlan for: aSourceString from: aFacts [
	aPlan
		add: (GtLEvaluateInImageAction label: 'Evaluate ' , aSourceString source: aSourceString).
	^ aPlan
]

{ #category : 'accessing' }
GtLExampleEvaluationPlanner >> kindKey [
	^ #evaluateInImage
]

{ #category : 'planning' }
GtLExampleEvaluationPlanner >> refusalOf: aSourceString from: aFacts [
	aSourceString isEmptyOrNil ifTrue: [ ^ 'there is no source to evaluate' ].
	^ nil
]
