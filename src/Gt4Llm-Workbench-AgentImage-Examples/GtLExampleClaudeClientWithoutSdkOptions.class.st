"
I am a Claude Code client whose configuration has no SDK options ({{gtClass:GtLExampleClaudeClientConfigurationWithoutSdkOptions}}), for the driver's fallback of the language to a system prompt.
"
Class {
	#name : 'GtLExampleClaudeClientWithoutSdkOptions',
	#superclass : 'GtLACPClaudeCodeClient',
	#category : 'Gt4Llm-Workbench-AgentImage-Examples',
	#package : 'Gt4Llm-Workbench-AgentImage-Examples'
}

{ #category : 'accessing' }
GtLExampleClaudeClientWithoutSdkOptions >> defaultConfiguration [
	^ GtLExampleClaudeClientConfigurationWithoutSdkOptions new
]
