"
I am the last start step of a Terminal or detached launch: I wait for the agent process of the run and record the outcome on the run.

{{gtMethod:GtLTerminalRunMode>>#waitForProcessOf:in:step:}} waits, for at most the workbench's agent launch timeout, for the pid file the run's wrapper writes, and takes the process's identity from it; a process that ended at once, or no pid file in time, is a launch that did not start. The work session records the outcome ({{gtMethod:GtLWorkSessionAgent>>#record:of:step:}}), and a run that did not start fails my step.
"
Class {
	#name : 'GtLWaitForAgentProcessAction',
	#superclass : 'GtLAgentRunAction',
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'declaring' }
GtLWaitForAgentProcessAction class >> jsonType [
	^ 'agent.waitForProcess'
]

{ #category : 'accessing' }
GtLWaitForAgentProcessAction >> intent [
	^ 'waits for the agent process and records the run''s identity or its failure'
]

{ #category : 'accessing' }
GtLWaitForAgentProcessAction >> label [
	^ 'Wait for the agent process'
]

{ #category : 'running' }
GtLWaitForAgentProcessAction >> performIn: aContext [
	| aWorkSession aRun |
	aWorkSession := self workSessionIn: aContext.
	aRun := self runIn: aContext.
	aWorkSession agent
		record: ((self runModeIn: aContext)
				waitForProcessOf: aRun
				in: aWorkSession
				step: aContext)
		of: aRun
		step: aContext
]
