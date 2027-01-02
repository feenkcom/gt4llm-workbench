"
I am one work session of a workbench: one task with its own agent image and, usually, its own coding agent.

I am one row of the workbench's list, identified by my folder under the root's `sessions/`. Create makes me from a resolved spec ({{gtClass:GtLWorkSessionSpec}}); every scan reads me back from `session.json` ({{gtClass:GtLWorkSessionDescriptor}}), which {{gtClass:GtLWorkSessionDescriptorFile}} reads, merges and writes. Callers ask my parts directly: my agent with its conversations and runs ({{gtClass:GtLWorkSessionAgent}}: `aWorkSession agent currentRun`), my image's controller ({{gtClass:GtLWorkSessionImageController}}: `aWorkSession imageController controlChannel`), the chat of my current conversation ({{gtMethod:GtLWorkSession>>#sessionChat}}, gt4llm's {{gtClass:GtLSessionChat}} with my run's facts), my submissions ({{gtClass:GtLWorkSessionSubmissions}}), my services ({{gtClass:GtLWorkSessionService}}), what the monitor last saw of me ({{gtClass:GtLWorkSessionProbeLedger}}), my problems ({{gtClass:GtLWorkSessionProblems}}) and my journal. The one-line delegations I keep are the scripting API ({{gtMethod:GtLWorkSession>>#lastAnswer}}, {{gtMethod:GtLWorkSession>>#latestProbe}}, {{gtMethod:GtLWorkSession>>#submit:}}) and what the views, the cards and the MCP now read of that chat, each under its lock, so that they read the same ({{gtMethod:GtLWorkSession>>#workingTurn}}, {{gtMethod:GtLWorkSession>>#nowText}}, {{gtMethod:GtLWorkSession>>#nowTextWithoutAnswer}}, {{gtMethod:GtLWorkSession>>#toolCalls}}, {{gtMethod:GtLWorkSession>>#subagentCalls}}, {{gtMethod:GtLWorkSession>>#readChat:}}).

My folders: the session folder `sessions/<name>/` (`session.json`, `journal.jsonl`, `logs/`); my installation, by default `image/` in it ({{gtClass:GtLImageSource}}); the agent folder, where the agent runs, by default under the root's `agents/` ({{gtClass:GtLAgentFolderPolicy}}); the agent's own folder, the Claude folder or the Codex home ({{gtClass:GtLAgentSetup}}); and the agent home, by default that of the account the image runs as.

Rules a caller relies on:
- every change a person or a script asks for is an operation of a kind of the workbench's registry, and every entry answers the operation at once, submitted or refused, never a remote result: {{gtMethod:GtLWorkSession>>#submitOperation:}}, {{gtMethod:GtLWorkSession>>#launch:}} for every launch of the agent, {{gtMethod:GtLWorkSession>>#sendPrompt:}}, {{gtMethod:GtLWorkSession>>#rename:}}, startImage, shutdown, delete. Only the settings of my agent's next run change without one ({{gtMethod:GtLWorkSession>>#changeAgentSettings:}}), and the monitor writes what it observes. My Menu items view says which kinds my state allows now, and why the others are refused;
- {{gtMethod:GtLWorkSession>>#status}} is derived from the monitor's latest probe; a script waits for a state with {{gtMethod:GtLWorkSession>>#waitUntilState:within:}};
- my title is the user's (the only one persisted), else the agent's, else the first prompt, else my name;
- my operations and the monitor share my mutex ({{gtMethod:GtLWorkSession>>#critical:}}), and my descriptor is written under it. Destructive steps read the folders and processes again when they run instead of trusting the latest probe. Once my folder went to the trash, nothing of mine is written again ({{gtMethod:GtLWorkSession>>#beDeletedBy:}}).
"
Class {
	#name : 'GtLWorkSession',
	#superclass : 'Object',
	#instVars : [
		'workbench',
		'id',
		'name',
		'title',
		'created',
		'spec',
		'descriptorFile',
		'installation',
		'imageController',
		'services',
		'portPlan',
		'agentFolder',
		'agent',
		'appearance',
		'submissions',
		'lastOutcome',
		'problems',
		'announcer',
		'setupResult',
		'resources',
		'directory',
		'mutex',
		'deletion',
		'operationTarget',
		'stateLines',
		'replacement',
		'probeLedger',
		'chatRun',
		'chatWithoutTranscript',
		'chatRuns',
		'chatSource',
		'chatRunsLock'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'deleting' }
GtLWorkSession class >> deletedText [
	"Why a deleted work session refuses everything; also the reason of its state Deleted."

	^ 'this work session was deleted'
]

{ #category : 'instance creation' }
GtLWorkSession class >> fromDescriptor: aDescriptor in: aWorkbench [
	^ (self
		newIn: aWorkbench
		spec: aDescriptor spec
		title: aDescriptor title)
		applyDescriptor: aDescriptor;
		yourself
]

{ #category : 'agent' }
GtLWorkSession class >> imageUnblockingOperations [
	"For a state whose image cannot take a prompt, the operations that unblock it, with what each does; an image that is down names only the first that its state allows."

	^ Dictionary new
		at: #stopped
			put: {#startAndContinue -> 'starts it with the agent'.
					#retry -> 'completes the creation'.
					#startImage -> 'starts it'};
		at: #unresponsive
			put: {#interruptImage -> 'frees it'.
					#killImage -> 'ends it'};
		at: #startupFailed
			put: {#debugStartup -> 'shows why'.
					#killImage -> 'ends it'};
		at: #descriptorProblem put: {#openFolder -> 'shows its folder'};
		yourself
]

{ #category : 'naming' }
GtLWorkSession class >> mcpServiceNameAfter: aCount [
	"The name of the MCP service added after aCount of them."

	^ 'mcp-' , (aCount + 1) printString
]

{ #category : 'instance creation' }
GtLWorkSession class >> newIn: aWorkbench spec: aSpec title: aString [
	^ self new
		setWorkbench: aWorkbench
		spec: aSpec
		title: aString
]

{ #category : 'instance creation' }
GtLWorkSession class >> problemRowIn: aWorkbench directory: aDirectory problem: aString [
	| aRow |
	aRow := (self
			newIn: aWorkbench
			spec: GtLWorkSessionSpec new
			title: aDirectory basename)
			setName: aDirectory basename created: nil;
			directory: aDirectory;
			yourself.
	aRow problems add: aString.
	^ aRow
]

{ #category : 'texts' }
GtLWorkSession class >> unreadableDescriptorText [
	"What the Chat and the composer of a work session whose session.json cannot be read both say first."

	^ 'The work session''s session.json cannot be read, so its agent and its conversation are not known'
]

{ #category : 'actions' }
GtLWorkSession >> actionsMenuItems [
	"The kinds of the Actions menu's groups: no kind is in both menus."

	^ self menuItems reject: [ :each | each isInTheLifecycleMenu ]
]

{ #category : 'accessing' }
GtLWorkSession >> activity [
	^ agent currentConversation
		ifNotNil: [ :aConversation | aConversation activity ]
]

{ #category : 'views' }
GtLWorkSession >> activityOverviewRows [
	"Subagents only for an agent that has them (a subagents folder): one per Agent or Task call, and each agent of a Workflow call."

	^ self activity
		ifNil: [ #() ]
		ifNotNil: [ :anActivity | 
			| theCalls |
			theCalls := self toolCalls.
			{GtLWorkSessionOverviewRow
					label: 'Now'
					text: self nowDisplayText
					object: [ anActivity ].
				GtLWorkSessionOverviewRow
					label: 'Context size'
					text: anActivity contextSize
					object: [ anActivity contextSamples asArray ].
				GtLWorkSessionOverviewRow
					label: 'Tokens'
					text: anActivity totalTokens
					object: [ anActivity ].
				GtLWorkSessionOverviewRow
					label: 'Tool calls'
					text: theCalls size
					object: [ theCalls ]}
				, ((spec agentKind notNil and: [ spec agentKind subAgentsFolder notNil ])
						ifTrue: [ | theSubagentCalls |
							theSubagentCalls := theCalls select: [ :each | each startsSubagent ].
							{GtLWorkSessionOverviewRow
									label: 'Subagents'
									text: self subagentTasks size
									object: [ theSubagentCalls ]} ]
						ifFalse: [ #() ]) ]
]

{ #category : 'image' }
GtLWorkSession >> addMcpService [
	"One more MCP service, named after the ones the spec has; Start MCP server adds it this way in its plan (GtLStartMcpServerPlanner)."

	^ self
		addMcpServiceNamed: (self class mcpServiceNameAfter: (spec services count: [ :each | each isMcp ]))
]

{ #category : 'image' }
GtLWorkSession >> addMcpServiceNamed: aName [
	"One more MCP service with a free port, and its startup step before the steps that write the agent configuration, so its entries name the port it binds."

	| aServiceSpec aService |
	aServiceSpec := GtLServiceSpec mcp
			name: aName;
			port: (workbench portAllocator nextFreePortOfKind: #mcp for: name);
			yourself.
	workbench portAllocator reserve: aServiceSpec port for: name.
	spec image services: (spec services copyWith: aServiceSpec).
	spec image
		addStartupStepBeforeAgentConfiguration: (GtLStartMcpServerAction new
				serviceName: aServiceSpec name;
				yourself).
	aService := GtLWorkSessionService spec: aServiceSpec.
	services add: aService.
	self writeDescriptor.
	^ aService
]

{ #category : 'agent' }
GtLWorkSession >> adoptAgentColorOf: aConversation [
	"The colour the agent of the current conversation took becomes the appearance's agent colour; default resets it. Answers whether the appearance changed."

	| aColor |
	(appearance isNil or: [ aConversation ~~ agent currentConversation ])
		ifTrue: [ ^ false ].
	aColor := aConversation activity agentColor ifNil: [ ^ false ].
	aColor = 'default' ifTrue: [ aColor := nil ].
	aColor = appearance agentColorName ifTrue: [ ^ false ].
	appearance agentColorName: aColor.
	^ true
]

{ #category : 'image' }
GtLWorkSession >> adoptBoundPorts: aDictionary [
	services
		do: [ :each | 
			aDictionary
				at: each name
				ifPresent: [ :aPort | 
					each boundPort: aPort.
					each spec port: aPort.
					workbench portAllocator reserve: aPort for: name ] ]
]

{ #category : 'agent' }
GtLWorkSession >> agent [
	^ agent
]

{ #category : 'problems' }
GtLWorkSession >> agentConfigurationFailure [
	"The message of the agent image's failed write of the agent configuration in its current status: the step of the built-in writer (GtLWriteAgentConfigurationAction class>>#builtInLabel), which is not fatal, so the image is ready; nil when it wrote it, or wrote none. A client's writer step is not the workbench's configuration. Once the writer step is done, an agent folder that lacks the agent image's MCP server is that problem too (GtLMcpDelivery>>#imageServerProblemIn:)."

	| aLabel aStep |
	aLabel := GtLWriteAgentConfigurationAction builtInLabel.
	aStep := ((self latestProbe ifNotNil: [ :theFacts | theFacts startupStatus ])
			ifNil: [ ^ nil ]) steps
			detect: [ :each | (each at: 'label' ifAbsent: [ '' ]) = aLabel ]
			ifNone: [ ^ nil ].
	(aStep at: 'state' ifAbsent: [ nil ]) = 'failed'
		ifTrue: [ ^ (aStep at: 'message' ifAbsent: [ 'the agent image did not write it' ])
				asString ].
	(aStep at: 'state' ifAbsent: [ nil ]) = 'done' ifFalse: [ ^ nil ].
	^ spec agentKind
		ifNotNil: [ :anAgentKind | anAgentKind mcpDelivery imageServerProblemIn: self ]
]

{ #category : 'problems' }
GtLWorkSession >> agentConfigurationProblem [
	^ self agentConfigurationFailure
		ifNotNil: [ :aMessage | 'Agent configuration: ' , aMessage ]
]

{ #category : 'agent' }
GtLWorkSession >> agentEnvironmentEntries [
	^ workbench agentEnvironmentEntriesFor: spec
]

{ #category : 'accessing' }
GtLWorkSession >> agentFolder [
	^ agentFolder
]

{ #category : 'agent' }
GtLWorkSession >> agentFolderPolicy [
	"The policy the work session's agent folder was made by; a new folder of its own when the spec names none."

	^ spec agentFolderPolicy ifNil: [ GtLNewAgentFolderPolicy new ]
]

{ #category : 'agent' }
GtLWorkSession >> agentHome [
	^ workbench agentHomeIn: self resolvedAgentEnvironment
]

{ #category : 'image' }
GtLWorkSession >> agentImageCode [
	"What the workbench image knows of the workbench code of the image: the status of its last start that ran, else what the image source says before a start."

	self imageController readStartupStatus
		ifNotNil: [ :aStatus | aStatus isFailed ifFalse: [ ^ GtLAgentImageCode fromStatus: aStatus ] ].
	^ (spec notNil and: [ spec imageSource notNil ])
		ifTrue: [ spec imageSource agentImageCodeIn: workbench ]
		ifFalse: [ GtLAgentImageCode unknown: 'the work session has no image source' ]
]

{ #category : 'accessing' }
GtLWorkSession >> agentImageCodeText [
	^ spec codePolicy label , ': ' , self agentImageCode description
]

{ #category : 'accessing' }
GtLWorkSession >> agentLaunchChoices [
	"What the Chat's composer offers in this state: a new conversation on each MCP service of the image that the agents get, and the continuation of the current conversation, each in my run mode and then in each other run mode (GtLAgentLaunch>>#runningIn:), which runModeRefusalIn: may refuse."

	| aStatus theChoices theOtherModes |
	workbench isReadOnly ifTrue: [ ^ #() ].
	aStatus := self status.
	theChoices := OrderedCollection new.
	(aStatus allows: #newConversation)
		ifTrue: [ self offeredMcpServices
				ifEmpty: [ theChoices add: (GtLAgentLaunch newConversationWith: '') ]
				ifNotEmpty: [ :theServices | 
					theServices
						do: [ :each | 
							theChoices
								add: ((GtLAgentLaunch newConversationWith: '') onMcpServiceNamed: each name) ] ] ].
	(aStatus allows: #continueConversation)
		ifTrue: [ theChoices add: (GtLAgentLaunch continueConversationWith: '') ].
	theOtherModes := self otherRunModeChoices.
	^ (theChoices
		, (theOtherModes
				flatCollect: [ :aChoice | theChoices collect: [ :each | each runningIn: aChoice ] ]))
		asArray
]

{ #category : 'views - support' }
GtLWorkSession >> agentOverviewRows [
	spec agentKind ifNil: [ ^ #() ].
	^ {GtLWorkSessionOverviewRow
			label: 'Agent'
			text: self status agentStateLabel
			object: [ agent ].
		GtLWorkSessionOverviewRow
			label: 'Runs in'
			text: self runsInOverviewText
			object: [ spec runMode ].
		GtLWorkSessionOverviewRow
			label: 'Conversations'
			text: agent conversationsText
			object: [ agent ]} , self setupTypeOverviewRows , self originOverviewRows
		, {GtLWorkSessionOverviewRow
					label: 'Resume in a terminal'
					text: agent resumeLine
					object: [ GtLResumeCommand workSession: self ].
				GtLWorkSessionOverviewRow
					label: 'Agent folder'
					text: (agentFolder
							ifNotNil: [ :aFolder | 
								aFolder directory fullName
									, (self sharedAgentFolderText
											ifEmpty: [ '' ]
											ifNotEmpty: [ :aText | ' · ' , aText ]) ])
					object: [ agentFolder ].
				GtLWorkSessionOverviewRow
					label: 'Agent configuration'
					text: self agentFolderPolicy configurationUpdateText
					object: [ agentFolder ]} , (spec agentKind memoryOverviewRowsIn: self)
]

{ #category : 'agent' }
GtLWorkSession >> agentSessionProperties [
	"What the header's second expander shows; nil without an agent that has settings of its own."

	(spec agentKind isNil or: [ spec agentKind settings isNil ]) ifTrue: [ ^ nil ].
	^ spec runMode sessionPropertiesOf: self
]

{ #category : 'agent' }
GtLWorkSession >> agentSettingsRefusal [
	"Why neither the agent's settings nor the live agent session may change now; nil when they may."

	workbench isReadOnly ifTrue: [ ^ workbench readOnlyReason ].
	self isBusy
		ifTrue: [ ^ 'an operation runs: change the settings when it has ended' ].
	^ nil
]

{ #category : 'announcing' }
GtLWorkSession >> announceAspect: aSymbol [
	| anAnnouncement |
	anAnnouncement := GtLWorkSessionChanged new
			workSession: self;
			aspect: aSymbol;
			yourself.
	self announcer announce: anAnnouncement.
	workbench announcer announce: anAnnouncement
]

{ #category : 'announcing' }
GtLWorkSession >> announcer [
	^ announcer ifNil: [ announcer := Announcer new ]
]

{ #category : 'api' }
GtLWorkSession >> answerAgent: anAnswer [
	"Answers what the agent of my live run waits for: a permission request (a GtLPermissionAnswer) or a question (a GtLQuestionAnswer), with the operation Answer the agent."

	^ self submitOperation: #answerAgent with: anAnswer
]

{ #category : 'api' }
GtLWorkSession >> answerAgent: anAnswer thenDo: aBlock [
	"As answerAgent:; aBlock gets the operation when it ends, however it ends, also when it is refused."

	| anOperation |
	anOperation := self newOperation: #answerAgent with: anAnswer.
	anOperation whenEnded: aBlock.
	^ self submit: anOperation
]

{ #category : 'accessing' }
GtLWorkSession >> appearance [
	^ appearance
]

{ #category : 'private - descriptor' }
GtLWorkSession >> applyDescriptor: aDescriptor [
	"Every part is read before any slot changes, so a descriptor that does not read leaves the work session as it was. A folder whose descriptor names another folder (a copy) takes no image process from it: that VM is the other folder's. The spec and the appearance are copies, so the descriptor stays the base of the next merge."

	| aDirectory aSpec anAppearance anInstallation theIdentityProblems anImageProcess anAgentFolder anAgent theServices aLastOutcome |
	aDirectory := aDescriptor directory.
	aSpec := GtLWorkSessionSpec fromDictionary: aDescriptor spec asDictionary.
	anAppearance := aDescriptor appearance
			ifNil: [ appearance ]
			ifNotNil: [ :each | GtLWorkSessionAppearance fromDictionary: each asDictionary ].
	anInstallation := GtLImageInstallation
			fromDictionary: aDescriptor installation
			in: workbench layout.
	theIdentityProblems := self identityProblemsOf: aDescriptor in: aDirectory.
	anImageProcess := theIdentityProblems
			ifEmpty: [ GtLImageProcess fromDictionary: aDescriptor imageProcess ]
			ifNotEmpty: [ nil ].
	anAgentFolder := aSpec agentFolder
			ifNotNil: [ :aPath | workbench agentFolderAt: aPath ].
	anAgent := GtLWorkSessionAgent
			workSession: self
			conversations: (aDescriptor conversations
					collect: [ :each | GtLAgentConversation fromDictionary: each in: workbench layout ]).
	theServices := (aSpec services
			collect: [ :each | GtLWorkSessionService spec: each ]) asOrderedCollection.
	aLastOutcome := aDescriptor lastOutcome
			ifNotNil: [ :aDictionary | aDictionary at: 'summary' ifAbsent: [ nil ] ].
	descriptorFile descriptor: aDescriptor.
	directory := aDirectory.
	id := aDescriptor id.
	name := aDirectory
			ifNil: [ aDescriptor name ]
			ifNotNil: [ aDirectory basename ].
	title := aDescriptor title.
	created := aDescriptor created.
	spec := aSpec.
	appearance := anAppearance.
	installation := anInstallation.
	imageController imageProcess: anImageProcess.
	agentFolder := anAgentFolder.
	agent := anAgent.
	services := theServices.
	lastOutcome := aLastOutcome.
	setupResult := aDescriptor setupResult.
	imageController startOperation: aDescriptor startOperation.
	portPlan := aDescriptor portPlan.
	problems
		descriptorProblems: aDescriptor allProblems , theIdentityProblems , self specProblems
]

{ #category : 'operations' }
GtLWorkSession >> argumentsNamingTheRunMode: theArguments of: aKey [
	"A launch that names no run mode starts the agent in mine: it names it, so the operation's label says where it starts the agent (GtLOperationKind>>#labelOfLaunch:), as the header and the menus do, also when the journal is read back after a change of run mode. A run mode the form does not offer, such as the detached one of the examples, is not named."

	| aKind aChoice |
	aKind := workbench registry kindAt: aKey ifAbsent: [ ^ theArguments ].
	(aKind launchesTheAgent
		and: [ theArguments notNil and: [ theArguments runModeChoice isNil ] ])
		ifFalse: [ ^ theArguments ].
	aChoice := self runMode formChoice.
	(GtLAgentRunMode formChoices anySatisfy: [ :each | each key = aChoice ])
		ifFalse: [ ^ theArguments ].
	^ theArguments runningIn: aChoice
]

{ #category : 'descriptor' }
GtLWorkSession >> asDescriptor [
	"The spec and the appearance are copies: the descriptor is the base of the next merge and must not change when this object changes them in place. The hook registry is named for the agent image, which may write the workbench's hooks itself, and so are the configuration parts as last resolved, and the Start that started the image last (startOperation), which the agent image names as the cause of its status."

	^ GtLWorkSessionDescriptor new
		directory: self directory;
		id: id;
		name: name;
		title: title;
		created: created;
		spec: (GtLWorkSessionSpec fromDictionary: spec asDictionary);
		installation: (installation
				ifNil: [ OrderedDictionary new ]
				ifNotNil: [ installation asDictionary ]);
		imageProcess: imageController record;
		conversations: (agent conversations collect: [ :each | each asDictionary ]);
		appearance: (appearance
				ifNotNil: [ GtLWorkSessionAppearance fromDictionary: appearance asDictionary ]);
		lastOutcome: (lastOutcome
				ifNotNil: [ OrderedDictionary new
						at: 'summary' put: lastOutcome;
						yourself ]);
		portPlan: portPlan;
		setupResult: setupResult;
		startOperation: imageController startOperation;
		hookRegistry: workbench layout registryDirectory fullName;
		unknownKeysFrom: descriptorFile descriptor;
		yourself
]

{ #category : 'problems' }
GtLWorkSession >> askLifecycleHooks [
	"Each hook asked once at each of its entry points: only where it signals is kept."

	| theProblems addAll |
	theProblems := OrderedCollection new.
	addAll := [ :aHook :theEntries :aBlock | 
		aHook isResolved
			ifFalse: [ theProblems add: (GtLLifecycleHookProblem unreadable: aHook) ]
			ifTrue: [ theEntries
					do: [ :anEntry | 
						(GtLLifecycleHookProblem
							of: aHook
							at: anEntry
							asking: [ aBlock value: aHook value: anEntry ])
							ifNotNil: [ :aProblem | theProblems add: aProblem ] ] ] ].
	spec lifecycleHooks
		do: [ :aHook | 
			addAll
				value: aHook
				value: GtLLifecycleHook points , #(#imageArguments #prompt)
				value: [ :each :anEntry | 
					anEntry = #imageArguments
						ifTrue: [ each imageArgumentsFor: self ]
						ifFalse: [ anEntry = #prompt
								ifTrue: [ each promptFor: '' given: self ]
								ifFalse: [ each actionsAt: anEntry for: self ] ] ] ].
	spec preCopyHooks
		do: [ :aHook | 
			addAll
				value: aHook
				value: #(#beforeCopy)
				value: [ :each :anEntry | each actionsAt: anEntry for: self ] ].
	^ theProblems asArray
]

{ #category : 'deleting' }
GtLWorkSession >> beDeletedBy: aDeletion [
	"From the commit point of a Delete on (its move to trash, or the trash sweep's finish of it): my journal is never written again, even if a folder of its name comes back (GtLJournal>>#targetDeleted)."

	deletion := aDeletion.
	self journal targetDeleted
]

{ #category : 'steps' }
GtLWorkSession >> beginProvisioning: aContext [
	installation beginProvisioning.
	self writeDescriptor.
	aContext
		message: installation directory fullName , ' is incomplete until the last step'
]

{ #category : 'image' }
GtLWorkSession >> beginReplacingInstallationBy: anInstallation in: aContext [
	"A Refresh or Update provisions anInstallation in image.new: the steps of its operation see it (installationIn:), nothing else does."

	replacement := aContext operation -> anInstallation
]

{ #category : 'status' }
GtLWorkSession >> busyOperation [
	"What holds me: the operation the runner admitted on my target, or one read back from another workbench image that still runs on it there, or may (GtLOperationTarget>>#runningElsewhere). Read without the runner's lock, as the monitor and the gates read it, so an action is not offered and then refused."

	^ submissions current ifNil: [ self operationTarget runningElsewhere ]
]

{ #category : 'api' }
GtLWorkSession >> cancel [
	^ submissions current ifNotNil: [ :anOperation | anOperation cancel ]
]

{ #category : 'agent' }
GtLWorkSession >> capabilities [
	| aDictionary |
	aDictionary := Dictionary new.
	aDictionary addAll: self runMode capabilities.
	aDictionary at: #isDeleted put: self isBeingDeleted.
	aDictionary at: #hasConversation put: agent currentConversation notNil.
	aDictionary
		at: #currentRunWaitsAfterStart
		put: (agent currentRun
				ifNil: [ true ]
				ifNotNil: [ :aRun | aRun waitsForAPromptAfterStart ]).
	aDictionary at: #latestPromptInterrupted put: agent isLatestPromptInterrupted.
	aDictionary at: #hasRuns put: agent hasRuns.
	aDictionary
		at: #lastLaunchFailed
		put: (agent latestRun ifNil: [ false ] ifNotNil: [ :aRun | aRun hasFailed ]).
	aDictionary
		at: #ownsReplaceableImage
		put: (installation notNil and: [ installation isOwnedByWorkSession ]).
	aDictionary at: #hasWindowedVm put: spec vmMode = #interactive.
	aDictionary at: #endedCreation put: self endedCreationText.
	aDictionary
		at: #hasWritableDescriptor
		put: (descriptorFile isReadOnly or: [ problems hasUnreadableDescriptor ]) not.
	^ aDictionary
]

{ #category : 'agent' }
GtLWorkSession >> changeAgentSettings: anAgentSettings [
	"The settings the next run of my agent starts with; a live ACP change is kept here too. Answers why it is refused, or nil when changed."

	self agentSettingsRefusal ifNotNil: [ :aReason | ^ aReason ].
	spec agentKind settings: anAgentSettings.
	self writeDescriptor.
	self announceAspect: #settings.
	^ nil
]

{ #category : 'code policy' }
GtLWorkSession >> changeCodePolicyTo: aCodePolicy [
	spec image codePolicy: aCodePolicy specCopy.
	self writeDescriptor
]

{ #category : 'api' }
GtLWorkSession >> changeRunModeTo: aChoice [
	"Asks for Change where the agent runs (GtLOperationKind class>>#changeRunMode): my agent runs in aChoice, such as #acp, from its next start on. Answers the operation."

	^ self submitOperation: #changeRunMode with: aChoice asSymbol
]

{ #category : 'chat' }
GtLWorkSession >> chatRun [
	"The run of the chat my Chat shows (sessionChat): that of my current conversation (chatRunOf:)."

	^ self chatRunOf: agent currentConversation
]

{ #category : 'chat' }
GtLWorkSession >> chatRunOf: aConversation [
	"The run of aConversation's chat: the live facts of my agent's run while aConversation is my current conversation, only what its runs reported once it is an earlier one; one per conversation, so two shown chats never share a pending turn, and only for my agent's conversations: the runs of the others are dropped. The monitor and the UI both ask, so under a lock of its own. For no conversation, the run of the chat before any transcript."

	aConversation
		ifNil: [ ^ chatRun ifNil: [ chatRun := GtLWorkSessionChatRun source: self chatSource ] ].
	^ self chatRunsLock
		critical: [ chatRuns ifNil: [ chatRuns := IdentityDictionary new ].
			chatRuns
				at: aConversation
				ifAbsent: [ | theConversations |
					theConversations := agent conversations.
					(chatRuns keys reject: [ :each | theConversations includes: each ])
						do: [ :each | chatRuns removeKey: each ].
					chatRuns
						at: aConversation
						put: (GtLWorkSessionChatRun source: self chatSource conversation: aConversation) ] ]
]

{ #category : 'chat' }
GtLWorkSession >> chatRunsLock [
	^ chatRunsLock ifNil: [ chatRunsLock := Mutex new ]
]

{ #category : 'chat' }
GtLWorkSession >> chatSource [
	"What the run of my Chat asks about my agent's run, the same for each view of the chat (GtLWorkSessionChatSource, GtLWorkSessionChatRun)."

	^ chatSource
		ifNil: [ chatSource := GtLWorkSessionChatSource workSession: self ]
]

{ #category : 'agent' }
GtLWorkSession >> claudeAgentKind [
	"The agent kind when it is Claude Code, which has Claude settings; else nil."

	^ spec agentKind ifNotNil: [ :aKind | aKind claudeAgentKind ]
]

{ #category : 'image' }
GtLWorkSession >> commitReplacementBy: anOperation [
	"The swap of anOperation: its new installation becomes mine."

	(replacement notNil and: [ replacement key == anOperation ])
		ifFalse: [ ^ self error: 'no new image of this operation to swap in' ].
	installation := replacement value.
	replacement := nil
]

{ #category : 'agent' }
GtLWorkSession >> configurationRecord [
	"The record of the agent folder that holds what the workbench's own configuration writes there: the agent image's record of this work session and the built-in writer; nil without an agent folder."

	^ agentFolder
		ifNotNil: [ :aFolder | aFolder imageRecordFor: name writer: GtLWorkbenchConfigurationWriter jsonType ]
]

{ #category : 'agent' }
GtLWorkSession >> consumeAgentEvent: anAgentEvent [
	"Called only by the monitor, under the work session's mutex. The event is applied and persisted, and only then may its record be deleted; the monitor announces #agent after that (GtLWorkbenchMonitor>>#announce:of:), so a subscriber that fails cannot make it apply the record again. It is an observation, so it answers new cached facts at once. A start event may start a new conversation in the same run (GtLWorkSessionAgent>>#captureStartOf:from:in:)."

	| aRun |
	aRun := agent runWithLaunchId: anAgentEvent launchId.
	aRun consume: anAgentEvent.
	anAgentEvent isStart
		ifTrue: [ aRun := agent
					captureStartOf: aRun
					from: anAgentEvent
					in: workbench layout ].
	aRun == agent currentRun
		ifTrue: [ probeLedger noteLatestAgentEvent: aRun latestEvent ].
	self writeDescriptorUnlessReadOnly
]

{ #category : 'channel' }
GtLWorkSession >> controlChannelKind [
	^ spec controlChannelKind ifNil: [ GtLPharoLinkChannelKind new ]
]

{ #category : 'creating' }
GtLWorkSession >> createFolderIn: aContext [
	"My folder, under the name I was given when my Create's plan was made (GtLWorkSessionRequest>>#preview). It is made exclusively under that name in the root's creating folder, gets its ports and its session.json there, and is then renamed to its place. Until that rename succeeded my folder is the one in creating: a folder of my name in the sessions folder, made meanwhile by someone else, fails the rename and Create (exists already), and the undo of the folder step removes only creating/<name>. A cut leaves no session folder without its descriptor, only the folder in creating, which the undo of the folder step or the next activation removes (GtLWorkbench>>#sweepCreatingFolders). When the ranges have no free port, the folder is removed, so nothing is left behind."

	| aDirectory aMade |
	created ifNil: [ created := self now ].
	aDirectory := workbench layout sessionsDirectory / name.
	aDirectory exists
		ifTrue: [ self error: 'the session folder ' , name , ' exists already' ].
	aMade := workbench layout creatingDirectory / name.
	(workbench layout createExclusively: aMade)
		ifFalse: [ self
				error: 'the session folder ' , name , ' is being made already (creating/' , name , ')' ].
	[ workbench portAllocator allocateServicesOf: spec for: name ]
		on: Error
		do: [ :anError | 
			workbench portAllocator releaseAllOf: name.
			aContext host deleteTree: aMade.
			anError pass ].
	directory := aDirectory.
	[ spec agent
		folder: ((spec agentFolderPolicy ifNil: [ GtLNewAgentFolderPolicy new ])
				folderFor: aDirectory
				layout: workbench layout) fullName.
	services := (spec services
			collect: [ :each | GtLWorkSessionService spec: each ]) asOrderedCollection.
	installation := spec imageSource installationFor: self.
	agentFolder := spec agentKind
			ifNotNil: [ workbench agentFolderAt: spec agentFolder ] ]
		ensure: [ directory := aMade ].
	self writeDescriptorIn: aMade thenMoveTo: aDirectory.
	aContext message: aDirectory fullName
]

{ #category : 'accessing' }
GtLWorkSession >> created [
	^ created
]

{ #category : 'accessing' }
GtLWorkSession >> createdDate [
	"The day I was created, in the viewer's zone: the time comes in the zone of the workbench image that created me."

	^ created ifNotNil: [ :aTime | aTime asLocal asDate ]
]

{ #category : 'locking' }
GtLWorkSession >> critical: aBlock [
	"The work session's mutex, shared by its operations and the monitor. It is re-entrant."

	^ mutex critical: aBlock
]

{ #category : 'locking' }
GtLWorkSession >> critical: aBlock ifLocked: aLockedBlock [
	"For the monitor: a work session whose operation holds the mutex is skipped, not waited for."

	^ mutex tryEnterCritical: aBlock ifLocked: aLockedBlock
]

{ #category : 'accessing' }
GtLWorkSession >> currentMcpService [
	"The MCP service the agent of the current run was given; before any run, the one a new conversation reuses."

	^ (agent currentRun
		ifNotNil: [ :aRun | 
			aRun mcpServers serviceNames
				detect: [ :each | (self mcpServiceNamed: each) notNil ]
				ifNone: [ nil ] ])
		ifNil: [ self mcpService ]
		ifNotNil: [ :aName | self mcpServiceNamed: aName ]
]

{ #category : 'operations' }
GtLWorkSession >> delete [
	^ self submitOperation: #delete
]

{ #category : 'operations' }
GtLWorkSession >> deleteWithAgentFolder [
	^ self submitOperation: #deleteWithAgentFolder
]

{ #category : 'deleting' }
GtLWorkSession >> deletedReason [
	^ self class deletedText
]

{ #category : 'descriptor' }
GtLWorkSession >> descriptorFile [
	"My session.json as this image last read or wrote it (GtLWorkSessionDescriptorFile)."

	^ descriptorFile
]

{ #category : 'testing' }
GtLWorkSession >> descriptorNamesAnotherFolder [
	"A copied or renamed folder: its descriptor and status file are another folder's."

	^ descriptorFile descriptor
		ifNil: [ false ]
		ifNotNil: [ :aDescriptor | (self identityProblemsOf: aDescriptor) notEmpty ]
]

{ #category : 'problems' }
GtLWorkSession >> descriptorTurnedUnreadable: aProblem [
	"A known row keeps its last spec, facts and state; it shows the problem and writes no descriptor until the descriptor reads again. Without a stamp every scan reads it again."

	problems descriptorReadProblem: aProblem.
	descriptorFile stamp: nil.
	self announceAspect: #status
]

{ #category : 'accessing' }
GtLWorkSession >> directory [
	"The session folder is the identity of the work session."

	^ directory
		ifNil: [ name ifNotNil: [ workbench layout sessionsDirectory / name ] ]
]

{ #category : 'accessing' }
GtLWorkSession >> directory: aDirectory [
	directory := aDirectory
]

{ #category : 'accessing' }
GtLWorkSession >> endedCreationText [
	"How the latest Create of this workbench image ended before it completed: 'creation cancelled at <step>' or 'creation interrupted at <step>', the step when known; nil when it did not end so."

	| aCreate aStep |
	aCreate := submissions history reversed
			detect: [ :each | each kindKey = #create ]
			ifNone: [ ^ nil ].
	(aCreate isCancelled or: [ aCreate isInterrupted ]) ifFalse: [ ^ nil ].
	aStep := aCreate steps
			detect: [ :each | #(#cancelled #interrupted) includes: each state ]
			ifNone: [ nil ].
	^ 'creation ' , aCreate state
		, (aStep ifNil: [ '' ] ifNotNil: [ ' at ' , aStep label ])
]

{ #category : 'operations' }
GtLWorkSession >> ensureReplayAtStart: aContext [
	self replaysSentChangesAtStart ifTrue: [ ^ self ].
	spec startupSteps addFirst: GtLApplySentChangesAction new.
	self writeDescriptor.
	aContext
		decided: 'added the startup step that replays the session''s own changes files'
]

{ #category : 'image' }
GtLWorkSession >> ensureService: aServiceSpec [
	"A service that a lifecycle hook starts: the agent image does not start it, so no startup step is added."

	| aService |
	aService := services
			detect: [ :each | each name = aServiceSpec name ]
			ifNone: [ nil ].
	aService ifNotNil: [ ^ aService ].
	aServiceSpec port
		ifNil: [ aServiceSpec
				port: (workbench portAllocator nextFreePortOfKind: aServiceSpec kind for: name) ].
	workbench portAllocator reserve: aServiceSpec port for: name.
	spec image services: (spec services copyWith: aServiceSpec).
	aService := GtLWorkSessionService spec: aServiceSpec.
	services add: aService.
	^ aService
]

{ #category : 'private' }
GtLWorkSession >> failStepWithoutTheLease [
	"Outside an operation's step (the monitor, a view) a refused write is skipped as before; a step whose write is refused has not persisted its effect."

	(workbench mayWrite or: [ GtLCurrentStepTrace value isNil ])
		ifTrue: [ ^ self ].
	self error: 'session.json was not written (' , workbench readOnlyRefusal , ')'
]

{ #category : 'accessing' }
GtLWorkSession >> fileNamed: aString [
	^ self directory / aString
]

{ #category : 'creating' }
GtLWorkSession >> folderBeingMade [
	"Where Create makes my folder before it renames it to its place (createFolderIn:)."

	^ workbench layout creatingDirectory / name
]

{ #category : 'private - waiting' }
GtLWorkSession >> followedOperation [
	"What a wait follows: the operation in flight, or else the last one submitted while its end is not settled yet. An operation whose end was settled already, a refusal or a failure included, is not followed: it never decides a later wait."

	^ (submissions current ifNil: [ submissions lastOperation ])
		ifNotNil: [ :anOperation | anOperation isEndSettled ifFalse: [ anOperation ] ]
]

{ #category : 'image' }
GtLWorkSession >> forgetReplacementBy: anOperation [
	"anOperation ended without its swap: its new installation was never mine."

	(replacement notNil and: [ replacement key == anOperation ])
		ifTrue: [ replacement := nil ]
]

{ #category : 'operations' }
GtLWorkSession >> forgetReplayAtStart [
	"The undo of ensureReplayAtStart: when the carry that added the replay step is forgotten."

	spec startupSteps removeAllSuchThat: [ :each | each appliesSentChanges ].
	self writeDescriptor
]

{ #category : 'journal' }
GtLWorkSession >> forgetTheObservedState [
	"A new VM session: the first probe compares with my journal's last observed state, not with one kept from before."

	stateLines := nil
]

{ #category : 'private - operations' }
GtLWorkSession >> forgetTheRowLeftBy: anOperation [
	"A Create that leaves no row leaves no target either. Also for a Create stopped at an image start, which runs no end hook (GtLWorkSessionSubmissions>>#submit:confirmed:)."

	anOperation leavesNoRow ifFalse: [ ^ self ].
	workbench catalog remove: self.
	anOperation target unregister
]

{ #category : 'actions' }
GtLWorkSession >> gtActionsDropdownFor: anAction [
	<gtAction>
	^ anAction dropdown
		label: 'Actions';
		tooltip: (GtLWorkSessionMenuItem tooltipOfMenu: #Actions);
		icon: BrGlamorousVectorIcons hamburger;
		id: #'work-session-actions';
		priority: 5;
		menu: [ :anActionElement :aTargetElement | 
			GtLPinnableMenu
				decorate: (GtLWorkSessionActionTarget menuItemsForObject: self hostElement: aTargetElement)
				for: self ]
]

{ #category : 'gt-extensions' }
GtLWorkSession >> gtActivityFor: aView [
	<gtView>
	^ aView forward
		title: 'Activity';
		updateWhen: GtLWorkSessionChanged in: [ self announcer ];
		priority: 25;
		question: 'What did the agent of the current conversation do: prompts, tools, tokens?';
		object: [ self ];
		view: #gtActivityOrEmptyStateFor:
]

{ #category : 'views' }
GtLWorkSession >> gtActivityOrEmptyStateFor: aView [
	^ self activity
		ifNil: [ self
				gtEmptyState: 'No conversation yet: the activity is read from the transcript when the agent writes it.'
				for: aView ]
		ifNotNil: [ :anActivity | 
			aView forward
				object: anActivity;
				view: #gtSummaryFor: ]
]

{ #category : 'views' }
GtLWorkSession >> gtAgentSettingsFor: aView [
	<gtView>
	| aSettings |
	aSettings := self spec agentKind ifNotNil: [ :aKind | aKind settings ].
	aSettings ifNil: [ ^ aView empty ].
	^ (aSettings
		settingsViewIn: aView
		rows: [ self spec agentKind settings settingRowsFor: self spec ])
		title: 'Agent settings';
		priority: 46;
		updateWhen: GtLWorkSessionChanged in: [ self announcer ]
]

{ #category : 'gt-extensions' }
GtLWorkSession >> gtCancelActionFor: anAction [
	<gtAction>
	^ anAction button
		target: GtLWorkSessionActionTarget;
		label: 'Cancel the running operation';
		id: #'work-session-cancel';
		priority: 6;
		menuItemGroup: (GtLWorkSessionMenuItem menuGroupNamed: #Operation);
		menuDisable: [ submissions current isNil ];
		menuItemPreview: [ submissions current
				ifNil: [ 'no operation runs' ]
				ifNotNil: [ :anOperation | 
					'cancels ' , anOperation label
						, (anOperation currentStep
								ifNil: [ '' ]
								ifNotNil: [ :aStep | ' at ' , aStep label ]) ] ];
		action: [ :anElement | self cancel ]
]

{ #category : 'views' }
GtLWorkSession >> gtCardsFor: aView [
	<gtView>
	^ aView explicit
		title: 'At a glance';
		priority: 11;
		question: 'What is the state of this work session at a glance (context and how it grew, agent, last answer, tool calls by kind, image), and which object tells more?';
		stencil: [ GtLWorkSessionCardsElement new workSession: self ]
]

{ #category : 'views' }
GtLWorkSession >> gtChatFor: aView [
	"The elements follow the work session themselves (GtLWorkSessionLiveChatElement, GtLCondensedChatElement): a view update would rebuild every turn and lose the scroll position. The tab's content element is the GtLWorkSessionChatElement the toggle switches; the tab makes the toggle again each time it is selected, and the toggle is set to the mode the Chat shows once both are shown (GtLWorkSessionChatElement class>>#showModeOfTheChatIn:in:)."

	<gtView>
	^ aView explicit
		title: 'Chat';
		priority: 9;
		question: 'What did the user ask in the current conversation, what did the agent answer, and what work (tool calls) did each answer take? Condensed: how long was each prompt and answer, with its time, tokens and tools?';
		stencil: [ GtLWorkSessionChatElement new workSession: self ];
		actionToggleDo: [ :aToggle | 
			aToggle
				label: 'Condensed';
				tooltip: 'Show the chat condensed: a bar per message, as long as the message';
				id: #'chat-condensed';
				isActivated: [ :aToggleElement :aTab | 
					aToggleElement
						when: BlElementAddedToSceneGraphEvent
						do: [ :anEvent | 
							aToggleElement
								enqueueTask: (BlTaskAction new
										action: [ GtLWorkSessionChatElement showModeOfTheChatIn: aTab in: aToggleElement ]) ].
					false ];
				activatedAction: [ :aButton :aTab | aTab viewContentElement showCondensed ];
				deactivatedAction: [ :aButton :aTab | aTab viewContentElement showFull ] ]
]

{ #category : 'gt-extensions' }
GtLWorkSession >> gtChatRunFor: aView [
	<gtView>
	^ aView forward
		title: 'Chat run';
		priority: 57;
		question: 'What does the run add to the chat the Chat shows (sessionChat): which conversation it is about, whether it is the current one, and what the extras of the calls depend on?';
		object: [ self sessionChat run ];
		view: #gtFactsFor:
]

{ #category : 'views' }
GtLWorkSession >> gtClaudeSettingsFor: aView [
	<gtView>
	| theEntries |
	self spec agentKind ifNil: [ ^ aView empty ].
	theEntries := self spec agentKind settingsFileEntriesFor: self spec.
	theEntries ifEmpty: [ ^ aView empty ].
	^ aView columnedList
		title: 'Claude settings';
		priority: 48;
		question: 'Which keys does this work session''s configuration write into the agent folder''s Claude settings files, from which part of it, which writer of the folder owns each (the workbench image, a group, an agent image), and what does the folder hold for each?';
		items: [ theEntries ];
		updateWhen: GtLWorkSessionChanged in: [ self announcer ];
		column: 'File'
			text: [ :each | each fileName ]
			width: 150;
		column: 'Key'
			text: [ :each | each keyText ]
			width: 280;
		column: 'Value' text: [ :each | each valueText ];
		column: 'From'
			text: [ :each | each origin ]
			width: 160;
		column: 'Written by'
			text: [ :each | 
				(self settingsRecordOf: each)
					ifNil: [ '' ]
					ifNotNil: [ :aRecord | 
						(aRecord ownsKey: each keyText in: each file)
							ifTrue: [ aRecord writtenByText ]
							ifFalse: [ '' ] ] ]
			width: 170;
		column: 'In the folder'
			text: [ :each | 
				(self settingsRecordOf: each)
					ifNil: [ 'no agent folder yet' ]
					ifNotNil: [ :aRecord | aRecord stateOfSettingsEntry: each ] ]
			width: 260
]

{ #category : 'views' }
GtLWorkSession >> gtConversationsFor: aView [
	<gtView>
	^ aView columnedTree
		title: 'Conversations';
		updateWhen: GtLWorkSessionChanged in: [ self announcer ];
		priority: 20;
		question: 'Which agent conversations did this work session have, on which MCP servers, and how did each run start and end?';
		items: [ agent conversations reversed ];
		children: [ :each | each treeChildren ];
		expandAll;
		column: 'Conversation / run'
			stencil: [ :each | GtLViewCells labelWithTooltip: each printString ]
			width: 200;
		column: 'MCP'
			text: [ :each | each mcpText ]
			width: 60;
		column: 'Title / outcome'
			stencil: [ :each | GtLViewCells labelWithTooltip: each outcomeText asString ];
		column: 'Last answer'
			stencil: [ :each | 
				GtLViewCells
					labelWithTooltip: (GtLAgentAnswer plainTextOf: each answerText asString) ]
			width: 160
]

{ #category : 'views' }
GtLWorkSession >> gtCopyResumeLineActionFor: anAction [
	<gtAction>
	^ anAction button
		target: GtLWorkSessionActionTarget;
		label: 'Copy the resume line';
		id: #'work-session-copy-resume-line';
		priority: 12;
		menuItemGroup: (GtLWorkSessionMenuItem menuGroupNamed: #Agent);
		menuDisable: [ agent resumeLine isNil ];
		menuItemPreview: [ agent resumeLine ifNil: [ 'no conversation to resume' ] ifNotNil: [ '' ] ];
		action: [ :anElement | Clipboard clipboardText: agent resumeLine ]
]

{ #category : 'gt-extensions' }
GtLWorkSession >> gtDefaultInspectorTool [
	^ GtPhlowCompositeTool new
		addTool: (GtLWorkSessionTool forWorkSession: self);
		addTool: super gtDefaultInspectorTool;
		name: self title
]

{ #category : 'gt-extensions' }
GtLWorkSession >> gtDescriptorFor: aView [
	<gtView>
	^ aView forward
		title: 'Descriptor';
		priority: 64;
		object: [ descriptorFile ];
		view: #gtDescriptorFor:
]

{ #category : 'views' }
GtLWorkSession >> gtEmptyState: aString for: aView [
	^ aView textEditor
		aptitude: BrGlamorousRegularEditorAptitude;
		text: (aString asRopedText italic foreground: GtLTextStyles hintColor)
]

{ #category : 'views' }
GtLWorkSession >> gtEnvironmentFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Environment';
		priority: 47;
		updateWhen: GtLWorkSessionChanged in: [ self announcer ];
		question: 'Which environment variables does the agent get, where does each come from, and which does it not get because the workbench image lacks it or the setup removes it?';
		items: [ self agentEnvironmentEntries ];
		column: 'Name'
			text: [ :each | each name ]
			width: 300;
		column: 'Value' text: [ :each | each valueText ];
		column: 'From'
			text: [ :each | each origin ]
			width: 180
]

{ #category : 'views' }
GtLWorkSession >> gtInspectAgentFolderActionFor: anAction [
	<gtAction>
	^ anAction button
		target: GtLWorkSessionActionTarget;
		label: 'Inspect the agent folder';
		id: #'work-session-agent-folder';
		priority: 11;
		menuItemGroup: (GtLWorkSessionMenuItem menuGroupNamed: #Inspection);
		menuDisable: [ agentFolder isNil or: [ agentFolder directory exists not ] ];
		menuItemPreview: [ agentFolder ifNil: [ 'no agent folder' ] ifNotNil: [ :aFolder | '' ] ];
		action: [ :anElement | anElement phlow spawnObject: agentFolder ]
]

{ #category : 'views' }
GtLWorkSession >> gtInspectSessionFolderActionFor: anAction [
	<gtAction>
	^ anAction button
		target: GtLWorkSessionActionTarget;
		label: 'Inspect the session folder';
		id: #'work-session-session-folder';
		priority: 10;
		menuItemGroup: (GtLWorkSessionMenuItem menuGroupNamed: #Inspection);
		menuDisable: [ directory isNil or: [ directory exists not ] ];
		menuItemPreview: [ directory ifNil: [ 'no folder yet' ] ifNotNil: [ :aDirectory | '' ] ];
		action: [ :anElement | anElement phlow spawnObject: directory ]
]

{ #category : 'views' }
GtLWorkSession >> gtInterruptedProcessFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Processes';
		priority: 63;
		question: 'Which processes of the image need the user: the one the watchdog suspended to make it answer again, and those running evaluated code that its snapshot brought back?';
		items: [ self processRows ];
		column: 'Fact'
			text: [ :each | each key ]
			width: 140;
		column: 'Value' text: [ :each | each value ];
		updateWhen: GtLWorkSessionChanged in: [ self announcer ];
		actionStencil: [ :aTab | 
			self
				newHeldProcessesButton: 'Resume'
				tooltip: 'Resume the held processes: the interrupted one and the suspended restored ones (the image may stop answering again)'
				action: [ self resumeHeldProcesses ] ];
		actionStencil: [ :aTab | 
			self
				newHeldProcessesButton: 'Terminate'
				tooltip: 'Terminate the held processes: the interrupted one and the suspended restored ones'
				action: [ self terminateHeldProcesses ] ]
]

{ #category : 'views' }
GtLWorkSession >> gtJournalFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Journal';
		priority: 61;
		question: 'What happened to this work session, line by line, as journal.jsonl keeps it across workbench image restarts: which operation started, which step ended how, which changes no operation made, and what could not be read or written?';
		items: [ self journalRows ];
		column: 'Time' text: [ :each | each timeText ] width: 130;
		column: 'Event' text: [ :each | each eventText ] width: 140;
		column: 'Operation' text: [ :each | each operationText ] width: 120;
		column: 'What' text: [ :each | each whatText ];
		send: [ :each | each objectToOpen ];
		updateWhen: GtLWorkSessionChanged in: [ self announcer ]
]

{ #category : 'views' }
GtLWorkSession >> gtLastAnswerFor: aView [
	<gtView>
	^ aView forward
		title: 'Last answer';
		updateWhen: GtLLastAnswerChanged in: [ self chatSource announcer ];
		priority: 10;
		question: 'What did the agent answer last, when, and in which turn?';
		object: [ self lastAnswer ifNil: [ GtLAgentAnswer none ] ];
		view: #gtAnswerFor:
]

{ #category : 'actions' }
GtLWorkSession >> gtLifecycleDropdownFor: anAction [
	<gtAction>
	^ anAction dropdown
		label: 'Lifecycle';
		tooltip: (GtLWorkSessionMenuItem tooltipOfMenu: #Lifecycle);
		withDropdownIndicator;
		id: #'work-session-lifecycle';
		priority: 6;
		menu: [ :anActionElement :aTargetElement | 
			GtLPinnableMenu
				decorate: (GtLWorkSessionLifecycleTarget
						menuItemsForObject: self
						hostElement: aTargetElement)
				for: self ]
]

{ #category : 'views' }
GtLWorkSession >> gtMcpServersFor: aView [
	"The servers the agent gets: this work session's, and those of the agent's own configuration that the run also loads, as the launch read them or Read again read them since, with what each is for the run and how often the agent called one that was not turned off. Computing the view reads nothing."

	<gtView>
	| anOwnBlock aStatusBlock |
	anOwnBlock := [ (spec agentKind isNil or: [ spec runMode hasAgent not ])
			ifTrue: [ nil ]
			ifFalse: [ agent shownOwnMcpServers ] ].
	aStatusBlock := [ :each :theOwn | 
		(each isKindOf: GtLAgentOwnMcpServer)
			ifTrue: [ theOwn
					statusOf: each
					given: (self mcpServers collect: [ :aServer | aServer serverNameIn: self ])
					turningOff: spec agentKind mcpDelivery turnsOffItsOwnServers
					strict: (spec agentKind mcpDelivery isStrict
							and: [ (agent currentRun notNil and: [ agent currentRun mcpServers isNotStrict ]) not ]) ]
			ifFalse: [ (each isEnabledIn: spec)
					ifTrue: [ 'given' ]
					ifFalse: [ 'not given' ] ] ].
	^ aView columnedList
		title: 'MCP servers';
		priority: 45;
		updateWhen: GtLWorkSessionChanged in: [ self announcer ];
		question: 'Which MCP servers does this work session''s agent get, and where does each run?';
		items: [ | theOwn theOutside |
			theOwn := anOwnBlock value.
			theOutside := self toolCallsOfOutsideServers.
			((GtLMcpServerConfiguration allOf: spec) asArray
				collect: [ :each | each -> (aStatusBlock value: each value: theOwn) ])
				, (theOwn
						ifNil: [ #() ]
						ifNotNil: [ theOwn servers
								collect: [ :each | 
									each
										-> ((aStatusBlock value: each value: theOwn)
												, (agent callsText: theOutside of: each)) ] ]) ];
		column: 'Name'
			text: [ :each | 
				(each key isKindOf: GtLAgentOwnMcpServer)
					ifTrue: [ each key name ]
					ifFalse: [ each key serverNameIn: self ] ]
			width: 140;
		column: 'Source'
			text: [ :each | 
				(each key isKindOf: GtLAgentOwnMcpServer)
					ifTrue: [ each key source ]
					ifFalse: [ 'this work session' ] ]
			width: 170;
		column: 'Kind'
			text: [ :each | 
				(each key isKindOf: GtLAgentOwnMcpServer)
					ifTrue: [ each key transport ]
					ifFalse: [ each key kindLabel ] ]
			width: 50;
		column: 'Where'
			stencil: [ :each | 
				GtLViewCells
					labelWithTooltip: ((each key isKindOf: GtLAgentOwnMcpServer)
							ifTrue: [ each key where ]
							ifFalse: [ each key whereText ]) ]
			weight: 1;
		column: 'For the agent'
			text: [ :each | each value ]
			width: 190;
		column: 'Tool names'
			stencil: [ :each | 
				GtLViewCells
					labelWithTooltip: ((each key isKindOf: GtLAgentOwnMcpServer)
							ifTrue: [ 'mcp__' , each key normalizedName , '__<tool>' ]
							ifFalse: [ each key toolNamesText ]) ]
			weight: 1;
		actionButtonIcon: BrGlamorousVectorIcons refresh
			id: #'mcp-servers-read-again'
			tooltip: 'Read the agent''s own MCP servers again, in the background (Codex: its listing, up to 15 s)'
			action: [ :aButton | agent readOwnMcpServersAgainInBackground ]
]

{ #category : 'gt-extensions' }
GtLWorkSession >> gtMenuItemsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Menu items';
		priority: 42;
		question: 'What can I ask of this work session now: which operations are allowed, what does each do from its menu, and why is each of the others refused?';
		items: [ self menuItems ];
		column: 'Menu item'
			text: [ :each | each label ]
			width: 220;
		column: 'Allowed'
			text: [ :each | 
				each isAllowed
					ifTrue: [ 'yes' asRopedText foreground: Color green darker ]
					ifFalse: [ 'no' asRopedText foreground: Color red ] ]
			width: 60;
		column: 'A click'
			text: [ :each | each menuBehaviourText ]
			width: 140;
		column: 'Why not'
			stencil: [ :each | GtLViewCells labelWithTooltip: each whyNotText ];
		updateWhen: GtLWorkSessionChanged in: [ self announcer ]
]

{ #category : 'views' }
GtLWorkSession >> gtOpenJournalActionFor: anAction [
	<gtAction>
	^ anAction button
		target: GtLWorkSessionActionTarget;
		label: 'Open the journal';
		id: #'work-session-journal';
		priority: 13;
		menuItemGroup: (GtLWorkSessionMenuItem menuGroupNamed: #Inspection);
		menuItemPreview: [ self journal file ifNil: [ 'no folder yet' ] ifNotNil: [ :aFile | '' ] ];
		action: [ :anElement | anElement phlow spawnObject: self journal ]
]

{ #category : 'gt-extensions' }
GtLWorkSession >> gtOperationsFor: aView [
	<gtView>
	| aList |
	aList := aView columnedList
			title: 'Operations';
			updateWhen: GtLWorkSessionChanged in: [ self announcer ];
			priority: 62;
			question: 'Which operations ran on this work session, also before the workbench image restarted: when, who asked, how did each end, and which repaired which? An operation that did not end done offers its repairs in its menu and as its actions.';
			items: [ self operations reversed ];
			column: 'Started'
				text: [ :each | 
					each startedAt
						ifNil: [ '' ]
						ifNotNil: [ :aTime | aTime asLocal printString first: 19 ] ]
				width: 150;
			column: 'Operation'
				text: [ :each | each label ]
				width: 190;
			column: 'State'
				text: [ :each | each state ]
				width: 80;
			column: 'Asked by'
				text: [ :each | each requestedBy ]
				width: 115;
			column: 'Summary' text: [ :each | each rowSummary ].
	^ GtLWorkSessionOperation addRepairItemsTo: aList
]

{ #category : 'gt-extensions' }
GtLWorkSession >> gtOverviewFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Overview';
		updateWhen: GtLWorkSessionChanged in: [ self announcer ];
		priority: 12;
		question: 'What is this work session, what state is it in, what does its agent do now, and how do I continue it in a terminal?';
		items: [ self overviewRows ];
		column: 'Property'
			text: [ :each | each label ]
			width: 140;
		column: 'Value' text: [ :each | each displayText ];
		send: [ :each | each object ]
]

{ #category : 'actions' }
GtLWorkSession >> gtPlaygroundActionFor: anAction [
	<gtAction>
	^ anAction button
		target: GtLWorkSessionActionTarget;
		label: 'Open a playground on the image';
		id: #'work-session-playground';
		priority: 13;
		menuItemGroup: (GtLWorkSessionMenuItem menuGroupNamed: #Worlds);
		action: [ :anElement | anElement phlow spawnObject: self imagePlayground ]
]

{ #category : 'views' }
GtLWorkSession >> gtProbeFor: aView [
	<gtView>
	^ aView forward
		title: 'Probe';
		updateWhen: GtLWorkSessionChanged in: [ self announcer ];
		priority: 60;
		question: 'What did the last probe observe, from which the state is derived?';
		object: [ self ];
		view: #gtProbeOrEmptyStateFor:
]

{ #category : 'views' }
GtLWorkSession >> gtProbeOrEmptyStateFor: aView [
	^ self latestProbe
		ifNil: [ self
				gtEmptyState: 'Not probed yet: the monitor probes the work session after each operation and on its tick.'
				for: aView ]
		ifNotNil: [ :theFacts | 
			aView forward
				object: theFacts;
				view: #gtProbeFor: ]
]

{ #category : 'views' }
GtLWorkSession >> gtProblemsFor: aView [
	<gtView>
	^ aView forward
		title: 'Problems';
		priority: 59;
		object: [ problems ];
		view: #gtProblemsFor:
]

{ #category : 'gt-extensions' }
GtLWorkSession >> gtServicesFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Services';
		updateWhen: GtLWorkSessionChanged in: [ self announcer ];
		priority: 40;
		question: 'Which services does the image run, on which ports, and are they reachable?';
		items: [ services ];
		column: 'Name'
			text: [ :each | each name ]
			width: 80;
		column: 'Kind'
			text: [ :each | each spec kind ]
			width: 80;
		column: 'Port'
			text: [ :each | each port ifNil: [ '' ] ]
			width: 60;
		column: 'Listening'
			text: [ :each | 
				self latestProbe
					ifNil: [ '?' ]
					ifNotNil: [ :theFacts | (theFacts listeningPorts includes: each port) printString ] ]
			width: 70;
		column: 'URL'
			text: [ :each | each spec isMcp ifTrue: [ each url ] ifFalse: [ '' ] ];
		actionButtonIcon: BrGlamorousVectorIcons playinspect
			id: #'services-open-playground'
			tooltip: 'Open a playground on the image (through the control service)'
			action: [ :aButton | aButton phlow spawnObject: self imagePlayground ]
]

{ #category : 'views' }
GtLWorkSession >> gtTimelineFor: aView [
	<gtView>
	^ aView explicit
		title: 'Timeline';
		priority: 14;
		question: 'How many conversations did this work session have, who worked when (runs, turns, tool calls, subagents), and for how long?';
		stencil: [ GtLTimelineElement new workSession: self ]
]

{ #category : 'gt-extensions' }
GtLWorkSession >> gtWorkFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Work';
		priority: 16;
		question: 'What own work does this work session have, where is it kept, and what would Stop image, Kill image or Delete lose now?';
		items: [ self workRows ];
		column: 'Work'
			text: [ :each | each first ]
			width: 200;
		column: 'Now'
			stencil: [ :each | GtLViewCells labelWithTooltip: each second asString ];
		send: [ :each | each third ]
]

{ #category : 'agent' }
GtLWorkSession >> hasAgent [
	"Whether my spec has an agent; an Image only work session has none."

	^ self runMode hasAgent
]

{ #category : 'agent' }
GtLWorkSession >> hasConversationWithId: anId [
	^ agent notNil
		and: [ agent conversations anySatisfy: [ :each | each conversationId = anId ] ]
]

{ #category : 'image processes' }
GtLWorkSession >> hasHeldProcesses [
	"A process the watchdog interrupted, or a restored one that stays suspended: what Resume and Terminate of the Processes view act on."

	^ self interruptedProcess notNil
		or: [ self restoredProcesses
				anySatisfy: [ :each | (each at: 'state' ifAbsent: [ 'running' ]) = 'suspended' ] ]
]

{ #category : 'testing' }
GtLWorkSession >> hasImageProcess [
	"A VM this work session spawned or adopted, unless the last probe saw it dead."

	^ self imageController imageProcess notNil
		and: [ self latestProbe isNil or: [ self latestProbe imageAlive ] ]
]

{ #category : 'creating' }
GtLWorkSession >> hasOwnFolder [
	"Whether I hold my folder as my own: Create made it (createFolderIn:; under creating until its rename succeeded), or I was read from its session.json. A folder of my name that I do not hold, such as one a user made meanwhile, is never mine to remove."

	^ directory notNil
]

{ #category : 'actions' }
GtLWorkSession >> headerMenuItems [
	"The header's buttons: the allowed header kinds (GtLOperationKind>>#beHeaderAction) in my run mode, each also the item of its menu with the same label; the header offers the other run modes of a kind beside its button (otherRunModeMenuItemsOf:). Their gate is the submissions', so there are none while another workbench image holds the lease. Agent launches with a prompt are the Chat composer's (agentLaunchChoices)."

	^ self menuItems
		select: [ :each | 
			each kind isHeaderAction
				and: [ each runModeChoice isNil and: [ each isAllowed ] ] ]
]

{ #category : 'accessing' }
GtLWorkSession >> id [
	^ id
]

{ #category : 'private - descriptor' }
GtLWorkSession >> identityProblemsOf: aDescriptor [
	^ self identityProblemsOf: aDescriptor in: directory
]

{ #category : 'private - descriptor' }
GtLWorkSession >> identityProblemsOf: aDescriptor in: aDirectory [
	"A copied or renamed session folder keeps the descriptor of another one: it is its own row, with a problem, never merged."

	aDirectory ifNil: [ ^ #() ].
	aDescriptor name = aDirectory basename
		ifFalse: [ ^ {'the descriptor names ' , aDescriptor name printString
					, ', not its folder ' , aDirectory basename printString} ].
	aDescriptor id = aDirectory basename
		ifFalse: [ ^ {'the descriptor id ' , aDescriptor id printString
					, ' does not match its folder ' , aDirectory basename printString} ].
	^ #()
]

{ #category : 'accessing' }
GtLWorkSession >> imageController [
	^ imageController
]

{ #category : 'image' }
GtLWorkSession >> imageEnded [
	services do: [ :each | each boundPort: nil ].
	workbench portAllocator releaseAllOf: name.
	self isPersisted ifTrue: [ self writeDescriptorUnlessReadOnly ]
]

{ #category : 'accessing' }
GtLWorkSession >> imagePlayground [
	^ GtLImagePlayground workSession: self
]

{ #category : 'accessing' }
GtLWorkSession >> imageProcess: anImageProcess [
	imageController imageProcess: anImageProcess
]

{ #category : 'agent' }
GtLWorkSession >> imageRefusalTextIn: aStatus [
	"The composer's refusal while the image cannot take a prompt: The image …, with the label of the image's state (more precise than the badge's word: a descriptor problem and a failed startup both show the badge Failed), then what unblocks it, by the operations aStatus allows (imageUnblockingOperations)."

	| aPhrase theOffers |
	aPhrase := {#unresponsive -> 'The image does not respond'.
			#startupFailed -> 'The image failed to start'.
			#descriptorProblem -> self class unreadableDescriptorText} asDictionary
			at: aStatus state key
			ifAbsent: [ 'The image is not running' ].
	theOffers := (self class imageUnblockingOperations
			at: aStatus state key
			ifAbsent: [ self class imageUnblockingOperations at: #stopped ])
			select: [ :each | aStatus allows: each key ].
	aStatus isImageAlive
		ifFalse: [ theOffers := theOffers first: (theOffers size min: 1) ].
	^ aPhrase , ' (' , aStatus state label , ')'
		, (theOffers
				ifEmpty: [ '.' ]
				ifNotEmpty: [ ': '
						, (', or '
								join: (theOffers
										collect: [ :each | (workbench registry kindAt: each key) label , ' ' , each value ]))
						, '.' ])
]

{ #category : 'accessing' }
GtLWorkSession >> imageToolCallFor: aToolCall [
	"How the agent image ran aToolCall, a tool call of the chat of my transcript (GtLImageToolCall), made when it is asked for: what it looks up lives as long as the view that shows it, and nothing keeps the call, and with it its chat, any longer (an earlier conversation's, or one made again)."

	^ GtLImageToolCall forToolCall: aToolCall in: self
]

{ #category : 'accessing' }
GtLWorkSession >> installation [
	^ installation
]

{ #category : 'accessing' }
GtLWorkSession >> installation: anInstallation [
	installation := anInstallation
]

{ #category : 'image' }
GtLWorkSession >> installationIn: aContext [
	"The installation aContext provisions: the new image a Refresh or Update provisions in image.new for its own operation until its swap, else my installation. Only that operation's steps see the new image; my installation changes at the swap (commitReplacementBy:)."

	^ (self replacement notNil
		and: [ aContext notNil and: [ replacement key == aContext operation ] ])
		ifTrue: [ replacement value ]
		ifFalse: [ installation ]
]

{ #category : 'operations' }
GtLWorkSession >> interruptImage [
	"Only for an unresponsive image: its watchdog suspends the process that keeps it busy, so the image answers again with its in-memory state."

	^ self submitOperation: #interruptImage
]

{ #category : 'journal' }
GtLWorkSession >> interruptedOperation [
	"My last operation when it did not end here: interrupted, read back so from an earlier VM session, or abandoned at an image start. It may be what ended my image."

	| theStarted aLast |
	theStarted := self operations select: [ :each | each startedAt notNil ].
	theStarted ifEmpty: [ ^ nil ].
	aLast := theStarted inject: theStarted first into: [ :aLatest :each | each startedAt >= aLatest startedAt ifTrue: [ each ] ifFalse: [ aLatest ] ].
	^ (#(#interrupted #abandoned) includes: aLast state) ifTrue: [ aLast ] ifFalse: [ nil ]
]

{ #category : 'accessing' }
GtLWorkSession >> interruptedProcess [
	"The watchdog's report of the live image's VM session; a report of an earlier VM session says nothing."

	| aReport |
	(self imageController imageProcess isNil
		or: [ self imageController imageProcess identity isNil ]) ifTrue: [ ^ nil ].
	aReport := GtLInterruptedProcess readFromDirectory: self directory.
	^ (aReport notNil
		and: [ aReport vmSessionId = self imageController imageProcess identity vmSessionId ])
		ifTrue: [ aReport ]
		ifFalse: [ nil ]
]

{ #category : 'testing' }
GtLWorkSession >> isBeingCreated [
	"Whether my Create has not written my first session.json yet: my folder is known once my descriptor was read from it (a row of the scan, a problem row), or once my Create wrote it (writeDescriptorIn:thenMoveTo:)."

	^ directory isNil
]

{ #category : 'testing' }
GtLWorkSession >> isBeingDeleted [
	^ deletion notNil
]

{ #category : 'testing' }
GtLWorkSession >> isBusy [
	^ self busyOperation notNil
]

{ #category : 'mcp servers' }
GtLWorkSession >> isOfAnOutsideServer: aToolCall [
	"Whether the MCP server of aToolCall, a tool call of a chat, is none of the servers the run live at its start gave the agent, names compared after rewriting every character outside [A-Za-z0-9] to _; a call no run holds is not flagged."

	| aRun theNames |
	aToolCall serverName ifNil: [ ^ false ].
	aRun := (self runAt: aToolCall time) ifNil: [ ^ false ].
	theNames := aRun mcpServers givenNames
			collect: [ :each | GtLAgentOwnMcpServer normalizedName: each ].
	^ (theNames
		includes: (GtLAgentOwnMcpServer normalizedName: aToolCall serverName)) not
]

{ #category : 'testing' }
GtLWorkSession >> isPersisted [
	^ name notNil
		and: [ (self fileNamed: GtLWorkSessionDescriptor fileName) exists ]
]

{ #category : 'private - operations' }
GtLWorkSession >> isProbedAfterAnEnd [
	^ self isBeingDeleted not and: [ self isPersisted ]
]

{ #category : 'mcp servers' }
GtLWorkSession >> isServedByTheAgentImage: aToolCall [
	"Whether aToolCall, a tool call of a chat, called my MCP server that the agent image serves, so that the image knows how it ran (imageToolCallFor:)."

	^ (self mcpServerOfCall: aToolCall)
		ifNil: [ false ]
		ifNotNil: [ :aServer | aServer isServedByTheAgentImage ]
]

{ #category : 'journal' }
GtLWorkSession >> journal [
	"My target's journal (GtLJournal): my operations' lines and the states no operation made."

	^ self operationTarget journal
]

{ #category : 'journal' }
GtLWorkSession >> journalCrash: anImageEnd [
	^ self stateLines journalCrash: anImageEnd
]

{ #category : 'journal' }
GtLWorkSession >> journalFile [
	"journal.jsonl in my folder. Before my Create made the folder it names a file that does not exist: a journal reads nothing there and never creates its folder (Create journals in the workbench target's journal)."

	^ self directory / 'journal.jsonl'
]

{ #category : 'journal' }
GtLWorkSession >> journalRows [
	"The rows of my Journal view: the problems of my journal first, then its lines (a Delete removes it with my folder) and those of my operations of my own life in the workbench target's journal (Create, Delete, GtLWorkSessionOperationTarget>>#ownLifeOf:), newest first (the lines of my own journal first among lines of the same time, as the workbench's view orders them), each with the plan of its operation."

	| aTarget theReadings theLines theOwnIds thePlans |
	aTarget := self operationTarget.
	theReadings := aTarget readings.
	theLines := OrderedCollection new.
	theOwnIds := (aTarget operationsFrom: theReadings)
			collect: [ :each | each id ]
			as: Set.
	theReadings size > 1
		ifTrue: [ theLines
				addAll: (theReadings first lines
						select: [ :each | theOwnIds includes: (each at: 'operation' ifAbsent: [ nil ]) ]) ].
	theLines addAll: theReadings last lines.
	theLines := theLines reversed asArray
			sort: [ :a :b | (workbench timeOfJournalLine: a) >= (workbench timeOfJournalLine: b) ].
	thePlans := GtLWorkbenchJournalLineRow plansIn: theLines.
	^ (theReadings last problems , self journal writeProblems
		collect: [ :each | GtLWorkbenchJournalProblemRow journal: self journal text: each ])
		, (theLines
				collect: [ :each | 
					GtLWorkbenchJournalLineRow
						workSessionName: self name
						line: each
						plan: (thePlans
								at: (each at: 'operation' ifAbsent: [ nil ])
								ifAbsent: [ nil ]) ])
]

{ #category : 'accessing' }
GtLWorkSession >> lastAnswer [
	"The agent's last answer: text, time and turn (a GtLAgentAnswer), or nil before it answered."

	^ agent lastAnswer
]

{ #category : 'accessing' }
GtLWorkSession >> lastOutcome [
	^ lastOutcome
]

{ #category : 'private' }
GtLWorkSession >> lastOutcomeText [
	^ submissions lastOperation
		ifNil: [ '' ]
		ifNotNil: [ :anOperation | '; last outcome: ' , anOperation summary ]
]

{ #category : 'accessing' }
GtLWorkSession >> lastUsed [
	"The last time the work session was used: its creation, a run's start or end, the agent's last activity."

	| theTimes |
	theTimes := OrderedCollection new.
	created ifNotNil: [ :aTime | theTimes add: aTime ].
	agent conversations
		do: [ :aConversation | 
			aConversation runs
				do: [ :aRun | 
					aRun startedAt ifNotNil: [ :aTime | theTimes add: aTime ].
					aRun endedAt ifNotNil: [ :aTime | theTimes add: aTime ] ].
			aConversation activity lastActivity
				ifNotNil: [ :aTime | theTimes add: aTime ] ].
	^ theTimes ifEmpty: [ nil ] ifNotEmpty: [ theTimes max ]
]

{ #category : 'accessing' }
GtLWorkSession >> latestProbe [
	"What the monitor last saw of me (a GtLWorkSessionProbe), or nil before its first probe."

	^ probeLedger latestProbe
]

{ #category : 'api' }
GtLWorkSession >> launch: anAgentLaunch [
	^ self submitOperation: anAgentLaunch operationKind with: anAgentLaunch
]

{ #category : 'image' }
GtLWorkSession >> lifecycleHookArguments [
	"The words the lifecycle hooks that read back add to the image's command line. A hook that signals adds none, and is a note of my problems."

	^ ((spec lifecycleHooks select: [ :each | each isResolved ])
		flatCollect: [ :aHook | 
			[ | theWords |
			theWords := (aHook imageArgumentsFor: self) asArray.
			problems noteHook: aHook answeredAt: #imageArguments.
			theWords ]
				on: Error
				do: [ :anError | 
					problems
						noteHookProblem: (GtLLifecycleHookProblem
								hook: aHook
								entry: #imageArguments
								message: anError messageText asString).
					anError return: #() ] ]) asArray
]

{ #category : 'problems' }
GtLWorkSession >> lifecycleHookRecordsKey [
	^ GtLCanonicalJson
		lineOf: {(spec lifecycleHooks collect: [ :each | each asSpecDictionary ]) asArray.
				(spec preCopyHooks collect: [ :each | each asSpecDictionary ]) asArray}
]

{ #category : 'actions' }
GtLWorkSession >> lifecycleMenuItems [
	"Every kind of the Lifecycle menu's groups (GtLWorkSessionMenuItem class>>#menuGroups), allowed now or not: the menu shows a refused one with its reason."

	^ self menuItems select: [ :each | each isInTheLifecycleMenu ]
]

{ #category : 'gt-extensions' }
GtLWorkSession >> lossRowOf: aKindKey [
	^ self menuItems
		detect: [ :each | each key = aKindKey ]
		ifFound: [ :anAction | 
			anAction refusalReason
				ifNotNil: [ :aReason | {anAction label , ' loses'. 'not allowed now: ' , aReason. anAction} ]
				ifNil: [ | aPlan theLost |
					aPlan := anAction plan.
					theLost := (aPlan steps select: [ :each | each losesWork ]) collect: [ :each | each intent ].
					{anAction label , ' loses'.
						theLost isEmpty ifTrue: [ 'nothing' ] ifFalse: [ '; ' join: theLost ].
						aPlan} ] ]
		ifNone: [ {aKindKey , ' loses'. 'not offered'. nil} ]
]

{ #category : 'accessing' }
GtLWorkSession >> mcpConfigurationFileOf: aRun [
	^ self fileNamed: aRun mcpServers configurationFileName
]

{ #category : 'accessing' }
GtLWorkSession >> mcpServerNamed: aName [
	"By the image service's name or the configuration's name: runs keep the service names of image servers."

	| theServers |
	theServers := self mcpServers.
	^ theServers
		detect: [ :each | each key = aName ]
		ifNone: [ theServers detect: [ :each | each name = aName ] ifNone: [ nil ] ]
]

{ #category : 'mcp servers' }
GtLWorkSession >> mcpServerOfCall: aToolCall [
	"The configuration of my MCP server that offers aToolCall's tool (a tool call of a chat), or nil for a built-in tool."

	aToolCall serverName ifNil: [ ^ nil ].
	^ self mcpServerOfTool: aToolCall name
]

{ #category : 'accessing' }
GtLWorkSession >> mcpServerOfTool: aToolName [
	"Claude Code and the ACP adapter name a tool mcp__<server>__<tool>, from the server name the agent was given; a server name with characters outside [A-Za-z0-9] may come back with _ for them (gt-mcp as mcp__gt_mcp__)."

	^ self mcpServers
		detect: [ :each | 
			| aName |
			aName := each serverNameIn: self.
			(aToolName
				beginsWith: (GtLMcpServerConfiguration toolPrefixFor: aName) , '__')
				or: [ aToolName
						beginsWith: 'mcp__' , (GtLAgentOwnMcpServer normalizedName: aName) , '__' ] ]
		ifNone: [ nil ]
]

{ #category : 'accessing' }
GtLWorkSession >> mcpServers [
	^ GtLMcpServerConfiguration enabledFor: spec
]

{ #category : 'agent' }
GtLWorkSession >> mcpService [
	^ self mcpServices
		ifEmpty: [ nil ]
		ifNotEmpty: [ :theServices | theServices first ]
]

{ #category : 'accessing' }
GtLWorkSession >> mcpServiceNamed: aName [
	^ self mcpServices detect: [ :each | each name = aName ] ifNone: [ nil ]
]

{ #category : 'accessing' }
GtLWorkSession >> mcpServices [
	^ services select: [ :each | each spec isMcp ]
]

{ #category : 'accessing' }
GtLWorkSession >> menuItems [
	"One menu item per kind that a state can allow and a menu offers, allowed now or not: every such kind has an entry point. A kind that launches the agent has one more per other run mode its agent has (runModeChoices), whose plan begins with the change. Create makes a new work session and is never an action of one; Rename is for scripts only, and the held processes have views of their own."

	^ ((workbench registry gatedKinds select: [ :each | each hasMenuItem ]) asArray
		flatCollect: [ :each | self menuItemsOfKind: each ]) asArray
]

{ #category : 'actions' }
GtLWorkSession >> menuItemsOfKind: anOperationKind [
	"The item of anOperationKind in my run mode and, for a kind that launches the agent, one per other run mode it can start in."

	| theItems |
	theItems := OrderedCollection
			with: (GtLWorkSessionMenuItem kind: anOperationKind workSession: self).
	anOperationKind launchesTheAgent
		ifTrue: [ self otherRunModeChoices
				do: [ :each | 
					theItems
						add: (GtLWorkSessionMenuItem
								kind: anOperationKind
								workSession: self
								runningIn: each) ] ].
	^ theItems
]

{ #category : 'agent' }
GtLWorkSession >> moveSameSecondTurnEndAfterItsPrompt [
	"Called only by the monitor, under my mutex, after it consumed hook records or read the transcript: a whole turn within one second has its end recorded before its prompt (GtLAgentRun>>#moveSameSecondTurnEndAfterItsPromptIn:); once the chat of the transcript shows it, the end moves after the prompt, and is persisted. The turns it looks at are those the agent worked on, on the latest branch, as for the other rules of the end of a turn (GtLAgentConversation>>#lastAgentTurnIn:). Answers whether it moved, for the monitor to announce (GtLWorkbenchMonitor>>#announce:of:)."

	| aRun aConversation aChat |
	aRun := agent currentRun ifNil: [ ^ false ].
	aConversation := (agent conversationOf: aRun) ifNil: [ ^ false ].
	aChat := aConversation liveChat ifNil: [ ^ false ].
	(aChat
		critical: [ aRun
				moveSameSecondTurnEndAfterItsPromptIn: (aChat turns
						select: [ :each | each isLocalCommand not and: [ each isOnLatestBranch ] ])
						asArray ]) ifFalse: [ ^ false ].
	probeLedger noteLatestAgentEvent: aRun latestEvent.
	self writeDescriptorUnlessReadOnly.
	^ true
]

{ #category : 'accessing' }
GtLWorkSession >> name [
	^ name
]

{ #category : 'operations' }
GtLWorkSession >> newAcceptAsIsOf: anOperation [
	"Accept as is of anOperation (its pending undo is dropped, nothing runs), as an operation of mine to show and submit (repairOperation:)."

	^ self repairOperation: (anOperation planAcceptAsIsOn: self operationTarget)
]

{ #category : 'views' }
GtLWorkSession >> newHeldProcessesButton: aLabel tooltip: aTooltip action: aBlock [
	"A button of the Processes view, disabled while no process is held; it checks again when the pointer reaches it."

	| aButton |
	aButton := BrButton new
			aptitude: BrGlamorousButtonWithLabelAptitude new
					+ (BrGlamorousWithExplicitTooltipAptitude text: aTooltip);
			label: aLabel;
			id: ('processes-' , aLabel asLowercase) asSymbol;
			enabled: self hasHeldProcesses;
			action: [ :aButtonElement | 
				aBlock value.
				aButtonElement enabled: self hasHeldProcesses ].
	aButton
		when: BlMouseEnterEvent
		do: [ :anEvent | aButton enabled: self hasHeldProcesses ].
	^ aButton
]

{ #category : 'operations' }
GtLWorkSession >> newOperation: aKey planner: aPlanner with: theArguments [
	"An operation of the kind aKey that aPlanner, a GtLWorkSessionPlanner, plans for theArguments, asked by whoever this process says asks. A launch names the run mode it starts in (argumentsNamingTheRunMode:of:)."

	^ (GtLWorkSessionOperation
		kindKey: aKey
		workSession: self
		planner: aPlanner
		arguments: (self argumentsNamingTheRunMode: theArguments of: aKey))
		requestedBy: GtLOperationRequester value;
		yourself
]

{ #category : 'operations' }
GtLWorkSession >> newOperation: aKey with: theArguments [
	"An operation of the registry's kind aKey, which its kind's typed planner plans for theArguments, inside the operation's process or for a plan shown first."

	^ self
		newOperation: aKey
		planner: (workbench registry kindAt: aKey) plannerClass new
		with: theArguments
]

{ #category : 'operations' }
GtLWorkSession >> newPlanAgainOf: anOperation [
	"anOperation's kind planned again from fresh facts, as an operation of mine to show and submit (repairOperation:)."

	^ self repairOperation: (anOperation planAgainOn: self operationTarget)
]

{ #category : 'operations' }
GtLWorkSession >> newUndoOf: anOperation [
	"The Undo of anOperation, one of mine that did not end done, as an operation of mine to show and submit (repairOperation:)."

	^ self repairOperation: (anOperation planUndoOn: self operationTarget)
]

{ #category : 'agent' }
GtLWorkSession >> noAgentReason [
	^ 'this work session has no agent'
]

{ #category : 'image' }
GtLWorkSession >> noteService: aName boundOn: aPort [
	"A service the agent image started after its startup, on the port it bound."

	self adoptBoundPorts: {aName -> aPort} asDictionary.
	self writeDescriptor
]

{ #category : 'accessing' }
GtLWorkSession >> now [
	^ workbench system now
]

{ #category : 'accessing' }
GtLWorkSession >> nowDisplayText [
	"nowText as the views show it, never empty: while the agent works on its first turn, that it waits for the first answer; else a dash."

	^ self nowText
		ifEmpty: [ self status isAgentWorking
				ifTrue: [ 'waiting for the first answer' ]
				ifFalse: [ '—' ] ]
]

{ #category : 'chat' }
GtLWorkSession >> nowText [
	"What the agent does now, as the run of my Chat's chat says it (GtLWorkSessionChatRun>>#nowTextIn:)."

	| aChat |
	aChat := self sessionChat.
	^ aChat critical: [ aChat run nowTextIn: aChat ]
]

{ #category : 'chat' }
GtLWorkSession >> nowTextWithoutAnswer [
	"What the agent does now without its answer, for the rows (GtLWorkSessionChatRun>>#nowTextWithoutAnswerIn:)."

	| aChat |
	aChat := self sessionChat.
	^ aChat critical: [ aChat run nowTextWithoutAnswerIn: aChat ]
]

{ #category : 'journal' }
GtLWorkSession >> observations [
	^ self stateLines observations
]

{ #category : 'journal' }
GtLWorkSession >> observeState [
	"After a probe: a change of state no operation made goes to the journal. Not while an operation runs, checked under my mutex."

	self isBeingDeleted ifTrue: [ ^ nil ].
	^ self critical: [ submissions current ifNil: [ self stateLines observe: self status state key ] ]
]

{ #category : 'accessing' }
GtLWorkSession >> offeredMcpServices [
	"The image's MCP services the agents get: a launch chooses one of them."

	^ self mcpServices
		reject: [ :each | spec disabledMcpServices includes: each name ]
]

{ #category : 'api' }
GtLWorkSession >> openAGtWindow [
	^ self submitOperation: #openAGtWindow
]

{ #category : 'private - operations' }
GtLWorkSession >> operationEnded: anOperation thenDo: aSettleBlock [
	"The end hook of my target (GtLWorkSessionOperationTarget), once the runner released anOperation: the descriptor keeps the last outcome for the next workbench image, its problems and the lifecycle hooks' actions that failed at #beforeStop are notes of my problems (GtLWorkSessionProblems>>#noteEndOf:), and the state the operation left becomes the journal's baseline at that probe. aSettleBlock settles anOperation's end, which runs its whenEnded: blocks, after the probe that follows (probeEnded:), so they read a status that shows its effect; at once when no probe follows. A Create that leaves no row leaves no target either."

	lastOutcome := anOperation summary.
	problems noteEndOf: anOperation.
	self stateLines operationEnded.
	anOperation leavesNoRow
		ifTrue: [ self forgetTheRowLeftBy: anOperation.
			^ aSettleBlock value ].
	self isProbedAfterAnEnd
		ifTrue: [ probeLedger settleAfterTheNextProbe: anOperation then: aSettleBlock ]
		ifFalse: [ aSettleBlock value ].
	self persistAndProbe.
	self announceAspect: #status
]

{ #category : 'operations' }
GtLWorkSession >> operationTarget [
	"What the runner of the workbench admits my operations on: one at a time, judged by my epoch. It has my id from the first, so every line of my Create names me."

	^ operationTarget
		ifNil: [ operationTarget := GtLWorkSessionOperationTarget workSession: self ]
]

{ #category : 'journal' }
GtLWorkSession >> operations [
	"The operations my journals hold (read back, or the live ones), then those of this workbench image that they do not: an operation is listed once, by its id. My target restores first (GtLOperationTarget>>#ensureRestored, once per VM session), so the runner's index knows the repairs my journals hold, and an operation read back says that it was repaired from the first time it is shown."

	| theLiveIds |
	self operationTarget ensureRestored.
	theLiveIds := (submissions history collect: [ :each | each id ]) asSet.
	^ ((self operationTarget operations reject: [ :each | theLiveIds includes: each id ]) , submissions history) asArray
]

{ #category : 'views - support' }
GtLWorkSession >> originOverviewRows [
	^ (agent currentConversation
		ifNotNil: [ :aConversation | aConversation origin ])
		ifNil: [ #() ]
		ifNotNil: [ :anOrigin | 
			{GtLWorkSessionOverviewRow
					label: 'Continued from'
					text: anOrigin printString
					object: [ anOrigin ]} ]
]

{ #category : 'accessing' }
GtLWorkSession >> otherMcpServers [
	^ self mcpServers reject: [ :each | each isServedByTheAgentImage ]
]

{ #category : 'agent' }
GtLWorkSession >> otherRunModeChoices [
	"The run modes of runModeChoices other than mine."

	^ self runModeChoices copyWithout: self runMode formChoice
]

{ #category : 'actions' }
GtLWorkSession >> otherRunModeMenuItemsOf: aKindKey [
	"The menu items of the kind aKindKey that launch the agent in another run mode than mine, allowed or not."

	^ self menuItems
		select: [ :each | each key = aKindKey and: [ each runModeChoice notNil ] ]
]

{ #category : 'delete' }
GtLWorkSession >> otherWorkSessionsUsingAgentFolder [
	"The other work sessions whose agent folder is mine; none for a work session without an agent folder."

	agentFolder ifNil: [ ^ #() ].
	^ workbench workSessions
		select: [ :each | 
			each ~~ self
				and: [ each agentFolder notNil
						and: [ each agentFolder directory = agentFolder directory ] ] ]
]

{ #category : 'views' }
GtLWorkSession >> overviewRows [
	"Each row with its text and the object it opens; the agent rows only for a session with an agent, the activity rows only once there is an activity."

	| aRow |
	aRow := [ :aLabel :aText :aBlock | 
		GtLWorkSessionOverviewRow
			label: aLabel
			text: aText
			object: aBlock ].
	^ {aRow
			value: 'Title'
			value: self title
			value: [ descriptorFile ].
		aRow
			value: 'Image'
			value: self status imageLabel
			value: [ self status ]} , self activityOverviewRows , self agentOverviewRows
		, {aRow
					value: 'Ports'
					value: self portsText
					value: [ services ].
				aRow
					value: 'Created'
					value: created
					value: [ created ].
				aRow
					value: 'Installation'
					value: installation
					value: [ installation ].
				aRow
					value: 'Version'
					value: self versionComparison
					value: [ self versionComparison ].
				aRow
					value: 'Agent image code'
					value: self agentImageCodeText
					value: [ self agentImageCode ].
				aRow
					value: 'Session folder'
					value: self directory
					value: [ self directory ].
				aRow
					value: 'Last outcome'
					value: lastOutcome
					value: [ submissions lastOperation ifNil: [ lastOutcome ] ]}
]

{ #category : 'operations' }
GtLWorkSession >> ownedProcessesStoppedBy: anOperation [
	imageController forgetDeadProcess
]

{ #category : 'api' }
GtLWorkSession >> pendingRequestsThen: aBlock [
	"The permission requests and questions my agent waits for and the workbench can answer (GtLPendingPermission, GtLPendingQuestion), read through the workbench's scheduler, never blocking the caller: aBlock gets them and nil, or none and why (this work session has no agent, the run mode answers none)."

	^ self runMode readPendingRequestsIn: self then: aBlock
]

{ #category : 'descriptor' }
GtLWorkSession >> persistAndProbe [
	"The fresh probe runs in the monitor's background process, not in the operation's: only the monitor probes. A write that fails is a note of my problems until the next write succeeds (GtLWorkSessionProblems>>#descriptorWriteProblem:)."

	self isProbedAfterAnEnd ifFalse: [ ^ self ].
	[ self writeDescriptor ]
		on: Error
		do: [ :anError | 
			problems
				descriptorWriteProblem: 'last outcome not persisted: '
						, (anError messageText ifEmpty: [ anError description ]) ].
	workbench monitor probeInBackground: self
]

{ #category : 'agent' }
GtLWorkSession >> persistSetupResult: aString [
	"What the setup of a lifecycle hook answered, in session.json: a later operation's plan reads it as a fact."

	setupResult := aString.
	self writeDescriptor
]

{ #category : 'descriptor' }
GtLWorkSession >> portPlan [
	^ portPlan
]

{ #category : 'accessing' }
GtLWorkSession >> portsText [
	^ ' '
		join: (services
				collect: [ :each | each name , ' ' , (each port ifNil: [ '-' ]) printString ])
]

{ #category : 'create' }
GtLWorkSession >> prepareAgentFolder: aContext [
	aContext message: (agentFolder prepareFor: self)
]

{ #category : 'printing' }
GtLWorkSession >> printOn: aStream [
	aStream
		nextPutAll: (name ifNil: [ 'new work session' ]);
		nextPutAll: ' · ';
		nextPutAll: self status label
]

{ #category : 'probing' }
GtLWorkSession >> probeEnded: aProbeNumber [
	"The operations that ended before this probe started see their effect in my status now, and an owned process that survived an end and is gone is no longer a note."

	problems forgetGoneSurvivors.
	(probeLedger endsSettledBy: aProbeNumber)
		do: [ :each | self settleTheEndOf: each key by: each value ]
]

{ #category : 'accessing' }
GtLWorkSession >> probeLedger [
	"What the monitor last saw of me, and the ends waiting for its next look."

	^ probeLedger
]

{ #category : 'problems' }
GtLWorkSession >> problems [
	"My problems: those that block me and the notes of my row (GtLWorkSessionProblems)."

	^ problems
]

{ #category : 'views' }
GtLWorkSession >> processRows [
	| theRows |
	theRows := OrderedCollection new.
	self interruptedProcess ifNotNil: [ :aReport | theRows addAll: aReport rows ].
	self restoredProcesses
		do: [ :each | 
			theRows
				add: ('restored, ' , (each at: 'state' ifAbsent: [ 'running' ]))
						-> ((each at: 'name') , ' at priority ' , (each at: 'priority') printString
								, ((each at: 'frames' ifAbsent: [ #() ])
										ifEmpty: [ '' ]
										ifNotEmpty: [ :theFrames | ', in ' , theFrames first ])) ].
	^ theRows
		ifEmpty: [ {'process'
					-> 'none suspended by an interrupt, none brought back by the snapshot'} ]
]

{ #category : 'accessing' }
GtLWorkSession >> promptFileOf: aRun [
	^ self fileNamed: 'prompt-' , aRun launchId , '.md'
]

{ #category : 'accessing' }
GtLWorkSession >> promptLaunch [
	"The launch a prompt goes to in this state, or nil: the continuation of the current conversation when allowed, or else the first new conversation (agentLaunchChoices), both in my run mode."

	| theChoices |
	theChoices := self agentLaunchChoices
			reject: [ :each | each changesTheRunModeOf: self ].
	^ theChoices
		detect: [ :each | each isContinuation ]
		ifNone: [ theChoices ifEmpty: [ nil ] ifNotEmpty: [ theChoices first ] ]
]

{ #category : 'agent' }
GtLWorkSession >> promptRefusalText [
	"Why the Chat's composer cannot send a prompt now, in full, and what unblocks it: an image that cannot take one says what it is, in the badge's word, and the operation that helps (imageRefusalTextIn:); a live agent in a terminal takes its prompts there."

	| aStatus |
	aStatus := self status.
	aStatus state key = #deleted ifTrue: [ ^ 'This work session was deleted.' ].
	aStatus state key = #descriptorProblem
		ifTrue: [ ^ self imageRefusalTextIn: aStatus ].
	(aStatus capability: #hasAgent)
		ifFalse: [ ^ 'This work session has no agent.' ].
	workbench isReadOnly ifTrue: [ ^ 'Read-only: ' , workbench readOnlyReason ].
	(aStatus isAgentRunAlive and: [ (aStatus capability: #canSendInput) not ])
		ifTrue: [ ^ aStatus isImageAlive
				ifTrue: [ 'The agent runs in its terminal: prompt it there, or stop it to prompt it from here.' ]
				ifFalse: [ 'The agent runs in its terminal while the image is down: prompt it there, or stop it; then Start and continue starts the image with the agent.' ] ].
	(aStatus isImageAlive
		and: [ (#(#unresponsive #startupFailed) includes: aStatus state key) not ])
		ifTrue: [ ^ (aStatus refusalToContinueTheConversation
				ifNil: [ (self menuItems detect: [ :each | each key = #continueConversation ])
						refusalReason ])
				ifNil: [ '' ]
				ifNotNil: [ :aReason | aReason first asUppercase asString , aReason allButFirst ] ].
	^ self imageRefusalTextIn: aStatus
]

{ #category : 'accessing' }
GtLWorkSession >> readChat: aBlock [
	"Evaluates aBlock under the lock of the chat my Chat shows (GtLSessionChat>>#critical:, reentrant), so that a view that reads its calls and turns (toolCalls, subagentCalls, turnsOf:) reads their times and outcomes as the monitor grows them, never in the middle of a batch; answers what aBlock answers."

	| aChat |
	aChat := self sessionChat.
	^ aChat critical: aBlock
]

{ #category : 'activity' }
GtLWorkSession >> readTranscriptOf: aConversation maxChunks: aCount [
	"Called only by the monitor. The activity knows me, so its tool calls can be looked up in my image. The transcript gets the run of its conversation's chat (chatRunOf:); that of my current conversation keeps the chat it grows (GtLTranscript>>#keepsChat:), those of the others hold theirs weakly."

	aConversation activity workSession: self.
	aConversation findTranscriptWith: spec agentKind in: self.
	aConversation transcript
		chatRun: (self chatRunOf: aConversation);
		keepsChat: aConversation == agent currentConversation.
	^ aConversation readTranscriptWith: spec agentKind maxChunks: aCount
]

{ #category : 'operations' }
GtLWorkSession >> reallocatePorts [
	^ self submitOperation: #reallocatePorts
]

{ #category : 'image' }
GtLWorkSession >> reallocateServicePorts [
	"New free ports for the services whose port a process holds or another live work session reserved (GtLPortAllocator>>#reallocateServicesOf:for:)."

	workbench portAllocator reallocateServicesOf: spec for: name.
	self writeDescriptor
]

{ #category : 'private - waiting' }
GtLWorkSession >> reasonNotToReachState: aStateKeyOrNil agentState: anAgentStateOrNil following: anOperation [
	"Why the target can no longer be reached, nil while it can: my workbench was disabled or deactivated, so the monitor no longer follows me; the operation the wait follows ended without doing it or was refused; or no operation is in flight and my state ends a wait (GtLWorkSessionState>>#endsAWait) or my agent ended, and the last outcome says why."

	| aStatus |
	workbench deactivationReason ifNotNil: [ :aReason | ^ aReason ].
	(anOperation notNil
		and: [ anOperation isEnded
				and: [ anOperation endedWithoutDoingIt or: [ anOperation isRefused ] ] ])
		ifTrue: [ ^ anOperation summary ].
	submissions current ifNotNil: [ ^ nil ].
	aStatus := self status.
	aStatus state endsAWait
		ifTrue: [ ^ 'the work session is ' , aStatus label , self lastOutcomeText ].
	(anAgentStateOrNil notNil
		and: [ anAgentStateOrNil asString ~= aStatus agentState asString
				and: [ #(#ended #launchFailed) includes: aStatus agentState ] ])
		ifTrue: [ ^ 'the agent is ' , aStatus agentState asString , ' (' , aStatus label , ')'
				, self lastOutcomeText ].
	^ nil
]

{ #category : 'steps' }
GtLWorkSession >> recordProvisioned: aContext [
	installation imageFile
		ifNil: [ ^ self
				error: 'the installation has no .image file in ' , installation directory fullName ].
	(installation vmExecutableOn: self system host) exists
		ifFalse: [ ^ self
				error: 'the installation has no VM: '
						, (installation vmExecutableOn: self system host) fullName , ' is missing' ].
	installation endProvisioningAt: self now.
	self writeDescriptor.
	aContext message: installation printString
]

{ #category : 'api' }
GtLWorkSession >> refreshImage [
	"Replace the image-side files of a stopped work session; keep the agent folder and the descriptor (GtLRefreshImagePlanner)."

	^ self submitOperation: #refreshImage
]

{ #category : 'operations' }
GtLWorkSession >> refusalOrFailureOf: anOperation [
	"nil when anOperation is done or still runs, else its summary: why it was refused or failed."

	(anOperation isRefused
		or: [ anOperation isEnded and: [ anOperation isDone not ] ])
		ifTrue: [ ^ anOperation summary ].
	^ nil
]

{ #category : 'agent' }
GtLWorkSession >> refusalToRunIn: aChoice [
	"Why the next start of my agent cannot run in the run mode aChoice now, or nil; nil for my own run mode, which needs no change. A change is refused while an agent run is alive or its liveness is unknown, since the live run is judged by the run mode it started in; then what the New session form refuses for that run mode: the agent kind, the MCP servers it cannot carry, a terminal the host does not have (runModeRefusalOf:)."

	^ (self runModeRefusalOf: aChoice) ifNotNil: [ :aRefusal | aRefusal value ]
]

{ #category : 'private - waiting' }
GtLWorkSession >> refusalToWaitUntilState: aStateKeyOrNil agentState: anAgentStateOrNil [
	"Why that target can never come, nil while it can."

	GtLWaitFailed refusalInTheActiveProcess ifNotNil: [ :aReason | ^ aReason ].
	self isBeingDeleted ifTrue: [ ^ self deletedReason ].
	(aStateKeyOrNil isNil and: [ anAgentStateOrNil isNil ])
		ifTrue: [ ^ 'name the state or the agent state to wait for' ].
	(aStateKeyOrNil notNil
		and: [ (GtLWorkSessionState keys includes: aStateKeyOrNil asSymbol) not ])
		ifTrue: [ ^ 'no work session state is ' , aStateKeyOrNil printString , ': one of '
				, (', ' join: GtLWorkSessionState keys) ].
	anAgentStateOrNil ifNil: [ ^ nil ].
	(GtLWorkSessionStatus agentStateKeys includes: anAgentStateOrNil asSymbol)
		ifFalse: [ ^ 'no agent state is ' , anAgentStateOrNil printString , ': one of '
				, (', ' join: GtLWorkSessionStatus agentStateKeys) ].
	self hasAgent
		ifFalse: [ ^ self noAgentReason , ': it has no agent state to wait for' ].
	^ nil
]

{ #category : 'image' }
GtLWorkSession >> removeMcpServiceNamed: aName [
	"The undo of addMcpServiceNamed:: the service and its startup step go."

	(spec serviceNamed: aName) ifNil: [ ^ nil ].
	spec image services: (spec services reject: [ :each | each name = aName ]).
	spec startupSteps
		removeAll: (spec startupSteps select: [ :each | each startsService: aName ]).
	services removeAll: (services select: [ :each | each name = aName ]).
	self writeDescriptor
]

{ #category : 'operations' }
GtLWorkSession >> rename: aTitle [
	"The user's title wins over the agent's; the monitor re-marks the image's worlds with it. An empty title or nil clears the user's title, so the agent's shows again. Rename is a one-step operation on my target (the kind rename, GtLRenameWorkSessionPlanner), whose undo gives the old title back. Answers the operation at once, submitted or refused (a read-only workbench image changes nothing and says why, by the rule lease file and deactivation, before the submit); a caller shows its end with whenEnded:, a script waits with waitWithin:."

	| anOperation |
	anOperation := self
			newOperation: #rename
			with: ((aTitle isNil or: [ aTitle trimBoth isEmpty ])
					ifTrue: [ nil ]
					ifFalse: [ aTitle ]).
	workbench isReadOnly
		ifTrue: [ ^ anOperation
				endRefused: workbench readOnlyReason
					by: (anOperation
							admissionRuleNamed: GtLWorkbench leaseAndDeactivationRuleName)
					journaled: false;
				yourself ].
	^ self submit: anOperation
]

{ #category : 'agent' }
GtLWorkSession >> renderAgentConfiguration: aContext note: aNoteOrNil rendered: aRenderedOrNil [
	"Renders the agent configuration (GtLAgentConfigurationRenderer) into agent-configuration.json, unless the file there has the same digest; the agent image writes the agent folder from it. aRenderedOrNil is a render the step's check made already."

	| aPrevious aRendered aPrefix |
	aPrevious := [ GtLRenderedAgentConfiguration readFromDirectory: directory ]
			on: Error
			do: [ :anError | anError return: nil ].
	aRendered := aRenderedOrNil
			ifNil: [ (GtLAgentConfigurationRenderer workSession: self) render ].
	(aPrevious notNil and: [ aPrevious digest = aRendered digest ])
		ifTrue: [ aPrefix := 'unchanged: ' ]
		ifFalse: [ aRendered writeIn: directory.
			aPrefix := 'rendered: ' ].
	aContext output: 'digest' put: aRendered digest.
	aContext
		message: (self
				renderMessage: aPrefix
				of: aRendered
				note: aNoteOrNil).
	^ aRendered
]

{ #category : 'agent' }
GtLWorkSession >> renderMessage: aPrefix of: aRendered note: aNoteOrNil [
	| aMessage |
	aMessage := aPrefix , aRendered records size printString
			, ' contributions, digest ' , (aRendered digest first: 12).
	^ aNoteOrNil
		ifNil: [ aMessage ]
		ifNotNil: [ aNoteOrNil , ' (' , aMessage , ')' ]
]

{ #category : 'operations' }
GtLWorkSession >> repairOperation: aPlan [
	"aPlan, a repair of one of my operations made on my operationTarget (GtLOperation>>#planUndoOn:, #planAgainOn:, #planAcceptAsIsOn:), as an operation of mine that is not submitted yet: its views show the plan and why it is refused (judged once now), and submit: runs it through my submissions, as every operation of mine."

	^ (self operationTarget newOperationFor: aPlan)
		requestedBy: GtLOperationRequester value;
		judgePreview;
		yourself
]

{ #category : 'image' }
GtLWorkSession >> replacement [
	"The new installation a Refresh or Update provisions for its own operation (beginReplacingInstallationBy:in:), dropped once that operation ended without its swap: also when it ended inert after a restart of this image, where its end action never ran."

	(replacement notNil and: [ replacement key isEnded ])
		ifTrue: [ replacement := nil ].
	^ replacement
]

{ #category : 'operations' }
GtLWorkSession >> replaysSentChangesAtStart [
	"Whether my descriptor's startup steps replay the changes files of changes/sent.json."

	^ spec startupSteps anySatisfy: [ :each | each appliesSentChanges ]
]

{ #category : 'image processes' }
GtLWorkSession >> rereadStartupStatus [
	self latestProbe
		ifNotNil: [ :theFacts | 
			self imageController readStartupStatus
				ifNotNil: [ :aStatus | theFacts startupStatus: aStatus ] ]
]

{ #category : 'image' }
GtLWorkSession >> reservePorts: aContext [
	workbench portAllocator reallocateServicesOf: spec for: name.
	portPlan := workbench portAllocator portPlanFor: name.
	services do: [ :each | each boundPort: nil ].
	self writeDescriptor.
	aContext message: (' ' join: (services collect: [ :each | each printString ]))
]

{ #category : 'agent' }
GtLWorkSession >> resolvedAgentEnvironment [
	^ workbench resolvedAgentEnvironmentFor: spec
]

{ #category : 'accessing' }
GtLWorkSession >> resources [
	^ resources
]

{ #category : 'accessing' }
GtLWorkSession >> resources: aResources [
	resources := aResources
]

{ #category : 'operations' }
GtLWorkSession >> restoreAgainWhileRunningElsewhere [
	"An operation of another workbench image holds me until my journal says it ended: while one does, each probe reads my journal again (GtLWorkbenchMonitor>>#probe:)."

	self operationTarget runningElsewhere
		ifNotNil: [ self operationTarget
				forgetRestore;
				ensureRestored ]
]

{ #category : 'accessing' }
GtLWorkSession >> restoredProcesses [
	"What the image's startup found running evaluated code that its snapshot brought back (descriptions with name, priority and frames)."

	^ (self latestProbe ifNotNil: [ :theFacts | theFacts startupStatus ])
		ifNil: [ #() ]
		ifNotNil: [ :aStatus | aStatus restoredProcesses ]
]

{ #category : 'image processes' }
GtLWorkSession >> restoredProcessesIn: aState [
	^ self restoredProcesses
		select: [ :each | (each at: 'state' ifAbsent: [ 'running' ]) = aState ]
]

{ #category : 'image processes' }
GtLWorkSession >> resumeHeldProcesses [
	"The process the watchdog interrupted and the restored processes that were suspended run again: an operation on my target (GtLResumeHeldProcessesPlanner). Answers it."

	^ self submitOperation: #resumeHeldProcesses
]

{ #category : 'operations' }
GtLWorkSession >> retry [
	"Retry finishes an incomplete create up to a ready image. The agent is launched by hand afterwards: the create's prompt may never have been written."

	^ self submitOperation: #retry
]

{ #category : 'agent' }
GtLWorkSession >> runAt: aDateAndTime [
	"The run of my conversations that was live at aDateAndTime (started, not yet ended), or nil."

	aDateAndTime ifNil: [ ^ nil ].
	^ (agent conversations flatCollect: [ :each | each runs ])
		detect: [ :each | 
			each startedAt notNil
				and: [ each startedAt <= aDateAndTime
						and: [ each endedAt isNil or: [ aDateAndTime <= each endedAt ] ] ] ]
		ifNone: [ nil ]
]

{ #category : 'agent' }
GtLWorkSession >> runMode [
	"How my agent is launched; the null object GtLNoAgentRunMode when I have no agent."

	^ spec runModeOrNoAgent
]

{ #category : 'agent' }
GtLWorkSession >> runModeChoices [
	"Where the next start of my agent can run, as the form's choices of the run modes that have an agent, mine first: #terminal, #acp and a client's. None without an agent; refusalToRunIn: says which of them cannot run now."

	| theChoices aMine |
	spec agentKind ifNil: [ ^ #() ].
	aMine := self runMode formChoice.
	theChoices := GtLAgentRunMode agentFormChoices.
	^ ((theChoices includes: aMine) ifTrue: [ {aMine} ] ifFalse: [ #() ])
		, (theChoices copyWithout: aMine) asArray
]

{ #category : 'agent' }
GtLWorkSession >> runModeFor: aChoice [
	"The run mode a start in aChoice launches with: the record I kept of it, with its parameters such as the ACP adapter, else a new one."

	| aClass |
	aClass := (GtLAgentRunMode formChoiceClassAt: aChoice)
			ifNil: [ ^ self error: 'no run mode ' , aChoice printString ].
	^ (spec agent runModeOfType: aClass jsonType) ifNil: [ aClass new ]
]

{ #category : 'agent' }
GtLWorkSession >> runModeRefusalOf: aChoice [
	"nil, or a few words of the cause -> the reason, in the order of refusalToRunIn:."

	| aKind aMode aPhrase theProblems |
	aKind := spec agentKind ifNil: [ ^ 'no agent' -> self noAgentReason ].
	aChoice = self runMode formChoice ifTrue: [ ^ nil ].
	aPhrase := 'not ' , (GtLAgentRunMode runsInPhraseOf: aChoice).
	aMode := [ self runModeFor: aChoice ]
			on: Error
			do: [ :anError | ^ aPhrase -> anError messageText ].
	aMode hasAgent
		ifFalse: [ ^ aPhrase
				-> ('a work session keeps its agent: ' , aMode label
						, ' is not a run mode of an agent') ].
	self status noAgentRunRefusal
		ifNotNil: [ :aReason | 
			^ (GtLOperationCondition needsNoAgentRun shortRefusalIn: self status)
				-> ('where the agent runs cannot change now: ' , aReason) ].
	(aMode refusalToRun: aKind)
		ifNotNil: [ :aReason | ^ (aPhrase , ' for ' , aKind label) -> aReason ].
	theProblems := aMode problemsOfMcpServers: self mcpServers for: aKind.
	theProblems
		ifNotEmpty: [ ^ (self mcpServers
				detect: [ :each | (aMode problemsOfMcpServers: {each} for: aKind) notEmpty ]
				ifFound: [ :aServer | aPhrase , ': MCP server ' , aServer name ]
				ifNone: [ aPhrase , ': MCP servers' ]) -> theProblems first ].
	^ (aMode refusalToStartIn: self)
		ifNotNil: [ :aReason | 
			(aMode shortRefusalToStart
				ifNil: [ aPhrase ]
				ifNotNil: [ :aWords | aPhrase , ': ' , aWords ]) -> aReason ]
]

{ #category : 'views - support' }
GtLWorkSession >> runsInOverviewText [
	"Where the next start runs the agent, Terminal or ACP: the run mode it was last started in or set to (changeRunModeTo:)."

	^ (GtLAgentRunMode formChoiceClassAt: self runMode formChoice) formLabel
]

{ #category : 'image' }
GtLWorkSession >> runsOlderWorkbenchCode [
	"True when the image's last status says it runs (it neither quit nor failed) workbench code that reads an older session.json format than this workbench image writes for it: it cannot read its descriptor again until it restarts with code that reads it (it takes this workbench image's code; an image that keeps its own code reads it only once that code is newer). An image that crashed while ready counts as running: the side that writes nothing."

	| aStatus |
	aStatus := self imageController readStartupStatus ifNil: [ ^ false ].
	(aStatus isQuitting or: [ aStatus isFailed ]) ifTrue: [ ^ false ].
	^ (aStatus readsDescriptorFormat: GtLWorkSessionDescriptor currentFormatVersion)
		not
]

{ #category : 'operations' }
GtLWorkSession >> sendPrompt: aString [
	^ self sendPrompt: aString runningIn: nil
]

{ #category : 'operations' }
GtLWorkSession >> sendPrompt: aString runningIn: aChoiceOrNil [
	"What sending a prompt to me means: continue the current conversation when it can be continued, starting my stopped image first (Start and continue); else start a new conversation, as the Chat's Send does, which needs my image running: with nothing to continue, a stopped image is not started, and the continue is refused (Continue the conversation refused, it needs Running). aChoiceOrNil names the run mode of this start, such as #acp, which stays mine (nil: mine); its plan then begins with the change. Refused with the reason when neither can run: I have no agent (the rule kind state), or a run of my agent is alive, or the run mode refuses."

	self hasAgent
		ifFalse: [ | anOperation |
			anOperation := self
					newOperation: #newConversation
					with: (GtLAgentLaunch newConversationWith: aString).
			^ submissions
				refuse: anOperation
				because: self noAgentReason
				by: (anOperation admissionRuleNamed: GtLWorkbench kindStateRuleName) ].
	(self status allows: #startAndContinue)
		ifTrue: [ ^ self
				submitOperation: #startAndContinue
				with: ((GtLAgentLaunch continueConversationWith: aString) runningIn: aChoiceOrNil) ].
	^ self
		launch: (((self promptLaunch ifNil: [ GtLAgentLaunch continueConversationWith: '' ])
				withPrompt: aString) runningIn: aChoiceOrNil)
]

{ #category : 'image' }
GtLWorkSession >> servicePorts [
	"The port of each service, by its name."

	| thePorts |
	thePorts := Dictionary new.
	services do: [ :each | thePorts at: each name put: each port ].
	^ thePorts
]

{ #category : 'accessing' }
GtLWorkSession >> services [
	^ services
]

{ #category : 'chat' }
GtLWorkSession >> sessionChat [
	"The chat of my current conversation as my Chat shows it: its transcript's, with the run of that conversation (chatRunOf:) and, for a transcript not read yet, my agent kind (GtLTranscript>>#chatShownWith:ofAgentKind:); before I have a transcript, a chat without turns, whose run says why."

	| aConversation aTranscript |
	aConversation := self agent currentConversation.
	aTranscript := aConversation ifNotNil: [ aConversation transcript ].
	aTranscript
		ifNil: [ ^ chatWithoutTranscript
				ifNil: [ chatWithoutTranscript := (GtLSessionChat on: GtLSessionEntries new)
							run: (self chatRunOf: nil);
							yourself ] ].
	^ aTranscript
		chatShownWith: (self chatRunOf: aConversation)
		ofAgentKind: spec agentKind
]

{ #category : 'creating' }
GtLWorkSession >> setName: aString created: aDateAndTime [
	name := aString.
	id := aString.
	created := aDateAndTime
]

{ #category : 'image' }
GtLWorkSession >> setServicePorts: thePorts [
	"The services named in thePorts get those ports, reserved for me: the undo of a reallocation."

	spec services
		do: [ :each | 
			thePorts
				at: each name
				ifPresent: [ :aPort | 
					each port: aPort.
					workbench portAllocator reserve: aPort for: name ] ].
	self writeDescriptor
]

{ #category : 'initialization' }
GtLWorkSession >> setWorkbench: aWorkbench spec: aSpec title: aString [
	workbench := aWorkbench.
	spec := aSpec.
	title := (aString isNil or: [ aString trimBoth isEmpty ]) ifFalse: [ aString ].
	appearance := aWorkbench palette nextAfterUsed: aWorkbench usedColorNames.
	agent := GtLWorkSessionAgent
			workSession: self
			conversations: OrderedCollection new.
	services := OrderedCollection new.
	problems := GtLWorkSessionProblems workSession: self.
	descriptorFile := GtLWorkSessionDescriptorFile workSession: self.
	mutex := Mutex new.
	probeLedger := GtLWorkSessionProbeLedger new.
	imageController := GtLWorkSessionImageController workSession: self.
	submissions := GtLWorkSessionSubmissions workSession: self
]

{ #category : 'agent' }
GtLWorkSession >> settingsRecordOf: anEntry [
	"The record of the agent folder that owns the entry's key (the configuration, a group, an agent image), else the one that would write it for this work session; nil without an agent folder."

	agentFolder ifNil: [ ^ nil ].
	^ (agentFolder records
		detect: [ :each | each ownsKey: anEntry keyText in: anEntry file ]
		ifNone: [ nil ]) ifNil: [ self configurationRecord ]
]

{ #category : 'monitoring' }
GtLWorkSession >> settleTheEndOf: anOperation by: aSettleBlock [
	"As background work of the workbench (GtLWorkbench>>#inBackground:named:noting:then:), so a block that waits or runs long never holds up the probe; an error is one of the monitor's errors."

	workbench
		inBackground: aSettleBlock
		named: 'GtL end of ' , anOperation label
		noting: 'settling the end of ' , anOperation label , ' failed: '
		then: [ :aValue | aValue ]
]

{ #category : 'agent' }
GtLWorkSession >> setupResult [
	^ setupResult
]

{ #category : 'views - support' }
GtLWorkSession >> setupTypeOverviewRows [
	"How the agent runs, and whether the workbench still offers its type: a work session keeps the type it was created with."

	^ (spec agentKind setupLongTextFor: spec in: workbench)
		ifNil: [ #() ]
		ifNotNil: [ :aText | 
			{GtLWorkSessionOverviewRow
					label: spec agentKind class setupRowLabel
					text: aText
					object: [ spec agentKind inspectableSetupFor: spec in: workbench ]} ]
]

{ #category : 'agent' }
GtLWorkSession >> sharedAgentFolderText [
	"'shared with a, b' while other work sessions use my agent folder, else empty."

	^ self otherWorkSessionsUsingAgentFolder
		ifEmpty: [ '' ]
		ifNotEmpty: [ :theOthers | 
			'shared with '
				, (', '
						join: ((theOthers collect: [ :each | each titleAndName ])
								asSortedCollection: [ :a :b | a <= b ])) ]
]

{ #category : 'agent' }
GtLWorkSession >> shortRefusalToRunIn: aChoice [
	"A few words of why the next start cannot run in aChoice, beside a disabled item: not through ACP: MCP server entra; nil when it can."

	^ (self runModeRefusalOf: aChoice) ifNotNil: [ :aRefusal | aRefusal key ]
]

{ #category : 'operations' }
GtLWorkSession >> shutdown [
	"Stops the agent when it runs, then the image, whatever state between them the work session is in; the folders stay."

	^ self submitOperation: #shutdown
]

{ #category : 'private - waiting' }
GtLWorkSession >> signalWaitTimedOutAfter: aDuration [
	| aStatus |
	aStatus := self status.
	^ GtLWaitTimedOut
		signal: 'timed out after ' , (GtLWaitFailed textOf: aDuration)
				, '; the work session is ' , aStatus label
				, (aStatus staleReason ifNil: [ '' ] ifNotNil: [ :aReason | ' (' , aReason , ')' ])
				, self lastOutcomeText
		lastSeen: aStatus
]

{ #category : 'accessing' }
GtLWorkSession >> spec [
	^ spec
]

{ #category : 'problems' }
GtLWorkSession >> specProblems [
	"A spec without its required strategies cannot run any operation: a descriptor problem, never Incomplete."

	spec isNil ifTrue: [ ^ #('the descriptor has no spec') ].
	spec imageSource isNil ifTrue: [ ^ #('the spec has no image source') ].
	(spec agentKind notNil and: [ spec runMode isNil ])
		ifTrue: [ ^ #('the spec has an agent kind but no run mode') ].
	^ #()
]

{ #category : 'operations' }
GtLWorkSession >> startImage [
	^ self submitOperation: #startImage
]

{ #category : 'operations' }
GtLWorkSession >> startMcpServer [
	"UD 8: one more MCP server in the running image, for example for a second conversation. The service and its startup step go into the spec, so the image starts it again after a restart."

	^ self submitOperation: #startMcpServer
]

{ #category : 'api' }
GtLWorkSession >> startWithAGtWindow [
	^ self submitOperation: #startWithAGtWindow
]

{ #category : 'accessing' }
GtLWorkSession >> startupFailure [
	^ GtLStartupFailure
		fromStatus: (self latestProbe startupStatus
				ifNil: [ (GtLStartupStatus readFromDirectory: self directory)
						ifNil: [ GtLStartupStatus new ] ])
]

{ #category : 'journal' }
GtLWorkSession >> stateLines [
	"The lines of my journal that no operation writes, and their baseline."

	^ stateLines ifNil: [ stateLines := GtLWorkSessionStateLines workSession: self ]
]

{ #category : 'status' }
GtLWorkSession >> status [
	^ (GtLWorkSessionStatus
		probe: self latestProbe
		busy: self busyOperation
		capabilities: self capabilities
		registry: workbench registry)
		staleBecause: probeLedger failure;
		yourself
]

{ #category : 'accessing' }
GtLWorkSession >> statusBadge [
	^ GtLStatusBadge fromStatus: self status activity: self activity
]

{ #category : 'operations' }
GtLWorkSession >> stopAgent [
	^ self submitOperation: #stopAgent
]

{ #category : 'operations' }
GtLWorkSession >> stopImage [
	^ self submitOperation: #stopImage
]

{ #category : 'operations' }
GtLWorkSession >> stopImageWithoutSaving [
	^ self submitOperation: #stopWithoutSaving
]

{ #category : 'chat' }
GtLWorkSession >> subagentCalls [
	"The tool calls of my current conversation that started a sub-agent (GtLSessionChatToolCall>>#startsSubagent)."

	^ self toolCalls select: [ :each | each startsSubagent ]
]

{ #category : 'chat' }
GtLWorkSession >> subagentTasks [
	"What each sub-agent of my current conversation was given to do, one per sub-agent: an Agent or Task call's one, each agent of a Workflow call (GtLSessionChatToolCall>>#subagentTasks); read under my chat's lock."

	^ self
		readChat: [ self subagentCalls flatCollect: [ :each | each subagentTasks ] ]
]

{ #category : 'accessing' }
GtLWorkSession >> submissions [
	^ submissions
]

{ #category : 'operations' }
GtLWorkSession >> submit: anOperation [
	"anOperation through my submissions, with no person confirming its plan (a script, an MCP tool, a click on an item that runs at once): a plan that needs a confirmation is refused, unless its planner allows it without one, as a Delete that loses no work (GtLOperationAdmission>>#confirmationRefusalOf:)."

	^ submissions submit: anOperation confirmed: nil
]

{ #category : 'operations' }
GtLWorkSession >> submitChild: aKey of: aParent losingAtMost: theShownLosses [
	"A child of aParent, an operation on the workbench target (Stop all, Delete unused): the plan of aKey made from fresh facts now, submitted through my submissions with aParent as its parent and its cause, so a cancel of aParent reaches it and the journals link them; whoever asked for aParent asked for it. A child that loses work runs only under a person's confirmation: theShownLosses are what aParent's step showed it would lose (GtLLoss, GtLPlan>>#losses), so aParent's plan needed its digest to run. The child is submitted with the digest of its own plan when that plan loses no more than theShownLosses, and refused before its submit, by the rule confirmation, with what it would lose beyond them otherwise. A step that showed no loss submits its child as any caller that cannot confirm (submit:): a Delete that loses no work runs, one that loses some is refused with what it would lose."

	| aPlan theUnshown |
	aPlan := (GtLWorkSessionMenuItem
			kind: (workbench registry kindAt: aKey)
			workSession: self) plan.
	aPlan isPending ifFalse: [ ^ aPlan ].
	aPlan
		requester: aParent requester
		cause: aParent id
		parent: aParent id.
	theShownLosses ifEmpty: [ ^ submissions submit: aPlan confirmed: nil ].
	theUnshown := aPlan plan losses
			reject: [ :each | theShownLosses includes: each ].
	theUnshown ifEmpty: [ ^ submissions submit: aPlan confirmed: aPlan plan digest ].
	^ submissions
		refuse: aPlan
		because: aPlan label , ' needs a confirmation: it would now lose '
				, ('; ' join: (theUnshown collect: [ :each | each text ]))
				, ', which the plan of ' , aParent label , ' did not show'
		by: (aPlan admissionRuleNamed: GtLOperationAdmission confirmationRuleName)
]

{ #category : 'operations' }
GtLWorkSession >> submitOperation: aKey [
	^ self
		submitOperation: aKey
		with: ((workbench registry kindAt: aKey) defaultArgumentsFor: self)
]

{ #category : 'operations' }
GtLWorkSession >> submitOperation: aKey with: theArguments [
	^ self submit: (self newOperation: aKey with: theArguments)
]

{ #category : 'image processes' }
GtLWorkSession >> suspendRestoredProcesses [
	"The processes that were running evaluated code when the image was saved stop, held for Resume or Terminate."

	^ self submitOperation: #suspendRestoredProcesses
]

{ #category : 'accessing' }
GtLWorkSession >> system [
	^ workbench system
]

{ #category : 'descriptor' }
GtLWorkSession >> take: aKey from: aDescriptorOnDisk [
	"The keys this object holds a value for; the others (format, id, name, created, unknown keys) the descriptor carries itself."

	aKey = 'title' ifTrue: [ ^ title := aDescriptorOnDisk title ].
	aKey = 'installation'
		ifTrue: [ ^ installation := GtLImageInstallation
					fromDictionary: aDescriptorOnDisk installation
					in: workbench layout ].
	aKey = 'lastOutcome'
		ifTrue: [ ^ lastOutcome := aDescriptorOnDisk lastOutcome
					ifNotNil: [ :aDictionary | aDictionary at: 'summary' ifAbsent: [ nil ] ] ].
	aKey = 'appearance'
		ifTrue: [ ^ aDescriptorOnDisk appearance
				ifNotNil: [ :anAppearance | appearance := GtLWorkSessionAppearance fromDictionary: anAppearance asDictionary ] ].
	aKey = 'portPlan' ifTrue: [ ^ portPlan := aDescriptorOnDisk portPlan ].
	aKey = 'setupResult' ifTrue: [ ^ setupResult := aDescriptorOnDisk setupResult ].
	aKey = 'startOperation'
		ifTrue: [ ^ imageController startOperation: aDescriptorOnDisk startOperation ].
	aKey = 'imageProcess'
		ifTrue: [ ^ imageController restoreFrom: aDescriptorOnDisk imageProcess ].
	aKey = 'spec'
		ifTrue: [ spec := GtLWorkSessionSpec fromDictionary: aDescriptorOnDisk spec asDictionary.
			^ services := (spec services
					collect: [ :each | GtLWorkSessionService spec: each ]) asOrderedCollection ]
]

{ #category : 'image processes' }
GtLWorkSession >> terminateHeldProcesses [
	^ self submitOperation: #terminateHeldProcesses
]

{ #category : 'accessing' }
GtLWorkSession >> title [
	"Precedence: the title the user typed, then the agent's (its rename, then its AI title), then the first prompt, then the name. Only the user's title is persisted as the title."

	title ifNotNil: [ ^ title ].
	agent currentConversation
		ifNotNil: [ :aConversation | 
			(aConversation title ifNil: [ '' ])
				ifNotEmpty: [ :anAgentTitle | ^ anAgentTitle ] ].
	agent firstPrompt
		ifNotNil: [ :aPrompt | ^ GtLWorkSessionRequest titleFromPrompt: aPrompt ].
	^ name ifNil: [ 'new work session' ]
]

{ #category : 'printing' }
GtLWorkSession >> titleAndName [
	"How texts for people name me: my title, then my name, so that two work sessions with one title are told apart; only my name when it is my title."

	| aTitle |
	name ifNil: [ ^ self title ].
	aTitle := self title.
	^ aTitle = name ifTrue: [ name ] ifFalse: [ aTitle , ' (' , name , ')' ]
]

{ #category : 'chat' }
GtLWorkSession >> toolCalls [
	"The tool calls of my current conversation, as its chat shows them (GtLSessionChatToolCall), in file order; empty without a conversation."

	| aChat |
	agent currentConversation ifNil: [ ^ #() ].
	aChat := self sessionChat.
	^ aChat critical: [ aChat toolCalls asArray ]
]

{ #category : 'mcp servers' }
GtLWorkSession >> toolCallsOfOutsideServers [
	"The tool calls of the current conversation whose MCP server is none the run they belong to gave the agent: a server of the agent's own configuration that was not turned off."

	^ (self toolCalls select: [ :each | self isOfAnOutsideServer: each ]) asArray
]

{ #category : 'accessing' }
GtLWorkSession >> turnsOf: aConversation [
	"aConversation's turns as the Timeline shows them: those of its chat; for my current conversation the chat my Chat shows, with the turn of a prompt its transcript does not show yet (GtLSessionChat>>#shownTurns)."

	| aChat |
	aConversation == agent currentConversation ifFalse: [ ^ aConversation turns ].
	aChat := self sessionChat.
	^ aChat critical: [ aChat shownTurns ]
]

{ #category : 'accessing' }
GtLWorkSession >> turnsOf: aConversation do: aBlock [
	"Evaluates aBlock with aConversation's turns (turnsOf:) under the lock of its chat, so that what aBlock reads of them (their calls, times, outcomes) is never read in the middle of a batch the monitor applies; answers what aBlock answers."

	| aChat |
	aChat := aConversation == agent currentConversation
			ifTrue: [ self sessionChat ]
			ifFalse: [ aConversation chat ].
	^ aChat critical: [ aBlock value: (self turnsOf: aConversation) ]
]

{ #category : 'api' }
GtLWorkSession >> updateImage [
	"Refresh, carrying the session's own work into the new image, then start the image again (GtLUpdateImagePlanner)."

	^ self submitOperation: #updateImage
]

{ #category : 'image' }
GtLWorkSession >> useAGtWindow [
	"From the next start on, the image runs with a GT VM and one marked world."

	GtLWindowChoice gtWindow applyTo: spec image.
	self writeDescriptor.
	self announceAspect: #settings
]

{ #category : 'agent' }
GtLWorkSession >> useRunMode: aRunMode [
	"From the next launch on my agent runs in aRunMode; the run mode it replaces is kept with its parameters (GtLAgentSpec>>#useRunMode:). Only the step of Change where the agent runs calls me (GtLChangeRunModeAction)."

	spec agent useRunMode: aRunMode.
	self writeDescriptor.
	self announceAspect: #runMode
]

{ #category : 'accessing' }
GtLWorkSession >> userTitle [
	^ title
]

{ #category : 'accessing' }
GtLWorkSession >> versionComparison [
	"A release zip has no gtoolkit.yaml: the release recorded at provisioning stands in for it."
	^ GtLVersionComparison
		agentImage: (installation
				ifNotNil: [ :anInstallation | 
					(GtLInstallationVersion of: anInstallation directory) release
						ifNil: [ anInstallation version ] ])
		workbenchImage: workbench workbenchImageVersion release
]

{ #category : 'private - waiting' }
GtLWorkSession >> waitForTheEndOf: anOperation until: aDeadline [
	"Whether anOperation's end was settled before aDeadline (its whenEnded: blocks ran), through the one timed wait for ends (GtLOperationEnvironment>>#waitForTheEndsOf:within:); one that another workbench image runs is not followed."

	(anOperation isEndSettled or: [ anOperation isRunningElsewhere ])
		ifTrue: [ ^ true ].
	^ workbench operationEnvironment
		waitForTheEndsOf: {anOperation}
		within: (aDeadline - DateAndTime now max: 0 seconds)
]

{ #category : 'waiting' }
GtLWorkSession >> waitUntilAgentState: anAgentState within: aDuration [
	"For instance #waitingForYou: the agent finished its task, and lastAnswer has its answer; answers my status then (waitUntilState:agentState:within:)."

	^ self
		waitUntilState: nil
		agentState: anAgentState
		within: aDuration
]

{ #category : 'waiting' }
GtLWorkSession >> waitUntilState: aStateKeyOrNil agentState: anAgentStateOrNil within: aDuration [
	"Blocks until I am in that state and my agent in that agent state (GtLWorkSessionStatus>>#isInState:agentState:), and answers my status then. It first waits for the operation it follows (followedOperation) until its whenEnded: blocks would run, so the status it tests shows that operation's effect; it tests only a status the monitor refreshed (GtLWorkSessionStatus>>#isStale). Signals GtLWaitFailed at once for a target that can never come (an unknown key, an agent state of a work session without an agent, a deleted work session, the UI process) and as soon as it can no longer come, and GtLWaitTimedOut after aDuration. My status follows the monitor's probes, so my workbench is activated (GtLWorkbenchActivation class>>#workbench, #activate:)."

	| aDeadline aFollowed aReason isReached |
	(self refusalToWaitUntilState: aStateKeyOrNil agentState: anAgentStateOrNil)
		ifNotNil: [ :aRefusal | ^ GtLWaitFailed signal: aRefusal lastSeen: self status ].
	aDeadline := DateAndTime now + aDuration.
	aFollowed := self followedOperation.
	(aFollowed isNil or: [ self waitForTheEndOf: aFollowed until: aDeadline ])
		ifFalse: [ ^ self signalWaitTimedOutAfter: aDuration ].
	isReached := workbench system poller
			waitUntil: [ (self status
					in: [ :aStatus | 
						aStatus isStale not
							and: [ aStatus isInState: aStateKeyOrNil agentState: anAgentStateOrNil ] ])
					or: [ (aReason := self
								reasonNotToReachState: aStateKeyOrNil
								agentState: anAgentStateOrNil
								following: aFollowed) notNil ] ]
			timeout: (aDeadline - DateAndTime now max: 0 seconds).
	isReached ifFalse: [ ^ self signalWaitTimedOutAfter: aDuration ].
	aReason
		ifNotNil: [ ^ GtLWaitFailed
				signal: 'the work session cannot reach '
						, (aStateKeyOrNil ifNil: [ anAgentStateOrNil ]) asString , ': ' , aReason
				lastSeen: self status ].
	^ self status
]

{ #category : 'waiting' }
GtLWorkSession >> waitUntilState: aStateKey within: aDuration [
	"For instance #running after startImage, #stopped after shutdown; answers my status then (waitUntilState:agentState:within:)."

	^ self
		waitUntilState: aStateKey
		agentState: nil
		within: aDuration
]

{ #category : 'gt-extensions' }
GtLWorkSession >> workRows [
	"The rows of the Work view: where the own work is kept, and what each plan that may lose it says now."

	| theRows |
	theRows := OrderedCollection new.
	(installation notNil and: [ installation directory notNil ])
		ifTrue: [ | aStores |
			aStores := GtLWorkSessionEpiceaStores of: self.
			theRows
				add: {'Own Epicea changes'.
						[ aStores entries size printString , ' after the baselines of '
							, aStores baselines size printString , ' VM sessions' ]
							on: Error
							do: [ :anError | 'cannot be read now: ' , anError messageText asString ].
						aStores};
				add: {'Unsaved since the latest start'.
						(GtLUnsavedWork workSession: self) ownEntriesText.
						GtLUnsavedWork workSession: self} ].
	directory
		ifNotNil: [ | aSent |
			aSent := GtLSentChanges in: directory.
			theRows
				add: {'Files replayed at every start'.
						(aSent files size printString , ' file'
							, (aSent files size = 1 ifTrue: [ '' ] ifFalse: [ 's' ])).
						aSent} ].
	#(#stopImage #stopWithoutSaving #killImage #delete)
		do: [ :aKey | theRows add: (self lossRowOf: aKey) ].
	^ theRows asArray
]

{ #category : 'status' }
GtLWorkSession >> workSessionsLinkingInto: aDirectory [
	^ workbench workSessions
		select: [ :each | 
			each ~~ self
				and: [ each spec imageSource notNil
						and: [ each spec imageSource isResolved
								and: [ each spec imageSource linksInto: aDirectory for: each ] ] ] ]
]

{ #category : 'accessing' }
GtLWorkSession >> workbench [
	^ workbench
]

{ #category : 'chat' }
GtLWorkSession >> workingTurn [
	"The turn of my Chat's chat the agent works on, or nil (GtLWorkSessionChatRun>>#workingTurnIn:)."

	| aChat |
	aChat := self sessionChat.
	^ aChat critical: [ aChat run workingTurnIn: aChat ]
]

{ #category : 'descriptor' }
GtLWorkSession >> writeDescriptor [
	"The lease holder is the only writer of session.json, under the work session's mutex: a read-modify-write that merges per key what another writer persisted meanwhile (GtLWorkSessionDescriptorFile>>#write). The write's returns are in the file's write, not inside the critical: block."

	^ self critical: [ descriptorFile write ]
]

{ #category : 'creating' }
GtLWorkSession >> writeDescriptorIn: aMadeDirectory thenMoveTo: aDirectory [
	"My first session.json, written in the folder Create made under creating, which is then renamed to aDirectory. aDirectory becomes my folder only once the rename succeeded: a folder of that name made meanwhile is never mine."

	directory := aMadeDirectory.
	self writeDescriptor.
	self system host ensureFolder: aDirectory parent.
	[ self system host rename: aMadeDirectory to: aDirectory ]
		on: FileExists
		do: [ :anError | 
			self
				error: 'the session folder ' , name , ' exists already, made while Create made it' ].
	directory := aDirectory.
	descriptorFile movedTo: aDirectory
]

{ #category : 'persisting' }
GtLWorkSession >> writeDescriptorUnlessReadOnly [
	"What the monitor observes outside an operation is persisted under my mutex unless session.json is read-only (GtLWorkSessionDescriptorFile>>#writeUnlessReadOnly)."

	^ self critical: [ descriptorFile writeUnlessReadOnly ]
]

{ #category : 'descriptor' }
GtLWorkSession >> writeTitle: aTitle [
	"Rename's effect (GtLRenameWorkSessionAction): the user's title, persisted."

	title := aTitle.
	self writeDescriptor.
	self announceAspect: #title
]
