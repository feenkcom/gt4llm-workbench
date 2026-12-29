"
I am the agent kind of Codex (the codex CLI).

Codex reads AGENTS.md, with the rules as its sections, and skills in .agents/skills. In a folder it trusts, which only a Terminal or detached launch makes ({{gtMethod:GtLAgentRunMode>>#trustsTheAgentFolder}}), it also reads .codex/config.toml, which I write before each such launch from my settings and my MCP delivery ({{gtMethod:GtLCodexAgentKind>>#prepareAgentFolderFor:in:}}), and .codex/hooks.json when the settings ask for the workbench's hooks. Besides my settings ({{gtClass:GtLCodexSettings}}) I hold my sign-in type ({{gtClass:GtLCodexSetup}}), which names the Codex home (its login, config.toml and rollouts, Codex's transcripts), and my MCP delivery.

Before each launch the plan reads Codex's own MCP servers ({{gtMethod:GtLCodexAgentKind>>#ownMcpServersFor:in:}}); my default delivery turns them off for the run, and one named like a server of the work session is refused before anything starts.

Codex takes no id at launch: I capture a conversation's id from the SessionStart hook record, or else from its rollout ({{gtMethod:GtLCodexAgentKind>>#capturedIdentityOf:in:}}), and without hook records I tell from the rollout whether the agent works. Codex resumes a conversation of its home by id from any folder, so a continued conversation is not copied.
"
Class {
	#name : 'GtLCodexAgentKind',
	#superclass : 'GtLCodingAgentKind',
	#instVars : [
		'mcpDelivery'
	],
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
	^ #codexSetupTypes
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

{ #category : 'launching' }
GtLCodexAgentKind >> addBeforeLaunchActionsTo: aPlan in: aWorkSession host: aHost [
	"Before every launch the plan reads Codex's own MCP servers, so the launch turns them off (or keeps them, with the other delivery) and a name collision is refused before anything starts."

	^ (aPlan add: GtLReadOwnMcpServersAction new) index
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

{ #category : 'mcp' }
GtLCodexAgentKind >> codexHomeConfigurationIn: aWorkSession [
	^ GtLCodexConfigurationFile
		file: (self codexHomeIn: aWorkSession) / 'config.toml'
		source: 'the Codex home''s config.toml'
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

{ #category : 'mcp' }
GtLCodexAgentKind >> collisionProblemOf: theOwnServers in: aWorkSession [
	"A server of a Codex layer named like one of this work session's servers cannot be turned off without its own (the ACP adapter would drop the work session's server, in a terminal the tables merge): refused in both deliveries, with the remedies. The names of the work session's servers can hold the port the image bound, so the check runs once the image runs, and the image keeps running."

	| theNames |
	theNames := self givenServerNamesIn: aWorkSession.
	^ (theOwnServers collisionsWith: theNames)
		ifEmpty: [ nil ]
		ifNotEmpty: [ :theCollisions | 
			| aServer |
			aServer := theCollisions first.
			'the Codex configuration (' , aServer source
				, ') defines an MCP server named ' , aServer name
				, ', which would replace this work session''s server: rename it in '
				, (self fileNamedBy: aServer source in: aWorkSession)
				, ', name this work session''s server with its port (the server name option with <port>), or use another Codex home; the agent image keeps running: start a New conversation once it is fixed' ]
]

{ #category : 'launching' }
GtLCodexAgentKind >> commandLineContinuing: aBoolean conversationId: anIdOrNil folder: aFolder prompt: aPromptFileOrNil shell: aShell turningOff: aTurnOffArgumentOrNil [
	"codex [resume <id>] -C <folder> [-c mcp_servers={…}] <settings flags> [-- <prompt>]: a conversation whose id was not captured yet starts a new one. Without -C a resumed conversation works in the folder it started in (checked live)."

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
			aTurnOffArgumentOrNil
				ifNotNil: [ aStream
						nextPutAll: ' -c ';
						nextPutAll: (aShell quoted: aTurnOffArgumentOrNil) ].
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
	"The run's prompt file holds aPrompt when it is not empty, as for Claude Code; Codex's own servers are turned off for the run with -c (turnOffArgumentFor:)."

	^ self
		commandLineContinuing: aBoolean
		conversationId: aConversation conversationId
		folder: aWorkSession agentFolder directory
		prompt: (aPrompt isEmptyOrNil
				ifTrue: [ nil ]
				ifFalse: [ aWorkSession promptFileOf: aRun ])
		shell: aWorkSession system host shell
		turningOff: (self turnOffArgumentFor: aRun)
]

{ #category : 'configuration' }
GtLCodexAgentKind >> configurationContributionsIn: aContext [
	"What the workbench image renders at every start and at Refresh configuration, for the agent image to write into the agent folder: .codex/hooks.json, a whole file the workbench owns (an edited one is kept), only when the run's settings ask for the hooks and Codex reads the folder (writesProjectFilesFor:). A hooks file written before and no longer wanted is removed as other owned files are. The run's .codex/config.toml is written before each launch (prepareAgentFolderFor:in:)."

	((self writesProjectFilesFor: aContext spec) and: [ self settings writesHooks ])
		ifFalse: [ ^ #() ].
	^ {GtLAgentFileContribution
			path: self class hooksFile
			contents: (self hooksFileTextFor: aContext host shell)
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

{ #category : 'acp' }
GtLCodexAgentKind >> continuesAcpSessionsByResume [
	^ true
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
	"hooks.json is the agent image's (the record of the work session and the built-in writer); config.toml is written before each launch (the folder's configuration record)."

	anAgentFolderOrNil ifNil: [ ^ #() ].
	^ ({self class hooksFile
			-> (anAgentFolderOrNil imageRecords
					select: [ :each | each writerType = GtLWorkbenchConfigurationWriter jsonType ]).
		self class projectConfigurationFile -> {anAgentFolderOrNil configuration}}
		select: [ :each | each value anySatisfy: [ :aRecord | aRecord isEditedFile: each key ] ]
		thenCollect: [ :each | each key ])
		collect: [ :each | 
			'the agent folder''s ' , each
				, ' was edited since the workbench wrote it: it is kept as it is, and the workbench no longer writes it' ]
]

{ #category : 'environment' }
GtLCodexAgentKind >> entriesOriginLabel [
	^ 'Codex settings'
]

{ #category : 'data locations' }
GtLCodexAgentKind >> entryReaderFor: aTranscript [
	^ GtLSessionEntryReader codexOn: aTranscript file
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
	"A note, not a problem: the terminal's login shell may have a longer PATH than the one the workbench image inherited."

	| aPath |
	(self executable includes: $/) ifTrue: [ ^ #() ].
	aPath := aWorkbench system inheritedEnvironment at: 'PATH' ifAbsent: [ ^ #() ].
	((aPath substrings: ':')
		anySatisfy: [ :each | (aWorkbench layout fileAt: each , '/' , self executable) exists ])
		ifTrue: [ ^ #() ].
	^ {self executable , ' is not found on the PATH the workbench inherited ('
			, aPath , '): install Codex, or give its absolute path as the executable'}
]

{ #category : 'mcp' }
GtLCodexAgentKind >> fileNamedBy: aSourceText in: aWorkSession [
	(aSourceText includesSubstring: 'Codex home')
		ifTrue: [ ^ ((self codexHomeIn: aWorkSession) / 'config.toml') fullName ].
	(aSourceText includesSubstring: self class projectConfigurationFile)
		ifTrue: [ ^ (aWorkSession agentFolder directory resolveString: self class projectConfigurationFile) fullName ].
	^ 'the Codex layer that defines it'
]

{ #category : 'mcp' }
GtLCodexAgentKind >> folderConfigurationIn: aWorkSession [
	^ GtLCodexConfigurationFile
		file: (aWorkSession agentFolder directory resolveString: self class projectConfigurationFile)
		source: 'the folder''s ' , self class projectConfigurationFile
]

{ #category : 'form' }
GtLCodexAgentKind >> formFieldClass [
	^ GtLCodexFieldElement
]

{ #category : 'form' }
GtLCodexAgentKind >> formSectionId [
	^ #codex
]

{ #category : 'mcp' }
GtLCodexAgentKind >> givenServerNamesIn: aWorkSession [
	"The names this work session's servers have for the agent (the port resolved)."

	^ (aWorkSession mcpServers collect: [ :each | each serverNameIn: aWorkSession ]) asArray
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
	^ ((GtLCanonicalJson
		textOf: (OrderedDictionary new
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

{ #category : 'mcp' }
GtLCodexAgentKind >> isWorkbenchProjectFileIn: aWorkSession [
	"The folder's .codex/config.toml is the one the workbench writes for a terminal launch while the manifest records it as owned and not edited since."

	| aConfiguration aPath |
	aConfiguration := aWorkSession agentFolder configuration.
	aPath := self class projectConfigurationFile.
	^ (aConfiguration ownsFile: aPath) and: [ (aConfiguration isEditedFile: aPath) not ]
]

{ #category : 'accessing' }
GtLCodexAgentKind >> label [
	^ 'Codex'
]

{ #category : 'launching' }
GtLCodexAgentKind >> launchVariablesFor: aRun in: aWorkSession [
	"Through ACP, CODEX_CONFIG turns off Codex's own servers for the run (the adapter reads it, the CLI does not), merged over the one the adapter would otherwise get: the agent environment's, else the one the workbench image inherited."

	| theVariables theOff |
	theVariables := self launchVariablesIn: aWorkSession.
	(self mcpDelivery turnsOffItsOwnServers
		and: [ aRun mcpServers ownServers notNil ]) ifFalse: [ ^ theVariables ].
	theOff := aRun mcpServers ownServers
			serversToTurnOffExcept: aRun mcpServers givenNames.
	theOff ifEmpty: [ ^ theVariables ].
	theVariables
		at: 'CODEX_CONFIG'
		put: (aRun mcpServers ownServers
				codexConfigJsonOver: (aWorkSession resolvedAgentEnvironment
						at: 'CODEX_CONFIG'
						ifAbsent: [ aWorkSession workbench system inheritedEnvironment
								at: 'CODEX_CONFIG'
								ifAbsent: [ nil ] ])
				except: aRun mcpServers givenNames).
	^ theVariables
]

{ #category : 'launching' }
GtLCodexAgentKind >> launchVariablesIn: aWorkSession [
	"The hook command of .codex/hooks.json is the same in every agent folder: the registry comes from here. CODEX_HOME is always the one the workbench reads the rollouts from, also when the sign-in type leaves it to Codex's default: a CODEX_HOME the agent image or the workbench image inherited never wins."

	^ OrderedDictionary new
		at: GtLShellDialect registryVariableName
			put: aWorkSession workbench layout registryDirectory fullName;
		at: 'CODEX_HOME' put: (self codexHomeIn: aWorkSession) fullName;
		yourself
]

{ #category : 'mcp' }
GtLCodexAgentKind >> listingCommandIn: aWorkSession [
	"codex mcp list --json as the launch would run Codex: the adapter's own codex through ACP (or CODEX_PATH when the agent environment sets it), else the executable resolved as a terminal would find it; with the run's CODEX_HOME and HOME, in the agent folder."

	^ (GtLCommand
		executable: (self listingExecutableIn: aWorkSession)
		arguments: #('mcp' 'list' '--json'))
		workingDirectory: aWorkSession agentFolder directory;
		environment: (Dictionary new
				at: 'CODEX_HOME' put: (self codexHomeIn: aWorkSession) fullName;
				at: 'HOME' put: aWorkSession agentHome fullName;
				yourself);
		yourself
]

{ #category : 'mcp' }
GtLCodexAgentKind >> listingExecutableIn: aWorkSession [
	"The codex the launch runs, as a path the host's processes service runs: through ACP the adapter's own codex (or CODEX_PATH of the agent environment), in a terminal the codex a terminal finds on the PATH."

	| anEnvironment aPath |
	aWorkSession runMode drivesTheAgentThroughAcp
		ifTrue: [ anEnvironment := aWorkSession resolvedAgentEnvironment.
			^ (anEnvironment at: 'CODEX_PATH' ifAbsent: [ nil ])
				ifNil: [ aWorkSession system host
						nativePathOf: ((aWorkSession runMode adapterIn: aWorkSession) executableIn: aWorkSession)
								parent / 'codex' ] ].
	(self executable includes: $/) ifTrue: [ ^ self executable ].
	aPath := aWorkSession workbench system inheritedEnvironment
			at: 'PATH'
			ifAbsent: [ ^ self executable ].
	^ (aPath substrings: ':')
		detect: [ :each | (aWorkSession workbench layout fileAt: each , '/' , self executable) exists ]
		ifFound: [ :aFolder | aFolder , '/' , self executable ]
		ifNone: [ self executable ]
]

{ #category : 'state' }
GtLCodexAgentKind >> liveness: aLiveness of: aRun in: aWorkSession [
	"A run without hook records (the user has not trusted the hooks) works while its rollout has a task started and not completed (the turn starts and ends GtLCodexDecoder reads), and else waits for the user; with hook records, or a run mode that tells (ACP), the state is theirs."

	(aLiveness isAlive
		and: [ aLiveness isWorking isNil and: [ aRun latestEvent isNil ] ])
		ifFalse: [ ^ aLiveness ].
	^ (aWorkSession agent conversationOf: aRun) activity isWorking
		ifNil: [ aLiveness ]
		ifNotNil: [ :isWorking | 
			(GtLAgentLiveness aliveNeedingPermission: false working: isWorking)
				setContextUsage: aLiveness contextUsage;
				yourself ]
]

{ #category : 'accessing' }
GtLCodexAgentKind >> mcpDelivery [
	"How the run's MCP servers reach Codex: only the run's, Codex's own turned off (GtLCodexTurnsOffItsOwnMcpDelivery), unless chosen otherwise."

	^ mcpDelivery ifNil: [ mcpDelivery := GtLCodexTurnsOffItsOwnMcpDelivery new ]
]

{ #category : 'accessing' }
GtLCodexAgentKind >> mcpDelivery: aMcpDelivery [
	mcpDelivery := aMcpDelivery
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

{ #category : 'mcp' }
GtLCodexAgentKind >> ownMcpServersFor: aStepOrNil in: aWorkSession [
	"What Codex would load in the agent folder: its listing, run without blocking (15 s), else a text scan of the Codex home's config.toml, with a note. A launch that trusts the agent folder adds the servers of the folder's .codex/config.toml the user wrote, which the listing misses before the first launch trusts the folder. Reads only: through ACP the plan's step first removes the workbench's own .codex/config.toml (prepareListingFor:in:). The workbench's own file in a terminal holds the previous run's servers, which Prepare launch rewrites: they are not the agent's own. The output is parsed in memory; nothing of it is traced or written but the names, transports, places and sources."

	| aCommand aResult aRunError theHome theFolder theOwnedNames theServers aReadBy aNote |
	theHome := self codexHomeConfigurationIn: aWorkSession.
	theFolder := self folderConfigurationIn: aWorkSession.
	theOwnedNames := (self isWorkbenchProjectFileIn: aWorkSession)
			ifTrue: [ theFolder serverNames ]
			ifFalse: [ #() ].
	aCommand := self listingCommandIn: aWorkSession.
	aRunError := nil.
	aResult := [ aWorkSession system host processes
			runCapturing: aCommand
			timeout: 15 seconds ]
			on: Error
			do: [ :anError | 
				aRunError := anError messageText.
				anError return: nil ].
	aReadBy := (aCommand executable isString
			ifTrue: [ aCommand executable ]
			ifFalse: [ aCommand executable fullName ]) , ' mcp list --json'.
	theServers := (aResult notNil and: [ aResult isSuccess ])
			ifTrue: [ [ (GtLCanonicalJson read: aResult output)
					collect: [ :each | 
						GtLAgentOwnMcpServer
							fromCodexListEntry: each
							source: (self
									sourceOf: (each at: 'name')
									home: theHome
									folder: theFolder
									owned: theOwnedNames) ] ]
					on: Error
					do: [ :anError | anError return: nil ] ]
			ifFalse: [ nil ].
	theServers
		ifNil: [ aNote := aRunError notNil
					ifTrue: [ 'the listing could not run (' , aRunError asString
							, '): the configuration files were read instead' ]
					ifFalse: [ aResult isNil
							ifTrue: [ 'the listing did not end within 15 seconds: the configuration files were read instead' ]
							ifFalse: [ 'the listing failed (exit ' , aResult exitCode printString
									, '): the configuration files were read instead' ] ].
			aReadBy := 'the configuration files'.
			theServers := theHome servers ].
	(aWorkSession runMode trustsTheAgentFolder and: [ theOwnedNames isEmpty ])
		ifTrue: [ theServers := theServers
					, (theFolder servers
							reject: [ :each | theServers anySatisfy: [ :aListed | aListed name = each name ] ]) ].
	^ GtLAgentOwnMcpServers
		servers: (theServers
				reject: [ :each | 
					(theOwnedNames includes: each name)
						and: [ (theHome serverNames includes: each name) not ] ])
		readBy: aReadBy
		note: aNote
]

{ #category : 'launching' }
GtLCodexAgentKind >> prepareAgentFolderFor: aRun in: aWorkSession [
	"Writes the run's .codex/config.toml as a file the workbench owns: a file the user edited since is kept, and the Prepare launch step says so. Through ACP nothing: Codex does not read the folder's .codex there, and the plan removed the workbench's own file before it listed Codex's servers."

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

{ #category : 'mcp servers' }
GtLCodexAgentKind >> prepareListingFor: aContext in: aWorkSession [
	"Through ACP the workbench's own .codex/config.toml goes first: a Terminal launch's servers, which the adapter would prefer to the requested ones."

	(aWorkSession runMode drivesTheAgentThroughAcp
		and: [ self isWorkbenchProjectFileIn: aWorkSession ])
		ifTrue: [ aWorkSession agentFolder
				updateManifest: [ aWorkSession agentFolder configuration
						releaseOwnedFile: self class projectConfigurationFile ].
			aContext
				ifNotNil: [ aContext
						note: 'removed the workbench''s ' , self class projectConfigurationFile ] ]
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

{ #category : 'converting' }
GtLCodexAgentKind >> readSpecParameters: aDictionary [
	"A spec without mcpDelivery turns Codex's own servers off."

	super readSpecParameters: aDictionary.
	mcpDelivery := (aDictionary at: 'mcpDelivery' ifAbsent: [ nil ])
			ifNotNil: [ :aRecord | self mcpDeliveryFrom: aRecord ]
]

{ #category : 'initialization' }
GtLCodexAgentKind >> recordWorkbenchSettingsIn: aWorkbench [
	self settings completeHooksIn: aWorkbench
]

{ #category : 'accessing' }
GtLCodexAgentKind >> settingsClass [
	^ GtLCodexSettings
]

{ #category : 'form' }
GtLCodexAgentKind >> setupFormSummaryOf: aRequest [
	^ self setupSummaryIn: aRequest workbench
]

{ #category : 'configuration' }
GtLCodexAgentKind >> skillsFolder [
	^ '.agents/skills'
]

{ #category : 'mcp' }
GtLCodexAgentKind >> sourceOf: aName home: aHomeFile folder: aFolderFile owned: theOwnedNames [
	(aHomeFile serverNames includes: aName) ifTrue: [ ^ aHomeFile source ].
	((aFolderFile serverNames includes: aName) and: [ (theOwnedNames includes: aName) not ])
		ifTrue: [ ^ aFolderFile source ].
	^ 'another layer of Codex'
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

	| aFile aTrustFile aKey anAdded |
	aFile := self trustFileIn: aWorkSession.
	aTrustFile := GtLCodexTrustFile on: aFile.
	aKey := self trustKeyOf: aFolder in: aWorkSession.
	anAdded := aTrustFile trust: aKey through: aWorkSession system host.
	anAdded
		ifNil: [ ^ (aTrustFile isTrusted: aKey)
				ifTrue: [ 'already trusted' ]
				ifFalse: [ 'not trusted: ' , aFile fullName
						, ' has a table of the folder with trust_level '
						, ((aTrustFile trustLevelFor: aKey) ifNil: [ 'unset' ])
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

{ #category : 'launching' }
GtLCodexAgentKind >> turnOffArgumentFor: aRun [
	"mcp_servers={…} as one -c override: an inline table that turns off, for the run, each enabled server of Codex's own configuration that is not the run's; nil when there is none or the delivery keeps them."

	| aTable |
	(self mcpDelivery turnsOffItsOwnServers
		and: [ aRun notNil and: [ aRun mcpServers ownServers notNil ] ])
		ifFalse: [ ^ nil ].
	aTable := aRun mcpServers ownServers
			codexTurnOffTableExcept: aRun mcpServers givenNames.
	aTable ifEmpty: [ ^ nil ].
	^ 'mcp_servers=' , (GtLTomlWriter inline: aTable)
]

{ #category : 'trust' }
GtLCodexAgentKind >> untrust: aFolder in: aWorkSession [
	| aRecord |
	aRecord := aWorkSession agentFolder manifest
			at: self class trustManifestKey
			ifAbsent: [ ^ 'no trust entry recorded' ].
	^ (GtLCodexTrustFile on: (aFolder fileSystem referenceTo: (aRecord at: 'file')))
		untrust: (aRecord at: 'added')
		through: aWorkSession system host
]

{ #category : 'spec' }
GtLCodexAgentKind >> useMcpDeliveryChoice: aChoice among: theOfferedChoices in: aRunMode [
	(theOfferedChoices anySatisfy: [ :each | each key = aChoice ])
		ifTrue: [ self mcpDelivery: (GtLFormChoices classUnder: GtLMcpDelivery at: aChoice) new.
			^ nil ].
	^ 'Codex gets its MCP servers in one of two ways: codexRunOnly, only the run''s servers with the Codex configuration''s own turned off, or codexConfig, the run''s and the Codex configuration''s servers; not '
		, aChoice
]

{ #category : 'converting' }
GtLCodexAgentKind >> writeSpecParametersTo: aDictionary [
	"The delivery only when it is not the default, so the record and the configuration digest of an earlier spec stay as they were."

	super writeSpecParametersTo: aDictionary.
	(self mcpDelivery isResolved and: [ self mcpDelivery isDefault ])
		ifFalse: [ aDictionary at: 'mcpDelivery' put: self mcpDelivery asSpecDictionary ]
]

{ #category : 'configuration' }
GtLCodexAgentKind >> writesProjectFilesFor: aSpec [
	"Codex reads .codex/config.toml and .codex/hooks.json only in a folder it trusts, and only a Terminal launch trusts it: through ACP the servers come with session/new."

	^ aSpec runModeOrNoAgent trustsTheAgentFolder
]

{ #category : 'configuration' }
GtLCodexAgentKind >> writesRulesIntoInstructions [
	"Codex reads no rule files: rules are sections of AGENTS.md."

	^ true
]
