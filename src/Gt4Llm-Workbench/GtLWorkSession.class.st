"
I am one work session, a row of the workbench list, identified by my folder: one installation and its image controller, my services and my agent part (GtLWorkSessionAgent), made from a resolved spec. My operations come from the workbench's registry; my queue admits them only when my status allows them, the lease is held and the capacity has a place. My mutex is shared by my operations and the monitor, and the descriptor is written under it; once my folder went to trash nothing is written any more. My status is derived from the cached facts the monitor probed; destructive steps check fresh state themselves.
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
		'journal',
		'resolvedConfigurationParts',
		'probesStarted',
		'endsAwaitingAProbe',
		'endsMutex',
		'probeFailure'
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
		addProblem: aString;
		yourself
]

{ #category : 'accessing' }
GtLWorkSession >> actions [
	"One action per kind that a state can allow, allowed now or not: every such kind has an entry point. Create makes a new work session and is never an action of one."

	^ workbench registry gatedKinds asArray
		collect: [ :each | GtLWorkSessionAction kind: each workSession: self ]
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
					text: self nowText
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
	| aServiceSpec aService |
	aServiceSpec := GtLServiceSpec mcp
			name: 'mcp-' , ((services count: [ :each | each spec isMcp ]) + 1) printString;
			port: (workbench portAllocator nextFreePortOfKind: #mcp for: name);
			yourself.
	workbench portAllocator reserve: aServiceSpec port for: name.
	spec services: (spec services copyWith: aServiceSpec).
	spec
		addStartupStepBeforeAgentConfiguration: (GtLStartMcpServerStep new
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
		ifTrue: [ theChoices add: (GtLAgentLaunch resumeWith: '') ].
	^ theChoices asArray
]

{ #category : 'views - support' }
GtLWorkSession >> agentOverviewRows [
	spec agentKind ifNil: [ ^ #() ].
	^ {GtLWorkSessionOverviewRow
			label: 'Conversations'
			text: self conversationsText
			object: [ agent ]} , self signInTypeOverviewRows , self originOverviewRows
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

	workbench isReadOnly ifTrue: [ ^ workbench lease readOnlyReason ].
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

{ #category : 'operations' }
GtLWorkSession >> answerPermissionFrom: anElement [
	"Answer permission from the UI: the pending requests and their options open next to anElement, where a click answers."

	^ anElement phlow spawnObject: (GtLPermissionsPage workSession: self)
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
	portPlan := aDescriptor portPlan.
	problems := (aDescriptor allProblems , theIdentityProblems , self specProblems)
			asOrderedCollection
]

{ #category : 'descriptor' }
GtLWorkSession >> asDescriptor [
	"The spec and the appearance are copies: the descriptor is the base of the next merge and must not change when this object changes them in place. The hook registry is named for the session image, which may write the workbench's hooks itself, and so are the configuration parts as last resolved."

	^ GtLWorkSessionDescriptor new
		directory: self directory;
		id: id;
		name: name;
		title: title;
		created: created;
		spec: (GtLWorkSessionSpec fromDictionary: spec asDictionary);
		installation: (installation
				ifNil: [ OrderedDictionary new ]
				ifNotNil: [ installation persistedInstallation asDictionary ]);
		imageProcess: imageController record;
		conversations: (self conversations collect: [ :each | each asDictionary ]);
		appearance: (appearance
				ifNotNil: [ GtLWorkSessionAppearance fromDictionary: appearance asDictionary ]);
		lastOutcome: (lastOutcome
				ifNotNil: [ OrderedDictionary new
						at: 'summary' put: lastOutcome;
						yourself ]);
		portPlan: portPlan;
		hookRegistry: workbench layout registryDirectory fullName;
		resolvedConfigurationParts: resolvedConfigurationParts;
		unknownKeysFrom: descriptor;
		yourself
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
	deletion := aDeletion.
	self journal close
]

{ #category : 'steps' }
GtLWorkSession >> beginProvisioning: aStep [
	installation beginProvisioning.
	self writeDescriptor.
	aStep
		message: installation directory fullName , ' is incomplete until the last step'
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
		at: #currentRunHasPrompt
		put: (self currentRun ifNil: [ false ] ifNotNil: [ :aRun | aRun hasPrompt ]).
	aDictionary at: #hasRuns put: agent hasRuns.
	aDictionary
		at: #lastLaunchFailed
		put: (self latestRun ifNil: [ false ] ifNotNil: [ :aRun | aRun hasFailed ]).
	aDictionary
		at: #ownsReplaceableImage
		put: (installation notNil and: [ installation isOwnedByWorkSession ]).
	aDictionary at: #hasWindowedVm put: spec vmMode = #interactive.
	aDictionary at: #hasGatheredChanges put: self latestGatheredChanges notNil.
	^ aDictionary
]

{ #category : 'agent' }
GtLWorkSession >> captureIdentity [
	"Called only by the monitor, under my mutex, while my current run awaits its id: the agent kind finds it in its own files; once found it is persisted at once, as a hook record's would be."

	| aRun |
	aRun := self currentRun.
	(spec agentKind capturedIdentityOf: aRun in: self)
		ifNotNil: [ :anIdAndFile | 
			(self conversationOf: aRun)
				captureId: anIdAndFile key
				transcriptFile: anIdAndFile value.
			self isReadOnly ifFalse: [ self writeDescriptor ].
			self announceAspect: #agent ]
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

{ #category : 'code sync' }
GtLWorkSession >> changeCodeSyncFrom: anElement [
	"Change workbench code from the UI: the code syncs and what each would do open next to anElement, where a click changes it."

	^ anElement phlow spawnObject: (GtLCodeSyncPage workSession: self)
]

{ #category : 'code sync' }
GtLWorkSession >> changeCodeSyncTo: aCodeSync [
	spec codeSync: aCodeSync specCopy.
	self writeDescriptor
]

{ #category : 'operations' }
GtLWorkSession >> childrenStoppedBy: anOperation [
	imageController forgetDeadProcess
]

{ #category : 'agent' }
GtLWorkSession >> claudeAgentKind [
	"The agent kind when it is Claude Code, which has Claude settings; else nil."

	^ spec agentKind
		ifNotNil: [ :aKind | aKind acceptsClaudeSettings ifTrue: [ aKind ] ifFalse: [ nil ] ]
]

{ #category : 'create' }
GtLWorkSession >> codeTransfer [
	^ spec codeTransfer ifNil: [ GtLIndependentCodeTransfer new ]
]

{ #category : 'agent' }
GtLWorkSession >> configurationRecord [
	"The record of the agent folder that holds what this work session's configuration writes there, as its writer says (GtLAgentConfigurationSource); nil without an agent folder."

	^ agentFolder
		ifNotNil: [ :aFolder | spec agentConfigurationSource configurationRecordIn: aFolder of: self ]
]

{ #category : 'agent' }
GtLWorkSession >> consumeAgentEvent: anAgentEvent [
	"Called only by the monitor, under the work session's mutex. The event is applied, persisted, and only then may its record be deleted; it is an observation, so it answers new cached facts at once."

	| aRun |
	aRun := self runWithLaunchId: anAgentEvent launchId.
	aRun consume: anAgentEvent.
	anAgentEvent isStart
		ifTrue: [ (self conversationOf: aRun) captureFrom: anAgentEvent in: workbench layout ].
	(facts notNil and: [ aRun == self currentRun ])
		ifTrue: [ facts := facts withLatestAgentEvent: aRun latestEvent ].
	self isReadOnly ifFalse: [ self writeDescriptor ].
	self announceAspect: #agent
]

{ #category : 'agent' }
GtLWorkSession >> contextUsage [
	"How full the current conversation's context is: as the ACP session reports it, else as the transcript reports it with its window (Codex), else estimated from the transcript's latest context size and the window of the run's Claude settings and the model; nil before the agent used any context."

	| anActivity aKind theSettings aModel aChoice |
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
	aKind := self claudeAgentKind ifNil: [ ^ nil ].
	theSettings := self runAgentSettings ifNil: [ aKind settings ].
	aModel := anActivity latestModel
			ifNil: [ theSettings model ifNil: [ aKind setup defaultModelAlias ] ].
	aChoice := aKind setup modelChoices
			detect: [ :each | each matches: aModel ]
			ifNone: [ nil ].
	^ (GtLContextUsage
		used: anActivity contextSize
		of: (theSettings contextWindowFor: aChoice)
		estimated: true
		from: 'transcript and the run''s settings')
		activity: anActivity;
		yourself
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
GtLWorkSession >> createFolderWith: aNamingPolicy title: aTitle step: aStep [
	"The ports are allocated before the folder counts as created: when the ranges have no free port, the empty folder is removed, so nothing is left behind."

	| aDirectory |
	aDirectory := aNamingPolicy
			createDirectoryFor: aTitle
			in: workbench layout
			environment: self environment.
	[ workbench portAllocator allocateServicesOf: spec for: aDirectory basename ]
		on: Error
		do: [ :anError | 
			workbench portAllocator releaseAllOf: aDirectory basename.
			aDirectory deleteAll.
			anError pass ].
	directory := aDirectory.
	self setName: aDirectory basename created: self now.
	spec
		agentFolder: ((spec agentFolderPolicy ifNil: [ GtLNewAgentFolderPolicy new ])
				folderFor: aDirectory
				layout: workbench layout) fullName.
	services := (spec services
			collect: [ :each | GtLWorkSessionService spec: each ]) asOrderedCollection.
	installation := spec imageSource installationFor: self.
	agentFolder := spec agentKind
			ifNotNil: [ workbench agentFolderAt: spec agentFolder ].
	aStep message: aDirectory fullName
]

{ #category : 'accessing' }
GtLWorkSession >> created [
	^ created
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
GtLWorkSession >> debugStartupFrom: anElement [
	| anOperation |
	anOperation := self submitOperation: #debugStartup.
	anElement phlow spawnObject: self startupFailure.
	^ anOperation
]

{ #category : 'operations' }
GtLWorkSession >> delete [
	^ self submitOperation: #delete
]

{ #category : 'actions' }
GtLWorkSession >> deleteUnlessItLosesWork [
	"Delete for a caller that cannot confirm (Delete unused, the manager agent through MCP): work that exists nowhere else refuses it, and the refusal says what would be lost. The git calls run before the queue's mutex."

	| aLoss |
	aLoss := (GtLWorkSessionDeletion workSession: self withAgentFolder: false)
			shownLostWork.
	^ self queue
		submit: (self newOperation: #delete with: nil)
		gate: [ (self status refusalReasonFor: #delete)
				ifNil: [ aLoss
						ifEmpty: [ nil ]
						ifNotEmpty: [ 'it would lose work that exists nowhere else: ' , ('; ' join: aLoss) ] ] ]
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

{ #category : 'descriptor' }
GtLWorkSession >> descriptorReadsAgain [
	descriptorReadProblem ifNil: [ ^ self ].
	descriptorReadProblem := nil.
	self announceAspect: #status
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
	(spec startupSteps anySatisfy: [ :each | each appliesSentChanges ])
		ifTrue: [ ^ self ].
	spec startupSteps addFirst: GtLApplySentChangesStep new.
	self writeDescriptor.
	aStep decided: 'added the startup step that replays the sent changes'
]

{ #category : 'image' }
GtLWorkSession >> ensureService: aServiceSpec [
	"A service that a manager hook starts: the session image does not start it, so no startup step is added."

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

{ #category : 'image processes' }
GtLWorkSession >> evaluateOnTheStartupRun: aSelector [
	"An image whose session package lacks aSelector answers a failed result, not an error here. The image status is read again: the startup run rewrote it."

	| aChannel aResult |
	aChannel := self imageController controlChannel
			ifNil: [ ^ self error: 'the image has no control channel yet' ].
	aResult := aChannel evaluate: 'GtLStartupRun current ' , aSelector.
	self rereadImageStatus.
	self announceAspect: #status.
	^ aResult
]

{ #category : 'private' }
GtLWorkSession >> evaluateOnTheWatchdog: aSelector [
	^ self evaluateOnTheStartupRun: 'watchdog ' , aSelector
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
	self error: 'session.json was not written: ' , workbench lease readOnlyReason
]

{ #category : 'accessing' }
GtLWorkSession >> fileNamed: aString [
	^ self directory / aString
]

{ #category : 'agent' }
GtLWorkSession >> firstPrompt [
	^ agent firstPrompt
]

{ #category : 'private - waiting' }
GtLWorkSession >> followedOperation [
	"What a wait follows: the operation in flight, or else the last one submitted while its end is not told yet. An operation whose end was told already, a refusal or a failure included, is not followed: it never decides a later wait."

	^ (queue current ifNil: [ queue lastOperation ])
		ifNotNil: [ :anOperation | anOperation isEndTold ifFalse: [ anOperation ] ]
]

{ #category : 'actions' }
GtLWorkSession >> frequentActions [
	"The toolbar's buttons: the allowed toolbar kinds a user asks for often; the lifecycle kinds are in the Lifecycle menu."

	^ self toolbarActions reject: [ :each | each kind isLifecycleAction ]
]

{ #category : 'api' }
GtLWorkSession >> gatherChanges [
	"The manager reads the session's own Epicea changes since its baseline from the installation's ombu files, also of a stopped image; the operation's result is a preview (GtLGatheredChanges) applied selectively in the manager."

	^ self submitOperation: #gatherChanges
]

{ #category : 'api' }
GtLWorkSession >> gatherChangesShownFrom: anElement [
	"Gather from the UI: when the operation is done, its preview opens next to anElement, where the user applies the selected changes."

	^ self gatherChanges
		whenEnded: [ :anEndedOperation | 
			anEndedOperation isDone
				ifTrue: [ BlTaskAction
						enqueueElement: anElement
						action: [ anElement phlow spawnObject: anEndedOperation result ] ] ];
		yourself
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

{ #category : 'views' }
GtLWorkSession >> gtActionsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Actions';
		priority: 42;
		question: 'What can I ask of this work session now, what does each do from its menu, and why is the rest refused?';
		items: [ self actions ];
		column: 'Action'
			text: [ :each | each label ]
			width: 180;
		column: 'From its menu'
			text: [ :each | each menuBehaviourText ]
			width: 140;
		column: 'Refused because' text: [ :each | each refusalReason ifNil: [ '' ] ];
		updateWhen: GtLWorkSessionChanged in: [ self announcer ]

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
		menuItemGroup: BrMenuItemGroupConfiguration modification;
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
		priority: 13;
		question: 'What is the state of this work session at a glance (context and how it grew, agent, last answer, tool calls by kind, image, code changes), and which object tells more?';
		stencil: [ GtLWorkSessionCardsElement new workSession: self ]
]

{ #category : 'views' }
GtLWorkSession >> gtChatFor: aView [
	"The element follows the work session itself; a view update would rebuild every turn and lose the scroll position. The tab's content element is the GtLWorkSessionChatElement the toggle switches."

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
				activatedAction: [ :aButton :aTab | aTab viewContentElement showCondensed ];
				deactivatedAction: [ :aButton :aTab | aTab viewContentElement showFull ] ]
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
		priority: 47;
		question: 'Which keys does this work session''s configuration write into the agent folder''s Claude settings files, from which part of it, which writer of the folder owns each (the manager, a group, a session image), and what does the folder hold for each?';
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
		column: 'Conversation / run' text: [ :each | each printString ];
		column: 'MCP'
			text: [ :each | each mcpText ]
			width: 80;
		column: 'Title / outcome'
			text: [ :each | each outcomeText ]
			width: 200;
		column: 'Last answer'
			text: [ :each | each answerText ]
			width: 200
]

{ #category : 'views' }
GtLWorkSession >> gtCopyResumeLineActionFor: anAction [
	<gtAction>
	^ anAction button
		target: GtLWorkSessionActionTarget;
		label: 'Copy the resume line';
		id: #'work-session-copy-resume-line';
		priority: 12;
		menuItemGroup: BrMenuItemGroupConfiguration editing;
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
		priority: 50;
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
		priority: 46;
		updateWhen: GtLWorkSessionChanged in: [ self announcer ];
		question: 'Which environment variables does the agent get, where does each come from, and which does it not get because the manager lacks it or the setup removes it?';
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
		priority: 31;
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

{ #category : 'gt-extensions' }
GtLWorkSession >> gtGatesFor: aView [
	<gtView>
	^ aView forward
		title: 'Gates';
		updateWhen: GtLWorkSessionChanged in: [ self announcer ];
		priority: 35;
		question: 'Which operations may run in the current state, and why are the others refused?';
		object: [ self status ];
		view: #gtGatesFor:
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
		priority: 48;
		question: 'Which processes of the image need the user: the one the watchdog suspended to make it answer again, and those running evaluated code that its snapshot brought back?';
		items: [ self processRows ];
		column: 'Fact'
			text: [ :each | each key ]
			width: 140;
		column: 'Value' text: [ :each | each value ];
		updateWhen: GtLWorkSessionChanged in: [ self announcer ];
		actionButtonLabel: 'Resume'
			tooltip: 'Resume the held processes: the interrupted one and the suspended restored ones (the image may stop answering again)'
			action: [ :aButton | self resumeHeldProcesses ];
		actionButtonLabel: 'Terminate'
			tooltip: 'Terminate the held processes: the interrupted one and the suspended restored ones'
			action: [ :aButton | self terminateHeldProcesses ]
]

{ #category : 'views' }
GtLWorkSession >> gtJournalFor: aView [
	<gtView>
	^ aView forward
		title: 'Journal';
		updateWhen: GtLWorkSessionChanged in: [ self announcer ];
		priority: 32;
		question: 'What happened to this work session, line by line, as journal.jsonl keeps it across manager restarts?';
		object: [ self journal ];
		view: #gtLinesFor:
]

{ #category : 'views' }
GtLWorkSession >> gtLastResponseFor: aView [
	<gtView>
	^ aView forward
		title: 'Last response';
		updateWhen: GtLWorkSessionChanged in: [ self announcer ];
		priority: 12;
		question: 'What did the agent answer last, when, and in which turn?';
		object: [ self lastResponse ifNil: [ GtLAgentResponse none ] ];
		view: #gtResponseFor:
]

{ #category : 'actions' }
GtLWorkSession >> gtLifecycleDropdownFor: anAction [
	<gtAction>
	^ anAction dropdown
		label: 'Lifecycle';
		tooltip: 'Start, stop, kill or shut down the image, gather or sync changes, refresh, update or delete';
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
	<gtView>
	^ aView columnedList
		title: 'MCP servers';
		priority: 45;
		question: 'Which MCP servers does this work session''s agent get, and where does each run?';
		items: [ GtLMcpServerConfiguration allOf: spec ];
		column: 'Name'
			text: [ :each | each serverNameIn: self ]
			width: 140;
		column: 'Kind'
			text: [ :each | each kindLabel ]
			width: 50;
		column: 'Where' text: [ :each | each whereText ];
		column: 'Served by the image'
			text: [ :each | each isServedByTheSessionImage ifTrue: [ 'yes' ] ifFalse: [ 'no' ] ]
			width: 120;
		column: 'Tool prefix'
			text: [ :each | each toolPrefix ]
			width: 160;
		column: 'Enabled'
			text: [ :each | (each isEnabledIn: spec) ifTrue: [ 'yes' ] ifFalse: [ 'no' ] ]
			width: 60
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
	^ aView columnedList
		title: 'Operations';
		updateWhen: GtLWorkSessionChanged in: [ self announcer ];
		priority: 30;
		question: 'Which operations ran on this work session, also before the manager restarted: when, who asked, and how did each end?';
		items: [ self operations reversed ];
		column: 'Started'
			text: [ :each | 
				each startedAt
					ifNil: [ '' ]
					ifNotNil: [ :aTime | aTime asLocal printString first: 19 ] ]
			width: 150;
		column: 'Operation'
			text: [ :each | each label ]
			width: 130;
		column: 'State'
			text: [ :each | each state ]
			width: 80;
		column: 'Asked by'
			text: [ :each | each requestedBy ]
			width: 90;
		column: 'Summary' text: [ :each | each summary ]
]

{ #category : 'gt-extensions' }
GtLWorkSession >> gtOverviewFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Overview';
		updateWhen: GtLWorkSessionChanged in: [ self announcer ];
		priority: 10;
		question: 'What is this work session, what state is it in, what does its agent do now, and how do I continue it in a terminal?';
		items: [ self overviewRows ];
		column: 'Property'
			text: [ :each | each label ]
			width: 140;
		column: 'Value' text: [ :each | each text ifNil: [ '' ] ];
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
		menuItemGroup: BrMenuItemGroupConfiguration navigation;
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
		column: 'Work' text: [ :each | each first ] width: 200;
		column: 'Now' text: [ :each | each second ];
		send: [ :each | each third ]
]

{ #category : 'agent' }
GtLWorkSession >> hasAgent [
	"Whether my spec has an agent; an Image only work session has none."

	^ self status capability: #hasAgent
]

{ #category : 'agent' }
GtLWorkSession >> hasConversationWithId: anId [
	^ agent notNil
		and: [ agent conversations anySatisfy: [ :each | each conversationId = anId ] ]
]

{ #category : 'testing' }
GtLWorkSession >> hasImageProcess [
	"A VM this work session spawned or adopted, unless the last probe saw it dead."

	^ self imageProcess notNil and: [ facts isNil or: [ facts imageAlive ] ]
]

{ #category : 'image processes' }
GtLWorkSession >> heldProcessesBy: aWatchdogSelector and: aStartupRunSelector [
	| theResults |
	theResults := OrderedCollection new.
	self interruptedProcess
		ifNotNil: [ theResults add: (self evaluateOnTheWatchdog: aWatchdogSelector) ].
	(self restoredProcessesIn: 'suspended')
		ifNotEmpty: [ theResults add: (self evaluateOnTheStartupRun: aStartupRunSelector) ].
	^ theResults asArray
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

{ #category : 'operations' }
GtLWorkSession >> interruptImage [
	"Only for an unresponsive image: its watchdog suspends the process that keeps it busy, so the image answers again with its in-memory state."

	^ self submitOperation: #interruptImage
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
GtLWorkSession >> isBeingDeleted [
	^ deletion notNil
]

{ #category : 'testing' }
GtLWorkSession >> isBusy [
	^ queue current notNil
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
	^ journal ifNil: [ journal := GtLWorkSessionJournal on: self ]
]

{ #category : 'operations' }
GtLWorkSession >> killImage [
	"Only for an unresponsive or starting image whose identity (pid and start time) is confirmed alive: KILL to its process tree."

	^ self submitOperation: #killImage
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

{ #category : 'agent' }
GtLWorkSession >> lastResponse [
	"The agent's last answer: text, time and turn (a GtLAgentResponse), or nil before it answered."

	^ agent lastResponse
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

{ #category : 'transfer' }
GtLWorkSession >> latestGatheredChanges [
	^ self operations reversed
		detect: [ :each | each kindKey = #gatherChanges and: [ each isDone and: [ each result notNil ] ] ]
		ifFound: [ :anOperation | anOperation result ]
		ifNone: [ nil ]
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

{ #category : 'actions' }
GtLWorkSession >> lifecycleActions [
	"Every lifecycle kind, allowed now or not: the Lifecycle menu shows a refused one with its reason."

	^ self actions select: [ :each | each kind isLifecycleAction ]
]

{ #category : 'gt-extensions' }
GtLWorkSession >> lossRowOf: aKindKey [
	^ self actions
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

{ #category : 'agent' }
GtLWorkSession >> managerConfigurationPlanIn: anAgentFolder parts: theParts [
	"What the manager writes of the workbench's own configuration, with the configuration's record of the folder: the same contributions the session image's built-in writer gives (GtLWorkbenchAgentConfigurationWriter>>configurationContributionsIn:). The files the agent kind writes before each launch stay."

	| aContext |
	aContext := (GtLAgentConfigurationContext managerOf: self)
			agentFolder: anAgentFolder;
			configurationParts: theParts;
			yourself.
	^ (GtLAgentConfigurationPlan
		of: (GtLWorkbenchAgentConfigurationWriter new
				configurationContributionsIn: aContext)
		for: anAgentFolder configuration
		editedFiles: #keep)
		keepingLaunchOwnedFiles: (self spec agentKind launchOwnedFilesFor: self spec);
		yourself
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
	"Claude Code and the ACP adapter name a tool mcp__<server>__<tool>, from the server name the agent was given."

	^ self mcpServers
		detect: [ :each | 
			aToolName
				beginsWith: (GtLMcpServerConfiguration toolPrefixFor: (each serverNameIn: self)) , '__' ]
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
	"At a rescan, a migrated descriptor without problems is written back once (backed up first), unless its image runs workbench code that reads an older format: its next start loads this manager's code first. Any other write of the descriptor writes the current format at any time; such an image reads its descriptor again only to add a service, which GtLServiceChange refuses until it restarts."

	(descriptor notNil
		and: [ descriptor isMigrated
				and: [ problems isEmpty and: [ self runsOlderWorkbenchCode not ] ] ])
		ifTrue: [ self writeDescriptor ]
]

{ #category : 'accessing' }
GtLWorkSession >> name [
	^ name
]

{ #category : 'operations' }
GtLWorkSession >> newOperation: aKind building: aBlock [
	"aBlock adds the steps; it runs inside the operation's process."

	^ (GtLWorkSessionOperation
		kindKey: aKind
		workSession: self
		builder: aBlock)
		requestedBy: GtLOperationRequester value;
		yourself
]

{ #category : 'operations' }
GtLWorkSession >> newOperation: aKey with: theArguments [
	"The kind of the workbench's registry adds the steps, inside the operation's process."

	| aKind |
	aKind := workbench registry kindAt: aKey.
	^ self
		newOperation: aKey
		building: [ :anOperation | 
			aKind
				addStepsTo: anOperation
				for: self
				with: theArguments ]
]

{ #category : 'agent' }
GtLWorkSession >> noAgentReason [
	^ 'this work session has no agent'
]

{ #category : 'actions' }
GtLWorkSession >> nonLifecycleActions [
	"The kinds the Lifecycle menu does not offer: the Actions menu shows these, so no kind is in both."

	^ self actions reject: [ :each | each kind isLifecycleAction ]
]

{ #category : 'accessing' }
GtLWorkSession >> now [
	^ workbench environment now
]

{ #category : 'accessing' }
GtLWorkSession >> nowText [
	"What the agent does now: the running tool, its last answer after a turn, or the last prompt."

	| anActivity |
	anActivity := self activity.
	(anActivity notNil and: [ anActivity currentTool notNil ])
		ifTrue: [ ^ anActivity nowText ].
	self currentRun
		ifNotNil: [ :aRun | 
			aRun lastAssistantMessage
				ifNotNil: [ :aString | 
					^ 'answered: '
						, (aString lines ifEmpty: [ '' ] ifNotEmpty: [ :theLines | theLines first ]) ] ].
	^ self nowTextWithoutAnswer
]

{ #category : 'accessing' }
GtLWorkSession >> nowTextWithoutAnswer [
	"What the agent does now without its answer, for the list's rows: the running tool or the last prompt. The answer, usually long, is in the Chat and Last response tabs."

	^ self activity ifNil: [ '' ] ifNotNil: [ :anActivity | anActivity nowText ]
]

{ #category : 'journal' }
GtLWorkSession >> observeState [
	"After a probe: a change of state no operation made goes to the journal. Not while an operation runs, checked under my mutex."

	self isBeingDeleted ifTrue: [ ^ nil ].
	^ self
		critical: [ queue current ifNil: [ self journal observe: self status state key ] ]
]

{ #category : 'accessing' }
GtLWorkSession >> offeredMcpServices [
	"The image's MCP services the agents get: a launch chooses one of them."

	^ self mcpServices
		reject: [ :each | spec disabledMcpServices includes: each name ]
]

{ #category : 'operations' }
GtLWorkSession >> openFolderFrom: anElement [
	| anOperation |
	anOperation := self submitOperation: #openFolder.
	anElement phlow spawnObject: self directory.
	^ anOperation
]

{ #category : 'api' }
GtLWorkSession >> openWorld [
	^ self submitOperation: #openWorld
]

{ #category : 'private - operations' }
GtLWorkSession >> operationEnded: anOperation [
	"The descriptor keeps the last outcome for the next manager; the state the operation left becomes the journal's baseline at that probe. The operation tells its whenEnded: blocks after the probe that follows (probeEnded:), so they read a status that shows its effect; at once when no probe follows."

	queue operationEnded: anOperation.
	lastOutcome := anOperation summary.
	self journal resetStateBaseline.
	anOperation leavesNoRow
		ifTrue: [ workbench catalog remove: self.
			^ anOperation tellEndObservers ].
	self isProbedAfterAnEnd
		ifTrue: [ self tellAfterTheNextProbe: anOperation ]
		ifFalse: [ anOperation tellEndObservers ].
	self persistAndProbe.
	self announceAspect: #status
]

{ #category : 'journal' }
GtLWorkSession >> operations [
	"The operations journaled by earlier managers, then those of this manager; an operation is listed once, by its id."

	| theLiveIds |
	theLiveIds := (queue history collect: [ :each | each id ]) asSet.
	^ ((self journal operations reject: [ :each | theLiveIds includes: each id ])
		, queue history) asArray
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
	^ self mcpServers reject: [ :each | each isServedByTheSessionImage ]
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
			value: 'State'
			value: self status label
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
					value: 'Image'
					value: installation
					value: [ installation ].
				aRow
					value: 'Version'
					value: self versionComparison
					value: [ self versionComparison ].
				aRow
					value: 'Workbench code'
					value: self workbenchCodeText
					value: [ self sessionImageCode ].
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
	theTold do: [ :each | self tellTheEndOf: each key ]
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

{ #category : 'agent' }
GtLWorkSession >> promptFor: aPrompt [
	^ spec managerHooks
		inject: (aPrompt ifNil: [ '' ])
		into: [ :aText :each | each promptFor: aText given: self ]
]

{ #category : 'accessing' }
GtLWorkSession >> promptLaunch [
	"The launch a prompt goes to in this state, or nil: the continuation of the current conversation when allowed, or else the first new conversation (agentLaunchChoices)."

	| theChoices |
	theChoices := self agentLaunchChoices.
	^ theChoices
		detect: [ :each | each isResume ]
		ifNone: [ theChoices ifEmpty: [ nil ] ifNotEmpty: [ theChoices first ] ]
]

{ #category : 'accessing' }
GtLWorkSession >> queue [
	^ queue
]

{ #category : 'agent' }
GtLWorkSession >> readActivityOf: aConversation maxChunks: aCount [
	"Called only by the monitor. The activity knows me, so its tool calls can be looked up in my image."

	aConversation activity workSession: self.
	aConversation findTranscriptWith: spec agentKind in: self.
	^ aConversation readActivityWith: spec agentKind maxChunks: aCount
]

{ #category : 'operations' }
GtLWorkSession >> reallocatePorts [
	^ self submitOperation: #reallocatePorts
]

{ #category : 'private - waiting' }
GtLWorkSession >> reasonNotToReachState: aStateKeyOrNil agentState: anAgentStateOrNil following: anOperation [
	"Why the target can no longer be reached, nil while it can: my workbench was disabled or deactivated, so the monitor no longer follows me; the operation the wait follows failed or was refused; or no operation is in flight and my state ends a wait (GtLWorkSessionState>>#endsAWait) or my agent ended, and the last outcome says why."

	| aStatus |
	workbench deactivationReason ifNotNil: [ :aReason | ^ aReason ].
	(anOperation notNil
		and: [ anOperation isEnded
				and: [ anOperation isFailed or: [ anOperation isRefused ] ] ])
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
	installation vmExecutable exists
		ifFalse: [ ^ self
				error: 'the installation has no VM: ' , installation vmExecutable fullName
						, ' is missing' ].
	installation endProvisioningAt: self now.
	self writeDescriptor.
	aStep message: installation printString
]

{ #category : 'api' }
GtLWorkSession >> refreshImage [
	"Replace the image-side files of a stopped work session; keep the agent folder and the descriptor (GtLImageRefresh)."

	^ self submitOperation: #refreshImage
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

{ #category : 'accessing' }
GtLWorkSession >> rename: aTitle [
	"The user's title wins over the agent's; the monitor re-marks the image's worlds with it. A read-only manager changes nothing and answers why; nil when renamed."

	workbench isReadOnly ifTrue: [ ^ workbench lease readOnlyReason ].
	title := aTitle.
	self writeDescriptor.
	self announceAspect: #title.
	^ nil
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

{ #category : 'api' }
GtLWorkSession >> resumeAgent: aPrompt [
	^ self launch: (GtLAgentLaunch resumeWith: aPrompt)
]

{ #category : 'image processes' }
GtLWorkSession >> resumeHeldProcesses [
	"The process the watchdog interrupted and the restored processes that were suspended run again."

	^ self heldProcessesBy: 'resumeInterrupted' and: 'resumeRestoredProcesses'
]

{ #category : 'operations' }
GtLWorkSession >> resumeInterruptedProcess [
	^ self evaluateOnTheWatchdog: 'resumeInterrupted'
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

{ #category : 'descriptor' }
GtLWorkSession >> rowProblems [
	^ {descriptorReadProblem.
		imageController worldMarkingProblem} reject: [ :each | each isNil ]
]

{ #category : 'agent' }
GtLWorkSession >> runAgentSettings [
	"The agent kind's settings the current run, else the latest one, started with; nil for runs from before the settings were recorded."

	^ ((self currentRun ifNil: [ self latestRun ])
		ifNotNil: [ :aRun | aRun claudeSettings ])
		ifNotNil: [ :aDictionary | spec agentKind settings class fromSpecDictionary: aDictionary ]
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
	"True when the image's last status says it runs (it neither quit nor failed) workbench code that reads an older session.json format than this manager writes for it: it cannot read its descriptor again until it restarts with code that reads it (a push of this manager's code; an image that keeps its own code reads it only once that code is newer). An image that crashed while ready counts as running: the side that writes nothing."

	| aStatus |
	aStatus := self imageController readImageStatus ifNil: [ ^ false ].
	(aStatus isQuitting or: [ aStatus isFailed ]) ifTrue: [ ^ false ].
	^ (aStatus readsDescriptorFormat: GtLWorkSessionDescriptor currentFormatVersion)
		not
]

{ #category : 'api' }
GtLWorkSession >> sendPrompt: aString [
	"What sending a prompt to me means: continue the current conversation when it can be continued, starting my stopped image first (Continue); else start a new conversation, as the Chat's Send does. Refused with the reason when neither can run: I have no agent, or a Claude in Terminal run is alive."

	self hasAgent
		ifFalse: [ ^ queue
				submit: (self
						newOperation: #launchAgent
						with: (GtLAgentLaunch newConversationWith: aString))
				gate: [ self noAgentReason ] ].
	(self status allows: #continueFromStopped)
		ifTrue: [ ^ self
				submitOperation: #continueFromStopped
				with: (GtLAgentLaunch resumeWith: aString) ].
	^ self
		launch: ((self promptLaunch ifNil: [ GtLAgentLaunch resumeWith: '' ])
				withPrompt: aString)
]

{ #category : 'accessing' }
GtLWorkSession >> services [
	^ services
]

{ #category : 'image' }
GtLWorkSession >> sessionImageCode [
	"What the manager knows of the workbench code of the image: the status of its last start that ran, else what the image source says before a start."

	self imageController readImageStatus
		ifNotNil: [ :aStatus | aStatus isFailed ifFalse: [ ^ GtLSessionImageCode fromStatus: aStatus ] ].
	^ (spec notNil and: [ spec imageSource notNil ])
		ifTrue: [ spec imageSource sessionImageCodeIn: workbench ]
		ifFalse: [ GtLSessionImageCode unknown: 'the work session has no image source' ]
]

{ #category : 'creating' }
GtLWorkSession >> setName: aString created: aDateAndTime [
	name := aString.
	id := aString.
	created := aDateAndTime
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
	"The record of the agent folder that owns the entry's key (the configuration, a group, a session image), else the one that would write it for this work session; nil without an agent folder."

	agentFolder ifNil: [ ^ nil ].
	^ (agentFolder records
		detect: [ :each | each ownsKey: anEntry keyText in: anEntry file ]
		ifNone: [ nil ]) ifNil: [ self configurationRecord ]
]

{ #category : 'agent' }
GtLWorkSession >> setupResult [
	^ setupResult
]

{ #category : 'agent' }
GtLWorkSession >> setupResult: aString [
	setupResult := aString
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

{ #category : 'views - support' }
GtLWorkSession >> signInTypeOverviewRows [
	"How the agent runs, and whether the workbench still offers its type: a work session keeps the type it was created with."

	^ (spec agentKind setupLongTextFor: spec in: workbench)
		ifNil: [ #() ]
		ifNotNil: [ :aText | 
			{GtLWorkSessionOverviewRow
					label: spec agentKind class setupRowLabel
					text: aText
					object: [ spec agentKind inspectableSetupFor: spec in: workbench ]} ]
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
		ifTrue: [ ^ #('the spec has an agent kind but no launch mode') ].
	^ #()
]

{ #category : 'operations' }
GtLWorkSession >> startImage [
	^ self submitOperation: #startImage
]

{ #category : 'image' }
GtLWorkSession >> startInImage: aService step: aStep [
	| aResult |
	aResult := self controlChannel
			evaluate: (GtLStartupRun sourceToStartAddedServiceNamed: aService name).
	aResult isSuccess
		ifFalse: [ self error: aService name , ' did not start: ' , aResult errorText ].
	self adoptBoundPorts: {aService name -> aResult value} asDictionary.
	self writeDescriptor.
	aStep message: aService name , ' bound on ' , aResult value printString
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

{ #category : 'status' }
GtLWorkSession >> status [
	^ (GtLWorkSessionStatus
		facts: facts
		busy: queue current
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
GtLWorkSession >> submit: anOperation [
	^ queue submit: anOperation
]

{ #category : 'operations' }
GtLWorkSession >> submit: aKind building: aBlock [
	^ self submit: (self newOperation: aKind building: aBlock)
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
	"For a caller that cannot confirm (the manager agent through MCP, an API without a person): the plan is built first, and a plan that needs confirmation is refused with what it would lose. The operation that runs is the plan that was checked."

	| aPlan |
	aPlan := (GtLWorkSessionAction
			kind: (workbench registry kindAt: aKey)
			workSession: self) plan.
	aPlan isPending ifFalse: [ ^ aPlan ].
	^ queue
		submit: aPlan
		gate: [ (self status refusalReasonFor: aKey)
				ifNil: [ aPlan refusalWithoutConfirmation ] ]
]

{ #category : 'image processes' }
GtLWorkSession >> suspendRestoredProcesses [
	"The processes that were running evaluated code when the image was saved stop, held for Resume or Terminate."

	^ self submitOperation: #suspendRestoredProcesses
]

{ #category : 'api' }
GtLWorkSession >> syncChangesAfter: aCheckpointOrNil [
	"An explicit sync of the manager's changes after the checkpoint (all of them for nil) to this running image; the operation's result is the image's report."

	^ self
		submitOperation: #syncChanges
		with: (GtLSyncRequest after: aCheckpointOrNil)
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
	aKey = 'imageProcess'
		ifTrue: [ ^ imageController restoreFrom: aDescriptorOnDisk imageProcess ].
	aKey = 'spec'
		ifTrue: [ spec := GtLWorkSessionSpec fromDictionary: aDescriptorOnDisk spec asDictionary.
			^ services := (spec services
					collect: [ :each | GtLWorkSessionService spec: each ]) asOrderedCollection ]
]

{ #category : 'private - probes' }
GtLWorkSession >> tellAfterTheNextProbe: anOperation [
	self endsMutex
		critical: [ self endsAwaitingAProbe add: anOperation -> self probesStarted ]
]

{ #category : 'private - probes' }
GtLWorkSession >> tellTheEndOf: anOperation [
	"In a process of its own, so a block that waits or runs long never holds up the probe."

	| aBlock aProcess |
	aBlock := [ [ anOperation tellEndObservers ]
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
	^ self
		heldProcessesBy: 'terminateInterrupted'
		and: 'terminateRestoredProcesses'
]

{ #category : 'operations' }
GtLWorkSession >> terminateInterruptedProcess [
	^ self evaluateOnTheWatchdog: 'terminateInterrupted'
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

{ #category : 'actions' }
GtLWorkSession >> toolbarActions [
	"The allowed actions of the toolbar kinds; their gate is the queue's, so none while another manager holds the lease. Agent launches need a prompt and a choice of MCP service: the Chat's composer offers them (agentLaunchChoices)."

	^ self actions
		select: [ :each | each kind isToolbarAction and: [ each isAllowed ] ]
]

{ #category : 'api' }
GtLWorkSession >> updateImage [
	"Refresh, replay the saved changes through the code transfer, start the image again (GtLImageRefresh)."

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
		session: (installation
				ifNotNil: [ :anInstallation | 
					(GtLInstallationVersion of: anInstallation directory) release
						ifNil: [ anInstallation version ] ])
		manager: workbench managerVersion release
]

{ #category : 'private - waiting' }
GtLWorkSession >> waitForTheEndOf: anOperation until: aDeadline [
	"Whether anOperation's whenEnded: blocks would run before aDeadline; one that another manager runs is not followed."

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
	"For instance #waitingForYou: the agent finished its task, and lastResponse has its answer; answers my status then (waitUntilState:agentState:within:)."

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
		ifNotNil: [ | aSent aGathered |
			aSent := GtLSentChanges in: directory.
			aGathered := (GtLEpiceaExchange workSession: self) gatheredFile.
			theRows
				add: {'Sent files'. aSent files size printString , ' replayed at every start'. aSent};
				add: {'Gathered'.
						aGathered file exists
							ifTrue: [ ([ aGathered entries size printString ] on: Error do: [ :anError | '?' ])
									, ' changes in ' , aGathered file basename , ', inside this folder' ]
							ifFalse: [ 'nothing gathered' ].
						aGathered file};
				add: {'Applied in the manager'.
						(GtLWorkSessionDeletion workSession: self withAgentFolder: false)
							changesAppliedInTheManager printString , ' changes'.
						nil} ].
	#(#stopImage #killImage #delete) do: [ :aKey | theRows add: (self lossRowOf: aKey) ].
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

{ #category : 'image' }
GtLWorkSession >> workbenchCodeText [
	^ spec codeSync label , ': ' , self sessionImageCode description
]

{ #category : 'descriptor' }
GtLWorkSession >> writeDescriptor [
	"The lease holder is the only writer of session.json, under the work session's mutex. The write is a read-modify-write: what another object persisted meanwhile is merged first, per key: disk wins unless this object changed it. A file of an older format is backed up once before it is first written in the current one. Once the folder went to trash nothing is written: a late writer would bring the folder back."

	^ self
		critical: [ | aDescriptorOnDisk |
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
			descriptor ]
]

{ #category : 'descriptor' }
GtLWorkSession >> writeResolvedConfigurationParts [
	"When the session image writes the agent folder, it reads the configuration parts from the descriptor (GtLAgentConfigurationSource)."

	spec agentConfigurationSource writeResolvedConfigurationPartsOf: self
]

{ #category : 'descriptor' }
GtLWorkSession >> writeResolvedConfigurationPartsIntoTheDescriptor [
	"The configuration parts as they are now (an instructions page read again) go into the descriptor; the spec keeps its snapshot."

	resolvedConfigurationParts := (spec configurationParts
			collect: [ :each | each resolvedIn: workbench lepiterDatabase ]) asArray.
	self writeDescriptor
]
