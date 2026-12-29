"
I plan the startup of an agent image: one action per startup step of the work session's spec.

{{gtMethod:GtLStartupPlanner>>#addStepsTo:for:from:}} reads the startup steps from the fact startupSteps of {{gtClass:GtLAgentImageOperationTarget}}, the step that writes the agent configuration included. Each record becomes the {{gtClass:GtLStartupAction}} of its type; a step that is not fatal is best effort, so its failure does not stop the startup. A record of a type this image does not read is unresolved: its step is impossible, labelled with why, and fails the startup.

A request that names one step as single ({{gtMethod:GtLAgentImageStartup>>#runSingle:causedBy:}}) plans that step alone, never as best effort: the workbench image asked for it, so its failure is the answer.
"
Class {
	#name : 'GtLStartupPlanner',
	#superclass : 'GtLPlanner',
	#category : 'Gt4Llm-Workbench-AgentImage-Image',
	#package : 'Gt4Llm-Workbench-AgentImage',
	#tag : 'Image'
}

{ #category : 'accessing' }
GtLStartupPlanner class >> kindKey [
	^ 'agentImageStartup'
]

{ #category : 'planning' }
GtLStartupPlanner >> addStepOf: aRecord to: aPlan bestEffort: aBoolean [
	"A record of a type this image reads is the step of that type; an unknown one is unresolved (GtLUnresolvedAction), so its step, labelled with why, is impossible and, being fatal, fails the startup. A step that is not fatal is best effort when aBoolean is true."

	| anAction aPlanStep |
	anAction := GtLStartupAction
			fromSpecDictionary: aRecord
			role: GtLStartupAction jsonRole.
	aPlanStep := aPlan add: anAction.
	anAction isResolved ifFalse: [ aPlanStep label: anAction unresolved label ].
	(aBoolean and: [ anAction isFatal not ]) ifTrue: [ aPlanStep beBestEffort ].
	^ aPlanStep
]

{ #category : 'planning' }
GtLStartupPlanner >> addStepsTo: aPlan for: aRequest from: aFacts [
	"The startup's steps are those of spec.startupSteps, a fact of the target. A single-step run (its request names the step as single) has that step only, and never as best effort: the workbench image asked for it, so its failure is the run's."

	(aRequest at: 'single' ifAbsent: [ nil ])
		ifNotNil: [ :aRecord | 
			^ self
				addStepOf: aRecord
				to: aPlan
				bestEffort: false ].
	(aFacts at: 'startupSteps')
		do: [ :each | 
			self
				addStepOf: each
				to: aPlan
				bestEffort: true ]
]

{ #category : 'accessing' }
GtLStartupPlanner >> kindKey [
	^ self class kindKey
]

{ #category : 'accessing' }
GtLStartupPlanner >> labelFor: aRequest [
	^ (aRequest at: 'single' ifAbsent: [ nil ])
		ifNil: [ 'Agent image startup' ]
		ifNotNil: [ :aRecord | (GtLStartupAction fromSpecDictionary: aRecord role: GtLStartupAction jsonRole) label ]
]
