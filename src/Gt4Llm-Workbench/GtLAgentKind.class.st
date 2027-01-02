"
I am the kind of agent a work session runs, such as Claude Code or Codex.

I keep the workbench independent of one agent: whatever differs between agents asks me. What I answer:
- what my agent reads in its agent folder: its instructions file and the folders the configuration parts write to ({{gtMethod:GtLAgentKind>>#rulesFolder}}, skillsFolder, subAgentsFolder; nil for what it does not read);
- what the workbench adds there for it: hooks, settings keys, files of my own ({{gtMethod:GtLAgentKind>>#configurationContributionsIn:}});
- the command line of a new or a continued conversation ({{gtMethod:GtLAgentKind>>#commandLineFor:conversation:in:continuing:}});
- how a new conversation gets its id, given before the launch or captured from the agent ({{gtMethod:GtLAgentKind>>#identityModeIn:}});
- where its transcript is, and the reader of that transcript ({{gtMethod:GtLAgentKind>>#entryReaderFor:}}).

I also turn my agent's hook records into agent-neutral events, trust or untrust a folder for my agent, and list the conversations of my agent's own store that a new work session can continue ({{gtMethod:GtLAgentKind>>#continuableConversationsFor:}}).

A request chooses me and the run mode as two separate choices ({{gtMethod:GtLWorkSessionRequest>>#useAgentKind:}}, {{gtMethod:GtLWorkSessionRequest>>#useRunMode:}}). The spec ({{gtClass:GtLWorkSessionSpec}}) keeps me as data, under a type name rather than a class name ({{gtClass:GtLTypedRecord}}). A coding agent is a subclass of {{gtClass:GtLCodingAgentKind}}, which says what a new one needs; the examples add a script agent.
"
Class {
	#name : 'GtLAgentKind',
	#superclass : 'GtLTypedRecord',
	#instVars : [
		'executable'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'setup types' }
GtLAgentKind class >> defaultSetupTypes [
	"The setup types a workbench offers for me until its setting says otherwise, the first one being the type of a new request."

	^ #()
]

{ #category : 'form' }
GtLAgentKind class >> formChoices [
	^ GtLFormChoices choicesUnder: self
]

{ #category : 'testing' }
GtLAgentKind class >> isAbstract [
	^ self == GtLAgentKind
]

{ #category : 'tools' }
GtLAgentKind class >> isOfferedByTheTools [
	"Whether launchWorkSession offers my agent by its toolName."

	^ false
]

{ #category : 'persistence' }
GtLAgentKind class >> jsonRole [
	^ #agentKind
]

{ #category : 'setup types' }
GtLAgentKind class >> notOfferedText [
	^ 'not offered by this workbench'
]

{ #category : 'setup types' }
GtLAgentKind class >> setupRowLabel [
	"How the work session's Overview names my setup type."

	^ 'Setup type'
]

{ #category : 'setup types' }
GtLAgentKind class >> setupTypeClasses [
	"Every setup type I know, in the order of the form. Those that exist only for the examples are not among them: a workbench offers them only where it names them."

	^ self setupTypeRoot
		ifNil: [ #() ]
		ifNotNil: [ :aRoot | 
			((GtLFormChoices classesUnder: aRoot)
				reject: [ :each | each isOfferedOnlyInExamples ]) asArray ]
]

{ #category : 'setup types' }
GtLAgentKind class >> setupTypeNoun [
	"How my texts name one of my setup types; a kind whose types have a name of their own says so."

	^ 'setup type'
]

{ #category : 'setup types' }
GtLAgentKind class >> setupTypeRoot [
	"The class whose registered subclasses are my setup types, as form choices; nil: I have none."

	^ nil
]

{ #category : 'setup types' }
GtLAgentKind class >> setupTypesNoun [
	"How my texts name my setup types together, as the Settings view's type of the setting that offers them."

	^ 'setup types'
]

{ #category : 'setup types' }
GtLAgentKind class >> setupTypesSetting [
	^ GtLSetupTypesSetting forAgentKind: self
]

{ #category : 'setup types' }
GtLAgentKind class >> setupTypesSettingDescription [
	^ 'The ' , self setupTypesNoun
		, ' the New session form and the MCP tools offer for ' , self formLabel
		, ', one checkbox each; at least one stays checked. The first one in the list is the '
		, self setupTypeNoun
		, ' of a new work session. A request, profile or work session that uses a type no longer offered keeps it: it is shown as not offered by this workbench, and Create still works; a script sets any type programmatically. The settings a '
		, self setupTypeNoun , ' has of its own show here only while it is offered.'
]

{ #category : 'setup types' }
GtLAgentKind class >> setupTypesSettingKey [
	"The key of the workbench setting that lists the setup types offered for me; nil: I have no such setting."

	^ nil
]

{ #category : 'setup types' }
GtLAgentKind class >> setupTypesSettingLabel [
	^ self formLabel , ': ' , self setupTypesNoun , ' offered'
]

{ #category : 'tools' }
GtLAgentKind class >> toolName [
	"How the workbench MCP tools name my agent: launchWorkSession's agent, and the agent of listWorkSessions and listProfiles."

	^ self jsonType
]

{ #category : 'acp' }
GtLAgentKind >> acpAdapter [
	"The ACP adapter, pinned, that runs my agent; nil when I do not run through ACP."

	^ nil
]

{ #category : 'acp' }
GtLAgentKind >> acpClientClassName [
	"The name of the Gt4Llm-ACP client class that drives my agent in the agent image; nil when I do not run through ACP."

	^ nil
]

{ #category : 'launching' }
GtLAgentKind >> acpRequestEntries [
	^ OrderedDictionary new
]

{ #category : 'testing' }
GtLAgentKind >> actsWithoutAsking [
	^ false
]

{ #category : 'launching' }
GtLAgentKind >> addBeforeLaunchActionsTo: aPlan in: aWorkSession host: aHost [
	"The actions of my agent before Prepare launch; answers the index of the step whose output ownMcpServers the run records, or nil. None by default."

	^ nil
]

{ #category : 'environment' }
GtLAgentKind >> addVariablesTo: anAgentEnvironment [
	
]

{ #category : 'data locations' }
GtLAgentKind >> agentDataPlaceFor: aSpec in: aWorkbench [
	"Where my agent keeps what it knows of an agent folder, such as its memory, its conversations and its trust, for an agent of aSpec; nil when I cannot tell."

	^ nil
]

{ #category : 'validating' }
GtLAgentKind >> agentDataPlaceNoteOf: theirPlace mine: myPlace [
	"The end of the note of sharedAgentFolderNotesFor:with:in:, after 'which '."

	^ 'keeps its data in ' , theirPlace fullName , ', not in ' , myPlace fullName
]

{ #category : 'data locations' }
GtLAgentKind >> awaitedTranscriptFileOf: aConversation in: aWorkSession [
	"The transcript of aConversation, which has an id but had no transcript yet when it got it; asked at every read until it is there."

	^ self transcriptFileFor: aConversation conversationId in: aWorkSession
]

{ #category : 'conversations' }
GtLAgentKind >> canContinue: aConversationToContinue [
	^ aConversationToContinue isContinuedBy: self
]

{ #category : 'testing' }
GtLAgentKind >> canRunTheWorkbenchAgent [
	"The workbench agent needs a command line without a run: freshCommandLineWithMcpConfiguration:prompt:shell:."

	^ false
]

{ #category : 'identity' }
GtLAgentKind >> capturedIdentityOf: aRun in: aWorkSession [
	"For a run whose agent gave its id neither at the launch nor by a hook record: the id -> transcript file my own files show, or nil. Most agents give it otherwise."

	^ nil
]

{ #category : 'accessing' }
GtLAgentKind >> claudeAgentKind [
	"Myself when I am Claude Code, else nil: what a request or a work session answers as its Claude Code kind."

	^ nil
]

{ #category : 'acp' }
GtLAgentKind >> claudeCodeSettingsThroughAcp [
	"The Claude Code settings an ACP launch passes in the settings of the Claude Code options (claudeCodeOptions): none but Claude Code's."

	^ OrderedDictionary new
]

{ #category : 'accessing' }
GtLAgentKind >> codexAgentKind [
	"Myself when I am Codex, else nil: what a request answers as its Codex kind."

	^ nil
]

{ #category : 'launching' }
GtLAgentKind >> commandLineFor: aRun conversation: aConversation in: aWorkSession continuing: aBoolean [
	self subclassResponsibility
]

{ #category : 'initialization' }
GtLAgentKind >> completeIn: aWorkbench [
	self completeIn: aWorkbench environment: nil
]

{ #category : 'initialization' }
GtLAgentKind >> completeIn: aWorkbench environment: anAgentEnvironmentOrNil [
	"What I take from the workbench, for an agent of anAgentEnvironmentOrNil, such as a profile's: nothing by default. Subclasses override this one; completeIn: comes here."

	
]

{ #category : 'configuration' }
GtLAgentKind >> configurationContributionsIn: aContext [
	"What the workbench image renders for me at every start and at Refresh configuration, and the agent image writes into the agent folder (GtLAgentConfigurationRenderer, GtLWorkbenchConfigurationWriter), besides the files of the configuration parts: hooks, settings keys, files of my own."

	^ #()
]

{ #category : 'configuration' }
GtLAgentKind >> configurationIsStaleFor: aRunMode in: aWorkSession [
	"Whether the configuration rendered in the agent folder (configurationContributionsIn:) is not what a launch in aRunMode needs, so a launch in the running image refreshes it first (GtLAgentLaunchPlanner>>#addStepsTo:for:from:)."

	^ false
]

{ #category : 'conversations' }
GtLAgentKind >> continuableConversationsFor: aRequest [
	"The conversations of my own store that a work session of aRequest can continue (a GtLAgentConversationStore), or nil."

	^ nil
]

{ #category : 'acp' }
GtLAgentKind >> continuesAcpSessionsByResume [
	"Whether the agent image continues a stored ACP session of this agent by resume when its gt4llm can (GtLAcpSessionDriver>>#continuesByResumeOnly:in:), so a workbench image that knows the agent image cannot asks for a load instead."

	^ false
]

{ #category : 'accessing' }
GtLAgentKind >> defaultExecutable [
	^ self subclassResponsibility
]

{ #category : 'environment' }
GtLAgentKind >> entriesOriginLabel [
	^ 'agent settings'
]

{ #category : 'activity' }
GtLAgentKind >> entryReaderFor: aTranscript [
	"gt4llm's GtLSessionEntryReader of the transcript's file, with the decoder of this agent's own format (a GtLSessionDecoder), whose entries GtLAgentActivityBuilder applies to the transcript's agent-neutral GtLAgentActivity."

	^ self subclassResponsibility
]

{ #category : 'environment' }
GtLAgentKind >> environmentEntries [
	^ #()
]

{ #category : 'activity' }
GtLAgentKind >> estimatedContextUsageOf: anActivity settings: anAgentSettingsOrNil [
	"How full the context is, estimated from the transcript's latest context size and what the run's settings say, for an agent whose transcript does not report its window; nil when I cannot estimate it."

	^ nil
]

{ #category : 'hooks' }
GtLAgentKind >> eventFromRecordFile: aFile [
	| aData anEvent |
	aData := GtLAgentEvent dataOfFile: aFile.
	anEvent := GtLAgentEvent
			launchId: (GtLAgentEvent launchIdOfFile: aFile)
			kind: (self
					eventKindOfHookNamed: (GtLAgentEvent hookNameOfFile: aFile) asLowercase
					data: aData)
			time: (DateAndTime fromUnixTime: (GtLAgentEvent epochOfFile: aFile)).
	anEvent data: aData.
	self fillEvent: anEvent fromRecord: aData.
	^ anEvent
]

{ #category : 'hooks' }
GtLAgentKind >> eventKindOfHookNamed: aHookName data: aDictionary [
	"The agent-neutral kind (#started, #prompted, #turnEnded, #needsPermission, #conversationEnded, #ended) of one of my hook records."

	^ #unknown
]

{ #category : 'accessing' }
GtLAgentKind >> executable [
	^ executable ifNil: [ self defaultExecutable ]
]

{ #category : 'accessing' }
GtLAgentKind >> executable: aString [
	executable := aString
]

{ #category : 'hooks' }
GtLAgentKind >> fillEvent: anAgentEvent fromRecord: aDictionary [
	"Copies the answer, detail, transcript path and conversation id of one of my hook records into the event; a kind without hook records copies nothing."

	
]

{ #category : 'folders' }
GtLAgentKind >> folderNameFormOf: aName [
	"Under which form two folder names beside each other name the same folder for me: in any case, as on a case-insensitive volume (APFS by default)."

	^ aName asLowercase
]

{ #category : 'configuration' }
GtLAgentKind >> folderRecord [
	"What of me configures an agent folder (GtLAgentSpec>>#folderConfigurationDigest): my type; my subclasses add what they write into the folder. What each run passes on its own, such as the model, the effort, the permission mode, the language, the executable, the Claude folder, the memory or the run mode, is not in it, so the work sessions that share a folder may differ in it."

	^ OrderedDictionary new
		at: 'type' put: self class jsonType;
		yourself
]

{ #category : 'accessing' }
GtLAgentKind >> formChoice [
	^ self class jsonType asSymbol
]

{ #category : 'form' }
GtLAgentKind >> formSectionsFor: aForm [
	"The New session form's sections of my own settings (GtLFormSection), shown after the Image section; their field elements refresh aForm after each edit. None by default."

	^ #()
]

{ #category : 'launching' }
GtLAgentKind >> freshCommandLineWithMcpConfiguration: aFile prompt: aPromptFileOrNil shell: aShell [
	"A new conversation whose identity nobody tracks, with the MCP servers of aFile only and the prompt in aPromptFileOrNil, in the host's shell."

	^ self subclassResponsibility
]

{ #category : 'views' }
GtLAgentKind >> gtAgentKindFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Agent kind';
		priority: 5;
		question: 'Which program does this agent kind run, how does it reach the agent, and what can it do?';
		items: [ self kindFacts ];
		column: 'Fact'
			text: [ :each | each key ]
			width: 240;
		column: 'Value' text: [ :each | GtLViewText of: each value ];
		send: [ :each | each value ]
]

{ #category : 'conversations' }
GtLAgentKind >> heldConversationRefusal [
	"Why my agent refuses to continue a conversation that a live run of another process holds, or nil when it does not refuse."

	^ nil
]

{ #category : 'hooks' }
GtLAgentKind >> hookCommandFor: anEventName in: aWorkSession [
	^ self
		hookCommandFor: anEventName
		registry: aWorkSession workbench layout registryDirectory fullName
		shell: aWorkSession system host shell
]

{ #category : 'hooks' }
GtLAgentKind >> hookCommandFor: anEventName registry: aRegistryPath shell: aShell [
	"The command of the workbench's hook for anEventName, in the shell of the host: it writes the hook's input as a record into the registry folder, which the workbench image reads (GtLAgentEvent); the same text whoever writes the agent folder, the workbench image or the agent image."

	^ aShell registryHookCommandFor: anEventName registry: aRegistryPath
]

{ #category : 'accessing' }
GtLAgentKind >> identityMode [
	^ #preAssigned
]

{ #category : 'conversations' }
GtLAgentKind >> identityModeIn: aWorkSession [
	"How a new conversation of aWorkSession gets its id: given before the launch (#preAssigned) or captured from the agent (#captured), as the run mode says."

	^ aWorkSession runMode identityModeFor: self
]

{ #category : 'conversations' }
GtLAgentKind >> importConversation: aConversationToContinue into: aWorkSession [
	"Answers a conversation of aWorkSession that continues aConversationToContinue, with its transcript where I look for it, and its origin."

	^ self
		error: self label , ' cannot continue a conversation of '
				, aConversationToContinue agentName
]

{ #category : 'hooks' }
GtLAgentKind >> installedHookEvents [
	"The hook events this agent kind installs in an agent folder; each writes a record through hookCommandFor:in:."

	^ #()
]

{ #category : 'configuration' }
GtLAgentKind >> instructionsFileName [
	^ 'AGENTS.md'
]

{ #category : 'views' }
GtLAgentKind >> kindFacts [
	"The rows of my Agent kind view."

	^ {'Choice in the form' -> self formChoice.
		'Program' -> self executable.
		'Acts without asking' -> self actsWithoutAsking.
		'Can run the workbench agent' -> self canRunTheWorkbenchAgent.
		'ACP client' -> self acpClientClassName.
		'Continues ACP sessions by resume' -> self continuesAcpSessionsByResume}
]

{ #category : 'launching' }
GtLAgentKind >> launchRefusalIn: aRunMode continuing: aBoolean for: aWorkSession [
	"Why a launch of my agent in aRunMode cannot start now, or nil; aBoolean tells a continuation of the current conversation. Prepare launch asks it when it runs (GtLPrepareLaunchAction>>#performIn:)."

	^ nil
]

{ #category : 'launching' }
GtLAgentKind >> launchVariablesFor: aRun in: aWorkSession [
	"The variables of a launch of aRun (launchVariablesIn: by default)."

	^ self launchVariablesIn: aWorkSession
]

{ #category : 'launching' }
GtLAgentKind >> launchVariablesIn: aWorkSession [
	"Name -> value of what the wrapper or the ACP request exports for a run of mine besides GTL_WORKBENCH_LAUNCH_ID: none by default."

	^ OrderedDictionary new
]

{ #category : 'state' }
GtLAgentKind >> liveness: aLiveness of: aRun in: aWorkSession [
	"What the monitor knows of an agent run, completed by what only I can tell; most agents add nothing to what their run mode and hook records say."

	^ aLiveness
]

{ #category : 'configuration' }
GtLAgentKind >> mcpConfigurationFor: aRun in: aWorkSession [
	"The run's own MCP configuration file, nil for a kind that gets its servers another way."

	^ nil
]

{ #category : 'mcp' }
GtLAgentKind >> mcpDelivery [
	"How the run's MCP servers reach my agent: the run's own file, strictly, unless a kind offers the choice."

	^ GtLStrictRunMcpDelivery new
]

{ #category : 'mcp' }
GtLAgentKind >> mcpDeliveryChoiceIn: aRunMode [
	"The one of my mcpDeliveryChoicesIn: aRunMode that stands for my delivery."

	^ aRunMode mcpDeliveryChoiceOf: self mcpDelivery
]

{ #category : 'mcp' }
GtLAgentKind >> mcpDeliveryChoicesIn: aRunMode [
	"The ways the run's MCP servers can reach my agent in aRunMode (choice -> label), the choices useMcpDeliveryChoice:among:in: takes among those the workbench offers (offeredMcpDeliveryChoicesFor:in:): none unless a kind has them."

	^ #()
]

{ #category : 'mcp' }
GtLAgentKind >> mcpDeliveryClasses [
	"The deliveries made for my agent (GtLMcpDelivery class>>#agentKindClass)."

	^ (GtLFormChoices classesUnder: GtLMcpDelivery)
		select: [ :each | self class includesBehavior: each agentKindClass ]
]

{ #category : 'mcp' }
GtLAgentKind >> mcpDeliveryNoteIn: aRunMode [
	"What the MCP section says under how I get the run's servers in aRunMode, nil for nothing."

	^ aRunMode mcpDeliveryNoteFor: self
]

{ #category : 'mcp' }
GtLAgentKind >> mcpDeliveryNoteThroughAcp [
	^ nil
]

{ #category : 'mcp' }
GtLAgentKind >> mcpServersOf: aRun in: aWorkSession [
	^ aRun mcpServers serviceNames
		collect: [ :aName | 
			(aWorkSession mcpServerNamed: aName)
				ifNil: [ self error: 'no MCP server named ' , aName ] ]
]

{ #category : 'memory' }
GtLAgentKind >> memoryChoiceTextIn: aLayout [
	"My memory choice as launchWorkSession's memory takes it and listWorkSessions reports it; nil for an agent without one."

	^ nil
]

{ #category : 'memory' }
GtLAgentKind >> memoryOverviewRowsIn: aWorkSession [
	"The Overview's rows that say where my agent keeps its memory."

	^ #()
]

{ #category : 'conversations' }
GtLAgentKind >> newConversationIn: aWorkSession [
	| aConversation anIdentityMode |
	anIdentityMode := self identityModeIn: aWorkSession.
	aConversation := GtLAgentConversation
			id: (anIdentityMode = #preAssigned
					ifTrue: [ aWorkSession system idGenerator newConversationId ])
			identityMode: anIdentityMode.
	aConversation conversationId
		ifNotNil: [ :anId | aConversation transcriptFile: (self transcriptFileFor: anId in: aWorkSession) ].
	^ aConversation
]

{ #category : 'validating' }
GtLAgentKind >> notesIn: aWorkbench [
	"What the New session form tells about me without refusing Create."

	^ #()
]

{ #category : 'validating' }
GtLAgentKind >> notesIn: aWorkbench folder: anAgentFolderOrNil [
	^ self notesIn: aWorkbench
]

{ #category : 'validating' }
GtLAgentKind >> notesThroughAcp [
	"What my agent does not get when it runs through ACP."

	^ #()
]

{ #category : 'mcp' }
GtLAgentKind >> offeredMcpDeliveryChoicesFor: aRunMode in: aWorkbench [
	"My choices in aRunMode that aWorkbench offers, as the New session form shows them and the request takes them."

	| theOffered |
	theOffered := (aWorkbench formChoicesUnder: GtLMcpDelivery)
			collect: [ :each | each key ].
	^ (self mcpDeliveryChoicesIn: aRunMode)
		select: [ :each | theOffered includes: each key ]
]

{ #category : 'validating' }
GtLAgentKind >> onboardingNoteIn: aWorkSession [
	"What a start of my agent in a Terminal would stop at before the prompt, or nil."

	^ nil
]

{ #category : 'conversations' }
GtLAgentKind >> otherTranscriptsOf: aConversation in: aWorkSession [
	"The copies of aConversation the agent does not continue, in other projects, that a start in another run mode may replay (setsAsideOtherTranscriptsAtAChangeTo:in:); none for an agent kind that keeps one copy."

	^ #()
]

{ #category : 'mcp servers' }
GtLAgentKind >> ownMcpServersFor: aStepOrNil in: aWorkSession [
	"The MCP servers of my agent's own configuration that a run would also load (GtLAgentOwnMcpServers), or nil when I do not read them."

	^ nil
]

{ #category : 'launching' }
GtLAgentKind >> prepareAgentFolderFor: aRun in: aWorkSession [
	"Writes what the agent folder needs before the run starts, after the run is recorded. Answers what the Prepare launch step says, empty for nothing."

	^ ''
]

{ #category : 'validating' }
GtLAgentKind >> problemsIn: aWorkbench folder: anAgentFolderOrNil [
	^ #()
]

{ #category : 'converting' }
GtLAgentKind >> readSpecParameters: aDictionary [
	executable := aDictionary at: 'executable' ifAbsent: [ nil ]
]

{ #category : 'initialization' }
GtLAgentKind >> recordWorkbenchSettingsIn: aWorkbench [
	"The spec of a new work session records here what it keeps of aWorkbench's settings (GtLWorkSessionRequest>>spec); a kind records none by default."

	^ self
]

{ #category : 'mcp' }
GtLAgentKind >> releaseEarlierFilesIn: aWorkSession [
	"Removes what an earlier workbench wrote into the agent folder and this one writes no more, before the agent's own servers are read; answers what it did, a text ending in '; ', or empty."

	^ ''
]

{ #category : 'environment' }
GtLAgentKind >> removedVariableNames [
	^ #()
]

{ #category : 'command lines' }
GtLAgentKind >> resumeLineFor: aConversation in: aWorkSession [
	"What a user types in a terminal to continue the conversation outside the workbench: the restore line of the user's session overview page. It reuses the MCP configuration of the conversation's last run, and the shell prefix gives it the variables of my setup."

	| aHost |
	aHost := aWorkSession system host.
	^ 'cd '
		, (aHost shell quoted: (aHost nativePathOf: aWorkSession agentFolder directory))
		, ' && ' , (self shellPrefixIn: aHost shell)
		, (self
				commandLineFor: (aConversation runs last copy
						prompt: '';
						yourself)
				conversation: aConversation
				in: aWorkSession
				continuing: true)
]

{ #category : 'configuration' }
GtLAgentKind >> rulesFolder [
	"Where the rules parts write in the agent folder, relative to it; nil when I read no rule files."

	^ nil
]

{ #category : 'testing' }
GtLAgentKind >> runsThroughAcp [
	"Whether an ACP adapter runs my agent inside the agent image."

	^ false
]

{ #category : 'hooks' }
GtLAgentKind >> sameSecondRecordOrder [
	"The order of hook records written in one second: the life cycle of a run, as installedHookEvents lists it, except that the end of a turn (Stop) comes before a prompt (UserPromptSubmit). A prompt queued while the agent worked is submitted right after its turn ended. A whole turn within one second also puts its end before its prompt: the transcript tells, and GtLAgentRun>>#moveSameSecondTurnEndAfterItsPromptIn: moves the end after the prompt. Record file names have whole seconds only, and so do file modification times in the VM."

	| theOrder |
	theOrder := (self installedHookEvents collect: [ :each | each asLowercase ])
			asOrderedCollection.
	((theOrder includes: 'stop') and: [ theOrder includes: 'userpromptsubmit' ])
		ifTrue: [ theOrder remove: 'stop'.
			theOrder add: 'stop' beforeIndex: (theOrder indexOf: 'userpromptsubmit') ].
	^ theOrder asArray
]

{ #category : 'conversations' }
GtLAgentKind >> setsAsideOtherTranscriptsAtAChangeTo: aRunMode in: aWorkSession [
	"Whether a change of aWorkSession to aRunMode renames the other copies of its current conversation, as Create does for that run mode (DEC-23)."

	^ false
]

{ #category : 'accessing' }
GtLAgentKind >> settings [
	"My own settings (a GtLAgentSettings), nil for a kind without them."

	^ nil
]

{ #category : 'converting' }
GtLAgentKind >> settingsDictionaryForARun [
	"What a run records of the settings it started with; nil for kinds without settings."

	^ nil
]

{ #category : 'configuration' }
GtLAgentKind >> settingsFileEntriesFor: aSpec [
	"The keys the agent folder's settings files get for aSpec: none for an agent that is not configured through them."

	^ #()
]

{ #category : 'configuration' }
GtLAgentKind >> settingsFilesFolder [
	"The folder of the agent folder whose settings files (settings.json, settings.local.json) my agent reads, or nil when it reads none: a settings part of the request then gets a note (GtLSettingsPart>>notesFor:)."

	^ nil
]

{ #category : 'setup types' }
GtLAgentKind >> setupLongTextFor: aSpec in: aWorkbenchOrNil [
	"How the work session's Overview, and a form section's summary where the kind says so, name how my agent runs, for an agent of aSpec; nil: I have nothing to say."

	^ self setupTypeTextIn: aWorkbenchOrNil
]

{ #category : 'setup types' }
GtLAgentKind >> setupShortTextFor: aSpec in: aWorkbench [
	"The collapsed header's Setup property: how my agent runs, short; nil: I have nothing to say."

	^ self setupLongTextFor: aSpec in: aWorkbench
]

{ #category : 'setup types' }
GtLAgentKind >> setupTypeIsOfferedIn: aWorkbench [
	"A kind without setup types has nothing the workbench could stop offering."

	^ true
]

{ #category : 'setup types' }
GtLAgentKind >> setupTypeTextIn: aWorkbenchOrNil [
	"How the work session views name my setup type; nil: I have none."

	^ nil
]

{ #category : 'validating' }
GtLAgentKind >> sharedAgentFolderNotesFor: aSpec with: theWorkSessions in: aWorkbench [
	"A note when one of theWorkSessions, which start their agent in the agent folder of aSpec, runs my agent with another place of its data (agentDataPlaceFor:in:): the two do not share what the agent keeps of the folder there."

	| aPlace theirPlace anOther |
	aPlace := [ self agentDataPlaceFor: aSpec in: aWorkbench ]
			on: Error
			do: [ :anError | ^ #() ].
	aPlace ifNil: [ ^ #() ].
	anOther := theWorkSessions
			detect: [ :each | 
				(each spec agentKind ifNil: [ nil ] ifNotNil: [ :aKind | aKind class ])
					= self class
					and: [ theirPlace := [ each spec agentKind
								agentDataPlaceFor: each spec
								in: aWorkbench ] on: Error do: [ :anError | anError return: aPlace ].
						theirPlace ~= aPlace ] ]
			ifNone: [ ^ #() ].
	^ {'the agent folder is shared with ' , anOther titleAndName , ', which '
			, (self agentDataPlaceNoteOf: theirPlace mine: aPlace)}
]

{ #category : 'memory' }
GtLAgentKind >> sharedMemoryPath [
	"The path of the shared memory folder my agent's runs use, or nil: Claude Code's memory choice (GtLClaudeMemory)."

	^ nil
]

{ #category : 'command lines' }
GtLAgentKind >> shellPrefixIn: aShell [
	"What a command line of mine needs in front of it outside a wrapper script, in the host's shell aShell: names to remove and literals to set; empty by default."

	^ ''
]

{ #category : 'configuration' }
GtLAgentKind >> skillsFolder [
	"Where the skill parts write in the agent folder, relative to it; nil when I read no skills."

	^ nil
]

{ #category : 'hooks' }
GtLAgentKind >> sortedRecordFiles: aCollection [
	"Records are ordered by the second their file name says, the records of one second by sameSecondRecordOrder."

	| theOrder |
	theOrder := self sameSecondRecordOrder.
	^ aCollection asArray
		sorted: [ :a :b | 
			| anEpochA anEpochB |
			anEpochA := GtLAgentEvent epochOfFile: a.
			anEpochB := GtLAgentEvent epochOfFile: b.
			anEpochA < anEpochB
				or: [ anEpochA = anEpochB
						and: [ (theOrder indexOf: (GtLAgentEvent hookNameOfFile: a) asLowercase)
								<= (theOrder indexOf: (GtLAgentEvent hookNameOfFile: b) asLowercase) ] ] ]
]

{ #category : 'transcript' }
GtLAgentKind >> storedSessionOn: aFile [
	"gt4llm's stored session of a transcript file of this agent (the whole file and its subagents' files), or nil when gt4llm has none for it."

	^ nil
]

{ #category : 'configuration' }
GtLAgentKind >> subAgentsFolder [
	"Where the subagent parts write in the agent folder, relative to it; nil when I have no subagents."

	^ nil
]

{ #category : 'printing' }
GtLAgentKind >> summaryText [
	^ self label
]

{ #category : 'launching' }
GtLAgentKind >> terminalCommandLineFor: aRun conversation: aConversation in: aWorkSession continuing: aBoolean [
	"The command line a Terminal run starts, which types terminalPromptOf:in: first."

	^ self
		commandLineFor: aRun
		conversation: aConversation
		in: aWorkSession
		continuing: aBoolean
]

{ #category : 'launching' }
GtLAgentKind >> terminalPromptOf: aRun in: aWorkSession [
	"What a Terminal run types first: its prompt."

	^ aRun prompt ifNil: [ '' ]
]

{ #category : 'data locations' }
GtLAgentKind >> transcriptFileFor: aConversationId in: aWorkSession [
	self subclassResponsibility
]

{ #category : 'accessing' }
GtLAgentKind >> transcriptsPlaceText [
	"Where my agent keeps its transcripts, for the header: the setup type cannot change under them."

	^ 'its agent folder'
]

{ #category : 'trust' }
GtLAgentKind >> trust: aFolder in: aWorkSession [
	^ 'no trust needed'
]

{ #category : 'trust' }
GtLAgentKind >> trustFileIn: aWorkSession [
	"The file my agent keeps its trust of folders in, or nil when it needs none."

	^ nil
]

{ #category : 'trust' }
GtLAgentKind >> trustKeyOf: aFolder in: aWorkSession [
	"How my agent names aFolder in its trust file: the folder's native path on the work session's host, as Claude Code and Codex write it."

	^ aWorkSession system host nativePathOf: aFolder
]

{ #category : 'trust' }
GtLAgentKind >> untrust: aFolder in: aWorkSession [
	^ 'no trust needed'
]

{ #category : 'mcp' }
GtLAgentKind >> useMcpDeliveryChoice: aChoice among: theOfferedChoices in: aRunMode [
	"One of theOfferedChoices, my mcpDeliveryChoicesIn: aRunMode that the workbench offers: answers why I refuse another, or nil once my runs' servers reach the agent so. A kind without choices refuses each."

	^ 'the agent of this request has no MCP delivery to choose: '
		, aChoice printString , ' is not one'
]

{ #category : 'memory' }
GtLAgentKind >> useTheAgentFoldersMemory [
	"Makes my agent keep the memory Claude Code keys on its folder (GtLClaudeMemory class>>#agentFolder); a kind whose memory has no choice does nothing."

	
]

{ #category : 'environment' }
GtLAgentKind >> variablesOriginLabel [
	^ 'agent kind'
]

{ #category : 'converting' }
GtLAgentKind >> writeSpecParametersTo: aDictionary [
	aDictionary at: 'executable' put: self executable
]

{ #category : 'configuration' }
GtLAgentKind >> writesRulesIntoInstructions [
	"Whether my agent reads rules as sections of its instructions file (Codex: AGENTS.md) instead of rule files in rulesFolder."

	^ false
]
