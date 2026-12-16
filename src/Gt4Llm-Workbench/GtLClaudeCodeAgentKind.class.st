"
I am the Claude Code agent kind, the agent the workbench has built in: I know its configuration folder, its instructions file (CLAUDE.md), its trust entry and how its JSONL transcripts are read. I hold three strategies: its settings (GtLClaudeCodeSettings) become the flags and entries of a launch, its setup (GtLClaudeSetup) says which Claude folder it runs with and which Claude settings the workbench writes for the session (none, or Bedrock's keys), and which variables that needs, and its MCP delivery (GtLMcpDelivery) says how the run's servers reach it. I also list the conversations of its Claude folder that a new work session can continue, and copy one into the new agent folder.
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
	^ 'The Claude settings types the workbench can write for a session: what it writes into the Claude settings of a work session''s agent folder (.claude/settings.local.json), apart from the Claude folder Claude Code runs with. The type None (none) writes nothing: the settings of the Claude folder and of the agent folder decide, the provider included; settings.json keeps it as agentFolder, its older name. The type Bedrock (bedrock) writes the Bedrock settings. The New session form and the MCP tools offer the checked types, one checkbox each, in the order shown; at least one stays checked, and the first checked is the choice of a new work session. While only None is checked, the form shows only the Claude folder. A request, profile or work session that uses a type no longer offered keeps it: it is shown as not offered by this workbench, and Create still works; a script sets any type. The settings of a type, such as the Bedrock ones, show here only while it is offered.'
]

{ #category : 'setup types' }
GtLClaudeCodeAgentKind class >> setupTypesSettingKey [
	^ #claudeSignInTypes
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
GtLClaudeCodeAgentKind >> canRunTheManagerAgent [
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
		shell: aWorkSession environment platform shell
]

{ #category : 'configuration' }
GtLClaudeCodeAgentKind >> configurationContributionsIn: aContext [
	"What the manager writes at Create and Refresh, and the session image at every start when it writes the agent folder: the hooks, with the registry the manager named in the descriptor, in the shell of the writer's platform, and the keys of the setup and of the parts."

	^ (self
		hookEntriesForRegistry: (aContext hookRegistryDirectory
				ifNil: [ ^ self
						error: 'the descriptor names no hook registry: the manager that wrote it is older than the session image''s writer' ])
				fullName
		shell: aContext platform shell) , (self settingsFileEntriesFor: aContext spec)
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
GtLClaudeCodeAgentKind >> estimatedContextUsageOf: anActivity settings: anAgentSettingsOrNil [
	"The window of the run's Claude settings for the model of the transcript, else of the settings, else of my setup's default."

	| theSettings aModel aChoice |
	theSettings := anAgentSettingsOrNil ifNil: [ self settings ].
	aModel := anActivity latestModel
			ifNil: [ theSettings model ifNil: [ self setup defaultModelAlias ] ].
	aChoice := self setup modelChoices
			detect: [ :each | each matches: aModel ]
			ifNone: [ nil ].
	^ GtLContextUsage
		used: anActivity contextSize
		of: (theSettings contextWindowFor: aChoice)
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
GtLClaudeCodeAgentKind >> formSectionsFor: aForm [
	"The summaries ask the request's kind: a form keeps its sections while the agent stays Claude Code, through another profile too."

	| aField |
	aField := GtLClaudeFieldElement onChange: [ aForm refresh ].
	^ {GtLAgentFormSection
			id: #claude
			title: self label
			content: aField
			field: aField
			summary: [ :aRequest | aRequest agentKind setupLongTextFor: aRequest spec in: aRequest workbench ].
		GtLAgentFormSection
			id: #model
			title: 'Model'
			content: aField settingsPane
			field: aField
			summary: [ :aRequest | aRequest agentKind settings summaryTextFor: aRequest agentKind setup ]}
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
	"The workbench's hooks as list entries of .claude/settings.json, one element per event: the session image owns them one by one, beside the hooks of the folder and of other writers."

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

{ #category : 'configuration' }
GtLClaudeCodeAgentKind >> imageMcpEntriesIn: aContext [
	^ self mcpDelivery imageEntriesIn: aContext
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
			into: aDirectory.
	theSetAside := (self
			setsAsideOtherTranscriptsOf: aConversationToContinue
			in: aWorkSession)
			ifTrue: [ aClaudeFolder
					setAsideTranscriptsOf: anId
					besides: aTarget
					at: aWorkSession now ]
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

{ #category : 'mcp' }
GtLClaudeCodeAgentKind >> mcpDeliveryChoicesIn: aLaunchMode [
	"The deliveries made for Claude Code, as aLaunchMode tells them apart."

	^ aLaunchMode
		mcpDeliveryChoicesFrom: (self mcpDeliveryClasses
				collect: [ :each | each new formChoice -> each formLabel ])
]

{ #category : 'converting' }
GtLClaudeCodeAgentKind >> mcpDeliveryFrom: aRecord [
	| aDelivery |
	aDelivery := GtLMcpDelivery fromSpecDictionary: aRecord.
	(aDelivery isResolved not
		or: [ self class includesBehavior: aDelivery class agentKindClass ])
		ifTrue: [ ^ aDelivery ].
	^ (GtLUnresolvedStrategy
		dictionary: aRecord
		role: GtLMcpDelivery jsonRole
		reason: #unreadable)
		readError: 'it is a delivery of ' , aDelivery class agentKindClass new label , ', not of '
				, self label;
		yourself
]

{ #category : 'mcp' }
GtLClaudeCodeAgentKind >> mcpDeliveryNoteThroughAcp [
	"claude-agent-acp 0.114.0 starts its sessions with settingSources user, project and local."

	^ 'through ACP the adapter also loads the folder''s .mcp.json and the user''s servers'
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
		and: [ aWorkSession launchMode setsAsideOtherTranscriptsOfAContinuedConversation ]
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

{ #category : 'configuration' }
GtLClaudeCodeAgentKind >> subAgentsFolder [
	^ '.claude/agents'
]

{ #category : 'accessing' }
GtLClaudeCodeAgentKind >> subStrategies [
	^ {self settings.
		setup.
		self mcpDelivery} reject: [ :each | each isNil ]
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

{ #category : 'activity' }
GtLClaudeCodeAgentKind >> transcriptReaderFor: aTranscript [
	^ GtLClaudeTranscriptReader on: aTranscript file
]

{ #category : 'accessing' }
GtLClaudeCodeAgentKind >> transcriptsPlaceText [
	^ 'its Claude folder'
]

{ #category : 'trust' }
GtLClaudeCodeAgentKind >> trust: aFolder in: aWorkSession [
	^ (GtLClaudeTrustFile on: (self trustFileIn: aWorkSession))
		trustKey: (aWorkSession environment platform claudeTrustKeyFor: aFolder)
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
		untrustKey: (aWorkSession environment platform claudeTrustKeyFor: aFolder)
]

{ #category : 'mcp' }
GtLClaudeCodeAgentKind >> useMcpDeliveryChoice: aChoice among: theOfferedChoices in: aLaunchMode [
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
