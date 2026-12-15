"
I copy sub-agent definitions (a .md file, or a folder of them) into the sub-agents folder the agent kind reads (subAgentsFolder: .claude/agents/ for Claude Code) of the agent folder; an agent kind without sub-agents gets nothing, and a note says so.
"
Class {
	#name : 'GtLSubAgentsPart',
	#superclass : 'GtLCopiedFilesPart',
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'persistence' }
GtLSubAgentsPart class >> jsonType [
	^ 'subAgents'
]

{ #category : 'accessing' }
GtLSubAgentsPart >> kindLabel [
	^ 'Sub-agents'
]

{ #category : 'accessing' }
GtLSubAgentsPart >> targetFolderFor: anAgentKind [
	^ anAgentKind subAgentsFolder
]
