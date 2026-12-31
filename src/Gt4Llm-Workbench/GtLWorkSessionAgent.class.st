"
I am the agent part of a work session: its conversations with the agent ({{gtClass:GtLAgentConversation}}) and their runs ({{gtClass:GtLAgentRun}}, one launch of the agent each). Callers ask me directly ({{gtMethod:GtLWorkSession>>#agent}}); the work session keeps for itself only the messages of its scripting API, such as {{gtMethod:GtLWorkSession>>#lastAnswer}}.

I know which conversation and run are current and what a work session knows of its agent: every prompt as the lifecycle hooks render it, a launch's or one sent into a run ({{gtMethod:GtLWorkSessionAgent>>#promptFor:}}), the settings of the current run ({{gtMethod:GtLWorkSessionAgent>>#runAgentSettings}}), the context used ({{gtMethod:GtLWorkSessionAgent>>#contextUsage}}), the servers of the agent's own configuration ({{gtMethod:GtLWorkSessionAgent>>#readOwnMcpServersAgain}}) and the agent process's identity ({{gtMethod:GtLWorkSessionAgent>>#captureIdentity}}).

I decide what the runs are; the work session persists and announces it:
- before anything starts, {{gtMethod:GtLWorkSessionAgent>>#prepare:for:prompt:}} adds a pending run to a new or the current conversation and persists it;
- the run mode's last start step reports the outcome ({{gtMethod:GtLWorkSessionAgent>>#record:of:step:}}); a run still pending when its operation ends fails or is cancelled at the step that stopped it, and what its run mode started outside the image is stopped ({{gtMethod:GtLWorkSessionAgent>>#recordOutcomeOf:after:}});
- a start event that names another conversation (Claude Code after /clear or /resume) ends the run there and goes on in that conversation ({{gtMethod:GtLWorkSessionAgent>>#captureStartOf:from:in:}}).

The current conversation is the one the agent started in last, by the runs' start times, so going back to an earlier conversation makes it current again ({{gtMethod:GtLWorkSessionAgent>>#currentConversation}}). A conversation brought in from an agent's own store awaits its import until Create's import step ({{gtClass:GtLImportConversationAction}}) copied it into the agent folder. When another writer changed `session.json`, its conversations and runs are kept and a conversation both know is merged per key ({{gtMethod:GtLWorkSessionAgent>>#mergeConversationsFrom:base:}}, {{gtClass:GtLPersistedMerge}}).
"
Class {
	#name : 'GtLWorkSessionAgent',
	#superclass : 'Object',
	#instVars : [
		'workSession',
		'conversations',
		'readOwnMcpServers'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'instance creation' }
GtLWorkSessionAgent class >> workSession: aWorkSession conversations: aCollection [
	^ self new setWorkSession: aWorkSession conversations: aCollection
]

{ #category : 'launching' }
GtLWorkSessionAgent >> abandon: aRun after: anOperation [
	"The run mode's report of an abandoned run goes into the message of the failed step, else of the first cancelled one, as it runs in this image (a step that did not run gets its live step for it)."

	(workSession spec runMode
		abandon: aRun
		in: workSession
		after: anOperation)
		ifNotNil: [ :aReport | 
			((anOperation failedStep
				ifNil: [ anOperation steps detect: [ :each | each state = #cancelled ] ifNone: [ nil ] ])
				ifNotNil: [ :aStepRun | aStepRun stepContext ifNil: [ anOperation stepFor: aStepRun planStep ] ])
				ifNotNil: [ :aStep | 
					aStep
						message: (aStep message ifNil: [ '' ] ifNotNil: [ :aMessage | aMessage , '; ' ])
								, aReport ] ]
]

{ #category : 'launching' }
GtLWorkSessionAgent >> addContinued: aConversation [
	"Brought in from an agent's own store; it replaces its record awaiting the import."

	conversations
		removeAll: (conversations
				select: [ :each | 
					each conversationId = aConversation conversationId
						and: [ each isAwaitingImport ] ]).
	conversations add: aConversation
]

{ #category : 'launching' }
GtLWorkSessionAgent >> awaitImportOf: aConversationToContinue identityMode: aSymbol [
	(conversations
		anySatisfy: [ :each | each conversationId = aConversationToContinue conversationId ])
		ifTrue: [ ^ self ].
	conversations
		add: ((GtLAgentConversation
				id: aConversationToContinue conversationId
				identityMode: aSymbol)
				origin: aConversationToContinue;
				yourself)
]

{ #category : 'identity' }
GtLWorkSessionAgent >> awaitsCapturedIdentity [
	"Whether the current run is alive and its conversation still waits for the id the agent gives it."

	^ self runAwaitingCapturedIdentity
		ifNil: [ false ]
		ifNotNil: [ :aRun | aRun hasEnded not ]
]

{ #category : 'own MCP servers' }
GtLWorkSessionAgent >> callsText: theToolCalls of: anOwnServer [
	"How often the agent called anOwnServer, one of theToolCalls of outside servers (GtLWorkSession>>#toolCallsOfOutsideServers), for the MCP servers view."

	| aCount |
	aCount := theToolCalls
			count: [ :each | 
				(GtLAgentOwnMcpServer normalizedName: each serverName)
					= anOwnServer normalizedName ].
	aCount = 0 ifTrue: [ ^ '' ].
	^ ' · called ' , aCount printString
		, (aCount = 1 ifTrue: [ ' time' ] ifFalse: [ ' times' ])
]

{ #category : 'identity' }
GtLWorkSessionAgent >> captureIdentity [
	"Called only by the monitor, under the work session's mutex, while the current run awaits its id: the agent kind finds it in its own files; once found it is persisted at once, as a hook record's would be. Answers whether it found it, for the monitor to announce (GtLWorkbenchMonitor>>#announce:of:)."

	| aRun |
	aRun := self currentRun.
	^ (workSession spec agentKind capturedIdentityOf: aRun in: workSession)
		ifNil: [ false ]
		ifNotNil: [ :anIdAndFile | 
			(self conversationOf: aRun)
				captureId: anIdAndFile key
				transcriptFile: anIdAndFile value.
			workSession writeDescriptorUnlessReadOnly.
			true ]
]

{ #category : 'launching' }
GtLWorkSessionAgent >> captureStartOf: aRun from: aStartEvent in: aLayout [
	"A start event that names another conversation than the run's is a new conversation in the same run, as Claude Code starts one after /clear, or one the agent goes back to (/resume): it has its own transcript, and the run goes on in it (GtLAgentConversation>>#continueRun:after:), which makes it current (currentConversation); the conversation before stays, with the run as it was until then, ended by the switch. A new conversation is added last: the list keeps the order of first starts. Answers the run that goes on."

	| aConversation aNext |
	aConversation := self conversationOf: aRun.
	(aConversation isAnotherConversationThanIn: aStartEvent)
		ifFalse: [ aConversation captureFrom: aStartEvent in: aLayout.
			^ aRun ].
	aRun
		endBecause: 'the agent started conversation ' , aStartEvent conversationId
				, ' in the same run'
		at: aStartEvent time.
	aNext := conversations
			detect: [ :each | each conversationId = aStartEvent conversationId ]
			ifNone: [ conversations
					add: (GtLAgentConversation
							id: aStartEvent conversationId
							identityMode: aConversation identityMode) ].
	aNext captureFrom: aStartEvent in: aLayout.
	^ aNext continueRun: aRun after: aStartEvent
]

{ #category : 'context' }
GtLWorkSessionAgent >> contextUsage [
	"How full the current conversation's context is: as the ACP session reports it, else as the transcript reports it with its window (Codex), else as the agent kind estimates it (GtLAgentKind>>#estimatedContextUsageOf:settings:); nil before the agent used any context."

	| anActivity |
	anActivity := workSession activity.
	((workSession latestProbe ifNotNil: [ :theFacts | theFacts agentLiveness ])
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
	^ (workSession spec agentKind
		ifNotNil: [ :aKind | aKind estimatedContextUsageOf: anActivity settings: self runAgentSettings ])
		ifNotNil: [ :aUsage | 
			aUsage
				activity: anActivity;
				yourself ]
]

{ #category : 'accessing' }
GtLWorkSessionAgent >> conversationAwaitingImport [
	^ conversations detect: [ :each | each isAwaitingImport ] ifNone: [ nil ]
]

{ #category : 'accessing' }
GtLWorkSessionAgent >> conversationOf: aRun [
	^ conversations detect: [ :each | each runs includes: aRun ] ifNone: [ nil ]
]

{ #category : 'persistence' }
GtLWorkSessionAgent >> conversationPersistedAs: aDictionary among: theDictionaries [
	"My conversation that aDictionary of theDictionaries persists: the one with its id, else one with one of its runs whose id no other of theDictionaries has (the conversation before a /clear shares its run with the one after)."

	^ conversations
		detect: [ :each | each hasIdOf: aDictionary ]
		ifNone: [ conversations
				detect: [ :each | 
					(theDictionaries
						anySatisfy: [ :aStored | aStored ~~ aDictionary and: [ each hasIdOf: aStored ] ])
						not and: [ each isPersistedAs: aDictionary ] ]
				ifNone: [ nil ] ]
]

{ #category : 'accessing' }
GtLWorkSessionAgent >> conversations [
	^ conversations
]

{ #category : 'printing' }
GtLWorkSessionAgent >> conversationsText [
	| aRunCount |
	aRunCount := conversations
			inject: 0
			into: [ :aSum :each | aSum + each runs size ].
	^ conversations size printString , ' '
		, ('conversation' asPluralBasedOn: conversations size) , ', '
		, aRunCount printString , ' ' , ('run' asPluralBasedOn: aRunCount)
]

{ #category : 'accessing' }
GtLWorkSessionAgent >> currentConversation [
	"The conversation the agent started in last, of those with a started run or brought in from an agent's own store (its launch continues it): a fact of the runs (GtLAgentRun>>#latestStartTime), so a writer that read the work session before the agent went back to an earlier conversation cannot change it."

	^ self
		latestStartedOf: (conversations
				select: [ :each | each hasStartedRun or: [ each hasOrigin and: [ each isAwaitingImport not ] ] ])
]

{ #category : 'accessing' }
GtLWorkSessionAgent >> currentRun [
	"The latest started run of the current conversation: the agent process that is or was alive."

	^ self currentConversation
		ifNotNil: [ :aConversation | aConversation latestStartedRun ]
]

{ #category : 'persistence' }
GtLWorkSessionAgent >> dictionaryIn: theDictionaries persisting: aConversation [
	"The dictionary of theDictionaries that persists aConversation: the one with its id, else one with one of its runs that no other of my conversations has by id (the conversation before a /clear shares its run with the one after)."

	^ theDictionaries
		detect: [ :each | aConversation hasIdOf: each ]
		ifNone: [ theDictionaries
				detect: [ :each | 
					(conversations
						anySatisfy: [ :anOther | anOther ~~ aConversation and: [ anOther hasIdOf: each ] ])
						not and: [ aConversation isPersistedAs: each ] ]
				ifNone: [ nil ] ]
]

{ #category : 'private - launch' }
GtLWorkSessionAgent >> endPending: aRun after: anOperation at: aStepLabel [
	"A run still pending when its launch operation ended failed at the step that stopped it, or was cancelled there."

	anOperation isCancelled ifTrue: [ ^ aRun cancelAt: aStepLabel ].
	aRun
		failAt: aStepLabel
		because: (anOperation isDone ifTrue: [ 'no outcome reported' ] ifFalse: [ 'failed' ])
]

{ #category : 'accessing' }
GtLWorkSessionAgent >> firstPrompt [
	conversations
		do: [ :aConversation | 
			aConversation runs
				do: [ :aRun | (aRun prompt ifNil: [ '' ]) ifNotEmpty: [ :aPrompt | ^ aPrompt ] ] ].
	^ nil
]

{ #category : 'gt-extensions' }
GtLWorkSessionAgent >> gtConversationsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Conversations';
		priority: 10;
		question: 'Which conversations did this agent have, how many runs each, and how did the latest one end?';
		items: [ self conversations reversed ];
		column: 'Conversation'
			text: [ :each | each conversationId ifNil: [ 'not captured yet' ] ]
			width: 280;
		column: 'Runs'
			text: [ :each | each runs size ]
			width: 50;
		column: 'Latest run'
			text: [ :each | each runs ifEmpty: [ '' ] ifNotEmpty: [ :theRuns | theRuns last outcomeText ] ]
]

{ #category : 'gt-extensions' }
GtLWorkSessionAgent >> gtOverviewFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Overview';
		priority: 5;
		question: 'Which conversation and run are current, was the run alive at the last probe, and how does a user continue it outside the workbench?';
		items: [ {'Conversations' -> self conversations size.
				'Current conversation' -> self currentConversation.
				'Current run' -> self currentRun.
				'Liveness (last probe)'
					-> (workSession latestProbe
							ifNil: [ 'not probed yet' ]
							ifNotNil: [ :theFacts | theFacts agentLiveness ]).
				'Resume line' -> self resumeLine} ];
		column: 'What'
			text: [ :each | each key ]
			width: 150;
		column: 'Value' text: [ :each | each value ifNil: [ '' ] ];
		send: [ :each | each value ]
]

{ #category : 'testing' }
GtLWorkSessionAgent >> hasRuns [
	^ conversations anySatisfy: [ :each | each runs notEmpty ]
]

{ #category : 'prompting' }
GtLWorkSessionAgent >> isLatestPromptInterrupted [
	"Whether the user interrupted the chat's turn of the current run's latest prompt (an interrupt record after that prompt, or a cancel the run noted): the agent waits for the user, also when no hook says so (Claude Code runs none on an interrupt). Read on the chat the transcript grows; nothing when it has none yet."

	| aRun aConversation aChat aTurn |
	aRun := self currentRun ifNil: [ ^ false ].
	aConversation := (self conversationOf: aRun) ifNil: [ ^ false ].
	aChat := aConversation liveChat ifNil: [ ^ false ].
	aTurn := aChat critical: [ aConversation lastAgentTurnIn: aChat ].
	aTurn ifNil: [ ^ false ].
	^ (aConversation isInterrupted: aTurn)
		and: [ aRun isTurnOfLatestPrompt: aTurn ]
]

{ #category : 'testing' }
GtLWorkSessionAgent >> isRunAlive [
	"Fresh, from the run mode, not from the cached facts."

	^ self currentRun notNil
		and: [ workSession runMode isRunning: self currentRun in: workSession ]
]

{ #category : 'accessing' }
GtLWorkSessionAgent >> lastAnswer [
	"The current conversation's last answer (a GtLAgentAnswer), or nil before the agent ended a turn with one (GtLAgentConversation>>#lastAnswer)."

	^ self currentConversation
		ifNotNil: [ :aConversation | aConversation lastAnswer ]
]

{ #category : 'accessing' }
GtLWorkSessionAgent >> latestRun [
	"The most recent launch, whatever its outcome."

	| theRuns |
	theRuns := conversations flatCollect: [ :each | each runs ].
	theRuns ifEmpty: [ ^ nil ].
	^ theRuns
		inject: theRuns first
		into: [ :aLatest :each | 
			(each startedAt notNil
				and: [ aLatest startedAt isNil or: [ each startedAt >= aLatest startedAt ] ])
				ifTrue: [ each ]
				ifFalse: [ aLatest ] ]
]

{ #category : 'private' }
GtLWorkSessionAgent >> latestStartedOf: aCollection [
	"The conversation or run of aCollection the agent started in last (latestStartTime): the list keeps the order in which they first started, so going back to an earlier conversation does not move it. One without a start time yet counts as the latest; of two with the same time, the later in aCollection."

	^ aCollection
		inject: nil
		into: [ :aLatest :each | 
			| aTime |
			aTime := each latestStartTime.
			(aLatest isNil
				or: [ aTime isNil
						or: [ aLatest latestStartTime notNil and: [ aTime >= aLatest latestStartTime ] ] ])
				ifTrue: [ each ]
				ifFalse: [ aLatest ] ]
]

{ #category : 'launching' }
GtLWorkSessionAgent >> launchToRun: anAgentLaunch [
	"Continuing a conversation that was never prompted starts a new one on the same MCP services: there is nothing to load."

	| aConversation |
	aConversation := self currentConversation.
	(anAgentLaunch isContinuation
		and: [ aConversation notNil and: [ aConversation canBeContinued not ] ])
		ifFalse: [ ^ anAgentLaunch ].
	^ anAgentLaunch asNewConversation
		onMcpServiceNamed: ((aConversation lastMcpServiceNames
				select: [ :each | (workSession mcpServiceNamed: each) notNil ])
				ifEmpty: [ nil ]
				ifNotEmpty: [ :theNames | theNames first ]);
		yourself

]

{ #category : 'persistence' }
GtLWorkSessionAgent >> mergeConversationsFrom: aDescriptorOnDisk base: aDescriptorOrNil [
	"Another object may have written this file since the work session read it (a second workbench on the root, a stale row). Its conversations and runs are kept; a conversation both know is merged per key against what was read; a conversation that was read and is no longer here is not brought back."

	| theBase theOnDisk aLayout |
	aLayout := workSession workbench layout.
	theBase := aDescriptorOrNil
			ifNil: [ #() ]
			ifNotNil: [ aDescriptorOrNil conversations ].
	theOnDisk := aDescriptorOnDisk conversations.
	theOnDisk
		do: [ :aDictionary | 
			(self conversationPersistedAs: aDictionary among: theOnDisk)
				ifNil: [ | aConversation |
					aConversation := GtLAgentConversation
							fromDictionary: aDictionary
							in: aLayout.
					(self dictionaryIn: theBase persisting: aConversation)
						ifNil: [ conversations add: aConversation ] ]
				ifNotNil: [ :aConversation | 
					aConversation
						mergeFrom: aDictionary
						base: (self dictionaryIn: theBase persisting: aConversation)
						in: aLayout ] ]
]

{ #category : 'launching' }
GtLWorkSessionAgent >> prepare: aRun for: anAgentLaunch prompt: aPrompt [
	"A pending run in its conversation, persisted before the run mode starts anything, with the prompt the plan holds. It keeps the settings it starts with, so the next run's can differ."

	| aSpec theMcpServiceNames aConversation aLaunchId |
	aSpec := workSession spec.
	theMcpServiceNames := anAgentLaunch mcpServiceNamesIn: workSession.
	aConversation := anAgentLaunch isContinuation
			ifTrue: [ self currentConversation
					ifNil: [ self error: 'there is no started conversation to continue' ] ]
			ifFalse: [ conversations
					add: (aSpec agentKind newConversationIn: workSession) ].
	aLaunchId := workSession system idGenerator newLaunchId.
	aRun
		launchId: aLaunchId;
		runModeName: aSpec runMode jsonType;
		prompt: aPrompt;
		agentSettings: aSpec agentKind settingsDictionaryForARun;
		startedAt: workSession now;
		startedBy: #workbenchImage.
	aRun mcpServers
		serviceNames: theMcpServiceNames;
		configurationFileName: 'mcp-' , aLaunchId , '.json'.
	aConversation runs add: aRun.
	workSession writeDescriptor.
	^ aRun
]

{ #category : 'printing' }
GtLWorkSessionAgent >> printOn: aStream [
	aStream
		nextPutAll: 'Agent of ';
		print: workSession name;
		nextPutAll: ': ';
		nextPutAll: self conversationsText
]

{ #category : 'prompting' }
GtLWorkSessionAgent >> promptFor: aPrompt [
	"aPrompt as the lifecycle hooks that read back render it, in their order. Every prompt the workbench sends to the agent comes here: each launch (GtLAgentLaunchPlanner>>#plannedPromptOf:in:from:) and each prompt sent into a run (GtLAgentPromptAction>>#promptIn:). A hook that signals leaves the prompt as it was, and is a note of the work session's problems."

	| theProblems |
	theProblems := workSession problems.
	^ (workSession spec lifecycleHooks select: [ :each | each isResolved ])
		inject: (aPrompt ifNil: [ '' ])
		into: [ :aText :aHook | 
			[ | aRendered |
			aRendered := aHook promptFor: aText given: workSession.
			theProblems noteHook: aHook answeredAt: #prompt.
			aRendered ]
				on: Error
				do: [ :anError | 
					theProblems
						noteHookProblem: (GtLLifecycleHookProblem
								hook: aHook
								entry: #prompt
								message: anError messageText asString).
					anError return: aText ] ]
]

{ #category : 'own MCP servers' }
GtLWorkSessionAgent >> readOwnMcpServersAgain [
	"Reads the agent's own servers now, for the MCP servers view only (Codex: its listing, up to 15 s): nothing under the agent folder changes and the run's record stays. Answers nil without an agent."

	| aSpec theServers |
	aSpec := workSession spec.
	(aSpec agentKind isNil or: [ aSpec runMode hasAgent not ]) ifTrue: [ ^ nil ].
	theServers := [ aSpec agentKind ownMcpServersFor: nil in: workSession ]
			on: Error
			do: [ :anError | 
				anError
					return: (GtLAgentOwnMcpServers
							servers: #()
							readBy: 'nothing'
							note: 'the reading failed: ' , anError messageText asString) ].
	readOwnMcpServers := self currentRun -> theServers.
	workSession announceAspect: #mcpServers.
	^ theServers
]

{ #category : 'own MCP servers' }
GtLWorkSessionAgent >> readOwnMcpServersAgainInBackground [
	"The MCP servers view's Read again: never in the UI process, since a listing may take 15 s. A failure is one of the monitor's errors."

	^ workSession workbench
		inBackground: [ self readOwnMcpServersAgain ]
		named: 'Read the MCP servers of ' , workSession name asString
		noting: 'reading the MCP servers of ' , workSession name asString
				, ' failed: '
		then: [ :theServers | theServers ]
]

{ #category : 'launching' }
GtLWorkSessionAgent >> record: aLaunchOutcome of: aRun step: aContext [
	"The run mode's last start step answers the outcome; it is recorded here, and a run that did not start fails that step."

	aRun
		outcome: (aLaunchOutcome isStarted
				ifTrue: [ aLaunchOutcome ]
				ifFalse: [ aLaunchOutcome atStep: aContext label ]).
	workSession writeDescriptor.
	aLaunchOutcome isStarted ifFalse: [ self error: aLaunchOutcome message ].
	aContext message: aLaunchOutcome message.
	^ aLaunchOutcome
]

{ #category : 'launching' }
GtLWorkSessionAgent >> recordOutcomeOf: aRun after: anOperation [
	"A run that did not start is abandoned: what its run mode started outside this VM is stopped."

	| aStepLabel |
	aStepLabel := anOperation endStep ifNotNil: [ :aStep | aStep label ].
	aRun isPending
		ifTrue: [ self
				endPending: aRun
				after: anOperation
				at: aStepLabel ]
		ifFalse: [ aRun noteFailedStepIfUnknown: aStepLabel ].
	aRun isStarted ifFalse: [ self abandon: aRun after: anOperation ].
	workSession writeDescriptor
]

{ #category : 'accessing' }
GtLWorkSessionAgent >> resumeLine [
	^ self currentConversation
		ifNotNil: [ :aConversation | workSession runMode resumeLineFor: aConversation in: workSession ]
]

{ #category : 'settings' }
GtLWorkSessionAgent >> runAgentSettings [
	"The agent kind's settings the current run, else the latest one, started with; nil for a run that recorded none."

	^ ((self currentRun ifNil: [ self latestRun ])
		ifNotNil: [ :aRun | aRun agentSettings ])
		ifNotNil: [ :aDictionary | workSession spec agentKind settings class fromSpecDictionary: aDictionary ]
]

{ #category : 'identity' }
GtLWorkSessionAgent >> runAwaitingCapturedIdentity [
	"The current run, alive or ended, while its conversation still waits for the id the agent gives it; nil otherwise."

	| aRun aConversation |
	aRun := self currentRun ifNil: [ ^ nil ].
	aConversation := self conversationOf: aRun.
	^ (aConversation identityMode = #captured
		and: [ aConversation conversationId isNil ]) ifTrue: [ aRun ]
]

{ #category : 'accessing' }
GtLWorkSessionAgent >> runWithLaunchId: aString [
	"After a new conversation in the same run, the run of that launch in the conversation the agent started in last goes on (captureStartOf:from:in:)."

	^ self
		latestStartedOf: (conversations
				collect: [ :each | each runWithLaunchId: aString ]
				thenSelect: [ :each | each notNil ])
]

{ #category : 'initialization' }
GtLWorkSessionAgent >> setWorkSession: aWorkSession conversations: aCollection [
	workSession := aWorkSession.
	conversations := aCollection asOrderedCollection
]

{ #category : 'own MCP servers' }
GtLWorkSessionAgent >> shownOwnMcpServers [
	"What the MCP servers view shows of the agent's own servers: what Read again read during the current run, else what that run recorded. The view never reads them itself."

	| aRun |
	aRun := self currentRun.
	(readOwnMcpServers notNil and: [ readOwnMcpServers key == aRun ])
		ifTrue: [ ^ readOwnMcpServers value ].
	^ aRun ifNotNil: [ aRun mcpServers ownServers ]
]
