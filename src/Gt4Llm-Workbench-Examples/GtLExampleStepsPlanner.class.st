"
I am a planner for examples whose steps an example's block adds.

So an example runs the steps it needs as an operation of any kind, without a planner class of its own. {{gtMethod:GtLExampleStepsPlanner class>>#submit:in:steps:}} and {{gtMethod:GtLExampleStepsPlanner class>>#operationOf:in:steps:}} make an operation of a kind of the registry on a work session; when it is planned, the block gets me and adds block steps ({{gtClass:GtLBlockAction}}) with {{gtMethod:GtLExampleStepsPlanner>>#addStep:do:}}, which answers the plan step for the example to mark, or typed actions with {{gtMethod:GtLExampleStepsPlanner>>#addAction:}}. For example `GtLExampleStepsPlanner submit: #refreshConfiguration in: aWorkSession steps: [ :aPlanner | aPlanner addStep: 'Wait' do: [ :aContext | ... ] ]`. {{gtMethod:GtLExampleStepsPlanner class>>#judging:refusing:}} makes a planner whose refusal block runs while the runner's admission judges a plan made already (its rule plan refusal, {{gtMethod:GtLOperationAdmission>>#planRefusalOf:}}).

Used most by {{gtClass:GtLWorkbenchBridgeExamples}}, and by {{gtClass:GtLWorkbenchOperationExamples}}, {{gtClass:GtLWorkbenchCoreStepExamples}}, {{gtClass:GtLImageActionExamples}}, {{gtClass:GtLWorkbenchDeleteExamples}}, {{gtClass:GtLWorkbenchOneWriterExamples}}, {{gtClass:GtLWorkbenchRefreshExamples}}, {{gtClass:GtLWorkbenchTraceExamples}} and {{gtClass:GtLWorkbenchTrashExamples}}.
"
Class {
	#name : 'GtLExampleStepsPlanner',
	#superclass : 'GtLWorkSessionPlanner',
	#instVars : [
		'kindKey',
		'stepsBlock',
		'refusalBlock',
		'plan',
		'facts'
	],
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'instance creation' }
GtLExampleStepsPlanner class >> judging: aKindKey refusing: aBlock [
	"A planner of the kind aKindKey that adds no steps and whose refusal aBlock answers: set as the planner of a plan made already, it runs aBlock while the runner's admission judges that plan, outside the runner's mutex (the rule plan refusal, GtLOperationAdmission>>#planRefusalOf:)."

	^ self new
		setKindKey: aKindKey steps: [ :aPlanner |  ];
		setRefusal: aBlock;
		yourself
]

{ #category : 'instance creation' }
GtLExampleStepsPlanner class >> operationOf: aKindKey in: aWorkSession steps: aBlock [
	"An operation of the kind aKindKey on aWorkSession whose steps aBlock adds when it is planned: [ :aPlanner | aPlanner addStep: 'Wait' do: [ :aStep | ... ] ]."

	^ aWorkSession
		newOperation: aKindKey
		planner: (self new setKindKey: aKindKey steps: aBlock)
		with: nil
]

{ #category : 'instance creation' }
GtLExampleStepsPlanner class >> submit: aKindKey in: aWorkSession steps: aBlock [
	^ aWorkSession
		submit: (self
				operationOf: aKindKey
				in: aWorkSession
				steps: aBlock)
]

{ #category : 'building' }
GtLExampleStepsPlanner >> addAction: anAction [
	^ self
		add: anAction
		to: plan
		from: facts
]

{ #category : 'building' }
GtLExampleStepsPlanner >> addStep: aLabel do: aBlock [
	"A block step (GtLBlockAction). Answers its plan step, which the example may mark (beCommitPoint, role:, intent:)."

	^ plan add: (GtLBlockAction label: aLabel do: aBlock)
]

{ #category : 'planning' }
GtLExampleStepsPlanner >> addStepsTo: aPlan for: aRequest from: aFacts [
	plan := aPlan.
	facts := aFacts.
	stepsBlock value: self.
	^ aPlan
]

{ #category : 'accessing' }
GtLExampleStepsPlanner >> facts [
	^ facts
]

{ #category : 'accessing' }
GtLExampleStepsPlanner >> kindKey [
	^ kindKey
]

{ #category : 'accessing' }
GtLExampleStepsPlanner >> plan [
	^ plan
]

{ #category : 'planning' }
GtLExampleStepsPlanner >> refusalOf: aRequest from: aFacts [
	^ refusalBlock ifNotNil: [ :aBlock | aBlock value ]
]

{ #category : 'initialization' }
GtLExampleStepsPlanner >> setKindKey: aSymbol steps: aBlock [
	kindKey := aSymbol.
	stepsBlock := aBlock
]

{ #category : 'initialization' }
GtLExampleStepsPlanner >> setRefusal: aBlock [
	refusalBlock := aBlock
]
