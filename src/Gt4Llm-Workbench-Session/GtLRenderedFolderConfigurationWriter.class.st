"
I let a writer render a whole agent folder as it would without the workbench (renderInto:context:), into a fresh scratch folder, and turn what it wrote into contributions: the keys of .claude/settings.json, .claude/settings.local.json and .mcp.json become key entries (leaves; a list Claude Code reads element by element, and one server of mcpServers, are one entry), every other file a file contribution. Occurrences of the scratch folder's path in the texts become the agent folder's path. The scratch folder is gone afterwards.
"
Class {
	#name : 'GtLRenderedFolderConfigurationWriter',
	#superclass : 'GtLImageAgentConfigurationWriter',
	#category : 'Gt4Llm-Workbench-Session-Agent',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'Agent'
}

{ #category : 'testing' }
GtLRenderedFolderConfigurationWriter class >> isAbstract [
	^ self == GtLRenderedFolderConfigurationWriter
]

{ #category : 'accessing' }
GtLRenderedFolderConfigurationWriter class >> settingsPaths [
	"The JSON files of an agent folder whose keys the workbench owns one by one."

	^ GtLClaudeSettingsEntry files , {GtLClaudeSettingsEntry mcpFile}
]

{ #category : 'private' }
GtLRenderedFolderConfigurationWriter >> addEntriesAt: theKeys value: aValue in: aRelativePath to: theEntries [
	"A leaf, a list Claude Code reads element by element, or one server of mcpServers is one entry; any other dictionary gives one entry per key."

	(aValue isDictionary
		and: [ aValue notEmpty and: [ (self isOneValueAt: theKeys) not ] ])
		ifTrue: [ ^ aValue
				keysAndValuesDo: [ :aKey :aChild | 
					self
						addEntriesAt: theKeys , {aKey}
						value: aChild
						in: aRelativePath
						to: theEntries ] ].
	theEntries
		add: (GtLClaudeSettingsEntry
				entryInFile: aRelativePath
				keys: theKeys
				value: aValue
				from: self label)
]

{ #category : 'private' }
GtLRenderedFolderConfigurationWriter >> contributionsFrom: aScratch for: anAgentDirectory [
	"Settings files become key entries, other files file contributions, in the order of their paths; a manifest a rendering left is not the configuration."

	| theFiles |
	theFiles := (aScratch allFiles
			reject: [ :each | 
				{GtLAgentFolder manifestFileName.
					GtLImageAgentFolderRecord fileName} includes: each basename ])
			asSortedCollection: [ :a :b | a fullName < b fullName ].
	^ theFiles
		flatCollect: [ :aFile | 
			| aPath |
			aPath := (aFile path relativeTo: aScratch path) pathString.
			(self class settingsPaths includes: aPath)
				ifTrue: [ self
						entriesIn: aPath
						of: (self
								relocated: (GtLAtomicFile on: aFile) readJson
								from: aScratch
								to: anAgentDirectory) ]
				ifFalse: [ {GtLAgentFileContribution
							path: aPath
							contents: (self
									relocated: aFile contents
									from: aScratch
									to: anAgentDirectory)
							from: self label} ] ]
]

{ #category : 'writing' }
GtLRenderedFolderConfigurationWriter >> contributionsIn: aContext [
	| aScratch |
	aScratch := aContext scratchDirectory.
	aScratch
		ensureDeleteAll;
		ensureCreateDirectory.
	^ [ self renderInto: aScratch context: aContext.
	self contributionsFrom: aScratch for: aContext agentFolder directory ]
		ensure: [ aScratch ensureDeleteAll ]
]

{ #category : 'private' }
GtLRenderedFolderConfigurationWriter >> entriesIn: aRelativePath of: aDictionary [
	| theEntries |
	theEntries := OrderedCollection new.
	aDictionary
		keysAndValuesDo: [ :aKey :aValue | 
			self
				addEntriesAt: {aKey}
				value: aValue
				in: aRelativePath
				to: theEntries ].
	^ theEntries asArray
]

{ #category : 'private' }
GtLRenderedFolderConfigurationWriter >> isOneValueAt: theKeys [
	^ (GtLClaudeSettingsListEntry isListKey: theKeys)
		or: [ theKeys size = 2 and: [ theKeys first = 'mcpServers' ] ]
]

{ #category : 'private' }
GtLRenderedFolderConfigurationWriter >> relocated: aValue from: aScratch to: anAgentDirectory [
	"aValue with the scratch folder's path replaced by the agent folder's, in a text and in every text of a JSON value."

	aValue isString
		ifTrue: [ ^ aValue copyReplaceAll: aScratch fullName with: anAgentDirectory fullName ].
	aValue isDictionary
		ifTrue: [ ^ aValue
				collect: [ :each | 
					self
						relocated: each
						from: aScratch
						to: anAgentDirectory ] ].
	aValue isArray
		ifTrue: [ ^ aValue
				collect: [ :each | 
					self
						relocated: each
						from: aScratch
						to: anAgentDirectory ] ].
	^ aValue
]

{ #category : 'writing' }
GtLRenderedFolderConfigurationWriter >> renderInto: aDirectory context: aContext [
	"Writes the agent folder as I would write it alone, into aDirectory, an empty folder."

	^ self subclassResponsibility
]
