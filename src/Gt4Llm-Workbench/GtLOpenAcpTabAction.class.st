"
I am the step of Open a GT window, in the ACP run mode, that opens the ACP tab of the live run.

The tab opens in the agent image's marked world, where the user follows the agent and answers its permission prompts.

{{gtMethod:GtLAcpLaunchMode>>#openTabOf:in:step:}} asks the agent image to open the tab and waits until it is open, a little longer than the image waits for its world (the workbench's agent launch timeout). My message says what happened: the tab opened, it was open already, or there is no live run and so no tab. I fail when the tab does not open in time or the run ends meanwhile. An agent image with an older driver opens no tab, and my message says where to open the ACP session instead.
"
Class {
	#name : 'GtLOpenAcpTabAction',
	#superclass : 'GtLAgentAction',
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'declaring' }
GtLOpenAcpTabAction class >> jsonType [
	^ 'agent.acp.openTab'
]

{ #category : 'accessing' }
GtLOpenAcpTabAction >> intent [
	^ 'asks the agent image to open the ACP tab of the live run in the marked world, where its permission prompts are answered, and waits for it'
]

{ #category : 'accessing' }
GtLOpenAcpTabAction >> label [
	^ 'Open the ACP tab in the world'
]

{ #category : 'running' }
GtLOpenAcpTabAction >> performIn: aStep [
	| aWorkSession |
	aWorkSession := self workSessionIn: aStep.
	aStep
		message: ((self launchModeIn: aStep)
				openTabOf: aWorkSession currentRun
				in: aWorkSession
				step: aStep)
]
