"
I am a step of an agent launch that holds the prompt to send: Prepare launch, or the prompt into a live ACP session.

The planner gives me the prompt in one of two forms ({{gtMethod:GtLAgentLaunchPlanner>>#plannedPromptOf:in:from:}}):
- prompt, a literal the lifecycle hooks rendered when the plan was made, so the plan shown holds the prompt that is sent;
- setupResult, a reference to the output of a setup step earlier in the same plan (a Create with a {{gtClass:GtLSetupThenPromptHook}}); then the hooks render askedPrompt, the prompt the user asked for, when I run, after the setup.

{{gtMethod:GtLAgentPromptAction>>#promptIn:}} answers the prompt to send in both cases.
"
Class {
	#name : 'GtLAgentPromptAction',
	#superclass : 'GtLAgentAction',
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'testing' }
GtLAgentPromptAction class >> isAbstract [
	^ self == GtLAgentPromptAction
]

{ #category : 'declaring' }
GtLAgentPromptAction class >> parameters [
	"The prompt the step sends, as the plan holds it (GtLAgentLaunchPlanner>>#plannedPromptOf:in:from:): rendered by the lifecycle hooks as a literal, or a reference to the output setupResult of an earlier step of the same plan, rendered from the prompt asked for when the step runs."

	^ {GtLActionParameter named: #prompt kind: #string.
		GtLActionParameter named: #setupResult kind: #string.
		GtLActionParameter named: #askedPrompt kind: #string}
]

{ #category : 'running' }
GtLAgentPromptAction >> promptIn: aContext [
	"The literal the plan holds, else the prompt asked for as the lifecycle hooks render it once the setup result the plan refers to is made. The setup result is resolved only to check that it is made (valueOf:in: fails the step when the step it refers to has not run); the hooks read what it set up from the work session."

	(self at: #prompt) ifNotNil: [ :aPrompt | ^ aPrompt ].
	(self at: #setupResult) ifNotNil: [ self valueOf: #setupResult in: aContext ].
	^ (self workSessionIn: aContext) agent promptFor: (self at: #askedPrompt)
]
