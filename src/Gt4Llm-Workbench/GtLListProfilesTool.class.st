"
I am the listProfiles MCP tool: I answer the workbench's profiles, the names launchWorkSession takes.
"
Class {
	#name : 'GtLListProfilesTool',
	#superclass : 'GtLWorkbenchTool',
	#category : 'Gt4Llm-Workbench-Manager',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Manager'
}

{ #category : 'accessing' }
GtLListProfilesTool >> description [
	^ 'Answers the profiles of the Agent Workbench: the profileName that launchWorkSession takes, what each starts (image source, agent and its runMode, and for Claude Code the Claude folder it runs with) and which one launchWorkSession uses without a profileName.'
]

{ #category : 'accessing' }
GtLListProfilesTool >> name [
	^ 'listProfiles'
]

{ #category : 'executing' }
GtLListProfilesTool >> privatePerformToolCall: aToolCall inContext: anExecutionContext [
	^ GtLProfileSummaries of: self workbench
]
