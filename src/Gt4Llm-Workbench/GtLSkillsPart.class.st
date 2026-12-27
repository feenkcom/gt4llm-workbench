"
I am skills copied into an agent folder: skill folders, each with its SKILL.md.

They go into the skills folder the agent kind reads (.claude/skills for Claude Code, .agents/skills for Codex).

A skill written from a Lepiter page is a {{gtClass:GtLLepiterSkillPart}}.
"
Class {
	#name : 'GtLSkillsPart',
	#superclass : 'GtLCopiedFilesPart',
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'persistence' }
GtLSkillsPart class >> jsonType [
	^ 'skills'
]

{ #category : 'testing' }
GtLSkillsPart >> isSkills [
	^ true
]

{ #category : 'accessing' }
GtLSkillsPart >> kindLabel [
	^ 'Skills'
]

{ #category : 'accessing' }
GtLSkillsPart >> targetFolderFor: anAgentKind [
	^ anAgentKind skillsFolder
]
