"
I am the listProfiles tool: I answer the profiles of the workbench ({{gtClass:GtLProfileSummaries}}), with the profileName launchWorkSession takes and the profile it uses without one.
"
Class {
	#name : 'GtLListProfilesTool',
	#superclass : 'GtLWorkbenchMcpTool',
	#category : 'Gt4Llm-Workbench-McpTools',
	#package : 'Gt4Llm-Workbench',
	#tag : 'McpTools'
}

{ #category : 'accessing' }
GtLListProfilesTool >> description [
	^ 'Answers the profiles of the Agent Workbench: the profileName that launchWorkSession takes, what each starts (image source, agent and its runMode, and for Claude Code the Claude folder it runs with), and isQuickStart, true for the one profile that launchWorkSession uses without a profileName and the New session form starts with.'
]

{ #category : 'accessing' }
GtLListProfilesTool >> name [
	^ 'listProfiles'
]

{ #category : 'executing' }
GtLListProfilesTool >> privatePerformToolCall: aToolCall inContext: anExecutionContext [
	^ GtLProfileSummaries of: self workbench
]
