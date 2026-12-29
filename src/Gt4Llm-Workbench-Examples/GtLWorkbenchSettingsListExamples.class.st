"
I test how a writer of an agent folder owns the elements of list-valued Claude settings keys one by one, beside the folder's own elements.

A list-valued key, such as permissions.allow, `hooks.<event>` or enabledMcpjsonServers, is shared with the user: a writer adds only the elements the folder lacks, and the manifest records a digest of each one it added ({{gtClass:GtLClaudeSettingsListEntry}}, {{gtMethod:GtLAgentFolder>>#writeSettingsEntries:}}). My examples, on agent folders in a memory file system and in-memory workbenches, cover:
- adding and removing only the writer's own elements, in their order, and keeping a key that holds something else than a list ({{gtMethod:GtLWorkbenchSettingsListExamples>>#listEntryAddsOnlyMissingElements}})
- an element two writers want, which stays until neither does, and one the user removed, which comes back only at Refresh configuration ({{gtMethod:GtLWorkbenchSettingsListExamples>>#anElementTwoWritersWantStaysUntilNeitherDoes}})
- the groups of a folder ({{gtMethod:GtLAgentFolder>>#groupNamed:}}, each a {{gtClass:GtLAgentFolderRecord}}), which own their keys apart from the configuration and from each other
- a stale manifest, which is never saved over ({{gtMethod:GtLWorkbenchSettingsListExamples>>#aStaleManifestIsNeverSavedOver}})

{{gtExample:GtLWorkbenchSettingsListExamples>>#listEntryAddsOnlyMissingElements|codeExpanded=false|previewExpanded=true|previewShow=#gtClaudeSettingsFor:|previewHeight=150}}
"
Class {
	#name : 'GtLWorkbenchSettingsListExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Agent',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Agent'
}

{ #category : 'examples' }
GtLWorkbenchSettingsListExamples >> aStaleManifestIsNeverSavedOver [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.3 agent-workbench/request-9.5 an agent folder that read its manifest before another writer saved it refuses to save over it, so no writer''s records are lost; a write through updateManifest: reads it again first and keeps both'>
	| aDirectory aStale anOther anError |
	aDirectory := (FileSystem memory / 'agent') ensureCreateDirectory.
	aStale := GtLAgentFolder directory: aDirectory.
	aStale
		updateManifest: [ (aStale groupNamed: 'first')
				writeSettingsEntries: (self serverEntriesNamed: 'client' port: 8300) ].
	anOther := GtLAgentFolder directory: aDirectory.
	anOther
		updateManifest: [ (anOther groupNamed: 'second')
				writeSettingsEntries: (self serverEntriesNamed: 'other' port: 8301) ].
	anError := [ aStale saveManifest.
		nil ] on: Error do: [ :each | each ].
	self
		assert: anError messageText
		equals: 'the manifest /agent/.gtl-workbench.json changed on disk since it was read: read it again before writing'.
	aStale
		updateManifest: [ (aStale groupNamed: 'first')
				writeSettingsEntries: (self serverEntriesNamed: 'client' port: 8302) ].
	self
		assert: (GtLAgentFolder directory: aDirectory) groupNames
		equals: #('first' 'second').
	self
		assert: ((((GtLCanonicalJson readFile: aDirectory / '.mcp.json') at: 'mcpServers')
				at: 'client') at: 'url')
		equals: 'http://localhost:8302/'.
	^ aStale
]

{ #category : 'fixtures' }
GtLWorkbenchSettingsListExamples >> allow: theRules [
	^ OrderedDictionary new
		at: 'permissions'
			put: (OrderedDictionary new
					at: 'allow' put: theRules;
					yourself);
		yourself
]

{ #category : 'fixtures' }
GtLWorkbenchSettingsListExamples >> allowEntry: theRules [
	^ GtLClaudeSettingsEntry
		entryInFile: GtLClaudeSettingsEntry localFile
		keys: #('permissions' 'allow')
		value: theRules
		from: 'an example part'
]

{ #category : 'examples' }
GtLWorkbenchSettingsListExamples >> anElementTwoWritersWantStaysUntilNeitherDoes [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-7.2 when two writers of an agent folder want an equal list element, the second, finding it added by the first, owns it too: it stays while either still wants it, and goes when neither does; an element the user had stays the user''s'>
	| aFolder aFirst aSecond anAllowed |
	aFolder := self folderWithLocal: (self allow: #('Read')).
	aFirst := aFolder groupNamed: 'first'.
	aSecond := aFolder groupNamed: 'second'.
	aFirst writeSettingsEntries: {self allowEntry: #('mcp__shared__*' 'Read')}.
	aSecond writeSettingsEntries: {self allowEntry: #('mcp__shared__*' 'Read')}.
	anAllowed := [ (((self localSettingsOf: aFolder) at: 'permissions') at: 'allow')
			asArray ].
	self assert: anAllowed value equals: #('Read' 'mcp__shared__*').
	aFirst writeSettingsEntries: #().
	self assert: anAllowed value equals: #('Read' 'mcp__shared__*').
	self
		assert: (aSecond claudeSettings stateOf: (self allowEntry: #('mcp__shared__*')))
		equals: '1 as the workbench added it'.
	aSecond writeSettingsEntries: #().
	self assert: anAllowed value equals: #('Read').
	^ aFolder
]

{ #category : 'fixtures' }
GtLWorkbenchSettingsListExamples >> commandHook: aCommand [
	"One matcher group of a hook event, as Claude Code's settings hold it."

	^ OrderedDictionary new
		at: 'hooks'
			put: {OrderedDictionary new
						at: 'type' put: 'command';
						at: 'command' put: aCommand;
						yourself};
		yourself
]

{ #category : 'examples' }
GtLWorkbenchSettingsListExamples >> elementTheUserRemovedComesBackOnlyWhenRestoring [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-7.2 an element the user removed after the workbench added it stays removed when the configuration is written again, and comes back when restoring (Refresh configuration); a list the workbench emptied goes'>
	| aFolder anEntry aJson |
	aFolder := self folderWithLocal: OrderedDictionary new.
	anEntry := self allowEntry: #('mcp__gt__*' 'mcp__worker__*').
	aFolder writeSettingsEntries: {anEntry}.
	aJson := self localSettingsOf: aFolder.
	(aJson at: 'permissions') at: 'allow' put: #('mcp__gt__*').
	GtLCanonicalJson
		write: aJson
		toFile: aFolder directory / '.claude' / 'settings.local.json'.
	aFolder writeSettingsEntries: {anEntry}.
	self
		assert: (((self localSettingsOf: aFolder) at: 'permissions') at: 'allow') asArray
		equals: #('mcp__gt__*').
	self
		assert: (aFolder claudeSettings stateOf: anEntry)
		equals: '1 as the workbench added it, 1 removed since the workbench added it'.
	aFolder claudeSettings apply: {anEntry} restoringRemoved: true.
	self
		assert: (((self localSettingsOf: aFolder) at: 'permissions') at: 'allow') asArray
		equals: #('mcp__gt__*' 'mcp__worker__*').
	aFolder writeSettingsEntries: #().
	self assert: (self localSettingsOf: aFolder) isEmpty.
	^ aFolder
]

{ #category : 'fixtures' }
GtLWorkbenchSettingsListExamples >> folderWithLocal: aDictionary [
	"An agent folder in memory whose .claude/settings.local.json holds aDictionary."

	| aDirectory |
	aDirectory := (FileSystem memory / 'agent') ensureCreateDirectory.
	(aDirectory / '.claude') ensureCreateDirectory.
	GtLCanonicalJson
		write: aDictionary
		toFile: aDirectory / '.claude' / 'settings.local.json'.
	^ GtLAgentFolder directory: aDirectory
]

{ #category : 'examples' }
GtLWorkbenchSettingsListExamples >> groupAndConfigurationKeepEachOthersKeys [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.3 agent-workbench/request-9.5 a group of the agent folder (another writer, such as the folder MCP delivery or a worker export) owns its keys and list elements in its own section of the manifest: writing the configuration never removes them, writing a group never removes the configuration''s nor another group''s, and each group removes only its own'>
	| aFolder aFirst aSecond theEnabled theServers |
	aFolder := GtLAgentFolder
			directory: (FileSystem memory / 'agent') ensureCreateDirectory.
	aFirst := aFolder groupNamed: 'first'.
	aSecond := aFolder groupNamed: 'second'.
	aFirst writeSettingsEntries: (self serverEntriesNamed: 'client' port: 8300).
	aSecond writeSettingsEntries: (self serverEntriesNamed: 'other' port: 8301).
	aFolder
		writeSettingsEntries: {GtLClaudeSettingsEntry
					inFile: GtLClaudeSettingsEntry localFile
					keys: #('env' 'CLIENT_FLAG')
					value: '1'
					from: 'an example part'}.
	aFolder saveManifest.
	theEnabled := [ ((GtLCanonicalJson
			readFile: aFolder directory / '.claude' / 'settings.local.json')
			at: 'enabledMcpjsonServers'
			ifAbsent: [ #() ]) asArray ].
	theServers := [ ((GtLCanonicalJson readFile: aFolder directory / '.mcp.json')
			at: 'mcpServers') keys asArray ].
	self assert: theServers value equals: #('client' 'other').
	self assert: theEnabled value equals: #('client' 'other').
	self assert: aFolder groupNames equals: #('first' 'second').
	aFolder writeSettingsEntries: #().
	self assert: theEnabled value equals: #('client' 'other').
	aFirst writeSettingsEntries: #().
	self assert: theServers value equals: #('other').
	self assert: theEnabled value equals: #('other').
	aSecond writeSettingsEntries: #().
	aFolder saveManifest.
	self assert: aFolder groupNames isEmpty.
	self assert: (aFolder directory / '.mcp.json') exists not.
	self assert: (aFolder directory / '.claude' / 'settings.local.json') exists not.
	^ aFolder
]

{ #category : 'examples' }
GtLWorkbenchSettingsListExamples >> listEntryAddsOnlyMissingElements [
	<gtExample>
	<return: #GtLAgentFolder>
	<gtLRequirement: 'agent-workbench/request-7.2 a list-valued key gets only the elements the folder lacks, at the end, and the manifest records a digest per element the workbench added; the folder''s own elements, also one the workbench wants too, stay the folder''s'>
	| aFolder anEntry |
	aFolder := self folderWithLocal: (self allow: #('Bash(ls:*)' 'mcp__gt__*')).
	anEntry := self allowEntry: #('mcp__gt__*' 'mcp__worker__*').
	self assert: anEntry isList.
	aFolder writeSettingsEntries: {anEntry}.
	self
		assert: (((self localSettingsOf: aFolder) at: 'permissions') at: 'allow') asArray
		equals: #('Bash(ls:*)' 'mcp__gt__*' 'mcp__worker__*').
	self
		assert: ((aFolder listElements at: '.claude/settings.local.json')
				at: 'permissions.allow')
		equals: (OrderedDictionary new
				at: 'keys' put: #('permissions' 'allow');
				at: 'digests' put: {GtLClaudeSettingsEntry digestOf: 'mcp__worker__*'};
				yourself).
	self assert: aFolder settingsKeys isEmpty.
	self
		assert: (aFolder claudeSettings stateOf: anEntry)
		equals: '1 in the folder already, 1 as the workbench added it'.
	^ aFolder
]

{ #category : 'examples' }
GtLWorkbenchSettingsListExamples >> listEntryRemovesOnlyItsOwnElements [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-7.2 when no part wants the list any more, only the elements the workbench added go: the folder''s own and those the user added later stay, in their order'>
	| aFolder aJson |
	aFolder := self listEntryAddsOnlyMissingElements.
	aJson := self localSettingsOf: aFolder.
	(aJson at: 'permissions')
		at: 'allow'
		put: ((aJson at: 'permissions') at: 'allow') , #('Read').
	GtLCanonicalJson
		write: aJson
		toFile: aFolder directory / '.claude' / 'settings.local.json'.
	aFolder writeSettingsEntries: #().
	self
		assert: (((self localSettingsOf: aFolder) at: 'permissions') at: 'allow') asArray
		equals: #('Bash(ls:*)' 'mcp__gt__*' 'Read').
	self assert: aFolder listElements isEmpty.
	^ aFolder
]

{ #category : 'examples' }
GtLWorkbenchSettingsListExamples >> listOfAnotherKindIsKept [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-7.2 a folder whose key holds something else than a list keeps it: the list entry is not written, and its state says why'>
	| aFolder anEntry |
	aFolder := self
			folderWithLocal: (OrderedDictionary new
					at: 'enabledMcpjsonServers' put: 'all';
					yourself).
	anEntry := GtLClaudeSettingsEntry
			entryInFile: GtLClaudeSettingsEntry localFile
			keys: #('enabledMcpjsonServers')
			value: #('gt-image')
			from: 'an example'.
	aFolder writeSettingsEntries: {anEntry}.
	self
		assert: ((self localSettingsOf: aFolder) at: 'enabledMcpjsonServers')
		equals: 'all'.
	self
		assert: (aFolder claudeSettings stateOf: anEntry)
		equals: 'kept: the folder gives enabledMcpjsonServers or a parent key another kind of value'.
	^ aFolder
]

{ #category : 'fixtures' }
GtLWorkbenchSettingsListExamples >> localSettingsOf: anAgentFolder [
	^ GtLCanonicalJson
		readFile: anAgentFolder directory / '.claude' / 'settings.local.json'
]

{ #category : 'examples' }
GtLWorkbenchSettingsListExamples >> refreshRestoresAnElementTheUserRemoved [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-7.2 Refresh configuration finds an element of a settings part''s list that the user removed and the agent image writes it again, after its dry run said so'>
	| anExamples aWorkbench aRequest aWorkSession aFile aJson aRefresh aPlan |
	anExamples := GtLWorkbenchExamples new.
	aWorkbench := anExamples memoryWorkbench.
	aRequest := anExamples requestIn: aWorkbench.
	aRequest draftSpec configurationParts
		add: (GtLSettingsPart settings: (self allow: #('mcp__client__*'))).
	aWorkSession := GtLWorkbenchAgentImageConfigurationExamples new
			answeringRefreshes: (GtLWorkbenchClaudeSettingsExamples new create: aRequest).
	aFile := aWorkSession agentFolder directory / '.claude' / 'settings.json'.
	aJson := GtLCanonicalJson readFile: aFile.
	(aJson at: 'permissions') at: 'allow' put: #().
	GtLCanonicalJson write: aJson toFile: aFile.
	aRefresh := GtLWorkbenchExamples new refreshActionOf: aWorkSession.
	aPlan := aRefresh plan.
	aRefresh confirm: aPlan.
	self assert: aPlan isDone description: [ aPlan summary ].
	self
		assert: (aPlan steps second message includesSubstring: 'permissions.allow').
	self
		assert: (((GtLCanonicalJson readFile: aFile) at: 'permissions') at: 'allow') asArray
		equals: #('mcp__client__*').
	^ aWorkSession
]

{ #category : 'fixtures' }
GtLWorkbenchSettingsListExamples >> serverEntriesNamed: aName port: aPort [
	"The keys a folder MCP delivery writes for one server."

	^ {GtLClaudeSettingsEntry
			inFile: GtLClaudeSettingsEntry mcpFile
			keys: {'mcpServers'.
					aName}
			value: (GtLWorkbenchExamples new
					httpEntryAt: 'http://localhost:' , aPort printString , '/')
			from: 'an example group'.
		GtLClaudeSettingsListEntry
			inFile: GtLClaudeSettingsEntry localFile
			keys: #('enabledMcpjsonServers')
			value: {aName}
			from: 'an example group'}
]

{ #category : 'examples' }
GtLWorkbenchSettingsListExamples >> settingsPartListsJoinTheUsersFolderElementByElement [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-7.2 a settings part''s hooks of an event and permission rules join those of the user''s own folder, beside the workbench''s registry hooks; deleting the last work session takes out only the part''s elements and the workbench''s hooks'>
	| aWorkbench aFolder aClientHook aUserHook aRequest aWorkSession aJson |
	aWorkbench := GtLWorkbenchClaudeSettingsExamples new bedrockWorkbench.
	aFolder := aWorkbench layout root fileSystem / 'projects' / 'my-agent'.
	(aFolder / '.claude') ensureCreateDirectory.
	aUserHook := self commandHook: 'echo user'.
	aClientHook := self commandHook: 'client-start.sh'.
	GtLCanonicalJson
		write: ((self allow: #('Bash(git:*)'))
				at: 'hooks'
					put: (OrderedDictionary new
							at: 'SessionStart' put: {aUserHook};
							yourself);
				yourself)
		toFile: aFolder / '.claude' / 'settings.json'.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	aRequest useExistingAgentFolder: aFolder fullName.
	aRequest draftSpec configurationParts
		add: (GtLSettingsPart
				settings: ((self allow: #('mcp__client__*'))
						at: 'hooks'
							put: (OrderedDictionary new
									at: 'SessionStart' put: {aClientHook};
									yourself);
						yourself)).
	aWorkSession := GtLWorkbenchClaudeSettingsExamples new create: aRequest.
	aJson := GtLCanonicalJson readFile: aFolder / '.claude' / 'settings.json'.
	self
		assert: ((aJson at: 'permissions') at: 'allow') asArray
		equals: #('Bash(git:*)' 'mcp__client__*').
	self assert: ((aJson at: 'hooks') at: 'SessionStart') first equals: aUserHook.
	self assert: (((aJson at: 'hooks') at: 'SessionStart') includes: aClientHook).
	self assert: ((aJson at: 'hooks') at: 'SessionStart') size equals: 3.
	self assert: aWorkSession stopAgent isDone.
	self assert: aWorkSession stopImage isDone.
	self assert: aWorkSession delete isDone.
	self
		assert: (GtLCanonicalJson readFile: aFolder / '.claude' / 'settings.json')
		equals: ((self allow: #('Bash(git:*)'))
				at: 'hooks'
					put: (OrderedDictionary new
							at: 'SessionStart' put: {aUserHook};
							yourself);
				yourself).
	^ aFolder
]
