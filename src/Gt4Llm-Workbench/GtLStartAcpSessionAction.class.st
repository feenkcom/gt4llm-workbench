"
I am the commit point of an ACP launch ({{gtMethod:GtLPlanStep>>#beCommitPoint}}): I ask the agent image to start the run's ACP session.

From here on, stopping the launch means stopping the agent. {{gtMethod:GtLAcpRunMode>>#start:in:}} sends the request Prepare launch wrote, with the environment, which is never written to a file nor kept in the trace. When the agent image cannot pass Claude Code options, they are left out and the run is marked not strict; when its gt4llm cannot resume a Codex session, the conversation is continued by loading it. My message says both.
"
Class {
	#name : 'GtLStartAcpSessionAction',
	#superclass : 'GtLAgentRunAction',
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'declaring' }
GtLStartAcpSessionAction class >> hostIntent [
	^ #acpLaunch
]

{ #category : 'declaring' }
GtLStartAcpSessionAction class >> jsonType [
	^ 'agent.acp.startSession'
]

{ #category : 'accessing' }
GtLStartAcpSessionAction >> intent [
	^ 'the agent image starts the ACP session; from here stopping means stopping the agent'
]

{ #category : 'accessing' }
GtLStartAcpSessionAction >> label [
	^ 'Start the ACP session in the image'
]

{ #category : 'running' }
GtLStartAcpSessionAction >> performIn: aContext [
	aContext
		message: ((self runModeIn: aContext)
				start: (self runIn: aContext)
				in: (self workSessionIn: aContext))
]
