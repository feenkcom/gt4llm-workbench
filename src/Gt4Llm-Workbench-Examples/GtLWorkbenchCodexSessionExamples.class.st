"
I test how the workbench follows a Codex run of a work session, and how it continues a Codex conversation of the Codex home.

I use fixture rollouts in memory file systems and the fakes of the example workbench (a fake clock and a fake host), so no Codex process runs.

My examples cover:
- the id and the rollout of a run: they come from the SessionStart hook record when the user trusted Codex's hooks ({{gtMethod:GtLWorkbenchCodexSessionExamples>>#idAndStateComeFromTheHookRecords}})
- else from the oldest rollout of the Codex home whose session_meta names the agent folder and that started since the launch, in any time zone and across midnight, and never from the rollout of another run
- the state of the run: from the hook records, else from the rollout (a started task is working, task_complete is waiting for you, a process that is gone has ended), and the context usage from the rollout's token counts ({{gtMethod:GtLWorkbenchCodexSessionExamples>>#stateFollowsTheRolloutWithoutHooks}})
- the answer: a completed turn keeps it, and an interrupted or unfinished turn has none ({{gtMethod:GtLWorkbenchCodexSessionExamples>>#completedRolloutTurnKeepsItsAnswer}})
- the chat and the activity built from gt4llm's Codex entries: the prompts without the instructions Codex injects, each answer once, commands and MCP calls, the tokens and the context window ({{gtMethod:GtLWorkbenchCodexSessionExamples>>#readerGivesTheChatAndTheActivityOfARollout}})
- continuing a conversation of the Codex home: the list and the Spotter of the store, the titles, refusing a conversation that a live run holds, and resuming by id ({{gtMethod:GtLWorkbenchCodexSessionExamples>>#spotterSearchesTheCodexConversations}})
- what the store could not read of a Codex session, a compressed rollout or an invalid time, as read problems of the conversations ({{gtMethod:GtLWorkbenchCodexSessionExamples>>#codexConversationsReportACompressedRolloutAndAnInvalidTime}})
- the glance of a Codex work session, which has no Subagents tile ({{gtMethod:GtLWorkbenchCodexSessionExamples>>#codexGlanceHasNoSubAgentsTile}})

{{gtExample:GtLWorkbenchCodexSessionExamples>>#readerGivesTheChatAndTheActivityOfARollout|codeExpanded=false|previewExpanded=true|previewHeight=250}}

{{gtExample:GtLWorkbenchCodexSessionExamples>>#spotterSearchesTheCodexConversations|codeExpanded=false|previewExpanded=true|previewHeight=150}}
"
Class {
	#name : 'GtLWorkbenchCodexSessionExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Agent',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Agent'
}

{ #category : 'examples' }
GtLWorkbenchCodexSessionExamples >> aCodexTranscriptAskedBeforeItsFirstReadKeepsNoStoredSession [
	"A work session read back at a restart has its rollout but no read of it yet; a view that asks for the stored session then gets Claude Code's, the entry reader before a read. The first read, by the Codex agent kind, has none, as a Codex transcript read at once."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 the stored session of a transcript comes from the agent kind it is read with: Codex has none, also when a view asked for it before the first read'>
	| aWorkSession aWorkbench aReread aTranscript |
	aWorkSession := self idComesFromTheRolloutWithoutHooks.
	aWorkbench := aWorkSession workbench.
	aWorkbench monitor
		tick;
		probeAll.
	aWorkbench lease release.
	aReread := GtLWorkbench root: aWorkbench layout root system: aWorkbench system.
	aReread catalog scan.
	aTranscript := (aReread workSessionNamed: aWorkSession name) agent
			currentConversation transcript.
	self assert: aTranscript storedSession notNil.
	self assert: aReread lease acquire.
	aReread monitor
		tick;
		probeAll.
	self
		assert: (aReread workSessionNamed: aWorkSession name) agent currentConversation
				transcript == aTranscript.
	self assert: aTranscript chat turns notEmpty.
	self assert: aTranscript storedSession isNil.
	aReread lease release.
	^ aTranscript
]

{ #category : 'examples' }
GtLWorkbenchCodexSessionExamples >> aCodexTranscriptHasNoStoredSession [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 the stored session of a transcript comes from the agent kind it is read with: Codex has none, so the views that need the whole file and its subagents'' files show nothing for a rollout'>
	| aWorkSession aTranscript |
	aWorkSession := self idComesFromTheRolloutWithoutHooks.
	aWorkSession workbench monitor
		tick;
		probeAll.
	aTranscript := aWorkSession agent currentConversation transcript.
	self assert: aTranscript chat turns notEmpty.
	self assert: aTranscript storedSession isNil.
	self assert: (GtLTranscript on: aTranscript file) storedSession notNil.
	^ aTranscript
]

{ #category : 'examples' }
GtLWorkbenchCodexSessionExamples >> abortedRolloutTurnHasNoAnswer [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.5 a Codex turn the user interrupted (turn_aborted in the rollout) has no answer, also when a later prompt follows it: its interim message is not the last shownAnswerText'>
	| aWorkSession aMonitor aRollout aTurn |
	aWorkSession := self idComesFromTheRolloutWithoutHooks.
	aMonitor := aWorkSession workbench monitor.
	aRollout := aWorkSession agent currentConversation transcriptFile.
	self
		write: {self
					record: 'event_msg'
					at: 10
					payload: {'type' -> 'agent_message'.
							'message' -> 'Looking at the folder first.'}.
				self
					record: 'event_msg'
					at: 11
					payload: {'type' -> 'turn_aborted'.
							'reason' -> 'interrupted'}.
				self
					record: 'event_msg'
					at: 12
					payload: {'type' -> 'user_message'.
							'message' -> 'Only count the files.'}}
		to: aRollout.
	aMonitor
		tick;
		probeAll.
	aTurn := aWorkSession sessionChat turns
			at: aWorkSession sessionChat turns size - 1.
	self
		assert: aWorkSession sessionChat turns last promptText
		equals: 'Only count the files.'.
	self assert: aTurn isInterrupted.
	self assert: (aWorkSession agent currentConversation hasEnded: aTurn) not.
	self assert: aWorkSession lastAnswer isNil.
	self
		assert: (aWorkSession sessionChat stateOf: aTurn) text
		equals: 'no answer: the turn was interrupted'.
	GtLWorkSessionChatExamples new assertTheChatsOfTheWorkSessionAgree: aWorkSession.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchCodexSessionExamples >> codexConversationOfALiveRunIsRefusedWithTheReason [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 continuing a Codex conversation whose work session of this workbench has a live run is refused with the reason: Codex refuses to continue a conversation another process holds (already has an active writer); once that run ended, the problem no longer speaks of a live run'>
	| aWorkSession aRequest |
	aWorkSession := self continuingACodexConversationResumesItById.
	self assert: aWorkSession agent isRunAlive.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkSession workbench.
	aRequest useCodexInTerminal.
	aRequest
		continueConversation: (aRequest continuableConversations
				conversationWithId: aWorkSession agent currentConversation conversationId).
	self
		assert: (aRequest validate collect: [ :each | each text ]) asArray
		equals: {'the work session ' , aWorkSession name
					, ' has this conversation, and its agent run is alive (Codex refuses to continue a conversation another process holds): continue it in '
					, aWorkSession name}.
	self assert: aWorkSession stopAgent isDone.
	self assert: aWorkSession agent isRunAlive not.
	self
		assert: (aRequest validate collect: [ :each | each text ]) asArray
		equals: {'the work session ' , aWorkSession name
					, ' has this conversation: continue it in ' , aWorkSession name}.
	^ aRequest
]

{ #category : 'examples' }
GtLWorkbenchCodexSessionExamples >> codexConversationWithoutAnIndexNameIsTitledByItsFirstPrompt [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 agent-workbench/request-11.1 a Codex conversation that session_index.jsonl does not name (Codex names a thread only when the user does) is listed by the first line of its first promptText, as Codex''s own resume picker shows it, so it can be found and continued by what it was about'>
	| aRequest aHome anId theConversations aConversation |
	aRequest := self codexRequestWithConversations.
	aHome := aRequest draftSpec agentKind
			codexHomeFor: aRequest spec
			in: aRequest workbench.
	anId := 'dddd4444-0000-4000-8000-000000000004'.
	self
		write: {self
					sessionMetaOf: anId
					in: '/work/parser'
					at: 10.
				self
					record: 'event_msg'
					at: 11
					payload: {'type' -> 'user_message'.
							'message' -> ('Port the parser' , String lf , 'to the new grammar')}}
		to: aHome / 'sessions' / '2026' / '11' / '30'
				/ ('rollout-2026-11-30T10-00-09-' , anId , '.jsonl').
	theConversations := aRequest continuableConversations.
	theConversations read.
	self assert: theConversations readProblems isEmpty.
	aConversation := theConversations conversations
			detect: [ :each | each conversationId = anId ].
	self assert: aConversation title equals: 'Port the parser'.
	self
		assert: ((GtLWorkbenchContinueConversationExamples new
				spotterSearchOf: theConversations
				for: 'grammar') at: 'Conversations by title' ifAbsent: [ #() ]) isEmpty.
	self
		assert: ((GtLWorkbenchContinueConversationExamples new
				spotterSearchOf: theConversations
				for: 'port the') at: 'Conversations by title') size
		equals: 1.
	^ aConversation
]

{ #category : 'examples' }
GtLWorkbenchCodexSessionExamples >> codexConversationsReportACompressedRolloutAndAnInvalidTime [
	<gtExample>
	<return: #GtLCodexHomeConversations>
	<gtLRequirement: 'agent-workbench/request-12.1 agent-workbench/request-11.1 what the store cannot read of a Codex session is a read problem of the conversations with its file and line: a compressed rollout, whose metadata is not decoded, and a session_meta with an invalid time; the conversation is listed all the same'>
	| aRequest aHome aCompressedId anInvalidId theConversations |
	aRequest := self codexRequestWithConversations.
	aHome := aRequest draftSpec agentKind codexHomeFor: aRequest spec in: aRequest workbench.
	aCompressedId := 'eeee5555-0000-4000-8000-000000000005'.
	(aHome / 'sessions' / '2026' / '11' / '30'
		/ ('rollout-2026-11-30T10-00-09-' , aCompressedId , '.jsonl.zst'))
		writeStreamDo: [ :aStream | aStream nextPutAll: 'not decoded' ].
	anInvalidId := 'ffff6666-0000-4000-8000-000000000006'.
	self
		write: {(self sessionMetaOf: anInvalidId in: '/work/parser' at: 12)
					in: [ :aRecord | 
						(aRecord at: 'payload') at: 'timestamp' put: 'not a time'.
						aRecord ]}
		to: aHome / 'sessions' / '2026' / '11' / '30'
				/ ('rollout-2026-11-30T10-00-12-' , anInvalidId , '.jsonl').
	theConversations := aRequest continuableConversations.
	theConversations read.
	self
		assert: theConversations readProblems asSortedCollection asArray
		equals: {'/home/.codex/sessions/2026/11/30/rollout-2026-11-30T10-00-09-' , aCompressedId
					, '.jsonl.zst: Compressed rollout: identity read from filename; metadata not decoded'.
				'/home/.codex/sessions/2026/11/30/rollout-2026-11-30T10-00-12-' , anInvalidId
					, '.jsonl:1: Invalid timestamp: ''not a time'''}.
	self
		assert: ((theConversations conversations collect: [ :each | each conversationId ])
				includesAll: {aCompressedId. anInvalidId}).
	^ theConversations
]

{ #category : 'examples' }
GtLWorkbenchCodexSessionExamples >> codexGlanceHasNoSubAgentsTile [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 agent-workbench/request-7.6 the glance of a Codex work session shows no Subagents tile and its overview no Subagents row, as the workbench offers no subagents for Codex; a Claude Code work session keeps it'>
	| aWorkSession aMonitor theTitles |
	aWorkSession := self idComesFromTheRolloutWithoutHooks.
	aMonitor := aWorkSession workbench monitor.
	aMonitor
		tick;
		probeAll.
	self assert: aWorkSession activity notNil.
	theTitles := (GtLWorkSessionCard cardsFor: aWorkSession)
			collect: [ :each | each title ].
	self assert: (theTitles includes: 'Tool calls').
	self assert: (theTitles includes: 'Subagents') not.
	self
		assert: (aWorkSession activityOverviewRows collect: [ :each | each label ]) asArray
		equals: #('Now' 'Context size' 'Tokens' 'Tool calls').
	self assert: GtLClaudeCodeAgentKind new subAgentsFolder notNil.
	^ aWorkSession
]

{ #category : 'fixtures' }
GtLWorkbenchCodexSessionExamples >> codexRequestWithConversations [
	"A Codex request of the example workbench whose Codex home keeps three conversations."

	| aRequest |
	aRequest := GtLWorkbenchCodexExamples new codexRequest.
	self
		writeConversationsInto: (aRequest draftSpec agentKind codexHomeFor: aRequest spec in: aRequest workbench).
	^ aRequest
]

{ #category : 'examples' }
GtLWorkbenchCodexSessionExamples >> completedRolloutTurnKeepsItsAnswer [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.2 without hook records a Codex turn ends with its task_complete in the rollout: a completed turn keeps its answer after the process is gone'>
	| aWorkSession aTurn |
	aWorkSession := self stateFollowsTheRolloutWithoutHooks.
	aTurn := aWorkSession sessionChat turns last.
	self assert: aWorkSession status agentState equals: #ended.
	self assert: aTurn turnEnd notNil.
	self
		assert: aWorkSession lastAnswer text
		equals: 'There is AGENTS.md; 3 + 4 is 7.'.
	self assert: (aWorkSession sessionChat stateOf: aTurn) text isEmptyOrNil.
	GtLWorkSessionChatExamples new assertTheChatsOfTheWorkSessionAgree: aWorkSession.
	^ aWorkSession
]

{ #category : 'fixtures' }
GtLWorkbenchCodexSessionExamples >> completedTurn [
	| anAnswer |
	anAnswer := 'There is AGENTS.md; 3 + 4 is 7.'.
	^ {self
			record: 'response_item'
			at: 13
			payload: {'type' -> 'message'.
					'role' -> 'assistant'.
					'content'
						-> {{'type' -> 'output_text'.
									'text' -> anAnswer} asOrderedDictionary}}.
		self
			record: 'event_msg'
			at: 13
			payload: {'type' -> 'item_completed'.
					'turn_id' -> 't1'.
					'item'
						-> {'type' -> 'AgentMessage'.
								'id' -> 'a1'.
								'phase' -> 'final_answer'.
								'content'
									-> {{'type' -> 'text'.
												'text' -> anAnswer} asOrderedDictionary}} asOrderedDictionary}.
		self
			record: 'event_msg'
			at: 14
			payload: {'type' -> 'task_complete'.
					'turn_id' -> 't1'.
					'duration_ms' -> 8000.
					'last_agent_message' -> anAnswer}}
]

{ #category : 'examples' }
GtLWorkbenchCodexSessionExamples >> continuingACodexConversationResumesItById [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 agent-workbench/client-6.5 continuing a conversation of the Codex home in a new work session brings nothing into the agent folder: the conversation is continued where its rollout is, its first run is codex resume <id> -C <the new agent folder>, its origin (type codexHomeConversation) is read back by a workbench image that scans the folder, and only Codex can continue it'>
	| aRequest aConversation anOperation aWorkSession aWrapper aSecond anOrigin |
	aRequest := self codexRequestWithConversations.
	aConversation := aRequest continuableConversations
			conversationWithId: 'cccc3333-0000-4000-8000-000000000003'.
	self assert: aConversation title equals: 'Review the tests'.
	self assert: (GtLClaudeCodeAgentKind new canContinue: aConversation) not.
	self assert: (aRequest draftSpec agentKind canContinue: aConversation).
	aRequest continueConversation: aConversation.
	self assert: aRequest validate isEmpty.
	self
		assert: (aRequest notes
				anySatisfy: [ :each | each includesSubstring: 'codex resume cccc3333' ]).
	anOperation := aRequest workbench create: aRequest.
	self assert: anOperation isDone description: [ anOperation summary ].
	aWorkSession := anOperation workSession.
	self
		assert: aWorkSession agent currentConversation conversationId
		equals: aConversation conversationId.
	self
		assert: aWorkSession agent currentConversation transcriptFile
		equals: (aWorkSession workbench layout fileAt: aConversation transcript).
	self
		assert: (aWorkSession agentFolder directory allChildren
				noneSatisfy: [ :each | each basename endsWith: '.jsonl' ]).
	aWrapper := (aWorkSession runMode
			wrapperFileOf: aWorkSession agent currentRun
			in: aWorkSession) contents.
	self
		assert: (aWrapper
				includesSubstring: '''codex'' resume ''cccc3333-0000-4000-8000-000000000003''').
	self
		assert: aWorkSession agent resumeLine
		equals: 'cd ''' , aWorkSession agentFolder directory fullName
				, ''' && env CODEX_HOME=''/home/.codex'' ''codex'' resume ''cccc3333-0000-4000-8000-000000000003'' -C '''
				, aWorkSession agentFolder directory fullName
				, ''' -c ''mcp_servers={gtoolkit={url="http://127.0.0.1:8300/"}}'' -a on-request -s workspace-write'.
	aSecond := GtLWorkbench
			root: aWorkSession workbench layout root
			system: aWorkSession workbench system.
	aSecond refresh.
	anOrigin := (aSecond workSessionNamed: aWorkSession name) agent
			currentConversation origin.
	self assert: anOrigin jsonType equals: 'codexHomeConversation'.
	self assert: anOrigin codexHome equals: '/home/.codex'.
	self assert: anOrigin transfer equals: #inPlace.
	self assert: anOrigin directory equals: '/work/tests'.
	aRequest := self codexRequestWithConversations.
	aRequest
		continueConversation: (aRequest continuableConversations
				conversationWithId: 'aaaa1111-0000-4000-8000-000000000001').
	aRequest useClaudeInTerminal.
	self assert: aRequest conversationToContinue isNil.
	^ aWorkSession
]

{ #category : 'fixtures' }
GtLWorkbenchCodexSessionExamples >> conversationId [
	^ '019a2b3c-4d5e-7f60-8a9b-0c1d2e3f4a5b'
]

{ #category : 'fixtures' }
GtLWorkbenchCodexSessionExamples >> homeConversations [
	"id -> title, update time, recorded folder: two updated at the same time, so the id orders them."

	^ {'aaaa1111-0000-4000-8000-000000000001'
			-> #('Fix the parser' '2026-11-30T10:00:00Z' '/work/parser').
		'cccc3333-0000-4000-8000-000000000003'
			-> #('Review the tests' '2026-12-01T10:00:00Z' '/work/tests').
		'bbbb2222-0000-4000-8000-000000000002'
			-> #('Write the docs' '2026-12-01T10:00:00Z' '/work/docs')}
]

{ #category : 'examples' }
GtLWorkbenchCodexSessionExamples >> idAndStateComeFromTheHookRecords [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 a Codex run whose hooks the user trusted gets its id and transcript from the SessionStart hook record, as a Claude Code run does; its hook records give its state (UserPromptSubmit working, PermissionRequest asks permission, Stop waiting for you with the answer, SessionEnd ended) also when its rollout says a task still runs'>
	| aWorkSession anExamples aMonitor aRollout |
	aWorkSession := GtLWorkbenchCodexExamples new codexWorkSession.
	anExamples := GtLWorkbenchExamples new.
	aMonitor := aWorkSession workbench monitor.
	aRollout := self rolloutIn: aWorkSession startingAt: 5.
	self
		write: (self runningTurnIn: aWorkSession agentFolder directory fullName)
		to: aRollout.
	anExamples
		writeHookRecord: 'sessionstart'
		of: aWorkSession
		data: (Dictionary new
				at: 'session_id' put: self conversationId;
				at: 'transcript_path' put: aRollout fullName;
				at: 'source' put: 'startup';
				at: 'hook_event_name' put: 'SessionStart';
				yourself).
	anExamples
		writeHookRecord: 'userpromptsubmit'
		of: aWorkSession
		data: (Dictionary new
				at: 'prompt' put: 'List the files and evaluate 3 + 4';
				yourself).
	aMonitor
		tick;
		probeAll.
	self
		assert: aWorkSession agent currentConversation conversationId
		equals: self conversationId.
	self
		assert: aWorkSession agent currentConversation transcriptFile
		equals: aRollout.
	self assert: aWorkSession agent currentRun latestEvent isPrompted.
	self assert: aWorkSession status agentState equals: #working.
	anExamples
		writeHookRecord: 'permissionrequest'
		of: aWorkSession
		data: (Dictionary new
				at: 'tool_name' put: 'shell';
				yourself).
	aMonitor
		tick;
		probeAll.
	self assert: aWorkSession status agentState equals: #needsPermission.
	anExamples
		writeHookRecord: 'stop'
		of: aWorkSession
		data: (Dictionary new
				at: 'last_assistant_message' put: 'There is AGENTS.md; 3 + 4 is 7.';
				yourself).
	aMonitor
		tick;
		probeAll.
	self assert: aWorkSession activity isWorking.
	self assert: aWorkSession status agentState equals: #waitingForYou.
	self
		assert: aWorkSession agent currentRun eventAnswer
		equals: 'There is AGENTS.md; 3 + 4 is 7.'.
	anExamples
		writeHookRecord: 'sessionend'
		of: aWorkSession
		data: (Dictionary new
				at: 'reason' put: 'exit';
				yourself).
	aWorkSession system host processes
		crash: aWorkSession agent currentRun identity.
	aMonitor
		tick;
		probeAll.
	self assert: aWorkSession agent currentRun endReason equals: 'exit'.
	self assert: aWorkSession status agentState equals: #ended.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchCodexSessionExamples >> idComesFromTheRolloutInAnotherTimeZone [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 a Codex run without hook records gets its id from its rollout in every time zone of the workbench image: the session_meta gives the start in UTC, the rollout is filed and named in local time'>
	| anOriginal aWorkSession |
	anOriginal := DateAndTime localTimeZone.
	[ DateAndTime
		localTimeZone: (TimeZone
				offset: (anOriginal offset hours >= 0
						ifTrue: [ -11 hours ]
						ifFalse: [ 13 hours ])
				name: 'Example zone'
				abbreviation: 'EX').
	aWorkSession := self idComesFromTheRolloutWithoutHooks ]
		ensure: [ DateAndTime localTimeZone: anOriginal ].
	self
		assert: aWorkSession agent currentConversation conversationId
		equals: self conversationId.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchCodexSessionExamples >> idComesFromTheRolloutWithoutHooks [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 a Codex run without hook records (hooks not trusted) gets its id from the oldest rollout of the Codex home whose session_meta names the agent folder and that started since the launch; a rollout of another folder, or one that started before the launch (beyond a clock margin of seconds), is not taken; the id and the rollout are persisted, as a hook record''s would be'>
	| aWorkSession aMonitor aFolder anOlder aSecond |
	aWorkSession := GtLWorkbenchCodexExamples new codexWorkSession.
	aMonitor := aWorkSession workbench monitor.
	aFolder := aWorkSession agentFolder directory fullName.
	self
		write: {self
					sessionMetaOf: '0000aaaa-0000-4000-8000-0000000000aa'
					in: '/work/elsewhere'
					at: 30}
		to: (self
				rolloutIn: aWorkSession
				startingAt: 30
				id: '0000aaaa-0000-4000-8000-0000000000aa').
	anOlder := self
			sessionMetaOf: '0000bbbb-0000-4000-8000-0000000000bb'
			in: aFolder
			at: -30.
	self
		write: {anOlder}
		to: (self
				rolloutIn: aWorkSession
				startingAt: -30
				id: '0000bbbb-0000-4000-8000-0000000000bb').
	aMonitor tick.
	self assert: aWorkSession agent awaitsCapturedIdentity.
	self assert: aWorkSession agent currentConversation conversationId isNil.
	self
		write: (self runningTurnIn: aFolder)
		to: (self rolloutIn: aWorkSession startingAt: 5).
	aMonitor tick.
	self assert: aWorkSession agent awaitsCapturedIdentity not.
	self
		assert: aWorkSession agent currentConversation conversationId
		equals: self conversationId.
	self
		assert: aWorkSession agent currentConversation transcriptFile
		equals: (self rolloutIn: aWorkSession startingAt: 5).
	self assert: aWorkSession agent currentRun latestEvent isNil.
	aSecond := GtLWorkbench
			root: aWorkSession workbench layout root
			system: aWorkSession workbench system.
	aSecond refresh.
	self
		assert: (aSecond workSessionNamed: aWorkSession name) agent currentConversation
				conversationId
		equals: self conversationId.
	^ aWorkSession
]

{ #category : 'support' }
GtLWorkbenchCodexSessionExamples >> readRollout: aFile [
	"The transcript of a whole Codex rollout, read to its end: its chat, asked for before the read, and its activity grow with gt4llm's entries."

	| aTranscript |
	aTranscript := (GtLTranscript on: aFile)
			reader: (GtLSessionEntryReader codexOn: aFile);
			yourself.
	aTranscript
		keepsChat: true;
		chat.
	aTranscript readWith: nil maxChunks: SmallInteger maxVal.
	^ aTranscript
]

{ #category : 'examples' }
GtLWorkbenchCodexSessionExamples >> readerGivesTheChatAndTheActivityOfARollout [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 the Codex rollout reader gives the workbench''s chat and activity: the prompt (not the injected context, and once although Codex records it twice), the answer once, a command and an MCP call with their inputs and outputs (an MCP call named as its server and tool), the turn with its time, the token totals, the context and its window, the model and the version; it reads only what was appended'>
	| aFile aReader anActivity aTurn theCalls aTranscript |
	aFile := FileSystem memory root / 'rollout.jsonl'.
	self write: (self runningTurnIn: '/work/agent') to: aFile.
	aReader := GtLSessionEntryReader codexOn: aFile.
	aTranscript := (GtLTranscript on: aFile)
			reader: aReader;
			yourself.
	anActivity := aTranscript activity.
	aTranscript
		keepsChat: true;
		chat.
	self assert: (aTranscript readWith: nil maxChunks: SmallInteger maxVal).
	self assert: anActivity isWorking.
	self assert: aTranscript chat turns size equals: 1.
	self assert: anActivity title equals: 'List the files and evaluate 3 + 4'.
	theCalls := aTranscript chat toolCalls.
	self
		assert: (theCalls collect: [ :each | each displayName ]) asArray
		equals: #('exec_command' 'gt: evaluate').
	self
		assert: (theCalls collect: [ :each | each inputSummary ]) asArray
		equals: #('ls' '3 + 4').
	self
		assert: (theCalls collect: [ :each | each status ]) asArray
		equals: #('done' 'done').
	self assert: theCalls last serverName equals: 'gt'.
	self assert: anActivity totalTokens equals: 12300.
	self
		assert: (anActivity tokensByModel at: 'gpt-5.5-codex') asArray
		equals: #(4000 300 0 8000).
	self assert: anActivity contextSize equals: 6200.
	self assert: anActivity contextWindow equals: 272000.
	self assert: anActivity agentVersion equals: '0.177.3'.
	self assert: (aTranscript readWith: nil maxChunks: SmallInteger maxVal) not.
	self
		write: self completedTurn
				, {self
							record: 'event_msg'
							at: 14
							payload: {'type' -> 'token_count'.
									'info'
										-> {'total_token_usage'
													-> {'input_tokens' -> 12000.
															'cached_input_tokens' -> 8000.
															'output_tokens' -> 300} asOrderedDictionary} asOrderedDictionary}}
		to: aFile.
	self assert: (aTranscript readWith: nil maxChunks: SmallInteger maxVal).
	self assert: anActivity isWorking not.
	self assert: anActivity totalTokens equals: 12300.
	self assert: aTranscript chat turns size equals: 1.
	aTurn := aTranscript chat turns first.
	self assert: aTurn shownAnswerText equals: 'There is AGENTS.md; 3 + 4 is 7.'.
	self assert: aTurn outputTokens equals: 300.
	self assert: (aTurn workSummary beginsWith: '2 tool calls').
	^ aTranscript
]

{ #category : 'examples' }
GtLWorkbenchCodexSessionExamples >> readerKeepsAnAnswerThatRepeatsAnEarlierText [
	"Codex writes each text of a turn in several records one after the other, and its task_complete repeats the last one: they are one text. A text that says again what the turn said before another text is a text of its own, and it is the answer when it is the last."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 the Codex rollout reader gives the workbench''s chat and activity: the prompt (not the injected context, and once although Codex records it twice), the answer once, a command and an MCP call with their inputs and outputs (an MCP call named as its server and tool), the turn with its time, the token totals, the context and its window, the model and the version; it reads only what was appended'>
	| theRecords aMessage aFile aChat aTurn |
	aMessage := [ :aSecond :aText | 
		{self
				record: 'response_item'
				at: aSecond
				payload: {'type' -> 'message'.
						'role' -> 'assistant'.
						'content'
							-> {{'type' -> 'output_text'.
										'text' -> aText} asOrderedDictionary}}.
			self
				record: 'event_msg'
				at: aSecond
				payload: {'type' -> 'agent_message'.
						'message' -> aText}} ].
	theRecords := OrderedCollection new.
	theRecords
		add: (self
				record: 'event_msg'
				at: 1
				payload: {'type' -> 'user_message'.
						'message' -> 'Run the tests and update the docs'}).
	theRecords addAll: (aMessage value: 2 value: 'All tests pass.').
	theRecords addAll: (aMessage value: 3 value: 'Now the docs.').
	theRecords addAll: (aMessage value: 4 value: 'All tests pass.').
	theRecords
		add: (self
				record: 'event_msg'
				at: 5
				payload: {'type' -> 'task_complete'.
						'turn_id' -> 't1'.
						'last_agent_message' -> 'All tests pass.'}).
	aFile := FileSystem memory / 'rollout.jsonl'.
	self write: theRecords to: aFile.
	aChat := (self readRollout: aFile) chat.
	aTurn := aChat turns last.
	self assert: (aTurn shownAnswerText endsWith: 'All tests pass.').
	^ aChat
]

{ #category : 'examples' }
GtLWorkbenchCodexSessionExamples >> readerLeavesOutTheInjectedInstructions [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 the Codex rollout reader takes the prompts from the UserMessage items when the rollout has them, and a user response item as a prompt only in a rollout without them; the # AGENTS.md instructions message Codex injects is never a prompt, so the title and the turns come from the real prompts (seen live)'>
	| theTranscripts |
	theTranscripts := #(true false)
			collect: [ :withItems | 
				| aFile |
				aFile := FileSystem memory root / 'rollout.jsonl'.
				self
					write: (self turnAfterInjectedInstructionsIn: '/work/agent' withItems: withItems)
					to: aFile.
				self readRollout: aFile ].
	theTranscripts
		do: [ :aTranscript | 
			self
				assert: (aTranscript chat turns collect: [ :each | each promptText ]) asArray
				equals: #('Reply with the word READY').
			self assert: aTranscript activity title equals: 'Reply with the word READY' ].
	^ theTranscripts
]

{ #category : 'examples' }
GtLWorkbenchCodexSessionExamples >> readerTakesOnlyUserMessageItemsOnceItHasSeenThem [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 once a Codex rollout has UserMessage items, a user response item that no item repeats is context Codex added, not a prompt'>
	| aFile anActivity aReader aTranscript |
	aFile := FileSystem memory root / 'rollout.jsonl'.
	self
		write: (self turnAfterInjectedInstructionsIn: '/work/agent' withItems: true)
		to: aFile.
	aReader := GtLSessionEntryReader codexOn: aFile.
	aTranscript := (GtLTranscript on: aFile)
			reader: aReader;
			yourself.
	anActivity := aTranscript activity.
	aTranscript
		keepsChat: true;
		chat.
	aTranscript readWith: nil maxChunks: SmallInteger maxVal.
	self
		write: {self
					record: 'response_item'
					at: 20
					payload: {'type' -> 'message'.
							'role' -> 'user'.
							'content'
								-> {{'type' -> 'input_text'.
											'text' -> 'Approved command prefix saved'} asOrderedDictionary}}}
		to: aFile.
	aTranscript readWith: nil maxChunks: SmallInteger maxVal.
	self assert: aTranscript chat turns size equals: 1.
	self assert: anActivity title equals: 'Reply with the word READY'.
	^ aTranscript
]

{ #category : 'fixtures' }
GtLWorkbenchCodexSessionExamples >> record: aType at: aSecond payload: thePairs [
	^ OrderedDictionary new
		at: 'timestamp' put: (GtLFakeClock utcStampAt: aSecond);
		at: 'type' put: aType;
		at: 'payload' put: thePairs asOrderedDictionary;
		yourself
]

{ #category : 'fixtures' }
GtLWorkbenchCodexSessionExamples >> rolloutIn: aWorkSession startingAt: aSecond [
	^ self
		rolloutIn: aWorkSession
		startingAt: aSecond
		id: self conversationId
]

{ #category : 'fixtures' }
GtLWorkbenchCodexSessionExamples >> rolloutIn: aWorkSession startingAt: aSecond id: anId [
	"Where Codex files the rollout of a session started aSecond seconds after the example clock's start: under the local date of that instant, named by its local time, as Codex does; the session_meta inside gives the instant in UTC (sessionMetaOf:in:at:)."

	| aTime |
	aTime := (GtLFakeClock start + aSecond seconds) asLocal.
	^ (aWorkSession spec agentKind codexHomeIn: aWorkSession) / 'sessions'
		/ (aTime year printPaddedWith: $0 to: 4)
		/ (aTime month printPaddedWith: $0 to: 2)
		/ (aTime dayOfMonth printPaddedWith: $0 to: 2)
		/ ('rollout-' , aTime asDate yyyymmdd , 'T'
				, (aTime asTime print24 copyReplaceAll: ':' with: '-') , '-' , anId
				, '.jsonl')
]

{ #category : 'examples' }
GtLWorkbenchCodexSessionExamples >> rolloutTurnWithoutTaskCompleteHasNoAnswer [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.2 without hook records a Codex turn ends with its task_complete in the rollout: a turn whose process is gone before it completed has no answer, its interim message is not the last shownAnswerText'>
	| aWorkSession aMonitor aRollout aTurn |
	aWorkSession := self idComesFromTheRolloutWithoutHooks.
	aMonitor := aWorkSession workbench monitor.
	aRollout := aWorkSession agent currentConversation transcriptFile.
	self
		write: {self
					record: 'event_msg'
					at: 10
					payload: {'type' -> 'agent_message'.
							'message' -> 'Looking at the folder first.'}}
		to: aRollout.
	aMonitor
		tick;
		probeAll.
	aTurn := aWorkSession sessionChat turns last.
	self assert: aTurn shownAnswerText equals: 'Looking at the folder first.'.
	self assert: aWorkSession status agentState equals: #working.
	aWorkSession system host processes
		crash: aWorkSession agent currentRun identity.
	aMonitor
		tick;
		probeAll.
	self assert: aWorkSession status agentState equals: #ended.
	self assert: (aWorkSession agent currentConversation hasEnded: aTurn) not.
	self assert: aWorkSession lastAnswer isNil.
	self
		assert: (aWorkSession sessionChat stateOf: aTurn) text
		equals: 'no answer: the agent stopped'.
	GtLWorkSessionChatExamples new assertTheChatsOfTheWorkSessionAgree: aWorkSession.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchCodexSessionExamples >> runThatEndedBeforeItsRolloutIsScannedOnceMore [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 a short Codex run that ended before its rollout was found gets one more scan after its end, so it still gets its id; only one: a rollout that appears after that scan is not looked for again'>
	| aWorkSession aLaterSession aFolder |
	aWorkSession := GtLWorkbenchCodexExamples new codexWorkSession.
	aFolder := aWorkSession agentFolder directory fullName.
	aWorkSession agent currentRun
		endBecause: 'the agent ended'
		at: aWorkSession now.
	self assert: aWorkSession agent awaitsCapturedIdentity not.
	self
		write: (self runningTurnIn: aFolder)
		to: (self rolloutIn: aWorkSession startingAt: 5).
	aWorkSession workbench monitor tick.
	self
		assert: aWorkSession agent currentConversation conversationId
		equals: self conversationId.
	aLaterSession := GtLWorkbenchCodexExamples new codexWorkSession.
	aLaterSession agent currentRun
		endBecause: 'the agent ended'
		at: aLaterSession now.
	aLaterSession workbench monitor tick.
	self assert: aLaterSession agent currentConversation conversationId isNil.
	self
		write: (self runningTurnIn: aLaterSession agentFolder directory fullName)
		to: (self rolloutIn: aLaterSession startingAt: 5).
	aLaterSession workbench monitor tick.
	self assert: aLaterSession agent currentConversation conversationId isNil.
	^ aWorkSession
]

{ #category : 'fixtures' }
GtLWorkbenchCodexSessionExamples >> runningTurnIn: aFolderPath [
	"A turn that runs a command and calls the agent image's MCP server, until the token count after the calls."

	| aPrompt |
	aPrompt := 'List the files and evaluate 3 + 4'.
	^ {self
			sessionMetaOf: self conversationId
			in: aFolderPath
			at: 5.
		self
			record: 'turn_context'
			at: 5
			payload: {'turn_id' -> 't1'.
					'cwd' -> aFolderPath.
					'model' -> 'gpt-5.5-codex'.
					'approval_policy' -> 'on-request'}.
		self
			record: 'event_msg'
			at: 6
			payload: {'type' -> 'task_started'.
					'turn_id' -> 't1'.
					'model_context_window' -> 272000}.
		self
			record: 'response_item'
			at: 6
			payload: {'type' -> 'message'.
					'role' -> 'user'.
					'content'
						-> {{'type' -> 'input_text'.
									'text' -> '<environment_context>cwd</environment_context>'}
									asOrderedDictionary}}.
		self
			record: 'response_item'
			at: 6
			payload: {'type' -> 'message'.
					'role' -> 'user'.
					'content'
						-> {{'type' -> 'input_text'.
									'text' -> aPrompt} asOrderedDictionary}}.
		self
			record: 'event_msg'
			at: 6
			payload: {'type' -> 'item_completed'.
					'turn_id' -> 't1'.
					'item'
						-> {'type' -> 'UserMessage'.
								'id' -> 'u1'.
								'content'
									-> {{'type' -> 'text'.
												'text' -> aPrompt} asOrderedDictionary}} asOrderedDictionary}.
		self
			record: 'response_item'
			at: 8
			payload: {'type' -> 'function_call'.
					'call_id' -> 'call_1'.
					'name' -> 'exec_command'.
					'arguments' -> '{"cmd":"ls"}'}.
		self
			record: 'event_msg'
			at: 9
			payload: {'type' -> 'item_completed'.
					'turn_id' -> 't1'.
					'item'
						-> {'type' -> 'CommandExecution'.
								'id' -> 'call_1'.
								'command' -> 'ls'.
								'cwd' -> aFolderPath.
								'exit_code' -> 0.
								'status' -> 'completed'.
								'aggregated_output' -> 'AGENTS.md'} asOrderedDictionary}.
		self
			record: 'response_item'
			at: 9
			payload: {'type' -> 'function_call_output'.
					'call_id' -> 'call_1'.
					'output' -> 'AGENTS.md'}.
		self
			record: 'response_item'
			at: 10
			payload: {'type' -> 'function_call'.
					'call_id' -> 'call_2'.
					'name' -> 'mcp__gt__evaluate'.
					'arguments' -> '{"code":"3 + 4"}'}.
		self
			record: 'event_msg'
			at: 11
			payload: {'type' -> 'item_completed'.
					'turn_id' -> 't1'.
					'item'
						-> {'type' -> 'McpToolCall'.
								'id' -> 'call_2'.
								'server' -> 'gt'.
								'tool' -> 'evaluate'.
								'arguments' -> {'code' -> '3 + 4'} asOrderedDictionary.
								'status' -> 'completed'.
								'result'
									-> {'content'
												-> {{'type' -> 'text'.
															'text' -> '7'} asOrderedDictionary}} asOrderedDictionary}
								asOrderedDictionary}.
		self
			record: 'event_msg'
			at: 12
			payload: {'type' -> 'token_count'.
					'info'
						-> {'total_token_usage'
									-> {'input_tokens' -> 12000.
											'cached_input_tokens' -> 8000.
											'output_tokens' -> 300.
											'total_tokens' -> 12300} asOrderedDictionary.
								'last_token_usage'
									-> {'input_tokens' -> 6000.
											'cached_input_tokens' -> 5000.
											'output_tokens' -> 200.
											'total_tokens' -> 6200} asOrderedDictionary.
								'model_context_window' -> 272000} asOrderedDictionary}}
]

{ #category : 'examples' }
GtLWorkbenchCodexSessionExamples >> sessionFiledUnderTheDayAfterIsFound [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 a Codex session started in the hour before the workbench image''s midnight by a Codex whose zone is ahead, filed under the next day, is found at once: the day folders looked at go from the day before the launch to the day after now'>
	| aHome aLaunch anId aSession |
	aHome := GtLCodexHome on: FileSystem memory root / '.codex'.
	aLaunch := GtLFakeClock start + 13.5 hours.
	anId := '0000dddd-0000-4000-8000-0000000000dd'.
	self
		write: {self
					sessionMetaOf: anId
					in: '/work/late'
					at: (aLaunch - GtLFakeClock start) asSeconds + 5}
		to: aHome directory / 'sessions' / '2026' / '12' / '03'
				/ ('rollout-2026-12-03T00-30-05-' , anId , '.jsonl').
	aSession := aHome
			sessionStartedIn: '/work/late' asFileReference
			since: aLaunch
			until: aLaunch + 10 seconds
			excluding: [ :each | false ].
	self assert: aSession notNil.
	self assert: aSession sessionId equals: anId.
	^ aSession
]

{ #category : 'fixtures' }
GtLWorkbenchCodexSessionExamples >> sessionMetaOf: anId in: aFolderPath at: aSecond [
	^ self
		record: 'session_meta'
		at: aSecond
		payload: {'id' -> anId.
				'session_id' -> anId.
				'cwd' -> aFolderPath.
				'timestamp' -> (GtLFakeClock utcStampAt: aSecond).
				'cli_version' -> '0.177.3'.
				'originator' -> 'codex_cli_rs'.
				'source' -> 'cli'.
				'model_provider' -> 'openai'}
]

{ #category : 'examples' }
GtLWorkbenchCodexSessionExamples >> spotterSearchesTheCodexConversations [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 agent-workbench/request-11.1 the conversations a Codex request can continue are those of the Codex home of its sign-in type, read through gt4llm''s GtLCodexSessionStore: the latest first by update time, then by id; the Spotter searches them by title, by id and by recorded folder (''deleted'' finds those whose folder is gone), finds a pasted id written since the read by the name of its rollout, and an id no rollout has finds nothing'>
	| aRequest theConversations aSearch aLater |
	aRequest := self codexRequestWithConversations.
	theConversations := aRequest continuableConversations.
	self
		assert: theConversations codexHome
		equals: aRequest workbench agentHome / '.codex'.
	theConversations read.
	self assert: theConversations readProblems isEmpty.
	self
		assert: (theConversations conversations collect: [ :each | each title ]) asArray
		equals: #('Write the docs' 'Review the tests' 'Fix the parser').
	aSearch := GtLWorkbenchContinueConversationExamples new.
	self
		assert: (((aSearch spotterSearchOf: theConversations for: '')
				at: 'Conversations by title') collect: [ :each | each copyUpTo: $  ])
				asArray
		equals: #('Write' 'Review' 'Fix').
	self
		assert: ((aSearch spotterSearchOf: theConversations for: 'TESTS')
				at: 'Conversations by title') size
		equals: 1.
	self
		assert: ((aSearch spotterSearchOf: theConversations for: 'bbbb2222')
				at: 'Conversations by id') size
		equals: 1.
	self
		assert: (((aSearch spotterSearchOf: theConversations for: 'deleted')
				at: 'Conversations by recorded folder')
				collect: [ :each | each copyUpTo: $  ]) asArray
		equals: #('/work/docs').
	aLater := 'dddd4444-0000-4000-8000-000000000004'.
	self
		write: {self
					sessionMetaOf: aLater
					in: '/work/later'
					at: 40}
		to: theConversations codexHome / 'sessions' / '2026' / '12' / '01'
				/ ('rollout-2026-12-01T10-00-40-' , aLater , '.jsonl').
	self
		assert: (((aSearch spotterSearchOf: theConversations for: aLater)
				at: 'Conversation with this id') collect: [ :each | each copyUpTo: $  ])
				asArray
		equals: #('Continue').
	self
		assert: (aSearch
				spotterSearchOf: theConversations
				for: 'eeee5555-0000-4000-8000-000000000005') isEmpty.
	^ theConversations
]

{ #category : 'examples' }
GtLWorkbenchCodexSessionExamples >> stateFollowsTheRolloutWithoutHooks [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 without hook records the state of a Codex run follows its rollout: a task started and not completed is working, a completed one waits for you (a few seconds late, at the next probe), the process gone is ended; the context used comes from the rollout''s token count and window'>
	| aWorkSession aMonitor aRollout |
	aWorkSession := self idComesFromTheRolloutWithoutHooks.
	aMonitor := aWorkSession workbench monitor.
	aRollout := aWorkSession agent currentConversation transcriptFile.
	aMonitor
		tick;
		probeAll.
	self assert: aWorkSession activity isWorking.
	self assert: aWorkSession status agentState equals: #working.
	self assert: aWorkSession statusBadge key equals: #working.
	self write: self completedTurn to: aRollout.
	aMonitor
		tick;
		probeAll.
	self assert: aWorkSession activity isWorking not.
	self assert: aWorkSession status agentState equals: #waitingForYou.
	self assert: aWorkSession statusBadge key equals: #readyForInput.
	self assert: aWorkSession agent contextUsage labelText equals: '2%'.
	self assert: aWorkSession agent contextUsage isEstimate not.
	self
		assert: aWorkSession lastAnswer text
		equals: 'There is AGENTS.md; 3 + 4 is 7.'.
	aWorkSession system host processes
		crash: aWorkSession agent currentRun identity.
	aMonitor
		tick;
		probeAll.
	self assert: aWorkSession status agentState equals: #ended.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchCodexSessionExamples >> summaryLastAnswerIsTheAnswerTheWorkSessionShows [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-13.2 completion signal: the summary''s lastAnswer is the answer the work session shows, also for a Codex run without hooks whose answer is only in its rollout'>
	| aWorkSession aMonitor |
	aWorkSession := self idComesFromTheRolloutWithoutHooks.
	aMonitor := aWorkSession workbench monitor.
	aMonitor
		tick;
		probeAll.
	self assert: (GtLWorkSessionSummary of: aWorkSession) lastAnswer isNil.
	self
		write: self completedTurn
		to: aWorkSession agent currentConversation transcriptFile.
	aMonitor
		tick;
		probeAll.
	self
		assert: aWorkSession lastAnswer text
		equals: 'There is AGENTS.md; 3 + 4 is 7.'.
	self
		assert: (GtLWorkSessionSummary of: aWorkSession) lastAnswer
		equals: 'There is AGENTS.md; 3 + 4 is 7.'.
	^ aWorkSession
]

{ #category : 'fixtures' }
GtLWorkbenchCodexSessionExamples >> turnAfterInjectedInstructionsIn: aFolderPath withItems: aBoolean [
	"As a live rollout of Codex 0.177 begins (checked live): the session, the instructions Codex injects as a user message of two parts, then the real prompt as a response item and, when aBoolean, as a UserMessage item; then the answer."

	| aPrompt theRecords |
	aPrompt := 'Reply with the word READY'.
	theRecords := OrderedCollection new.
	theRecords
		add: (self
				sessionMetaOf: self conversationId
				in: aFolderPath
				at: 5);
		add: (self
				record: 'response_item'
				at: 5
				payload: {'type' -> 'message'.
						'role' -> 'user'.
						'content'
							-> {{'type' -> 'input_text'.
										'text'
											-> ('# AGENTS.md instructions for ' , aFolderPath , String lf , String lf
													, '<INSTRUCTIONS>' , String lf , 'Work in the GT image.'
													, String lf , '</INSTRUCTIONS>')} asOrderedDictionary.
									{'type' -> 'input_text'.
										'text'
											-> ('<environment_context>' , String lf , '  <cwd>' , aFolderPath , '</cwd>'
													, String lf , '</environment_context>')} asOrderedDictionary}});
		add: (self
				record: 'event_msg'
				at: 6
				payload: {'type' -> 'task_started'.
						'turn_id' -> 't1'});
		add: (self
				record: 'response_item'
				at: 6
				payload: {'type' -> 'message'.
						'role' -> 'user'.
						'content'
							-> {{'type' -> 'input_text'.
										'text' -> aPrompt} asOrderedDictionary}}).
	aBoolean
		ifTrue: [ theRecords
				add: (self
						record: 'event_msg'
						at: 6
						payload: {'type' -> 'item_completed'.
								'turn_id' -> 't1'.
								'item'
									-> {'type' -> 'UserMessage'.
											'id' -> 'u1'.
											'content'
												-> {{'type' -> 'text'.
															'text' -> aPrompt} asOrderedDictionary}} asOrderedDictionary}) ].
	theRecords
		add: (self
				record: 'event_msg'
				at: 8
				payload: {'type' -> 'task_complete'.
						'turn_id' -> 't1'.
						'last_agent_message' -> 'READY'}).
	^ theRecords asArray
]

{ #category : 'examples' }
GtLWorkbenchCodexSessionExamples >> twoRunsInOneFolderNeverTakeEachOthersId [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 two Codex runs in one shared agent folder, without hook records, never swap their ids: each takes the oldest rollout of the folder that started since its own launch, so a run that is scanned late does not take the session of a run launched after it'>
	| aWorkSession aFolder aLaterId aLaterRollout |
	aWorkSession := GtLWorkbenchCodexExamples new codexWorkSession.
	aFolder := aWorkSession agentFolder directory fullName.
	aLaterId := '0000cccc-0000-4000-8000-0000000000cc'.
	aLaterRollout := self
			rolloutIn: aWorkSession
			startingAt: 25
			id: aLaterId.
	self
		write: {self
					sessionMetaOf: aLaterId
					in: aFolder
					at: 25}
		to: aLaterRollout.
	self
		write: (self runningTurnIn: aFolder)
		to: (self rolloutIn: aWorkSession startingAt: 5).
	aWorkSession workbench monitor tick.
	self
		assert: aWorkSession agent currentConversation conversationId
		equals: self conversationId.
	self
		assert: ((GtLCodexHome on: (aWorkSession spec agentKind codexHomeIn: aWorkSession))
				sessionStartedIn: aWorkSession agentFolder directory
				since: aWorkSession agent currentRun startedAt + 20 seconds
				until: aWorkSession now
				excluding: [ :anId | aWorkSession hasConversationWithId: anId ]) sessionId
		equals: aLaterId.
	^ aWorkSession
]

{ #category : 'fixtures' }
GtLWorkbenchCodexSessionExamples >> write: theRecords to: aFile [
	"A rollout or an index as Codex writes them: one JSON object per line."

	aFile parent ensureCreateDirectory.
	aFile
		writeStreamDo: [ :aStream | 
			aStream setToEnd.
			theRecords
				do: [ :each | 
					aStream
						nextPutAll: (STONJSON toString: each);
						lf ] ]
]

{ #category : 'fixtures' }
GtLWorkbenchCodexSessionExamples >> writeConversationsInto: aCodexHome [
	"Rollouts with their session_meta, and session_index.jsonl with their titles; the folder /work/docs is gone, the others exist."

	self homeConversations
		doWithIndex: [ :each :anIndex | 
			self
				write: {self
							sessionMetaOf: each key
							in: each value third
							at: anIndex}
				to: aCodexHome / 'sessions' / '2026' / '11' / '30'
						/ ('rollout-2026-11-30T10-00-0' , anIndex printString , '-' , each key , '.jsonl').
			self
				write: {OrderedDictionary new
							at: 'id' put: each key;
							at: 'thread_name' put: each value first;
							at: 'updated_at' put: each value second;
							yourself}
				to: aCodexHome / 'session_index.jsonl' ].
	(aCodexHome fileSystem / 'work' / 'parser') ensureCreateDirectory.
	(aCodexHome fileSystem / 'work' / 'tests') ensureCreateDirectory.
	^ aCodexHome
]
