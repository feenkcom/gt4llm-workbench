"
I am keys that a work session puts into the Claude settings files of its agent folder.

I hold a dictionary, and each of its leaves is one key of .claude/settings.json, the file shared with the project, or of .claude/settings.local.json, the personal one, when my file is #local ({{gtMethod:GtLSettingsPart>>#file:}}). A list at a key that Claude Code reads as a list (permissions.allow, the hooks of an event) adds its elements to the folder's list instead of replacing it ({{gtClass:GtLClaudeSettingsListEntry}}).

I write no file myself: the agent kind writes my entries ({{gtMethod:GtLSettingsPart>>#settingsEntries}}) together with the keys of its setup. A key the folder sets itself is kept, and the workbench removes only the keys and elements it wrote and the user left unchanged. An agent kind without Claude settings files (Codex) gets nothing, and the New session form says so in a note.
"
Class {
	#name : 'GtLSettingsPart',
	#superclass : 'GtLAgentConfigurationPart',
	#instVars : [
		'settings',
		'file'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'persistence' }
GtLSettingsPart class >> jsonType [
	^ 'settings'
]

{ #category : 'instance creation' }
GtLSettingsPart class >> settings: aDictionary [
	^ self new settings: aDictionary
]

{ #category : 'private' }
GtLSettingsPart >> addEntriesOf: aDictionary at: thePrefix to: theEntries [
	aDictionary
		keysAndValuesDo: [ :aKey :aValue | 
			| theKeys |
			theKeys := thePrefix , {aKey}.
			(aValue isDictionary and: [ aValue notEmpty ])
				ifTrue: [ self
						addEntriesOf: aValue
						at: theKeys
						to: theEntries ]
				ifFalse: [ theEntries
						add: (GtLClaudeSettingsEntry
								entryInFile: self settingsFile
								keys: theKeys
								value: aValue
								from: self label) ] ]
]

{ #category : 'accessing' }
GtLSettingsPart >> file [
	"#project (.claude/settings.json, the default) or #local (.claude/settings.local.json)."

	^ file ifNil: [ #project ]
]

{ #category : 'accessing' }
GtLSettingsPart >> file: aSymbol [
	file := aSymbol ifNotNil: [ aSymbol asSymbol ]
]

{ #category : 'accessing' }
GtLSettingsPart >> label [
	^ 'Settings (' , (', ' join: self settings keys) , ')'
		, (self file = #local ifTrue: [ ' in settings.local.json' ] ifFalse: [ '' ])
]

{ #category : 'validating' }
GtLSettingsPart >> notesFor: aRequest [
	^ (aRequest agentKind notNil
		and: [ aRequest agentKind settingsFilesFolder isNil ])
		ifTrue: [ {aRequest agentKind label , ' reads no ' , self settingsFile , ': '
					, self label , ' is not written into its agent folder'} ]
		ifFalse: [ #() ]
]

{ #category : 'validating' }
GtLSettingsPart >> problemsFor: aContext [
	^ (#(#project #local) includes: self file)
		ifTrue: [ #() ]
		ifFalse: [ {'the settings part''s file ' , self file printString
					, ' is unknown: it is #project (.claude/settings.json) or #local (.claude/settings.local.json)'} ]
]

{ #category : 'persistence' }
GtLSettingsPart >> readSpecParameters: aDictionary [
	"An older record has no file: its keys go into the project file, as before."

	settings := aDictionary at: 'settings' ifAbsent: [ OrderedDictionary new ].
	self file: (aDictionary at: 'file' ifAbsent: [ nil ])
]

{ #category : 'accessing' }
GtLSettingsPart >> settings [
	^ settings ifNil: [ OrderedDictionary new ]
]

{ #category : 'accessing' }
GtLSettingsPart >> settings: aDictionary [
	settings := aDictionary
]

{ #category : 'settings files' }
GtLSettingsPart >> settingsEntries [
	"One entry per leaf of my settings, in my settings file; a list a Claude settings key holds as a list gives one list entry."

	| theEntries |
	theEntries := OrderedCollection new.
	self
		addEntriesOf: self settings
		at: #()
		to: theEntries.
	^ theEntries asArray
]

{ #category : 'settings files' }
GtLSettingsPart >> settingsFile [
	^ self file = #local
		ifTrue: [ GtLClaudeSettingsEntry localFile ]
		ifFalse: [ GtLClaudeSettingsEntry projectFile ]
]

{ #category : 'persistence' }
GtLSettingsPart >> writeSpecParametersTo: aDictionary [
	"The file only when it is not the default, so the records and the configuration digest of earlier parts stay as they were."

	aDictionary at: 'settings' put: self settings.
	self file = #project
		ifFalse: [ aDictionary at: 'file' put: self file asString ]
]

{ #category : 'writing' }
GtLSettingsPart >> writeTo: anAgentFolder for: anAgentKind [
	"My keys are settings entries, which the agent kind writes with those of its setup."

	^ nil
]
