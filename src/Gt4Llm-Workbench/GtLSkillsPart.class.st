"
I copy skill folders (each with its SKILL.md) into the skills folder the agent kind reads (skillsFolder: .claude/skills/<name>/ for Claude Code) of the agent folder.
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
