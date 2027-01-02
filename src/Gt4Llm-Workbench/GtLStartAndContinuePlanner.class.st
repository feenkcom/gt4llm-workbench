"
I plan Start and continue: a stopped work session's agent image starts, then its agent continues the conversation with the prompt I was asked with.

My kind is {{gtMethod:GtLOperationKind class>>#startAndContinue}}. I compose the start steps of {{gtClass:GtLStartImagePlanner}} with the launch of {{gtClass:GtLContinueConversationPlanner}}, from the same facts. A start in another run mode puts the change of run mode right after the check that no image of the installation runs, before the agent configuration is rendered ({{gtMethod:GtLChangeRunModePlanner>>#addChangeStepsTo:choice:continuing:from:}}). The plan has two commit points: the connection of the image's control channel and the start of the agent. I plan from the prompt, which the journal does not keep, so Plan again refuses my kind.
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
	"A start in another run mode changes it right after the guard, before the agent configuration is rendered, so what is rendered follows the new run mode; a run mode refused now refuses the plan with the reason."

	| aWorkSession aStart |
	aWorkSession := aFacts target workSession.
	aStart := GtLStartImagePlanner new.
	(anAgentLaunch changesTheRunModeOf: aWorkSession)
		ifTrue: [ (anAgentLaunch runModeRefusalIn: aWorkSession)
				ifNotNil: [ :aReason | 
					aPlan refusal: aReason.
					^ aPlan ].
			aStart addNoLiveImageGuardTo: aPlan from: aFacts.
			GtLChangeRunModePlanner new
				addChangeStepsTo: aPlan
				choice: anAgentLaunch runModeChoice
				continuing: true
				from: aFacts.
			aStart addStartStepsAfterTheGuardTo: aPlan from: aFacts ]
		ifFalse: [ aStart addStartStepsTo: aPlan from: aFacts ].
	(GtLAgentLaunchPlanner forLaunch: anAgentLaunch)
		addLaunchActionsTo: aPlan
		launch: anAgentLaunch
		from: aFacts.
	^ aPlan
]

{ #category : 'accessing' }
GtLStartAndContinuePlanner >> kindKey [
	^ #startAndContinue
]
