"
I plan Change where the agent runs ({{gtMethod:GtLOperationKind class>>#changeRunMode}}): the work session's agent runs in the run mode I was asked with, such as #acp, from its next start on.

My steps ({{gtMethod:GtLChangeRunModePlanner>>#addChangeStepsTo:choice:continuing:from:}}) are the guard {{gtClass:GtLCheckRunModeAction}}, the write of session.json {{gtClass:GtLChangeRunModeAction}} and, for a start that continues the conversation when the agent kind needs it for that run mode, {{gtClass:GtLSetAsideOtherTranscriptsAction}}, whose undo renames the copies back ({{gtClass:GtLRestoreOtherTranscriptsAction}}). A start in another run mode begins with the same steps ({{gtClass:GtLAgentLaunchPlanner}}, {{gtClass:GtLStartAndContinuePlanner}}); a new conversation sets nothing aside. I render no configuration: a launch refreshes what does not fit the run mode it runs in ({{gtMethod:GtLAgentKind>>#configurationIsStaleFor:in:}}). A run mode the agent cannot run in now refuses my plan with the reason ({{gtMethod:GtLWorkSession>>#refusalToRunIn:}}). I plan from what I was asked with.
"
Class {
	#name : 'GtLChangeRunModePlanner',
	#superclass : 'GtLWorkSessionPlanner',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'testing' }
GtLChangeRunModePlanner class >> plansFromItsArguments [
	^ true
]

{ #category : 'planning' }
GtLChangeRunModePlanner >> addChangeStepsTo: aPlan choice: aChoice continuing: aBoolean from: aFacts [
	"The steps a start in another run mode begins with too: the guard, the change of the descriptor, and, for a start that continues the current conversation (aBoolean) when the agent kind needs it for the new run mode, setting aside the other copies of that conversation (GtLAgentKind>>#setsAsideOtherTranscriptsAtAChangeTo:in:), which its undo renames back. The run mode replaced is read as the fact runMode, so a plan shown before another change is stale."

	| aWorkSession aMode |
	aWorkSession := aFacts target workSession.
	aFacts at: 'runMode'.
	aMode := aWorkSession runModeFor: aChoice.
	(self
		add: (GtLCheckRunModeAction choice: aChoice)
		to: aPlan
		from: aFacts) role: #guard.
	self
		add: (GtLChangeRunModeAction
				from: aWorkSession spec runMode asSpecDictionary
				to: aMode asSpecDictionary)
		to: aPlan
		from: aFacts.
	(aBoolean
		and: [ aWorkSession spec agentKind
				setsAsideOtherTranscriptsAtAChangeTo: aMode
				in: aWorkSession ])
		ifTrue: [ self
				add: GtLSetAsideOtherTranscriptsAction new
				to: aPlan
				from: aFacts ].
	^ aPlan
]

{ #category : 'planning' }
GtLChangeRunModePlanner >> addStepsTo: aPlan for: aChoice from: aFacts [
	"The change of where the agent runs from the next start on, which continues the current conversation. A run mode the work session's agent cannot run in now refuses the plan with the reason (GtLWorkSession>>#refusalToRunIn:); the guard checks it again when it runs."

	(aFacts target workSession refusalToRunIn: aChoice)
		ifNotNil: [ :aReason | 
			aPlan refusal: aReason.
			^ aPlan ].
	^ self
		addChangeStepsTo: aPlan
		choice: aChoice
		continuing: true
		from: aFacts
]

{ #category : 'accessing' }
GtLChangeRunModePlanner >> kindKey [
	^ #changeRunMode
]
