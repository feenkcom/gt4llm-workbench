"
I test the ACP run mode ({{gtClass:GtLAcpRunMode}}): how the workbench image runs an agent through its ACP adapter inside the agent image, and follows, prompts, answers and stops it.

I cover:
- the adapter: it is installed once per version, by one installer at a time, which takes over the lock of a dead install ({{gtMethod:GtLWorkbenchAcpExamples>>#acpAdapterIsSharedPerVersion}})
- the launch: a guard refuses an image that cannot drive ACP; the start's request carries the Claude settings and the MCP configuration, and its trace keeps no environment; the wait captures the conversation id
- a launch that fails, times out or is cancelled stops its session in the image
- liveness through the control channel: the status follows whether the session prompts or asks for permission, a run is gone when its image is gone or was restarted, and a channel that cannot connect or hangs keeps the run
- turns and answers: the end of a turn keeps its answer, a prompt cancelled in the tab ends no turn, and the transcript is read into the Chat
- prompting: a prompt goes into a live session that waits ({{gtMethod:GtLWorkbenchAcpExamples>>#acpPromptToALiveIdleSessionGoesIntoIt}}), an empty one leaves it waiting, and Continue is refused while the agent works
- continuing: a conversation never prompted starts a new one, and a plan shown while the run lived is stale once it ended
- permission requests and questions: the workbench answers them only to the run that asked ({{gtMethod:GtLWorkbenchAcpExamples>>#answerAgentResolvesTheChosenOption}})
- the GT window: Open a GT window opens the ACP tab ({{gtMethod:GtLWorkbenchAcpExamples>>#openAGtWindowOpensTheAcpTab}}), a session started without a window defers it, and a headless one never opens it, so its prompts wait for Answer the agent

No adapter or agent image runs: the workbench is in memory on a fake operating system, the npm install is a fake program ({{gtClass:GtLFakeNpmProgram}}), and {{gtClass:GtLFakeAcpImage}} plays the agent image's ACP driver behind the fake control channel.

{{gtExample:GtLWorkbenchAcpExamples>>#acpLaunchCapturesTheIdentity|codeExpanded=false|previewExpanded=true|previewShow=#gtConversationsFor:|previewHeight=250}}
"
Class {
	#name : 'GtLWorkbenchAcpExamples',
	#superclass : 'Object',
	#instVars : [
		'acpImages'
	],
	#category : 'Gt4Llm-Workbench-Examples-Agent',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Agent'
}

{ #category : 'examples - prompt' }
GtLWorkbenchAcpExamples >> aBashCommandInTheSecondOfACancelledPromptIsALocalCommand [
	"A bash-mode command written in the same second as a prompt the user cancelled in the ACP tab is a local command, and the cancelled prompt stays interrupted: the run noted the cancel by the second of the prompt's turn (GtLAgentRun>>#hasCancelled:), and a local command is a turn of its own, which the agent did not work on (GtLAgentConversation>>#lastAgentTurnIn:), so it is neither interrupted nor the agent's turn."

	<gtExample>
	<return: #GtLWorkSession>
	| aWorkSession aRun aViews aChat theTurns |
	aWorkSession := self acpPromptCancelledInTheTabEndsNoTurn.
	aRun := aWorkSession agent currentRun.
	aViews := GtLWorkSessionViewsExamples new.
	aWorkSession agent currentConversation transcriptFile
		writeStreamDo: [ :aStream | 
			aStream setToEnd.
			{aViews records
					user: '<bash-input>git status</bash-input>'
					at: aRun startedAt + 1 second.
				aViews records
					user: '<bash-stdout>On branch main</bash-stdout><bash-stderr></bash-stderr>'
					at: aRun startedAt + 1 second}
				do: [ :each | 
					aStream
						nextPutAll: each;
						lf ] ].
	aWorkSession workbench monitor tick.
	aChat := aWorkSession sessionChat.
	theTurns := aChat turns.
	self assert: theTurns size equals: 2.
	self assert: theTurns last promptLine equals: '! git status'.
	self assert: (aChat stateOf: theTurns last) kind equals: #localCommand.
	self assert: (aChat stateOf: theTurns first) kind equals: #interrupted.
	GtLWorkSessionChatExamples new
		assertTheChatsOfTheWorkSessionAgree: aWorkSession.
	^ aWorkSession
]

{ #category : 'examples - continue' }
GtLWorkbenchAcpExamples >> aContinuePlanShownWhileTheRunLivedIsStaleOnceTheRunEnded [
	"Continue the conversation, shown while the ACP run lives, prompts that run. When the adapter loses the session outside the workbench, the next probe changes the fact promptableLiveRun, so the shown plan is refused as stale instead of failing at its prompt; a fresh plan starts a new run."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-6 a plan is stale when a fact its planner read changed, also the live run Continue the conversation would prompt'>
	| aWorkSession anImage aShown anOperation aFresh |
	aWorkSession := self acpWorkSessionStartedWithoutAPrompt.
	anImage := self acpImageOf: aWorkSession workbench.
	aShown := aWorkSession
			newOperation: #continueConversation
			with: (GtLAgentLaunch continueConversationWith: 'Explain BlElement').
	aShown buildSteps.
	self
		assert: (aShown plan steps collect: [ :each | each action class jsonType ]) asArray
		equals: #('agent.acp.sendPrompt').
	self assert: (aShown plan basis keys includes: 'promptableLiveRun').
	anImage loseSession.
	aWorkSession workbench monitor
		tick;
		probeAll.
	self assert: aWorkSession agent currentRun hasEnded.
	anOperation := aWorkSession submissions submit: aShown confirmed: nil.
	self assert: anOperation isRefused.
	self
		assert: (anOperation summary includesSubstring: 'promptableLiveRun')
		description: [ anOperation summary ].
	aFresh := aWorkSession
			newOperation: #continueConversation
			with: (GtLAgentLaunch continueConversationWith: 'Explain BlElement').
	aFresh buildSteps.
	self
		assert: (aFresh plan steps collect: [ :each | each action class jsonType ]) asArray
				first
		equals: 'agent.prepareLaunch'.
	^ anOperation
]

{ #category : 'examples' }
GtLWorkbenchAcpExamples >> aLockWithoutAStartTimeIsStaleOnlyWhenItsPidIsGone [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-15 the lock of an owner of another VM that could not read its start time is taken over only when no process has its pid: a live owner keeps it'>
	| aWorkbench aFlight aLiveOwner aGoneOwner aLive |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aFlight := GtLMakeOnce
			lock: (GtLLockFile on: aWorkbench layout root / 'example.lock')
			host: aWorkbench system host
			subject: 'install of example'.
	aLive := aWorkbench system host processes
			newProcess: #install
			command: 'install of example'.
	aLiveOwner := OrderedDictionary new
			at: 'pid' put: aLive identity pid;
			at: 'vmSessionId' put: 'another VM session';
			at: 'token' put: 'its install';
			yourself.
	aGoneOwner := OrderedDictionary new
			at: 'pid' put: 999999;
			at: 'vmSessionId' put: 'another VM session';
			at: 'token' put: 'its install';
			yourself.
	self assert: (GtLProcessIdentity fromDictionary: aLiveOwner) startTime isNil.
	self assert: (aFlight isStale: aLiveOwner) not.
	self assert: (aFlight isStale: aGoneOwner).
	^ aFlight
]

{ #category : 'examples' }
GtLWorkbenchAcpExamples >> aMakeOnceTakesOverTheLockOfADeadOwner [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-15 agent-workbench/rule-12 the owner of a make-once lock is its process identity, a token and its subject: an owner of this VM session is gone when its token is not in flight, an owner of another VM when its process is not alive, and the lock of a gone owner is taken over; a lock that names no process is never taken over'>
	| aWorkbench aLock aFlight aThisVmOwner aDeadOwner aNoProcessOwner theAnswers |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aLock := GtLLockFile on: aWorkbench layout root / 'example.lock'.
	aFlight := GtLMakeOnce
			lock: aLock
			host: aWorkbench system host
			subject: 'install of example'.
	self
		assert: ((GtLProcessIdentity fromDictionary: aFlight owner)
				isSameProcessAs: aWorkbench system host processes ownIdentity).
	self assert: (aFlight owner at: 'subject') equals: 'install of example'.
	aThisVmOwner := OrderedDictionary new
			at: 'vmSessionId' put: GtLMakeOnce currentVmSessionId;
			at: 'token' put: 'the running install';
			yourself.
	aDeadOwner := (GtLProcessIdentity
			pid: 999999
			startTime: 'Wed Dec  2 10:00:00 2026') asDictionary
			at: 'vmSessionId' put: 'another VM session';
			at: 'token' put: 'its install';
			yourself.
	aNoProcessOwner := OrderedDictionary new
			at: 'vmSessionId' put: 'another VM session';
			at: 'token' put: 'x';
			yourself.
	theAnswers := OrderedCollection new.
	GtLMakeOnce
		running: 'the running install'
		during: [ theAnswers add: (aFlight isStale: aThisVmOwner) ].
	theAnswers
		add: (aFlight isStale: aThisVmOwner);
		add: (aFlight isStale: aDeadOwner);
		add: (aFlight isStale: aNoProcessOwner).
	self assert: theAnswers asArray equals: #(false true true false).
	self assert: (aLock createWith: aDeadOwner).
	self
		assert: (aLock
				acquireWith: aFlight owner
				ifStale: [ :theOwner | aFlight isStale: theOwner ]).
	self assert: (aFlight isMine: aLock contents).
	self
		assert: (aLock
				acquireWith: aDeadOwner
				ifStale: [ :theOwner | 
					GtLMakeOnce
						running: (aFlight owner at: 'token')
						during: [ aFlight isStale: theOwner ] ]) not.
	^ aLock contents
]

{ #category : 'examples - permissions' }
GtLWorkbenchAcpExamples >> aRefusedAnswerLeavesTheRequestsPageReady [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.7 an answer the submissions refuse (another operation runs) ends on the Requests page as any other: the request''s buttons are enabled again and the page shows the refusal'>
	| aWorkSession anAcpImage aPage aBusy anOperation |
	aWorkSession := self acpLaunchCapturesTheIdentity.
	anAcpImage := self acpImageOf: aWorkSession workbench.
	anAcpImage ask: (anAcpImage permissionRequestOf: nil).
	aWorkSession workbench monitor probeAll.
	aPage := GtLPendingAgentRequests workSession: aWorkSession.
	aPage refresh.
	aWorkSession system scheduler: GtLSteppedScheduler new.
	aBusy := aWorkSession stopAgent.
	self assert: aBusy isPending.
	anOperation := aPage answer: aPage requests first with: 'allow'.
	self assert: anOperation isRefused.
	self assert: (aPage isAnswering: aPage requests first) not.
	self assert: aPage outcome equals: anOperation summary.
	self assert: anAcpImage permissionAnswers isEmpty.
	^ aPage
]

{ #category : 'examples' }
GtLWorkbenchAcpExamples >> acpAdapterIsSharedPerVersion [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.7 agent-workbench/rule-15 one shared, immutable install of the adapter per pinned version under downloads/acp/<package>@<version>, installed once for all work sessions; nothing of it in an agent folder'>
	| aWorkbench aFirst aSecond anAdapter theInstalls |
	aWorkbench := self workbenchWithNpm: #installs.
	self acpImageOf: aWorkbench.
	aFirst := (aWorkbench create: (self acpRequestIn: aWorkbench)) workSession.
	aSecond := (aWorkbench
			create: ((self acpRequestIn: aWorkbench)
					title: 'A second session';
					yourself)) workSession.
	self assert: aSecond agent currentRun outcome kind equals: #started.
	anAdapter := aFirst spec runMode adapter.
	self
		assert: (anAdapter directoryIn: aFirst)
		equals: (aWorkbench layout downloadsDirectory / 'acp'
				resolveString: '@agentclientprotocol/claude-agent-acp@0.114.0').
	self
		assert: (anAdapter directoryIn: aSecond)
		equals: (anAdapter directoryIn: aFirst).
	self assert: (anAdapter isInstalledIn: aFirst).
	theInstalls := aWorkbench system host processes commands
			select: [ :each | each executable = 'npm' ].
	self assert: theInstalls size equals: 1.
	self assert: (aFirst agentFolder directory / '.gtl-acp') exists not.
	self
		assert: ((self evaluationsOf: aSecond including: 'startFromSton:') first
				includesSubstring: (anAdapter executableIn: aFirst) fullName).
	^ aWorkbench
]

{ #category : 'examples' }
GtLWorkbenchAcpExamples >> acpContinueGoesIntoTheConversation [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.7 agent-workbench/client-6.5 Continue on an ACP work session whose run is gone while its image runs (the image lost the session): a new run of the same conversation, sent to the ACP session of the image (resume by its captured id); the adapter is installed once'>
	| aWorkSession aFirstRun anOperation aSecondRun aRequest theInstalls |
	aWorkSession := self acpWaitingForYou.
	aFirstRun := aWorkSession agent currentRun.
	(self acpImageOf: aWorkSession workbench) restart.
	aWorkSession workbench monitor probeAll.
	self assert: aFirstRun hasEnded.
	self assert: (aWorkSession status allows: #continueConversation).
	anOperation := aWorkSession
			launch: (GtLAgentLaunch continueConversationWith: 'And now?').
	self assert: anOperation isDone description: [ anOperation summary ].
	aSecondRun := aWorkSession agent currentRun.
	self assert: aSecondRun ~~ aFirstRun.
	self assert: aWorkSession agent conversations size equals: 1.
	self assert: (aWorkSession agent currentConversation runs includes: aFirstRun).
	aRequest := STONJSON
			fromString: (aWorkSession fileNamed: 'acp-' , aSecondRun launchId , '.json') contents.
	self
		assert: (aRequest at: 'resume')
		equals: aWorkSession agent currentConversation conversationId.
	self assert: (aRequest at: 'prompt') equals: 'And now?'.
	theInstalls := aWorkSession system host processes commands
			select: [ :each | each executable = 'npm' ].
	self assert: theInstalls size equals: 1.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchAcpExamples >> acpContinueIsRefusedWhileTheAgentWorks [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.7 agent-workbench/rule-4 Continue on a working ACP agent is refused with a reason: the running turn is never killed; the image is not asked'>
	| aWorkSession anOperation |
	aWorkSession := self acpLaunchCapturesTheIdentity.
	aWorkSession workbench monitor probeAll.
	self assert: aWorkSession status agentState equals: #working.
	self assert: (aWorkSession status allows: #continueConversation) not.
	self
		assert: ((aWorkSession status refusalReasonFor: #continueConversation)
				includesSubstring: 'working').
	anOperation := aWorkSession launch: (GtLAgentLaunch continueConversationWith: 'And now?').
	self assert: anOperation isRefused.
	self
		assert: (self evaluationsOf: aWorkSession including: 'startFromSton:') size
		equals: 1.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchAcpExamples >> acpContinueOfANeverPromptedConversationStartsANewOne [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.7 agent-workbench/request-4.2 Start and continue on a stopped ACP session whose conversation was never prompted starts the image and a new conversation: the adapter cannot load a conversation it never kept (Resource not found), and the plan''s step says so'>
	| aWorkSession aStop anOperation aRequest |
	aWorkSession := self acpWorkSessionStartedWithoutAPrompt.
	aStop := aWorkSession submitOperation: #stopImage.
	self assert: aStop isDone description: [ aStop summary ].
	self assert: aWorkSession agent currentConversation canBeContinued not.
	anOperation := aWorkSession submitOperation: #startAndContinue.
	self assert: anOperation isDone description: [ anOperation summary ].
	self assert: aWorkSession agent conversations size equals: 2.
	self assert: aWorkSession agent currentRun outcome kind equals: #started.
	aRequest := STONJSON
			fromString: (aWorkSession
					fileNamed: 'acp-' , aWorkSession agent currentRun launchId , '.json')
					contents.
	self assert: (aRequest at: 'resume') isNil.
	self
		assert: ((anOperation steps detect: [ :each | each label = 'Prepare launch' ]) message
				includesSubstring: 'never prompted').
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchAcpExamples >> acpContinueReadsTheTranscriptOnce [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.7 a continued ACP conversation keeps its transcript and what the monitor read of it: no turn is read twice (seen live: 3 prompts became 6 turns)'>
	| aWorkSession |
	aWorkSession := self acpTranscriptReadIntoTheChat.
	self assert: aWorkSession sessionChat turns size equals: 2.
	self workSessions
		writeHookRecord: 'stop'
		of: aWorkSession
		data: Dictionary new.
	aWorkSession workbench monitor tick.
	self
		assert: (aWorkSession launch: (GtLAgentLaunch continueConversationWith: 'And now?'))
				isDone.
	aWorkSession workbench monitor tick.
	self assert: aWorkSession sessionChat turns size equals: 2.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchAcpExamples >> acpContinueWithoutAPromptLeavesTheLiveSessionWaiting [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.7 agent-workbench/request-4.2 Continue without a prompt on a live ACP session that waits, prompted before or not, sends nothing: the session is neither closed nor loaded again, and no second conversation or adapter starts'>
	| aWorkSession anAcpImage aRun anOperation |
	aWorkSession := self acpWorkSessionStartedWithoutAPrompt.
	anAcpImage := self acpImageOf: aWorkSession workbench.
	aRun := aWorkSession agent currentRun.
	anOperation := aWorkSession submitOperation: #continueConversation.
	self assert: anOperation isDone description: [ anOperation summary ].
	self
		assert: (anOperation steps collect: [ :each | each label ]) asArray
		equals: #('Leave the ACP session waiting').
	self assert: aWorkSession agent currentRun == aRun.
	self assert: aRun hasEnded not.
	self assert: aWorkSession agent conversations size equals: 1.
	self assert: anAcpImage prompts isEmpty.
	self
		assert: (self evaluationsOf: aWorkSession including: 'startFromSton:') size
		equals: 1.
	aWorkSession := self acpWaitingForYou.
	aRun := aWorkSession agent currentRun.
	anOperation := aWorkSession submitOperation: #continueConversation.
	self
		assert: (anOperation steps collect: [ :each | each label ]) asArray
		equals: #('Leave the ACP session waiting').
	self assert: aWorkSession agent currentRun == aRun.
	self assert: aRun hasEnded not.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchAcpExamples >> acpConversationWithOnlyAFailedPromptCannotBeContinued [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.7 agent-workbench/request-4.2 a launch that failed sent nothing: a conversation whose only prompt is in a failed run is still one the adapter never kept, so Continue starts a new conversation instead of failing again'>
	| aWorkSession aConversation aFailedRun |
	aWorkSession := self acpWorkSessionStartedWithoutAPrompt.
	aConversation := aWorkSession agent currentConversation.
	aFailedRun := GtLAgentRun new
			launchId: 'failed1';
			prompt: 'Explain BlElement';
			outcome: (GtLLaunchOutcome failed: 'Resource not found (-32002)');
			yourself.
	aConversation runs add: aFailedRun.
	self assert: aFailedRun hasFailed.
	self assert: aConversation canBeContinued not.
	self
		assert: (aWorkSession agent
				launchToRun: (GtLAgentLaunch continueConversationWith: 'Explain BlElement'))
				isContinuation not.
	^ aConversation
]

{ #category : 'examples' }
GtLWorkbenchAcpExamples >> acpDriverKeepsEachRunApart [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.7 the fake image plays the driver per launch id: after a continue the first run is not live in the image and the second is ready; liveness asks for the current run only'>
	| aWorkSession aFirstRun aSecondRun |
	aWorkSession := self acpContinueGoesIntoTheConversation.
	aFirstRun := aWorkSession agent currentConversation runs first.
	aSecondRun := aWorkSession agent currentRun.
	self
		assert: ((STON
				fromString: ((self acpImageOf: aWorkSession workbench)
						stateTextFor: 'x stateOf: ' , aFirstRun launchId printString)) at: 'state')
				~= 'ready'.
	self
		assert: (aWorkSession spec runMode livenessOf: aSecondRun in: aWorkSession) isAlive.
	aWorkSession workbench monitor probeAll.
	self assert: aSecondRun hasEnded not.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchAcpExamples >> acpEndOfTurnKeepsTheAnswerAfterTheSessionEnds [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.2 the end of an ACP turn (the session stops prompting) ends the turn as a Stop hook would: the run records it, so the turn keeps its answer after the ACP session ends'>
	| aWorkSession anAcpImage aMonitor aTurn |
	aWorkSession := self acpLaunchCapturesTheIdentity.
	anAcpImage := self acpImageOf: aWorkSession workbench.
	aMonitor := aWorkSession workbench monitor.
	anAcpImage beWorking: true.
	aMonitor probeAll.
	GtLWorkbenchScriptingExamples new
		transcriptOf: aWorkSession
		prompt: 'Run the parser examples.'
		answer: 'All 12 parser examples pass.'
		at: aWorkSession agent currentRun startedAt + 1 second.
	aMonitor tick.
	aTurn := aWorkSession sessionChat turns last.
	self assert: aWorkSession workingTurn == aTurn.
	self assert: aWorkSession lastAnswer isNil.
	aWorkSession system clock advance: 10 seconds.
	anAcpImage beWorking: false.
	aMonitor probeAll.
	self assert: aWorkSession status agentState equals: #waitingForYou.
	self assert: aWorkSession agent currentRun latestEvent isTurnEnd.
	self assert: aWorkSession lastAnswer turn == aTurn.
	anAcpImage loseSession.
	aMonitor
		tick;
		probeAll.
	self assert: aWorkSession status agentState equals: #ended.
	self assert: (aWorkSession agent currentConversation hasEnded: aTurn).
	self
		assert: aWorkSession lastAnswer text
		equals: 'All 12 parser examples pass.'.
	self assert: (aWorkSession sessionChat stateOf: aTurn) text isEmptyOrNil.
	GtLWorkSessionChatExamples new assertTheChatsOfTheWorkSessionAgree: aWorkSession.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchAcpExamples >> acpFailureOfAnOlderImageReadsAsItsMessage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.7 an ACP error that an older agent image reports as the print string of its dictionary reads as its message and code'>
	| aText |
	aText := GtLAcpRunMode new
			readableFailure: 'a Dictionary(''code''->-32002 ''data''->a Dictionary(''sessionId''->''048095aa'' ) ''message''->''Resource not found'' )'.
	self assert: aText equals: 'Resource not found (-32002)'.
	self
		assert: (GtLAcpRunMode new readableFailure: 'the ACP session is starting')
		equals: 'the ACP session is starting'.
	^ aText

]

{ #category : 'fixtures' }
GtLWorkbenchAcpExamples >> acpImageOf: aWorkbench [
	"One fake agent image per workbench: its driver keeps the state of every launch."

	acpImages ifNil: [ acpImages := IdentityDictionary new ].
	^ acpImages
		at: aWorkbench
		ifAbsentPut: [ GtLFakeAcpImage installedIn: aWorkbench system host processes ]
]

{ #category : 'examples' }
GtLWorkbenchAcpExamples >> acpInAHeadlessImageIsValidAndItsPromptsWaitForTheWorkbench [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.8 Claude through ACP in a headless image is valid: its tab never opens, so the form says its permission prompts and questions wait for Answer the agent, unless the permission mode never asks, for No window too, where they wait until Open a GT window; the older Headless with One marked world is headless'>
	| aWorkbench aRequest |
	aWorkbench := self workbenchWithNpm: #installs.
	aRequest := self acpRequestIn: aWorkbench.
	aRequest useWindowChoice: #headless.
	self assert: aRequest spec vmMode equals: #headless.
	self assert: aRequest validate isEmpty.
	self
		assert: ((self promptsNoteOf: aRequest) beginsWith: 'Headless: the ACP tab never opens').
	aRequest useWindowChoice: #windowLater.
	self assert: aRequest validate isEmpty.
	self
		assert: ((self promptsNoteOf: aRequest)
				beginsWith: 'No window yet: the ACP tab opens with Open a GT window').
	aRequest claudePermissionMode: GtLClaudePermissionMode auto.
	self
		assert: ((self promptsNoteOf: aRequest)
				beginsWith: 'No window yet: the ACP tab opens with Open a GT window').
	aRequest claudePermissionMode: GtLClaudePermissionMode bypassPermissions.
	self assert: aRequest validate isEmpty.
	self assert: (self promptsNoteOf: aRequest) isNil.
	aRequest useWindowChoice: #headless.
	self assert: (self promptsNoteOf: aRequest) isNil.
	aRequest claudePermissionMode: GtLClaudePermissionMode dontAsk.
	self assert: (self promptsNoteOf: aRequest) isNil.
	aRequest claudePermissionMode: GtLClaudePermissionMode manual.
	aRequest
		vmMode: #headless;
		initialWorlds: #oneMarkedWorld.
	self
		assert: ((self promptsNoteOf: aRequest) beginsWith: 'Headless: the ACP tab never opens').
	^ aRequest
]

{ #category : 'examples' }
GtLWorkbenchAcpExamples >> acpLaunchCapturesTheIdentity [
	<gtExample>
	<return: #GtLWorkSession>
	<gtLRequirement: 'agent-workbench/request-1.7 the workbench image provisions the adapter and starts the ACP session in the agent image through the control channel; the ACP conversation captures the adapter''s session id; its transcript is where the Claude reader looks'>
	| aWorkbench anAcpImage anOperation aWorkSession aRun aConversation aStart |
	aWorkbench := self workbenchWithNpm: #installs.
	anAcpImage := self acpImageOf: aWorkbench.
	anOperation := aWorkbench create: (self acpRequestIn: aWorkbench).
	self assert: anOperation isDone description: [ anOperation summary ].
	aWorkSession := anOperation workSession.
	aRun := aWorkSession agent currentRun.
	self assert: aRun outcome kind equals: #started.
	self assert: aRun agentVersion equals: 'claude-agent-acp 0.114.0'.
	aConversation := aWorkSession agent currentConversation.
	self assert: aConversation identityMode equals: #captured.
	self assert: aConversation conversationId equals: anAcpImage conversationId.
	self
		assert: aConversation transcriptFile
		equals: (aWorkSession spec agentKind
				transcriptFileFor: anAcpImage conversationId
				in: aWorkSession).
	aStart := (self evaluationsOf: aWorkSession including: 'startFromSton:') first.
	self assert: (aStart includesSubstring: aWorkSession mcpService url).
	self assert: (aStart includesSubstring: 'GTL_WORKBENCH_LAUNCH_ID').
	self assert: (aStart includesSubstring: aWorkSession agentHome fullName).
	self
		assert: ((aWorkSession fileNamed: 'acp-' , aRun launchId , '.json') contents
				includesSubstring: aWorkSession agentHome fullName) not.
	self assert: (GtLAcpAdapter claudeAgentAcp executableIn: aWorkSession) exists.
	self assert: aWorkSession status agentState equals: #working.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchAcpExamples >> acpLaunchReportsTheTab [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.7 the ACP tab where permission requests are answered is reported in the wait step'>
	| aWorkbench anOperation |
	aWorkbench := self workbenchWithNpm: #installs.
	self acpImageOf: aWorkbench.
	anOperation := aWorkbench create: (self acpRequestIn: aWorkbench).
	self assert: anOperation isDone description: [ anOperation summary ].
	self
		assert: ((anOperation steps detect: [ :each | each label = 'Wait for the ACP session' ])
				message includesSubstring: 'ACP tab: requested').
	^ anOperation
]

{ #category : 'examples' }
GtLWorkbenchAcpExamples >> acpLaunchToleratesAPollTheImageDoesNotAnswer [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.7 agent-workbench/rule-17 a poll of the ACP state that the busy image does not answer is no answer: the wait goes on, the launch does not fail while the start goes on'>
	| aWorkbench anAcpImage thePolls anOperation |
	aWorkbench := self workbenchWithNpm: #installs.
	anAcpImage := self acpImageOf: aWorkbench.
	thePolls := 0.
	aWorkbench system host processes
		answer: [ :aSource | 
			thePolls := thePolls + 1.
			thePolls = 1 ifTrue: [ self error: 'the image is busy' ].
			anAcpImage stateTextFor: aSource ]
		toEvaluationsIncluding: 'stateOf:'.
	anOperation := aWorkbench create: (self acpRequestIn: aWorkbench).
	self assert: anOperation isDone description: [ anOperation summary ].
	self assert: thePolls >= 2.
	self
		assert: anOperation workSession agent currentRun outcome kind
		equals: #started.
	^ anOperation
]

{ #category : 'examples' }
GtLWorkbenchAcpExamples >> acpLivenessAndStopGoThroughTheChannel [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.7 agent-workbench/client-6.6 liveness and stop of an ACP run go through the control channel'>
	| aWorkSession aRun |
	aWorkSession := self acpLaunchCapturesTheIdentity.
	aRun := aWorkSession agent currentRun.
	aWorkSession workbench monitor probeAll.
	self assert: aRun hasEnded not.
	self
		assert: (self
				evaluationsOf: aWorkSession
				including: 'stateOf: ' , aRun launchId printString) size > 1.
	self assert: aWorkSession stopAgent isDone.
	self
		assert: (self evaluationsOf: aWorkSession including: 'current stop:') size
		equals: 1.
	self assert: aRun hasEnded.
	self assert: (aRun endReason includesSubstring: 'stopped by the workbench').
	self assert: aWorkSession status agentState equals: #ended.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchAcpExamples >> acpNeedsAnImageThatCanDriveAcp [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.7 the image-side dependency is checked: an agent image without Gt4Llm-ACP fails the launch at its own step, before any start is sent, and nothing is stopped in it'>
	| aWorkbench anOperation aWorkSession |
	aWorkbench := self workbenchWithNpm: #installs.
	(self acpImageOf: aWorkbench) beImageWithout: 'GtLACPClaudeCodeClient'.
	anOperation := aWorkbench create: (self acpRequestIn: aWorkbench).
	self assert: anOperation isFailed.
	self
		assert: anOperation failedStep label
		equals: 'Check that the agent image can drive ACP'.
	self assert: (anOperation summary includesSubstring: 'no Gt4Llm-ACP').
	aWorkSession := anOperation workSession.
	self
		assert: (self evaluationsOf: aWorkSession including: 'startFromSton:') isEmpty.
	self
		assert: (self evaluationsOf: aWorkSession including: 'current stop:') isEmpty.
	self assert: aWorkSession agent latestRun outcome kind equals: #failed.
	^ anOperation
]

{ #category : 'examples' }
GtLWorkbenchAcpExamples >> acpPermissionModeIsASettingOfTheLaunch [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.7 agent-workbench/client-6.4 agent-workbench/request-6.5 agent-workbench/request-9.10 the permission mode of the ACP session is a setting of the launch, by default the agent kind''s (as for Terminal); it reaches the image in the request; the ACP permission mode comes from the agent kind''s Claude settings, in the adapter''s spelling; the request file names its format version'>
	| aWorkSession aRequest aSettings |
	aWorkSession := self acpLaunchCapturesTheIdentity.
	aRequest := STONJSON
			fromString: (aWorkSession
					fileNamed: 'acp-' , aWorkSession agent currentRun launchId , '.json')
					contents.
	self
		assert: (aRequest at: 'permissionMode')
		equals: aWorkSession spec agentKind settings permissionMode acpId.
	self assert: ((aRequest at: 'removedVariables') includes: 'CLAUDECODE').
	self assert: (aRequest at: 'formatVersion') equals: 1.
	aSettings := aWorkSession spec agentKind settings copy.
	aSettings permissionMode: GtLClaudePermissionMode manual.
	self assert: (aWorkSession changeAgentSettings: aSettings) isNil.
	self
		assert: (aWorkSession spec runMode permissionModeFor: aWorkSession)
		equals: 'default'.
	self
		assert: (aWorkSession spec runMode asSpecDictionary includesKey: 'permissionMode') not.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchAcpExamples >> acpPermissionRequestReachesTheRow [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.7 agent-workbench/client-7.4 a pending permission request of the ACP session reaches the workbench image: the monitor''s probe sets the fact and the row says the agent needs permission'>
	| aWorkSession |
	aWorkSession := self acpLaunchCapturesTheIdentity.
	(self acpImageOf: aWorkSession workbench) askForPermission.
	aWorkSession workbench monitor probeAll.
	self assert: aWorkSession latestProbe agentLiveness needsPermission.
	self assert: aWorkSession status agentState equals: #needsPermission.
	self
		assert: (aWorkSession status label includesSubstring: 'agent needs your permission').
	^ aWorkSession
]

{ #category : 'fixtures' }
GtLWorkbenchAcpExamples >> acpProfile [
	^ GtLWorkbenchProfile
		name: 'Fake installation + Claude through ACP'
		description: 'For examples'
		template: (GtLWorkbenchProfile
				claudeThroughAcpTemplateFrom: self workSessions fakeInstallationSource)
]

{ #category : 'examples' }
GtLWorkbenchAcpExamples >> acpProfileIsBuiltIn [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.7 built-in profile GT release + Claude through ACP: Claude Code through ACP in a GT window, the adapter version pinned'>
	| aProfile aSpec aReadBack |
	aProfile := GtLWorkbenchProfile builtIns
			detect: [ :each | each name = 'GT release + Claude through ACP' ].
	aSpec := aProfile template.
	self assert: aSpec runMode formChoice equals: #acp.
	self assert: aSpec terminalApplication isNil.
	self assert: aSpec vmMode equals: #interactive.
	self assert: aSpec initialWorlds equals: #oneMarkedWorld.
	self
		assert: (aSpec runMode adapterFor: aSpec agentKind) version
		equals: '0.114.0'.
	aReadBack := aSpec runMode specCopy.
	self
		assert: (aReadBack adapterFor: aSpec agentKind) packageName
		equals: '@agentclientprotocol/claude-agent-acp'.
	self assert: (aReadBack adapterFor: aSpec agentKind) version equals: '0.114.0'.
	self assert: (aReadBack identityModeFor: aSpec agentKind) equals: #captured.
	self assert: (aReadBack capabilities at: #canSendInput).
	self assert: (aReadBack capabilities at: #canContinue).
	self assert: (aReadBack capabilities at: #hasProcess).
	^ aProfile
]

{ #category : 'examples' }
GtLWorkbenchAcpExamples >> acpPromptCancelledInTheTabEndsNoTurn [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.4 a prompt the user cancels in the ACP tab ends no turn: its interim text is not an answer'>
	| aWorkSession anAcpImage aMonitor aRun aTurn aViews |
	aWorkSession := self acpLaunchCapturesTheIdentity.
	anAcpImage := self acpImageOf: aWorkSession workbench.
	aMonitor := aWorkSession workbench monitor.
	aRun := aWorkSession agent currentRun.
	anAcpImage beWorking: true.
	anAcpImage countEndedPrompts.
	aMonitor probeAll.
	aViews := GtLWorkSessionViewsExamples new.
	aWorkSession agent currentConversation transcriptFile ensureCreateFile
		writeStreamDo: [ :aStream | 
			aStream setToEnd.
			{aViews records
					user: 'Reply with the word READY and nothing else.'
					at: aRun startedAt + 1 second}
				, (aViews records
						assistant: 'm1'
						content: {aViews records text: 'Let me check the folder first.'.
								aViews records
									tool: 'Bash'
									id: 't1'
									input: {'command' -> 'ls'} asOrderedDictionary}
						context: 1000
						output: 10
						at: aRun startedAt + 2 seconds)
				do: [ :each | 
					aStream
						nextPutAll: each;
						lf ] ].
	aMonitor tick.
	aTurn := aWorkSession sessionChat turns last.
	aWorkSession system clock advance: 10 seconds.
	anAcpImage endAPromptBecause: 'cancelled'.
	aMonitor
		tick;
		probeAll.
	self assert: (aRun events select: [ :each | each isTurnEnd ]) isEmpty.
	self assert: aWorkSession status agentState equals: #waitingForYou.
	self assert: (aWorkSession agent currentConversation hasEnded: aTurn) not.
	self assert: aWorkSession lastAnswer isNil.
	self
		assert: (aWorkSession sessionChat stateOf: aTurn) text
		equals: 'no answer: the turn was interrupted'.
	GtLWorkSessionChatExamples new assertTheChatsOfTheWorkSessionAgree: aWorkSession.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchAcpExamples >> acpPromptThatStopsForAnotherReasonThanACancelEndsItsTurn [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.4 a prompt that ends with another stop reason than cancelled (max_tokens, refusal, max_turn_requests) ends its turn, and the event says the reason'>
	| aWorkSession anAcpImage aMonitor aRun aTurn aRecords |
	aWorkSession := self acpLaunchCapturesTheIdentity.
	anAcpImage := self acpImageOf: aWorkSession workbench.
	aMonitor := aWorkSession workbench monitor.
	aRun := aWorkSession agent currentRun.
	anAcpImage beWorking: true.
	anAcpImage countEndedPrompts.
	aMonitor probeAll.
	aRecords := GtLClaudeTranscriptRecords new.
	self
		append: {aRecords
					user: 'Reply with the word READY and nothing else.'
					at: aRun startedAt + 1 second}
				, (aRecords
						assistant: 'm1'
						content: {aRecords text: 'The answer was cut here'}
						context: 1000
						output: 10
						at: aRun startedAt + 2 seconds)
		toTranscriptOf: aWorkSession.
	aMonitor tick.
	aTurn := aWorkSession sessionChat turns last.
	aWorkSession system clock advance: 10 seconds.
	anAcpImage endAPromptBecause: 'max_tokens'.
	aMonitor
		tick;
		probeAll.
	self
		assert: (aRun events collect: [ :each | each kind ]) asArray
		equals: #(#turnEnded).
	self
		assert: aRun events last detail
		equals: 'the ACP session ended its turn (max_tokens)'.
	self assert: (aWorkSession agent currentConversation hasEnded: aTurn).
	self assert: aWorkSession lastAnswer text equals: 'The answer was cut here'.
	GtLWorkSessionChatExamples new assertTheChatsOfTheWorkSessionAgree: aWorkSession.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchAcpExamples >> acpPromptToALiveIdleSessionGoesIntoIt [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.7 agent-workbench/request-4.2 a prompt sent from the workbench image to a live ACP session that waits goes into that session in the agent image: no new run, the adapter and the ACP tab stay, and a conversation that was never prompted is not reloaded'>
	| aWorkSession anAcpImage aRun anOperation |
	aWorkSession := self acpWorkSessionStartedWithoutAPrompt.
	anAcpImage := self acpImageOf: aWorkSession workbench.
	aRun := aWorkSession agent currentRun.
	anOperation := aWorkSession
			launch: (GtLAgentLaunch continueConversationWith: 'Explain BlElement').
	self assert: anOperation isDone description: [ anOperation summary ].
	self
		assert: (anOperation steps collect: [ :each | each label ]) asArray
		equals: #('Send the prompt to the ACP session').
	self assert: aWorkSession agent currentRun == aRun.
	self assert: aRun hasEnded not.
	self assert: aWorkSession agent currentConversation runs size equals: 1.
	self assert: anAcpImage prompts size equals: 1.
	self assert: (anAcpImage prompts first includesSubstring: 'Explain BlElement').
	self
		assert: (self evaluationsOf: aWorkSession including: 'startFromSton:') size
		equals: 1.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchAcpExamples >> acpPromptWithQuotesReachesTheDriverAsOneLiteral [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.7 a prompt with quotes, a backslash, a newline and Smalltalk code reaches the driver as the one literal argument of startFromSton:'>
	| aWorkbench aPrompt aRequest anOperation aStart aNode |
	aWorkbench := self workbenchWithNpm: #installs.
	self acpImageOf: aWorkbench.
	aPrompt := 'it''s ''''quoted'''' "x" \ ' , String cr
			, '] ifTrue: [ Smalltalk quit ]. '''.
	aRequest := self acpRequestIn: aWorkbench.
	aRequest prompt: aPrompt.
	anOperation := aWorkbench create: aRequest.
	self assert: anOperation isDone description: [ anOperation summary ].
	aStart := (self
			evaluationsOf: anOperation workSession
			including: 'startFromSton:') first.
	aNode := RBParser parseExpression: aStart.
	self assert: aNode isMessage.
	self assert: aNode selector equals: #startFromSton:.
	self assert: aNode arguments first isLiteralNode.
	self
		assert: ((STON fromString: aNode arguments first value) at: 'prompt')
		equals: aPrompt.
	^ anOperation
]

{ #category : 'examples' }
GtLWorkbenchAcpExamples >> acpRequestCarriesTheClaudeSettings [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.5 agent-workbench/request-7.1 agent-workbench/request-6.8 the Claude settings reach ACP in the request: the model with [1m], the effort, ultracode on, the language and the ACP id of the permission mode (default for manual); Bedrock reaches the adapter through the agent folder''s settings, not through the environment; an ACP session of a setup with its own Claude folder that removes the Bedrock names (the example gateway) gets that folder, and the image removes those names from what the adapter inherits'>
	| aWorkbench aRequest anOperation aWorkSession aJson aStart aGatewayRequest aGatewaySession aGatewayJson anEnvironment |
	aWorkbench := self workbenchWithNpm: #installs.
	self acpImageOf: aWorkbench.
	aRequest := self acpRequestIn: aWorkbench.
	aRequest
		claudeModel: 'opus';
		claudeContextSize: #extended;
		claudeEffort: 'high';
		claudeUltracode: true;
		claudePermissionMode: GtLClaudePermissionMode manual;
		claudeLanguage: 'German'.
	anOperation := aWorkbench create: aRequest.
	self assert: anOperation isDone description: [ anOperation summary ].
	aWorkSession := anOperation workSession.
	aJson := STONJSON
			fromString: (aWorkSession
					fileNamed: 'acp-' , aWorkSession agent currentRun launchId , '.json')
					contents.
	self assert: (aJson at: 'model') equals: 'opus[1m]'.
	self assert: (aJson at: 'effort') equals: 'high'.
	self assert: (aJson at: 'ultracode') equals: 'on'.
	self assert: (aJson at: 'language') equals: 'German'.
	self assert: (aJson at: 'permissionMode') equals: 'default'.
	aStart := (self evaluationsOf: aWorkSession including: 'startFromSton:') first.
	self assert: (aStart includesSubstring: 'AWS_PROFILE') not.
	self
		assert: (((GtLCanonicalJson
				readFile: aWorkSession agentFolder directory / '.claude' / 'settings.local.json')
				at: 'env') at: 'CLAUDE_CODE_USE_BEDROCK')
		equals: '1'.
	aGatewayRequest := (GtLWorkSessionRequest
			workbench: aWorkbench
			profile: (aWorkbench profileNamed: 'Fake installation + Claude through ACP'))
			title: 'Claude through a gateway';
			yourself.
	aGatewayRequest
		useClaudeSetup: (GtLExampleGatewayClaudeSetup new
				claudeFolder: (aWorkbench agentHome / '.claude-gateway') fullName;
				yourself).
	anOperation := aWorkbench create: aGatewayRequest.
	self assert: anOperation isDone description: [ anOperation summary ].
	aGatewaySession := anOperation workSession.
	aGatewayJson := STONJSON
			fromString: (aGatewaySession
					fileNamed: 'acp-' , aGatewaySession agent currentRun launchId , '.json')
					contents.
	self
		assert: ((aGatewayJson at: 'removedVariables') includes: 'CLAUDE_CODE_USE_BEDROCK').
	self assert: ((aGatewayJson at: 'removedVariables') includes: 'AWS_PROFILE').
	anEnvironment := aGatewaySession spec runMode
			environmentFor: aGatewaySession agent currentRun
			in: aGatewaySession.
	self assert: (anEnvironment includesKey: 'AWS_PROFILE') not.
	self
		assert: (anEnvironment at: 'CLAUDE_CONFIG_DIR')
		equals: aGatewaySession spec agentKind setup claudeFolder.
	^ aWorkSession
]

{ #category : 'fixtures' }
GtLWorkbenchAcpExamples >> acpRequestIn: aWorkbench [
	aWorkbench addProfile: self acpProfile.
	^ (GtLWorkSessionRequest
		workbench: aWorkbench
		profile: (aWorkbench profileNamed: 'Fake installation + Claude through ACP'))
		title: 'Fix the debugger';
		prompt: 'Reply with the word READY and nothing else.';
		yourself
]

{ #category : 'examples' }
GtLWorkbenchAcpExamples >> acpRunIsGoneWhenItsImageIsGone [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.7 agent-workbench/rule-9 evidence of gone: the image process of the run is dead; the monitor ends the run'>
	| aWorkSession aRun |
	aWorkSession := self acpLaunchCapturesTheIdentity.
	aRun := aWorkSession agent currentRun.
	aWorkSession system host processes crash: aWorkSession imageController identity.
	self
		assert: (aWorkSession spec runMode livenessOf: aRun in: aWorkSession) isGone.
	aWorkSession workbench monitor probeAll.
	self assert: aRun hasEnded.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchAcpExamples >> acpRunIsGoneWhenTheRestartedImageDoesNotKnowIt [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.7 agent-workbench/rule-10 evidence of gone: the driver of the VM the channel verified answers unknown for the launch (the image was restarted); the monitor ends the run'>
	| aWorkSession aRun |
	aWorkSession := self acpLaunchCapturesTheIdentity.
	aRun := aWorkSession agent currentRun.
	(self acpImageOf: aWorkSession workbench) restart.
	self
		assert: (aWorkSession spec runMode livenessOf: aRun in: aWorkSession) isGone.
	aWorkSession workbench monitor probeAll.
	self assert: aRun hasEnded.
	self assert: aWorkSession status agentState equals: #ended.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchAcpExamples >> acpRunSurvivesAChannelThatCannotConnect [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.7 agent-workbench/client-5.3 liveness has three values: a channel that is not connected (a workbench image restart onto a busy image) is unknown, and an unknown liveness keeps the run and Stop agent'>
	| aWorkSession aRun theFacts |
	aWorkSession := self acpLaunchCapturesTheIdentity.
	aRun := aWorkSession agent currentRun.
	aWorkSession imageController replaceChannelWith: nil.
	self
		assert: (aWorkSession spec runMode livenessOf: aRun in: aWorkSession) isUnknown.
	theFacts := GtLWorkSessionProbe new.
	aWorkSession workbench monitor addAgentFactsTo: theFacts for: aWorkSession.
	self assert: aRun hasEnded not.
	self assert: theFacts agentRunAlive.
	self assert: theFacts agentLiveness isUnknown.
	self assert: aWorkSession agent isRunAlive.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchAcpExamples >> acpRunSurvivesAChannelThatHangs [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.7 agent-workbench/rule-17 a poll of the ACP state that times out is no evidence: liveness is unknown and the run stays open'>
	| aWorkSession aRun aChannel theFacts |
	aWorkSession := self acpLaunchCapturesTheIdentity.
	aRun := aWorkSession agent currentRun.
	aChannel := aWorkSession imageController controlChannel.
	aChannel timeout: 50 milliSeconds.
	aWorkSession system host processes
		answer: [ :aSource | 
			(Delay forMilliseconds: 500) wait.
			(self acpImageOf: aWorkSession workbench) stateTextFor: aSource ]
		toEvaluationsIncluding: 'stateOf:'.
	self
		assert: (aWorkSession spec runMode livenessOf: aRun in: aWorkSession) isUnknown.
	theFacts := GtLWorkSessionProbe new.
	aWorkSession workbench monitor addAgentFactsTo: theFacts for: aWorkSession.
	self assert: aRun hasEnded not.
	self assert: theFacts agentLiveness isUnknown.
	self assert: aWorkSession agent isRunAlive.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchAcpExamples >> acpRunWritesItsMcpFileAndContinuesOnlyWhenNotAlive [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.7 agent-workbench/client-6.5 the per-run MCP file an ACP run names exists (the resume line uses it); the resume line is offered only when no run is alive (no second writer of the transcript)'>
	| aWorkSession aRun aLine |
	aWorkSession := self acpLaunchCapturesTheIdentity.
	aRun := aWorkSession agent currentRun.
	self assert: (aWorkSession mcpConfigurationFileOf: aRun) exists.
	aWorkSession workbench monitor probeAll.
	self assert: aWorkSession agent resumeLine isNil.
	self assert: aWorkSession stopAgent isDone.
	aWorkSession workbench monitor probeAll.
	aLine := aWorkSession agent resumeLine.
	self
		assert: (aLine includesSubstring: aWorkSession agent currentConversation conversationId).
	self
		assert: (aLine includesSubstring: (aWorkSession mcpConfigurationFileOf: aRun) fullName).
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchAcpExamples >> acpSessionLostByTheImageEndsTheRun [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-9 the monitor records the end of an ACP run whose session the image no longer runs'>
	| aWorkbench anAcpImage aWorkSession aRun |
	aWorkbench := self workbenchWithNpm: #installs.
	anAcpImage := self acpImageOf: aWorkbench.
	aWorkSession := (aWorkbench create: (self acpRequestIn: aWorkbench))
			workSession.
	aRun := aWorkSession agent currentRun.
	anAcpImage loseSession.
	aWorkbench monitor probeAll.
	self assert: aRun hasEnded.
	self assert: aWorkSession status agentState equals: #ended.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchAcpExamples >> acpSessionNeverReadyTimesOut [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-9 an ACP session that never gets its id times out after agentLaunchTimeout; the run is timed out, not current'>
	| aWorkbench anOperation aWorkSession |
	aWorkbench := self workbenchWithNpm: #installs.
	(self acpImageOf: aWorkbench) neverReady.
	anOperation := aWorkbench create: (self acpRequestIn: aWorkbench).
	self assert: anOperation isFailed.
	aWorkSession := anOperation workSession.
	self assert: aWorkSession agent latestRun outcome kind equals: #timedOut.
	self assert: aWorkSession agent currentConversation isNil.
	^ anOperation
]

{ #category : 'examples' }
GtLWorkbenchAcpExamples >> acpStartIsTracedWithoutTheEnvironment [
	"The ACP start sends the agent image its environment, as a literal of the call: the step's trace and the journal keep the call without that literal (Create journals in the workbench target's journal), so no value of the environment reaches a file."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.12 agent-workbench/rule-24 the trace of the ACP start and the journal line of its step keep the call without the literal that holds the environment: no environment value reaches the journal'>
	| aWorkbench anOperation aWorkSession theCalls aJournal theLines |
	aWorkbench := self workbenchWithNpm: #installs.
	self acpImageOf: aWorkbench.
	anOperation := aWorkbench create: (self acpRequestIn: aWorkbench).
	self assert: anOperation isDone description: [ anOperation summary ].
	aWorkSession := anOperation workSession.
	self
		assert: ((self evaluationsOf: aWorkSession including: 'startFromSton:') first
				includesSubstring: aWorkSession agentHome fullName).
	theCalls := (anOperation steps flatCollect: [ :each | each stepTrace entries ])
			select: [ :each | 
				(each isKindOf: GtLTraceRemoteCall)
					and: [ each source includesSubstring: 'startFromSton:' ] ].
	self assert: theCalls size equals: 1.
	self
		assert: theCalls first source
		equals: 'GtLAcpSessionDriver current startFromSton: ''…'''.
	aJournal := aWorkbench journal.
	theLines := aJournal file contents lines
			select: [ :each | each includesSubstring: 'startFromSton:' ].
	self assert: theLines notEmpty.
	self
		assert: (theLines allSatisfy: [ :each | each includesSubstring: 'startFromSton: ''…''' ]).
	self
		assert: (theLines
				noneSatisfy: [ :each | each includesSubstring: aWorkSession agentHome fullName ]).
	^ theCalls first
]

{ #category : 'examples' }
GtLWorkbenchAcpExamples >> acpStatusFollowsWhetherTheSessionIsPrompting [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.7 agent-workbench/request-4.1 the ACP session in the agent image says whether it is prompting; the monitor''s probe takes it, so a prompt typed in the image''s chat shows Working and its end Ready for input; a pending permission request wins'>
	| aWorkSession anAcpImage |
	aWorkSession := self acpWorkSessionStartedWithoutAPrompt.
	anAcpImage := self acpImageOf: aWorkSession workbench.
	anAcpImage beWorking: true.
	aWorkSession workbench monitor probeAll.
	self assert: aWorkSession latestProbe agentLiveness isWorking.
	self assert: aWorkSession status agentState equals: #working.
	self assert: aWorkSession statusBadge key equals: #working.
	self assert: (aWorkSession status allows: #continueConversation) not.
	anAcpImage beWorking: false.
	aWorkSession workbench monitor probeAll.
	self assert: aWorkSession status agentState equals: #waitingForYou.
	self assert: aWorkSession statusBadge key equals: #readyForInput.
	anAcpImage
		beWorking: true;
		askForPermission.
	aWorkSession workbench monitor probeAll.
	self assert: aWorkSession status agentState equals: #needsPermission.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchAcpExamples >> acpTranscriptReadIntoTheChat [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.7 the transcript of an ACP conversation lands where the existing reader finds it: the monitor reads it and the Chat view shows its turns'>
	| aWorkSession aTranscript |
	aWorkSession := self acpLaunchCapturesTheIdentity.
	aTranscript := aWorkSession agent currentConversation transcriptFile.
	aTranscript parent ensureCreateDirectory.
	aTranscript
		writeStreamDo: [ :aStream | 
			GtLClaudeTranscriptRecords new twoTurnsTheSecondRunning
				do: [ :each | 
					aStream
						nextPutAll: each;
						lf ] ].
	aWorkSession workbench monitor tick.
	self assert: aWorkSession sessionChat turns size equals: 2.
	self
		assert: (aWorkSession gtChatFor: GtPhlowEmptyView new) title
		equals: 'Chat'.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchAcpExamples >> acpTurnEndedBetweenProbesKeepsItsAnswer [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.4 an ACP run launched with a prompt whose whole turn falls between two probes ends that turn with its answer; nothing is recorded before the prompt is sent'>
	| aWorkbench anAcpImage aWorkSession aMonitor aRun |
	aWorkbench := self workbenchWithNpm: #installs.
	anAcpImage := self acpImageOf: aWorkbench.
	anAcpImage beWorking: false.
	aWorkSession := (aWorkbench create: (self acpRequestIn: aWorkbench))
			workSession.
	aMonitor := aWorkbench monitor.
	aRun := aWorkSession agent currentRun.
	anAcpImage countEndedPrompts.
	aMonitor probeAll.
	self assert: (aRun events collect: [ :each | each kind ]) asArray equals: #().
	GtLWorkbenchScriptingExamples new
		transcriptOf: aWorkSession
		prompt: 'Reply with the word READY and nothing else.'
		answer: 'READY'
		at: aRun startedAt + 1 second.
	aWorkSession system clock advance: 10 seconds.
	anAcpImage endAPromptBecause: 'end_turn'.
	aMonitor
		tick;
		probeAll.
	self
		assert: (aRun events collect: [ :each | each kind ]) asArray
		equals: #(#turnEnded).
	self assert: aWorkSession status agentState equals: #waitingForYou.
	self assert: aWorkSession lastAnswer text equals: 'READY'.
	self
		assert: (GtLWorkSessionSummary of: aWorkSession) now
		equals: 'answered: READY'.
	aMonitor
		tick;
		probeAll.
	self
		assert: (aRun events collect: [ :each | each kind ]) asArray
		equals: #(#turnEnded).
	GtLWorkSessionChatExamples new assertTheChatsOfTheWorkSessionAgree: aWorkSession.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchAcpExamples >> acpWaitingForYou [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.7 agent-workbench/client-7.4 an ACP agent whose turn ended (Stop hook) waits for you: Continue is allowed'>
	| aWorkSession |
	aWorkSession := self acpLaunchCapturesTheIdentity.
	self workSessions
		writeHookRecord: 'stop'
		of: aWorkSession
		data: Dictionary new.
	aWorkSession workbench monitor tick.
	self assert: aWorkSession status agentState equals: #waitingForYou.
	self assert: (aWorkSession status allows: #continueConversation).
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchAcpExamples >> acpWithAGtWindowLetsTheImageWaitForItsWorld [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.8 an ACP session that starts with a GT window lets the agent image wait for its world as before (the request names no world timeout); the Headless window with One marked world has no world at start, so it is told not to wait'>
	| aWorkSession aRunMode aRun |
	aWorkSession := self acpLaunchCapturesTheIdentity.
	self
		assert: ((STONJSON
				fromString: (aWorkSession
						fileNamed: 'acp-' , aWorkSession agent currentRun launchId , '.json')
						contents) includesKey: 'worldTimeoutSeconds') not.
	aRunMode := aWorkSession spec runMode.
	aRun := aWorkSession agent currentRun.
	aWorkSession spec image
		vmMode: #headless;
		initialWorlds: #oneMarkedWorld.
	self
		assert: ((aRunMode
				requestFor: aRun
				in: aWorkSession
				launch: (GtLAgentLaunch newConversationWith: 'go'))
				at: 'worldTimeoutSeconds')
		equals: 0.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchAcpExamples >> acpWithoutAWorldIsValidAndDefersTheTab [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.8 Claude through ACP can start with no window ("No window (open one later)"): the request has no problem, the form says how prompts are answered until the window opens, the agent image is told not to wait for a world and the ACP tab is deferred'>
	| aWorkbench aRequest anOperation aWorkSession aRequestFile |
	aWorkbench := self workbenchWithNpm: #installs.
	self acpImageOf: aWorkbench.
	aRequest := self acpRequestIn: aWorkbench.
	self assert: (aRequest spec runMode notesFor: aRequest) isEmpty.
	aRequest useWindowChoice: #windowLater.
	self assert: aRequest spec vmMode equals: #interactive.
	self assert: aRequest spec initialWorlds equals: #none.
	self assert: aRequest validate isEmpty.
	self
		assert: (aRequest notes
				anySatisfy: [ :each | each includesSubstring: 'the ACP tab opens with Open a GT window' ]).
	anOperation := aWorkbench create: aRequest.
	self assert: anOperation isDone description: [ anOperation summary ].
	aWorkSession := anOperation workSession.
	aRequestFile := STONJSON
			fromString: (aWorkSession
					fileNamed: 'acp-' , aWorkSession agent currentRun launchId , '.json')
					contents.
	self assert: (aRequestFile at: 'worldTimeoutSeconds') equals: 0.
	self
		assert: ((anOperation steps detect: [ :each | each label = 'Wait for the ACP session' ])
				message includesSubstring: 'ACP tab: deferred: opens with the next world').
	^ aWorkSession
]

{ #category : 'fixtures' }
GtLWorkbenchAcpExamples >> acpWorkSessionStartedWithoutAPrompt [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.7 agent-workbench/request-4.1 an ACP session created without a prompt (its chat opens in the agent image) waits for the user''s first message: Ready for input, not Working, and Continue is allowed'>
	| aWorkbench anOperation aWorkSession |
	aWorkbench := self workbenchWithNpm: #installs.
	self acpImageOf: aWorkbench.
	anOperation := aWorkbench
			create: ((self acpRequestIn: aWorkbench)
					prompt: '';
					yourself).
	self assert: anOperation isDone description: [ anOperation summary ].
	aWorkSession := anOperation workSession.
	aWorkSession workbench monitor probeAll.
	self assert: aWorkSession status agentState equals: #waitingForYou.
	self assert: aWorkSession statusBadge key equals: #readyForInput.
	self assert: (aWorkSession status allows: #continueConversation).
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchAcpExamples >> acpWorkbenchImageRestartedWhileAPromptWorksEndsNoTurn [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.4 a workbench image that restarted while the agent works on a prompt records no end of that turn from the count of the prompts that ended before; it records the end when that prompt ends'>
	| aWorkSession anAcpImage aMonitor aRun aRecords |
	aWorkSession := self acpTurnEndedBetweenProbesKeepsItsAnswer.
	anAcpImage := self acpImageOf: aWorkSession workbench.
	aMonitor := aWorkSession workbench monitor.
	aRun := aWorkSession agent currentRun.
	aWorkSession system clock advance: 5 seconds.
	aWorkSession launch: (GtLAgentLaunch continueConversationWith: 'Second').
	anAcpImage beWorking: true.
	aRecords := GtLClaudeTranscriptRecords new.
	self
		append: {aRecords user: 'Second' at: aWorkSession now}
				, (aRecords
						assistant: 'm2'
						content: {aRecords text: 'Looking at it.'}
						context: 1000
						output: 10
						at: aWorkSession now + 1 second)
		toTranscriptOf: aWorkSession.
	aWorkSession system clock advance: 3 seconds.
	aMonitor seenCompletedPrompts removeAll.
	aMonitor
		tick;
		probeAll.
	self
		assert: (aRun events collect: [ :each | each kind ]) asArray
		equals: #(#turnEnded #prompted).
	self assert: aWorkSession status agentState equals: #working.
	self assert: aWorkSession lastAnswer text equals: 'READY'.
	self
		append: (aRecords
				assistant: 'm3'
				content: {aRecords text: 'SECOND DONE'}
				context: 1000
				output: 10
				at: aWorkSession now)
		toTranscriptOf: aWorkSession.
	aWorkSession system clock advance: 5 seconds.
	anAcpImage endAPromptBecause: 'end_turn'.
	aMonitor
		tick;
		probeAll.
	self
		assert: (aRun events collect: [ :each | each kind ]) asArray
		equals: #(#turnEnded #prompted #turnEnded).
	self assert: (aWorkSession lastAnswer text includesSubstring: 'Looking at it.').
	self assert: (aWorkSession lastAnswer text endsWith: 'SECOND DONE').
	GtLWorkSessionChatExamples new assertTheChatsOfTheWorkSessionAgree: aWorkSession.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchAcpExamples >> adapterInstallTakesOverTheLockOfADeadInstall [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.7 agent-workbench/rule-12 agent-workbench/rule-15 one lock primitive: the adapter install lock is a GtLLockFile with its owner inside; the lock of an install whose workbench image died is stale and taken over, so a dead install never blocks later launches'>
	| aWorkbench anAdapter anOperation aWorkSession aLock aStep |
	aWorkbench := self workbenchWithNpm: #installs.
	self acpImageOf: aWorkbench.
	anAdapter := GtLAcpAdapter claudeAgentAcp.
	anOperation := aWorkbench create: (self acpRequestIn: aWorkbench).
	aWorkSession := anOperation workSession.
	(anAdapter directoryIn: aWorkSession) ensureDeleteAll.
	aLock := GtLLockFile on: (anAdapter lockFileIn: aWorkSession).
	self
		assert: (aLock
				createWith: (OrderedDictionary new
						at: 'holderId' put: 'a workbench image that died during npm install';
						at: 'vmSessionId' put: 'its VM session';
						at: 'pid' put: 999999;
						at: 'startTime' put: 'Wed Dec  2 10:00:00 2026';
						at: 'token' put: 'its install';
						yourself)).
	aStep := (anOperation steps
			detect: [ :each | each label = 'Provision the ACP adapter' ]) stepContext.
	self
		assert: (anAdapter provisionIn: aWorkSession step: aStep)
		equals: anAdapter version.
	self assert: (anAdapter isInstalledIn: aWorkSession).
	self assert: aLock exists not.
	self
		assert: (aWorkbench system host processes commands
				select: [ :each | each executable = 'npm' ]) size
		equals: 2.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchAcpExamples >> adapterInstallWaitsForTheOtherInstall [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.7 agent-workbench/rule-12 agent-workbench/rule-15 make-once: while a live owner (another workbench image VM whose process runs) holds the owned install lock of the version, the launch waits for it and does not run npm'>
	| aWorkbench anAdapter anOperation aWorkSession aProcessService theOther aLock anError |
	aWorkbench := self workbenchWithNpm: #installs.
	self acpImageOf: aWorkbench.
	anAdapter := GtLAcpAdapter claudeAgentAcp.
	anOperation := aWorkbench create: (self acpRequestIn: aWorkbench).
	aWorkSession := anOperation workSession.
	(anAdapter directoryIn: aWorkSession) ensureDeleteAll.
	aProcessService := aWorkbench system host processes.
	theOther := (aProcessService
			newProcess: #other
			command: (GtLCommand executable: 'GlamorousToolkit' arguments: #())) identity.
	aLock := GtLLockFile on: (anAdapter lockFileIn: aWorkSession).
	self
		assert: (aLock
				createWith: (OrderedDictionary new
						at: 'holderId' put: 'the other workbench image';
						at: 'vmSessionId' put: 'the other VM session';
						at: 'pid' put: theOther pid;
						at: 'startTime' put: theOther startTime;
						at: 'token' put: 'its install';
						yourself)).
	[ [ anAdapter
		provisionIn: aWorkSession
		step: (anOperation steps detect: [ :each | each label = 'Provision the ACP adapter' ])
				stepContext ] on: Error do: [ :anException | anError := anException ] ]
		ensure: [ aLock file ensureDelete ].
	self assert: anError notNil.
	self
		assert: (anError messageText includesSubstring: 'did not finish')
		description: [ anError messageText ].
	self
		assert: (aProcessService commands select: [ :each | each executable = 'npm' ]) size
		equals: 1.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchAcpExamples >> anAnswerReachesOnlyTheRunThatAskedWithAnOfferedOption [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.8 an answer from the workbench reaches only the ACP session of the run that asked, as the agent image''s driver routes it: a request another session of the image asked is neither listed nor answered for this run, and an option the request does not offer is refused with the driver''s reason'>
	| aWorkSession anAcpImage aLaunchId aPage anOperation |
	aWorkSession := self acpLaunchCapturesTheIdentity.
	anAcpImage := self acpImageOf: aWorkSession workbench.
	aLaunchId := aWorkSession agent currentRun launchId.
	anAcpImage
		ask: (anAcpImage permissionRequestOf: nil)
		in: 'another-run-of-the-image'.
	anAcpImage ask: (anAcpImage permissionRequestOf: nil) in: aLaunchId.
	aWorkSession workbench monitor probeAll.
	self assert: aWorkSession status agentState equals: #needsPermission.
	aPage := GtLPendingAgentRequests workSession: aWorkSession.
	aPage refresh.
	self
		assert: (aPage requests collect: [ :each | each requestId ]) asArray
		equals: #('permission-2').
	anOperation := aWorkSession
			answerAgent: ((GtLPendingPermission
					fromDictionary: {'requestId' -> 'permission-1'} asDictionary
					launchId: aLaunchId) answerWith: 'allow').
	self assert: anOperation isFailed.
	self
		assert: (anOperation summary includesSubstring: 'the request is no longer pending').
	anOperation := aWorkSession
			answerAgent: (aPage requests first answerWith: 'maybe').
	self assert: anOperation isFailed.
	self
		assert: (anOperation summary
				includesSubstring: 'the permission request has no option ''maybe''').
	self assert: anAcpImage permissionAnswers isEmpty.
	anOperation := aPage answer: aPage requests first with: 'allow'.
	self assert: anOperation isDone description: [ anOperation summary ].
	self
		assert: anAcpImage permissionAnswers asArray
		equals: {'permission-2' -> 'allow'}.
	self
		assert: ((anAcpImage pendingRequestsOf: 'another-run-of-the-image')
				collect: [ :each | each at: 'requestId' ]) asArray
		equals: #('permission-1').
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchAcpExamples >> answerAQuestionOfTheAgentFromTheWorkbench [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.8 a question of the agent (an AskUserQuestion form), which also shows as needs permission, is answered from the workbench as in the ACP tab: Answer the agent lists it with its fields and their choices, and Submit sends the answers by field, or Skip declines it'>
	| aWorkSession anAcpImage aPage aQuestion anOperation |
	aWorkSession := self acpLaunchCapturesTheIdentity.
	anAcpImage := self acpImageOf: aWorkSession workbench.
	anAcpImage askQuestion.
	aWorkSession workbench monitor probeAll.
	self assert: aWorkSession status agentState equals: #needsPermission.
	aPage := GtLPendingAgentRequests workSession: aWorkSession.
	aPage refresh.
	aQuestion := aPage requests first.
	self assert: aQuestion message equals: 'How should we build the interface?'.
	self
		assert: (aQuestion fields collect: [ :each | each title ]) asArray
		equals: #('Layout' 'Other').
	self
		assert: (aQuestion fields first options collect: [ :each | each key ]) asArray
		equals: #('List' 'Cards').
	(aPage draftFor: aQuestion)
		answerAt: 'question_0' put: 'Cards';
		answerAt: 'question_0_custom' put: 'with a search field'.
	anOperation := aPage submit: aQuestion.
	self assert: anOperation isDone description: [ anOperation summary ].
	self
		assert: anAcpImage permissionAnswers last
		equals: 'question-1'
				-> {'action' -> 'accept'.
						'answers'
							-> {'question_0' -> 'Cards'.
									'question_0_custom' -> 'with a search field'} asDictionary}
						asDictionary.
	self
		assert: aPage outcome
		equals: 'answered: Layout: Cards, Other: with a search field for ''How should we build the interface?'''.
	anAcpImage askQuestion.
	aWorkSession workbench monitor probeAll.
	aPage refresh.
	anOperation := aPage skip: aPage requests first.
	self assert: anOperation isDone description: [ anOperation summary ].
	self
		assert: anAcpImage permissionAnswers last
		equals: 'question-2' -> {'action' -> 'decline'} asDictionary.
	self assert: aPage requests isEmpty.
	^ aPage
]

{ #category : 'examples' }
GtLWorkbenchAcpExamples >> answerAgentIsOnlyForARunModeThatCanAnswer [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.8 Answer the agent is refused for a run mode that cannot answer permission requests from the workbench (Claude in Terminal answers in its terminal)'>
	| aWorkSession |
	aWorkSession := self workSessions createdWorkSession.
	self
		assert: (aWorkSession status refusalReasonFor: #answerAgent)
		equals: 'the run mode cannot answer permission requests from the workbench'.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchAcpExamples >> answerAgentResolvesTheChosenOption [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.8 a permission request of an ACP session is answered from the workbench: Answer the agent lists the pending requests with their options, the chosen option reaches the agent that asked through the control channel, and the agent works again; an answer to a request no longer pending (answered meanwhile in the ACP tab) fails and says so, and an answer never goes to a later run'>
	| aWorkSession anAcpImage aPage aPermission anOperation aStale |
	aWorkSession := self acpLaunchCapturesTheIdentity.
	anAcpImage := self acpImageOf: aWorkSession workbench.
	self
		assert: (aWorkSession status refusalReasonFor: #answerAgent)
		equals: 'the agent waits for no permission'.
	anAcpImage askForPermission.
	aWorkSession workbench monitor probeAll.
	self assert: aWorkSession status agentState equals: #needsPermission.
	self assert: (aWorkSession status refusalReasonFor: #answerAgent) isNil.
	aPage := GtLPendingAgentRequests workSession: aWorkSession.
	aPage refresh.
	self assert: aPage refusal isNil.
	self assert: aPage requests size equals: 1.
	aPermission := aPage requests first.
	self assert: aPermission title equals: 'Read directory'.
	self
		assert: aPermission launchId
		equals: aWorkSession agent currentRun launchId.
	self
		assert: (aPermission options collect: [ :each | each name -> each isAllow ]) asArray
		equals: {'Allow once' -> true.
				'Reject once' -> false}.
	anOperation := aPage answer: aPermission with: 'allow'.
	self assert: anOperation isDone description: [ anOperation summary ].
	self assert: anOperation steps first isCommitPoint.
	self assert: aPage outcome equals: 'answered: Allow once for Read directory'.
	self
		assert: anAcpImage permissionAnswers asArray
		equals: {'permission-1' -> 'allow'}.
	self assert: aPage requests isEmpty.
	aWorkSession workbench monitor probeAll.
	self assert: aWorkSession status agentState equals: #working.
	anAcpImage askForPermission.
	aWorkSession workbench monitor probeAll.
	aPage refresh.
	aStale := aPage requests first.
	anAcpImage
		answerInTheAcpTab;
		askForPermission.
	aWorkSession workbench monitor probeAll.
	anOperation := aPage answer: aStale with: 'allow'.
	self assert: anOperation isFailed.
	self
		assert: (aPage outcome includesSubstring: 'the request is no longer pending').
	self
		assert: (aPage requests collect: [ :each | each requestId ]) asArray
		equals: #('permission-3').
	self assert: anAcpImage permissionAnswers size equals: 1.
	anOperation := aWorkSession
			answerAgent: ((GtLPendingPermission
					fromDictionary: {'requestId' -> 'permission-3'} asDictionary
					launchId: 'x-ended') answerWith: 'allow').
	self assert: anOperation isFailed.
	self
		assert: (anOperation summary
				includesSubstring: 'the run ''x-ended'' that asked has ended').
	self assert: anAcpImage permissionAnswers size equals: 1.
	^ aWorkSession
]

{ #category : 'private' }
GtLWorkbenchAcpExamples >> append: theLines toTranscriptOf: aWorkSession [
	aWorkSession agent currentConversation transcriptFile ensureCreateFile
		writeStreamDo: [ :aStream | 
			aStream setToEnd.
			theLines
				do: [ :each | 
					aStream
						nextPutAll: each;
						lf ] ]
]

{ #category : 'examples' }
GtLWorkbenchAcpExamples >> cancelledAcpLaunchStopsItsSessionInTheImage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-7 for remote children: a launch cancelled while it waits for the ACP session stops that session in the image; the cancelled step reports it'>
	| aWorkSession anAcpImage anOperation aRun |
	aWorkSession := self acpLaunchCapturesTheIdentity.
	self assert: aWorkSession stopAgent isDone.
	anAcpImage := self acpImageOf: aWorkSession workbench.
	anAcpImage neverReady.
	aWorkSession system host processes
		answer: [ :aSource | 
			aWorkSession cancel.
			anAcpImage stateTextFor: aSource ]
		toEvaluationsIncluding: 'stateOf:'.
	anOperation := aWorkSession
			launch: (GtLAgentLaunch newConversationWith: 'Another question').
	self assert: anOperation isCancelled.
	aRun := aWorkSession agent latestRun.
	self assert: aRun outcome kind equals: #cancelled.
	self
		assert: (self
				evaluationsOf: aWorkSession
				including: 'current stop: ' , aRun launchId printString) size
		equals: 1.
	self assert: aRun hasEnded.
	self
		assert: ((anOperation steps detect: [ :each | each state = #cancelled ]) message
				includesSubstring: 'was stopped').
	^ anOperation
]

{ #category : 'support' }
GtLWorkbenchAcpExamples >> claudeAcpWorkSessionReadingOptions: aBoolean delivery: aChoice [
	"Claude Code through ACP with the MCP delivery aChoice, in an agent image whose driver passes Claude Code options when aBoolean."

	| aWorkbench aRequest anOperation |
	aWorkbench := self workbenchWithNpm: #installs.
	self acpImageOf: aWorkbench.
	aBoolean
		ifTrue: [ aWorkbench system host processes
				answer: 'true'
				toEvaluationsIncluding: 'readsClaudeCodeOptions' ].
	aRequest := self acpRequestIn: aWorkbench.
	aRequest useClaudeThroughAcp.
	aRequest useMcpDeliveryChoice: aChoice.
	self assert: aRequest lastRefusal isNil.
	anOperation := aWorkbench create: aRequest.
	self assert: anOperation isDone description: [ anOperation summary ].
	^ anOperation workSession
]

{ #category : 'mcp delivery' }
GtLWorkbenchAcpExamples >> claudeThroughAcpStrictSendsStrictMcpConfig [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.3 Claude Code through ACP with the strict delivery asks claude-agent-acp for strictMcpConfig in the Claude Code options of the ACP request, naming the delivery to choose when the adapter takes none; the run file delivery asks for nothing'>
	| aWorkSession aJson theStarts |
	aWorkSession := self claudeAcpWorkSessionReadingOptions: true delivery: #strictRunFile.
	aJson := GtLWorkbenchCodexAcpExamples new requestJsonOf: aWorkSession.
	self
		assert: (aJson at: 'claudeCodeOptions')
		equals: (STONJSON fromString: '{"strictMcpConfig":true}').
	self assert: (aJson at: 'nonStrictDeliveryLabel') equals: GtLRunMcpDelivery formLabel.
	theStarts := self evaluationsOf: aWorkSession including: 'startFromSton:'.
	self assert: (theStarts first includesSubstring: 'strictMcpConfig').
	self
		assert: ((self startStepOf: aWorkSession) message includesSubstring: 'not strict') not.
	aWorkSession := self claudeAcpWorkSessionReadingOptions: true delivery: #runFile.
	aJson := GtLWorkbenchCodexAcpExamples new requestJsonOf: aWorkSession.
	self assert: (aJson includesKey: 'claudeCodeOptions') not.
	^ aJson
]

{ #category : 'examples' }
GtLWorkbenchAcpExamples >> conversationCopiesItsLastAnswer [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.14 a conversation''s Copy the last shownAnswerText copies the text of its last shownAnswerText'>
	| aWorkSession aConversation |
	aWorkSession := self acpTurnEndedBetweenProbesKeepsItsAnswer.
	aConversation := aWorkSession agent currentConversation.
	self assert: aConversation answerText equals: 'READY'.
	self assert: aConversation answerText equals: aConversation lastAnswer text.
	^ aConversation
]

{ #category : 'examples' }
GtLWorkbenchAcpExamples >> cutFailureKeepsOnlyItsMessage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.5 a failure an older agent image reports as a dictionary print string that is cut or has no closing '')'' reads as its message alone, without the print string after it'>
	| aText |
	aText := GtLAcpRunMode new
			readableFailure: 'a Dictionary(''code''->-32603 ''message''->''Internal error'''.
	self assert: aText equals: 'Internal error (-32603)'.
	^ aText
]

{ #category : 'fixtures' }
GtLWorkbenchAcpExamples >> evaluationsOf: aWorkSession including: aString [
	^ aWorkSession imageController controlChannel evaluations
		select: [ :each | each includesSubstring: aString ]
]

{ #category : 'examples' }
GtLWorkbenchAcpExamples >> failedAcpLaunchStopsItsSessionInTheImage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-7 for remote children: a failed ACP launch sends the driver stop: by launch id; the failed step reports the answer of the image'>
	| aWorkbench anOperation aRun |
	aWorkbench := self workbenchWithNpm: #installs.
	(self acpImageOf: aWorkbench) failWith: 'authentication required'.
	anOperation := aWorkbench create: (self acpRequestIn: aWorkbench).
	self assert: anOperation isFailed.
	aRun := anOperation workSession agent latestRun.
	self
		assert: (self
				evaluationsOf: anOperation workSession
				including: 'current stop: ' , aRun launchId printString) size
		equals: 1.
	self assert: aRun hasEnded.
	self assert: (aRun endReason includesSubstring: 'launch abandoned').
	self
		assert: (anOperation failedStep message
				includesSubstring: 'the image confirms no ACP session runs for it (notRunning)').
	^ anOperation
]

{ #category : 'examples' }
GtLWorkbenchAcpExamples >> failedAcpSessionIsAFailedRun [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-9 a failed ACP launch is a failed run at its step, never the current conversation; continuing stays closed'>
	| aWorkbench anOperation aWorkSession |
	aWorkbench := self workbenchWithNpm: #installs.
	(self acpImageOf: aWorkbench) failWith: 'authentication required'.
	anOperation := aWorkbench create: (self acpRequestIn: aWorkbench).
	self assert: anOperation isFailed.
	self assert: anOperation failedStep label equals: 'Wait for the ACP session'.
	aWorkSession := anOperation workSession.
	self assert: aWorkSession agent currentConversation isNil.
	self assert: aWorkSession agent latestRun outcome kind equals: #failed.
	self
		assert: aWorkSession agent latestRun failedStep
		equals: 'Wait for the ACP session'.
	self assert: aWorkSession agent latestRun hasEnded.
	self assert: (anOperation summary includesSubstring: 'authentication required').
	self assert: aWorkSession status agentState equals: #launchFailed.
	self assert: (aWorkSession status allows: #continueConversation) not.
	^ anOperation
]

{ #category : 'examples' }
GtLWorkbenchAcpExamples >> failedAdapterInstallIsAFailedRun [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.7 a failed adapter install fails the launch at its provisioning step, before the image is asked'>
	| aWorkbench anOperation aWorkSession |
	aWorkbench := self workbenchWithNpm: #fails.
	self acpImageOf: aWorkbench.
	anOperation := aWorkbench create: (self acpRequestIn: aWorkbench).
	self assert: anOperation isFailed.
	self assert: anOperation failedStep label equals: 'Provision the ACP adapter'.
	aWorkSession := anOperation workSession.
	self assert: aWorkSession agent latestRun outcome kind equals: #failed.
	self
		assert: (self evaluationsOf: aWorkSession including: 'startFromSton:') isEmpty.
	^ anOperation
]

{ #category : 'examples' }
GtLWorkbenchAcpExamples >> lateSessionEndKeepsTheRecordedEnd [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.7 agent-workbench/rule-9 an end is recorded once: a late SessionEnd of an adapter whose run already ended does not overwrite the recorded end'>
	| aWorkSession aFirstRun aReason aFile |
	aWorkSession := self acpContinueGoesIntoTheConversation.
	aFirstRun := aWorkSession agent currentConversation runs first.
	aReason := aFirstRun endReason.
	self assert: aReason notNil.
	aFile := aWorkSession workbench layout registryDirectory ensureCreateDirectory
			/ (aFirstRun launchId , '.sessionend.' , aWorkSession now asUnixTime printString
					, '-43.json').
	GtLCanonicalJson
		write: (Dictionary new
				at: 'reason' put: 'other';
				yourself)
		toFile: aFile.
	aWorkSession workbench monitor tick.
	self assert: aFirstRun events last isEnd.
	self assert: aFirstRun endReason equals: aReason.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchAcpExamples >> openAGtWindowOpensTheAcpTab [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.8 Open a GT window of an ACP session opens the marked world, then the ACP tab of the live run in it, as a step of its own that waits for the tab and reports truthfully what it did: opened, open already, or opened again after the person closed it; a tab that fails, a run that ends meanwhile and a tab that never settles fail the step, the wait outlasting the agent image''s own wait for a world; without a live run there is no tab to open'>
	| aWorkbench anAcpImage aWorkSession anOpen aFailed aLaunchId |
	aWorkbench := self workbenchWithNpm: #installs.
	aWorkSession := self windowLaterAcpWorkSessionIn: aWorkbench.
	aLaunchId := aWorkSession agent currentRun launchId.
	anAcpImage := self acpImageOf: aWorkbench.
	anAcpImage failTabsWith: 'the world has no host'.
	aFailed := aWorkSession openAGtWindow.
	self assert: aFailed isFailed.
	self assert: aFailed failedStep label equals: 'Open the ACP tab in the world'.
	self
		assert: (aFailed summary
				includesSubstring: 'the ACP tab did not open: failed: the world has no host').
	anAcpImage openTabs.
	anOpen := aWorkSession openAGtWindow.
	self assert: anOpen isDone description: [ anOpen summary ].
	self
		assert: (anOpen steps collect: [ :each | each label ]) asArray
		equals: #('Open one marked world' 'Open the ACP tab in the world').
	self
		assert: anOpen steps second message
		equals: 'the ACP tab of run ' , aLaunchId , ' opened'.
	self
		assert: (self
				evaluationsOf: aWorkSession
				including: 'openToolsInMarkedWorldWithin: '
						, aWorkbench settings agentLaunchTimeout asSeconds printString) size
		equals: 2.
	anOpen := aWorkSession openAGtWindow.
	self
		assert: anOpen steps second message
		equals: 'the ACP tab of run ' , aLaunchId , ' is open already'.
	anAcpImage closeTabs.
	anOpen := aWorkSession openAGtWindow.
	self
		assert: anOpen steps second message
		equals: 'the ACP tab of run ' , aLaunchId , ' opened'.
	anAcpImage
		closeTabs;
		neverSettleTabs.
	aFailed := aWorkSession openAGtWindow.
	self
		assert: (aFailed summary
				includesSubstring: 'the ACP tab did not open within '
						, (aWorkbench settings agentLaunchTimeout + 10 seconds) printString).
	anAcpImage endTheRunWhileTheTabOpens.
	aFailed := aWorkSession openAGtWindow.
	self
		assert: (aFailed summary
				includesSubstring: 'the ACP run ' , aLaunchId , ' ended before its tab opened (ended)').
	anOpen := aWorkSession openAGtWindow.
	self assert: anOpen isDone description: [ anOpen summary ].
	self
		assert: anOpen steps second message
		equals: 'no live ACP run: there is no tab to open'.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchAcpExamples >> partialAdapterInstallIsNotSkipped [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.7 agent-workbench/rule-15 a partial install (its package.json there, no completion marker) is not taken as installed: the adapter is installed again'>
	| aWorkbench anAdapter aWorkSession aPartialPackage |
	aWorkbench := self workbenchWithNpm: #installs.
	self acpImageOf: aWorkbench.
	anAdapter := GtLAcpAdapter claudeAgentAcp.
	aPartialPackage := (aWorkbench layout downloadsDirectory / 'acp'
			resolveString: anAdapter installName) / 'node_modules'
			resolveString: anAdapter packageName.
	aPartialPackage ensureCreateDirectory.
	aPartialPackage / 'package.json'
		writeStreamDo: [ :aStream | aStream nextPutAll: '{"version": "0.114.0"}' ].
	aWorkSession := (aWorkbench create: (self acpRequestIn: aWorkbench))
			workSession.
	self assert: aWorkSession agent currentRun outcome kind equals: #started.
	self
		assert: (aWorkbench system host processes commands
				select: [ :each | each executable = 'npm' ]) size
		equals: 1.
	self assert: (anAdapter isInstalledIn: aWorkSession).
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchAcpExamples >> permissionModeChangedInTheHeaderIsTheAcpSessionsMode [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.7 agent-workbench/request-1.7 a permission mode changed in the header of an ACP session becomes the Claude settings'' mode, the one source of the ACP session''s mode; the run mode keeps no mode of its own'>
	| aWorkSession aProperties |
	aWorkSession := self acpWaitingForYou.
	aProperties := aWorkSession agentSessionProperties.
	aProperties refreshThen: [ :theProperties | theProperties ].
	self assert: aProperties hasLiveOptions.
	aProperties setConfigOption: 'mode' value: 'plan'.
	self assert: aProperties failureText isNil.
	self
		assert: (aWorkSession spec runMode permissionModeFor: aWorkSession)
		equals: 'plan'.
	self
		assert: aWorkSession spec agentKind settings permissionMode key
		equals: 'plan'.
	self
		assert: (aWorkSession descriptorFile onDisk spec runMode asSpecDictionary
				includesKey: 'permissionMode') not.
	^ aWorkSession
]

{ #category : 'fixtures' }
GtLWorkbenchAcpExamples >> promptsNoteOf: aRequest [
	"The form's note on where the permission prompts of an agent without an ACP tab wait, or nil."

	^ aRequest notes
		detect: [ :each | 
			(each beginsWith: 'Headless: the ACP tab never opens')
				or: [ each beginsWith: 'No window yet: the ACP tab opens' ] ]
		ifNone: [ nil ]
]

{ #category : 'examples' }
GtLWorkbenchAcpExamples >> readOnlyWorkbenchImageLeavesTheLiveAcpSessionAlone [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.7 a workbench image that does not hold the lease does not change the live ACP session from the header: the change is refused with the reason before anything is sent to the agent image, so the live session and the settings still agree'>
	| aWorkSession aProperties theSent |
	aWorkSession := self acpWaitingForYou.
	aProperties := aWorkSession agentSessionProperties.
	aProperties refreshThen: [ :theProperties | theProperties ].
	theSent := (self evaluationsOf: aWorkSession including: 'setConfigOption:')
			size.
	aWorkSession workbench lease beHeldByAnother.
	aProperties setConfigOption: 'effort' value: 'high'.
	self
		assert: aProperties failureText
		equals: aWorkSession workbench lease readOnlyReason.
	self
		assert: (self evaluationsOf: aWorkSession including: 'setConfigOption:') size
		equals: theSent.
	self assert: (self acpImageOf: aWorkSession workbench) configChanges isEmpty.
	self
		assert: (aProperties summaryPairs detect: [ :each | each key = #effort ]) valueText
		equals: 'medium'.
	self assert: aWorkSession spec agentKind settings effort isNil.
	^ aProperties
]

{ #category : 'examples' }
GtLWorkbenchAcpExamples >> rejectedModelFailureNamesTheModelAndTheReason [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.5 a model the ACP adapter rejects fails the start with a text that names the model and the adapter''s reason; the text is what a v1.1.721 agent image reported in the live check'>
	| aText |
	aText := GtLAcpRunMode new
			readableFailure: 'a Dictionary(''code''->-32603 ''data''->a Dictionary(''details''->''API error: 400 The provided model identifier is invalid · model not changed'' ) ''message''->''Internal error'' ) (the model asked for: nonexistent-model-c6)'.
	self
		assert: aText
		equals: 'Internal error (-32603): API error: 400 The provided model identifier is invalid · model not changed (the model asked for: nonexistent-model-c6)'.
	^ aText
]

{ #category : 'examples' }
GtLWorkbenchAcpExamples >> runModeAnswersTheOutcomeAndTheCoreRecordsIt [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-9 in the core: the last start step of a run mode answers a GtLLaunchOutcome and records nothing; the work session records it and fails the step of a run that did not start'>
	| aWorkbench anOperation aWorkSession aRun aStep anOutcome aFailure |
	aWorkbench := self workbenchWithNpm: #installs.
	self acpImageOf: aWorkbench.
	anOperation := aWorkbench create: (self acpRequestIn: aWorkbench).
	aWorkSession := anOperation workSession.
	aRun := aWorkSession agent currentRun.
	aStep := (anOperation steps
			detect: [ :each | each label = 'Wait for the ACP session' ]) stepContext.
	aRun outcome: nil.
	anOutcome := aWorkSession spec runMode
			waitForSessionOf: aRun
			in: aWorkSession
			step: aStep.
	self assert: (anOutcome isKindOf: GtLLaunchOutcome).
	self assert: anOutcome isStarted.
	self assert: aRun isPending.
	aWorkSession agent
		record: anOutcome
		of: aRun
		step: aStep.
	self assert: aRun outcome kind equals: #started.
	self assert: aStep message equals: anOutcome message.
	aFailure := [ aWorkSession agent
			record: (GtLLaunchOutcome failed: 'no session')
			of: aRun
			step: aStep.
		nil ] on: Error do: [ :anError | anError messageText ].
	self assert: aFailure equals: 'no session'.
	self assert: aRun outcome kind equals: #failed.
	^ aWorkSession
]

{ #category : 'support' }
GtLWorkbenchAcpExamples >> startStepOf: aWorkSession [
	^ aWorkSession operations last steps
		detect: [ :each | each label = 'Start the ACP session in the image' ]
]

{ #category : 'mcp delivery' }
GtLWorkbenchAcpExamples >> strictThroughAcpWithoutSdkOptionsRunsWithTheRunsServersAndANote [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.3 an agent image whose gt4llm cannot pass Claude Code options through ACP starts a strict Claude Code run without them: the run gets the run''s servers, not strict, and the start step says so; the run records it, so the MCP servers view does not call the agent''s own servers blocked'>
	| aWorkSession theStarts |
	aWorkSession := self
			claudeAcpWorkSessionReadingOptions: false
			delivery: #strictRunFile.
	self
		assert: ((GtLWorkbenchCodexAcpExamples new requestJsonOf: aWorkSession)
				includesKey: 'claudeCodeOptions').
	theStarts := self evaluationsOf: aWorkSession including: 'startFromSton:'.
	self assert: (theStarts first includesSubstring: 'strictMcpConfig') not.
	self assert: (theStarts first includesSubstring: 'mcpServers').
	self
		assert: ((self startStepOf: aWorkSession) message
				endsWith: '; this agent image''s gt4llm cannot pass Claude Code options through ACP, so the run is not strict: your own Claude MCP servers also reach the agent').
	self assert: aWorkSession agent currentRun mcpServers isNotStrict.
	self
		assert: ((aWorkSession agent currentRun asDictionary at: 'mcpServers') at: 'notStrict').
	self
		assert: (GtLAgentRun fromDictionary: aWorkSession agent currentRun asDictionary)
				mcpServers isNotStrict.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchAcpExamples >> timedOutAcpLaunchStopsItsSessionInTheImage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-7 for remote children: an ACP launch that timed out stops the session it started in the image; the failed step reports it'>
	| aWorkbench anOperation aRun |
	aWorkbench := self workbenchWithNpm: #installs.
	(self acpImageOf: aWorkbench) neverReady.
	anOperation := aWorkbench create: (self acpRequestIn: aWorkbench).
	self assert: anOperation isFailed.
	aRun := anOperation workSession agent latestRun.
	self assert: aRun outcome kind equals: #timedOut.
	self
		assert: (self
				evaluationsOf: anOperation workSession
				including: 'current stop: ' , aRun launchId printString) size
		equals: 1.
	self assert: aRun hasEnded.
	self assert: (anOperation failedStep message includesSubstring: 'was stopped').
	^ anOperation
]

{ #category : 'examples' }
GtLWorkbenchAcpExamples >> traceKeepsNoLiteralOfACall [
	"Every string literal and comment of a traced call is hidden, whatever its quotes: doubled ones, a character literal $' before it, an apostrophe in a comment, a symbol, an unterminated literal."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-24 the trace of a remote call keeps none of its string literals or comments, only their place'>
	| theSources |
	theSources := {'x := $''. y := ''secret''. z' -> 'x := $''. y := ''…''. z'.
			'"it''s" foo: ''secret''' -> '"…" foo: ''…'''.
			'a: ''it''''s secret'' b: #''secret'' c' -> 'a: ''…'' b: #''…'' c'.
			'e: ''secret' -> 'e: ''…'''.
			('start: ' , '{"a":"b''c secret"}' printString) -> 'start: ''…'''}.
	theSources
		do: [ :each | self assert: (GtLTraceRemoteCall withoutStringLiterals: each key) equals: each value ].
	^ theSources
]

{ #category : 'fixtures' }
GtLWorkbenchAcpExamples >> windowLaterAcpWorkSessionIn: aWorkbench [
	"An ACP work session created without a window; its image answers Open a GT window."

	| aRequest anOperation |
	self acpImageOf: aWorkbench.
	aWorkbench system host processes
		answer: [ :aSource | 'opened 1 marked world' ]
		toEvaluationsIncluding: 'openOneWorld'.
	aRequest := self acpRequestIn: aWorkbench.
	aRequest useWindowChoice: #windowLater.
	anOperation := aWorkbench create: aRequest.
	self assert: anOperation isDone description: [ anOperation summary ].
	^ anOperation workSession
]

{ #category : 'fixtures' }
GtLWorkbenchAcpExamples >> workSessions [
	^ GtLWorkbenchExamples new
]

{ #category : 'fixtures' }
GtLWorkbenchAcpExamples >> workbenchWithNpm: aBehavior [
	| aWorkbench |
	aWorkbench := self workSessions memoryWorkbench.
	aWorkbench system host processes
		addProgram: (GtLFakeNpmProgram new
				behavior: aBehavior;
				yourself).
	^ aWorkbench
]
