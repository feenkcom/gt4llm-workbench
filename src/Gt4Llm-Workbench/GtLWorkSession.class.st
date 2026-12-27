"
I am one work session of a workbench: one task with its own agent image and, usually, its own coding agent.

I am one row of the workbench's list, identified by my folder under the root's `sessions/`. I am made from a resolved spec ({{gtClass:GtLWorkSessionSpec}}) at Create, and read back from my descriptor, `session.json` ({{gtClass:GtLWorkSessionDescriptor}}), at every scan. I hold my image's installation and its controller ({{gtClass:GtLImageController}}), my services ({{gtClass:GtLWorkSessionService}}), my agent part with its conversations and runs ({{gtClass:GtLWorkSessionAgent}}), my queue of operations, the facts the monitor probed and my journal.

My folders:
- my session folder, `sessions/<name>/` under the root: my `session.json`, `journal.jsonl` and `logs/`;
- my installation, the GT image my agent image runs from, by default `image/` in my session folder ({{gtClass:GtLImageSource}} provides it);
- the agent folder, where the agent runs and reads its instructions, by default under the root's `agents/` ({{gtClass:GtLAgentFolderPolicy}});
- the agent's own folder, the Claude folder of Claude Code or the home of Codex, with its login and transcripts ({{gtClass:GtLAgentSetup}});
- the agent home, the home folder the agent runs with, by default that of the account the image runs as; `~` in a folder the user types means it.

How to use me:
- everything that changes me is an operation of a kind of the workbench's registry, submitted through my queue: {{gtMethod:GtLWorkSession>>#submitOperation:}}, or the messages that name one, such as startImage, shutdown, {{gtMethod:GtLWorkSession>>#sendPrompt:}} and delete; each answers the operation, never a remote result. My Menu items view says which kinds my state allows now, and why the others are refused;
- {{gtMethod:GtLWorkSession>>#status}} is derived from the facts the monitor cached ({{gtClass:GtLWorkSessionStatus}}); a script waits for a state with {{gtMethod:GtLWorkSession>>#waitUntilState:within:}};
- my title is the user's title, else the agent's (its rename, then its AI title), else the first prompt, else my name; only the user's title is persisted, set by {{gtMethod:GtLWorkSession>>#rename:}}.

My mutex is shared by my operations and the monitor, and my descriptor is written under it, merged per key with what another writer wrote ({{gtClass:GtLPersistedMerge}}). Destructive steps check fresh state themselves: when they run, they read the folders and processes again instead of trusting the facts the monitor cached. Once my folder went to the trash, nothing of mine is written any more.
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
		'descriptor',
		'descriptorReadProblem',
		'installation',
		'imageController',
		'services',
		'portPlan',
		'agentFolder',
		'agent',
		'appearance',
		'queue',
		'facts',
		'lastOutcome',
		'problems',
		'announcer',
		'setupResult',
		'resources',
		'directory',
		'mutex',
		'deletion',
		'descriptorStamp',
		'probesStarted',
		'endsAwaitingAProbe',
		'endsMutex',
		'probeFailure',
		'chat',
		'operationTarget',
		'stateLines',
		'lifecycleHookProblems',
		'failedHookActions',
		'readOwnMcpServers',
		'replacement'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'descriptor' }
GtLWorkSession class >> descriptorStampIn: aDirectory [
	"What tells a rescan that session.json changed since it was last read or written: its modification time and size, or nil without a file."

	| aFile |
	aFile := aDirectory / GtLWorkSessionDescriptor fileName.
	aFile exists ifFalse: [ ^ nil ].
	^ {aFile modificationTime.
		aFile size}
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
			put: {#continueFromStopped -> 'starts it with the agent'.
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
	^ (self
		newIn: aWorkbench
		spec: GtLWorkSessionSpec new
		title: aDirectory basename)
		setName: aDirectory basename created: nil;
		directory: aDirectory;
		addProblem: aString;
		yourself
]

{ #category : 'texts' }
GtLWorkSession class >> unreadableDescriptorText [
	"What the Chat and the composer of a work session whose session.json cannot be read both say first."

	^ 'The work session''s session.json cannot be read, so its agent and its conversation are not known'
]

{ #category : 'operations' }
GtLWorkSession >> acceptAsIsOf: anOperation [
	"Accept as is of anOperation (its pending undo is dropped, nothing runs), as an operation of mine to show and submit (repairOperation:)."

	^ self repairOperation: (anOperation acceptAsIsPlanOn: self operationTarget)
]

{ #category : 'accessing' }
GtLWorkSession >> activity [
	^ self currentConversation
		ifNotNil: [ :aConversation | aConversation activity ]
]

{ #category : 'views' }
GtLWorkSession >> activityOverviewRows [
	"Sub-agents only for an agent that has them (a sub-agents folder)."

	^ self activity
		ifNil: [ #() ]
		ifNotNil: [ :anActivity | 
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
					text: anActivity toolCallCount
					object: [ anActivity allToolCalls asArray ]}
				, ((spec agentKind notNil and: [ spec agentKind subAgentsFolder notNil ])
						ifTrue: [ {GtLWorkSessionOverviewRow
									label: 'Sub-agents'
									text: anActivity subagents size
									object: [ anActivity subagents asArray ]} ]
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
	spec services: (spec services copyWith: aServiceSpec).
	spec
		addStartupStepBeforeAgentConfiguration: (GtLStartMcpServerAction new
				serviceName: aServiceSpec name;
				yourself).
	aService := GtLWorkSessionService spec: aServiceSpec.
	services add: aService.
	self writeDescriptor.
	^ aService
]

{ #category : 'descriptor' }
GtLWorkSession >> addProblem: aString [
	problems add: aString
]

{ #category : 'agent' }
GtLWorkSession >> adoptAgentColorOf: aConversation [
	"The colour the agent of the current conversation took becomes the appearance's agent colour; default resets it. Answers whether the appearance changed."

	| aColor |
	(appearance isNil or: [ aConversation ~~ self currentConversation ])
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
	aStep := ((facts ifNotNil: [ :theFacts | theFacts imageStatus ])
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
GtLWorkSession >> agentHome [
	^ workbench agentHomeIn: self resolvedAgentEnvironment
]

{ #category : 'image' }
GtLWorkSession >> agentImageCode [
	"What the workbench image knows of the workbench code of the image: the status of its last start that ran, else what the image source says before a start."

	self imageController readImageStatus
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
	"What the Chat's composer offers in this state: a new conversation on each MCP service of the image that the agents get, and the continuation of the current conversation."

	| aStatus theChoices |
	workbench isReadOnly ifTrue: [ ^ #() ].
	aStatus := self status.
	theChoices := OrderedCollection new.
	(aStatus allows: #launchAgent)
		ifTrue: [ self offeredMcpServices
				ifEmpty: [ theChoices add: (GtLAgentLaunch newConversationWith: '') ]
				ifNotEmpty: [ :theServices | 
					theServices
						do: [ :each | 
							theChoices
								add: ((GtLAgentLaunch newConversationWith: '') onMcpServiceNamed: each name) ] ] ].
	(aStatus allows: #resumeAgent)
		ifTrue: [ theChoices add: (GtLAgentLaunch continueConversationWith: '') ].
	^ theChoices asArray
]

{ #category : 'views - support' }
GtLWorkSession >> agentOverviewRows [
	spec agentKind ifNil: [ ^ #() ].
	^ {GtLWorkSessionOverviewRow
			label: 'Agent'
			text: self status agentStateLabel
			object: [ agent ].
		GtLWorkSessionOverviewRow
			label: 'Conversations'
			text: self conversationsText
			object: [ agent ]} , self setupTypeOverviewRows , self originOverviewRows
		, {GtLWorkSessionOverviewRow
					label: 'Resume in a terminal'
					text: self resumeLine
					object: [ GtLResumeCommand workSession: self ].
				GtLWorkSessionOverviewRow
					label: 'Agent folder'
					text: (agentFolder ifNotNil: [ :aFolder | aFolder directory ])
					object: [ agentFolder ]}
]

{ #category : 'agent' }
GtLWorkSession >> agentSessionProperties [
	"What the header's second expander shows; nil without an agent that has settings of its own."

	(spec agentKind isNil or: [ spec agentKind settings isNil ]) ifTrue: [ ^ nil ].
	^ spec launchMode sessionPropertiesOf: self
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
GtLWorkSession >> answerPermission: aPermissionAnswer [
	^ self submitOperation: #answerPermission with: aPermissionAnswer
]

{ #category : 'api' }
GtLWorkSession >> answerPermission: anAnswer thenDo: aBlock [
	"aBlock gets the operation when it ends, however it ends, also when it is refused."

	| anOperation |
	anOperation := self newOperation: #answerPermission with: anAnswer.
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
	descriptor := aDescriptor.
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
	problems := (aDescriptor allProblems , theIdentityProblems , self specProblems)
			asOrderedCollection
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
		conversations: (self conversations collect: [ :each | each asDictionary ]);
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
		unknownKeysFrom: descriptor;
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

{ #category : 'agent' }
GtLWorkSession >> awaitsCapturedIdentity [
	"Whether my current run is alive and its conversation still waits for the id the agent gives it."

	^ self runAwaitingCapturedIdentity
		ifNil: [ false ]
		ifNotNil: [ :aRun | aRun hasEnded not ]
]

{ #category : 'deleting' }
GtLWorkSession >> beDeletedBy: aDeletion [
	"From the commit point of a Delete on (its move to trash, or the trash sweep's finish of it): my journal is never written again, even if a folder of its name comes back (GtLJournal>>#targetDeleted)."

	deletion := aDeletion.
	self journal targetDeleted
]

{ #category : 'steps' }
GtLWorkSession >> beginProvisioning: aStep [
	installation beginProvisioning.
	self writeDescriptor.
	aStep
		message: installation directory fullName , ' is incomplete until the last step'
]

{ #category : 'image' }
GtLWorkSession >> beginReplacingInstallationBy: anInstallation in: aStep [
	"A Refresh or Update provisions anInstallation in image.new: the steps of its operation see it (installationIn:), nothing else does."

	replacement := aStep operation -> anInstallation
]

{ #category : 'status' }
GtLWorkSession >> busyOperation [
	"What holds me: the operation the runner admitted on my target, or one read back from another workbench image that still runs on it there, or may (GtLTarget>>#runningElsewhere). Read without the runner's lock, as the monitor and the gates read it, so an action is not offered and then refused."

	^ queue current ifNil: [ self operationTarget runningElsewhere ]
]

{ #category : 'agent' }
GtLWorkSession >> callsText: theToolCalls of: anOwnServer [
	"How often the agent called anOwnServer, one of theToolCalls of outside servers (toolCallsOfOutsideServers), for the MCP servers view."

	| aCount |
	aCount := theToolCalls
			count: [ :each | 
				(GtLAgentOwnMcpServer normalizedName: each serverName)
					= anOwnServer normalizedName ].
	aCount = 0 ifTrue: [ ^ '' ].
	^ ' · called ' , aCount printString
		, (aCount = 1 ifTrue: [ ' time' ] ifFalse: [ ' times' ])
]

{ #category : 'api' }
GtLWorkSession >> cancel [
	^ queue current ifNotNil: [ :anOperation | anOperation cancel ]
]

{ #category : 'agent' }
GtLWorkSession >> capabilities [
	| aDictionary |
	aDictionary := Dictionary new.
	aDictionary addAll: self launchMode capabilities.
	aDictionary at: #hasConversation put: self currentConversation notNil.
	aDictionary
		at: #currentRunWaitsAfterStart
		put: (self currentRun
				ifNil: [ true ]
				ifNotNil: [ :aRun | aRun waitsForAPromptAfterStart ]).
	aDictionary at: #latestPromptInterrupted put: self isLatestPromptInterrupted.
	aDictionary at: #hasRuns put: agent hasRuns.
	aDictionary
		at: #lastLaunchFailed
		put: (self latestRun ifNil: [ false ] ifNotNil: [ :aRun | aRun hasFailed ]).
	aDictionary
		at: #ownsReplaceableImage
		put: (installation notNil and: [ installation isOwnedByWorkSession ]).
	aDictionary at: #hasWindowedVm put: spec vmMode = #interactive.
	aDictionary at: #endedCreation put: self endedCreationText.
	^ aDictionary
]

{ #category : 'agent' }
GtLWorkSession >> captureIdentity [
	"Called only by the monitor, under my mutex, while my current run awaits its id: the agent kind finds it in its own files; once found it is persisted at once, as a hook record's would be. Answers whether it found it, for the monitor to announce (GtLWorkbenchMonitor>>#announce:of:)."

	| aRun |
	aRun := self currentRun.
	^ (spec agentKind capturedIdentityOf: aRun in: self)
		ifNil: [ false ]
		ifNotNil: [ :anIdAndFile | 
			(self conversationOf: aRun)
				captureId: anIdAndFile key
				transcriptFile: anIdAndFile value.
			self isReadOnly ifFalse: [ self writeDescriptor ].
			true ]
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

{ #category : 'agent' }
GtLWorkSession >> changeClaudeSettings: aClaudeCodeSettings [
	"changeAgentSettings: for a work session of Claude Code only, as before there were other agents."

	self claudeAgentKind
		ifNil: [ ^ 'the agent of this work session is not Claude Code: it has no Claude settings' ].
	^ self changeAgentSettings: aClaudeCodeSettings
]

{ #category : 'code policy' }
GtLWorkSession >> changeCodePolicyTo: aCodePolicy [
	spec codePolicy: aCodePolicy specCopy.
	self writeDescriptor
]

{ #category : 'chat source' }
GtLWorkSession >> chat [
	"The view model of the current conversation as the Chat, the Timeline and the Last answer tab show it."

	^ chat ifNil: [ chat := GtLConversationChat on: self ]
]

{ #category : 'chat source' }
GtLWorkSession >> chatAgentText [
	^ self status agentLabel
]

{ #category : 'chat source' }
GtLWorkSession >> chatConversation [
	^ self currentConversation
]

{ #category : 'chat source' }
GtLWorkSession >> chatIsAgentWorking [
	^ self status isAgentWorking
]

{ #category : 'chat source' }
GtLWorkSession >> chatIsWaitingForPermission [
	^ self status agentState = #needsPermission
]

{ #category : 'chat source' }
GtLWorkSession >> chatNoAgentText [
	"Why I have no agent, as the Chat says it, or nil. A session.json that cannot be read says nothing of it: the composer below says why and what to do (imageRefusalTextIn:), so the Chat says only what it lacks, and the page says the sentence once."

	| aStatus |
	aStatus := self status.
	aStatus state key = #descriptorProblem
		ifTrue: [ ^ 'No conversation to show: the agent is not known.' ].
	^ (aStatus capability: #hasAgent)
		ifTrue: [ nil ]
		ifFalse: [ 'This work session has no agent, so it has no conversation.' ]
]

{ #category : 'chat source' }
GtLWorkSession >> chatNoAnswerText [
	^ self status noAnswerText
]

{ #category : 'chat source' }
GtLWorkSession >> chatNow [
	^ self now
]

{ #category : 'chat source' }
GtLWorkSession >> chatRun [
	^ self currentRun
]

{ #category : 'creating' }
GtLWorkSession >> chooseNameWith: aNamingPolicy title: aTitle in: aStep [
	"I am named before my folder is made, so every line of my Create from here on names me: a Create cut while it makes my folder is one of my operations, which Undo and Retry find. The name is free on disk and among the work sessions of my workbench, which another Create may have named and not made the folder of yet: the names are chosen one at a time."

	| aName |
	aStep environment runner
		critical: #chooseSessionName
		during: [ aName := aNamingPolicy
					folderNameFor: aTitle
					in: workbench layout
					environment: self environment
					taken: [ :each | workbench workSessions anySatisfy: [ :aWorkSession | aWorkSession ~~ self and: [ aWorkSession name = each ] ] ].
			self setName: aName created: self now ].
	aStep message: aName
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
	aRun := self runWithLaunchId: anAgentEvent launchId.
	aRun consume: anAgentEvent.
	anAgentEvent isStart
		ifTrue: [ aRun := agent
					captureStartOf: aRun
					from: anAgentEvent
					in: workbench layout ].
	(facts notNil and: [ aRun == self currentRun ])
		ifTrue: [ facts := facts withLatestAgentEvent: aRun latestEvent ].
	self isReadOnly ifFalse: [ self writeDescriptor ]
]

{ #category : 'agent' }
GtLWorkSession >> contextUsage [
	"How full the current conversation's context is: as the ACP session reports it, else as the transcript reports it with its window (Codex), else as the agent kind estimates it (GtLAgentKind>>#estimatedContextUsageOf:settings:); nil before the agent used any context."

	| anActivity |
	anActivity := self activity.
	((facts ifNotNil: [ :theFacts | theFacts agentLiveness ])
		ifNotNil: [ :aLiveness | aLiveness contextUsage ])
		ifNotNil: [ :aUsage | 
			^ aUsage
				activity: anActivity;
				yourself ].
	(anActivity isNil or: [ (anActivity contextSize ifNil: [ 0 ]) <= 0 ])
		ifTrue: [ ^ nil ].
	anActivity contextWindow
		ifNotNil: [ :aWindow | 
			^ (GtLContextUsage
				used: anActivity contextSize
				of: aWindow
				estimated: false
				from: 'the agent''s transcript')
				activity: anActivity;
				yourself ].
	^ (spec agentKind
		ifNotNil: [ :aKind | aKind estimatedContextUsageOf: anActivity settings: self runAgentSettings ])
		ifNotNil: [ :aUsage | 
			aUsage
				activity: anActivity;
				yourself ]
]

{ #category : 'api' }
GtLWorkSession >> continueConversationWith: aPrompt [
	^ self launch: (GtLAgentLaunch continueConversationWith: aPrompt)
]

{ #category : 'channel' }
GtLWorkSession >> controlChannel [
	^ imageController controlChannel
]

{ #category : 'channel' }
GtLWorkSession >> controlChannelKind [
	^ spec controlChannelKind ifNil: [ GtLPharoLinkChannelKind new ]
]

{ #category : 'agent' }
GtLWorkSession >> conversationOf: aRun [
	^ agent conversationOf: aRun
]

{ #category : 'agent' }
GtLWorkSession >> conversations [
	^ agent conversations
]

{ #category : 'agent' }
GtLWorkSession >> conversationsText [
	^ agent conversationsText
]

{ #category : 'creating' }
GtLWorkSession >> createFolderIn: aStep [
	"My folder, under the name I was given (chooseNameWith:title:in:). It is made exclusively under that name in the root's creating folder, gets its ports and its session.json there, and is then renamed to its place. Until that rename succeeded my folder is the one in creating: a folder of my name in the sessions folder, made meanwhile by someone else, fails the rename and Create (exists already), and the undo of the folder step removes only creating/<name>. A cut leaves no session folder without its descriptor, only the folder in creating, which the undo of the folder step or the next activation removes (GtLWorkbench>>#sweepCreatingFolders). When the ranges have no free port, the folder is removed, so nothing is left behind."

	| aDirectory aMade |
	name ifNil: [ self error: 'the work session has no name yet' ].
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
			aStep host deleteTree: aMade.
			anError pass ].
	directory := aDirectory.
	[ spec
		agentFolder: ((spec agentFolderPolicy ifNil: [ GtLNewAgentFolderPolicy new ])
				folderFor: aDirectory
				layout: workbench layout) fullName.
	services := (spec services
			collect: [ :each | GtLWorkSessionService spec: each ]) asOrderedCollection.
	installation := spec imageSource installationFor: self.
	agentFolder := spec agentKind
			ifNotNil: [ workbench agentFolderAt: spec agentFolder ] ]
		ensure: [ directory := aMade ].
	self writeDescriptorIn: aMade thenMoveTo: aDirectory.
	aStep message: aDirectory fullName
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

{ #category : 'agent' }
GtLWorkSession >> currentConversation [
	^ agent currentConversation
]

{ #category : 'accessing' }
GtLWorkSession >> currentMcpService [
	"The MCP service the agent of the current run was given; before any run, the one a new conversation reuses."

	^ (self currentRun
		ifNotNil: [ :aRun | 
			aRun mcpServiceNames
				detect: [ :each | (self mcpServiceNamed: each) notNil ]
				ifNone: [ nil ] ])
		ifNil: [ self mcpService ]
		ifNotNil: [ :aName | self mcpServiceNamed: aName ]
]

{ #category : 'agent' }
GtLWorkSession >> currentRun [
	^ agent currentRun
]

{ #category : 'operations' }
GtLWorkSession >> delete [
	^ self submitOperation: #delete
]

{ #category : 'actions' }
GtLWorkSession >> deleteUnlessItLosesWork [
	"Delete for a caller that cannot confirm (the workbench agent through MCP): its plan is made first, when it is submitted and before the runner's mutex, and a plan that would lose work that exists nowhere else is refused with what it would lose (GtLDeletePlanner>>#refusalWithoutConfirmationOf:)."

	| anOperation |
	anOperation := self newOperation: #delete with: nil.
	^ self queue
		submit: anOperation
		gate: [ (self status refusalReasonFor: #delete)
				ifNil: [ anOperation refusalWithoutConfirmation ] ]
]

{ #category : 'operations' }
GtLWorkSession >> deleteWithAgentFolder [
	^ self submitOperation: #deleteWithAgentFolder
]

{ #category : 'deleting' }
GtLWorkSession >> deletedReason [
	^ 'this work session was deleted'
]

{ #category : 'descriptor' }
GtLWorkSession >> descriptor [
	^ descriptor
]

{ #category : 'descriptor' }
GtLWorkSession >> descriptorJsonText [
	^ GtLAtomicFile jsonStringOf: descriptor asDictionary
]

{ #category : 'testing' }
GtLWorkSession >> descriptorNamesAnotherFolder [
	"A copied or renamed folder: its descriptor and status file are another folder's."

	^ descriptor notNil and: [ (self identityProblemsOf: descriptor) notEmpty ]
]

{ #category : 'descriptor' }
GtLWorkSession >> descriptorOnDisk [
	| aFile |
	aFile := self fileNamed: GtLWorkSessionDescriptor fileName.
	aFile exists ifFalse: [ ^ nil ].
	^ [ GtLWorkSessionDescriptor readFromDirectory: directory ]
		on: Error
		do: [ :anError | anError return: nil ]
]

{ #category : 'accessing' }
GtLWorkSession >> descriptorStamp [
	^ descriptorStamp
]

{ #category : 'accessing' }
GtLWorkSession >> descriptorStamp: aStamp [
	descriptorStamp := aStamp
]

{ #category : 'descriptor' }
GtLWorkSession >> descriptorTurnedUnreadable: aProblem [
	"A known row keeps its last spec, facts and state; it shows the problem and writes no descriptor until the descriptor reads again. Without a stamp every scan reads it again."

	descriptorReadProblem := aProblem.
	descriptorStamp := nil.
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
	aCreate := queue history reversed
			detect: [ :each | each kindKey = #create ]
			ifNone: [ ^ nil ].
	(aCreate isCancelled or: [ aCreate isInterrupted ]) ifFalse: [ ^ nil ].
	aStep := aCreate steps
			detect: [ :each | #(#cancelled #interrupted) includes: each state ]
			ifNone: [ nil ].
	^ 'creation ' , aCreate state
		, (aStep ifNil: [ '' ] ifNotNil: [ ' at ' , aStep label ])
]

{ #category : 'private - probes' }
GtLWorkSession >> endsAwaitingAProbe [
	^ endsAwaitingAProbe ifNil: [ endsAwaitingAProbe := OrderedCollection new ]
]

{ #category : 'private - probes' }
GtLWorkSession >> endsMutex [
	"Made here only for a work session an earlier version of this code made. No message is sent between the test and the assignment, so no other process runs in between and two processes cannot make two mutexes."

	| aMutex |
	endsMutex ifNotNil: [ ^ endsMutex ].
	aMutex := Mutex new.
	^ endsMutex ifNil: [ endsMutex := aMutex ]
]

{ #category : 'operations' }
GtLWorkSession >> ensureReplayAtStart: aStep [
	self replaysSentChangesAtStart ifTrue: [ ^ self ].
	spec startupSteps addFirst: GtLApplySentChangesAction new.
	self writeDescriptor.
	aStep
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
	spec services: (spec services copyWith: aServiceSpec).
	aService := GtLWorkSessionService spec: aServiceSpec.
	services add: aService.
	^ aService
]

{ #category : 'accessing' }
GtLWorkSession >> environment [
	^ workbench environment
]

{ #category : 'accessing' }
GtLWorkSession >> facts [
	^ facts
]

{ #category : 'accessing' }
GtLWorkSession >> facts: aFacts [
	"Facts the monitor read: my status is no longer stale."

	facts := aFacts.
	probeFailure := nil
]

{ #category : 'private' }
GtLWorkSession >> failStepWithoutTheLease [
	"Outside an operation's step (the monitor, a view) a refused write is skipped as before; a step whose write is refused has not persisted its effect."

	(workbench mayWrite or: [ GtLCurrentStepRecord value isNil ])
		ifTrue: [ ^ self ].
	self error: 'session.json was not written (' , workbench readOnlyRefusal , ')'
]

{ #category : 'problems' }
GtLWorkSession >> failedHookActions [
	"The texts of the lifecycle hooks' actions that failed at #beforeStop in the latest operation that ran them: Stop went on without them (GtLWorkSessionPlanner class>>#bestEffortPoints)."

	^ failedHookActions ifNil: [ #() ]
]

{ #category : 'accessing' }
GtLWorkSession >> fileNamed: aString [
	^ self directory / aString
]

{ #category : 'agent' }
GtLWorkSession >> firstPrompt [
	^ agent firstPrompt
]

{ #category : 'creating' }
GtLWorkSession >> folderBeingMade [
	"Where Create makes my folder before it renames it to its place (createFolderIn:)."

	^ workbench layout creatingDirectory / name
]

{ #category : 'private - waiting' }
GtLWorkSession >> followedOperation [
	"What a wait follows: the operation in flight, or else the last one submitted while its end is not told yet. An operation whose end was told already, a refusal or a failure included, is not followed: it never decides a later wait."

	^ (queue current ifNil: [ queue lastOperation ])
		ifNotNil: [ :anOperation | anOperation isEndTold ifFalse: [ anOperation ] ]
]

{ #category : 'descriptor' }
GtLWorkSession >> forgetDescriptorReadProblem [
	descriptorReadProblem ifNil: [ ^ self ].
	descriptorReadProblem := nil.
	self announceAspect: #status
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
	"A Create that leaves no row leaves no target either. Also for a Create stopped at an image start, which runs no end hook (GtLOperationQueue>>#submit:gate:)."

	anOperation leavesNoRow ifFalse: [ ^ self ].
	workbench catalog remove: self.
	anOperation target unregister
]

{ #category : 'actions' }
GtLWorkSession >> frequentMenuItems [
	"The toolbar's buttons: the allowed toolbar kinds a user asks for often; the lifecycle kinds are in the Lifecycle menu."

	^ self toolbarMenuItems reject: [ :each | each kind isLifecycleAction ]
]

{ #category : 'accessing' }
GtLWorkSession >> glanceStatus [
	^ GtLGlanceStatus fromStatus: self status activity: self activity
]

{ #category : 'actions' }
GtLWorkSession >> gtActionsDropdownFor: anAction [
	<gtAction>
	^ anAction dropdown
		label: 'Actions';
		tooltip: 'Work session actions besides the Lifecycle menu: the agent, the worlds, the folders, the resume line and the journal';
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
		menuDisable: [ queue current isNil ];
		menuItemPreview: [ queue current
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
	"The elements follow the chat model (GtLConversationChat) themselves: a view update would rebuild every turn and lose the scroll position. The tab's content element is the GtLWorkSessionChatElement the toggle switches; the tab makes the toggle again each time it is selected, and the toggle is set to the mode the Chat shows once both are shown (GtLWorkSessionChatElement class>>#showModeOfTheChatIn:in:)."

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
GtLWorkSession >> gtChatModelFor: aView [
	<gtView>
	^ aView forward
		title: 'Chat model';
		priority: 58;
		question: 'How is the Chat computed: which conversation and run does it show, which turn does the agent work on and why, how many turns in which states, and what is the last answer? The chat''s Turns view lists each turn with its state and why.';
		object: [ self chat ];
		view: #gtOverviewFor:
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
		items: [ self conversations reversed ];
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
		menuDisable: [ self resumeLine isNil ];
		menuItemPreview: [ self resumeLine ifNil: [ 'no conversation to resume' ] ifNotNil: [ '' ] ];
		action: [ :anElement | Clipboard clipboardText: self resumeLine ]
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
	^ aView textEditor
		title: 'Descriptor';
		updateWhen: GtLWorkSessionChanged in: [ self announcer ];
		priority: 64;
		question: 'What does session.json persist for this work session?';
		aptitude: BrGlamorousCodeEditorAptitude;
		styler: [ JSONParser gtStyler ];
		text: [ descriptor
				ifNil: [ 'No session.json yet: Create writes it after the session folder.' ]
				ifNotNil: [ self descriptorJsonText ] ];
		actionButtonIcon: BrGlamorousVectorIcons tree
			id: #'descriptor-inspect-json'
			tooltip: 'Inspect the parsed JSON (a dictionary)'
			action: [ :aButton | 
				descriptor
					ifNotNil: [ aButton phlow spawnObject: (STONJSON fromString: self descriptorJsonText) ] ];
		actionButtonIcon: BrGlamorousVectorIcons inspect
			id: #'descriptor-inspect-model'
			tooltip: 'Inspect the descriptor object behind the JSON'
			action: [ :aButton | descriptor ifNotNil: [ aButton phlow spawnObject: descriptor ] ];
		actionButtonLabel: 'Spec'
			tooltip: 'Inspect the spec the descriptor persists'
			action: [ :aButton | descriptor ifNotNil: [ aButton phlow spawnObject: descriptor spec ] ]
]

{ #category : 'views' }
GtLWorkSession >> gtEmptyState: aString for: aView [
	^ aView textEditor
		aptitude: BrGlamorousRegularEditorAptitude;
		text: (aString asRopedText italic foreground: Color gray)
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

{ #category : 'gt-extensions' }
GtLWorkSession >> gtFactsFor: aView [
	<gtView>
	^ aView forward
		title: 'Facts';
		updateWhen: GtLWorkSessionChanged in: [ self announcer ];
		priority: 60;
		question: 'What did the last probe observe, from which the state is derived?';
		object: [ self ];
		view: #gtFactsOrEmptyStateFor:
]

{ #category : 'views' }
GtLWorkSession >> gtFactsOrEmptyStateFor: aView [
	^ facts
		ifNil: [ self
				gtEmptyState: 'Not probed yet: the monitor probes the work session after each operation and on its tick.'
				for: aView ]
		ifNotNil: [ :theFacts | 
			aView forward
				object: theFacts;
				view: #gtFactsFor: ]
]

{ #category : 'views' }
GtLWorkSession >> gtInspectAgentFolderActionFor: anAction [
	<gtAction>
	^ anAction button
		target: GtLWorkSessionActionTarget;
		label: 'Inspect the agent folder';
		id: #'work-session-agent-folder';
		priority: 11;
		menuItemGroup: BrMenuItemGroupConfiguration inspection;
		menuDisable: [ agentFolder isNil or: [ agentFolder directory exists not ] ];
		menuItemPreview: [ agentFolder
				ifNil: [ 'no agent folder' ]
				ifNotNil: [ :aFolder | '' ] ];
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
		menuItemGroup: BrMenuItemGroupConfiguration inspection;
		menuDisable: [ directory isNil or: [ directory exists not ] ];
		menuItemPreview: [ directory
				ifNil: [ 'no folder yet' ]
				ifNotNil: [ :aDirectory | '' ] ];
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
		updateWhen: GtLConversationLastAnswerChanged in: [ self chat announcer ];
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
		tooltip: 'Start, stop, kill or shut down the image, refresh, update or delete';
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
	anOwnBlock := [ (spec agentKind isNil or: [ spec launchMode hasAgent not ])
			ifTrue: [ nil ]
			ifFalse: [ self shownOwnMcpServers ] ].
	aStatusBlock := [ :each :theOwn | 
		(each isKindOf: GtLAgentOwnMcpServer)
			ifTrue: [ theOwn
					statusOf: each
					given: (self mcpServers collect: [ :aServer | aServer serverNameIn: self ])
					turningOff: spec agentKind mcpDelivery turnsOffItsOwnServers
					strict: (spec agentKind mcpDelivery isStrict
							and: [ (self currentRun notNil and: [ self currentRun isNotStrict ]) not ]) ]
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
												, (self callsText: theOutside of: each)) ] ]) ];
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
			action: [ :aButton | self readOwnMcpServersAgainInBackground ]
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
		menuItemGroup: BrMenuItemGroupConfiguration inspection;
		menuItemPreview: [ self journal file
				ifNil: [ 'no folder yet' ]
				ifNotNil: [ :aFile | '' ] ];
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
				facts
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
		question: 'How many conversations did this work session have, who worked when (runs, turns, tool calls, sub-agents), and for how long?';
		stencil: [ GtLTimelineElement new workSession: self ]
]

{ #category : 'gt-extensions' }
GtLWorkSession >> gtWorkFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Work';
		priority: 16;
		question: 'What own work does this session have, where is it kept, and what would Stop image, Kill image or Delete lose now?';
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

	^ self launchMode hasAgent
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

	^ self imageProcess notNil and: [ facts isNil or: [ facts imageAlive ] ]
]

{ #category : 'creating' }
GtLWorkSession >> hasOwnFolder [
	"Whether I hold my folder as my own: Create made it (createFolderIn:; under creating until its rename succeeded), or I was read from its session.json. A folder of my name that I do not hold, such as one a user made meanwhile, is never mine to remove."

	^ directory notNil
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

{ #category : 'image' }
GtLWorkSession >> imageCommand [
	^ imageController imageCommand
]

{ #category : 'accessing' }
GtLWorkSession >> imageController [
	^ imageController
]

{ #category : 'image' }
GtLWorkSession >> imageEnded [
	services do: [ :each | each boundPort: nil ].
	workbench portAllocator releaseAllOf: name.
	(self isPersisted and: [ self isReadOnly not ])
		ifTrue: [ self writeDescriptor ]
]

{ #category : 'image' }
GtLWorkSession >> imageIdentity [
	^ imageController identity
]

{ #category : 'accessing' }
GtLWorkSession >> imagePlayground [
	^ GtLImagePlayground workSession: self
]

{ #category : 'accessing' }
GtLWorkSession >> imageProcess [
	^ imageController imageProcess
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

{ #category : 'agent' }
GtLWorkSession >> imageToolCallFor: anAgentToolCall [
	^ GtLImageToolCall forToolCall: anAgentToolCall in: self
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
GtLWorkSession >> installationIn: aStep [
	"The installation aStep provisions: the new image a Refresh or Update provisions in image.new for its own operation until its swap, else my installation. Only that operation's steps see the new image; my installation changes at the swap (commitReplacementBy:)."

	^ (self replacement notNil
		and: [ aStep notNil and: [ replacement key == aStep operation ] ])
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
	(self imageProcess isNil or: [ self imageProcess identity isNil ])
		ifTrue: [ ^ nil ].
	aReport := GtLInterruptedProcess readFromDirectory: self directory.
	^ (aReport notNil
		and: [ aReport vmSessionId = self imageProcess identity vmSessionId ])
		ifTrue: [ aReport ]
		ifFalse: [ nil ]
]

{ #category : 'agent' }
GtLWorkSession >> isAgentRunAlive [
	^ agent isRunAlive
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

{ #category : 'agent' }
GtLWorkSession >> isLatestPromptInterrupted [
	"Whether the user interrupted the transcript's turn of the current run's latest prompt (an interrupt record after that prompt): the agent waits for the user, also when no hook says so (Claude Code runs none on an interrupt)."

	| aRun aConversation aTurn |
	aRun := self currentRun ifNil: [ ^ false ].
	aConversation := (self conversationOf: aRun) ifNil: [ ^ false ].
	aTurn := aConversation transcript
			critical: [ aConversation activity turns
					ifEmpty: [ nil ]
					ifNotEmpty: [ :theTurns | theTurns last ] ].
	aTurn ifNil: [ ^ false ].
	^ aTurn isInterrupted and: [ aRun isTurnOfLatestPrompt: aTurn ]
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

{ #category : 'testing' }
GtLWorkSession >> isReadOnly [
	^ descriptor notNil and: [ descriptor isReadOnly ]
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
	"journal.jsonl in my folder; nil while I have no folder yet (Create journals in the workbench target's journal)."

	^ self directory ifNotNil: [ :aDirectory | aDirectory / 'journal.jsonl' ]
]

{ #category : 'journal' }
GtLWorkSession >> journalRows [
	"The rows of my Journal view: the problems of my journal first, then its lines and those of my operations in the workbench target's journal (Create, Delete), newest first (the lines of my own journal first among lines of the same time, as the workbench's view orders them), each with the plan of its operation."

	| aTarget theReadings theLines theParentIds thePlans |
	aTarget := self operationTarget.
	theReadings := aTarget readings.
	theLines := OrderedCollection new.
	theReadings size > 1
		ifTrue: [ theParentIds := (theReadings first operations
					select: [ :each | each plan notNil and: [ each journaledTargetIds anySatisfy: [ :anId | aTarget ids includes: anId ] ] ])
					collect: [ :each | each events first operationId ] as: Set.
			theLines addAll: (theReadings first lines select: [ :each | theParentIds includes: (each at: 'operation' ifAbsent: [ nil ]) ]) ].
	theLines addAll: theReadings last lines.
	theLines := theLines reversed asArray
			sort: [ :a :b | (workbench timeOfJournalLine: a) >= (workbench timeOfJournalLine: b) ].
	thePlans := GtLWorkbenchJournalLineRow plansIn: theLines.
	^ ((theReadings last problems , self journal writeProblems)
		collect: [ :each | GtLWorkbenchJournalProblemRow journal: self journal text: each ])
		, (theLines
				collect: [ :each | 
					GtLWorkbenchJournalLineRow
						workSessionName: self name
						line: each
						plan: (thePlans at: (each at: 'operation' ifAbsent: [ nil ]) ifAbsent: [ nil ]) ])
]

{ #category : 'operations' }
GtLWorkSession >> killImage [
	"Only for an unresponsive or starting image whose identity (pid and start time) is confirmed alive: KILL to its process tree."

	^ self submitOperation: #killImage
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
	^ queue lastOperation
		ifNil: [ '' ]
		ifNotNil: [ :anOperation | '; last outcome: ' , anOperation summary ]
]

{ #category : 'accessing' }
GtLWorkSession >> lastUsed [
	"The last time the work session was used: its creation, a run's start or end, the agent's last activity."

	| theTimes |
	theTimes := OrderedCollection new.
	created ifNotNil: [ :aTime | theTimes add: aTime ].
	self conversations
		do: [ :aConversation | 
			aConversation runs
				do: [ :aRun | 
					aRun startedAt ifNotNil: [ :aTime | theTimes add: aTime ].
					aRun endedAt ifNotNil: [ :aTime | theTimes add: aTime ] ].
			aConversation activity lastActivity
				ifNotNil: [ :aTime | theTimes add: aTime ] ].
	^ theTimes ifEmpty: [ nil ] ifNotEmpty: [ theTimes max ]
]

{ #category : 'agent' }
GtLWorkSession >> latestRun [
	^ agent latestRun
]

{ #category : 'api' }
GtLWorkSession >> launch: anAgentLaunch [
	^ self submitOperation: anAgentLaunch operationKind with: anAgentLaunch
]

{ #category : 'api' }
GtLWorkSession >> launchAgent: aPrompt [
	^ self launch: (GtLAgentLaunch newConversationWith: aPrompt)
]

{ #category : 'api' }
GtLWorkSession >> launchAgent: aPrompt onMcpServiceNamed: aName [
	^ self
		launch: ((GtLAgentLaunch newConversationWith: aPrompt) onMcpServiceNamed: aName)
]

{ #category : 'agent' }
GtLWorkSession >> launchMode [
	"How my agent is launched; the null object GtLNoAgentLaunchMode when I have no agent."

	^ spec launchModeOrNoAgent
]

{ #category : 'image' }
GtLWorkSession >> lifecycleHookArguments [
	"The words the lifecycle hooks that read back add to the image's command line. A hook that signals adds none, and is a problem of my row."

	^ ((spec lifecycleHooks select: [ :each | each isResolved ])
		flatCollect: [ :aHook | 
			[ | theWords |
			theWords := (aHook imageArgumentsFor: self) asArray.
			self noteLifecycleHook: aHook answeredAt: #imageArguments.
			theWords ]
				on: Error
				do: [ :anError | 
					self
						noteLifecycleHookProblem: (GtLLifecycleHookProblem
								hook: aHook
								entry: #imageArguments
								message: anError messageText asString).
					anError return: #() ] ]) asArray
]

{ #category : 'problems' }
GtLWorkSession >> lifecycleHookProblems [
	"Where the lifecycle hooks and the pre-copy hooks of my spec add nothing (GtLLifecycleHookProblem): a record that does not read back (a client class that is not loaded), or a hook that signals when it is asked for its actions at a point (a pre-copy hook only at #beforeCopy), for its words on the image's command line or for the first prompt. They never refuse an operation (DEC-72): the plans and the command line leave them out, and they are problems of my row (rowProblems) and of the plans' basis. The hooks are asked once for a set of hook records, so a probe or a render of my row does not ask them again."

	| aKey |
	spec ifNil: [ ^ #() ].
	aKey := self lifecycleHookRecordsKey.
	(lifecycleHookProblems notNil and: [ lifecycleHookProblems key = aKey ])
		ifFalse: [ lifecycleHookProblems := aKey -> self askLifecycleHooks ].
	^ lifecycleHookProblems value
]

{ #category : 'problems' }
GtLWorkSession >> lifecycleHookRecordsKey [
	^ GtLJson
		write: {(spec lifecycleHooks collect: [ :each | each asSpecDictionary ]) asArray.
				(spec preCopyHooks collect: [ :each | each asSpecDictionary ]) asArray}
]

{ #category : 'actions' }
GtLWorkSession >> lifecycleMenuItems [
	"Every lifecycle kind, allowed now or not: the Lifecycle menu shows a refused one with its reason."

	^ self menuItems select: [ :each | each kind isLifecycleAction ]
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

{ #category : 'descriptor' }
GtLWorkSession >> mayWriteDescriptor [
	^ self isBeingDeleted not
		and: [ workbench mayWrite and: [ descriptorReadProblem isNil ] ]
]

{ #category : 'accessing' }
GtLWorkSession >> mcpConfigurationFileOf: aRun [
	^ self fileNamed: aRun mcpConfigurationFileName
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
	"One menu item per kind that a state can allow and a menu offers, allowed now or not: every such kind has an entry point. Create makes a new work session and is never an action of one; Rename and the held processes have views of their own."

	^ (workbench registry gatedKinds select: [ :each | each hasMenuItem ]) asArray
		collect: [ :each | GtLWorkSessionMenuItem kind: each workSession: self ]
]

{ #category : 'descriptor' }
GtLWorkSession >> mergeConversationsFrom: aDescriptorOnDisk [
	agent mergeConversationsFrom: aDescriptorOnDisk base: descriptor
]

{ #category : 'private' }
GtLWorkSession >> mergeKeysFrom: aDescriptorOnDisk [
	"Per key of the descriptor's dictionary: the value on disk wins unless this object changed it since it read its descriptor. The conversations merge one by one (mergeConversationsFrom:)."

	descriptor ifNil: [ ^ self ].
	((GtLPersistedMerge
		keysWhereDisk: aDescriptorOnDisk asDictionary
		changedOver: descriptor asDictionary
		mine: self asDescriptor asDictionary) copyWithout: 'conversations')
		do: [ :aKey | self take: aKey from: aDescriptorOnDisk ]
]

{ #category : 'descriptor' }
GtLWorkSession >> migrateDescriptorIfNeeded [
	"At a rescan, a migrated descriptor without problems is written back once (backed up first), unless its image runs workbench code that reads an older format: its next start loads this workbench image's code first. Any other write of the descriptor writes the current format at any time; such an image reads its descriptor again only to add a service, which GtLCheckImageCodeAction refuses until it restarts."

	(descriptor notNil
		and: [ descriptor isMigrated
				and: [ problems isEmpty and: [ self runsOlderWorkbenchCode not ] ] ])
		ifTrue: [ self writeDescriptor ]
]

{ #category : 'agent' }
GtLWorkSession >> moveSameSecondTurnEndAfterItsPrompt [
	"Called only by the monitor, under my mutex, after it consumed hook records or read the transcript: a whole turn within one second has its end recorded before its prompt (GtLAgentRun>>#moveSameSecondTurnEndAfterItsPromptIn:); once the transcript shows it, the end moves after the prompt, and is persisted. Answers whether it moved, for the monitor to announce (GtLWorkbenchMonitor>>#announce:of:)."

	| aRun aConversation |
	aRun := self currentRun ifNil: [ ^ false ].
	aConversation := (self conversationOf: aRun) ifNil: [ ^ false ].
	(aConversation transcript
		critical: [ aRun
				moveSameSecondTurnEndAfterItsPromptIn: aConversation activity turns asArray ])
		ifFalse: [ ^ false ].
	facts ifNotNil: [ facts := facts withLatestAgentEvent: aRun latestEvent ].
	self isReadOnly ifFalse: [ self writeDescriptor ].
	^ true
]

{ #category : 'accessing' }
GtLWorkSession >> name [
	^ name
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
	"An operation of the kind aKey that aPlanner, a GtLWorkSessionPlanner, plans for theArguments, asked by whoever this process says asks."

	^ (GtLWorkSessionOperation
		kindKey: aKey
		workSession: self
		planner: aPlanner
		arguments: theArguments)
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

{ #category : 'agent' }
GtLWorkSession >> noAgentReason [
	^ 'this work session has no agent'
]

{ #category : 'actions' }
GtLWorkSession >> nonLifecycleMenuItems [
	"The kinds the Lifecycle menu does not offer: the Actions menu shows these, so no kind is in both."

	^ self menuItems reject: [ :each | each kind isLifecycleAction ]
]

{ #category : 'problems' }
GtLWorkSession >> noteFailedHookActionsOf: anOperation [
	"After an operation that ran lifecycle hooks' actions at #beforeStop (its best-effort steps that undo nothing and that ran): those that failed are problems of my row, until an operation runs them again. An operation that ran none, such as a Stop cancelled before them or an Undo, leaves the list as it was. The list is held in memory only."

	| theRuns |
	theRuns := anOperation stepRuns
			select: [ :each | 
				each planStep isBestEffort
					and: [ each planStep undoes isNil and: [ #(#done #failed) includes: each state ] ] ].
	theRuns ifEmpty: [ ^ self ].
	failedHookActions := ((theRuns select: [ :each | each state = #failed ])
			collect: [ :each | 
				anOperation label , ': the lifecycle hook''s step '
					, each planStep label printString , ' failed, and ' , anOperation label
					, ' went on: ' , (each message ifNil: [ '' ]) asString ]) asArray
]

{ #category : 'problems' }
GtLWorkSession >> noteLifecycleHook: aHook answeredAt: anEntry [
	"A hook that answers again at anEntry is no problem there any more: a problem noted at a use lasts until that use answers again, or until the hook records change."

	| aProblem theProblems theKept |
	lifecycleHookProblems ifNil: [ ^ self ].
	theProblems := lifecycleHookProblems value.
	theProblems ifEmpty: [ ^ self ].
	aProblem := GtLLifecycleHookProblem
			hook: aHook
			entry: anEntry
			message: ''.
	theKept := theProblems reject: [ :each | each isSameAs: aProblem ].
	theKept size = theProblems size ifTrue: [ ^ self ].
	lifecycleHookProblems := lifecycleHookProblems key -> theKept asArray
]

{ #category : 'problems' }
GtLWorkSession >> noteLifecycleHookProblem: aProblem [
	"A hook signalled where the hooks were asked before without a problem (its answer depends on more than its record): it is a problem from now on."

	| theProblems |
	theProblems := self lifecycleHookProblems.
	(theProblems anySatisfy: [ :each | each isSameAs: aProblem ])
		ifTrue: [ ^ self ].
	lifecycleHookProblems := lifecycleHookProblems key
			-> (theProblems copyWith: aProblem)
]

{ #category : 'image' }
GtLWorkSession >> noteService: aName boundOn: aPort [
	"A service the agent image started after its startup, on the port it bound."

	self adoptBoundPorts: {aName -> aPort} asDictionary.
	self writeDescriptor
]

{ #category : 'accessing' }
GtLWorkSession >> now [
	^ workbench environment now
]

{ #category : 'accessing' }
GtLWorkSession >> nowDisplayText [
	"nowText as the views show it, never empty: while the agent works on its first turn, that it waits for the first answer; else a dash."

	^ self nowText
		ifEmpty: [ self status isAgentWorking
				ifTrue: [ 'waiting for the first answer' ]
				ifFalse: [ '—' ] ]
]

{ #category : 'accessing' }
GtLWorkSession >> nowText [
	^ self chat nowText
]

{ #category : 'accessing' }
GtLWorkSession >> nowTextWithoutAnswer [
	^ self chat nowTextWithoutAnswer
]

{ #category : 'journal' }
GtLWorkSession >> observations [
	^ self stateLines observations
]

{ #category : 'journal' }
GtLWorkSession >> observeState [
	"After a probe: a change of state no operation made goes to the journal. Not while an operation runs, checked under my mutex."

	self isBeingDeleted ifTrue: [ ^ nil ].
	^ self critical: [ queue current ifNil: [ self stateLines observe: self status state key ] ]
]

{ #category : 'accessing' }
GtLWorkSession >> offeredMcpServices [
	"The image's MCP services the agents get: a launch chooses one of them."

	^ self mcpServices
		reject: [ :each | spec disabledMcpServices includes: each name ]
]

{ #category : 'api' }
GtLWorkSession >> openAGtWindow [
	^ self submitOperation: #openWorld
]

{ #category : 'private - operations' }
GtLWorkSession >> operationEnded: anOperation thenDo: aTellBlock [
	"The end hook of my target (GtLWorkSessionTarget), once the runner released anOperation: the descriptor keeps the last outcome for the next workbench image, a lifecycle hook's action that failed at #beforeStop is a problem of my row, and the state the operation left becomes the journal's baseline at that probe. aTellBlock tells anOperation's whenEnded: blocks after the probe that follows (probeEnded:), so they read a status that shows its effect; at once when no probe follows. A Create that leaves no row leaves no target either."

	lastOutcome := anOperation summary.
	self noteFailedHookActionsOf: anOperation.
	self stateLines operationEnded.
	anOperation leavesNoRow
		ifTrue: [ self forgetTheRowLeftBy: anOperation.
			^ aTellBlock value ].
	self isProbedAfterAnEnd
		ifTrue: [ self tellAfterTheNextProbe: anOperation then: aTellBlock ]
		ifFalse: [ aTellBlock value ].
	self persistAndProbe.
	self announceAspect: #status
]

{ #category : 'operations' }
GtLWorkSession >> operationTarget [
	"What the runner of the workbench admits my operations on: one at a time, judged by my epoch. Made before Create names me, it takes my id once nothing holds it (GtLWorkSessionTarget>>#followWorkSessionId)."

	operationTarget ifNil: [ ^ operationTarget := GtLWorkSessionTarget workSession: self ].
	operationTarget followWorkSessionId.
	^ operationTarget

]

{ #category : 'journal' }
GtLWorkSession >> operations [
	"The operations my journals hold (read back, or the live ones), then those of this workbench image that they do not: an operation is listed once, by its id. My target restores first (GtLTarget>>#ensureRestored, once per VM session), so the runner's index knows the repairs my journals hold, and an operation read back says that it was repaired from the first time it is shown."

	| theLiveIds |
	self operationTarget ensureRestored.
	theLiveIds := (queue history collect: [ :each | each id ]) asSet.
	^ ((self operationTarget operations reject: [ :each | theLiveIds includes: each id ]) , queue history) asArray
]

{ #category : 'views - support' }
GtLWorkSession >> originOverviewRows [
	^ (self currentConversation ifNotNil: [ :aConversation | aConversation origin ])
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

{ #category : 'delete' }
GtLWorkSession >> otherWorkSessionsUsingAgentFolder [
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
			value: [ self descriptor ].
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
					value: 'Profile'
					value: spec profileName
					value: [ spec ].
				aRow
					value: 'Last outcome'
					value: lastOutcome
					value: [ queue lastOperation ifNil: [ lastOutcome ] ]}
]

{ #category : 'operations' }
GtLWorkSession >> ownedProcessesStoppedBy: anOperation [
	imageController forgetDeadProcess
]

{ #category : 'api' }
GtLWorkSession >> pendingRequestsThen: aBlock [
	"The permission requests and questions my agent waits for and the workbench can answer (GtLPendingPermission, GtLPendingQuestion), read through the workbench's scheduler, never blocking the caller: aBlock gets them and nil, or none and why (this work session has no agent, the launch mode answers none)."

	^ self launchMode readPendingRequestsIn: self then: aBlock
]

{ #category : 'private - operations' }
GtLWorkSession >> persistAndProbe [
	"The fresh probe runs in the monitor's background process, not in the operation's: only the monitor probes."

	self isProbedAfterAnEnd ifFalse: [ ^ self ].
	[ self writeDescriptor ]
		on: Error
		do: [ :anError | self addProblem: 'last outcome not persisted: ' , anError messageText asString ].
	workbench monitor probeInBackground: self
]

{ #category : 'agent' }
GtLWorkSession >> persistSetupResult: aString [
	"What the setup of a lifecycle hook answered, in session.json: a later operation's plan reads it as a fact."

	setupResult := aString.
	self writeDescriptor
]

{ #category : 'operations' }
GtLWorkSession >> planAgainOf: anOperation [
	"anOperation's kind planned again from fresh facts, as an operation of mine to show and submit (repairOperation:)."

	^ self repairOperation: (anOperation planAgainOn: self operationTarget)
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
GtLWorkSession >> prepareAgentFolder: aStep [
	aStep message: (agentFolder prepareFor: self)
]

{ #category : 'printing' }
GtLWorkSession >> printOn: aStream [
	aStream
		nextPutAll: (name ifNil: [ 'new work session' ]);
		nextPutAll: ' · ';
		nextPutAll: self status label
]

{ #category : 'private - probes' }
GtLWorkSession >> probeEnded: aProbeNumber [
	"The operations that ended before this probe started see their effect in my status now."

	| theTold |
	theTold := self endsMutex
			critical: [ | them |
				them := self endsAwaitingAProbe
						select: [ :each | each value < aProbeNumber ].
				self endsAwaitingAProbe
					removeAllSuchThat: [ :each | each value < aProbeNumber ].
				them ].
	theTold do: [ :each | self tellTheEndOf: each key key by: each key value ]
]

{ #category : 'private - probes' }
GtLWorkSession >> probeFailed: aString [
	probeFailure := aString
]

{ #category : 'private - probes' }
GtLWorkSession >> probeStarted [
	"The monitor starts probing me; answers the number of this probe."

	^ self endsMutex critical: [ probesStarted := self probesStarted + 1 ]
]

{ #category : 'private - probes' }
GtLWorkSession >> probesStarted [
	^ probesStarted ifNil: [ 0 ]
]

{ #category : 'accessing' }
GtLWorkSession >> problems [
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

{ #category : 'agent' }
GtLWorkSession >> promptFor: aPrompt [
	"The first prompt as the lifecycle hooks that read back render it. A hook that signals leaves the prompt as it was, and is a problem of my row."

	^ (spec lifecycleHooks select: [ :each | each isResolved ])
		inject: (aPrompt ifNil: [ '' ])
		into: [ :aText :aHook | 
			[ | aRendered |
			aRendered := aHook promptFor: aText given: self.
			self noteLifecycleHook: aHook answeredAt: #prompt.
			aRendered ]
				on: Error
				do: [ :anError | 
					self
						noteLifecycleHookProblem: (GtLLifecycleHookProblem
								hook: aHook
								entry: #prompt
								message: anError messageText asString).
					anError return: aText ] ]
]

{ #category : 'accessing' }
GtLWorkSession >> promptLaunch [
	"The launch a prompt goes to in this state, or nil: the continuation of the current conversation when allowed, or else the first new conversation (agentLaunchChoices)."

	| theChoices |
	theChoices := self agentLaunchChoices.
	^ theChoices
		detect: [ :each | each isContinuation ]
		ifNone: [ theChoices ifEmpty: [ nil ] ifNotEmpty: [ theChoices first ] ]
]

{ #category : 'agent' }
GtLWorkSession >> promptRefusalText [
	"Why the Chat's composer cannot send a prompt now, in full, and what unblocks it: an image that cannot take one says what it is, in the badge's word, and the operation that helps (imageRefusalTextIn:); a live agent in a terminal takes its prompts there."

	| aStatus |
	aStatus := self status.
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
				ifNil: [ (self menuItems detect: [ :each | each key = #resumeAgent ]) refusalReason ])
				ifNil: [ '' ]
				ifNotNil: [ :aReason | aReason first asUppercase asString , aReason allButFirst ] ].
	^ self imageRefusalTextIn: aStatus
]

{ #category : 'accessing' }
GtLWorkSession >> queue [
	^ queue
]

{ #category : 'agent' }
GtLWorkSession >> readOwnMcpServersAgain [
	"Reads the agent's own servers now, for the MCP servers view only (Codex: its listing, up to 15 s): nothing under the agent folder changes and the run's record stays. Answers nil without an agent."

	| theServers |
	(spec agentKind isNil or: [ spec launchMode hasAgent not ]) ifTrue: [ ^ nil ].
	theServers := [ spec agentKind ownMcpServersFor: nil in: self ]
			on: Error
			do: [ :anError | 
				anError
					return: (GtLAgentOwnMcpServers
							servers: #()
							readBy: 'nothing'
							note: 'the reading failed: ' , anError messageText asString) ].
	readOwnMcpServers := self currentRun -> theServers.
	self announceAspect: #mcpServers.
	^ theServers
]

{ #category : 'agent' }
GtLWorkSession >> readOwnMcpServersAgainInBackground [
	"The MCP servers view's Read again: never in the UI process, since a listing may take 15 s."

	^ [ [ self readOwnMcpServersAgain ]
		on: Error
		do: [ :anError | anError return: nil ] ]
		forkAt: Processor userBackgroundPriority
		named: 'Read the MCP servers of ' , name asString
]

{ #category : 'activity' }
GtLWorkSession >> readTranscriptOf: aConversation maxChunks: aCount [
	"Called only by the monitor. The activity knows me, so its tool calls can be looked up in my image."

	aConversation activity workSession: self.
	aConversation findTranscriptWith: spec agentKind in: self.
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
	queue current ifNotNil: [ ^ nil ].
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

{ #category : 'agent' }
GtLWorkSession >> record: aLaunchOutcome of: aRun step: aStep [
	"Called by the launch mode's last start step."

	^ agent
		record: aLaunchOutcome
		of: aRun
		step: aStep
]

{ #category : 'accessing' }
GtLWorkSession >> recordProblems [
	"Problems of the records the session's writers append to: an unreadable one is shown, never written over."

	directory ifNil: [ ^ #() ].
	^ (GtLSentChanges in: directory) readProblem
		ifNil: [ #() ]
		ifNotNil: [ :aProblem | {aProblem} ]
]

{ #category : 'steps' }
GtLWorkSession >> recordProvisioned: aStep [
	installation imageFile
		ifNil: [ ^ self
				error: 'the installation has no .image file in ' , installation directory fullName ].
	(installation vmExecutableOn: self environment host) exists
		ifFalse: [ ^ self
				error: 'the installation has no VM: ' , (installation vmExecutableOn: self environment host) fullName
						, ' is missing' ].
	installation endProvisioningAt: self now.
	self writeDescriptor.
	aStep message: installation printString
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

{ #category : 'worlds' }
GtLWorkSession >> remarkWorldsIfChanged [
	^ imageController remarkWorldsIfChanged
]

{ #category : 'image' }
GtLWorkSession >> removeMcpServiceNamed: aName [
	"The undo of addMcpServiceNamed:: the service and its startup step go."

	(spec serviceNamed: aName) ifNil: [ ^ nil ].
	spec services: (spec services reject: [ :each | each name = aName ]).
	spec startupSteps
		removeAll: (spec startupSteps
				select: [ :each | (each isKindOf: GtLStartMcpServerAction) and: [ each serviceName = aName ] ]).
	services removeAll: (services select: [ :each | each name = aName ]).
	self writeDescriptor
]

{ #category : 'accessing' }
GtLWorkSession >> rename: aTitle [
	"The user's title wins over the agent's; the monitor re-marks the image's worlds with it. An empty title or nil clears the user's title, so the agent's shows again. Rename is a one-step operation on my target (the kind rename, GtLRenameWorkSessionPlanner), whose undo gives the old title back. A read-only workbench image changes nothing and answers why. Answers nil when renamed, else why it was refused or failed, once the rename ended (at most the Stop all timeout)."

	| anOperation |
	workbench isReadOnly ifTrue: [ ^ workbench readOnlyReason ].
	anOperation := self
			submitOperation: #rename
			with: ((aTitle isNil or: [ aTitle trimBoth isEmpty ])
					ifTrue: [ nil ]
					ifFalse: [ aTitle ]).
	workbench waitForTheEndOf: anOperation.
	^ self refusalOrFailureOf: anOperation
]

{ #category : 'agent' }
GtLWorkSession >> renderAgentConfiguration: aStep note: aNoteOrNil rendered: aRenderedOrNil [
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
	aStep output: 'digest' put: aRendered digest.
	aStep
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
	"aPlan, a repair of one of my operations made on my operationTarget (GtLOperation>>#undoPlanOn:, #planAgainOn:, #acceptAsIsPlanOn:), as an operation of mine that is not submitted yet: its views show the plan and why it is refused, and submit: runs it through my queue, as every operation of mine."

	^ (self operationTarget newOperationFor: aPlan)
		requestedBy: GtLOperationRequester value;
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
GtLWorkSession >> rereadImageStatus [
	self facts
		ifNotNil: [ :theFacts | 
			self imageController readImageStatus
				ifNotNil: [ :aStatus | theFacts imageStatus: aStatus ] ]
]

{ #category : 'image' }
GtLWorkSession >> reservePorts: aStep [
	workbench portAllocator reallocateServicesOf: spec for: name.
	portPlan := workbench portAllocator portPlanFor: name.
	services do: [ :each | each boundPort: nil ].
	self writeDescriptor.
	aStep message: (' ' join: (services collect: [ :each | each printString ]))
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
	"What the image's startup run found running evaluated code that its snapshot brought back (descriptions with name, priority and frames)."

	^ (self facts ifNotNil: [ :theFacts | theFacts imageStatus ])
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

{ #category : 'agent' }
GtLWorkSession >> resumeLine [
	^ agent resumeLine
]

{ #category : 'operations' }
GtLWorkSession >> retry [
	"Retry finishes an incomplete create up to a ready image. The agent is launched by hand afterwards: the create's prompt may never have been written."

	^ self submitOperation: #retry
]

{ #category : 'problems' }
GtLWorkSession >> rowProblems [
	^ ({descriptorReadProblem.
		imageController worldMarkingProblem.
		self agentConfigurationProblem} reject: [ :each | each isNil ])
		, (self lifecycleHookProblems collect: [ :each | each text ])
		, self failedHookActions
]

{ #category : 'agent' }
GtLWorkSession >> runAgentSettings [
	"The agent kind's settings the current run, else the latest one, started with; nil for runs from before the settings were recorded."

	^ ((self currentRun ifNil: [ self latestRun ])
		ifNotNil: [ :aRun | aRun claudeSettings ])
		ifNotNil: [ :aDictionary | spec agentKind settings class fromSpecDictionary: aDictionary ]
]

{ #category : 'agent' }
GtLWorkSession >> runAt: aDateAndTime [
	"The run of my conversations that was live at aDateAndTime (started, not yet ended), or nil."

	aDateAndTime ifNil: [ ^ nil ].
	^ (self conversations flatCollect: [ :each | each runs ])
		detect: [ :each | 
			each startedAt notNil
				and: [ each startedAt <= aDateAndTime
						and: [ each endedAt isNil or: [ aDateAndTime <= each endedAt ] ] ] ]
		ifNone: [ nil ]
]

{ #category : 'agent' }
GtLWorkSession >> runAwaitingCapturedIdentity [
	"My current run, alive or ended, while its conversation still waits for the id the agent gives it; nil otherwise."

	| aRun aConversation |
	aRun := self currentRun ifNil: [ ^ nil ].
	aConversation := self conversationOf: aRun.
	^ (aConversation identityMode = #captured
		and: [ aConversation conversationId isNil ]) ifTrue: [ aRun ]
]

{ #category : 'agent' }
GtLWorkSession >> runWithLaunchId: aString [
	^ agent runWithLaunchId: aString
]

{ #category : 'image' }
GtLWorkSession >> runsOlderWorkbenchCode [
	"True when the image's last status says it runs (it neither quit nor failed) workbench code that reads an older session.json format than this workbench image writes for it: it cannot read its descriptor again until it restarts with code that reads it (it takes this workbench image's code; an image that keeps its own code reads it only once that code is newer). An image that crashed while ready counts as running: the side that writes nothing."

	| aStatus |
	aStatus := self imageController readImageStatus ifNil: [ ^ false ].
	(aStatus isQuitting or: [ aStatus isFailed ]) ifTrue: [ ^ false ].
	^ (aStatus readsDescriptorFormat: GtLWorkSessionDescriptor currentFormatVersion)
		not
]

{ #category : 'api' }
GtLWorkSession >> sendPrompt: aString [
	"What sending a prompt to me means: continue the current conversation when it can be continued, starting my stopped image first (Start and continue); else start a new conversation, as the Chat's Send does. Refused with the reason when neither can run: I have no agent, or a Claude in Terminal run is alive."

	self hasAgent
		ifFalse: [ ^ queue
				submit: (self
						newOperation: #launchAgent
						with: (GtLAgentLaunch newConversationWith: aString))
				gate: [ self noAgentReason ] ].
	(self status allows: #continueFromStopped)
		ifTrue: [ ^ self
				submitOperation: #continueFromStopped
				with: (GtLAgentLaunch continueConversationWith: aString) ].
	^ self
		launch: ((self promptLaunch ifNil: [ GtLAgentLaunch continueConversationWith: '' ])
				withPrompt: aString)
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
	problems := OrderedCollection new.
	mutex := Mutex new.
	endsMutex := Mutex new.
	imageController := GtLImageController workSession: self.
	queue := GtLOperationQueue workSession: self
]

{ #category : 'agent' }
GtLWorkSession >> settingsRecordOf: anEntry [
	"The record of the agent folder that owns the entry's key (the configuration, a group, an agent image), else the one that would write it for this work session; nil without an agent folder."

	agentFolder ifNil: [ ^ nil ].
	^ (agentFolder records
		detect: [ :each | each ownsKey: anEntry keyText in: anEntry file ]
		ifNone: [ nil ]) ifNil: [ self configurationRecord ]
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
GtLWorkSession >> shownOwnMcpServers [
	"What the MCP servers view shows of the agent's own servers: what Read again read during the current run, else what that run recorded. The view never reads them itself."

	| aRun |
	aRun := self currentRun.
	(readOwnMcpServers notNil and: [ readOwnMcpServers key == aRun ])
		ifTrue: [ ^ readOwnMcpServers value ].
	^ aRun ifNotNil: [ aRun ownMcpServers ]
]

{ #category : 'operations' }
GtLWorkSession >> shutdown [
	"Stops the agent when it runs, then the image, whatever state between them the work session is in; the folders stay."

	^ self submitOperation: #shutdown
]

{ #category : 'operations' }
GtLWorkSession >> shutdownWithoutConfirmation [
	^ self submitWithoutConfirmation: #shutdown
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
	(spec agentKind notNil and: [ spec launchMode isNil ])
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
	^ self submitOperation: #startWithWindow
]

{ #category : 'accessing' }
GtLWorkSession >> startupFailure [
	^ GtLStartupFailure
		fromStatus: (facts imageStatus
				ifNil: [ (GtLImageStatus readFromDirectory: self directory)
						ifNil: [ GtLImageStatus new ] ])
]

{ #category : 'journal' }
GtLWorkSession >> stateLines [
	"The lines of my journal that no operation writes, and their baseline."

	^ stateLines ifNil: [ stateLines := GtLWorkSessionStateLines workSession: self ]
]

{ #category : 'status' }
GtLWorkSession >> status [
	^ (GtLWorkSessionStatus
		facts: facts
		busy: self busyOperation
		capabilities: self capabilities
		registry: workbench registry)
		staleBecause: probeFailure;
		yourself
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
	^ self submitOperation: #stopImageWithoutSaving
]

{ #category : 'operations' }
GtLWorkSession >> submit: anOperation [
	^ queue submit: anOperation
]

{ #category : 'operations' }
GtLWorkSession >> submitChild: aKey of: aParent confirmed: isConfirmed [
	"A child of aParent, an operation on the workbench target (Stop all, Delete unused): the plan of aKey made from fresh facts now, submitted through my queue with aParent as its parent and its cause, so a cancel of aParent reaches it and the journals link them; whoever asked for aParent asked for it. Confirmed, the parent's confirmation covers it, as each child of Stop all from the UI or at quit; otherwise it is refused as for any caller that cannot confirm (GtLWorkSessionOperation>>#refusalWithoutConfirmation): a Delete with the work it would lose, another kind with what needs the confirmation."

	| aPlan |
	aPlan := (GtLWorkSessionMenuItem
			kind: (workbench registry kindAt: aKey)
			workSession: self) plan.
	aPlan isPending ifFalse: [ ^ aPlan ].
	aPlan
		requester: aParent requester
		cause: aParent id
		parent: aParent id.
	isConfirmed ifTrue: [ ^ queue submit: aPlan ].
	^ queue
		submit: aPlan
		gate: [ (self status refusalReasonFor: aKey)
				ifNil: [ aPlan refusalWithoutConfirmation ] ]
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

{ #category : 'operations' }
GtLWorkSession >> submitWithoutConfirmation: aKey [
	"For a caller that cannot confirm (the workbench agent through MCP, an API without a person): the plan is built first, and a plan that needs confirmation is refused with what it would lose. The operation that runs is the plan that was checked."

	| aPlan |
	aPlan := (GtLWorkSessionMenuItem
			kind: (workbench registry kindAt: aKey)
			workSession: self) plan.
	aPlan isPending ifFalse: [ ^ aPlan ].
	^ queue
		submit: aPlan
		gate: [ (self status refusalReasonFor: aKey)
				ifNil: [ aPlan refusalWithoutConfirmation ] ]
]

{ #category : 'chat source' }
GtLWorkSession >> subscribeChat: aChat [
	self announcer weak
		when: GtLWorkSessionChanged
		send: #sourceChanged:
		to: aChat
]

{ #category : 'image processes' }
GtLWorkSession >> suspendRestoredProcesses [
	"The processes that were running evaluated code when the image was saved stop, held for Resume or Terminate."

	^ self submitOperation: #suspendRestoredProcesses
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

{ #category : 'private - probes' }
GtLWorkSession >> tellAfterTheNextProbe: anOperation then: aTellBlock [
	self endsMutex
		critical: [ self endsAwaitingAProbe add: (anOperation -> aTellBlock) -> self probesStarted ]
]

{ #category : 'private - probes' }
GtLWorkSession >> tellTheEndOf: anOperation by: aTellBlock [
	"In a process of its own, so a block that waits or runs long never holds up the probe."

	| aBlock aProcess |
	aBlock := [ [ aTellBlock value ]
			on: Error
			do: [ :anError |
				workbench monitor
					noteError: 'telling the end of ' , anOperation label , ' failed: ' , anError description ] ].
	aProcess := workbench environment scheduler
			newProcessFor: aBlock
			named: 'GtL end of ' , anOperation label
			priority: workbench settings backgroundPriority.
	aProcess ifNil: [ ^ aBlock value ].
	aProcess resume
]

{ #category : 'image processes' }
GtLWorkSession >> terminateHeldProcesses [
	^ self submitOperation: #terminateHeldProcesses
]

{ #category : 'accessing' }
GtLWorkSession >> title [
	"Precedence: the title the user typed, then the agent's (its rename, then its AI title), then the first prompt, then the name. Only the user's title is persisted as the title."

	title ifNotNil: [ ^ title ].
	self currentConversation
		ifNotNil: [ :aConversation | 
			(aConversation title ifNil: [ '' ])
				ifNotEmpty: [ :anAgentTitle | ^ anAgentTitle ] ].
	self firstPrompt
		ifNotNil: [ :aPrompt | ^ GtLWorkSessionRequest titleFromPrompt: aPrompt ].
	^ name ifNil: [ 'new work session' ]
]

{ #category : 'mcp servers' }
GtLWorkSession >> toolCallsOfOutsideServers [
	"The tool calls of the current conversation whose MCP server is none the run they belong to gave the agent: a server of the agent's own configuration that was not turned off."

	^ self activity
		ifNil: [ #() ]
		ifNotNil: [ :anActivity | (anActivity allToolCalls select: [ :each | each isOfAnOutsideServer ]) asArray ]
]

{ #category : 'actions' }
GtLWorkSession >> toolbarMenuItems [
	"The allowed actions of the toolbar kinds; their gate is the queue's, so none while another workbench image holds the lease. Agent launches need a prompt and a choice of MCP service: the Chat's composer offers them (agentLaunchChoices)."

	^ self menuItems
		select: [ :each | each kind isToolbarAction and: [ each isAllowed ] ]
]

{ #category : 'agent' }
GtLWorkSession >> turns [
	^ self chat turns
]

{ #category : 'accessing' }
GtLWorkSession >> turnsOf: aConversation [
	"aConversation's turns as the Timeline shows them: the current conversation's as the Chat shows them, with the turn the agent works on before its transcript shows it (GtLConversationChat>>#turns), another's as its transcript shows them."

	^ aConversation == self chat conversation
		ifTrue: [ self chat turns ]
		ifFalse: [ aConversation turns ]
]

{ #category : 'operations' }
GtLWorkSession >> undoOf: anOperation [
	"The Undo of anOperation, one of mine that did not end done, as an operation of mine to show and submit (repairOperation:)."

	^ self repairOperation: (anOperation undoPlanOn: self operationTarget)
]

{ #category : 'api' }
GtLWorkSession >> updateImage [
	"Refresh, carrying the session's own work into the new image, then start the image again (GtLUpdateImagePlanner)."

	^ self submitOperation: #updateImage
]

{ #category : 'image' }
GtLWorkSession >> useAGtWindow [
	"From the next start on, the image runs with a GT VM and one marked world."

	GtLWindowChoice gtWindow applyTo: spec.
	self writeDescriptor.
	self announceAspect: #settings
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
	"Whether anOperation's whenEnded: blocks would run before aDeadline; one that another workbench image runs is not followed."

	| aSemaphore |
	(anOperation isEndTold or: [ anOperation isRunningElsewhere ])
		ifTrue: [ ^ true ].
	aSemaphore := Semaphore new.
	anOperation whenEnded: [ :anEnded | aSemaphore signal ].
	^ (aSemaphore
		waitTimeoutMilliseconds: ((aDeadline - DateAndTime now) asMilliSeconds max: 0))
		not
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
	isReached := workbench environment waiter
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
	#(#stopImage #stopImageWithoutSaving #killImage #delete)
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

{ #category : 'descriptor' }
GtLWorkSession >> writeDescriptor [
	"The lease holder is the only writer of session.json, under the work session's mutex. The write is a read-modify-write: what another object persisted meanwhile is merged first, per key: disk wins unless this object changed it. A file of an older format is backed up once before it is first written in the current one. Once the folder went to trash nothing is written: a late writer would bring the folder back. The write's returns are in writeDescriptorLocked, not inside the critical: block."

	^ self critical: [ self writeDescriptorLocked ]
]

{ #category : 'creating' }
GtLWorkSession >> writeDescriptorIn: aMadeDirectory thenMoveTo: aDirectory [
	"My first session.json, written in the folder Create made under creating, which is then renamed to aDirectory. aDirectory becomes my folder only once the rename succeeded: a folder of that name made meanwhile is never mine."

	directory := aMadeDirectory.
	self writeDescriptor.
	self environment host ensureFolder: aDirectory parent.
	[ self environment host rename: aMadeDirectory to: aDirectory ]
		on: FileExists
		do: [ :anError | 
			self
				error: 'the session folder ' , name , ' exists already, made while Create made it' ].
	directory := aDirectory.
	descriptor ifNotNil: [ descriptor directory: aDirectory ].
	descriptorStamp := self class descriptorStampIn: aDirectory
]

{ #category : 'descriptor' }
GtLWorkSession >> writeDescriptorLocked [
	| aDescriptorOnDisk |
	self mayWriteDescriptor
		ifFalse: [ self failStepWithoutTheLease.
			^ descriptor ].
	(descriptor notNil and: [ descriptor isReadOnly ])
		ifTrue: [ ^ self error: 'the descriptor has a newer format: read-only' ].
	aDescriptorOnDisk := self descriptorOnDisk.
	aDescriptorOnDisk
		ifNotNil: [ self mergeKeysFrom: aDescriptorOnDisk.
			self mergeConversationsFrom: aDescriptorOnDisk ].
	descriptor := self asDescriptor.
	descriptor
		writeOver: aDescriptorOnDisk
		backingUpTo: (workbench
				formatMigrationBackupOf: (self fileNamed: GtLWorkSessionDescriptor fileName)).
	descriptorStamp := self class descriptorStampIn: directory.
	^ descriptor
]

{ #category : 'descriptor' }
GtLWorkSession >> writeTitle: aTitle [
	"Rename's effect (GtLRenameWorkSessionAction): the user's title, persisted."

	title := aTitle.
	self writeDescriptor.
	self announceAspect: #title
]
