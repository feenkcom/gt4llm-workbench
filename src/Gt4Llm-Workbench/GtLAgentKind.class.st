"
I am the kind of agent a work session runs, such as Claude Code: the strategy that keeps the workbench independent of one agent. I add what my agent needs to its agent folder (its hooks and settings keys) and say where the configuration parts write (rulesFolder, skillsFolder, subAgentsFolder: nil for what my agent does not read), build the command lines of a new or a resumed conversation, and say how a conversation gets its id (identityModeIn:) and how its activity is read from the transcript. My own settings are a GtLAgentSettings (settings); a request chooses me and the launch mode as two choices (useAgentKind:, useLaunchMode:). I also trust or untrust a folder for my agent, and list and import the conversations of my agent's own store that a new work session can continue.
"
Class {
	#name : 'GtLAgentKind',
	#superclass : 'GtLWorkbenchStrategy',
	#instVars : [
		'executable'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'sign-in types' }
GtLAgentKind class >> currentSignInTypeNameOf: aName [
	"The current name of the sign-in type that aName names, also an older name of it (signInTypeAliases); anything that is no name is answered as it is, for the choice to refuse."

	aName isString ifFalse: [ ^ aName ].
	^ (self signInTypeClasses
		detect: [ :each | each signInTypeAliases includes: aName asSymbol ]
		ifNone: [ nil ])
		ifNil: [ aName ]
		ifNotNil: [ :aClass | aClass new formChoice ]
]

{ #category : 'sign-in types' }
GtLAgentKind class >> currentSignInTypeNamesOf: theNames [
	"theNames as their current names (currentSignInTypeNameOf:), each once, where it comes first."

	^ (theNames collect: [ :each | self currentSignInTypeNameOf: each ])
		asOrderedCollection removeDuplicates asArray
]

{ #category : 'sign-in types' }
GtLAgentKind class >> defaultSignInTypes [
	"The sign-in types a workbench offers for me until its setting says otherwise, the first one being the type of a new request."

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

{ #category : 'sign-in types' }
GtLAgentKind class >> notOfferedText [
	^ 'not offered by this workbench'
]

{ #category : 'sign-in types' }
GtLAgentKind class >> offerSettingNameOf: aName [
	"How settings.json keeps the name of one of my sign-in types; a name I do not know is kept as it is."

	^ (self signInTypeClasses
		detect: [ :each | each new formChoice = aName ]
		ifNone: [ nil ])
		ifNil: [ aName asString ]
		ifNotNil: [ :aClass | aClass offerSettingName ]
]

{ #category : 'sign-in types' }
GtLAgentKind class >> setupRowLabel [
	"How the work session's Overview names my sign-in type."

	^ 'Sign-in type'
]

{ #category : 'sign-in types' }
GtLAgentKind class >> signInTypeClasses [
	"Every sign-in type I know, in the order of the form. Those that exist only for the examples are not among them: a workbench offers them only where it names them."

	^ self signInTypeRoot
		ifNil: [ #() ]
		ifNotNil: [ :aRoot | 
			((GtLFormChoices classesUnder: aRoot)
				reject: [ :each | each isOfferedOnlyInExamples ]) asArray ]
]

{ #category : 'sign-in types' }
GtLAgentKind class >> signInTypeNoun [
	"How my texts name one of my sign-in types; a kind whose types are something else says so."

	^ 'sign-in type'
]

{ #category : 'sign-in types' }
GtLAgentKind class >> signInTypeRoot [
	"The class whose registered subclasses are my sign-in types, as form choices; nil: I have none."

	^ nil
]

{ #category : 'sign-in types' }
GtLAgentKind class >> signInTypesNoun [
	"How my texts name my sign-in types together, as the Settings view's type of the setting that offers them."

	^ 'sign-in types'
]

{ #category : 'sign-in types' }
GtLAgentKind class >> signInTypesSetting [
	^ GtLSignInTypesSetting forAgentKind: self
]

{ #category : 'sign-in types' }
GtLAgentKind class >> signInTypesSettingDescription [
	^ 'The sign-in types the New session form and the MCP tools offer for '
		, self formLabel
		, ', one checkbox each; at least one stays checked. The first one in the list is the sign-in type of a new work session. A request, profile or work session that uses a type no longer offered keeps it: it is shown as not offered by this workbench, and Create still works; a script sets any type programmatically. The settings a sign-in type has of its own show here only while it is offered.'
]

{ #category : 'sign-in types' }
GtLAgentKind class >> signInTypesSettingKey [
	"The key of the workbench setting that lists the sign-in types offered for me; nil: I have no such setting."

	^ nil
]

{ #category : 'sign-in types' }
GtLAgentKind class >> signInTypesSettingLabel [
	^ self formLabel , ': sign-in types offered'
]

{ #category : 'tools' }
GtLAgentKind class >> toolName [
	"How the manager's MCP tools name my agent: launchWorkSession's agent, and the agent of listWorkSessions and listProfiles."

	^ self jsonType
]

{ #category : 'testing' }
GtLAgentKind >> acceptsClaudeSettings [
	^ false
]

{ #category : 'testing' }
GtLAgentKind >> acceptsCodexSettings [
	^ false
]

{ #category : 'acp' }
GtLAgentKind >> acpAdapter [
	"The ACP adapter, pinned, that runs my agent; nil when I do not run through ACP."

	^ nil
]

{ #category : 'acp' }
GtLAgentKind >> acpClientClassName [
	"The name of the Gt4Llm-ACP client class that drives my agent in the session image; nil when I do not run through ACP."

	^ nil
]

{ #category : 'launching' }
GtLAgentKind >> acpRequestEntries [
	^ OrderedDictionary new
]

{ #category : 'activity' }
GtLAgentKind >> activityReaderFor: aConversation [
	"A reader that fills an agent-neutral GtLAgentActivity from the conversation's transcript."

	^ self subclassResponsibility
]

{ #category : 'testing' }
GtLAgentKind >> actsWithoutAsking [
	^ false
]

{ #category : 'environment' }
GtLAgentKind >> addVariablesTo: anAgentEnvironment [
	
]

{ #category : 'conversations' }
GtLAgentKind >> canContinue: aConversationToContinue [
	^ aConversationToContinue isContinuedBy: self
]

{ #category : 'testing' }
GtLAgentKind >> canRunTheManagerAgent [
	"The manager's own agent needs a command line without a run: freshCommandLineWithMcpConfiguration:prompt:shell:."

	^ false
]

{ #category : 'identity' }
GtLAgentKind >> capturedIdentityOf: aRun in: aWorkSession [
	"For a run whose agent gave its id neither at the launch nor by a hook record: the id -> transcript file my own files show, or nil. Most agents give it otherwise."

	^ nil
]

{ #category : 'launching' }
GtLAgentKind >> commandLineFor: aRun conversation: aConversation in: aWorkSession resume: aBoolean [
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
	"What the manager writes into the agent folder for me at Create and Refresh, and the session image at every start when it writes the agent folder (GtLWorkbenchAgentConfigurationWriter), besides the files of the configuration parts: hooks, settings keys, files of my own."

	^ #()
]

{ #category : 'conversations' }
GtLAgentKind >> continuableConversationsFor: aRequest [
	"The conversations of my own store that a work session of aRequest can continue (a GtLAgentConversations), or nil."

	^ nil
]

{ #category : 'accessing' }
GtLAgentKind >> defaultExecutable [
	^ self subclassResponsibility
]

{ #category : 'hooks' }
GtLAgentKind >> describe: anAgentEvent from: aDictionary [
	"Copies the answer, detail, transcript path and conversation id of one of my hook records into the event."

	
]

{ #category : 'environment' }
GtLAgentKind >> entriesOriginLabel [
	^ 'agent settings'
]

{ #category : 'environment' }
GtLAgentKind >> environmentEntries [
	^ #()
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
	self describe: anEvent from: aData.
	^ anEvent
]

{ #category : 'hooks' }
GtLAgentKind >> eventKindOfHookNamed: aHookName data: aDictionary [
	"The agent-neutral kind (#started, #turnEnded, #needsPermission, #ended) of one of my hook records."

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

{ #category : 'folders' }
GtLAgentKind >> folderNameFormOf: aName [
	"Under which form two folder names beside each other name the same folder for me: in any case, as on a case-insensitive volume (APFS by default)."

	^ aName asLowercase
]

{ #category : 'accessing' }
GtLAgentKind >> formChoice [
	^ self class jsonType asSymbol
]

{ #category : 'form' }
GtLAgentKind >> formSectionsFor: aForm [
	"The New session form's sections of my own settings (GtLAgentFormSection), shown after the Image section; their field elements refresh aForm after each edit. None by default."

	^ #()
]

{ #category : 'launching' }
GtLAgentKind >> freshCommandLineWithMcpConfiguration: aFile prompt: aPromptFileOrNil shell: aShell [
	"A new conversation whose identity nobody tracks, with the MCP servers of aFile only and the prompt in aPromptFileOrNil, in the platform's shell."

	^ self subclassResponsibility
]

{ #category : 'conversations' }
GtLAgentKind >> heldConversationRefusal [
	"Why my agent refuses to resume a conversation that a live run of another process holds, or nil when it does not refuse."

	^ nil
]

{ #category : 'hooks' }
GtLAgentKind >> hookCommandFor: anEventName in: aWorkSession [
	^ self
		hookCommandFor: anEventName
		registry: aWorkSession workbench layout registryDirectory fullName
		shell: aWorkSession environment platform shell
]

{ #category : 'hooks' }
GtLAgentKind >> hookCommandFor: anEventName registry: aRegistryPath shell: aShell [
	"The command of the workbench's hook for anEventName, in the shell of the platform: it writes the hook's input as a record into the registry folder, which the manager reads (GtLAgentEvent); the same text whoever writes the agent folder, the manager or the session image."

	^ aShell registryHookCommandFor: anEventName registry: aRegistryPath
]

{ #category : 'accessing' }
GtLAgentKind >> identityMode [
	^ #preAssigned
]

{ #category : 'conversations' }
GtLAgentKind >> identityModeIn: aWorkSession [
	"How a new conversation of aWorkSession gets its id: given before the launch (#preAssigned) or captured from the agent (#captured), as the launch mode says."

	^ aWorkSession launchMode identityModeFor: self
]

{ #category : 'configuration' }
GtLAgentKind >> imageMcpEntriesIn: aContext [
	"The entries the session image writes for its own MCP servers into the agent folder, with the ports it bound: none for an agent without MCP delivery."

	^ #()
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

{ #category : 'configuration' }
GtLAgentKind >> launchOwnedFilesFor: aSpec [
	"The files of the agent folder I write before each launch (prepareAgentFolderFor:in:), not at Create: Refresh configuration keeps them."

	^ #()
]

{ #category : 'launching' }
GtLAgentKind >> launchVariablesIn: aWorkSession [
	"Name -> value of what the wrapper or the ACP request exports for a run of mine besides GTL_WORKBENCH_LAUNCH_ID: none by default."

	^ OrderedDictionary new
]

{ #category : 'state' }
GtLAgentKind >> liveness: aLiveness of: aRun in: aWorkSession [
	"What the monitor knows of an agent run, completed by what only I can tell; most agents add nothing to what their launch mode and hook records say."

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
GtLAgentKind >> mcpDeliveryChoicesFor: aLaunchMode in: aWorkbench [
	"The ways the run's MCP servers can reach my agent that the form offers (choice -> label): none unless a kind offers them."

	^ #()
]

{ #category : 'mcp' }
GtLAgentKind >> mcpDeliveryNoteIn: aLaunchMode [
	"What the MCP section says under how I get the run's servers in aLaunchMode, nil for nothing."

	^ aLaunchMode mcpDeliveryNoteFor: self
]

{ #category : 'mcp' }
GtLAgentKind >> mcpDeliveryNoteThroughAcp [
	^ nil
]

{ #category : 'mcp' }
GtLAgentKind >> mcpServersOf: aRun in: aWorkSession [
	^ aRun mcpServiceNames
		collect: [ :aName | 
			(aWorkSession mcpServerNamed: aName)
				ifNil: [ self error: 'no MCP server named ' , aName ] ]
]

{ #category : 'conversations' }
GtLAgentKind >> newConversationIn: aWorkSession [
	| aConversation anIdentityMode |
	anIdentityMode := self identityModeIn: aWorkSession.
	aConversation := GtLAgentConversation
			id: (anIdentityMode = #preAssigned
					ifTrue: [ aWorkSession environment idGenerator newConversationId ])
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

{ #category : 'environment' }
GtLAgentKind >> removedVariableNames [
	^ #()
]

{ #category : 'command lines' }
GtLAgentKind >> resumeLineFor: aConversation in: aWorkSession [
	"What a user types in a terminal to continue the conversation outside the workbench: the restore line of the user's session overview page. It reuses the MCP configuration of the conversation's last run, and the shell prefix gives it the variables of my setup."

	^ 'cd '
		, (aWorkSession environment platform shell
				quoted: aWorkSession agentFolder directory fullName) , ' && '
		, self shellPrefix
		, (self
				commandLineFor: (aConversation runs last copy
						prompt: '';
						yourself)
				conversation: aConversation
				in: aWorkSession
				resume: true)
]

{ #category : 'configuration' }
GtLAgentKind >> rulesFolder [
	"Where the rules parts write in the agent folder, relative to it; nil when I read no rule files."

	^ nil
]

{ #category : 'testing' }
GtLAgentKind >> runsThroughAcp [
	"Whether an ACP adapter runs my agent inside the session image."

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

{ #category : 'sign-in types' }
GtLAgentKind >> setupLongTextFor: aSpec in: aWorkbenchOrNil [
	"How the work session's Overview, and a form section's summary where the kind says so, name how my agent runs, for an agent of aSpec; nil: I have nothing to say."

	^ self signInTypeTextIn: aWorkbenchOrNil
]

{ #category : 'sign-in types' }
GtLAgentKind >> setupShortTextFor: aSpec in: aWorkbench [
	"The collapsed header's Setup property: how my agent runs, short; nil: I have nothing to say."

	^ self setupLongTextFor: aSpec in: aWorkbench
]

{ #category : 'command lines' }
GtLAgentKind >> shellPrefix [
	"What a command line of mine needs in front of it outside a wrapper script: names to remove and literals to set (env …); empty by default."

	^ ''
]

{ #category : 'launching' }
GtLAgentKind >> shellWord: aString in: aShell [
	"Flag values are quoted only when the shell would read them otherwise, so the command line reads as one types it."

	^ (aString notEmpty
		and: [ aString
				allSatisfy: [ :each | each isAlphaNumeric or: [ '-_.' includes: each ] ] ])
		ifTrue: [ aString ]
		ifFalse: [ aShell quoted: aString ]
]

{ #category : 'sign-in types' }
GtLAgentKind >> signInTypeIsOfferedIn: aWorkbench [
	"A kind without sign-in types has nothing the workbench could stop offering."

	^ true
]

{ #category : 'sign-in types' }
GtLAgentKind >> signInTypeTextIn: aWorkbenchOrNil [
	"How the work session views name my sign-in type; nil: I have none."

	^ nil
]

{ #category : 'configuration' }
GtLAgentKind >> skillsFolder [
	"Where the skill parts write in the agent folder, relative to it; nil when I read no skills."

	^ nil
]

{ #category : 'hooks' }
GtLAgentKind >> sortedRecordFiles: aCollection [
	"Records written in the same second are ordered by the life cycle of a run, as installedHookEvents lists it."

	| theOrder |
	theOrder := self installedHookEvents collect: [ :each | each asLowercase ].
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

{ #category : 'configuration' }
GtLAgentKind >> subAgentsFolder [
	"Where the sub-agent parts write in the agent folder, relative to it; nil when I have no sub-agents."

	^ nil
]

{ #category : 'printing' }
GtLAgentKind >> summaryText [
	^ self label
]

{ #category : 'launching' }
GtLAgentKind >> terminalCommandLineFor: aRun conversation: aConversation in: aWorkSession resume: aBoolean [
	"The command line a Terminal run starts, which types terminalPromptOf:in: first."

	^ self
		commandLineFor: aRun
		conversation: aConversation
		in: aWorkSession
		resume: aBoolean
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
	"Where my agent keeps its transcripts, for the header: the sign-in type cannot change under them."

	^ 'its agent folder'
]

{ #category : 'trust' }
GtLAgentKind >> trust: aFolder in: aWorkSession [
	^ 'no trust needed'
]

{ #category : 'trust' }
GtLAgentKind >> untrust: aFolder in: aWorkSession [
	^ 'no trust needed'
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
