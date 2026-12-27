"
I am the rules of an agent folder: rule files (a .md file, or a folder of them) that the agent reads besides its instructions.

For Claude Code I copy them into .claude/rules, the rules folder of the agent kind ({{gtMethod:GtLAgentKind>>#rulesFolder}}). Codex reads no rule files ({{gtMethod:GtLAgentKind>>#writesRulesIntoInstructions}}), so for it I append one section per rule file, titled by the file's name, to AGENTS.md after the instructions part wrote it ({{gtMethod:GtLRulesPart>>#appendSectionsTo:for:}}). In an existing agent folder whose AGENTS.md is the user's own, that file is kept as it is, so my sections are not written, and the New session form notes it.
"
Class {
	#name : 'GtLRulesPart',
	#superclass : 'GtLCopiedFilesPart',
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'persistence' }
GtLRulesPart class >> jsonType [
	^ 'rules'
]

{ #category : 'writing' }
GtLRulesPart >> appendSectionsTo: anAgentFolder for: anAgentKind [
	"After what the instructions part wrote (the parts are written instructions first, GtLAgentConfigurationPart class>>inWritingOrder:): one section per rule file, titled by its name. Answers the instructions file, or nil when there is no rule or the file is the folder's own."

	| theFiles aPath aFile |
	theFiles := self sources
			flatCollect: [ :each | self filesOf: (anAgentFolder sourceReferenceTo: each) ].
	theFiles ifEmpty: [ ^ nil ].
	aPath := anAgentKind instructionsFileName.
	aFile := anAgentFolder directory resolveString: aPath.
	^ anAgentFolder
		writeOwnedFile: aPath
		contents: (aFile exists ifTrue: [ aFile contents ] ifFalse: [ '' ])
				, (self sectionsTextOf: theFiles)
]

{ #category : 'accessing' }
GtLRulesPart >> kindLabel [
	^ 'Rules'
]

{ #category : 'validating' }
GtLRulesPart >> notesFor: aRequest [
	^ (aRequest agentKind notNil
		and: [ aRequest agentKind writesRulesIntoInstructions ])
		ifTrue: [ self ownInstructionsFileNotesFor: aRequest ]
		ifFalse: [ super notesFor: aRequest ]
]

{ #category : 'writing' }
GtLRulesPart >> sectionsTextOf: theFiles [
	^ String
		streamContents: [ :aStream | 
			aStream
				lf;
				lf;
				nextPutAll: '# Rules'.
			theFiles
				do: [ :each | 
					aStream
						lf;
						lf;
						nextPutAll: '## ';
						nextPutAll: each basenameWithoutExtension;
						lf;
						lf;
						nextPutAll: each contents withUnixLineEndings trimRight ].
			aStream lf ]
]

{ #category : 'accessing' }
GtLRulesPart >> targetFolderFor: anAgentKind [
	^ anAgentKind rulesFolder
]

{ #category : 'writing' }
GtLRulesPart >> writeTo: anAgentFolder for: anAgentKind [
	"Rule files into the kind's rules folder, or, for a kind that reads rules in its instructions file, sections appended to that file."

	| aKind |
	aKind := self kindWritingInto: anAgentKind.
	^ aKind writesRulesIntoInstructions
		ifTrue: [ self appendSectionsTo: anAgentFolder for: aKind ]
		ifFalse: [ super writeTo: anAgentFolder for: anAgentKind ]
]
