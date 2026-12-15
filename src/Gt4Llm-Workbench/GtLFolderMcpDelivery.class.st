"
I leave the MCP servers to the agent folder's .mcp.json: no flag, and no server in the ACP request. Before each launch the workbench writes the run's servers there as the keys of the work session's own group of the folder (mcpDelivery/<work session>) and enables them in settings.local.json, so that Claude in Terminal does not ask to approve them; they are written again at every launch, with the current port, and a name the folder sets itself is kept. When the session image writes the folder its entry is the image's own, so a launch on another service is refused with the reason (refusalOfImageServices:in:).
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

{ #category : 'launching' }
GtLFolderMcpDelivery >> imageEntriesIn: aContext [
	"A key mcpServers.<name> of .mcp.json for the MCP service of the image a launch gives the agents, by the name with the bound port, written again at every start; its name in enabledMcpjsonServers. A launch then keeps it as the folder's own."

	^ self
		serverEntries: (aContext mcpServiceNames
				collect: [ :aName | 
					(aContext mcpServerNameOf: aName)
						-> (GtLSessionImageMcpServer claudeEntryAt: (aContext mcpUrlOf: aName)) ])
		from: 'the session image''s MCP services'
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
	"From the files on disk: the run's servers replace those the work session's earlier runs wrote, also when the user changed or removed them since (the strict run file is new at every run too); a server whose name the folder sets itself, which this work session never wrote (the session image's, for instance), is kept as the folder has it."

	| theEntries theServerEntries |
	theEntries := self settingsEntriesFor: aRun in: aWorkSession.
	theServerEntries := theEntries reject: [ :each | each isList ].
	^ aWorkSession agentFolder
		updateManifest: [ | aSettings theDecisions |
			aSettings := (self groupOf: aWorkSession) claudeSettings.
			theDecisions := theServerEntries
					collect: [ :each | each -> (aSettings decisionFor: each) ].
			aSettings apply: theEntries restoringRemoved: true.
			self prepareMessageOf: theDecisions ]
]

{ #category : 'launching' }
GtLFolderMcpDelivery >> prepareMessageOf: theDecisions [
	"Entry -> decision per server of the run, as the Prepare launch step says it."

	^ 'the agent folder''s .mcp.json: '
		, (theDecisions
				ifEmpty: [ 'no server of the run' ]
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
	"When the session image writes the agent folder, the .mcp.json entry of its MCP service is its own, with the service the agents get by default (GtLWorkSessionSpec>>agentMcpServiceName), and a launch keeps it: a run on another service would get that one."

	| aDefault theOthers |
	aDefault := (aWorkSession spec agentConfigurationSource
			folderMcpServiceNameOf: aWorkSession) ifNil: [ ^ nil ].
	theOthers := theNames reject: [ :each | each = aDefault ].
	theOthers ifEmpty: [ ^ nil ].
	^ 'the agent cannot get the MCP service ' , (', ' join: theOthers)
		, ': the session image writes the agent folder''s .mcp.json with its service '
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
	"A key mcpServers.<name> of .mcp.json per server of the run, by the name the agent sees, rewritten at every run, and these names in enabledMcpjsonServers."

	^ self
		serverEntries: ((aWorkSession spec agentKind mcpServersOf: aRun in: aWorkSession)
				collect: [ :each | (each serverNameIn: aWorkSession) -> (each claudeEntryIn: aWorkSession) ])
		from: self originLabel
]
