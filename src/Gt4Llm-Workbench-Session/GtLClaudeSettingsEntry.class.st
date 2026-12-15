"
I am one key that the workbench writes into a Claude settings file of an agent folder (.claude/settings.local.json or .claude/settings.json): my key path, my value, which is never a secret, and the part of the configuration I come from, a Claude setup for instance. I read, set and remove my key in a settings dictionary; the agent folder decides whether I may be written, and its manifest records the keys the workbench owns.
"
Class {
	#name : 'GtLClaudeSettingsEntry',
	#superclass : 'Object',
	#instVars : [
		'file',
		'keys',
		'value',
		'origin',
		'isRequired',
		'isSwitch',
		'isRewrittenEachRun'
	],
	#category : 'Gt4Llm-Workbench-Session-Agent',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'Agent'
}

{ #category : 'digests' }
GtLClaudeSettingsEntry class >> digestOf: aJsonValue [
	^ GtLAtomicFile digestOf: (NeoJSONWriter toString: aJsonValue)
]

{ #category : 'instance creation' }
GtLClaudeSettingsEntry class >> entryInFile: aRelativePath keys: theKeys value: aValue from: anOrigin [
	"A list entry for a list value at a key Claude Code reads as a list, else a key entry."

	^ ((GtLClaudeSettingsListEntry isListKey: theKeys)
		and: [ aValue isCollection
				and: [ aValue isString not and: [ aValue isDictionary not ] ] ])
		ifTrue: [ GtLClaudeSettingsListEntry
				inFile: aRelativePath
				keys: theKeys
				value: aValue asArray
				from: anOrigin ]
		ifFalse: [ self
				inFile: aRelativePath
				keys: theKeys
				value: aValue
				from: anOrigin ]
]

{ #category : 'files' }
GtLClaudeSettingsEntry class >> files [
	^ {self localFile.
		self projectFile}
]

{ #category : 'instance creation' }
GtLClaudeSettingsEntry class >> inFile: aRelativePath keys: theKeys value: aValue from: anOrigin [
	^ self new
		setFile: aRelativePath
		keys: theKeys asArray
		value: aValue
		origin: anOrigin
]

{ #category : 'values' }
GtLClaudeSettingsEntry class >> isOn: aValue [
	"How Claude Code reads a switch such as CLAUDE_CODE_USE_BEDROCK."

	aValue ifNil: [ ^ false ].
	^ #('1' 'true' 'yes' 'on') includes: aValue asString trimBoth asLowercase
]

{ #category : 'files' }
GtLClaudeSettingsEntry class >> localFile [
	"Personal settings of the folder: they win over its shared .claude/settings.json and over the user's settings."

	^ '.claude/settings.local.json'
]

{ #category : 'files' }
GtLClaudeSettingsEntry class >> mcpFile [
	"The agent folder's MCP servers, read by Claude Code and by the ACP adapter."

	^ '.mcp.json'
]

{ #category : 'files' }
GtLClaudeSettingsEntry class >> projectFile [
	^ '.claude/settings.json'
]

{ #category : 'values' }
GtLClaudeSettingsEntry class >> textOf: aJsonValue [
	^ aJsonValue isString
		ifTrue: [ aJsonValue ]
		ifFalse: [ NeoJSONWriter toString: aJsonValue ]
]

{ #category : 'values' }
GtLClaudeSettingsEntry class >> valueAt: theKeys in: aDictionary [
	"The value at a key path of a settings dictionary, or nil."

	^ theKeys
		inject: aDictionary
		into: [ :aContainer :aKey | 
			aContainer isDictionary
				ifTrue: [ aContainer at: aKey ifAbsent: [ nil ] ]
				ifFalse: [ nil ] ]
]

{ #category : 'testing' }
GtLClaudeSettingsEntry >> agreesWith: aValue [
	self isSwitch
		ifTrue: [ ^ (self class isOn: aValue) = (self class isOn: value) ].
	^ aValue = value
]

{ #category : 'writing' }
GtLClaudeSettingsEntry >> applyIn: aFolderSettings restoringRemoved: aBoolean [
	((aFolderSettings decisionFor: self) = #write
		or: [ aBoolean and: [ aFolderSettings isToRestore: self ] ])
		ifTrue: [ (aFolderSettings fileOf: self) put: self ]
]

{ #category : 'accessing' }
GtLClaudeSettingsEntry >> beRequired [
	isRequired := true
]

{ #category : 'accessing' }
GtLClaudeSettingsEntry >> beRewrittenEachRun [
	"A key a launch writes for its run, as the servers of the folder MCP delivery: once the writer owns it, it is written again even when the user changed or removed it since."

	isRewrittenEachRun := true
]

{ #category : 'accessing' }
GtLClaudeSettingsEntry >> beSwitch [
	"An on/off value: any spelling Claude Code reads as the same state agrees with mine."

	isSwitch := true
]

{ #category : 'settings dictionary' }
GtLClaudeSettingsEntry >> canBePutInto: aDictionary [
	"Every parent the dictionary already has on my key path is a dictionary, so putting me replaces none of its other values."

	| aContainer |
	aContainer := aDictionary.
	keys allButLast
		do: [ :aKey | 
			aContainer := aContainer at: aKey ifAbsent: [ ^ true ].
			aContainer isDictionary ifFalse: [ ^ false ] ].
	^ true
]

{ #category : 'deciding' }
GtLClaudeSettingsEntry >> decisionIn: aFolderSettings [
	^ aFolderSettings keyDecisionFor: self
]

{ #category : 'accessing' }
GtLClaudeSettingsEntry >> file [
	^ file
]

{ #category : 'accessing' }
GtLClaudeSettingsEntry >> fileName [
	^ (file substrings: '/') last
]

{ #category : 'copying' }
GtLClaudeSettingsEntry >> inFile: aRelativePath [
	"The same key in another settings file of the folder."

	^ (self class
		inFile: aRelativePath
		keys: keys
		value: value
		from: origin)
		setRequired: self isRequired switch: self isSwitch;
		setRewrittenEachRun: self isRewrittenEachRun;
		yourself
]

{ #category : 'testing' }
GtLClaudeSettingsEntry >> isAtKeyOf: anEntry [
	^ file = anEntry file and: [ self keyText = anEntry keyText ]
]

{ #category : 'testing' }
GtLClaudeSettingsEntry >> isFileContribution [
	"A key of a settings file that a writer of the session image contributes (GtLAgentConfigurationPlan); a whole file is a GtLAgentFileContribution."

	^ false
]

{ #category : 'testing' }
GtLClaudeSettingsEntry >> isList [
	^ false
]

{ #category : 'accessing' }
GtLClaudeSettingsEntry >> isRequired [
	"A required key decides something the setup must have, such as the provider: the folder may not set it otherwise."

	^ isRequired ifNil: [ false ]
]

{ #category : 'accessing' }
GtLClaudeSettingsEntry >> isRewrittenEachRun [
	^ isRewrittenEachRun ifNil: [ false ]
]

{ #category : 'accessing' }
GtLClaudeSettingsEntry >> isSwitch [
	^ isSwitch ifNil: [ false ]
]

{ #category : 'deciding' }
GtLClaudeSettingsEntry >> isToRestoreIn: aFolderSettings [
	^ aFolderSettings isKeyToRestore: self
]

{ #category : 'accessing' }
GtLClaudeSettingsEntry >> keyText [
	^ '.' join: keys
]

{ #category : 'accessing' }
GtLClaudeSettingsEntry >> keys [
	^ keys
]

{ #category : 'accessing' }
GtLClaudeSettingsEntry >> origin [
	^ origin
]

{ #category : 'printing' }
GtLClaudeSettingsEntry >> printOn: aStream [
	aStream
		nextPutAll: self fileName;
		nextPutAll: ': ';
		nextPutAll: self keyText;
		nextPutAll: ' = ';
		nextPutAll: self valueText
]

{ #category : 'settings dictionary' }
GtLClaudeSettingsEntry >> putInto: aDictionary [
	| aParent |
	aParent := keys allButLast
			inject: aDictionary
			into: [ :aContainer :aKey | 
				(aContainer at: aKey ifAbsent: [ nil ]) isDictionary
					ifFalse: [ aContainer at: aKey put: OrderedDictionary new ].
				aContainer at: aKey ].
	aParent at: keys last put: value
]

{ #category : 'files' }
GtLClaudeSettingsEntry >> readOrder [
	"The files Claude Code reads my key from, the winning one first: the two settings files for a settings key, my own file for another JSON file of the folder (.mcp.json)."

	^ (self class files includes: file)
		ifTrue: [ self class files ]
		ifFalse: [ {file} ]
]

{ #category : 'private' }
GtLClaudeSettingsEntry >> remove: theKeys from: aDictionary [
	| aChild |
	theKeys size = 1
		ifTrue: [ ^ aDictionary removeKey: theKeys first ifAbsent: [ nil ] ].
	aChild := aDictionary at: theKeys first ifAbsent: [ ^ nil ].
	aChild isDictionary ifFalse: [ ^ nil ].
	self remove: theKeys allButFirst from: aChild.
	aChild isEmpty ifTrue: [ aDictionary removeKey: theKeys first ]
]

{ #category : 'settings dictionary' }
GtLClaudeSettingsEntry >> removeFrom: aDictionary [
	"Containers left empty go too."

	self remove: keys from: aDictionary
]

{ #category : 'initialization' }
GtLClaudeSettingsEntry >> setFile: aRelativePath keys: theKeys value: aValue origin: anOrigin [
	file := aRelativePath.
	keys := theKeys.
	value := aValue.
	origin := anOrigin.
	isRequired := false
]

{ #category : 'private' }
GtLClaudeSettingsEntry >> setRequired: aRequiredBoolean switch: aSwitchBoolean [
	isRequired := aRequiredBoolean.
	isSwitch := aSwitchBoolean
]

{ #category : 'private' }
GtLClaudeSettingsEntry >> setRewrittenEachRun: aBoolean [
	isRewrittenEachRun := aBoolean
]

{ #category : 'reading' }
GtLClaudeSettingsEntry >> stateIn: aFolderSettings [
	^ aFolderSettings keyStateOf: self
]

{ #category : 'accessing' }
GtLClaudeSettingsEntry >> value [
	^ value
]

{ #category : 'accessing' }
GtLClaudeSettingsEntry >> valueDigest [
	^ self class digestOf: value
]

{ #category : 'settings dictionary' }
GtLClaudeSettingsEntry >> valueIn: aDictionary [
	^ keys
		inject: aDictionary
		into: [ :aContainer :aKey | 
			aContainer isDictionary
				ifTrue: [ aContainer at: aKey ifAbsent: [ nil ] ]
				ifFalse: [ nil ] ]
]

{ #category : 'accessing' }
GtLClaudeSettingsEntry >> valueText [
	^ self class textOf: value
]
