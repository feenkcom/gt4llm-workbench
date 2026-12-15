"
I am a key of a Claude settings file whose value is a list, such as permissions.allow or hooks.SessionStart, of which a writer owns only the elements it added, so that the elements of the user and of other writers stay. Putting me adds my missing elements at the end and leaves the others and their order alone; removing me takes out only my elements still there, by the digest per element that the writer's record keeps. GtLClaudeSettingsEntry class>>#entryInFile:keys:value:from: answers me for the keys Claude Code reads as lists.
"
Class {
	#name : 'GtLClaudeSettingsListEntry',
	#superclass : 'GtLClaudeSettingsEntry',
	#category : 'Gt4Llm-Workbench-Session-Agent',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'Agent'
}

{ #category : 'testing' }
GtLClaudeSettingsListEntry class >> isListKey: theKeys [
	"The keys whose value Claude Code reads as a list of separate elements: the hooks of an event, the permission rules, the approved servers of .mcp.json."

	(theKeys size = 2 and: [ theKeys first = 'hooks' ]) ifTrue: [ ^ true ].
	^ self listKeyPaths includes: theKeys asArray
]

{ #category : 'testing' }
GtLClaudeSettingsListEntry class >> listKeyPaths [
	^ #(#('permissions' 'allow') #('permissions' 'deny') #('permissions' 'ask') #('enabledMcpjsonServers'))
]

{ #category : 'writing' }
GtLClaudeSettingsListEntry >> applyIn: aFolderSettings restoringRemoved: aBoolean [
	(aFolderSettings decisionFor: self) = #write
		ifTrue: [ (aFolderSettings fileOf: self) putList: self restoringRemoved: aBoolean ]
]

{ #category : 'deciding' }
GtLClaudeSettingsListEntry >> decisionIn: aFolderSettings [
	^ aFolderSettings listDecisionFor: self
]

{ #category : 'accessing' }
GtLClaudeSettingsListEntry >> elementDigests [
	^ value collect: [ :each | self class digestOf: each ]
]

{ #category : 'testing' }
GtLClaudeSettingsListEntry >> isList [
	^ true
]

{ #category : 'deciding' }
GtLClaudeSettingsListEntry >> isToRestoreIn: aFolderSettings [
	^ aFolderSettings isListToRestore: self
]

{ #category : 'reading' }
GtLClaudeSettingsListEntry >> stateIn: aFolderSettings [
	^ (aFolderSettings listDecisionFor: self) = #blocked
		ifTrue: [ 'kept: the folder gives ' , self keyText
				, ' or a parent key another kind of value' ]
		ifFalse: [ (aFolderSettings fileOf: self) stateOfList: self ]
]

{ #category : 'accessing' }
GtLClaudeSettingsListEntry >> withElementsOf: aListEntry [
	"A copy of me with the elements of aListEntry I do not have, at the end."

	^ self copy
		setFile: file
		keys: keys
		value: value asArray
				, (aListEntry value asArray reject: [ :each | value includes: each ])
		origin: origin
]
