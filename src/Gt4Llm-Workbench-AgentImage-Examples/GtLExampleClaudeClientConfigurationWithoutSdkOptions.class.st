"
I am the Claude Code client configuration of a gt4llm that has no SDK options: I do not respond to sdkOptions:, as the configuration of an older agent image's gt4llm, so the driver passes the language as an appended system prompt ({{gtMethod:GtLAcpSessionDriverExamples>>#aClientWithoutClaudeCodeSettingsGetsTheLanguageAsASystemPrompt}}).
"
Class {
	#name : 'GtLExampleClaudeClientConfigurationWithoutSdkOptions',
	#superclass : 'GtLACPClaudeCodeClientConfiguration',
	#category : 'Gt4Llm-Workbench-AgentImage-Examples',
	#package : 'Gt4Llm-Workbench-AgentImage-Examples'
}

{ #category : 'testing' }
GtLExampleClaudeClientConfigurationWithoutSdkOptions >> respondsTo: aSelector [
	^ aSelector ~= #sdkOptions: and: [ super respondsTo: aSelector ]
]
