"
I am one optional part of an agent folder configuration (instructions, rules, skills, Lepiter skills, sub-agents, settings). Profiles select parts; each agent kind maps them to its own files.
"
Class {
	#name : 'GtLAgentConfigurationPart',
	#superclass : 'GtLWorkbenchStrategy',
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'writing' }
GtLAgentConfigurationPart class >> inWritingOrder: theParts [
	"The instructions first, so that a kind that writes rules as sections of the instructions file (Codex) appends them to it, whatever the order of the parts."

	^ (theParts select: [ :each | each isInstructions ])
		, (theParts reject: [ :each | each isInstructions ])
]

{ #category : 'testing' }
GtLAgentConfigurationPart class >> isAbstract [
	^ self == GtLAgentConfigurationPart
]

{ #category : 'persistence' }
GtLAgentConfigurationPart class >> jsonRole [
	^ #configurationPart
]

{ #category : 'testing' }
GtLAgentConfigurationPart >> isInstructions [
	^ false
]

{ #category : 'testing' }
GtLAgentConfigurationPart >> isSkills [
	^ false
]

{ #category : 'writing' }
GtLAgentConfigurationPart >> kindWritingInto: anAgentKindOrNil [
	"A folder written without an agent kind (the manager's own, an example's) gets Claude Code's layout, as before the parts asked the kind."

	^ anAgentKindOrNil ifNil: [ GtLClaudeCodeAgentKind new ]
]

{ #category : 'validating' }
GtLAgentConfigurationPart >> notesFor: aRequest [
	"What the New session form tells about me without refusing Create."

	^ #()
]

{ #category : 'resolving' }
GtLAgentConfigurationPart >> resolvedIn: aDatabase [
	"The part as a spec records it at Create; a part that takes its content from elsewhere answers a copy with that content."

	^ self

]

{ #category : 'settings files' }
GtLAgentConfigurationPart >> settingsEntries [
	"The keys I want in the agent folder's Claude settings files; the agent kind writes them with those of its setup."

	^ #()
]

{ #category : 'writing' }
GtLAgentConfigurationPart >> writeTo: anAgentFolder for: anAgentKind [
	"Answers the file written, or nil when an existing file the workbench does not own was kept."

	^ self subclassResponsibility
]
