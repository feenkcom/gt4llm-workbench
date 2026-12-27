"
I am sub-agent definitions copied into an agent folder.

They are .md files, or a folder of them, copied into the sub-agents folder the agent kind reads (.claude/agents for Claude Code).

Codex has no such folder: it gets nothing, and the New session form says so in a note.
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
