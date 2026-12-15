"
I copy rule files (a .md file, or a folder of them) into the rules folder the agent kind reads (rulesFolder: .claude/rules/ for Claude Code) of the agent folder.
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
			flatCollect: [ :each | self filesOf: (anAgentFolder directory fileSystem referenceTo: each) ].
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
		ifTrue: [ #() ]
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
