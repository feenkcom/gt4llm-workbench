"
I am one part of the configuration a work session writes into its agent folder: its instructions, rules, skills, subagents or settings.

A profile or a request lists its parts ({{gtMethod:GtLWorkSessionRequest>>#addConfigurationPart:}}), and the spec ({{gtClass:GtLWorkSessionSpec}}) records them at Create. A part does not know the agent: it asks the agent kind where its files go (CLAUDE.md and .claude/ for Claude Code, AGENTS.md and .agents/skills for Codex) and writes nothing for a kind that reads none of them, which the New session form tells as a note ({{gtMethod:GtLAgentConfigurationPart>>#notesFor:}}). A part that takes its content from a Lepiter page reads the page again in {{gtMethod:GtLAgentConfigurationPart>>#resolvedIn:}}, so an edit of the page reaches the agent folder at the next start or Refresh configuration.

The workbench image writes the parts into a scratch folder, the instructions first ({{gtMethod:GtLAgentConfigurationPart class>>#inWritingOrder:}}), as part of what {{gtClass:GtLAgentConfigurationRenderer}} renders; the agent image then writes them into the agent folder. The files a part writes are the workbench's: a file the user edited is kept, and so is an existing folder's instructions file, the folder's own or another writer's, which the parts that would write into it note ({{gtMethod:GtLAgentConfigurationPart>>#ownInstructionsFileNotesFor:}}). A subclass writes its files in {{gtMethod:GtLAgentConfigurationPart>>#writeTo:for:}} or gives keys of the Claude settings files in {{gtMethod:GtLAgentConfigurationPart>>#settingsEntries}}: {{gtClass:GtLInstructionsPart}}, {{gtClass:GtLRulesPart}}, {{gtClass:GtLSkillsPart}}, {{gtClass:GtLLepiterSkillPart}}, {{gtClass:GtLSubAgentsPart}}, {{gtClass:GtLSettingsPart}}.
"
Class {
	#name : 'GtLAgentConfigurationPart',
	#superclass : 'GtLTypedRecord',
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
	"A folder written without an agent kind (the workbench image's own, an example's) gets Claude Code's layout, as before the parts asked the kind."

	^ anAgentKindOrNil ifNil: [ GtLClaudeCodeAgentKind new ]
]

{ #category : 'validating' }
GtLAgentConfigurationPart >> notesFor: aRequest [
	"What the New session form tells about me without refusing Create."

	^ #()
]

{ #category : 'validating' }
GtLAgentConfigurationPart >> ownInstructionsFileNotesFor: aRequest [
	"The new work session's writer keeps the instructions file of the request's existing agent folder, the folder's own or another writer's, so what I would write into it is not written. A file an agent image wrote as it is now may be shared instead, when the new one writes it the same: that file has no note."

	| aPath aFolder aFile aDigest anOwner |
	aRequest agentKind ifNil: [ ^ #() ].
	aFolder := aRequest existingAgentFolder ifNil: [ ^ #() ].
	aPath := aRequest agentKind instructionsFileName.
	aFile := aFolder directory resolveString: aPath.
	aFile exists ifFalse: [ ^ #() ].
	aDigest := GtLCanonicalJson digestOfText: aFile contents.
	(aFolder imageRecords
		anySatisfy: [ :each | 
			((each dictionary at: 'files' ifAbsent: [ Dictionary new ])
				at: aPath
				ifAbsent: [ nil ]) = aDigest ]) ifTrue: [ ^ #() ].
	anOwner := aFolder records
			detect: [ :each | each ownsFile: aPath ]
			ifNone: [ ^ {'the agent folder''s own ' , aPath , ' is kept as it is: ' , self label
						, ' is not written into it'} ].
	^ {'the agent folder''s ' , aPath , ', written by ' , anOwner writtenByText
			, ', is kept as it is: ' , self label , ' is not written into it'}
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
