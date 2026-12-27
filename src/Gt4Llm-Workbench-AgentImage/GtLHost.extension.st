Extension { #name : 'GtLHost' }

{ #category : '*Gt4Llm-Workbench-AgentImage' }
GtLHost class >> agentImageCapabilityLabels [
	"The capabilities of the agent image's own intents (GtLHost class>>#capabilityLabels)."

	<gtlHostCapabilities>
	^ Dictionary new
		at: #acpAgents put: 'the adapter''s .cmd shims and removing variables';
		yourself
]

{ #category : '*Gt4Llm-Workbench-AgentImage' }
GtLHost class >> agentImageIntents [
	"The intents of the agent image's own actions (GtLHost class>>#intents)."

	<gtlHostIntents>
	^ Dictionary new
		at: #acpLaunch put: 'Launching an agent through ACP' -> #acpAgents;
		yourself
]
