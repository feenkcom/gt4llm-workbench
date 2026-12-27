"
I am the ACP run mode: the agent runs through its ACP adapter inside the agent image, where the user follows and answers it in an ACP tab.

ACP (Agent Client Protocol) is the protocol of an adapter program that wraps a coding agent; {{gtPackage:Gt4Llm-ACP}} is its client in the agent image. A launch installs the adapter the agent kind pins ({{gtClass:GtLAcpAdapter}}; the work session keeps the version of its first launch), checks that the image can drive it, and starts the ACP session in the image through its control channel ({{gtClass:GtLAcpSessionDriver}}).

The same channel gives the conversation id (the adapter assigns it, so it is always captured), the run's liveness and context usage, and the permission requests and questions the run waits for. The workbench can answer them (Answer permission), each to the run that asked, which an image without a GT window needs. While the run is alive a prompt goes into the live session ({{gtMethod:GtLAcpLaunchMode>>#canPromptTheLiveRun:in:}}); otherwise Continue starts a new adapter that loads or resumes the conversation by its id.

An image that does not answer, or whose channel is not verified, makes the liveness unknown, never gone, so a busy image keeps its run.
"
Class {
	#name : 'GtLAcpLaunchMode',
	#superclass : 'GtLAgentLaunchMode',
	#instVars : [
		'adapter'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'form' }
GtLAcpLaunchMode class >> formLabel [
	<gtLWorkbenchFormChoice: 2>
	^ 'ACP'
]

{ #category : 'persistence' }
GtLAcpLaunchMode class >> jsonType [
	^ 'acp'
]

{ #category : 'form' }
GtLAcpLaunchMode class >> useFormChoiceIn: aRequest [
	aRequest useLaunchMode: GtLAcpLaunchMode new
]

{ #category : 'launching' }
GtLAcpLaunchMode >> abandon: aRun in: aWorkSession after: anOperation [
	"The agent image may run an ACP session for a launch that failed, timed out or was cancelled: it is stopped there by its launch id. When the image does not answer, it is possibly alive and the run stays open."

	| aResult |
	(self hasSentStartIn: anOperation) ifFalse: [ ^ nil ].
	aResult := aWorkSession controlChannel
			ifNil: [ GtLRemoteResult error: 'no control channel' ]
			ifNotNil: [ :aChannel | 
				aChannel
					evaluate: 'GtLAcpSessionDriver current stop: ' , aRun launchId printString ].
	aResult isSuccess
		ifFalse: [ ^ 'the ACP session of this launch is possibly alive in the image: '
				, aResult errorText ].
	aRun
		endBecause: (aResult value = 'notRunning'
				ifTrue: [ 'launch abandoned: the image confirms no ACP session runs for it (notRunning)' ]
				ifFalse: [ 'launch abandoned: its ACP session in the image was stopped (' , aResult value
						, ')' ])
		at: aWorkSession now.
	^ aRun endReason
]

{ #category : 'launching' }
GtLAcpLaunchMode >> acpServerEntriesOf: aRun in: aWorkSession [
	"The run's servers, unless the agent kind's delivery leaves them to the agent folder's .mcp.json, which the adapter reads."

	| aKind |
	aKind := aWorkSession spec agentKind.
	aKind mcpDelivery sendsServersThroughAcp ifFalse: [ ^ #() ].
	^ ((aKind mcpServersOf: aRun in: aWorkSession)
		collect: [ :aServer | aServer acpEntryIn: aWorkSession ]) asArray
]

{ #category : 'agent' }
GtLAcpLaunchMode >> acpToolCallSourceFor: aToolUseId in: aWorkSession [
	aToolUseId ifNil: [ ^ nil ].
	^ 'GtLAcpSessionDriver current toolCallWithId: ' , aToolUseId printString
		, ' of: '
		, (aWorkSession currentRun ifNil: [ '' ] ifNotNil: [ :aRun | aRun launchId ])
				printString
]

{ #category : 'accessing' }
GtLAcpLaunchMode >> adapter [
	^ adapter
]

{ #category : 'accessing' }
GtLAcpLaunchMode >> adapterFor: anAgentKind [
	"The adapter of anAgentKind: the one pinned at the first launch of the work session when it is that kind's package (a work session keeps the version it started with), else the kind's pin."

	^ (adapter notNil
		and: [ adapter packageName = anAgentKind acpAdapter packageName ])
		ifTrue: [ adapter ]
		ifFalse: [ anAgentKind acpAdapter ]
]

{ #category : 'accessing' }
GtLAcpLaunchMode >> adapterIn: aWorkSession [
	^ self adapterFor: aWorkSession spec agentKind
]

{ #category : 'permissions' }
GtLAcpLaunchMode >> addAnswerActionsTo: aPlan answer: anAnswer host: aHost [
	(aPlan add: (GtLAnswerAgentAction answer: anAnswer)) beCommitPoint
]

{ #category : 'launching' }
GtLAcpLaunchMode >> addOpenGtWindowActionsTo: aPlan host: aHost [
	aPlan add: GtLOpenAcpTabAction new
]

{ #category : 'launching' }
GtLAcpLaunchMode >> addPromptActionsTo: aPlan run: aRun prompt: aDictionary host: aHost [
	^ aPlan add: (GtLSendAcpPromptAction run: aRun prompt: aDictionary)
]

{ #category : 'steps' }
GtLAcpLaunchMode >> addStartActionsTo: aPlan launchStep: anIndex host: aHost [
	aPlan add: (GtLProvisionAcpAdapterAction launchStep: anIndex).
	(aPlan add: GtLCheckImageDrivesAcpAction new) role: #guard.
	(aPlan add: (GtLStartAcpSessionAction launchStep: anIndex))
		beCommitPoint.
	aPlan add: (GtLWaitForAcpSessionAction launchStep: anIndex)
]

{ #category : 'permissions' }
GtLAcpLaunchMode >> answerLaunch: aLaunchId driverMessage: aMessageSource selector: aSelector answer: aText in: aWorkSession [
	"The answer goes to the run whose request was listed (aLaunchId), never to a later one."

	| aRun aReply |
	aRun := aWorkSession currentRun.
	((self isLiveRun: aRun) and: [ aRun launchId = aLaunchId ])
		ifFalse: [ self
				error: 'the run ' , aLaunchId printString
						, ' that asked has ended: its request is no longer pending' ].
	aReply := self
			evaluate: (self
					driverSource: aMessageSource
					for: aSelector
					orElse: self olderDriverRefusal)
			in: aWorkSession.
	aReply = 'answered'
		ifFalse: [ self
				error: (aReply = 'not pending'
						ifTrue: [ 'the request is no longer pending: it was answered or cancelled' ]
						ifFalse: [ aReply ]) ].
	^ 'answered: ' , aText
]

{ #category : 'launching' }
GtLAcpLaunchMode >> asksForStrictClaudeCode: anAgentKind [
	"Claude Code through ACP is strict when its delivery is: claude-agent-acp takes strictMcpConfig from the Claude Code options of the request."

	^ anAgentKind mcpDelivery isStrict
		and: [ anAgentKind acpClientClassName = GtLAcpSessionDriver defaultClientClassName ]
]

{ #category : 'launching' }
GtLAcpLaunchMode >> canPromptTheLiveRun: aRun in: aWorkSession [
	"The ACP session of a live run runs in the agent image: the driver gives it the prompt."

	^ aRun notNil and: [ aRun hasEnded not and: [ aWorkSession status isAgentRunAlive ] ]

]

{ #category : 'accessing' }
GtLAcpLaunchMode >> capabilities [
	"The run's agent process is the adapter, owned by the agent image's ACP connection: its liveness comes through the channel. Its permission requests can be answered through the channel too, without the ACP tab."

	^ super capabilities
		at: #canContinue put: true;
		at: #hasProcess put: true;
		at: #canSendInput put: true;
		at: #canAnswerPermissions put: true;
		yourself
]

{ #category : 'identity' }
GtLAcpLaunchMode >> captureIdentityOf: aRun from: aState in: aWorkSession [
	"The adapter's session id is the agent's conversation id: the transcript lands where the agent kind's reader looks. A continue keeps the id, the transcript and what was read of it."

	| aConversation anId |
	anId := aState at: 'conversationId'.
	aConversation := self conversationOf: aRun in: aWorkSession.
	aConversation conversationId = anId
		ifFalse: [ aConversation
				captureId: anId
				transcriptFile: (aWorkSession spec agentKind transcriptFileFor: anId in: aWorkSession) ].
	(aConversation runs copyWithout: aRun)
		do: [ :each | 
			each hasEnded
				ifFalse: [ each endBecause: 'continued by run ' , aRun launchId at: aWorkSession now ] ]
]

{ #category : 'launching' }
GtLAcpLaunchMode >> checkImageCanDriveAcpIn: aWorkSession [
	"The driver is bootstrapped into every agent image, but it drives Gt4Llm-ACP, which only some images have, and the ACP client of the agent kind, which older GT versions do not have. A driver of older workbench code (an image that keeps its own) starts Claude Code for every request: another agent is refused before it is sent."

	| anAgentKind theClasses |
	anAgentKind := aWorkSession spec agentKind.
	theClasses := {anAgentKind acpClientClassName asSymbol.
			#GtLACPSessionRegistry}.
	(self
		evaluate: '(' , theClasses printString
				, ' allSatisfy: [ :each | Smalltalk includesKey: each ]) printString'
		in: aWorkSession) = 'true'
		ifFalse: [ self
				error: 'the agent image cannot drive ' , anAgentKind label
						, ' through ACP: it has no Gt4Llm-ACP with ' , (', ' join: theClasses)
						, ' (an older GT)' ].
	(anAgentKind acpClientClassName = GtLAcpSessionDriver defaultClientClassName
		or: [ (self
				evaluate: '(GtLAcpSessionDriver class canUnderstand: #defaultClientClassName) printString'
				in: aWorkSession) = 'true' ])
		ifFalse: [ self
				error: 'the agent image keeps older workbench code, whose ACP driver starts only Claude Code: start it with Agent image code: Take the workbench image''s code to run '
						, anAgentKind label , ' through ACP' ].
	^ 'the agent image has Gt4Llm-ACP with ' , theClasses first
]

{ #category : 'channel' }
GtLAcpLaunchMode >> contextUsageIn: aState [
	"A state without contextUsed and contextSize has no context usage."

	| aUsed aSize |
	aUsed := aState at: 'contextUsed' ifAbsent: [ ^ nil ].
	aSize := aState at: 'contextSize' ifAbsent: [ ^ nil ].
	^ GtLContextUsage
		used: aUsed
		of: aSize
		estimated: false
		from: 'ACP session'
]

{ #category : 'launching' }
GtLAcpLaunchMode >> continuedByLoadNote [
	^ 'this agent image''s gt4llm cannot resume an ACP session, so the Codex conversation is continued by load: the adapter replays it'
]

{ #category : 'launching' }
GtLAcpLaunchMode >> conversationOf: aRun in: aWorkSession [
	^ aWorkSession conversations detect: [ :each | each runs includes: aRun ]
]

{ #category : 'channel' }
GtLAcpLaunchMode >> driverSource: aMessageSource for: aSelector orElse: aText [
	"Newer driver API behind a guard: an older agent-image package answers aText instead of failing."

	^ '(GtLAcpSessionDriver current respondsTo: ' , aSelector printString
		, ') ifTrue: [ GtLAcpSessionDriver current ' , aMessageSource
		, ' ] ifFalse: [ ' , aText printString , ' ]'
]

{ #category : 'testing' }
GtLAcpLaunchMode >> drivesTheAgentThroughAcp [
	^ true
]

{ #category : 'launching' }
GtLAcpLaunchMode >> environmentFor: aRun in: aWorkSession [
	^ aWorkSession resolvedAgentEnvironment copy
		at: 'GTL_WORKBENCH_LAUNCH_ID' put: aRun launchId;
		addAll: (aWorkSession spec agentKind launchVariablesFor: aRun in: aWorkSession);
		yourself
]

{ #category : 'channel' }
GtLAcpLaunchMode >> evaluate: aSourceString in: aWorkSession [
	| aResult |
	aResult := (aWorkSession controlChannel
			ifNil: [ self error: 'the agent image has no control channel' ])
			evaluate: aSourceString.
	aResult isSuccess
		ifFalse: [ self error: 'the agent image did not answer: ' , aResult errorText ].
	^ aResult value
]

{ #category : 'accessing' }
GtLAcpLaunchMode >> formChoice [
	^ #acp
]

{ #category : 'accessing' }
GtLAcpLaunchMode >> identityModeFor: anAgentKind [
	"Settled by probes: the adapter assigns the session id itself (it overrides a pre-assigned one), so the conversation captures it."

	^ #captured
]

{ #category : 'launching' }
GtLAcpLaunchMode >> imageReadsClaudeCodeOptionsIn: aWorkSession [
	"Whether the driver of the agent image passes Claude Code options: its code has readsClaudeCodeOptions and its gt4llm takes SDK options."

	^ (self
		evaluate: '((GtLAcpSessionDriver class canUnderstand: #readsClaudeCodeOptions) and: [ GtLAcpSessionDriver readsClaudeCodeOptions ]) printString'
		in: aWorkSession) = 'true'
]

{ #category : 'launching' }
GtLAcpLaunchMode >> imageResumesAcpSessionsIn: aWorkSession [
	"Whether the agent image's gt4llm resumes an ACP session (GtLAcpSessionDriver class>>#resumesSessions)."

	^ (self
		evaluate: '((GtLAcpSessionDriver class canUnderstand: #resumesSessions) and: [ GtLAcpSessionDriver resumesSessions ]) printString'
		in: aWorkSession) = 'true'
]

{ #category : 'initialization' }
GtLAcpLaunchMode >> initialize [
	super initialize
]

{ #category : 'channel' }
GtLAcpLaunchMode >> isImageGoneOf: aWorkSession [
	^ aWorkSession imageController identity
		ifNil: [ true ]
		ifNotNil: [ :anIdentity | (anIdentity isAliveIn: aWorkSession environment host processes) not ]
]

{ #category : 'testing' }
GtLAcpLaunchMode >> isLiveRun: aRunOrNil [
	^ aRunOrNil notNil and: [ aRunOrNil hasEnded not ]
]

{ #category : 'channel' }
GtLAcpLaunchMode >> isRunning: aRun in: aWorkSession [
	"Not known to be gone: an unknown liveness keeps the run, so a busy or unreachable image never ends it for good."

	^ (self livenessOf: aRun in: aWorkSession) isGone not
]

{ #category : 'windows' }
GtLAcpLaunchMode >> isSettledTab: aTabStateOrNil [
	aTabStateOrNil ifNil: [ ^ false ].
	^ aTabStateOrNil = 'opened'
		or: [ (aTabStateOrNil beginsWith: 'failed')
				or: [ aTabStateOrNil beginsWith: 'no world' ] ]
]

{ #category : 'accessing' }
GtLAcpLaunchMode >> label [
	^ 'acp'
]

{ #category : 'channel' }
GtLAcpLaunchMode >> livenessOf: aRun in: aWorkSession [
	"Only evidence ends a run: the image process is gone, or the driver in the VM the channel verified says the launch does not run. A channel that is not verified for that VM, or does not answer, is no evidence. A pending permission request of the ACP session, whether a ready session is prompting, how many of its prompts ended and why the latest did, and the context it uses reach the facts."

	| aChannel aResult aState |
	(self isLiveRun: aRun) ifFalse: [ ^ GtLAgentLiveness gone ].
	(self isImageGoneOf: aWorkSession) ifTrue: [ ^ GtLAgentLiveness gone ].
	aChannel := aWorkSession controlChannel.
	(aChannel notNil
		and: [ aChannel isVerified
				and: [ aChannel isSameVmSessionAs: aWorkSession imageController identity ] ])
		ifFalse: [ ^ GtLAgentLiveness unknown ].
	aResult := aChannel
			evaluate: 'GtLAcpSessionDriver current stateOf: ' , aRun launchId printString.
	aResult isSuccess ifFalse: [ ^ GtLAgentLiveness unknown ].
	aState := STON fromString: aResult value.
	(#('starting' 'stopping' 'ready') includes: (aState at: 'state'))
		ifFalse: [ ^ GtLAgentLiveness gone ].
	^ (GtLAgentLiveness
		aliveNeedingPermission: (aState at: 'needsPermission' ifAbsent: [ false ]) = true
		working: ((aState at: 'state') = 'ready'
				ifTrue: [ aState at: 'working' ifAbsent: [ nil ] ]
				ifFalse: [ nil ]))
		setContextUsage: (self contextUsageIn: aState);
		setCompletedPrompts: (aState at: 'completedPrompts' ifAbsent: [ nil ])
			stopReason: (aState at: 'stopReason' ifAbsent: [ nil ]);
		yourself
]

{ #category : 'validation' }
GtLAcpLaunchMode >> mcpDeliveryNoteFor: anAgentKind [
	^ anAgentKind mcpDeliveryNoteThroughAcp
]

{ #category : 'launching' }
GtLAcpLaunchMode >> notStrictNote [
	^ 'this agent image''s gt4llm cannot pass Claude Code options through ACP, so the run is not strict: your own Claude MCP servers also reach the agent'
]

{ #category : 'validation' }
GtLAcpLaunchMode >> notesFor: aRequest [
	"What the agent kind does not get through ACP, and, without a GT window at start, that the ACP tab is not there to answer permission prompts and questions: they wait, and the workbench answers them (Answer permission), unless the agent acts without asking."

	| aSpec aChoice theNotes |
	aRequest ifNil: [ ^ #() ].
	aSpec := aRequest spec.
	theNotes := OrderedCollection new.
	aSpec agentKind ifNotNil: [ :aKind | theNotes addAll: aKind notesThroughAcp ].
	aChoice := GtLWindowChoice closestTo: aSpec.
	(aChoice opensAWorldAtStart
		or: [ aSpec agentKind notNil and: [ aSpec agentKind actsWithoutAsking ] ])
		ifTrue: [ ^ theNotes asArray ].
	theNotes
		add: (aChoice canOpenAWindowLater
				ifTrue: [ 'No window yet: the ACP tab opens with Open a GT window; until then permission prompts and questions wait (the list shows "needs permission") for Answer permission' ]
				ifFalse: [ 'Headless: the ACP tab never opens; permission prompts and questions wait (the list shows "needs permission") for Answer permission, or start it later with Start with a GT window' ]).
	^ theNotes asArray
]

{ #category : 'permissions' }
GtLAcpLaunchMode >> olderDriverRefusal [
	^ 'this agent-image package cannot answer the agent: open a GT window'
]

{ #category : 'windows' }
GtLAcpLaunchMode >> olderDriverTabText [
	^ 'older agent-image package: open the ACP session from the ACP registry tool'
]

{ #category : 'windows' }
GtLAcpLaunchMode >> openTabOf: aRun in: aWorkSession step: aStep [
	"The agent image waits for the marked world as long as a launch may take; I wait a little longer, so its own no world or failure arrives."

	| aWait anAnswer aState |
	(self isLiveRun: aRun)
		ifFalse: [ ^ 'no live ACP run: there is no tab to open' ].
	aWait := aWorkSession workbench settings agentLaunchTimeout.
	anAnswer := self
			evaluate: (self
					driverSource: 'openToolsInMarkedWorldWithin: '
							, aWait asSeconds printString
					for: #openToolsInMarkedWorldWithin:
					orElse: self olderDriverTabText)
			in: aWorkSession.
	anAnswer = self olderDriverTabText ifTrue: [ ^ anAnswer ].
	((STON fromString: anAnswer) includes: aRun launchId)
		ifFalse: [ ^ 'the ACP tab of run ' , aRun launchId , ' is open already' ].
	(aStep
		waitUntil: [ aState := self polledStateOf: aRun in: aWorkSession.
			aState notNil
				and: [ (aState at: 'state') ~= 'ready'
						or: [ self isSettledTab: (aState at: 'tab' ifAbsent: [ nil ]) ] ] ]
		timeout: aWait + 10 seconds)
		ifFalse: [ self
				error: 'the ACP tab did not open within ' , (aWait + 10 seconds) printString ].
	(aState at: 'state') = 'ready'
		ifFalse: [ self
				error: 'the ACP run ' , aRun launchId , ' ended before its tab opened ('
						, (aState at: 'state') , ')' ].
	(aState at: 'tab') = 'opened'
		ifFalse: [ self error: 'the ACP tab did not open: ' , (aState at: 'tab') ].
	^ 'the ACP tab of run ' , aRun launchId , ' opened'
]

{ #category : 'launching' }
GtLAcpLaunchMode >> outcomeOf: aRun from: aState in: aWorkSession [
	"The notes of the start, such as an option the adapter does not offer, join the started message."

	| aConversationId |
	(aState at: 'state') = 'ready'
		ifFalse: [ ^ GtLLaunchOutcome
				failed: (aState
						at: 'message'
						ifPresent: [ :aMessage | self readableFailure: aMessage ]
						ifAbsent: [ 'the ACP session is ' , (aState at: 'state') ]) ].
	self
		captureIdentityOf: aRun
		from: aState
		in: aWorkSession.
	aConversationId := (self conversationOf: aRun in: aWorkSession) conversationId.
	^ GtLLaunchOutcome
		started: aConversationId
		message: 'started ' , aConversationId printString
				, ((aState at: 'tab' ifAbsent: [ nil ])
						ifNil: [ '' ]
						ifNotNil: [ :aTab | '; ACP tab: ' , aTab ])
				, ((aState at: 'notes' ifAbsent: [ nil ])
						ifNil: [ '' ]
						ifNotNil: [ :theNotes | '; ' , theNotes ])
]

{ #category : 'permissions' }
GtLAcpLaunchMode >> pendingRequestsFrom: aText of: aRun then: aBlock [
	"The driver answers a STON list, or a text that says why it cannot."

	(aText beginsWith: '[') ifFalse: [ ^ aBlock value: #() value: aText ].
	aBlock
		value: ((STON fromString: aText)
				collect: [ :each | 
					((each at: 'kind' ifAbsent: [ 'permission' ]) = 'question'
						ifTrue: [ GtLPendingQuestion ]
						ifFalse: [ GtLPendingPermission ])
						fromDictionary: each
						launchId: aRun launchId ]) asArray
		value: nil
]

{ #category : 'launching' }
GtLAcpLaunchMode >> permissionModeFor: aWorkSession [
	"The mode of the ACP session comes from the agent kind's settings, as for Terminal, in the adapter's spelling, nil when it is left to the agent folder. Prompts are answered in the ACP tab of the agent image, or from the workbench (Answer permission)."

	^ aWorkSession spec agentKind settings acpModeId
]

{ #category : 'channel' }
GtLAcpLaunchMode >> polledStateOf: aRun in: aWorkSession [
	"One poll of the driver's state; a poll the image does not answer in time (busy) is no answer, so the wait goes on."

	| aResult |
	aResult := (aWorkSession controlChannel ifNil: [ ^ nil ])
			evaluate: 'GtLAcpSessionDriver current stateOf: ' , aRun launchId printString.
	aResult isSuccess ifFalse: [ ^ nil ].
	^ STON fromString: aResult value
]

{ #category : 'launching' }
GtLAcpLaunchMode >> prepare: aRun in: aWorkSession launch: anAgentLaunch [
	"The request for the agent image, and the run's MCP configuration: the ACP session gets its servers in the request; the file serves the resume line outside."

	| aFile |
	self writeMcpConfigurationOf: aRun in: aWorkSession.
	aFile := self requestFileOf: aRun in: aWorkSession.
	aWorkSession environment host
		write: (STONJSON
				toStringPretty: (self
						requestFor: aRun
						in: aWorkSession
						launch: anAgentLaunch))
		to: aFile.
	^ aFile fullName
]

{ #category : 'launching' }
GtLAcpLaunchMode >> printedValueOf: aKey in: aString [
	"The String value under aKey in the print string of a dictionary, or nil."

	^ (aString
		regex: '''' , aKey , '''->''[^'']*'''
		matchesCollect: [ :each | each ])
		ifEmpty: [ nil ]
		ifNotEmpty: [ :theMatches | (theMatches first copyAfter: $>) copyWithout: $' ]
]

{ #category : 'launching' }
GtLAcpLaunchMode >> promptSourceFor: aRun prompt: aString [
	"Works with any agent-image package that has the driver: sessionAt: and the ACP session's prompt:, which only sends the request."

	^ '(GtLAcpSessionDriver current sessionAt: ' , aRun launchId printString
		, ') ifNil: [ ''the agent image has no ACP session for run ' , aRun launchId
		, ''' ] ifNotNil: [ :aSession | aSession canPrompt ifTrue: [ aSession prompt: '
		, aString printString
		, '. ''sent'' ] ifFalse: [ ''the ACP session cannot take a prompt now'' ] ]'

]

{ #category : 'launching' }
GtLAcpLaunchMode >> provision: aRun in: aWorkSession step: aStep [
	"The adapter is pinned in the work session's spec here, at its first launch: the record names the version that ran."

	adapter := self adapterIn: aWorkSession.
	aRun
		agentVersion: adapter binaryName , ' ' , (adapter provisionIn: aWorkSession step: aStep).
	aWorkSession writeDescriptor.
	aStep message: aRun agentVersion
]

{ #category : 'permissions' }
GtLAcpLaunchMode >> readPendingRequestsIn: aWorkSession then: aBlock [
	"Through the workbench's scheduler, never in the caller's process: aBlock gets the requests and nil, or none and why."

	| aRun |
	aRun := aWorkSession currentRun.
	(self isLiveRun: aRun) ifFalse: [ ^ aBlock value: #() value: nil ].
	(GtLImageEvaluation
		workSession: aWorkSession
		source: (self
				driverSource: 'pendingRequestsOf: ' , aRun launchId printString
				for: #pendingRequestsOf:
				orElse: self olderDriverRefusal)
		whenDone: [ :anEvaluation | 
			anEvaluation result isSuccess
				ifTrue: [ self
						pendingRequestsFrom: anEvaluation result value
						of: aRun
						then: aBlock ]
				ifFalse: [ aBlock
						value: #()
						value: 'the agent image did not answer: ' , anEvaluation result errorText asString ] ])
		start
]

{ #category : 'serialization' }
GtLAcpLaunchMode >> readSpecParameters: aDictionary [
	super readSpecParameters: aDictionary.
	(aDictionary includesKey: 'adapterPackage')
		ifTrue: [ adapter := GtLAcpAdapter
					packageName: (aDictionary at: 'adapterPackage')
					version: (aDictionary at: 'adapterVersion') ]
]

{ #category : 'launching' }
GtLAcpLaunchMode >> readableFailure: aString [
	"An older agent image reports an ACP error as the print string of its dictionary: keep its message and code, the details of its data, and what the driver appended after it (such as the model asked for). A print string that is cut has nothing appended."

	| aMessage aCode aDetails anEnd |
	(aString beginsWith: 'a Dictionary(') ifFalse: [ ^ aString ].
	aMessage := (self printedValueOf: 'message' in: aString) ifNil: [ ^ aString ].
	aCode := (aString regex: '''code''->-?[0-9]+' matchesCollect: [ :each | each ])
			ifEmpty: [ nil ]
			ifNotEmpty: [ :theMatches | theMatches first copyAfter: $> ].
	aDetails := self printedValueOf: 'details' in: aString.
	anEnd := aString findLastOccurrenceOfString: ' )' startingAt: 1.
	^ String
		streamContents: [ :aStream | 
			aStream nextPutAll: aMessage.
			aCode ifNotNil: [ aStream nextPutAll: ' (' , aCode , ')' ].
			aDetails ifNotNil: [ aStream nextPutAll: ': ' , aDetails ].
			anEnd > 0 ifTrue: [ aStream nextPutAll: (aString allButFirst: anEnd + 1) ] ]
]

{ #category : 'validation' }
GtLAcpLaunchMode >> refusalToRun: anAgentKind [
	^ anAgentKind runsThroughAcp
		ifTrue: [ nil ]
		ifFalse: [ anAgentKind label , ' cannot run through ACP: it has no ACP adapter' ]
]

{ #category : 'launching' }
GtLAcpLaunchMode >> requestFileOf: aRun in: aWorkSession [
	^ aWorkSession fileNamed: 'acp-' , aRun launchId , '.json'
]

{ #category : 'launching' }
GtLAcpLaunchMode >> requestFor: aRun in: aWorkSession launch: anAgentLaunch [
	"What the agent image needs to start or continue the ACP session, without the environment: its values are never written to files. The client names the agent kind's ACP client class (older drivers ignore it and start Claude Code: checkImageCanDriveAcpIn: refuses another agent there). The names of the agent harness variables travel, so the image removes them from what the adapter inherits, and so do the names the agent kind's setup removes. The agent kind's settings travel as entries the driver applies once the session exists. An image that starts without a world is told not to wait for one: its tab opens with Open a GT window (an older driver ignores the key and waits). A strict delivery of Claude Code asks for strictMcpConfig in the Claude Code options (claudeCodeOptions), which the start drops, with a note, when the agent image's gt4llm cannot pass them."

	| anAgentKind aRequest |
	anAgentKind := aWorkSession spec agentKind.
	aRequest := OrderedDictionary new
			at: 'formatVersion' put: GtLAcpSessionDriver requestFormat version;
			at: 'launchId' put: aRun launchId;
			at: 'client' put: anAgentKind acpClientClassName;
			at: 'directory' put: aWorkSession agentFolder directory fullName;
			at: 'prompt' put: (aRun prompt ifNil: [ '' ]);
			at: 'resume'
				put: (anAgentLaunch isContinuation
						ifTrue: [ (self conversationOf: aRun in: aWorkSession) conversationId ]);
			at: 'mcpServers' put: (self acpServerEntriesOf: aRun in: aWorkSession);
			at: 'executable'
				put: ((self adapterIn: aWorkSession) executableIn: aWorkSession) fullName;
			at: 'arguments' put: #();
			addAll: anAgentKind acpRequestEntries;
			at: 'permissionMode' put: (self permissionModeFor: aWorkSession);
			at: 'removedVariables'
				put: ((GtLCommand harnessVariablesIn: Dictionary new)
						, anAgentKind removedVariableNames) asArray;
			at: 'removedPrefixes' put: GtLCommand harnessVariablePrefixes;
			yourself.
	(self asksForStrictClaudeCode: anAgentKind)
		ifTrue: [ aRequest
				at: 'claudeCodeOptions' put: {'strictMcpConfig' -> true} asDictionary;
				at: 'nonStrictDeliveryLabel' put: GtLRunMcpDelivery formLabel ].
	(GtLWindowChoice closestTo: aWorkSession spec) opensAWorldAtStart
		ifFalse: [ aRequest at: 'worldTimeoutSeconds' put: 0 ].
	^ aRequest
]

{ #category : 'launching' }
GtLAcpLaunchMode >> resumeLineFor: aConversation in: aWorkSession [
	"Resuming outside while the ACP agent runs would give the transcript two writers: the line is offered only when the last probe saw no live run (cached facts)."

	(aWorkSession facts notNil and: [ aWorkSession facts agentRunAlive ])
		ifTrue: [ ^ nil ].
	^ super resumeLineFor: aConversation in: aWorkSession
]

{ #category : 'launching' }
GtLAcpLaunchMode >> sendPrompt: aString to: aRun in: aWorkSession [
	"The live ACP session gets the prompt, and the run is marked prompted."

	| anAnswer |
	anAnswer := self
			evaluate: (self promptSourceFor: aRun prompt: aString)
			in: aWorkSession.
	anAnswer = 'sent' ifFalse: [ self error: anAnswer asString ].
	aRun
		consume: ((GtLAgentEvent
				launchId: aRun launchId
				kind: #prompted
				time: aWorkSession now)
				detail: 'prompted from the workbench';
				data: {'prompt' -> aString} asDictionary;
				yourself).
	^ 'sent to the ACP session of run ' , aRun launchId
]

{ #category : 'accessing' }
GtLAcpLaunchMode >> sessionPropertiesOf: aWorkSession [
	"A run that has not ended has a live ACP session in the agent image; the expander asks it in the background."

	^ (aWorkSession currentRun notNil and: [ aWorkSession currentRun hasEnded not ])
		ifTrue: [ GtLAcpSessionProperties workSession: aWorkSession ]
		ifFalse: [ super sessionPropertiesOf: aWorkSession ]
]

{ #category : 'conversations' }
GtLAcpLaunchMode >> setsAsideOtherTranscriptsOfAContinuedConversation [
	"claude-agent-acp (0.114.0) replays the history from the first project folder, by name, that holds <id>.jsonl, not from the folder it runs in."

	^ true
]

{ #category : 'launching' }
GtLAcpLaunchMode >> start: aRun in: aWorkSession [
	"Starts the ACP session in the agent image; answers what the step says. Claude Code options the image cannot pass are left out of the request, and the answer says that the run is not strict. A Codex conversation is continued by resume when the image's gt4llm can, asked before the start; otherwise the request says it is continued by load, and the answer says so."

	| aRequest theNotes |
	aRequest := self startRequestFor: aRun in: aWorkSession.
	theNotes := OrderedCollection new.
	((aRequest includesKey: 'claudeCodeOptions')
		and: [ (self imageReadsClaudeCodeOptionsIn: aWorkSession) not ])
		ifTrue: [ aRequest removeKey: 'claudeCodeOptions'.
			aRun beNotStrict.
			theNotes add: self notStrictNote ].
	((aRequest at: 'client' ifAbsent: [ nil ]) = 'GtLACPCodexClient'
		and: [ (aRequest at: 'resume' ifAbsent: [ nil ]) notNil
				and: [ (self imageResumesAcpSessionsIn: aWorkSession) not ] ])
		ifTrue: [ aRequest at: 'codexContinuesBy' put: 'load'.
			theNotes add: self continuedByLoadNote ].
	^ (self evaluate: (self startExpressionOf: aRequest) in: aWorkSession) asString
		, (String
				streamContents: [ :aStream | theNotes do: [ :each | aStream nextPutAll: '; ' , each ] ])
]

{ #category : 'launching' }
GtLAcpLaunchMode >> startExpressionOf: aRequest [
	^ 'GtLAcpSessionDriver current startFromSton: '
		, (STON toString: aRequest) printString
]

{ #category : 'launching' }
GtLAcpLaunchMode >> startRequestFor: aRun in: aWorkSession [
	"The request Prepare launch wrote, with the environment, which is never written to a file."

	| aRequest |
	aRequest := STONJSON
			fromString: (self requestFileOf: aRun in: aWorkSession) contents.
	aRequest at: 'environment' put: (self environmentFor: aRun in: aWorkSession).
	^ aRequest
]

{ #category : 'launching' }
GtLAcpLaunchMode >> startStepLabel [
	^ 'Start the ACP session in the image'
]

{ #category : 'channel' }
GtLAcpLaunchMode >> stop: aRun in: aWorkSession [
	| aResult |
	(self isLiveRun: aRun) ifFalse: [ ^ #notRunning ].
	aResult := self
			evaluate: 'GtLAcpSessionDriver current stop: ' , aRun launchId printString
			in: aWorkSession.
	aRun
		endBecause: 'stopped by the workbench (' , aResult , ')'
		at: aWorkSession now.
	aWorkSession writeDescriptor.
	^ aResult
]

{ #category : 'launching' }
GtLAcpLaunchMode >> waitForSessionOf: aRun in: aWorkSession step: aStep [
	| aState |
	^ (aStep
		waitUntil: [ aState := self polledStateOf: aRun in: aWorkSession.
			aState notNil and: [ (aState at: 'state') ~= 'starting' ] ]
		timeout: aWorkSession workbench settings agentLaunchTimeout)
		ifTrue: [ self
				outcomeOf: aRun
				from: aState
				in: aWorkSession ]
		ifFalse: [ GtLLaunchOutcome
				timedOut: 'no ACP session after '
						, aWorkSession workbench settings agentLaunchTimeout printString ]
]

{ #category : 'serialization' }
GtLAcpLaunchMode >> writeSpecParametersTo: aDictionary [
	"A spec whose first launch has not pinned the adapter yet names none: the agent kind's pin applies."

	super writeSpecParametersTo: aDictionary.
	adapter
		ifNotNil: [ aDictionary
				at: 'adapterPackage' put: adapter packageName;
				at: 'adapterVersion' put: adapter version ]
]
