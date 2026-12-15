"
I am the Codex agent kind (the codex CLI): its instructions file AGENTS.md, with the rules as its sections, and skills in .agents/skills. Codex reads an agent folder's .codex/config.toml and .codex/hooks.json only when the Codex home's config.toml trusts the folder, and only a Terminal launch adds that trust (GtLCodexTrustFile): so in a Terminal I write before each launch the run's .codex/config.toml with its MCP servers, and the workbench's hooks in .codex/hooks.json only when the work session's settings chose them (one command text for every folder); through ACP, where nothing trusts the folder and the servers come with session/new, I write no .codex file. I hold my settings (GtLCodexSettings), which become the flags of a launch, and my sign-in type (GtLCodexSetup), which names the Codex home (CODEX_HOME).
A new conversation's id is captured, as Codex takes none at launch: from the SessionStart hook record when the folder has hooks, else from the oldest rollout of the Codex home that started in the agent folder since the launch, of an id no other conversation of the workbench has (capturedIdentityOf:in:, GtLCodexHome); the state comes from the hook records, else from the rollout (liveness:of:in:), and the activity from the rollout (GtLCodexTranscriptReader). The conversations of the Codex home are continued by id, without an import (GtLCodexHomeConversations). Not for Codex yet: the manager's own agent, the agent colour, Bedrock and sub-agents.
"
Class {
	#name : 'GtLCodexAgentKind',
	#superclass : 'GtLCodingAgentKind',
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'sign-in types' }
GtLCodexAgentKind class >> defaultSignInTypes [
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

{ #category : 'sign-in types' }
GtLCodexAgentKind class >> signInTypeRoot [
	^ GtLCodexSetup
]

{ #category : 'sign-in types' }
GtLCodexAgentKind class >> signInTypesSettingKey [
	^ #codexSignInTypes
]

{ #category : 'trust' }
GtLCodexAgentKind class >> trustManifestKey [
	^ 'codexTrust'
]

{ #category : 'testing' }
GtLCodexAgentKind >> acceptsCodexSettings [
	^ true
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
GtLCodexAgentKind >> activityReaderFor: aConversation [
	^ GtLCodexTranscriptReader on: aConversation transcriptFile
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
GtLCodexAgentKind >> commandLineFor: aRun conversation: aConversation in: aWorkSession resume: aBoolean typing: aPrompt [
	"The run's prompt file holds aPrompt when it is not empty, as for Claude Code."

	^ self
		commandLineResuming: aBoolean
		conversationId: aConversation conversationId
		folder: aWorkSession agentFolder directory
		prompt: (aPrompt isEmptyOrNil
				ifTrue: [ nil ]
				ifFalse: [ aWorkSession fileNamed: 'prompt-' , aRun launchId , '.md' ])
		shell: aWorkSession environment platform shell
]

{ #category : 'launching' }
GtLCodexAgentKind >> commandLineResuming: aBoolean conversationId: anIdOrNil folder: aFolder prompt: aPromptFileOrNil shell: aShell [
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
			(self settings commandLineArgumentsFor: self setup)
				do: [ :each | 
					aStream
						space;
						nextPutAll: (self shellWord: each in: aShell) ].
			aPromptFileOrNil
				ifNotNil: [ aStream
						space;
						nextPutAll: (aShell promptArgumentAfterOptionsFrom: aPromptFileOrNil) ] ]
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
GtLCodexAgentKind >> describe: anAgentEvent from: aDictionary [
	"The detail of a start is its source (startup, resume, …), of an end its reason."

	anAgentEvent
		answer: (aDictionary at: 'last_assistant_message' ifAbsent: [ nil ]);
		detail: (aDictionary
				at: 'reason'
				ifAbsent: [ aDictionary at: 'source' ifAbsent: [ nil ] ]);
		transcriptPath: (aDictionary at: 'transcript_path' ifAbsent: [ nil ]);
		conversationId: (aDictionary at: 'session_id' ifAbsent: [ nil ])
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
			summary: [ :aRequest | aRequest agentKind signInSummaryIn: aRequest workbench ].
		GtLAgentFormSection
			id: #model
			title: 'Model'
			content: aField settingsPane
			field: aField
			summary: [ :aRequest | aRequest agentKind settings summaryTextFor: aRequest agentKind setup ]}
]

{ #category : 'conversations' }
GtLCodexAgentKind >> heldConversationRefusal [
	^ 'Codex refuses to resume a conversation another process holds'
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
GtLCodexAgentKind >> mcpDeliveryChoicesFor: aLaunchMode in: aWorkbench [
	"My one way, as aLaunchMode names it: the agent folder's .codex/config.toml in a terminal, the ACP request through ACP."

	^ {(aLaunchMode mcpDeliveryChoiceOf: self mcpDelivery)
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
	"The keys of the settings that Codex reads from the project layer, then one table mcp_servers.<name> per server of the run, by the name the agent sees. A run that acts without asking approves the tools of these servers too: Codex asks for MCP tools even with approvals never, and then refuses them (checked live)."

	| aDictionary theServers |
	aDictionary := self settings projectConfigurationEntriesFor: self setup.
	theServers := OrderedDictionary new.
	(self mcpServersOf: aRun in: aWorkSession)
		do: [ :aServer | 
			| anEntry |
			anEntry := self projectEntryFrom: (aServer claudeEntryIn: aWorkSession).
			self actsWithoutAsking
				ifTrue: [ anEntry at: 'default_tools_approval_mode' put: 'approve' ].
			theServers at: (aServer serverNameIn: aWorkSession) put: anEntry ].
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

{ #category : 'configuration' }
GtLCodexAgentKind >> projectEntryFrom: aServerEntry [
	"Codex's table of one MCP server from the neutral entry: url for HTTP (a header that is one ${NAME} goes by name, env_http_headers), command and args for stdio, whose environment goes by name only (env_vars): no value is written into the file."

	| anEntry theLiteral theByName |
	anEntry := OrderedDictionary new.
	(aServerEntry at: 'type') = 'stdio'
		ifTrue: [ anEntry
				at: 'command' put: (aServerEntry at: 'command');
				at: 'args' put: (aServerEntry at: 'args' ifAbsent: [ #() ]) asArray.
			(aServerEntry at: 'env' ifAbsent: [ Dictionary new ])
				ifNotEmpty: [ :theEnvironment | anEntry at: 'env_vars' put: theEnvironment keys asArray ].
			^ anEntry ].
	anEntry at: 'url' put: (aServerEntry at: 'url').
	theLiteral := OrderedDictionary new.
	theByName := OrderedDictionary new.
	(aServerEntry at: 'headers' ifAbsent: [ Dictionary new ])
		keysAndValuesDo: [ :aName :aValue | 
			(self variableNameOf: aValue)
				ifNil: [ theLiteral at: aName put: aValue ]
				ifNotNil: [ :aVariable | theByName at: aName put: aVariable ] ].
	theLiteral ifNotEmpty: [ anEntry at: 'http_headers' put: theLiteral ].
	theByName ifNotEmpty: [ anEntry at: 'env_http_headers' put: theByName ].
	^ anEntry
]

{ #category : 'initialization' }
GtLCodexAgentKind >> recordWorkbenchSettingsIn: aWorkbench [
	self settings completeHooksIn: aWorkbench
]

{ #category : 'mcp' }
GtLCodexAgentKind >> refusalOfMcpDeliveryChoice: aChoice [
	^ aChoice = self mcpDelivery formChoice
		ifTrue: [ nil ]
		ifFalse: [ 'Codex gets its MCP servers one way only, ' , self mcpDelivery label , ' ('
				, self mcpDelivery formChoice printString , '): ' , aChoice printString
				, ' is not one' ]
]

{ #category : 'accessing' }
GtLCodexAgentKind >> settingsClass [
	^ GtLCodexSettings
]

{ #category : 'command lines' }
GtLCodexAgentKind >> shellPrefix [
	^ setup ifNil: [ '' ] ifNotNil: [ setup shellPrefix ]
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

{ #category : 'configuration' }
GtLCodexAgentKind >> variableNameOf: aValue [
	"NAME when aValue is exactly ${NAME}, else nil."

	^ ((aValue beginsWith: '${')
		and: [ (aValue endsWith: '}') and: [ (aValue allButFirst: 2) allButLast notEmpty ] ])
		ifTrue: [ | aName |
			aName := (aValue allButFirst: 2) allButLast.
			(aName allSatisfy: [ :each | each isAlphaNumeric or: [ each = $_ ] ])
				ifTrue: [ aName ] ]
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
