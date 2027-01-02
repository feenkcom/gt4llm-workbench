"
I am the planner of a launch of a work session's agent: a new conversation or the continuation of one.

I add the launch's actions to a plan ({{gtMethod:GtLAgentLaunchPlanner>>#addLaunchActionsTo:launch:from:}}): when a continuation finds a live run its run mode can prompt (an ACP session that waits), only the prompt into that run; otherwise the agent kind's actions before the launch, the preparation of the run with its prompt ({{gtClass:GtLPrepareLaunchAction}}), the run mode's start actions and the lifecycle hooks' actions after the launch. A launch in another run mode begins with the steps of the change ({{gtMethod:GtLAgentLaunchPlanner>>#addStepsTo:for:from:}}) and then runs in that run mode; Start and continue adds them itself, before the start of the image, and then my launch actions. An agent configuration that does not fit the run mode the launch runs in (Codex's hooks) is refreshed first. A work session without an agent gets no step. The agent kind, the run mode and the live run are read as facts, so a plan shown before one of them changed is stale.

The prompt the plan holds is the one the lifecycle hooks render ({{gtMethod:GtLWorkSessionAgent>>#promptFor:}}): rendered when the plan is made, or, when an earlier step of the same plan makes the setup result (in a Create), rendered from that step's output when the launch runs. So the prompt confirmed is the prompt sent.

My subclasses are the planners of New conversation and Continue the conversation; {{gtMethod:GtLAgentLaunchPlanner class>>#forLaunch:}} picks one, which Create and Start and continue compose. I plan from what I was asked with, so Plan again refuses my kinds.
"
Class {
	#name : 'GtLAgentLaunchPlanner',
	#superclass : 'GtLWorkSessionPlanner',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'instance creation' }
GtLAgentLaunchPlanner class >> forLaunch: anAgentLaunch [
	^ (anAgentLaunch isContinuation
		ifTrue: [ GtLContinueConversationPlanner ]
		ifFalse: [ GtLNewConversationPlanner ]) new
]

{ #category : 'testing' }
GtLAgentLaunchPlanner class >> isAbstract [
	^ self == GtLAgentLaunchPlanner
]

{ #category : 'testing' }
GtLAgentLaunchPlanner class >> plansFromItsArguments [
	^ true
]

{ #category : 'planning' }
GtLAgentLaunchPlanner >> addLaunchActionsTo: aPlan launch: anAgentLaunch from: aFacts [
	"The launch of the work session's agent, after the steps of a change of run mode when it has one (addStepsTo:for:from:, GtLStartAndContinuePlanner): a prompt into the live run when its run mode takes one (ACP); else the agent kind's steps before the launch (Codex reads its own MCP servers), Prepare launch, which holds the prompt and makes the pending run, the start steps of the run mode it starts in on that run, and the lifecycle hooks' actions after the launch. A work session without an agent gets none. What can change between the plan and its run is read as facts (the agent kind, the run mode, the live run it can prompt), so a plan shown before they changed is stale."

	| aWorkSession aKind aMode aHost aPrepare aPrompt aLiveRunId isChange |
	aWorkSession := aFacts target workSession.
	(aFacts at: 'agentKind') ifNil: [ ^ self ].
	aFacts at: 'runMode'.
	aKind := aWorkSession spec agentKind.
	(aWorkSession runMode hasAgent not or: [ aKind isNil ]) ifTrue: [ ^ self ].
	isChange := anAgentLaunch changesTheRunModeOf: aWorkSession.
	aMode := isChange
			ifTrue: [ aWorkSession runModeFor: anAgentLaunch runModeChoice ]
			ifFalse: [ aWorkSession spec runMode ].
	aHost := aFacts target environment host.
	aPrompt := self
			plannedPromptOf: anAgentLaunch prompt
			in: aPlan
			from: aFacts.
	aLiveRunId := (anAgentLaunch isContinuation and: [ isChange not ])
			ifTrue: [ aFacts at: 'promptableLiveRun' ]
			ifFalse: [ nil ].
	aLiveRunId
		ifNotNil: [ ^ aMode
				addPromptActionsTo: aPlan
				run: (aWorkSession agent runWithLaunchId: aLiveRunId)
				prompt: aPrompt
				host: aHost ].
	aPrepare := GtLPrepareLaunchAction launch: anAgentLaunch prompt: aPrompt.
	(aKind
		addBeforeLaunchActionsTo: aPlan
		in: aWorkSession
		host: aHost)
		ifNotNil: [ :anIndex | 
			aPrepare
				at: 'ownMcpServers'
				put: (GtLOutputReference step: anIndex key: 'ownMcpServers') ].
	aPrepare := aPlan add: aPrepare.
	aMode
		addStartActionsTo: aPlan
		launchStep: aPrepare index
		host: aHost.
	self
		addLifecycleHookActionsAt: #afterAgentLaunch
		to: aPlan
		from: aFacts
]

{ #category : 'planning' }
GtLAgentLaunchPlanner >> addStepsTo: aPlan for: anAgentLaunch from: aFacts [
	"A launch in another run mode (GtLAgentLaunch>>#runningIn:) begins with the steps of Change where the agent runs; a run mode refused now refuses the plan with the reason. An agent configuration that does not fit the run mode the launch runs in (GtLAgentKind>>#configurationIsStaleFor:in:, Codex's hooks) is refreshed first, in the running image."

	| aWorkSession aMode |
	aWorkSession := aFacts target workSession.
	aMode := aWorkSession spec runMode.
	(anAgentLaunch changesTheRunModeOf: aWorkSession)
		ifTrue: [ (anAgentLaunch runModeRefusalIn: aWorkSession)
				ifNotNil: [ :aReason | 
					aPlan refusal: aReason.
					^ aPlan ].
			aMode := aWorkSession runModeFor: anAgentLaunch runModeChoice.
			GtLChangeRunModePlanner new
				addChangeStepsTo: aPlan
				choice: anAgentLaunch runModeChoice
				continuing: anAgentLaunch isContinuation
				from: aFacts ].
	(aWorkSession spec agentKind notNil
		and: [ aWorkSession spec agentKind configurationIsStaleFor: aMode in: aWorkSession ])
		ifTrue: [ GtLRefreshConfigurationPlanner new
				addStepsTo: aPlan
				for: nil
				from: aFacts ].
	self
		addLaunchActionsTo: aPlan
		launch: anAgentLaunch
		from: aFacts.
	^ aPlan
]

{ #category : 'planning' }
GtLAgentLaunchPlanner >> plannedPromptOf: aPrompt in: aPlan from: aFacts [
	"What the plan holds for the prompt the lifecycle hooks render (GtLWorkSessionAgent>>#promptFor:). When a step of aPlan makes the setup result (a hook's action once the image is ready, in a Create), a reference to that step's output: the launch renders the prompt when it runs, after it. Otherwise the prompt rendered now, as a literal, from the setup result an earlier operation persisted, read as a fact: the prompt confirmed is the prompt sent, and a changed setup result makes the plan stale."

	(aPlan steps reversed
		detect: [ :each | each action class outputs includes: 'setupResult' ]
		ifNone: [ nil ])
		ifNotNil: [ :aPlanStep | 
			^ Dictionary new
				at: 'setupResult'
					put: (GtLOutputReference step: aPlanStep index key: 'setupResult');
				yourself ].
	(aFacts at: 'lifecycleHooks') ifNotEmpty: [ aFacts at: 'setupResult' ].
	^ Dictionary new
		at: 'prompt' put: (aFacts target workSession agent promptFor: aPrompt);
		yourself
]
