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
	^ 'Answers the profiles of the Agent Workbench: the profileName that launchWorkSession takes, what each starts (image source; for a GT release, release: the tag a work session takes now and where it comes from, the latest release on GitHub, the workbench image''s own or a fixed tag; agent, launchRunMode, where a launch without runMode runs it now, and for Claude Code the Claude folder it runs with), and isQuickStart, true for the one profile that launchWorkSession uses without a profileName and the New session form starts with. A profile names no run mode: it follows the workbench setting Preferred run mode. Starts a due look-up of the latest GT release without waiting for it.'
]

{ #category : 'accessing' }
GtLListProfilesTool >> name [
	^ 'listProfiles'
]

{ #category : 'executing' }
GtLListProfilesTool >> privatePerformToolCall: aToolCall inContext: anExecutionContext [
	"A due look-up of the latest GT release starts without waiting: the answer names the tags known now."

	self workbench refreshLatestGtRelease.
	^ GtLProfileSummaries of: self workbench
]
