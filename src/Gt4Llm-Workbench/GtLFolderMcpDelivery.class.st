"
I am the MCP delivery of Claude Code through the agent folder's .mcp.json.

The command line has no MCP flag and the ACP request no server, as Claude Code and the ACP adapter read that file themselves.
- The agent image writes its own MCP server there at every start, with the name and the port it bound, and enables it ({{gtMethod:GtLFolderMcpDelivery>>#imageContributionsIn:}}); a launch never writes it. A folder without it is the Agent configuration problem of the work session ({{gtMethod:GtLFolderMcpDelivery>>#imageServerProblemIn:}}).
- Before each launch the workbench writes the run's other servers as keys of .mcp.json and enables them in .claude/settings.local.json, so that Claude in Terminal does not ask to approve them ({{gtMethod:GtLFolderMcpDelivery>>#prepareAgentFolderFor:in:}}). They are written again at every launch, also when the user removed them; a server name the folder sets itself is kept as the folder has it.
- What I write belongs to the work session's own group of the folder (`mcpDelivery/<work session>`), so work sessions that share a folder do not remove each other's servers, and Delete removes only the work session's own. Two such work sessions cannot both write a server whose name has no port, since one key would point both agents at one image: the request refuses it ({{gtMethod:GtLWorkSessionRequest>>#sharedFolderServerProblemsFor:in:}}).
- A launch on another MCP service of the image is refused ({{gtMethod:GtLFolderMcpDelivery>>#refusalOfImageServices:in:}}): the image writes only the service the agents get by default.
"
Class {
	#name : 'GtLFolderMcpDelivery',
	#superclass : 'GtLMcpDelivery',
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'form' }
GtLFolderMcpDelivery class >> formLabel [
	<gtLWorkbenchFormChoice: 30>
	^ 'The agent folder''s .mcp.json'
]

{ #category : 'persistence' }
GtLFolderMcpDelivery class >> jsonType [
	^ 'agentFolder'
]

{ #category : 'launching' }
GtLFolderMcpDelivery >> argumentsFor: aMcpConfigurationFile [
	^ #()
]

{ #category : 'launching' }
GtLFolderMcpDelivery >> enablingEntriesFor: theServerNames [
	^ {GtLClaudeSettingsListEntry
			inFile: GtLClaudeSettingsEntry localFile
			keys: #('enabledMcpjsonServers')
			value: theServerNames asArray
			from: self originLabel}
]

{ #category : 'validating' }
GtLFolderMcpDelivery >> folderServerNamesOf: theServers [
	^ (theServers reject: [ :each | each hasNamePerPort ])
		collect: [ :each | each name ]
		as: Array
]

{ #category : 'accessing' }
GtLFolderMcpDelivery >> formChoice [
	^ #agentFolder
]

{ #category : 'accessing' }
GtLFolderMcpDelivery >> groupNameOf: aWorkSession [
	"What I write for a work session is its own group of the agent folder (GtLAgentFolderRecord), so that work sessions sharing a folder do not remove each other's servers."

	^ 'mcpDelivery/' , aWorkSession name
]

{ #category : 'accessing' }
GtLFolderMcpDelivery >> groupOf: aWorkSession [
	^ aWorkSession agentFolder groupNamed: (self groupNameOf: aWorkSession)
]

{ #category : 'rendering' }
GtLFolderMcpDelivery >> imageContributionsIn: aWorkSession [
	"One record for the MCP service of the image a launch gives the agents: the key mcpServers.<name> of .mcp.json, written again at every start, and its name in enabledMcpjsonServers, with {name} and {url} where the agent image puts the name and URL of the port it bound. A launch then keeps it as the folder's own."

	^ (aWorkSession spec agentMcpServiceName
		ifNil: [ #() ]
		ifNotNil: [ :aName | {aName} ])
		collect: [ :aName | 
			| theEntries anEntry anEnabling |
			theEntries := self
					serverEntries: {'{name}' -> (GtLAgentImageMcpServer claudeEntryAt: '{url}')}
					from: self imageServerOrigin.
			anEntry := theEntries first.
			anEnabling := theEntries last.
			GtLRenderedAgentConfiguration
				imageMcpServerRecordOf: aName
				entry: (OrderedDictionary new
						at: 'file' put: anEntry file;
						at: 'keys' put: anEntry keys asArray;
						at: 'value' put: anEntry value;
						at: 'rewrittenEachRun' put: anEntry isRewrittenEachRun;
						yourself)
				enabling: (OrderedDictionary new
						at: 'file' put: anEnabling file;
						at: 'keys' put: anEnabling keys asArray;
						at: 'element' put: anEnabling value first;
						yourself)
				from: self imageServerOrigin ]
]

{ #category : 'launching' }
GtLFolderMcpDelivery >> imageServerEntriesIn: aWorkSession [
	"The keys of .mcp.json that the agent image writes for its MCP server, by the name the agent sees, or none when the agents get no service of the image."

	| aServer |
	aServer := aWorkSession spec agentMcpServiceName
			ifNil: [ ^ #() ]
			ifNotNil: [ :aName | (aWorkSession mcpServerNamed: aName) ifNil: [ ^ #() ] ].
	^ self
		serverEntries: {(aServer serverNameIn: aWorkSession) -> (aServer claudeEntryIn: aWorkSession)}
		from: self imageServerOrigin
]

{ #category : 'accessing' }
GtLFolderMcpDelivery >> imageServerOrigin [
	^ 'the agent image''s MCP services'
]

{ #category : 'validating' }
GtLFolderMcpDelivery >> imageServerProblemIn: aWorkSession [
	"The agent image writes the key mcpServers.<name> of its MCP server into .mcp.json, and a launch does not: when the key is not there, the agent would start without the image's server."

	| anEntry |
	anEntry := (self imageServerEntriesIn: aWorkSession)
			ifEmpty: [ ^ nil ]
			ifNotEmpty: [ :theEntries | theEntries first ].
	(aWorkSession agentFolder claudeSettings effectiveValueOf: anEntry)
		ifNotNil: [ ^ nil ].
	^ 'the agent folder''s .mcp.json has no MCP server ' , anEntry keys last
		, ': the agent image did not write it'
]

{ #category : 'validating' }
GtLFolderMcpDelivery >> notes [
	^ {'the agent gets its MCP servers from the agent folder''s .mcp.json, written before each launch; a server the folder names itself is kept as the folder has it'}
]

{ #category : 'accessing' }
GtLFolderMcpDelivery >> originLabel [
	^ 'MCP delivery (the agent folder''s .mcp.json)'
]

{ #category : 'launching' }
GtLFolderMcpDelivery >> prepareAgentFolderFor: aRun in: aWorkSession [
	"From the files on disk: the run's servers replace those the work session's earlier runs wrote, also when the user changed or removed them since (the strict run file is new at every run too); a server whose name the folder sets itself, which this work session never wrote, is kept as the folder has it. The MCP server of the agent image is the image's to write: the message names it, and a missing one is the Agent configuration problem (imageServerProblemIn:)."

	| theEntries theServerEntries theImageNames |
	theEntries := self settingsEntriesFor: aRun in: aWorkSession.
	theServerEntries := theEntries reject: [ :each | each isList ].
	theImageNames := ((self imageServerEntriesIn: aWorkSession)
			reject: [ :each | each isList ]) collect: [ :each | each keys last ].
	^ aWorkSession agentFolder
		updateManifest: [ | aSettings theDecisions |
			aSettings := (self groupOf: aWorkSession) claudeSettings.
			theDecisions := theServerEntries
					collect: [ :each | each -> (aSettings decisionFor: each) ].
			aSettings apply: theEntries restoringRemoved: true.
			(self prepareMessageOf: theDecisions)
				, (theImageNames
						ifEmpty: [ '' ]
						ifNotEmpty: [ '; ' , (', ' join: theImageNames) , ' (the agent image''s)' ]) ]
]

{ #category : 'launching' }
GtLFolderMcpDelivery >> prepareMessageOf: theDecisions [
	"Entry -> decision per server of the run, as the Prepare launch step says it."

	^ 'the agent folder''s .mcp.json: '
		, (theDecisions
				ifEmpty: [ 'no other server of the run' ]
				ifNotEmpty: [ ', '
						join: (theDecisions
								collect: [ :each | 
									each key keys last
										, (each value = #write
												ifTrue: [ '' ]
												ifFalse: [ each value = #blocked
														ifTrue: [ ' (not written: .mcp.json gives mcpServers another kind of value)' ]
														ifFalse: [ ' (the folder''s own, kept)' ] ]) ]) ])
]

{ #category : 'validating' }
GtLFolderMcpDelivery >> refusalOfImageServices: theNames in: aWorkSession [
	"The agent image writes the agent folder: the .mcp.json entry of its MCP service is its own, with the service the agents get by default (GtLWorkSessionSpec>>agentMcpServiceName), and a launch keeps it: a run on another service would get that one."

	| aDefault theOthers |
	aDefault := aWorkSession spec agentMcpServiceName ifNil: [ ^ nil ].
	theOthers := theNames reject: [ :each | each = aDefault ].
	theOthers ifEmpty: [ ^ nil ].
	^ 'the agent cannot get the MCP service ' , (', ' join: theOthers)
		, ': the agent image writes the agent folder''s .mcp.json with its service '
		, aDefault asString , ' only, so the agent would get ' , aDefault asString
		, '; launch on ' , aDefault asString
		, ', or deliver the MCP servers through the run''s own file ('
		, GtLStrictRunMcpDelivery formLabel , ', or ' , GtLRunMcpDelivery formLabel
		, ')'
]

{ #category : 'launching' }
GtLFolderMcpDelivery >> releaseAgentFolderOf: aWorkSession [
	| theTouched |
	theTouched := (self groupOf: aWorkSession) removeOwnedFiles.
	aWorkSession agentFolder saveManifest.
	^ theTouched
		ifEmpty: [ '' ]
		ifNotEmpty: [ 'removed its MCP servers from ' , (', ' join: theTouched) ]
]

{ #category : 'validating' }
GtLFolderMcpDelivery >> releaseIntent [
	^ ' and removes the MCP servers this work session wrote into its .mcp.json'
]

{ #category : 'launching' }
GtLFolderMcpDelivery >> sendsServersThroughAcp [
	"The adapter reads the project's .mcp.json (claude-agent-acp 0.114.0, settingSources user, project and local)."

	^ false
]

{ #category : 'launching' }
GtLFolderMcpDelivery >> serverEntries: theNamesAndEntries from: anOrigin [
	"One key mcpServers.<name> of .mcp.json per server name -> entry, rewritten at every write, and the names in enabledMcpjsonServers."

	theNamesAndEntries ifEmpty: [ ^ #() ].
	^ (theNamesAndEntries
		collect: [ :each | 
			(GtLClaudeSettingsEntry
				inFile: GtLClaudeSettingsEntry mcpFile
				keys: {'mcpServers'.
						each key}
				value: each value
				from: anOrigin)
				beRewrittenEachRun;
				yourself ]) asArray
		, (self
				enablingEntriesFor: (theNamesAndEntries collect: [ :each | each key ]) asArray)
]

{ #category : 'launching' }
GtLFolderMcpDelivery >> settingsEntriesFor: aRun in: aWorkSession [
	"A key mcpServers.<name> of .mcp.json per server of the run, by the name the agent sees, rewritten at every run, and these names in enabledMcpjsonServers. The MCP server of the agent image is not among them: the agent image writes it (imageContributionsIn:), and a launch leaves it to the image."

	^ self
		serverEntries: (((aWorkSession spec agentKind mcpServersOf: aRun in: aWorkSession)
				reject: [ :each | each key = aWorkSession spec agentMcpServiceName ])
				collect: [ :each | (each serverNameIn: aWorkSession) -> (each claudeEntryIn: aWorkSession) ])
		from: self originLabel
]

{ #category : 'testing' }
GtLFolderMcpDelivery >> writesIntoTheAgentFolder [
	^ true
]
