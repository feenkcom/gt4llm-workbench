"
I am the last start step of an ACP launch: I wait until the run's ACP session in the agent image is ready or has failed, and record the outcome on the run.

{{gtMethod:GtLAcpRunMode>>#waitForSessionOf:in:step:}} polls the session's state through the control channel for at most the workbench's agent launch timeout; a poll the busy image does not answer is no answer, and the wait goes on. A ready session gives the adapter's session id, which becomes the conversation's id. The work session records the outcome ({{gtMethod:GtLWorkSessionAgent>>#record:of:step:}}), and a run that did not start fails my step.
"
Class {
	#name : 'GtLWaitForAcpSessionAction',
	#superclass : 'GtLAgentRunAction',
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'declaring' }
GtLWaitForAcpSessionAction class >> jsonType [
	^ 'agent.acp.waitForSession'
]

{ #category : 'accessing' }
GtLWaitForAcpSessionAction >> intent [
	^ 'waits for the ACP session and records the run''s identity or its failure'
]

{ #category : 'accessing' }
GtLWaitForAcpSessionAction >> label [
	^ 'Wait for the ACP session'
]

{ #category : 'running' }
GtLWaitForAcpSessionAction >> performIn: aContext [
	| aWorkSession aRun |
	aWorkSession := self workSessionIn: aContext.
	aRun := self runIn: aContext.
	aWorkSession agent
		record: ((self runModeIn: aContext)
				waitForSessionOf: aRun
				in: aWorkSession
				step: aContext)
		of: aRun
		step: aContext
]
