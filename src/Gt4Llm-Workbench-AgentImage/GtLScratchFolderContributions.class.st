"
I turn an agent folder rendered into a scratch folder into contributions for the real agent folder.

{{gtMethod:GtLScratchFolderContributions>>#render:in:for:}} empties the scratch folder, lets a block write into it, and answers contributions; the scratch folder is deleted afterwards, also when the block fails.
- The keys of .claude/settings.json, .claude/settings.local.json and .mcp.json become key entries ({{gtClass:GtLClaudeSettingsEntry}}): one per leaf, one per list Claude Code reads element by element, and one per server of mcpServers.
- Every other file becomes a file contribution ({{gtClass:GtLAgentFileContribution}}); the folder manifests a rendering left are not part of the configuration.
- The scratch folder's path in every text becomes the agent folder's path.

A client's {{gtClass:GtLRenderedFolderConfigurationWriter}} uses me in the agent image, and the workbench image uses me when it renders the configuration parts.
"
Class {
	#name : 'GtLScratchFolderContributions',
	#superclass : 'Object',
	#instVars : [
		'origin'
	],
	#category : 'Gt4Llm-Workbench-AgentImage-Agent',
	#package : 'Gt4Llm-Workbench-AgentImage',
	#tag : 'Agent'
}

{ #category : 'instance creation' }
GtLScratchFolderContributions class >> origin: aLabel [
	^ self new setOrigin: aLabel
]

{ #category : 'accessing' }
GtLScratchFolderContributions class >> settingsPaths [
	"The JSON files of an agent folder whose keys the workbench owns one by one."

	^ GtLClaudeSettingsEntry files , {GtLClaudeSettingsEntry mcpFile}
]

{ #category : 'private' }
GtLScratchFolderContributions >> addEntriesAt: theKeys value: aValue in: aRelativePath to: theEntries [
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
				from: origin)
]

{ #category : 'private' }
GtLScratchFolderContributions >> contributionsFrom: aScratch for: anAgentDirectory [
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
								relocated: (GtLCanonicalJson readFile: aFile)
								from: aScratch
								to: anAgentDirectory) ]
				ifFalse: [ {GtLAgentFileContribution
							path: aPath
							contents: (self
									relocated: aFile contents
									from: aScratch
									to: anAgentDirectory)
							from: origin} ] ]
]

{ #category : 'private' }
GtLScratchFolderContributions >> entriesIn: aRelativePath of: aDictionary [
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
GtLScratchFolderContributions >> isOneValueAt: theKeys [
	^ (GtLClaudeSettingsListEntry isListKey: theKeys)
		or: [ theKeys size = 2 and: [ theKeys first = 'mcpServers' ] ]
]

{ #category : 'accessing' }
GtLScratchFolderContributions >> origin [
	^ origin
]

{ #category : 'private' }
GtLScratchFolderContributions >> relocated: aValue from: aScratch to: anAgentDirectory [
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

{ #category : 'rendering' }
GtLScratchFolderContributions >> render: aBlock in: aScratch for: anAgentDirectory [
	"aBlock writes an agent folder into aScratch, made empty first; answers what it wrote as contributions for anAgentDirectory. aScratch is gone afterwards."

	| theContributions |
	aScratch
		ensureDeleteAll;
		ensureCreateDirectory.
	[ aBlock value: aScratch.
	theContributions := self contributionsFrom: aScratch for: anAgentDirectory ]
		ensure: [ aScratch ensureDeleteAll ].
	^ theContributions
]

{ #category : 'initialization' }
GtLScratchFolderContributions >> setOrigin: aLabel [
	origin := aLabel
]
