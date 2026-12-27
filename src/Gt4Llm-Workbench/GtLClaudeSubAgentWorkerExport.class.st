"
I am the worker export that gives a Claude Code controlling agent one sub-agent per ready worker.

I write `.claude/agents/<server name>.md` into the controlling agent's folder, with the worker's MCP server inline at its URL, and allow that server's tools in .claude/settings.local.json ({{gtMethod:GtLClaudeSubAgentWorkerExport>>#writeWorkers:}}). What I write is a group of the folder that I own ({{gtClass:GtLAgentFolderRecord}}): exporting again replaces it, so a worker that is gone loses its sub-agent and its permission, and a file the user changed is kept, which my notes say. Two exports into one folder need their own group names ({{gtMethod:GtLClaudeSubAgentWorkerExport>>#groupName:}}). Workers whose MCP servers have one name are refused, since they would share one sub-agent.

Claude Code loads the inline servers of sub-agents only in a trusted folder and not under --strict-mcp-config (checked with Claude Code 2.1.345), so my problems name a controlling agent whose MCP delivery is strict, and the orchestrator refuses such an export.

Make me with {{gtMethod:GtLClaudeSubAgentWorkerExport class>>#folder:agentKind:}}, {{gtMethod:GtLClaudeSubAgentWorkerExport class>>#forWorkSession:}} or {{gtMethod:GtLClaudeSubAgentWorkerExport class>>#forWorkbenchAgentOf:}}. A client changes the sub-agent's text in {{gtMethod:GtLClaudeSubAgentWorkerExport>>#frontmatterFieldsFor:}} and {{gtMethod:GtLClaudeSubAgentWorkerExport>>#instructionsFor:}}, for example to name the tools the sub-agent may use and its model.
"
Class {
	#name : 'GtLClaudeSubAgentWorkerExport',
	#superclass : 'GtLWorkerExport',
	#instVars : [
		'agentFolder',
		'agentKind',
		'groupName'
	],
	#category : 'Gt4Llm-Workbench-WorkbenchTools',
	#package : 'Gt4Llm-Workbench',
	#tag : 'WorkbenchTools'
}

{ #category : 'instance creation' }
GtLClaudeSubAgentWorkerExport class >> folder: anAgentFolder agentKind: anAgentKind [
	"The agent of anAgentKind reads anAgentFolder: my problems are about it."

	^ self new setAgentFolder: anAgentFolder agentKind: anAgentKind
]

{ #category : 'instance creation' }
GtLClaudeSubAgentWorkerExport class >> forWorkSession: aWorkSession [
	"Into the agent folder of a work session, for its agent."

	^ self folder: aWorkSession agentFolder agentKind: aWorkSession spec agentKind
]

{ #category : 'instance creation' }
GtLClaudeSubAgentWorkerExport class >> forWorkbenchAgentOf: aWorkbench [
	"Into the workbench agent's folder, for the agent of its profile."

	^ self
		folder: (GtLAgentFolder directory: aWorkbench workbenchAgentFolder)
		agentKind: aWorkbench workbenchAgent spec agentKind
]

{ #category : 'accessing' }
GtLClaudeSubAgentWorkerExport >> agentFolder [
	^ agentFolder
]

{ #category : 'accessing' }
GtLClaudeSubAgentWorkerExport >> agentKind [
	^ agentKind
]

{ #category : 'writing' }
GtLClaudeSubAgentWorkerExport >> frontmatterFieldsFor: aWorkSession [
	"Field -> text of the sub-agent's frontmatter, besides its MCP server; a client adds tools or a model."

	^ OrderedDictionary new
		at: 'name' put: (self serverNameOf: aWorkSession);
		at: 'description'
			put: 'Works in the GT image of the workbench worker ' , aWorkSession title
					, ' through the tools of its MCP server '
					, (self serverNameOf: aWorkSession) , '.';
		yourself
]

{ #category : 'accessing' }
GtLClaudeSubAgentWorkerExport >> group [
	^ agentFolder groupNamed: self groupName
]

{ #category : 'accessing' }
GtLClaudeSubAgentWorkerExport >> groupName [
	"The group of the agent folder that holds what I wrote (GtLAgentFolderRecord): two exports into one folder need two names."

	^ groupName ifNil: [ 'workers' ]
]

{ #category : 'accessing' }
GtLClaudeSubAgentWorkerExport >> groupName: aString [
	groupName := aString
]

{ #category : 'writing' }
GtLClaudeSubAgentWorkerExport >> instructionsFor: aWorkSession [
	^ 'You work in the Glamorous Toolkit image of the workbench worker '
		, aWorkSession title , '. Use the tools of the MCP server '
		, (self serverNameOf: aWorkSession) , ' for everything you do in that image.'
]

{ #category : 'accessing' }
GtLClaudeSubAgentWorkerExport >> mcpEntryOf: aWorkSession [
	"The entry of the worker's MCP server at its URL, as an --mcp-config file has it."

	^ (aWorkSession mcpServerNamed: aWorkSession mcpService name)
		claudeEntryIn: aWorkSession
]

{ #category : 'validating' }
GtLClaudeSubAgentWorkerExport >> notes [
	"The sub-agent files the user changed since I wrote them: I keep them as they are."

	| aGroup |
	aGroup := self group.
	^ (aGroup editedFilesAmong: aGroup ownedFiles keys)
		collect: [ :each | 'kept ' , each , ': changed since the workbench wrote it' ]
]

{ #category : 'printing' }
GtLClaudeSubAgentWorkerExport >> printOn: aStream [
	aStream
		nextPutAll: 'Claude sub-agents in ';
		nextPutAll: agentFolder directory fullName;
		nextPutAll: ' (';
		nextPutAll: self groupName;
		nextPutAll: ')'
]

{ #category : 'validating' }
GtLClaudeSubAgentWorkerExport >> problems [
	"Only Claude Code reads sub-agent files, and it loads their inline servers only when the MCP delivery of the agent of my folder lets it (not under --strict-mcp-config)."

	^ (agentKind notNil and: [ agentKind mcpDelivery loadsInlineSubAgentServers ])
		ifTrue: [ #() ]
		ifFalse: [ {'the agent of ' , agentFolder directory fullName
					, ' does not load the MCP servers of the worker sub-agents: it needs Claude Code with an MCP delivery other than "only the run''s servers (strict)", which hides them'} ]
]

{ #category : 'validating' }
GtLClaudeSubAgentWorkerExport >> refuseSharedServerNamesOf: theWorkSessions [
	| theNames |
	theNames := theWorkSessions collect: [ :each | self serverNameOf: each ].
	theNames asSet size = theNames size
		ifFalse: [ self
				error: 'the workers'' MCP servers share the name '
						, (theNames detect: [ :each | (theNames occurrencesOf: each) > 1 ])
						, ': give the worker profile a server name with <port> (serverName), so each worker gets its own sub-agent' ]
]

{ #category : 'initialization' }
GtLClaudeSubAgentWorkerExport >> setAgentFolder: anAgentFolder agentKind: anAgentKind [
	agentFolder := anAgentFolder.
	agentKind := anAgentKind
]

{ #category : 'exporting' }
GtLClaudeSubAgentWorkerExport >> settingsEntriesFor: theWorkSessions [
	theWorkSessions ifEmpty: [ ^ #() ].
	^ {GtLClaudeSettingsListEntry
			inFile: GtLClaudeSettingsEntry localFile
			keys: #('permissions' 'allow')
			value: (theWorkSessions collect: [ :each | self toolPermissionOf: each ])
					asArray
			from: 'the worker export'}
]

{ #category : 'accessing' }
GtLClaudeSubAgentWorkerExport >> subAgentPathOf: aWorkSession [
	^ agentKind subAgentsFolder , '/' , (self serverNameOf: aWorkSession) , '.md'
]

{ #category : 'writing' }
GtLClaudeSubAgentWorkerExport >> subAgentTextFor: aWorkSession [
	"The sub-agent file: the frontmatter fields, the worker's MCP server listed inline (a list of name: entry, the form Claude Code reads), then the instructions. Values are written as JSON strings, which YAML reads as they are."

	^ String
		streamContents: [ :aStream | 
			aStream
				nextPutAll: '---';
				lf.
			(self frontmatterFieldsFor: aWorkSession)
				keysAndValuesDo: [ :aKey :aValue | 
					aStream
						nextPutAll: aKey;
						nextPutAll: ': ';
						nextPutAll: (NeoJSONWriter toString: aValue);
						lf ].
			aStream
				nextPutAll: 'mcpServers:';
				lf;
				nextPutAll: '  - ';
				nextPutAll: (NeoJSONWriter toString: (self serverNameOf: aWorkSession));
				nextPutAll: ':';
				lf.
			(self mcpEntryOf: aWorkSession)
				keysAndValuesDo: [ :aKey :aValue | 
					aStream
						nextPutAll: '      ';
						nextPutAll: aKey;
						nextPutAll: ': ';
						nextPutAll: (NeoJSONWriter toString: aValue);
						lf ].
			aStream
				nextPutAll: '---';
				lf;
				nextPutAll: (self instructionsFor: aWorkSession);
				lf ]
]

{ #category : 'accessing' }
GtLClaudeSubAgentWorkerExport >> toolPermissionOf: aWorkSession [
	^ (GtLMcpServerConfiguration toolPrefixFor: (self serverNameOf: aWorkSession))
		, '__*'
]

{ #category : 'exporting' }
GtLClaudeSubAgentWorkerExport >> writeWorkers: theWorkSessions [
	"From the files on disk: one sub-agent file per worker and the permission for its tools, replacing what my earlier export wrote; a sub-agent file the user changed is kept (notes says so). Workers whose MCP servers have one name (no <port> in it) are refused: they would share one sub-agent."

	self refuseSharedServerNamesOf: theWorkSessions.
	^ agentFolder
		updateManifest: [ | aGroup theFiles theWritten |
			aGroup := self group.
			theFiles := OrderedDictionary new.
			theWorkSessions
				do: [ :each | theFiles at: (self subAgentPathOf: each) put: (self subAgentTextFor: each) ].
			theWritten := aGroup replaceOwnedFiles: theFiles.
			aGroup writeSettingsEntries: (self settingsEntriesFor: theWorkSessions).
			theWritten ]
]
