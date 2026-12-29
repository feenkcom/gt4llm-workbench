"
I am the first start step of an ACP launch: I make sure the ACP adapter of the agent kind is installed, and record its version on the run.

The adapter ({{gtClass:GtLAcpAdapter}}: claude-agent-acp or codex-acp) is installed once per pinned version, for all the work sessions of the workbench, by one installer at a time. A work session pins its adapter at its first launch and keeps that version ({{gtMethod:GtLAcpRunMode>>#provision:in:step:}}). A failed install fails the launch here, before the agent image is asked anything.
"
Class {
	#name : 'GtLProvisionAcpAdapterAction',
	#superclass : 'GtLAgentRunAction',
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'declaring' }
GtLProvisionAcpAdapterAction class >> hostIntent [
	^ #acpLaunch
]

{ #category : 'declaring' }
GtLProvisionAcpAdapterAction class >> jsonType [
	^ 'agent.acp.provisionAdapter'
]

{ #category : 'accessing' }
GtLProvisionAcpAdapterAction >> intent [
	^ 'makes sure the ACP adapter is installed for the agent'
]

{ #category : 'accessing' }
GtLProvisionAcpAdapterAction >> label [
	^ 'Provision the ACP adapter'
]

{ #category : 'running' }
GtLProvisionAcpAdapterAction >> performIn: aContext [
	(self runModeIn: aContext)
		provision: (self runIn: aContext)
		in: (self workSessionIn: aContext)
		step: aContext
]
