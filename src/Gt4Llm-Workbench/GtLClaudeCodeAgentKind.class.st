"
I am the agent kind of Claude Code.

Claude Code reads CLAUDE.md and the .claude folder of its agent folder (rules, skills, agents, settings.json and settings.local.json); the workbench adds its hooks to .claude/settings.json. A Terminal launch gives a new conversation its id (--session-id) and continues it with --resume. Besides my settings ({{gtClass:GtLClaudeCodeSettings}}) I hold my setup ({{gtClass:GtLClaudeSetup}}), which names the Claude folder Claude Code runs with (its login and transcripts) and the Claude settings the workbench writes for the session (none, or the Bedrock keys), and my MCP delivery ({{gtClass:GtLMcpDelivery}}; by default the run's servers only, strictly).

I trust a folder in the .claude.json that Claude Code uses ({{gtMethod:GtLClaudeCodeAgentKind>>#trust:in:}}, {{gtMethod:GtLClaudeSetup>>#trustFileIn:home:}}): in the Claude folder when CLAUDE_CONFIG_DIR names one, else in the agent's home. Claude Code resumes a conversation only from the project of the folder it runs in, so a conversation a new work session continues is copied into that project ({{gtMethod:GtLClaudeCodeAgentKind>>#importConversation:into:}}).

Through ACP my adapter is claude-agent-acp ({{gtMethod:GtLClaudeCodeAgentKind>>#acpAdapter}}). When setsAgentColor is on, a Terminal run without a prompt opens with /color and the work session's colour, so Claude Code shows that colour.
"
Class {
	#name : 'GtLClaudeCodeAgentKind',
	#superclass : 'GtLCodingAgentKind',
	#instVars : [
		'mcpDelivery',
		'setsAgentColor'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'appearance' }
GtLClaudeCodeAgentKind class >> agentColorNames [
	"The colours /color takes in Claude Code (2.1.345), the names of the default palette."

	^ #('red' 'blue' 'green' 'yellow' 'purple' 'orange' 'pink' 'cyan')
]

{ #category : 'setup types' }
GtLClaudeCodeAgentKind class >> defaultSetupTypes [
	"None only: the workbench writes no Claude settings for the session, and the form shows no choice of them; Bedrock only where the workbench offers it."

	^ #(#none)
]

{ #category : 'form' }
GtLClaudeCodeAgentKind class >> formLabel [
	<gtLWorkbenchFormChoice: 1>
	^ 'Claude Code'
]

{ #category : 'persistence' }
GtLClaudeCodeAgentKind class >> jsonType [
	^ 'claudeCode'
]

{ #category : 'setup types' }
GtLClaudeCodeAgentKind class >> setupRowLabel [
	^ 'How Claude Code runs'
]

{ #category : 'setup types' }
GtLClaudeCodeAgentKind class >> setupTypeNoun [
	"My setups are not ways to sign in: they are the type of Claude settings the workbench writes for the session, apart from the Claude folder. The one noun of every text that names them."

	^ 'Claude settings type'
]

{ #category : 'setup types' }
GtLClaudeCodeAgentKind class >> setupTypeRoot [
	^ GtLClaudeSetup
]

{ #category : 'setup types' }
GtLClaudeCodeAgentKind class >> setupTypesNoun [
	"setupTypeNoun for the setting that offers several."

	^ 'Claude settings types'
]

{ #category : 'setup types' }
GtLClaudeCodeAgentKind class >> setupTypesSettingDescription [
	^ 'The Claude settings types the workbench can write for a session: what it writes into the Claude settings of a work session''s agent folder (.claude/settings.local.json), apart from the Claude folder Claude Code runs with. The type None (none) writes nothing: the settings of the Claude folder and of the agent folder decide, the provider included. The type Bedrock (bedrock) writes the Bedrock settings. The New session form and the MCP tools offer the checked types, one checkbox each, in the order shown; at least one stays checked, and the first checked is the choice of a new work session. While only None is checked, the form shows only the Claude folder. A request, profile or work session that uses a type no longer offered keeps it: it is shown as not offered by this workbench, and Create still works; a script sets any type. The settings of a type, such as the Bedrock ones, show here only while it is offered.'
]

{ #category : 'setup types' }
GtLClaudeCodeAgentKind class >> setupTypesSettingKey [
	^ #claudeSetupTypes
]

{ #category : 'tools' }
GtLClaudeCodeAgentKind class >> toolName [
	^ 'claude'
]

{ #category : 'acp' }
GtLClaudeCodeAgentKind >> acpAdapter [
	^ GtLAcpAdapter claudeAgentAcp
]

{ #category : 'acp' }
GtLClaudeCodeAgentKind >> acpClientClassName [
	^ 'GtLACPClaudeCodeClient'
]

{ #category : 'testing' }
GtLClaudeCodeAgentKind >> canRunTheWorkbenchAgent [
	^ true
]

{ #category : 'accessing' }
GtLClaudeCodeAgentKind >> claudeAgentKind [
	^ self
]

{ #category : 'data locations' }
GtLClaudeCodeAgentKind >> claudeFolderFor: aSpec in: aWorkbench [
	"The Claude folder an agent of aSpec uses, before a work session exists: the request's."

	| anEnvironment |
	anEnvironment := aWorkbench resolvedAgentEnvironmentFor: aSpec.
	^ self setup
		claudeFolderIn: anEnvironment
		home: (aWorkbench agentHomeIn: anEnvironment)
]

{ #category : 'data locations' }
GtLClaudeCodeAgentKind >> claudeFolderIn: aWorkSession [
	^ self claudeFolderFor: aWorkSession spec in: aWorkSession workbench
]

{ #category : 'data locations' }
GtLClaudeCodeAgentKind >> claudeFolderTextFor: aSpec in: aWorkbench [
	"The Claude folder an agent of aSpec runs with (claudeFolderFor:in:), as ~/… inside its HOME; a relative one as typed."

	setup hasRelativeFolder ifTrue: [ ^ setup claudeFolder ].
	^ GtLClaudeFolder
		textOf: (self claudeFolderFor: aSpec in: aWorkbench)
		in: (aWorkbench agentHomeFor: aSpec)
]

{ #category : 'launching' }
GtLClaudeCodeAgentKind >> colorCommandIn: aWorkSession [
	"/color with the work session's colour when I set it and Claude Code knows the colour, else nil."

	| aName |
	self setsAgentColor ifFalse: [ ^ nil ].
	aName := (aWorkSession appearance ifNil: [ ^ nil ]) effectiveColorName.
	^ (self class agentColorNames includes: aName) ifTrue: [ '/color ' , aName ]
]

{ #category : 'launching' }
GtLClaudeCodeAgentKind >> commandLineContinuing: aBoolean conversationId: anIdOrNil mcpConfiguration: aFile prompt: aPromptFileOrNil shell: aShell [
	^ String
		streamContents: [ :aStream | 
			aStream nextPutAll: (aShell quoted: self executable).
			anIdOrNil
				ifNotNil: [ aStream
						nextPutAll: (aBoolean ifTrue: [ ' --resume ' ] ifFalse: [ ' --session-id ' ]);
						nextPutAll: (aShell quoted: anIdOrNil) ].
			self
				putArguments: (self settings commandLineArgumentsFor: self setup)
						, (self mcpDelivery argumentsFor: aFile)
				on: aStream
				in: aShell.
			aPromptFileOrNil
				ifNotNil: [ aStream
						space;
						nextPutAll: (aShell promptArgumentFrom: aPromptFileOrNil) ] ]
]

{ #category : 'launching' }
GtLClaudeCodeAgentKind >> commandLineFor: aRun conversation: aConversation in: aWorkSession continuing: aBoolean typing: aPrompt [
	"The run's prompt file holds aPrompt when it is not empty: the command line types it first."

	^ self
		commandLineContinuing: aBoolean
		conversationId: aConversation conversationId
		mcpConfiguration: (aWorkSession mcpConfigurationFileOf: aRun)
		prompt: (aPrompt
				ifEmpty: [ nil ]
				ifNotEmpty: [ aWorkSession promptFileOf: aRun ])
		shell: aWorkSession system host shell
]

{ #category : 'configuration' }
GtLClaudeCodeAgentKind >> configurationContributionsIn: aContext [
	"What the workbench image renders at every start and at Refresh configuration, for the agent image to write into the agent folder: the hooks, with the registry the workbench image named in the descriptor, in the shell of the writer's host, and the keys of the setup and of the parts."

	^ (self
		hookEntriesForRegistry: (aContext hookRegistryDirectory
				ifNil: [ ^ self
						error: 'the descriptor names no hook registry: the workbench image that wrote it is older than the agent image''s writer' ])
				fullName
		shell: aContext host shell) , (self settingsFileEntriesFor: aContext spec)
]

{ #category : 'conversations' }
GtLClaudeCodeAgentKind >> continuableConversationsFor: aRequest [
	"Those of the Claude folder of the request's setup, kept by the workbench per folder as the request names it and per HOME, against which it is named."

	| aFolder aHome aFolderText |
	aFolder := self claudeFolderFor: aRequest spec in: aRequest workbench.
	aHome := aRequest agentHome.
	aFolderText := self claudeFolderTextFor: aRequest spec in: aRequest workbench.
	^ aRequest workbench
		continuableConversationsAt: aFolderText , ' from ' , aHome fullName
		ifAbsentPut: [ (GtLClaudeFolderConversations
				workbench: aRequest workbench
				claudeFolder: aFolder
				home: aHome)
				setFolderText: aFolderText;
				yourself ]
]

{ #category : 'accessing' }
GtLClaudeCodeAgentKind >> defaultExecutable [
	^ 'claude'
]

{ #category : 'hooks' }
GtLClaudeCodeAgentKind >> detailOfRecord: aDictionary [
	^ aDictionary
		at: 'notification_type'
		ifAbsent: [ aDictionary at: 'reason' ifAbsent: [ nil ] ]
]

{ #category : 'environment' }
GtLClaudeCodeAgentKind >> entriesOriginLabel [
	^ 'Claude Code settings'
]

{ #category : 'activity' }
GtLClaudeCodeAgentKind >> entryReaderFor: aTranscript [
	^ GtLSessionEntryReader claudeCodeOn: aTranscript file
]

{ #category : 'activity' }
GtLClaudeCodeAgentKind >> estimatedContextUsageOf: anActivity settings: anAgentSettingsOrNil [
	"The window of the run's Claude settings for the model of the transcript, else of the settings, else of my setup's default."

	| theSettings aModel |
	theSettings := anAgentSettingsOrNil ifNil: [ self settings ].
	aModel := anActivity latestModel
			ifNil: [ theSettings model ifNil: [ self setup defaultModelAlias ] ].
	^ GtLContextUsage
		used: anActivity contextSize
		of: (theSettings contextWindowFor: (self setup modelChoiceFor: aModel))
		estimated: true
		from: 'transcript and the run''s settings'
]

{ #category : 'hooks' }
GtLClaudeCodeAgentKind >> eventKindOfHookNamed: aHookName data: aDictionary [
	"Claude Code also notifies when it has been idle for a minute after a turn (notification_type idle_prompt): only a permission prompt needs the user. Its SessionEnd when the user leaves a conversation for another one in the same run (reason clear for /clear, resume for /resume) ends the conversation, not the run: the SessionStart of the next conversation follows."

	aHookName = 'sessionstart' ifTrue: [ ^ #started ].
	aHookName = 'userpromptsubmit' ifTrue: [ ^ #prompted ].
	aHookName = 'stop' ifTrue: [ ^ #turnEnded ].
	aHookName = 'sessionend'
		ifTrue: [ ^ (#('clear' 'resume') includes: (aDictionary at: 'reason' ifAbsent: [ nil ]))
				ifTrue: [ #conversationEnded ]
				ifFalse: [ #ended ] ].
	aHookName = 'notification'
		ifTrue: [ ^ (self isPermissionPrompt: aDictionary)
				ifTrue: [ #needsPermission ]
				ifFalse: [ #turnEnded ] ].
	^ #unknown
]

{ #category : 'data locations' }
GtLClaudeCodeAgentKind >> folderInUseNoteFor: aSpec in: aWorkbench typed: aTypedText [
	"Without a folder of my setup's own, the agent's environment may make Claude Code run with another folder than the agent home's .claude: a CLAUDE_CONFIG_DIR, or a HOME of its own, a profile's for instance. nil otherwise. aTypedText is what the editor holds then: nothing, or a spelling of Claude's default."

	| anEnvironment aHome aTyped |
	setup claudeFolder ifNotNil: [ ^ nil ].
	anEnvironment := aWorkbench resolvedAgentEnvironmentFor: aSpec.
	aHome := aWorkbench agentHomeIn: anEnvironment.
	aTyped := (aTypedText ifNil: [ '' ]) trimBoth.
	(anEnvironment includesKey: 'CLAUDE_CONFIG_DIR')
		ifTrue: [ | aFolder |
			aFolder := setup claudeFolderIn: anEnvironment home: aHome.
			^ aTyped
				ifEmpty: [ 'empty: Claude Code runs with ' , (GtLClaudeFolder textOf: aFolder in: aHome)
						, ', the CLAUDE_CONFIG_DIR of the agent''s environment (its profile); type a folder to choose another' ]
				ifNotEmpty: [ aTyped
						, ' is Claude''s default, but this profile sets CLAUDE_CONFIG_DIR='
						, (GtLClaudeFolder textOf: aFolder in: aHome)
						, ', which Claude Code uses: type another folder, or use a profile without it' ] ].
	aHome fullName = aWorkbench agentHome fullName ifTrue: [ ^ nil ].
	^ aTyped
		ifEmpty: [ 'empty: Claude Code runs with ~/.claude, the .claude of its HOME '
				, aHome fullName , ' (its profile); type a folder to choose another' ]
		ifNotEmpty: [ aTyped , ' is the .claude of the agent''s HOME '
				, aHome fullName , ' (its profile)' ]
]

{ #category : 'folders' }
GtLClaudeCodeAgentKind >> folderNameFormOf: aName [
	"Two folders beside each other share Claude's project when their slugs are equal, in any case on a case-insensitive volume."

	^ (GtLClaudeFolder slugOfPath: aName) asLowercase
]

{ #category : 'form' }
GtLClaudeCodeAgentKind >> formFieldClass [
	^ GtLClaudeFieldElement
]

{ #category : 'form' }
GtLClaudeCodeAgentKind >> formSectionId [
	^ #claude
]

{ #category : 'launching' }
GtLClaudeCodeAgentKind >> freshCommandLineWithMcpConfiguration: aFile prompt: aPromptFileOrNil shell: aShell [
	^ self
		commandLineContinuing: false
		conversationId: nil
		mcpConfiguration: aFile
		prompt: aPromptFileOrNil
		shell: aShell
]

{ #category : 'hooks' }
GtLClaudeCodeAgentKind >> hookElementFor: anEvent registry: aRegistryPath shell: aShell [
	"One element of hooks.<event> in .claude/settings.json: the workbench's record command."

	^ OrderedDictionary new
		at: 'hooks'
			put: {OrderedDictionary new
						at: 'type' put: 'command';
						at: 'command'
							put: (self
									hookCommandFor: anEvent asLowercase
									registry: aRegistryPath
									shell: aShell);
						yourself};
		yourself
]

{ #category : 'hooks' }
GtLClaudeCodeAgentKind >> hookEntriesForRegistry: aRegistryPath shell: aShell [
	"The workbench's hooks as list entries of .claude/settings.json, one element per event: the agent image owns them one by one, beside the hooks of the folder and of other writers."

	^ self installedHookEvents
		collect: [ :anEvent | 
			GtLClaudeSettingsListEntry
				inFile: GtLClaudeSettingsEntry projectFile
				keys: {'hooks'.
						anEvent}
				value: {self
							hookElementFor: anEvent
							registry: aRegistryPath
							shell: aShell}
				from: 'the workbench''s hooks' ]
]

{ #category : 'conversations' }
GtLClaudeCodeAgentKind >> importConversation: aConversationToContinue into: aWorkSession [
	"Claude Code finds a conversation it resumes in the project of the folder it runs in: the latest transcript of the id is copied there, so the hook's path, the workbench's and the file Claude appends to are one."

	| anId aSource aDirectory aClaudeFolder aTarget aTransfer theSetAside |
	anId := aConversationToContinue conversationId.
	aSource := (aConversationToContinue
			latestTranscriptFileIn: aWorkSession workbench layout)
			ifNil: [ self error: 'the transcript of ' , anId , ' is gone' ].
	aDirectory := aWorkSession agentFolder directory.
	aClaudeFolder := GtLClaudeFolder on: (self claudeFolderIn: aWorkSession).
	aTarget := aClaudeFolder transcriptFileOf: anId in: aDirectory.
	aTransfer := aClaudeFolder
			copyTranscript: aSource
			of: anId
			into: aDirectory
			through: aWorkSession system host.
	theSetAside := (self
			setsAsideOtherTranscriptsOf: aConversationToContinue
			in: aWorkSession)
			ifTrue: [ aClaudeFolder
					setAsideTranscriptsOf: anId
					besides: aTarget
					at: aWorkSession now
					through: aWorkSession system host ]
			ifFalse: [ #() ].
	^ (GtLAgentConversation
		id: anId
		identityMode: (self identityModeIn: aWorkSession))
		transcriptFile: aTarget;
		origin: ((aConversationToContinue transferred: aTransfer at: aWorkSession now)
				noteCopiedFrom: aSource settingAside: theSetAside;
				yourself);
		yourself
]

{ #category : 'views' }
GtLClaudeCodeAgentKind >> inspectableSetupFor: aSpec in: aWorkbench [
	^ GtLResolvedClaudeSetup
		setup: setup
		spec: aSpec
		workbench: aWorkbench
]

{ #category : 'hooks' }
GtLClaudeCodeAgentKind >> installedHookEvents [
	"In the life cycle of a run. UserPromptSubmit tells that a prompt typed in the terminal started a turn."

	^ #('SessionStart' 'UserPromptSubmit' 'Notification' 'Stop' 'SessionEnd')

]

{ #category : 'configuration' }
GtLClaudeCodeAgentKind >> instructionsFileName [
	^ 'CLAUDE.md'
]

{ #category : 'hooks' }
GtLClaudeCodeAgentKind >> isPermissionPrompt: aDictionary [
	^ (aDictionary at: 'notification_type' ifAbsent: [ nil ]) = 'permission_prompt'
		or: [ ((aDictionary at: 'message' ifAbsent: [ '' ]) ifNil: [ '' ])
				includesSubstring: 'permission' ]
]

{ #category : 'accessing' }
GtLClaudeCodeAgentKind >> label [
	^ 'Claude Code'
]

{ #category : 'configuration' }
GtLClaudeCodeAgentKind >> mcpConfigurationFor: aRun in: aWorkSession [
	"The --mcp-config of a run: each server the run got, by the name the agent sees, with the entry its configuration gives."

	| theServers |
	theServers := OrderedDictionary new.
	(self mcpServersOf: aRun in: aWorkSession)
		do: [ :aServer | 
			theServers
				at: (aServer serverNameIn: aWorkSession)
				put: (aServer claudeEntryIn: aWorkSession) ].
	^ OrderedDictionary new
		at: 'mcpServers' put: theServers;
		yourself
]

{ #category : 'accessing' }
GtLClaudeCodeAgentKind >> mcpDelivery [
	"How the run's MCP servers reach Claude Code (GtLMcpDelivery); strict per-run file unless chosen."

	^ mcpDelivery ifNil: [ mcpDelivery := GtLStrictRunMcpDelivery new ]
]

{ #category : 'accessing' }
GtLClaudeCodeAgentKind >> mcpDelivery: aMcpDelivery [
	mcpDelivery := aMcpDelivery
]

{ #category : 'acp' }
GtLClaudeCodeAgentKind >> mcpDeliveryNoteThroughAcp [
	"What the MCP section says through ACP: a strict delivery is strict only when the agent image's gt4llm passes Claude Code options to claude-agent-acp (strictMcpConfig); the others let the adapter load the folder's .mcp.json and the user's servers too (claude-agent-acp 0.114.0 starts its sessions with settingSources user, project and local)."

	^ self mcpDelivery isStrict
		ifTrue: [ 'through ACP the run is strict when the agent image''s gt4llm can pass Claude Code options to claude-agent-acp; otherwise your own Claude MCP servers also reach the agent' ]
		ifFalse: [ 'through ACP the adapter also loads the folder''s .mcp.json and the user''s servers' ]
]

{ #category : 'initialization' }
GtLClaudeCodeAgentKind >> newSetupIn: aWorkbench environment: anAgentEnvironmentOrNil [
	"The workbench's Claude folder (claudeFolder), unless the agent environment names its own CLAUDE_CONFIG_DIR, which then stays the folder: a typed folder wins over both, a profile's over the workbench's."

	| aSetup |
	aSetup := super newSetupIn: aWorkbench environment: anAgentEnvironmentOrNil.
	(anAgentEnvironmentOrNil notNil
		and: [ anAgentEnvironmentOrNil variables includesKey: 'CLAUDE_CONFIG_DIR' ])
		ifFalse: [ aSetup claudeFolder: aWorkbench defaultClaudeFolder ].
	^ aSetup
]

{ #category : 'validating' }
GtLClaudeCodeAgentKind >> notesIn: aWorkbench folder: anAgentFolderOrNil [
	"The note of a Claude folder without a login is the request's (GtLWorkSessionRequest>>#claudeFolderNotes): it needs the HOME of the agent."

	^ (self notOfferedNotesIn: aWorkbench)
		, (setup notesIn: aWorkbench folder: anAgentFolderOrNil)
		, (self settings notesFor: setup) , self mcpDelivery notes
]

{ #category : 'validating' }
GtLClaudeCodeAgentKind >> notesThroughAcp [
	"/color is a command of Claude Code's terminal."

	^ self setsAgentColor
		ifTrue: [ {'the agent colour is not set through ACP: /color is a command of Claude in Terminal'} ]
		ifFalse: [ #() ]
]

{ #category : 'mcp' }
GtLClaudeCodeAgentKind >> ownMcpServersFor: aStepOrNil in: aWorkSession [
	"The servers of Claude's own configuration that a run in the agent folder would also load: the user's (mcpServers of the Claude folder's .claude.json), the agent folder's project entry there, and the folder's .mcp.json unless the workbench wrote it. The JSON is parsed in memory; only names, transports, places and sources are kept."

	| aFolder aJsonFile aJson theServers aProjects aMcpJson |
	theServers := OrderedCollection new.
	aFolder := self claudeFolderIn: aWorkSession.
	aJsonFile := (aFolder / '.claude.json') exists
			ifTrue: [ aFolder / '.claude.json' ]
			ifFalse: [ aFolder parent / '.claude.json' ].
	aJson := [ GtLCanonicalJson readFile: aJsonFile ]
			on: Error
			do: [ :anError | anError return: nil ].
	aJson isDictionary
		ifTrue: [ ((aJson at: 'mcpServers' ifAbsent: [ nil ]) ifNil: [ Dictionary new ])
				keysAndValuesDo: [ :aName :anEntry | 
					theServers
						add: (GtLAgentOwnMcpServer
								fromClaudeEntry: anEntry
								named: aName
								source: 'the user''s servers in .claude.json') ].
			aProjects := (aJson at: 'projects' ifAbsent: [ nil ])
					ifNil: [ Dictionary new ].
			(aProjects isDictionary
				ifTrue: [ aProjects at: aWorkSession agentFolder directory fullName ifAbsent: [ nil ] ])
				ifNotNil: [ :aProject | 
					((aProject at: 'mcpServers' ifAbsent: [ nil ]) ifNil: [ Dictionary new ])
						keysAndValuesDo: [ :aName :anEntry | 
							theServers
								add: (GtLAgentOwnMcpServer
										fromClaudeEntry: anEntry
										named: aName
										source: 'the agent folder''s servers in .claude.json') ] ] ].
	aMcpJson := aWorkSession agentFolder directory / '.mcp.json'.
	((aWorkSession agentFolder configuration ownsFile: '.mcp.json') not
		and: [ aMcpJson exists ])
		ifTrue: [ ([ GtLCanonicalJson readFile: aMcpJson ]
				on: Error
				do: [ :anError | anError return: nil ])
				ifNotNil: [ :aDictionary | 
					(aDictionary isDictionary
						ifTrue: [ (aDictionary at: 'mcpServers' ifAbsent: [ nil ]) ifNil: [ Dictionary new ] ]
						ifFalse: [ Dictionary new ])
						keysAndValuesDo: [ :aName :anEntry | 
							theServers
								add: (GtLAgentOwnMcpServer
										fromClaudeEntry: anEntry
										named: aName
										source: 'the folder''s .mcp.json') ] ] ].
	^ GtLAgentOwnMcpServers
		servers: theServers
		readBy: 'the Claude configuration files'
		note: nil
]

{ #category : 'validating' }
GtLClaudeCodeAgentKind >> problemsIn: aWorkbench folder: anAgentFolderOrNil [
	^ self setup problemsIn: aWorkbench folder: anAgentFolderOrNil
]

{ #category : 'converting' }
GtLClaudeCodeAgentKind >> readSpecParameters: aDictionary [
	"A spec without mcpDelivery delivers strictly and one without setsAgentColor sends no /color, as before these keys. A delivery made for another agent kind is not read: it stays a problem of the spec."

	super readSpecParameters: aDictionary.
	mcpDelivery := (aDictionary at: 'mcpDelivery' ifAbsent: [ nil ])
			ifNotNil: [ :aRecord | self mcpDeliveryFrom: aRecord ].
	setsAgentColor := (aDictionary at: 'setsAgentColor' ifAbsent: [ false ]) = true
]

{ #category : 'environment' }
GtLClaudeCodeAgentKind >> removedVariableNames [
	^ setup ifNil: [ #() ] ifNotNil: [ setup removedVariableNames ]
]

{ #category : 'configuration' }
GtLClaudeCodeAgentKind >> rulesFolder [
	^ '.claude/rules'
]

{ #category : 'accessing' }
GtLClaudeCodeAgentKind >> setsAgentColor [
	"Whether a Terminal run without a prompt starts with /color <the work session's colour>, so that Claude Code shows the work session's colour."

	^ setsAgentColor ifNil: [ false ]
]

{ #category : 'accessing' }
GtLClaudeCodeAgentKind >> setsAgentColor: aBoolean [
	setsAgentColor := aBoolean
]

{ #category : 'conversations' }
GtLClaudeCodeAgentKind >> setsAsideOtherTranscriptsOf: aConversationToContinue in: aWorkSession [
	^ aConversationToContinue keepsOriginalTranscript not
		and: [ aWorkSession runMode setsAsideOtherTranscriptsOfAContinuedConversation ]
]

{ #category : 'accessing' }
GtLClaudeCodeAgentKind >> settingsClass [
	^ GtLClaudeCodeSettings
]

{ #category : 'configuration' }
GtLClaudeCodeAgentKind >> settingsFileEntriesFor: aSpec [
	"The setup's keys, then those of the spec's configuration parts; a profile's template has no setup yet."

	^ (setup ifNil: [ #() ] ifNotNil: [ setup settingsEntries ])
		, (aSpec configurationParts flatCollect: [ :each | each settingsEntries ]) asArray
]

{ #category : 'configuration' }
GtLClaudeCodeAgentKind >> settingsFilesFolder [
	^ '.claude'
]

{ #category : 'form' }
GtLClaudeCodeAgentKind >> setupFormSummaryOf: aRequest [
	^ self setupLongTextFor: aRequest spec in: aRequest workbench
]

{ #category : 'setup types' }
GtLClaudeCodeAgentKind >> setupLongTextFor: aSpec in: aWorkbenchOrNil [
	"The Claude folder, then the Claude settings for the session with their values and whether the workbench still offers them: ~/.claude-bedrock · Bedrock · dev · eu-central-1."

	(setup isNil or: [ aWorkbenchOrNil isNil ])
		ifTrue: [ ^ super setupLongTextFor: aSpec in: aWorkbenchOrNil ].
	^ (self claudeFolderTextFor: aSpec in: aWorkbenchOrNil) , ' · '
		, (self setupSummaryIn: aWorkbenchOrNil)
]

{ #category : 'setup types' }
GtLClaudeCodeAgentKind >> setupShortTextFor: aSpec in: aWorkbench [
	"The Claude folder and what the workbench writes for the session: ~/.claude · no settings written."

	^ (self claudeFolderTextFor: aSpec in: aWorkbench) , ' · ' , setup shortLabel
]

{ #category : 'configuration' }
GtLClaudeCodeAgentKind >> skillsFolder [
	^ '.claude/skills'
]

{ #category : 'transcript' }
GtLClaudeCodeAgentKind >> storedSessionOn: aFile [
	^ GtLClaudeCodeStoredSession on: aFile
]

{ #category : 'configuration' }
GtLClaudeCodeAgentKind >> subAgentsFolder [
	^ '.claude/agents'
]

{ #category : 'launching' }
GtLClaudeCodeAgentKind >> terminalPromptOf: aRun in: aWorkSession [
	"A Terminal run without a prompt opens with /color when I set the agent colour (a local command of Claude Code: no turn)."

	^ (super terminalPromptOf: aRun in: aWorkSession)
		ifEmpty: [ (self colorCommandIn: aWorkSession) ifNil: [ '' ] ]
]

{ #category : 'data locations' }
GtLClaudeCodeAgentKind >> transcriptFileFor: aConversationId in: aWorkSession [
	^ (GtLClaudeFolder on: (self claudeFolderIn: aWorkSession))
		transcriptFileOf: aConversationId
		in: aWorkSession agentFolder directory
]

{ #category : 'accessing' }
GtLClaudeCodeAgentKind >> transcriptsPlaceText [
	^ 'its Claude folder'
]

{ #category : 'trust' }
GtLClaudeCodeAgentKind >> trust: aFolder in: aWorkSession [
	^ (GtLClaudeTrustFile on: (self trustFileIn: aWorkSession))
		trustKey: (self trustKeyOf: aFolder in: aWorkSession)
]

{ #category : 'data locations' }
GtLClaudeCodeAgentKind >> trustFileIn: aWorkSession [
	^ self setup
		trustFileIn: aWorkSession resolvedAgentEnvironment
		home: aWorkSession agentHome
]

{ #category : 'trust' }
GtLClaudeCodeAgentKind >> untrust: aFolder in: aWorkSession [
	^ (GtLClaudeTrustFile on: (self trustFileIn: aWorkSession))
		untrustKey: (self trustKeyOf: aFolder in: aWorkSession)
]

{ #category : 'mcp' }
GtLClaudeCodeAgentKind >> useMcpDeliveryChoice: aChoice among: theOfferedChoices in: aRunMode [
	(theOfferedChoices anySatisfy: [ :each | each key = aChoice ])
		ifFalse: [ ^ GtLFormChoices
				refusalOf: aChoice
				among: theOfferedChoices
				named: 'MCP delivery' ].
	self mcpDelivery: (GtLFormChoices classUnder: GtLMcpDelivery at: aChoice) new.
	^ nil
]

{ #category : 'converting' }
GtLClaudeCodeAgentKind >> writeSpecParametersTo: aDictionary [
	"The keys of later choices only when they are not the default, so the record and the configuration digest of an earlier spec stay as they were."

	super writeSpecParametersTo: aDictionary.
	(self mcpDelivery isResolved and: [ self mcpDelivery isDefault ])
		ifFalse: [ aDictionary at: 'mcpDelivery' put: self mcpDelivery asSpecDictionary ].
	self setsAgentColor ifTrue: [ aDictionary at: 'setsAgentColor' put: true ]
]
