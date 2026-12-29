"
I am a step that acts on the agent of a work session or on one of its runs, such as starting, prompting, answering or stopping it.

The plans that launch, continue, prompt, stop and answer the agent are made of my subclasses: {{gtMethod:GtLAgentLaunchPlanner>>#addLaunchActionsTo:launch:from:}} adds them, and each run mode adds its own start steps ({{gtMethod:GtLAgentRunMode>>#addStartActionsTo:launchStep:host:}}). A subclass finds the run it acts on by its launch id ({{gtMethod:GtLAgentAction>>#runIn:}}) and lets the work session's run mode do the work (runModeIn:).

My steps act on an agent process or an ACP session outside the operation. Some steps that only write files for the agent (preparing the agent folder, rendering the agent configuration, bringing a conversation in) are plain work session actions instead, which their checks let run again; trusting the agent folder is one of mine.
"
Class {
	#name : 'GtLAgentAction',
	#superclass : 'GtLWorkSessionAction',
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'testing' }
GtLAgentAction class >> isAbstract [
	^ self == GtLAgentAction
]

{ #category : 'running' }
GtLAgentAction >> runIn: aContext [
	"The run of my launch id, pending or started, in any conversation of the work session."

	| anId aRun |
	anId := self valueOf: #launchId in: aContext.
	aRun := nil.
	(self workSessionIn: aContext) agent conversations
		do: [ :each | aRun ifNil: [ aRun := each runWithLaunchId: anId ] ].
	^ aRun ifNil: [ self error: 'the work session has no run ' , anId printString ]
]

{ #category : 'accessing' }
GtLAgentAction >> runModeIn: aContext [
	^ (self workSessionIn: aContext) spec runMode
]
