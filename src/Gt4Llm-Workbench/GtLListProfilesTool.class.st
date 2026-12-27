"
I am the listProfiles tool: I answer the profiles of the workbench ({{gtClass:GtLProfileSummaries}}), with the profileName launchWorkSession takes and the profile it uses without one.
"
Class {
	#name : 'GtLListProfilesTool',
	#superclass : 'GtLWorkbenchTool',
	#category : 'Gt4Llm-Workbench-WorkbenchTools',
	#package : 'Gt4Llm-Workbench',
	#tag : 'WorkbenchTools'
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
