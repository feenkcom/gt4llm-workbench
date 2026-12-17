"
I am the Codex agent kind (the codex CLI): AGENTS.md with the rules as its sections, skills in .agents/skills, and, for a Terminal run, the folder's .codex/config.toml, which I compose and write (prepareAgentFolderFor:in:) from the project keys of my settings and the mcp_servers tables of my MCP delivery (GtLCodexMcpDelivery), and, when chosen, .codex/hooks.json. I hold my settings (GtLCodexSettings) and my sign-in type (GtLCodexSetup), which names the Codex home. Codex takes no id at launch, so I capture a conversation's id and state from a hook record or else its rollout (capturedIdentityOf:in:, liveness:of:in:), and continue a conversation by id without importing it.
"
Class {
	#name : 'GtLCodexAgentKind',
	#superclass : 'GtLCodingAgentKind',
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'setup types' }
GtLCodexAgentKind class >> defaultSetupTypes [
	"No Bedrock type for Codex yet: a GtLCodexSetup subclass adds it."

	^ #(#plain #codexHome)
]

{ #category : 'form' }
GtLCodexAgentKind class >> formLabel [
	<gtLWorkbenchFormChoice: 2>
	^ 'Codex'
]

{ #category : 'files' }
GtLCodexAgentKind class >> hooksFile [
	^ '.codex/hooks.json'
]

{ #category : 'persistence' }
GtLCodexAgentKind class >> jsonType [
	^ 'codex'
]

{ #category : 'files' }
GtLCodexAgentKind class >> projectConfigurationFile [
	^ '.codex/config.toml'
]

{ #category : 'setup types' }
GtLCodexAgentKind class >> setupRowLabel [
	^ 'Sign-in type'
]

{ #category : 'setup types' }
GtLCodexAgentKind class >> setupTypeNoun [
	^ 'sign-in type'
]

{ #category : 'setup types' }
GtLCodexAgentKind class >> setupTypeRoot [
	^ GtLCodexSetup
]

{ #category : 'setup types' }
GtLCodexAgentKind class >> setupTypesNoun [
	^ 'sign-in types'
]

{ #category : 'setup types' }
GtLCodexAgentKind class >> setupTypesSettingKey [
	^ #codexSignInTypes
]

{ #category : 'trust' }
GtLCodexAgentKind class >> trustManifestKey [
	^ 'codexTrust'
]

{ #category : 'acp' }
GtLCodexAgentKind >> acpAdapter [
	^ GtLAcpAdapter codexAcp
]

{ #category : 'acp' }
GtLCodexAgentKind >> acpClientClassName [
	^ 'GtLACPCodexClient'
]

{ #category : 'data locations' }
GtLCodexAgentKind >> awaitedTranscriptFileOf: aConversation in: aWorkSession [
	"Codex files the rollout of a session under the day it started: the conversation's session started in one of its runs, so only the day folders since its first run started are looked at, and at most the week up to tomorrow (GtLCodexHome>>#dayFoldersFrom:to:): the rollout of a first run older than that is not found."

	| theStarts |
	theStarts := aConversation runs
			collect: [ :each | each startedAt ]
			thenReject: [ :each | each isNil ].
	theStarts
		ifEmpty: [ ^ self transcriptFileFor: aConversation conversationId in: aWorkSession ].
	^ (GtLCodexHome on: (self codexHomeIn: aWorkSession))
		rolloutOf: aConversation conversationId
		since: theStarts min
		until: aWorkSession now
]

{ #category : 'identity' }
GtLCodexAgentKind >> capturedIdentityOf: aRun in: aWorkSession [
	"Without a SessionStart hook record (the user has not trusted the hooks): the oldest session of the Codex home that started in the agent folder since the launch, of an id no other conversation of the workbench has."

	aRun startedAt ifNil: [ ^ nil ].
	^ ((GtLCodexHome on: (self codexHomeIn: aWorkSession))
		sessionStartedIn: aWorkSession agentFolder directory
		since: aRun startedAt
		until: aWorkSession now
		excluding: [ :anId | 
			aWorkSession workbench workSessions
				anySatisfy: [ :each | each hasConversationWithId: anId ] ])
		ifNotNil: [ :aSession | aSession sessionId -> aSession file ]
]

{ #category : 'accessing' }
GtLCodexAgentKind >> codexAgentKind [
	^ self
]

{ #category : 'data locations' }
GtLCodexAgentKind >> codexHomeFor: aSpec in: aWorkbench [
	"The CODEX_HOME of an agent of aSpec, before a work session exists: the one its environment sets (my sign-in type's, or the agent environment's), else Codex's default."

	| anEnvironment anAgentHome |
	anEnvironment := aWorkbench resolvedAgentEnvironmentFor: aSpec.
	anAgentHome := aWorkbench agentHomeIn: anEnvironment.
	^ (anEnvironment at: 'CODEX_HOME' ifAbsent: [ nil ])
		ifNil: [ GtLCodexSetup defaultHomeIn: anAgentHome ]
		ifNotNil: [ :aPath | anAgentHome fileSystem referenceTo: aPath ]
]

{ #category : 'data locations' }
GtLCodexAgentKind >> codexHomeIn: aWorkSession [
	^ self codexHomeFor: aWorkSession spec in: aWorkSession workbench
]

{ #category : 'launching' }
GtLCodexAgentKind >> commandLineContinuing: aBoolean conversationId: anIdOrNil folder: aFolder prompt: aPromptFileOrNil shell: aShell [
	"codex [resume <id>] -C <folder> <settings flags> [-- <prompt>]: a conversation whose id was not captured yet starts a new one. Without -C a resumed conversation works in the folder it started in (checked live)."

	^ String
		streamContents: [ :aStream | 
			aStream nextPutAll: (aShell quoted: self executable).
			(aBoolean and: [ anIdOrNil notNil ])
				ifTrue: [ aStream
						nextPutAll: ' resume ';
						nextPutAll: (aShell quoted: anIdOrNil) ].
			aStream
				nextPutAll: ' -C ';
				nextPutAll: (aShell quoted: aFolder fullName).
			self
				putArguments: (self settings commandLineArgumentsFor: self setup)
				on: aStream
				in: aShell.
			aPromptFileOrNil
				ifNotNil: [ aStream
						space;
						nextPutAll: (aShell promptArgumentAfterOptionsFrom: aPromptFileOrNil) ] ]
]

{ #category : 'launching' }
GtLCodexAgentKind >> commandLineFor: aRun conversation: aConversation in: aWorkSession continuing: aBoolean typing: aPrompt [
	"The run's prompt file holds aPrompt when it is not empty, as for Claude Code."

	^ self
		commandLineContinuing: aBoolean
		conversationId: aConversation conversationId
		folder: aWorkSession agentFolder directory
		prompt: (aPrompt isEmptyOrNil
				ifTrue: [ nil ]
				ifFalse: [ aWorkSession promptFileOf: aRun ])
		shell: aWorkSession environment platform shell
]

{ #category : 'configuration' }
GtLCodexAgentKind >> configurationContributionsIn: aContext [
	"What the manager writes at Create and Refresh, and the session image at every start when it writes the agent folder: .codex/hooks.json, a whole file the workbench owns (an edited one is kept), only when the run's settings ask for the hooks and Codex reads the folder (writesProjectFilesFor:). A hooks file written before and no longer wanted is removed as other owned files are. The run's .codex/config.toml is written before each launch (prepareAgentFolderFor:in:)."

	((self writesProjectFilesFor: aContext spec) and: [ self settings writesHooks ])
		ifFalse: [ ^ #() ].
	^ {GtLAgentFileContribution
			path: self class hooksFile
			contents: (self hooksFileTextFor: aContext platform shell)
			from: 'the workbench''s hooks'}
]

{ #category : 'conversations' }
GtLCodexAgentKind >> continuableConversationsFor: aRequest [
	"Those of the Codex home of the request's sign-in type, kept by the workbench per home."

	| aHome |
	aHome := self codexHomeFor: aRequest spec in: aRequest workbench.
	^ aRequest workbench
		continuableConversationsAt: aHome fullName
		ifAbsentPut: [ GtLCodexHomeConversations workbench: aRequest workbench codexHome: aHome ]
]

{ #category : 'accessing' }
GtLCodexAgentKind >> defaultExecutable [
	^ 'codex'
]

{ #category : 'hooks' }
GtLCodexAgentKind >> detailOfRecord: aDictionary [
	"The detail of a start is its source (startup, resume, …), of an end its reason."

	^ aDictionary
		at: 'reason'
		ifAbsent: [ aDictionary at: 'source' ifAbsent: [ nil ] ]
]

{ #category : 'validating' }
GtLCodexAgentKind >> editedFileNotesIn: anAgentFolderOrNil [
	anAgentFolderOrNil ifNil: [ ^ #() ].
	^ ({self class hooksFile.
		self class projectConfigurationFile}
		select: [ :each | anAgentFolderOrNil configuration isEditedFile: each ])
		collect: [ :each | 
			'the agent folder''s ' , each
				, ' was edited since the workbench wrote it: it is kept as it is, and the workbench no longer writes it' ]
]

{ #category : 'environment' }
GtLCodexAgentKind >> entriesOriginLabel [
	^ 'Codex settings'
]

{ #category : 'hooks' }
GtLCodexAgentKind >> eventKindOfHookNamed: aHookName data: aDictionary [
	"Codex's hooks are those of the Claude hook protocol, with a PermissionRequest of its own."

	aHookName = 'sessionstart' ifTrue: [ ^ #started ].
	aHookName = 'userpromptsubmit' ifTrue: [ ^ #prompted ].
	aHookName = 'permissionrequest' ifTrue: [ ^ #needsPermission ].
	aHookName = 'stop' ifTrue: [ ^ #turnEnded ].
	aHookName = 'sessionend' ifTrue: [ ^ #ended ].
	^ #unknown
]

{ #category : 'validating' }
GtLCodexAgentKind >> executableNotesIn: aWorkbench [
	"A note, not a problem: the terminal's login shell may have a longer PATH than the one the manager inherited."

	| aPath |
	(self executable includes: $/) ifTrue: [ ^ #() ].
	aPath := aWorkbench environment inheritedEnvironment
			at: 'PATH'
			ifAbsent: [ ^ #() ].
	((aPath substrings: ':')
		anySatisfy: [ :each | (aWorkbench layout fileAt: each , '/' , self executable) exists ])
		ifTrue: [ ^ #() ].
	^ {self executable , ' is not found on the PATH the workbench inherited ('
			, aPath , '): install Codex, or give its absolute path as the executable'}
]

{ #category : 'form' }
GtLCodexAgentKind >> formSectionsFor: aForm [
	| aField |
	aField := GtLCodexFieldElement onChange: [ aForm refresh ].
	^ {GtLAgentFormSection
			id: #codex
			title: self label
			content: aField
			field: aField
			summary: [ :aRequest | aRequest agentKind setupSummaryIn: aRequest workbench ].
		GtLAgentFormSection
			id: #model
			title: 'Model'
			content: aField settingsPane
			field: aField
			summary: [ :aRequest | aRequest agentKind settings summaryTextFor: aRequest agentKind setup ]}
]

{ #category : 'conversations' }
GtLCodexAgentKind >> heldConversationRefusal [
	^ 'Codex refuses to continue a conversation another process holds'
]

{ #category : 'hooks' }
GtLCodexAgentKind >> hooksFileTextFor: aShell [
	"The same text in every agent folder: what differs per folder or launch comes from the environment the wrapper sets, so the hooks a user trusted once in /hooks are trusted everywhere."

	| theHooks |
	theHooks := OrderedDictionary new.
	self installedHookEvents
		do: [ :anEvent | 
			theHooks
				at: anEvent
				put: {OrderedDictionary new
							at: 'hooks'
								put: {OrderedDictionary new
											at: 'type' put: 'command';
											at: 'command'
												put: (aShell registryHookCommandFromEnvironmentFor: anEvent asLowercase);
											yourself};
							yourself} ].
	^ ((NeoJSONWriter
		toStringPretty: (OrderedDictionary new
				at: 'hooks' put: theHooks;
				yourself)) , String lf) withUnixLineEndings
]

{ #category : 'accessing' }
GtLCodexAgentKind >> identityMode [
	"No flag gives a new Codex session its id: it is captured (from the SessionStart hook, or from the rollout)."

	^ #captured
]

{ #category : 'conversations' }
GtLCodexAgentKind >> importConversation: aConversationToContinue into: aWorkSession [
	"Codex resumes a conversation of its home by id from any folder, so nothing is copied (checked live): the conversation is continued where its rollout is, and the first run resumes it (codex resume <id>)."

	| anId aRollout |
	anId := aConversationToContinue conversationId.
	aRollout := (self transcriptFileFor: anId in: aWorkSession)
			ifNil: [ self
					error: 'the Codex home ' , (self codexHomeIn: aWorkSession) fullName
							, ' has no rollout of ' , anId ].
	^ (GtLAgentConversation
		id: anId
		identityMode: (self identityModeIn: aWorkSession))
		transcriptFile: aRollout;
		origin: (aConversationToContinue transferred: #inPlace at: aWorkSession now);
		yourself
]

{ #category : 'hooks' }
GtLCodexAgentKind >> installedHookEvents [
	"In the life cycle of a run."

	^ #('SessionStart' 'UserPromptSubmit' 'PermissionRequest' 'Stop' 'SessionEnd')
]

{ #category : 'accessing' }
GtLCodexAgentKind >> label [
	^ 'Codex'
]

{ #category : 'configuration' }
GtLCodexAgentKind >> launchOwnedFilesFor: aSpec [
	^ (self writesProjectFilesFor: aSpec)
		ifTrue: [ {self class projectConfigurationFile} ]
		ifFalse: [ #() ]
]

{ #category : 'launching' }
GtLCodexAgentKind >> launchVariablesIn: aWorkSession [
	"The hook command of .codex/hooks.json is the same in every agent folder: the registry comes from here. CODEX_HOME is always the one the workbench reads the rollouts from, also when the sign-in type leaves it to Codex's default: a CODEX_HOME the session image or the manager inherited never wins."

	^ OrderedDictionary new
		at: GtLShellDialect registryVariableName
			put: aWorkSession workbench layout registryDirectory fullName;
		at: 'CODEX_HOME' put: (self codexHomeIn: aWorkSession) fullName;
		yourself
]

{ #category : 'state' }
GtLCodexAgentKind >> liveness: aLiveness of: aRun in: aWorkSession [
	"A run without hook records (the user has not trusted the hooks) works while its rollout has a task started and not completed (GtLCodexTranscriptReader), and else waits for the user; with hook records, or a launch mode that tells (ACP), the state is theirs."

	(aLiveness isAlive
		and: [ aLiveness isWorking isNil and: [ aRun latestEvent isNil ] ])
		ifFalse: [ ^ aLiveness ].
	^ (aWorkSession conversationOf: aRun) activity isWorking
		ifNil: [ aLiveness ]
		ifNotNil: [ :isWorking | 
			(GtLAgentLiveness aliveNeedingPermission: false working: isWorking)
				setContextUsage: aLiveness contextUsage;
				yourself ]
]

{ #category : 'accessing' }
GtLCodexAgentKind >> mcpDelivery [
	"Codex has one way to get the run's servers: the agent folder's .codex/config.toml."

	^ GtLCodexMcpDelivery new
]

{ #category : 'mcp' }
GtLCodexAgentKind >> mcpDeliveryChoiceIn: aLaunchMode [
	"My one way, in every launch mode."

	^ self mcpDelivery formChoice
]

{ #category : 'mcp' }
GtLCodexAgentKind >> mcpDeliveryChoicesIn: aLaunchMode [
	"My one way, as aLaunchMode names it: the agent folder's .codex/config.toml in a terminal, the ACP request through ACP."

	^ {self mcpDelivery formChoice
			-> (aLaunchMode mcpDeliveryLabelOf: self mcpDelivery)}
]

{ #category : 'validating' }
GtLCodexAgentKind >> notesIn: aWorkbench folder: anAgentFolderOrNil [
	^ (self notOfferedNotesIn: aWorkbench)
		, (setup
				ifNil: [ #() ]
				ifNotNil: [ setup notesIn: aWorkbench folder: anAgentFolderOrNil ])
		, (self executableNotesIn: aWorkbench)
		, (self editedFileNotesIn: anAgentFolderOrNil)
]

{ #category : 'acp' }
GtLCodexAgentKind >> notesThroughAcp [
	"Codex through ACP runs in a mode of the adapter: approvals and sandbox together."

	^ self settings acpModeNote ifNil: [ #() ] ifNotNil: [ :aNote | {aNote} ]
]

{ #category : 'launching' }
GtLCodexAgentKind >> prepareAgentFolderFor: aRun in: aWorkSession [
	"Writes the run's .codex/config.toml as a file the workbench owns: a file the user edited since is kept, and the Prepare launch step says so. Through ACP nothing: Codex does not read the folder's .codex there."

	| aFolder aPath |
	(self writesProjectFilesFor: aWorkSession spec) ifFalse: [ ^ '' ].
	aFolder := aWorkSession agentFolder.
	aPath := self class projectConfigurationFile.
	^ aFolder
		updateManifest: [ (aFolder configuration isEditedFile: aPath)
				ifTrue: [ 'kept ' , aPath , ': edited since the workbench wrote it' ]
				ifFalse: [ (aFolder
						writeOwnedFile: aPath
						contents: (self projectConfigurationTextFor: aRun in: aWorkSession))
						ifNil: [ 'kept ' , aPath , ': the folder''s own' ]
						ifNotNil: [ 'wrote ' , aPath ] ] ]
]

{ #category : 'validating' }
GtLCodexAgentKind >> problemsIn: aWorkbench folder: anAgentFolderOrNil [
	"An absolute executable that is not there cannot run; a name is looked up on the PATH at launch (executableNotesIn:)."

	((self executable beginsWith: '/')
		and: [ (aWorkbench layout fileAt: self executable) exists not ])
		ifTrue: [ ^ {'the Codex executable ' , self executable , ' does not exist'} ].
	^ #()
]

{ #category : 'configuration' }
GtLCodexAgentKind >> projectConfigurationFor: aRun in: aWorkSession [
	"The keys of my settings that Codex reads from the project layer, then the mcp_servers tables of my delivery."

	| aDictionary theServers |
	aDictionary := settings projectConfigurationEntriesFor: setup.
	theServers := self mcpDelivery mcpServersTableFor: aRun in: aWorkSession.
	theServers ifNotEmpty: [ aDictionary at: 'mcp_servers' put: theServers ].
	^ aDictionary
]

{ #category : 'configuration' }
GtLCodexAgentKind >> projectConfigurationTextFor: aRun in: aWorkSession [
	^ '# Written by the Agent Workbench before each launch of the work session '
		, aWorkSession name , '; once you edit it, the workbench keeps it as it is.'
		, String lf , String lf
		, (GtLTomlWriter toml: (self projectConfigurationFor: aRun in: aWorkSession))
]

{ #category : 'initialization' }
GtLCodexAgentKind >> recordWorkbenchSettingsIn: aWorkbench [
	self settings completeHooksIn: aWorkbench
]

{ #category : 'accessing' }
GtLCodexAgentKind >> settingsClass [
	^ GtLCodexSettings
]

{ #category : 'configuration' }
GtLCodexAgentKind >> skillsFolder [
	^ '.agents/skills'
]

{ #category : 'accessing' }
GtLCodexAgentKind >> subStrategies [
	^ {self settings.
		setup} reject: [ :each | each isNil ]
]

{ #category : 'data locations' }
GtLCodexAgentKind >> transcriptFileFor: aConversationId in: aWorkSession [
	"The rollout of the id in the Codex home, or nil while Codex has not written it."

	^ (GtLCodexHome on: (self codexHomeIn: aWorkSession))
		rolloutOf: aConversationId
]

{ #category : 'data locations' }
GtLCodexAgentKind >> transcriptReaderFor: aTranscript [
	^ GtLCodexTranscriptReader on: aTranscript file
]

{ #category : 'accessing' }
GtLCodexAgentKind >> transcriptsPlaceText [
	^ 'its Codex home'
]

{ #category : 'trust' }
GtLCodexAgentKind >> trust: aFolder in: aWorkSession [
	"Appends [projects.""<folder>""] with trust_level = ""trusted"" to the Codex home's config.toml unless it has that table, and records in the folder's manifest what it appended, which untrust:in: removes again; a table the user had is never touched, also one that does not trust the folder, which the answer says."

	| aFile aTrustFile anAdded |
	aFile := self trustFileIn: aWorkSession.
	aTrustFile := GtLCodexTrustFile on: aFile.
	anAdded := aTrustFile trust: aFolder fullName.
	anAdded
		ifNil: [ ^ (aTrustFile isTrusted: aFolder fullName)
				ifTrue: [ 'already trusted' ]
				ifFalse: [ 'not trusted: ' , aFile fullName
						, ' has a table of the folder with trust_level '
						, ((aTrustFile trustLevelFor: aFolder fullName) ifNil: [ 'unset' ])
						, ', which the workbench keeps; Codex ignores the folder''s .codex/config.toml and .codex/hooks.json' ] ].
	aWorkSession agentFolder
		updateManifest: [ aWorkSession agentFolder manifest
				at: self class trustManifestKey
				put: (OrderedDictionary new
						at: 'file' put: aFile fullName;
						at: 'added' put: anAdded;
						yourself) ].
	^ 'trusted'
]

{ #category : 'data locations' }
GtLCodexAgentKind >> trustFileIn: aWorkSession [
	^ (self codexHomeIn: aWorkSession) / 'config.toml'
]

{ #category : 'trust' }
GtLCodexAgentKind >> untrust: aFolder in: aWorkSession [
	| aRecord |
	aRecord := aWorkSession agentFolder manifest
			at: self class trustManifestKey
			ifAbsent: [ ^ 'no trust entry recorded' ].
	^ (GtLCodexTrustFile on: (aFolder fileSystem referenceTo: (aRecord at: 'file')))
		untrust: (aRecord at: 'added')
]

{ #category : 'mcp' }
GtLCodexAgentKind >> useMcpDeliveryChoice: aChoice among: theOfferedChoices in: aLaunchMode [
	| aLabel |
	(aChoice = self mcpDelivery formChoice
		and: [ theOfferedChoices anySatisfy: [ :each | each key = aChoice ] ])
		ifTrue: [ ^ nil ].
	aLabel := aLaunchMode mcpDeliveryLabelOf: self mcpDelivery.
	^ 'Codex gets its MCP servers one way only: '
		, aLabel first asLowercase asString , aLabel allButFirst
		, ' (its one MCP delivery, '
		, (GtLFormChoices keyText: self mcpDelivery formChoice) , '), not '
		, (GtLFormChoices keyText: aChoice)
]

{ #category : 'configuration' }
GtLCodexAgentKind >> writesProjectFilesFor: aSpec [
	"Codex reads .codex/config.toml and .codex/hooks.json only in a folder it trusts, and only a Terminal launch trusts it: through ACP the servers come with session/new."

	^ aSpec launchModeOrNoAgent trustsTheAgentFolder
]

{ #category : 'configuration' }
GtLCodexAgentKind >> writesRulesIntoInstructions [
	"Codex reads no rule files: rules are sections of AGENTS.md."

	^ true
]
