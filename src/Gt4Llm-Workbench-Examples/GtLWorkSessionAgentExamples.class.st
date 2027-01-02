"
I test the agent part of a work session ({{gtClass:GtLWorkSessionAgent}}): its conversations, runs and launches.

They also cover what the workbench knows of the agent's environment, MCP servers and transcript:
- the agent object holds the conversations and runs, is rebuilt from the descriptor when a workbench image scans the folder, and its state, title and last answer survive a restart of the workbench image
- launches: a pending run and its outcome (a cancelled launch names its step), a continuation in the current conversation, a Terminal run without a prompt that waits for one, the resume line a user types outside ({{gtMethod:GtLAgentKind>>#resumeLineFor:in:}})
- MCP servers: the services a run gets ({{gtMethod:GtLAgentLaunch>>#mcpServiceNamesIn:}}), secrets kept as variable references, the agent's own servers shown blocked or kept, and the calls of an outside server flagged in the Chat
- the environment: the Environment view says where each variable comes from ({{gtClass:GtLResolvedEnvironmentVariable}}), names a setup removes are not inherited, and the environment files ({{gtClass:GtLAgentEnvironmentFile}}) live in a private folder per root and are deleted after a launch
- Claude Code: its session id made before the launch, the defaults of its settings and the context window of each model alias, trust and transcripts in the chosen Claude folder
- hook records and transcripts: a record is applied once also when a subscriber fails, a compact during a turn and turns read back without their end time

They run on the memory workbench of {{gtClass:GtLWorkbenchExamples}} with its fake processes: no agent runs.

{{gtExample:GtLWorkSessionAgentExamples>>#agentHoldsTheConversationsAndRuns|codeExpanded=false|previewExpanded=true|previewHeight=250}}

{{gtExample:GtLWorkSessionAgentExamples>>#environmentViewSaysWhereEachVariableComesFrom|codeExpanded=false|previewExpanded=true|previewShow=#gtEnvironmentFor:|previewHeight=300}}
"
Class {
	#name : 'GtLWorkSessionAgentExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Agent',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Agent'
}

{ #category : 'examples' }
GtLWorkSessionAgentExamples >> aCallOfAnOutsideServerIsFlaggedInTheChatAndTheMcpServersView [
	"Strict delivery (DEC-20): the chat's tool call carries a flag (GtLWorkSessionChatRun>>#extrasOfToolCall:), and the MCP servers view counts the calls of each server of the agent's own configuration that was not turned off. Computing the view reads no transcript, in the UI process or elsewhere: it counts the calls of the chat the monitor grew with its reads, so the transcript's last read stays as it was."

	<gtExample>
	<return: #GtLSessionChatToolCallExtra>
	| anOutside aWorkSession aFlag anOwn aView theRows aTranscript aReadAt |
	aWorkSession := self toolCallOfAnOutsideServerIsFlagged.
	anOutside := aWorkSession toolCallsOfOutsideServers first.
	aFlag := aWorkSession chatRun outsideServerFlagOf: anOutside.
	self assert: aFlag label equals: 'outside server docs'.
	self assert: aFlag isButton not.
	self
		assert: ((aWorkSession chatRun extrasOfToolCall: anOutside) includes: aFlag) not.
	self
		assert: ((aWorkSession chatRun extrasOfToolCall: anOutside)
				anySatisfy: [ :each | (each isKindOf: GtLSessionChatToolCallExtra) and: [ each label = aFlag label ] ]).
	anOwn := GtLAgentOwnMcpServers
			servers: {GtLAgentOwnMcpServer
						name: 'docs'
						transport: 'stdio'
						where: 'docs-server'
						enabled: true
						source: 'the user''s configuration'}
			readBy: 'an example'
			note: nil.
	aWorkSession agent currentRun mcpServers ownServers: anOwn.
	aTranscript := aWorkSession agent currentConversation transcript.
	aReadAt := aTranscript lastReadAt.
	aView := aWorkSession gtMcpServersFor: GtPhlowEmptyView new.
	theRows := aView itemsProviderComputation value.
	self assert: aTranscript lastReadAt equals: aReadAt.
	self
		assert: ((theRows detect: [ :each | each key isKindOf: GtLAgentOwnMcpServer ]) value
				endsWith: ' · called 1 time').
	^ aFlag
]

{ #category : 'examples' }
GtLWorkSessionAgentExamples >> aCancelledLaunchHasACancelledOutcomeWithItsStep [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-6.5 a run keeps a typed outcome, its kind, reason and the step it happened at; the descriptor keeps it in three keys'>
	| anOperation aRun aDictionary aReadBack |
	anOperation := GtLWorkbenchLaunchEndExamples new
			cancelledLaunchWith: GtLTerminalRunMode new.
	aRun := anOperation workSession agent latestRun.
	self assert: aRun outcome isCancelled.
	self assert: aRun outcome step notNil.
	self assert: aRun outcome step equals: anOperation endStep label.
	self assert: aRun isPending not.
	self assert: aRun hasFailed.
	aDictionary := aRun asDictionary.
	self assert: (aDictionary at: 'outcome') equals: #cancelled.
	self assert: (aDictionary at: 'failedStep') equals: aRun outcome step.
	aReadBack := GtLAgentRun fromDictionary: aDictionary.
	self assert: aReadBack outcome printString equals: aRun outcome printString.
	^ aRun
]

{ #category : 'examples' }
GtLWorkSessionAgentExamples >> aContinuationAddsARunToTheCurrentConversation [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-6.5 the launch core of the agent object prepares a pending run in the current conversation and records the outcome the run mode reports'>
	| aWorkSession anAgent aConversation anOperation |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	anAgent := aWorkSession agent.
	aConversation := anAgent currentConversation.
	self assert: aWorkSession stopAgent isDone.
	self assert: anAgent isRunAlive not.
	anOperation := aWorkSession
			launch: (GtLAgentLaunch continueConversationWith: 'Go on').
	self assert: anOperation isDone description: [ anOperation summary ].
	self assert: anAgent currentConversation == aConversation.
	self assert: aConversation runs size equals: 2.
	self assert: anAgent currentRun prompt equals: 'Go on'.
	self assert: anAgent currentRun outcome kind equals: #started.
	self assert: anAgent latestRun == anAgent currentRun.
	^ anAgent
]

{ #category : 'examples' }
GtLWorkSessionAgentExamples >> aRunGetsTheChosenImageServerAndTheOtherEnabledServers [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.12 a run gets one server of the agent image, the chosen one as before, and every other server the session has: the --mcp-config of each run names them all, and the run keeps their names'>
	| aRequest anOperation aWorkSession aConfiguration anOtherOperation aSecondServer |
	aRequest := GtLWorkbenchExamples new request.
	aRequest addMcpService.
	self
		assert: (aRequest
				addMcpServerConfiguration: (GtLHttpMcpServer new
						name: 'docs';
						url: 'https://docs.example.com/mcp';
						yourself)) lastRefusal isNil.
	anOperation := aRequest workbench create: aRequest.
	self assert: anOperation isDone description: [ anOperation summary ].
	aWorkSession := anOperation workSession.
	self
		assert: aWorkSession agent currentRun mcpServers serviceNames asArray
		equals: #('mcp' 'docs').
	aConfiguration := (STONJSON
			fromString: (aWorkSession mcpConfigurationFileOf: aWorkSession agent currentRun) contents)
			at: 'mcpServers'.
	self
		assert: aConfiguration keys asSortedCollection asArray
		equals: #('docs' 'gtoolkit').
	self
		assert: ((aConfiguration at: 'docs') at: 'url')
		equals: 'https://docs.example.com/mcp'.
	self assert: aWorkSession stopAgent isDone.
	anOtherOperation := aWorkSession
			launch: ((GtLAgentLaunch newConversationWith: 'Next task') onMcpServiceNamed: 'mcp-2').
	self assert: anOtherOperation isDone description: [ anOtherOperation summary ].
	self
		assert: aWorkSession agent currentRun mcpServers serviceNames asArray
		equals: #('mcp-2' 'docs').
	aConfiguration := (STONJSON
			fromString: (aWorkSession mcpConfigurationFileOf: aWorkSession agent currentRun) contents)
			at: 'mcpServers'.
	aSecondServer := aWorkSession mcpServerNamed: 'mcp-2'.
	self
		assert: aConfiguration keys asSortedCollection asArray
		equals: {'docs'.
				aSecondServer serverNameIn: aWorkSession}.
	self
		assert: ((aConfiguration at: (aSecondServer serverNameIn: aWorkSession)) at: 'url')
		equals: (aWorkSession mcpServiceNamed: 'mcp-2') url.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkSessionAgentExamples >> aRunReadBackAfterACompactDuringItsTurnStillWorks [
	"Claude Code starts the conversation again after it compacts it, also during a turn (SessionStart, source compact). A workbench image that reads the run back keeps only its latest event, that start: the agent still works on the prompt, it does not wait for you, as it does when it came back to its conversation (goingBackToAnEarlierConversationContinuesIt)."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.19 a run read back from session.json whose latest event is a start waits for a prompt only when the agent came back to its conversation after it was in another (a /resume back); a start during a turn, such as a compact, leaves it working'>
	| aWorkSession aConversation aSecondWorkbenchImage aReadBack |
	aWorkSession := GtLWorkSessionViewsExamples new workSessionWithThreeTurns.
	aConversation := aWorkSession agent currentConversation.
	aWorkSession system clock advance: 2 seconds.
	GtLWorkbenchExamples new
		writeHookRecord: 'stop'
		of: aWorkSession
		data: Dictionary new.
	aWorkSession workbench monitor tick.
	self assert: aWorkSession status agentState equals: #waitingForYou.
	aWorkSession system clock advance: 2 seconds.
	GtLWorkbenchExamples new
		writeHookRecord: 'userpromptsubmit'
		of: aWorkSession
		data: (Dictionary new
				at: 'session_id' put: aConversation conversationId;
				at: 'prompt' put: 'Question 4';
				yourself).
	aWorkSession system clock advance: 2 seconds.
	GtLWorkbenchExamples new
		writeHookRecord: 'sessionstart'
		of: aWorkSession
		data: (Dictionary new
				at: 'session_id' put: aConversation conversationId;
				at: 'transcript_path' put: aConversation transcriptFile fullName;
				at: 'source' put: 'compact';
				yourself).
	aWorkSession workbench monitor tick.
	self assert: aWorkSession agent currentRun latestEvent kind equals: #started.
	self assert: aWorkSession status agentState equals: #working.
	aSecondWorkbenchImage := GtLWorkbenchExamples new
			secondWorkbenchImageOn: aWorkSession workbench.
	aSecondWorkbenchImage catalog scan.
	aReadBack := aSecondWorkbenchImage workSessions
			detect: [ :each | each name = aWorkSession name ].
	aSecondWorkbenchImage monitor tick.
	self assert: aReadBack agent currentRun events isEmpty.
	self assert: aReadBack status agentState equals: #working.
	^ aReadBack
]

{ #category : 'examples' }
GtLWorkSessionAgentExamples >> aStartedLaunchSaysStartedOnce [
	"A launch outcome that started its agent says it once: its message is the process, pid N (started T), and the outcome reads started: pid N (started T)."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.15 the words of the views, menus and composer are said once and plainly'>
	| aWorkSession anOutcome |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	anOutcome := aWorkSession agent latestRun outcome.
	self assert: anOutcome isStarted.
	self
		assert: anOutcome message
		equals: 'pid ' , anOutcome identity pid printString , ' (started '
				, anOutcome identity startTime , ')'.
	self assert: anOutcome printString equals: 'started: ' , anOutcome message.
	^ anOutcome
]

{ #category : 'examples - secrets' }
GtLWorkSessionAgentExamples >> activationDeletesTheEnvironmentFilesOfEndedRuns [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-7 the next start of the workbench image deletes the agent environment files of its runs that ended; a file of another workbench in the shared private directory stays'>
	| aRequest aWorkbench aWorkSession aRun thePrivate anEnvironmentFile aForeign aStop aNext |
	aRequest := GtLWorkbenchExamples new request.
	aWorkbench := aRequest workbench.
	aWorkSession := (aWorkbench create: aRequest) workSession.
	aRun := aWorkSession agent latestRun.
	thePrivate := aWorkSession workbench privateDirectory.
	anEnvironmentFile := thePrivate
			/ (aWorkSession name , '-' , aRun launchId , '.env').
	self assert: anEnvironmentFile exists.
	aForeign := thePrivate / 'another-workbench-0001-run001.env'.
	aForeign writeStreamDo: [ :aStream | aStream nextPutAll: 'A=1' ].
	aStop := aWorkSession submitOperation: #stopAgent.
	self assert: aStop isDone description: [ aStop summary ].
	self assert: aRun hasEnded.
	aWorkbench lease release.
	aNext := GtLWorkbench root: aWorkbench layout root system: aWorkbench system.
	[ aNext activate ] ensure: [ aNext monitor stop ].
	self assert: anEnvironmentFile exists not.
	self assert: aForeign exists.
	^ aNext
]

{ #category : 'examples - secrets' }
GtLWorkSessionAgentExamples >> activationRemovesItsEmptyPrivateDirectory [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-7 the next start of the workbench image removes its private directory once the environment files of its ended runs are deleted and nothing else is left in it'>
	| aRequest aWorkbench aWorkSession thePrivate aStop aNext |
	aRequest := GtLWorkbenchExamples new request.
	aWorkbench := aRequest workbench.
	aWorkSession := (aWorkbench create: aRequest) workSession.
	thePrivate := aWorkSession workbench privateDirectory.
	self assert: thePrivate exists.
	aStop := aWorkSession submitOperation: #stopAgent.
	self assert: aStop isDone description: [ aStop summary ].
	aWorkbench lease release.
	aNext := GtLWorkbench root: aWorkbench layout root system: aWorkbench system.
	[ aNext activate ] ensure: [ aNext monitor stop ].
	self assert: thePrivate exists not.
	self assert: aNext system privateDirectory exists.
	^ aNext
]

{ #category : 'examples - secrets' }
GtLWorkSessionAgentExamples >> agentEnvironmentFileIsGoneAfterACancelledLaunch [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-7 the agent environment file lives only between Prepare launch and the wrapper''s first lines; a launch cancelled before the wrapper runs deletes it'>
	| theLeft |
	theLeft := #('Prepare launch' 'Trust agent folder')
			collect: [ :aLabel | 
				| aRequest anOperation aWorkSession thePrivate |
				aRequest := GtLWorkbenchExamples new request.
				anOperation := aRequest preview.
				aWorkSession := anOperation workSession.
				aWorkSession announcer
					when: GtLWorkSessionChanged
					do: [ :anEvent | 
						(anOperation currentStep notNil and: [ anOperation currentStep label = aLabel ])
							ifTrue: [ anOperation cancel ] ]
					for: self.
				aRequest workbench create: aRequest previewed: anOperation.
				self assert: anOperation isCancelled description: [ anOperation summary ].
				thePrivate := aWorkSession workbench privateDirectory.
				aLabel
					-> (thePrivate exists
							ifTrue: [ ((thePrivate files select: [ :each | each extension = 'env' ])
									collect: [ :each | each basename ]) asArray ]
							ifFalse: [ #() ]) ].
	self
		assert: theLeft
		equals: {'Prepare launch' -> #().
				'Trust agent folder' -> #()}.
	^ theLeft
]

{ #category : 'examples - secrets' }
GtLWorkSessionAgentExamples >> agentEnvironmentFilesLiveInAPrivateDirectoryPerWorkbenchRoot [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-7.6 agent-workbench/rule-13 the agent environment file of a launch is in a private directory of its workbench root, not in the directory all workbenches of the user share; another workbench on another root, with the same environment, has its own and its activation leaves the file alone'>
	| aWorkSession aWorkbench theShared theFiles anOther |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkbench := aWorkSession workbench.
	theShared := aWorkbench system privateDirectory.
	self
		assert: (theShared files select: [ :each | each extension = 'env' ]) isEmpty.
	theFiles := aWorkbench privateDirectory files
			select: [ :each | each basename beginsWith: aWorkSession name ].
	self assert: theFiles size equals: 1.
	self assert: theFiles first parent parent equals: theShared.
	aWorkbench lease release.
	anOther := GtLWorkbench
			root: (aWorkbench layout root parent / 'other-workbench') ensureCreateDirectory
			system: (aWorkbench system copy
					vmSessionId: 'vm-other';
					yourself).
	self assert: anOther privateDirectory ~= aWorkbench privateDirectory.
	[ anOther activate ] ensure: [ anOther monitor stop ].
	self assert: theFiles first exists.
	^ anOther
]

{ #category : 'examples' }
GtLWorkSessionAgentExamples >> agentHoldsTheConversationsAndRuns [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.6 the agent part of a work session is its own object; the work session answers its conversations, current run and resume line from it, counts read as English: one conversation, one run'>
	| aWorkSession anAgent |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	anAgent := aWorkSession agent.
	self assert: anAgent class equals: GtLWorkSessionAgent.
	self assert: anAgent conversations size equals: 1.
	self assert: anAgent currentRun == aWorkSession agent currentRun.
	self assert: anAgent currentRun outcome kind equals: #started.
	self assert: anAgent isRunAlive.
	self assert: anAgent resumeLine equals: aWorkSession agent resumeLine.
	self assert: anAgent conversationsText equals: '1 conversation, 1 run'.
	^ anAgent
]

{ #category : 'examples' }
GtLWorkSessionAgentExamples >> agentIsRebuiltFromTheDescriptor [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-11.1 a workbench image that scans the folder rebuilds the agent object from the descriptor: the same conversations and runs'>
	| aWorkSession aSecond aScanned |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aSecond := GtLWorkbench
			root: aWorkSession workbench layout root
			system: aWorkSession workbench system.
	aSecond refresh.
	aScanned := aSecond workSessionNamed: aWorkSession name.
	self assert: aScanned agent ~~ aWorkSession agent.
	self
		assert: (aScanned agent conversations collect: [ :each | each conversationId ]) asArray
		equals: (aWorkSession agent conversations collect: [ :each | each conversationId ])
				asArray.
	self
		assert: aScanned agent currentRun launchId
		equals: aWorkSession agent currentRun launchId.
	^ aScanned agent
]

{ #category : 'examples - title' }
GtLWorkSessionAgentExamples >> agentRenameWinsWhenTheUserGaveNoTitle [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-8.3 agent-workbench/request-9.14 title precedence: launched without a title (Workbench tool), the row shows the first promptText, then the agent''s rename; the prompt is never persisted as the title, and the folder is named session-<stamp>, never after the prompt or the rename'>
	| anExamples aWorkbench aWorkSession aTranscript |
	anExamples := GtLWorkbenchExamples new.
	aWorkbench := anExamples memoryWorkbench.
	GtLWorkbenchMcpToolsExamples new
		call: (GtLLaunchWorkSessionTool new workbench: aWorkbench)
		with: (Dictionary new
				at: 'prompt' put: 'Find why the parser test is flaky';
				at: 'profileName' put: 'Fake installation + Claude';
				yourself).
	aWorkSession := aWorkbench workSessions first.
	self assert: aWorkSession userTitle isNil.
	self assert: aWorkSession descriptorFile descriptor title isNil.
	self assert: aWorkSession title equals: 'Find why the parser test is flaky'.
	self assert: (aWorkSession name beginsWith: 'session-').
	aTranscript := aWorkSession agentHome / 'transcript.jsonl'.
	aTranscript
		writeStreamDo: [ :aStream | 
			aStream
				nextPutAll: '{"type":"user","timestamp":"' , (GtLFakeClock utcStampAt: 0)
						, '","message":{"role":"user","content":"Find why the parser test is flaky"}}';
				lf;
				nextPutAll: '{"type":"custom-title","customTitle":"Flaky parser"}';
				lf ].
	anExamples
		writeHookRecord: 'sessionstart'
		of: aWorkSession
		data: (Dictionary new
				at: 'session_id' put: aWorkSession agent currentConversation conversationId;
				at: 'transcript_path' put: aTranscript fullName;
				yourself).
	aWorkbench monitor tick.
	self assert: aWorkSession title equals: 'Flaky parser'.
	self assert: aWorkSession userTitle isNil.
	self assert: (aWorkSession name beginsWith: 'session-').
	self
		assert: aWorkSession agentFolder directory basename
		equals: aWorkSession name.
	^ aWorkSession
]

{ #category : 'examples - persistence' }
GtLWorkSessionAgentExamples >> agentStateAndLastAnswerSurviveAWorkbenchImageRestart [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-13 persist before forgetting: the latest agent event, the turn state and the last shownAnswerText survive a workbench image restart; the image is taken over as Running'>
	| anExamples aWorkSession aSecond aScanned |
	anExamples := GtLWorkbenchExamples new.
	aWorkSession := anExamples createdWorkSession.
	anExamples
		writeHookRecord: 'stop'
		of: aWorkSession
		data: (Dictionary new
				at: 'last_assistant_message' put: 'READY';
				yourself).
	aWorkSession workbench monitor tick.
	self assert: aWorkSession status agentState equals: #waitingForYou.
	self assert: aWorkSession agent currentRun eventAnswer equals: 'READY'.
	aSecond := GtLWorkbench
			root: aWorkSession workbench layout root
			system: aWorkSession system.
	aSecond refresh.
	aScanned := aSecond workSessionNamed: aWorkSession name.
	self assert: aScanned status state equals: GtLWorkSessionState running.
	self assert: aScanned status agentState equals: #waitingForYou.
	self assert: aScanned agent currentRun eventAnswer equals: 'READY'.
	self assert: aScanned agent currentRun latestEvent isTurnEnd.
	self assert: aScanned agent currentRun startedBy notNil.
	^ aScanned
]

{ #category : 'examples' }
GtLWorkSessionAgentExamples >> agentTitleIsNotWrittenIntoABusyWorkSession [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-3 agent-workbench/client-8.3 the monitor never writes session.json of a busy work session; an agent title that changed meanwhile is written once the operation ended'>
	| anExamples aWorkSession aTranscript aStepped aScheduler aMonitor titleOnDisk |
	anExamples := GtLWorkbenchExamples new.
	aWorkSession := anExamples createdWorkSession.
	aMonitor := aWorkSession workbench monitor.
	titleOnDisk := [ ((GtLWorkSessionDescriptor
			readFromDirectory: aWorkSession directory) conversations last at: 'activity')
			at: 'title'
			ifAbsent: [ nil ] ].
	aTranscript := aWorkSession agentHome / 'transcript.jsonl'.
	aTranscript
		writeStreamDo: [ :aStream | 
			aStream
				nextPutAll: '{"type":"custom-title","customTitle":"Flaky parser"}';
				lf ].
	anExamples
		writeHookRecord: 'sessionstart'
		of: aWorkSession
		data: (Dictionary new
				at: 'session_id' put: aWorkSession agent currentConversation conversationId;
				at: 'transcript_path' put: aTranscript fullName;
				yourself).
	aMonitor tick.
	self assert: titleOnDisk value equals: 'Flaky parser'.
	aStepped := GtLSteppedScheduler new.
	aScheduler := aWorkSession system scheduler.
	aWorkSession system scheduler: aStepped.
	[ aWorkSession stopAgent ]
		ensure: [ aWorkSession system scheduler: aScheduler ].
	self assert: aWorkSession isBusy.
	aTranscript
		writeStreamDo: [ :aStream | 
			aStream
				setToEnd;
				nextPutAll: '{"type":"custom-title","customTitle":"Flaky lexer"}';
				lf ].
	aMonitor tick.
	self assert: aWorkSession agent currentConversation title equals: 'Flaky lexer'.
	self assert: titleOnDisk value equals: 'Flaky parser'.
	aStepped runNext.
	self assert: aWorkSession isBusy not.
	aMonitor tick.
	self assert: titleOnDisk value equals: 'Flaky lexer'.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkSessionAgentExamples >> agentTitleSurvivesAWorkbenchImageRestart [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-13 persist before forgetting (activity snapshot): the agent''s title is written to session.json when it changes; a restarted workbench image shows it before it read the transcript again'>
	| anExamples aWorkSession aTranscript aSecond aScanned |
	anExamples := GtLWorkbenchExamples new.
	aWorkSession := anExamples createdWorkSession.
	aTranscript := aWorkSession agentHome / 'transcript.jsonl'.
	aTranscript
		writeStreamDo: [ :aStream | 
			aStream
				nextPutAll: '{"type":"custom-title","customTitle":"Flaky parser"}';
				lf ].
	anExamples
		writeHookRecord: 'sessionstart'
		of: aWorkSession
		data: (Dictionary new
				at: 'session_id' put: aWorkSession agent currentConversation conversationId;
				at: 'transcript_path' put: aTranscript fullName;
				yourself).
	aWorkSession workbench monitor tick.
	self
		assert: aWorkSession agent currentConversation title
		equals: 'Flaky parser'.
	self
		assert: ((aWorkSession descriptorFile descriptor conversations last at: 'activity')
				at: 'title')
		equals: 'Flaky parser'.
	aSecond := GtLWorkbench
			root: aWorkSession workbench layout root
			system: aWorkSession system.
	aSecond catalog scan.
	aScanned := aSecond workSessionNamed: aWorkSession name.
	self assert: aScanned agent currentConversation transcriptReader isNil.
	self assert: aScanned agent currentConversation title equals: 'Flaky parser'.
	aSecond monitor tick.
	self assert: aScanned agent currentConversation transcript isCaughtUp.
	self assert: aScanned agent currentConversation title equals: 'Flaky parser'.
	^ aScanned
]

{ #category : 'examples' }
GtLWorkSessionAgentExamples >> anImageServerAddedAtRuntimeIsAServerOfTheAgent [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.12 image servers are never stored apart from the services: an MCP service the image starts later (Start MCP server) or a lifecycle hook adds is a server of the agent at once, with its launch choice'>
	| aWorkSession aServer |
	aWorkSession := GtLWorkbenchExamples new startedSecondMcpServer.
	self assert: aWorkSession stopAgent isDone.
	aServer := aWorkSession mcpServerNamed: 'mcp-2'.
	self assert: aServer isServedByTheAgentImage.
	self assert: (aServer serverNameIn: aWorkSession) equals: 'gtoolkit'.
	self
		assert: ((aServer claudeEntryIn: aWorkSession) at: 'url')
		equals: 'http://127.0.0.1:8302/'.
	self
		assert: ((aWorkSession agentLaunchChoices select: [ :each | each runModeChoice isNil ])
				collect: [ :each | each mcpServiceName ]) asArray
		equals: #('mcp' 'mcp-2' nil).
	aWorkSession
		ensureService: (GtLServiceSpec mcp
				name: 'hooked';
				port: 8340;
				yourself).
	self
		assert: (aWorkSession mcpServers collect: [ :each | each key ]) asArray
		equals: #('mcp' 'mcp-2' 'hooked').
	self assert: (aWorkSession mcpServerNamed: 'hooked') isServedByTheAgentImage.
	self
		assert: ((aWorkSession agentLaunchChoices collect: [ :each | each mcpServiceName ])
				includes: 'hooked').
	^ aWorkSession
]

{ #category : 'examples - persistence' }
GtLWorkSessionAgentExamples >> answerOfARunReadBackKeepsItsTime [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.2 a run read back after a workbench image restart keeps when its agent last ended a turn: the answer it reported has the time of its latest event, which the Last answer card shows'>
	| anExamples aWorkSession aStopTime aSecond aScanned anAnswer |
	anExamples := GtLWorkbenchExamples new.
	aWorkSession := anExamples createdWorkSession.
	aWorkSession system clock advance: 10 seconds.
	anExamples
		writeHookRecord: 'stop'
		of: aWorkSession
		data: {'last_assistant_message' -> 'FINAL: DONE'} asDictionary.
	aWorkSession workbench monitor tick.
	aStopTime := aWorkSession agent currentRun latestEvent time.
	aSecond := GtLWorkbench
			root: aWorkSession workbench layout root
			system: aWorkSession system.
	aSecond refresh.
	aScanned := aSecond workSessionNamed: aWorkSession name.
	self assert: aScanned agent currentRun events isEmpty.
	anAnswer := aScanned lastAnswer.
	self assert: anAnswer text equals: 'FINAL: DONE'.
	self assert: anAnswer time equals: aStopTime.
	self assert: aScanned agent currentRun latestTurnEndTime equals: aStopTime.
	self
		assert: (GtLWorkSessionCard lastAnswerCardFor: aScanned) figure
		equals: aStopTime asLocal asTime print24.
	^ aScanned
]

{ #category : 'examples' }
GtLWorkSessionAgentExamples >> chosenClaudeFolderHoldsTheTrustAndTheTranscripts [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.8 agent-workbench/request-14.1 Claude Code with a chosen Claude folder runs with it as CLAUDE_CONFIG_DIR, its absolute path: the trust and the transcripts live in that folder, not in the home, and Delete untrusts there'>
	| aRequest aFolderPath aWorkSession anEnvironment aFolder aTrustFile aDelete |
	aRequest := GtLWorkbenchExamples new request.
	self assert: (aRequest useClaudeSetupChoice: #none) lastRefusal isNil.
	aRequest claudeFolder: '~/.claude-own'.
	aFolderPath := (aRequest workbench agentHome / '.claude-own') fullName.
	self assert: aRequest claudeAgentKind setup claudeFolder equals: aFolderPath.
	aWorkSession := (aRequest workbench create: aRequest) workSession.
	anEnvironment := aWorkSession resolvedAgentEnvironment.
	self assert: (anEnvironment at: 'CLAUDE_CONFIG_DIR') equals: aFolderPath.
	aFolder := aWorkSession workbench layout fileAt: aFolderPath.
	aTrustFile := GtLClaudeTrustFile on: aFolder / '.claude.json'.
	self assert: (aTrustFile isTrusted: aWorkSession agentFolder directory).
	self assert: (aWorkSession agentHome / '.claude.json') exists not.
	self
		assert: (aWorkSession agent currentConversation transcriptFile fullName
				beginsWith: aFolderPath , '/projects/').
	self assert: aWorkSession stopAgent isDone.
	self assert: aWorkSession stopImage isDone.
	aDelete := aWorkSession delete.
	self assert: aDelete isDone description: [ aDelete summary ].
	self assert: (aTrustFile isTrusted: aWorkSession agentFolder directory) not.
	^ aTrustFile
]

{ #category : 'examples' }
GtLWorkSessionAgentExamples >> claudeLoginTokenOfTheWorkbenchImageReachesTheAgent [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.8 the workbench image''s Claude login token reaches a None agent through the environment file, by name in every record, while the other harness variables of the workbench image stay unset'>
	<return: #GtLWorkSession>
	| aWorkbench aRequest aWorkSession aName anEntry aFile aWrapper anUnsetLine |
	aName := GtLNoSettingsClaudeSetup loginTokenVariableName.
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkbench system inheritedEnvironment
		at: aName put: 'example-login-4711';
		at: 'CLAUDE_CODE_SESSION_ID' put: 'example-harness-session'.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	self assert: (aRequest useClaudeSetupChoice: #none) lastRefusal isNil.
	aWorkSession := (aWorkbench create: aRequest) workSession.
	anEntry := aWorkSession agentEnvironmentEntries
			detect: [ :each | each name = aName ].
	self assert: anEntry isPassed.
	self assert: anEntry valueText equals: 'inherited from the workbench image'.
	aFile := aWorkSession spec runMode
			environmentFileOf: aWorkSession agent currentRun
			in: aWorkSession.
	self assert: (aFile contents includesSubstring: 'export ' , aName , '=').
	self assert: (aFile contents includesSubstring: 'CLAUDE_CODE_SESSION_ID') not.
	aWrapper := aWorkSession directory files
			detect: [ :each | each extension = 'sh' ].
	anUnsetLine := aWrapper contents lines
			detect: [ :each | each beginsWith: 'unset ' ].
	self assert: (anUnsetLine includesSubstring: aName) not.
	self assert: (anUnsetLine includesSubstring: 'CLAUDE_CODE_SESSION_ID').
	self
		assert: ((aWorkSession directory allChildren select: [ :each | each isFile ])
				noneSatisfy: [ :each | each contents includesSubstring: 'example-login-4711' ]).
	^ aWorkSession
]

{ #category : 'examples - mcp servers' }
GtLWorkSessionAgentExamples >> claudeOwnServersKeepNoSecretValues [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.3 the servers of Claude''s own configuration are read from the Claude folder''s .claude.json (the user''s and the agent folder''s) and the folder''s .mcp.json, parsed in memory: only names, transports, host:port or the command''s basename and sources are kept, never a header, URL query, argument or environment value'>
	| aWorkSession theServers aText |
	aWorkSession := self claudeWorkSessionWithOwnServers.
	theServers := aWorkSession spec agentKind ownMcpServersFor: nil in: aWorkSession.
	self
		assert: (theServers servers collect: [ :each | {each name. each transport. each where. each source} ]) asArray
		equals: {{'docs'. 'http'. '127.0.0.1:7777'. 'the user''s servers in .claude.json'}.
				{'files'. 'stdio'. 'files-server'. 'the agent folder''s servers in .claude.json'}.
				{'local'. 'http'. 'localhost:9900'. 'the folder''s .mcp.json'}}.
	aText := STON toString: theServers asDictionary.
	#('q-secret' 'h-secret' 'a-secret' 'e-secret' 'FILES_SECRET' 'Authorization' '/opt/tools')
		do: [ :aSecret | 
			self
				assert: (aText includesSubstring: aSecret) not
				description: [ aSecret , ' is kept' ] ].
	^ theServers
]

{ #category : 'examples' }
GtLWorkSessionAgentExamples >> claudeSessionIdIsMadeBeforeTheLaunch [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-1.1 the workbench image makes a Claude conversation''s id before the launch and gives it to Claude with --session-id: the id is known before the agent runs, never discovered afterwards'>
	| aWorkSession aConversation |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aConversation := aWorkSession agent currentConversation.
	self assert: aConversation identityMode equals: #preAssigned.
	self assert: aConversation conversationId notNil.
	self
		assert: ((GtLWorkbenchExamples new commandLineOf: aWorkSession)
				includesSubstring: '--session-id ''' , aConversation conversationId , '''').
	^ aWorkSession
]

{ #category : 'examples - claude' }
GtLWorkSessionAgentExamples >> claudeSettingsDefaultToEnglishAutoAndTheModelsOwnContext [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.5 the Claude Code settings are an object: by default the setup''s model with its own context window, no effort, no ultracode, auto and English; only the permission mode and the language reach the command line'>
	| aSettings aKind aLine |
	aSettings := GtLClaudeCodeSettings new.
	self assert: aSettings model isNil.
	self assert: aSettings contextSize equals: #modelDefault.
	self assert: aSettings effort isNil.
	self assert: aSettings ultracode not.
	self assert: aSettings permissionMode equals: GtLClaudePermissionMode auto.
	self assert: aSettings language equals: 'English'.
	self assert: (aSettings modelArgumentFor: GtLBedrockClaudeSetup new) isNil.
	self assert: aSettings environmentEntries isEmpty.
	self assert: (aSettings contextWindowFor: nil) equals: 200000.
	self assert: aSettings summaryText equals: 'default model · Auto · English'.
	aKind := GtLWorkbenchProfile releaseWithClaude template agentKind.
	self assert: aKind settings asSpecDictionary equals: aSettings asSpecDictionary.
	aLine := aKind
			freshCommandLineWithMcpConfiguration: FileSystem memory / 'mcp.json'
			prompt: nil
			shell: GtLPosixShell new.
	self
		assert: (aLine
				includesSubstring: ' --permission-mode auto --settings ''{"language":"English"}'' --mcp-config ').
	self assert: (aLine includesSubstring: '--model') not.
	self assert: (aLine includesSubstring: '--effort') not.
	^ aSettings
]

{ #category : 'examples - mcp servers' }
GtLWorkSessionAgentExamples >> claudeUserServersAreShownBlockedOrKept [
	"The view shows the servers its launch read, or Read again read since: here Read again, after the fixture wrote the configuration."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.3 agent-workbench/request-15.8 the MCP servers view of a Claude Code work session shows its own configuration''s servers as blocked by strict with the strict delivery, and as given too with the run file delivery'>
	| aWorkSession theStatuses |
	aWorkSession := self claudeWorkSessionWithOwnServers.
	aWorkSession agent readOwnMcpServersAgain.
	theStatuses := [ ((aWorkSession gtMcpServersFor: GtPhlowEmptyView new)
			itemsProviderComputation value collect: [ :each | each value ]) asArray ].
	self assert: aWorkSession spec agentKind mcpDelivery isStrict.
	self
		assert: theStatuses value
		equals: #('given' 'blocked by strict' 'blocked by strict' 'blocked by strict').
	aWorkSession spec agentKind mcpDelivery: GtLRunMcpDelivery new.
	self
		assert: theStatuses value
		equals: #('given' 'given too' 'given too' 'given too').
	^ aWorkSession
]

{ #category : 'support' }
GtLWorkSessionAgentExamples >> claudeWorkSessionWithOwnServers [
	"A Claude Code work session whose Claude configuration has a user server with a secret header, a server of the agent folder with a secret argument and environment, and whose folder has a .mcp.json of its own."

	| aWorkSession aFolder |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aFolder := aWorkSession agentFolder directory fullName.
	(aWorkSession agentHome / '.claude.json')
		ensureCreateFile;
		writeStreamDo: [ :aStream | 
			aStream
				nextPutAll: '{"mcpServers":{"docs":{"type":"http","url":"http://127.0.0.1:7777/mcp?key=q-secret","headers":{"Authorization":"Bearer h-secret"}}},"projects":{"'
						, aFolder
						, '":{"mcpServers":{"files":{"command":"/opt/tools/bin/files-server","args":["--token","a-secret"],"env":{"FILES_SECRET":"e-secret"}}}}}}' ].
	(aWorkSession agentFolder directory / '.mcp.json')
		writeStreamDo: [ :aStream | aStream nextPutAll: '{"mcpServers":{"local":{"type":"sse","url":"http://localhost:9900/sse"}}}' ].
	^ aWorkSession
]

{ #category : 'examples - strategies' }
GtLWorkSessionAgentExamples >> clientTerminalWithoutALogFileLaunchesItsAgent [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-16 agent-workbench/client-15 the fakes simulate the OS contract, not the built-in layout: a client terminal that sets no log file launches its agent in the fakes'>
	| aWorkbench aRequest anOperation aWorkSession |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	(aWorkbench profileNamed: 'Fake installation + Claude') template agent
		terminalApplication: GtLExampleTerminalApplication new.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	anOperation := aWorkbench create: aRequest.
	self assert: anOperation isDone description: [ anOperation summary ].
	aWorkSession := anOperation workSession.
	self
		assert: aWorkSession spec terminalApplication class
		equals: GtLExampleTerminalApplication.
	self
		assert: (aWorkSession system host processes commands
				anySatisfy: [ :each | each executable = '/bin/sh' and: [ each logFile isNil ] ]).
	self assert: aWorkSession status agentState equals: #working.
	^ aWorkSession
]

{ #category : 'examples - agent runs' }
GtLWorkSessionAgentExamples >> continuationOfARunNeverInheritsItsEnd [
	"A run that goes on in a new conversation of the same launch (GtLAgentRun>>#continuationAfter:) is the same launch and process, but not ended, even when the run before had an end recorded."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.12 a new conversation in the same run is a new conversation'>
	| aRun aStart aContinuation |
	aRun := GtLAgentRun new
			launchId: 'L1';
			startedAt: (DateAndTime fromString: '2026-12-02T10:00:00Z');
			yourself.
	aRun
		endBecause: 'the agent reported its end'
		at: (DateAndTime fromString: '2026-12-02T10:05:00Z').
	aStart := (GtLAgentEvent
			launchId: 'L1'
			kind: #started
			time: (DateAndTime fromString: '2026-12-02T10:05:01Z'))
			conversationId: 'conversation-after-clear';
			yourself.
	aContinuation := aRun continuationAfter: aStart.
	self assert: aContinuation launchId equals: 'L1'.
	self assert: aContinuation hasEnded not.
	self assert: aContinuation endReason isNil.
	self assert: aRun hasEnded.
	^ aContinuation
]

{ #category : 'examples - agent' }
GtLWorkSessionAgentExamples >> continuedConversation [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-6.5 continuing keeps the current conversation on the MCP service of its last run'>
	| aWorkSession aConversation anOperation aCommandLine |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aConversation := aWorkSession agent currentConversation.
	self assert: aWorkSession stopAgent isDone.
	anOperation := aWorkSession
			launch: (GtLAgentLaunch continueConversationWith: 'Go on').
	self assert: anOperation isDone description: [ anOperation summary ].
	self assert: aWorkSession agent conversations size equals: 1.
	self assert: aWorkSession agent currentConversation == aConversation.
	self assert: aConversation runs size equals: 2.
	self
		assert: aWorkSession agent currentRun mcpServers serviceNames asArray
		equals: #('mcp').
	aCommandLine := (aWorkSession
			fileNamed: 'launch-' , aWorkSession agent currentRun launchId , '.sh')
			contents.
	self assert: (aCommandLine includesSubstring: '--resume ').
	self assert: aWorkSession status agentState equals: #working.
	^ aWorkSession
]

{ #category : 'examples - hooks' }
GtLWorkSessionAgentExamples >> continuingANeverPromptedConversationKeepsItsMcpService [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.2 Continue on a conversation that was never prompted starts a new one on the MCP service the conversation used, not on the image''s first one'>
	| aWorkSession anOperation |
	aWorkSession := GtLWorkbenchExamples new startedSecondMcpServer.
	aWorkSession stopAgent.
	aWorkSession
		launch: ((GtLAgentLaunch newConversationWith: '') onMcpServiceNamed: 'mcp-2').
	self assert: aWorkSession agent currentConversation canBeContinued not.
	aWorkSession stopAgent.
	anOperation := aWorkSession
			submitOperation: #continueConversation
			with: (GtLAgentLaunch continueConversationWith: 'Go on').
	self assert: anOperation isDone description: [ anOperation summary ].
	self assert: aWorkSession agent conversations size equals: 3.
	self
		assert: aWorkSession agent currentRun mcpServers serviceNames asArray
		equals: #('mcp-2').
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkSessionAgentExamples >> environmentViewSaysWhereEachVariableComesFrom [
	<gtExample>
	<return: #GtLWorkSession>
	<gtLRequirement: 'agent-workbench/request-6.8 the Environment view of a work session lists every variable its agent gets or is denied and where it comes from (the work session, the Claude setup and its settings, an MCP server, the agent home): literal values, inherited ones without their value, and names the workbench image lacks; the launch passes exactly the entries that have a value'>
	| aWorkbench aRequest aWorkSession theEntries anEntry aView |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkbench system inheritedEnvironment at: 'DOCS_TOKEN' put: 'token-1'.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	aRequest useClaudeSetupChoice: #none.
	aRequest claudeFolder: '~/.claude-own'.
	aRequest inheritAgentEnvironmentVariable: 'GTL_EXAMPLE_TOKEN'.
	aRequest claudeContextSize: #standard.
	aRequest
		addMcpServerConfiguration: (GtLHttpMcpServer new
				name: 'docs';
				url: 'https://docs.example.com/mcp';
				header: 'Authorization' value: 'Bearer ${DOCS_TOKEN}';
				yourself).
	aWorkSession := (aWorkbench create: aRequest) workSession.
	theEntries := aWorkSession agentEnvironmentEntries.
	anEntry := [ :aName | theEntries detect: [ :each | each name = aName ] ].
	self assert: (anEntry value: 'DOCS_TOKEN') origin equals: 'MCP server docs'.
	self
		assert: (anEntry value: 'DOCS_TOKEN') valueText
		equals: 'inherited from the workbench image'.
	self
		assert: (anEntry value: 'CLAUDE_CONFIG_DIR') origin
		equals: 'Claude settings type (no settings written)'.
	self
		assert: (anEntry value: 'CLAUDE_CONFIG_DIR') valueText
		equals: (aWorkSession agentHome / '.claude-own') fullName.

	self assert: (anEntry value: 'GTL_EXAMPLE_TOKEN') origin equals: 'work session'.
	self assert: (anEntry value: 'GTL_EXAMPLE_TOKEN') isPassed not.
	self
		assert: ((anEntry value: 'GTL_EXAMPLE_TOKEN') valueText
				includesSubstring: 'not in the workbench image').
	self
		assert: (anEntry value: 'CLAUDE_CODE_DISABLE_1M_CONTEXT') origin
		equals: 'Claude Code settings'.
	self
		assert: (anEntry value: 'CLAUDE_CODE_DISABLE_1M_CONTEXT') valueText
		equals: '1'.
	self assert: (anEntry value: 'HOME') origin equals: 'agent home'.
	self
		assert: (anEntry value: 'HOME') valueText
		equals: aWorkSession agentHome fullName.
	self
		assert: aWorkSession resolvedAgentEnvironment keys asSet
		equals: ((theEntries select: [ :each | each isPassed ]) collect: [ :each | each name ])
				asSet.
	self
		assert: (theEntries
				noneSatisfy: [ :each | 
					(each valueText includesSubstring: 'token-1')
						or: [ each printString includesSubstring: 'token-1' ] ]).
	aView := aWorkSession gtEnvironmentFor: GtPhlowEmptyView new.
	self
		assert: (aView itemsProviderComputation value collect: [ :each | each name ]) asArray
		equals: (theEntries collect: [ :each | each name ]) asArray.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkSessionAgentExamples >> environmentViewShowsTheNamesASetupRemoves [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.8 a setup that removes names (the example gateway removes the Bedrock names) shows them in the Environment view as removed, also when the work session''s own agent environment inherits them and the workbench image has them, and the agent does not get them'>
	| aWorkbench aRequest aWorkSession anEntry |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkbench system inheritedEnvironment at: 'CLAUDE_CODE_USE_BEDROCK' put: '1'.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	self
		assert: (aRequest useClaudeSetup: GtLExampleGatewayClaudeSetup new) lastRefusal isNil.
	aRequest draftSpec agent
		environment: (GtLAgentEnvironmentVariables new
				inherit: 'HOME';
				inherit: 'CLAUDE_CODE_USE_BEDROCK';
				yourself).
	aWorkSession := (aWorkbench create: aRequest) workSession.
	anEntry := aWorkSession agentEnvironmentEntries
			detect: [ :each | each name = 'CLAUDE_CODE_USE_BEDROCK' ].
	self assert: anEntry source equals: #removed.
	self assert: anEntry valueText equals: 'removed: not passed'.
	self assert: anEntry origin equals: 'Claude settings type (Gateway)'.
	self
		assert: (aWorkSession resolvedAgentEnvironment includesKey: 'CLAUDE_CODE_USE_BEDROCK')
				not.
	^ aWorkSession
]

{ #category : 'examples - hooks' }
GtLWorkSessionAgentExamples >> failingSubscriberNeverMakesTheMonitorApplyARecordAgain [
	"The monitor announces a hook record's change only after it applied and persisted the record and deleted its file (GtLWorkbenchMonitor>>#announce:of:): a subscriber that fails is noted as an error, and over several ticks the record is applied once."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.16 one failing subscriber never makes the monitor apply a hook record again'>
	| aWorkSession aRun anEventCount |
	aWorkSession := GtLWorkSessionViewsExamples new workSessionWithThreeTurns.
	aWorkSession announcer
		when: GtLWorkSessionChanged
		do: [ :anAnnouncement | self error: 'a failing subscriber' ]
		for: self.
	aRun := aWorkSession agent currentRun.
	anEventCount := aRun events size.
	GtLWorkbenchExamples new
		writeHookRecord: 'notification'
		of: aWorkSession
		data: (Dictionary new
				at: 'message' put: 'Claude needs your permission';
				yourself).
	3 timesRepeat: [ aWorkSession workbench monitor tick ].
	self assert: aRun events size equals: anEventCount + 1.
	self assert: aWorkSession workbench layout registryDirectory files isEmpty.
	self
		assert: (aWorkSession workbench monitor errors
				anySatisfy: [ :each | each value includesSubstring: 'a failing subscriber' ]).
	aWorkSession announcer unsubscribe: self.
	^ aWorkSession
]

{ #category : 'agents' }
GtLWorkSessionAgentExamples >> hookEventsConsumed [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-6.8 hook events consumed: Stop gives waiting for you, SessionEnd ends the run'>
	| aWorkSession aMonitor aTranscript |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aMonitor := aWorkSession workbench monitor.
	aTranscript := aWorkSession agentHome / 'transcript.jsonl'.
	GtLWorkbenchExamples new
		writeHookRecord: 'sessionstart'
		of: aWorkSession
		data: (Dictionary new
				at: 'session_id' put: aWorkSession agent currentConversation conversationId;
				at: 'transcript_path' put: aTranscript fullName;
				yourself).
	GtLWorkbenchExamples new
		writeHookRecord: 'stop'
		of: aWorkSession
		data: Dictionary new.
	aMonitor tick.
	self assert: aWorkSession workbench layout registryDirectory files isEmpty.
	self
		assert: aWorkSession agent currentConversation transcriptFile
		equals: aTranscript.
	self assert: aWorkSession status agentState equals: #waitingForYou.
	self
		assert: aWorkSession status label
		equals: 'Running · agent waiting for your prompt'.
	GtLWorkbenchExamples new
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
	self assert: aWorkSession agent currentRun hasEnded.
	self assert: aWorkSession agent currentRun endReason equals: 'exit'.
	self assert: aWorkSession status agentState equals: #ended.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkSessionAgentExamples >> imageMcpServerBeforeItsPortShowsItsConfiguration [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.14 the Configuration view of the agent image''s MCP server renders before Create allocates its port'>
	| aServer |
	aServer := GtLWorkbenchExamples new request availableMcpServers
			detect: [ :each | each isServedByTheAgentImage ].
	self assert: aServer service port isNil.
	GtLHostExamples new assertView: #gtConfigurationFor: of: aServer.
	^ aServer
]

{ #category : 'examples - agent' }
GtLWorkSessionAgentExamples >> imageMcpServersComeOnlyFromTheServices [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.12 the MCP servers of the agent image come from its MCP services: one cannot be added to a request as another server, it is enabled or disabled instead'>
	| aRequest anImageServer anOther |
	aRequest := GtLWorkbenchExamples new request.
	anImageServer := aRequest availableMcpServers
			detect: [ :each | each isServedByTheAgentImage ].
	anOther := GtLAgentImageMcpServer
			service: (anImageServer service copy
					name: 'mcp2';
					yourself).
	self
		assert: (aRequest addMcpServerConfiguration: anOther) lastRefusal text
		equals: 'the MCP servers of the agent image come from its MCP services: enable or disable a service instead'.
	self assert: aRequest draftSpec mcpServers isEmpty.
	self assert: aRequest addedMcpServers isEmpty.
	^ aRequest
]

{ #category : 'examples' }
GtLWorkSessionAgentExamples >> inheritedBedrockNamesDoNotLeakIntoASetupThatRemovesThem [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.8 agent-workbench/request-14.1 a work session whose own agent environment inherits the Bedrock names: given a setup that removes them (the example gateway), none of them reaches the resolved environment or the environment file, which is read after the unset line; None removes no variable, so they reach its agent'>
	| aWorkbench aRequest theNames anEnvironment aWorkSession aResolved aFile aNoneRequest |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkbench system inheritedEnvironment
		at: 'CLAUDE_CODE_USE_BEDROCK' put: '1';
		at: 'AWS_REGION' put: 'eu-west-1';
		at: 'ANTHROPIC_DEFAULT_OPUS_MODEL' put: 'eu.anthropic.example'.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	theNames := #('CLAUDE_CODE_USE_BEDROCK' 'AWS_PROFILE' 'AWS_REGION' 'ANTHROPIC_DEFAULT_OPUS_MODEL').
	anEnvironment := GtLAgentEnvironmentVariables new
			inherit: 'HOME';
			yourself.
	theNames do: [ :each | anEnvironment inherit: each ].
	aRequest draftSpec agent environment: anEnvironment.
	aRequest
		useClaudeSetup: (GtLExampleGatewayClaudeSetup new
				claudeFolder: (aWorkbench agentHome / '.claude-gateway') fullName;
				yourself).
	aWorkSession := (aWorkbench create: aRequest) workSession.
	aResolved := aWorkSession resolvedAgentEnvironment.
	self assert: (theNames noneSatisfy: [ :each | aResolved includesKey: each ]).
	self assert: (aResolved includesKey: 'CLAUDE_CONFIG_DIR').
	aFile := aWorkSession spec runMode
			environmentFileOf: aWorkSession agent currentRun
			in: aWorkSession.
	self
		assert: (theNames
				noneSatisfy: [ :each | aFile contents includesSubstring: 'export ' , each , '=' ]).
	self assert: (aFile contents includesSubstring: 'export CLAUDE_CONFIG_DIR=').
	aNoneRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	aNoneRequest draftSpec agent environment: anEnvironment copy.
	self assert: (aNoneRequest useClaudeSetupChoice: #none) lastRefusal isNil.
	self
		assert: ((aWorkbench resolvedAgentEnvironmentFor: aNoneRequest spec)
				at: 'CLAUDE_CODE_USE_BEDROCK')
		equals: '1'.
	^ aResolved
]

{ #category : 'support' }
GtLWorkSessionAgentExamples >> isOfAnOutsideServer: aName at: aDateAndTime in: aWorkSession [
	^ aWorkSession
		isOfAnOutsideServer: (self
				toolCall: aName
				at: aDateAndTime
				in: aWorkSession)
]

{ #category : 'examples - agent' }
GtLWorkSessionAgentExamples >> launchOnAnUnknownMcpServiceFails [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.8 a launch on a service the image does not have fails in Prepare launch and adds no conversation'>
	| aWorkSession anOperation |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	self assert: aWorkSession stopAgent isDone.
	anOperation := aWorkSession
			launch: ((GtLAgentLaunch newConversationWith: 'Next task') onMcpServiceNamed: 'mcp-9').
	self assert: anOperation isFailed.
	self
		assert: (anOperation summary includesSubstring: 'no MCP service named mcp-9').
	self assert: aWorkSession agent conversations size equals: 1.
	^ anOperation
]

{ #category : 'examples' }
GtLWorkSessionAgentExamples >> mcpServerConfigurationsWriteTheirClaudeAndAcpEntries [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.12 MCP server configurations are objects: an image server, an HTTP server with a ${NAME} header and a stdio server each write the entry Claude Code (--mcp-config) and the ACP adapter (session/new) need, and name their tools as Claude Code does'>
	| aSpec anImageServer aDocs aFiles |
	aSpec := GtLWorkbenchExamples new request spec.
	aSpec services
		detect: [ :each | each name = 'mcp' ]
		ifFound: [ :each | each port: 8301 ].
	anImageServer := (GtLMcpServerConfiguration enabledFor: aSpec) first.
	self assert: anImageServer isServedByTheAgentImage.
	self assert: anImageServer name equals: 'gtoolkit'.
	self
		assert: (STONJSON toString: (anImageServer claudeEntryIn: nil))
		equals: '{"type":"http","url":"http://127.0.0.1:8301/"}'.
	self
		assert: (STONJSON toString: (anImageServer acpEntryIn: nil))
		equals: '{"type":"http","name":"gtoolkit","url":"http://127.0.0.1:8301/","headers":[]}'.
	aDocs := GtLHttpMcpServer new
			name: 'docs';
			url: 'https://docs.example.com/mcp';
			header: 'Authorization' value: 'Bearer ${DOCS_TOKEN}';
			yourself.
	self
		assert: (STONJSON toString: (aDocs claudeEntryIn: nil))
		equals: '{"type":"http","url":"https://docs.example.com/mcp","headers":{"Authorization":"Bearer ${DOCS_TOKEN}"}}'.
	self
		assert: (STONJSON toString: (aDocs acpEntryIn: nil))
		equals: '{"type":"http","name":"docs","url":"https://docs.example.com/mcp","headers":[{"name":"Authorization","value":"Bearer ${DOCS_TOKEN}"}]}'.
	self assert: aDocs referencedVariableNames equals: #('DOCS_TOKEN').
	aFiles := GtLStdioMcpServer new
			name: 'my files';
			command: 'files-mcp';
			arguments: #('--root' '.');
			environmentAt: 'LOG_LEVEL' put: 'debug';
			yourself.
	self
		assert: (STONJSON toString: (aFiles claudeEntryIn: nil))
		equals: '{"type":"stdio","command":"files-mcp","args":["--root","."],"env":{"LOG_LEVEL":"debug"}}'.
	self
		assert: (STONJSON toString: (aFiles acpEntryIn: nil))
		equals: '{"name":"my files","command":"files-mcp","args":["--root","."],"env":[{"name":"LOG_LEVEL","value":"debug"}]}'.
	self assert: aFiles toolPrefix equals: 'mcp__my_files'.
	self assert: aDocs toolPrefix equals: 'mcp__docs'.
	self assert: aDocs specCopy headers equals: aDocs headers.
	^ aDocs
]

{ #category : 'examples' }
GtLWorkSessionAgentExamples >> mcpServerSecretsStayVariableReferences [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.12 the secrets of an MCP server are never stored: a literal Authorization or token value refuses Create; a ${NAME} reference stays in the MCP file, and the name joins the agent environment, inherited from the workbench image'>
	| aWorkbench aRequest aLiteral theProblems aWorkSession aResolved aFile aConfiguration |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkbench system inheritedEnvironment at: 'DOCS_TOKEN' put: 'token-1'.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	aLiteral := GtLHttpMcpServer new
			name: 'docs';
			url: 'https://docs.example.com/mcp';
			header: 'Authorization' value: 'Bearer token-1';
			yourself.
	aRequest addMcpServerConfiguration: aLiteral.
	theProblems := aRequest validate collect: [ :each | each text ].
	self
		assert: theProblems asArray
		equals: #('Authorization of the MCP server docs is a literal secret: use ${NAME} and add the variable to the agent environment').
	aRequest removeMcpServerNamed: 'docs'.
	aRequest
		addMcpServerConfiguration: (GtLHttpMcpServer new
				name: 'docs';
				url: 'https://docs.example.com/mcp';
				header: 'Authorization' value: 'Bearer ${DOCS_TOKEN}';
				yourself).
	self assert: aRequest validate isEmpty.
	aWorkSession := (aWorkbench create: aRequest) workSession.
	aResolved := aWorkSession resolvedAgentEnvironment.
	self assert: (aResolved at: 'DOCS_TOKEN') equals: 'token-1'.
	aFile := aWorkSession spec runMode
			environmentFileOf: aWorkSession agent currentRun
			in: aWorkSession.
	self assert: (aFile contents includesSubstring: 'export DOCS_TOKEN=').
	aConfiguration := (aWorkSession
			mcpConfigurationFileOf: aWorkSession agent currentRun) contents.
	self assert: (aConfiguration includesSubstring: 'Bearer ${DOCS_TOKEN}').
	self assert: (aConfiguration includesSubstring: 'token-1') not.
	self
		assert: ((aWorkSession directory / 'session.json') contents includesSubstring: 'token-1')
				not.
	^ aWorkSession
]

{ #category : 'examples - agent' }
GtLWorkSessionAgentExamples >> newConversationOnTheSecondMcpServer [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.8 starting a new MCP server for a new conversation is an option; a continuation keeps it'>
	| aWorkSession anOperation aConfiguration |
	aWorkSession := GtLWorkbenchExamples new startedSecondMcpServer.
	self assert: aWorkSession stopAgent isDone.
	anOperation := aWorkSession
			launch: ((GtLAgentLaunch newConversationWith: 'Next task') onMcpServiceNamed: 'mcp-2').
	self assert: anOperation isDone description: [ anOperation summary ].
	self
		assert: aWorkSession agent currentRun mcpServers serviceNames asArray
		equals: #('mcp-2').
	aConfiguration := STONJSON
			fromString: (aWorkSession mcpConfigurationFileOf: aWorkSession agent currentRun) contents.
	self
		assert: ((aConfiguration at: 'mcpServers') values collect: [ :each | each at: 'url' ])
				asArray
		equals: #('http://127.0.0.1:8302/').
	self
		assert: (GtLWorkSessionSummary of: aWorkSession) mcpUrl
		equals: 'http://127.0.0.1:8302/'.
	self assert: aWorkSession stopAgent isDone.
	self
		assert: (aWorkSession launch: (GtLAgentLaunch continueConversationWith: 'Go on')) isDone.
	self
		assert: aWorkSession agent currentRun mcpServers serviceNames asArray
		equals: #('mcp-2').
	self
		assert: (aWorkSession agent resumeLine
				includesSubstring: (aWorkSession mcpConfigurationFileOf: aWorkSession agent currentRun) basename).
	^ aWorkSession
]

{ #category : 'examples - agent' }
GtLWorkSessionAgentExamples >> newConversationReusesTheMcpServer [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.8 a new conversation on an existing image reuses its MCP server by default'>
	| aWorkSession anOperation aConfiguration |
	aWorkSession := GtLWorkbenchExamples new startedSecondMcpServer.
	self assert: aWorkSession stopAgent isDone.
	anOperation := aWorkSession
			launch: (GtLAgentLaunch newConversationWith: 'Next task').
	self assert: anOperation isDone description: [ anOperation summary ].
	self assert: aWorkSession agent conversations size equals: 2.
	self
		assert: aWorkSession agent currentRun mcpServers serviceNames asArray
		equals: #('mcp').
	aConfiguration := STONJSON
			fromString: (aWorkSession mcpConfigurationFileOf: aWorkSession agent currentRun) contents.
	self
		assert: ((aConfiguration at: 'mcpServers') values collect: [ :each | each at: 'url' ])
				asArray
		equals: {(aWorkSession mcpServiceNamed: 'mcp') url}.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkSessionAgentExamples >> newMcpServersSayWhatTheyNeedWithoutAName [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.12 an MCP server just added in the form, still without a name, says what it needs without a gap where the name goes'>
	self
		assert: (GtLHttpMcpServer new problemsFor: nil) asArray
		equals: #('an MCP server needs a name' 'the MCP server needs a URL').
	self
		assert: (GtLStdioMcpServer new problemsFor: nil) asArray
		equals: #('an MCP server needs a name' 'the MCP server needs a command').
	self
		assert: ((GtLHttpMcpServer new
				name: 'docs';
				yourself) problemsFor: nil) asArray
		equals: #('the MCP server docs needs a URL').
	^ GtLHttpMcpServer new
]

{ #category : 'examples' }
GtLWorkSessionAgentExamples >> olderSpecWithoutMcpServersGetsItsImageServers [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.12 a descriptor written before MCP server configurations has no MCP keys: it reads and writes back without them, and its runs get the same mcp-<id>.json as before, byte for byte'>
	| aWorkSession aDictionary aRun anOldBytes |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aDictionary := aWorkSession spec asDictionary.
	self assert: (aDictionary includesKey: 'mcpServers') not.
	self assert: (aDictionary includesKey: 'disabledMcpServices') not.
	self
		assert: (GtLWorkSessionSpec fromDictionary: aDictionary) asDictionary keys
		equals: aDictionary keys.
	self
		assert: (GtLWorkSessionSpec fromDictionary: aDictionary) unknownKeys isEmpty.
	aRun := aWorkSession agent currentRun.
	anOldBytes := GtLCanonicalJson
			textOf: (OrderedDictionary new
					at: 'mcpServers'
						put: (OrderedDictionary new
								at: 'gtoolkit'
									put: (OrderedDictionary new
											at: 'type' put: 'http';
											at: 'url' put: aWorkSession mcpService url;
											yourself);
								yourself);
					yourself).
	self
		assert: (aWorkSession mcpConfigurationFileOf: aRun) contents
		equals: anOldBytes.
	^ aWorkSession
]

{ #category : 'examples - claude' }
GtLWorkSessionAgentExamples >> opusplanHasItsOwnContextWindow [
	"A model alias takes its own choice even when another alias is part of its name: opusplan has its 200K window, not opus's 1M. A model id takes the choice of the alias it names."

	<gtExample>
	<return: #GtLContextUsage>
	<gtLRequirement: 'agent-workbench/request-6.5 the context window of a Terminal run is that of the run''s model alias itself (opusplan is not opus), and a model id takes the window of the alias it names'>
	| aKind aSetup anActivity anUsage |
	aSetup := GtLBedrockClaudeSetup new.
	aKind := GtLClaudeCodeAgentKind new
			setup: aSetup;
			yourself.
	self assert: (aSetup modelChoiceFor: 'opusplan') label equals: 'opusplan'.
	self assert: (aSetup modelChoiceFor: 'claude-opus-4-7[1m]') label equals: 'opus'.
	self assert: (aSetup modelChoiceFor: 'gpt-5') isNil.
	anActivity := GtLAgentActivity new.
	anActivity
		addTokens: (Dictionary new
				at: 'output' put: 10;
				yourself)
		model: 'opusplan'
		contextSize: 50000.
	anUsage := aKind estimatedContextUsageOf: anActivity settings: GtLClaudeCodeSettings new.
	self assert: anUsage windowTokens equals: 200000.
	anActivity
		addTokens: (Dictionary new
				at: 'output' put: 10;
				yourself)
		model: 'claude-opus-4-7'
		contextSize: 60000.
	self
		assert: (aKind estimatedContextUsageOf: anActivity settings: GtLClaudeCodeSettings new)
				windowTokens
		equals: 1000000.
	^ anUsage
]

{ #category : 'examples' }
GtLWorkSessionAgentExamples >> pendingTurnOfAPromptWithoutTextHasNoPrompt [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.2 the turn of a prompt the agent got without its text (a #prompted event that does not say it) has no prompt: the model holds no text the views would show as the user''s prompt'>
	<return: #GtLAgentRun>
	| aRun aTime |
	aTime := DateAndTime fromString: '2026-12-02T10:00:00+01:00'.
	aRun := GtLAgentRun new
			launchId: 'run001';
			startedAt: aTime;
			yourself.
	aRun
		consume: (GtLAgentEvent
				launchId: 'run001'
				kind: #prompted
				time: aTime + 5 seconds).
	self assert: aRun isAsked.
	self assert: aRun latestPrompt isNil.
	self assert: aRun askedAt equals: aTime + 5 seconds.
	^ aRun
]

{ #category : 'examples - claude' }
GtLWorkSessionAgentExamples >> permissionModesKnowTheirCliAndAcpSpellings [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.5 each permission mode knows its two spellings: the --permission-mode flag''s and the ACP adapter''s id (manual is default there); the form offers four of them, an unknown key runs as auto and is a problem'>
	| aManual anUnknown aSettings |
	self
		assert: (GtLClaudePermissionMode all collect: [ :each | each key ])
		equals: #('manual' 'acceptEdits' 'auto' 'plan' 'dontAsk' 'bypassPermissions').
	aManual := GtLClaudePermissionMode manual.
	self assert: aManual cliName equals: 'manual'.
	self assert: aManual acpId equals: 'default'.
	self assert: (GtLClaudePermissionMode fromAcpId: 'default') equals: aManual.
	self assert: (GtLClaudePermissionMode named: 'plan') acpId equals: 'plan'.
	self
		assert: (GtLClaudePermissionMode formChoices collect: [ :each | each key ])
		equals: #('manual' 'acceptEdits' 'auto' 'plan').
	self assert: (GtLClaudePermissionMode named: 'yolo') isNil.
	aSettings := GtLClaudeCodeSettings
			fromSpecDictionary: (GtLClaudeCodeSettings new asSpecDictionary
					at: 'permissionMode' put: 'yolo';
					yourself).
	anUnknown := aSettings permissionMode.
	self assert: anUnknown isKnown not.
	self assert: anUnknown cliName equals: 'auto'.
	self
		assert: ((aSettings problemsFor: nil)
				anySatisfy: [ :each | each includesSubstring: '''yolo'' is unknown' ]).
	self assert: (aSettings asSpecDictionary at: 'permissionMode') equals: 'yolo'.
	^ GtLClaudePermissionMode all
]

{ #category : 'examples' }
GtLWorkSessionAgentExamples >> resumeLineCarriesTheClaudeFolder [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.8 agent-workbench/request-14.1 the line to continue a conversation outside the workbench carries the setup: env sets CLAUDE_CONFIG_DIR for a chosen Claude folder; with Claude''s default folder and Bedrock it is the plain command line'>
	| aBedrockLine aRequest aWorkSession aFolderPath aLine |
	aBedrockLine := GtLWorkbenchExamples new createdWorkSession agent resumeLine.
	self assert: (aBedrockLine includesSubstring: ' && ''claude'' --resume ').
	self assert: (aBedrockLine includesSubstring: 'env ') not.
	aRequest := GtLWorkbenchExamples new request.
	aRequest useClaudeSetupChoice: #none.
	aRequest claudeFolder: '~/.claude-own'.
	aWorkSession := (aRequest workbench create: aRequest) workSession.
	aFolderPath := aWorkSession spec agentKind setup claudeFolder.
	aLine := aWorkSession agent resumeLine.
	self
		assert: (aLine
				includesSubstring: ' && env CLAUDE_CONFIG_DIR=' , (GtLCommand shellQuoted: aFolderPath)
						, ' ''claude'' --resume ').
	^ aLine
]

{ #category : 'examples - agent' }
GtLWorkSessionAgentExamples >> resumeLineContinuesTheConversationOutside [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-11.1 the restore line of the user''s session overview page is derived from the descriptor, not stored'>
	| aWorkSession aLine |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aLine := aWorkSession agent resumeLine.
	self
		assert: (aLine
				beginsWith: 'cd ''' , aWorkSession agentFolder directory fullName , ''' && ').
	self
		assert: (aLine
				includesSubstring: '--resume ''' , aWorkSession agent currentConversation conversationId , '''').
	self assert: (aLine includesSubstring: '--mcp-config').
	self assert: (aLine includesSubstring: 'prompt-') not.
	self
		assert: aWorkSession agent conversationsText
		equals: '1 conversation, 1 run'.
	^ aLine
]

{ #category : 'examples - agent runs' }
GtLWorkSessionAgentExamples >> runEndWithoutSessionEndIsRecorded [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-9 agent-workbench/rule-13 an agent run whose process is gone without a SessionEnd record is ended by the monitor, and the end is persisted'>
	| aWorkSession aRun aSecond aScanned |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aRun := aWorkSession agent currentRun.
	aWorkSession system host processes crash: aRun identity.
	aWorkSession workbench monitor probeAll.
	self assert: aRun hasEnded.
	self assert: aRun endReason notNil.
	self assert: aWorkSession status agentState equals: #ended.
	aSecond := GtLWorkbench
			root: aWorkSession workbench layout root
			system: aWorkSession system.
	aSecond refresh.
	aScanned := aSecond workSessionNamed: aWorkSession name.
	self assert: aScanned agent latestRun hasEnded.
	self assert: aScanned agent latestRun endReason equals: aRun endReason.
	^ aScanned
]

{ #category : 'examples - persistence' }
GtLWorkSessionAgentExamples >> runReadBackWithoutItsTurnEndTimeKnowsItsLatestTurnEnd [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.2 a run read back from a session.json without latestTurnEndAt, whose latest event ended a turn, still reports the end of that turn'>
	| aViews aWorkSession aTurn aDictionary aRun |
	aViews := GtLWorkSessionViewsExamples new.
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aViews
		startHookedTranscriptOf: aWorkSession
		with: (Array
				streamContents: [ :aStream | 
					aStream
						nextPut: (aViews records
								user: 'First'
								at: aWorkSession agent currentRun startedAt + 2 seconds).
					aStream
						nextPutAll: (aViews records
								assistant: 'm1'
								content: {aViews records text: 'FIRST DONE'}
								context: 1000
								output: 10
								at: aWorkSession agent currentRun startedAt + 3 seconds) ]).
	aWorkSession system clock advance: 4 seconds.
	GtLWorkbenchExamples new
		writeHookRecord: 'stop'
		of: aWorkSession
		data: Dictionary new.
	aWorkSession workbench monitor tick.
	aTurn := aWorkSession sessionChat turns last.
	aDictionary := aWorkSession agent currentRun writtenDictionary.
	aDictionary removeKey: 'latestTurnEndAt'.
	aRun := GtLAgentRun fromDictionary: aDictionary.
	self assert: aRun latestTurnEndTime equals: aRun latestEvent time.
	self assert: (aRun endReportOf: aTurn) notNil.
	^ aRun
]

{ #category : 'examples' }
GtLWorkSessionAgentExamples >> setupThenPromptFeedsTheSetupResultIntoThePrompt [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-12.3 setup-then-prompt: a setup source runs in the image after it is ready; its string result goes into the prompt'>
	| aWorkbench aProfile aRequest anOperation aWorkSession theLabels |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aProfile := GtLWorkbenchExamples new fakeProfile.
	aProfile template
		lifecycleHooks: {GtLSetupThenPromptHook
					setupSource: 'GtLMcpServer current objectStorage addNewObject: #ticket'
					prompt: 'Fix the ticket stored as {setup}. {prompt}'}.
	aWorkbench system host processes
		answer: 'storage-17'
		toEvaluationsIncluding: 'objectStorage addNewObject: #ticket'.
	aRequest := (GtLWorkSessionRequest workbench: aWorkbench profile: aProfile)
			title: 'Ticket worker';
			prompt: 'Answer with the fix.';
			yourself.
	anOperation := aWorkbench create: aRequest.
	self assert: anOperation isDone description: [ anOperation summary ].
	aWorkSession := anOperation workSession.
	theLabels := (anOperation steps collect: [ :each | each label ]) asArray.
	self
		assert: (theLabels indexOf: 'Run setup in the image')
		equals: (theLabels indexOf: 'Connect control channel') + 1.
	self
		assert: (theLabels indexOf: 'Run setup in the image')
				< (theLabels indexOf: 'Open terminal').
	self assert: aWorkSession setupResult equals: 'storage-17'.
	self
		assert: aWorkSession agent currentRun prompt
		equals: 'Fix the ticket stored as storage-17. Answer with the fix.'.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkSessionAgentExamples >> stopAgentStepMessageIsPlainText [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-7.3 a step message is plain text, not a printed string or symbol (no Stop agent: ''stopped'')'>
	| aWorkSession anOperation aStep |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	anOperation := aWorkSession stopAgent.
	self assert: anOperation isDone description: [ anOperation summary ].
	aStep := anOperation steps detect: [ :each | each label = 'Stop agent' ].
	self assert: aStep message isString.
	self assert: (aStep message includesAny: '''#') not.
	self assert: aStep message isEmpty not.
	^ anOperation
]

{ #category : 'examples - claude' }
GtLWorkSessionAgentExamples >> terminalCommandLineCarriesTheClaudeSettings [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.5 the settings chosen in the request reach Claude in Terminal: --model with [1m] for the 1M window, --effort, --permission-mode in the spelling of claude --help, and a --settings JSON with the language and ultracode; the run keeps what it started with'>
	| aRequest anOperation aWorkSession aScript aRun aKind |
	aRequest := GtLWorkbenchExamples new request.
	self assert: (aRequest claudeModel: 'opus') lastRefusal isNil.
	aRequest
		claudeContextSize: #extended;
		claudeEffort: 'high';
		claudeUltracode: true;
		claudePermissionMode: GtLClaudePermissionMode plan;
		claudeLanguage: 'German'.
	anOperation := aRequest workbench create: aRequest.
	self assert: anOperation isDone description: [ anOperation summary ].
	aWorkSession := anOperation workSession.
	aRun := aWorkSession agent currentRun.
	aScript := (aWorkSession fileNamed: 'launch-' , aRun launchId , '.sh') contents.
	self
		assert: (aScript
				includesSubstring: ' --model ''opus[1m]'' --effort high --permission-mode plan --settings ''{"language":"German","ultracode":true}'' --mcp-config ').
	self assert: (aRun agentSettings at: 'effort') equals: 'high'.
	self
		assert: ((GtLAgentRun fromDictionary: aRun asDictionary) agentSettings at: 'language')
		equals: 'German'.
	self
		assert: aWorkSession spec agentKind settings summaryText
		equals: 'opus · 1M · high · ultracode · Plan · German'.
	aKind := GtLClaudeCodeAgentKind new.
	aKind settings permissionMode: GtLClaudePermissionMode manual.
	self
		assert: ((aKind
				freshCommandLineWithMcpConfiguration: FileSystem memory / 'mcp.json'
				prompt: nil
				shell: GtLPosixShell new) includesSubstring: ' --permission-mode manual ').
	^ aWorkSession
]

{ #category : 'examples - hooks' }
GtLWorkSessionAgentExamples >> terminalRunStartedWithoutAPromptWaitsUntilAPromptIsSent [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.1 agent-workbench/client-7.4 a terminal run started without a prompt waits for one (Ready for input); the UserPromptSubmit hook says a prompt typed in the terminal started a turn (Working), the Stop hook that it ended'>
	| anExamples aRequest anOperation aWorkSession aMonitor |
	anExamples := GtLWorkbenchExamples new.
	aRequest := anExamples request.
	aRequest prompt: ''.
	anOperation := aRequest workbench create: aRequest.
	self assert: anOperation isDone description: [ anOperation summary ].
	aWorkSession := anOperation workSession.
	aMonitor := aWorkSession workbench monitor.
	self assert: aWorkSession agent currentRun hasPrompt not.
	anExamples
		writeHookRecord: 'sessionstart'
		of: aWorkSession
		data: Dictionary new.
	aMonitor tick.
	self assert: aWorkSession status agentState equals: #waitingForYou.
	self assert: aWorkSession statusBadge key equals: #readyForInput.
	anExamples
		writeHookRecord: 'userpromptsubmit'
		of: aWorkSession
		data: (Dictionary new
				at: 'prompt' put: 'Run the tests';
				yourself).
	aMonitor tick.
	self assert: aWorkSession agent currentRun latestEvent isPrompted.
	self assert: aWorkSession status agentState equals: #working.
	anExamples
		writeHookRecord: 'stop'
		of: aWorkSession
		data: Dictionary new.
	aMonitor tick.
	self assert: aWorkSession status agentState equals: #waitingForYou.
	self
		assert: (aWorkSession spec agentKind installedHookEvents includes: 'UserPromptSubmit').
	^ aWorkSession
]

{ #category : 'support' }
GtLWorkSessionAgentExamples >> toolCall: aName at: aDateAndTime in: aWorkSession [
	"A tool call of a chat whose agent called aName at aDateAndTime (GtLImageToolCallExamples>>#chatToolCallOf:at:)."

	^ GtLImageToolCallExamples new
		chatToolCallOf: {'id' -> 'tool-1'.
				'name' -> aName} asDictionary
		at: aDateAndTime
]

{ #category : 'examples - mcp servers' }
GtLWorkSessionAgentExamples >> toolCallOfAnEarlierRunOnAnotherPortIsNotFlagged [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.3 a tool call is judged against the run live at its start, never against the current spec: a server an earlier run was given (named with its port) is not outside for that run''s calls, it is for a later run that was given another, and a call no run holds is not flagged'>
	| aWorkSession aConversation anEarlier aLater aStart |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aConversation := aWorkSession agent currentConversation.
	anEarlier := aWorkSession agent currentRun.
	aStart := anEarlier startedAt.
	anEarlier mcpServers givenNames: #('gt-8301').
	anEarlier endBecause: #stopped at: aStart + 5 minutes.
	aLater := GtLAgentRun new
			launchId: 'run-later';
			startedAt: aStart + 10 minutes;
			yourself.
	aLater mcpServers givenNames: #('gt-8302').
	aConversation runs add: aLater.
	self assert: (aWorkSession runAt: aStart + 1 minute) == anEarlier.
	self assert: (aWorkSession runAt: aStart + 11 minutes) == aLater.
	self assert: (aWorkSession runAt: aStart + 7 minutes) isNil.
	self
		assert: (self
				isOfAnOutsideServer: 'mcp__gt-8301__run'
				at: aStart + 1 minute
				in: aWorkSession) not.
	self
		assert: (self
				isOfAnOutsideServer: 'mcp__gt-8301__run'
				at: aStart + 11 minutes
				in: aWorkSession).
	self
		assert: (self
				isOfAnOutsideServer: 'mcp__gt-8301__run'
				at: aStart + 7 minutes
				in: aWorkSession) not.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkSessionAgentExamples >> toolCallOfAnOutsideServerIsFlagged [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.3 a tool call whose MCP server is none of the servers its run gave the agent is of an outside server (one of the agent''s own that was not turned off) and the work session lists it; the run''s own server and a built-in tool are not flagged'>
	<return: #GtLWorkSession>
	| aWorkSession aRun aTime theRecords |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aRun := aWorkSession agent currentRun.
	self assert: aRun mcpServers givenNames asArray equals: #('gtoolkit').
	aTime := aRun startedAt + 1 minute.
	self
		assert: (self
				isOfAnOutsideServer: 'mcp__docs__search'
				at: aTime
				in: aWorkSession).
	self
		assert: (self
				isOfAnOutsideServer: 'mcp__gtoolkit__examplesInClassesRun'
				at: aTime
				in: aWorkSession) not.
	self
		assert: (self
				isOfAnOutsideServer: 'Bash'
				at: aTime
				in: aWorkSession) not.
	self assert: aWorkSession toolCallsOfOutsideServers isEmpty.
	theRecords := GtLClaudeTranscriptRecords new.
	GtLWorkSessionChatExamples new
		workSession: aWorkSession
		withLines: {theRecords user: 'Search the docs' at: aTime}
				, (theRecords
						assistant: 'm1'
						content: {theRecords
									tool: 'mcp__docs__search'
									id: 'tool-1'
									input: {'query' -> 'filter'} asOrderedDictionary.
								theRecords
									tool: 'mcp__gtoolkit__evaluate'
									id: 'tool-2'
									input: {'code' -> '3 + 4'} asOrderedDictionary}
						context: 1000
						output: 10
						at: aTime + 1 second).
	self
		assert: (aWorkSession toolCallsOfOutsideServers collect: [ :each | each name ]) asArray
		equals: #('mcp__docs__search').
	^ aWorkSession
]

{ #category : 'examples - mcp servers' }
GtLWorkSessionAgentExamples >> toolCallWithDashRewrittenToUnderscoreIsNotFlagged [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.3 server names are compared after rewriting every character outside [A-Za-z0-9] to _, as an agent may write them in its tool names: a run given gt-mcp does not flag mcp__gt_mcp__ calls'>
	| aWorkSession aRun |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aRun := aWorkSession agent currentRun.
	aRun mcpServers givenNames: #('gt-mcp').
	self
		assert: (self
				isOfAnOutsideServer: 'mcp__gt_mcp__evaluate'
				at: aRun startedAt
				in: aWorkSession) not.
	self
		assert: (self
				isOfAnOutsideServer: 'mcp__gt-mcp__evaluate'
				at: aRun startedAt
				in: aWorkSession) not.
	self
		assert: (self
				isOfAnOutsideServer: 'mcp__gt_mcp2__evaluate'
				at: aRun startedAt
				in: aWorkSession).
	^ aRun
]

{ #category : 'examples - claude' }
GtLWorkSessionAgentExamples >> trustGoesToTheClaudeFolderOfTheAgentEnvironment [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.8 a CLAUDE_CONFIG_DIR that the agent environment of a profile sets is the Claude folder of the trust entry too: Create adds the agent folder to $CLAUDE_CONFIG_DIR/.claude.json, where Claude Code reads it and next to the transcripts, and deleting the work session removes it there'>
	| aRequest aFolder anOperation aWorkSession anAgentDirectory aTrustFile |
	aRequest := GtLWorkbenchExamples new request.
	aFolder := aRequest workbench system agentHome / '.claude-profile'.
	aRequest agentEnvironmentVariable: 'CLAUDE_CONFIG_DIR' value: aFolder fullName.
	anOperation := aRequest workbench create: aRequest.
	self assert: anOperation isDone description: [ anOperation summary ].
	aWorkSession := anOperation workSession.
	anAgentDirectory := aWorkSession agentFolder directory.
	self
		assert: (aWorkSession spec agentKind claudeFolderIn: aWorkSession)
		equals: aFolder.
	aTrustFile := GtLClaudeTrustFile on: aFolder / '.claude.json'.
	self assert: (aTrustFile isTrusted: anAgentDirectory).
	self assert: (aWorkSession agentHome / '.claude.json') exists not.
	self assert: aWorkSession stopAgent isDone.
	self assert: aWorkSession stopImage isDone.
	self assert: aWorkSession deleteWithAgentFolder isDone.
	self assert: (aTrustFile isTrusted: anAgentDirectory) not.
	^ aTrustFile
]

{ #category : 'examples' }
GtLWorkSessionAgentExamples >> turnBeforeTheFirstPromptIsNotTheTurnOfTheLatestPrompt [
	"The turn before the first prompt a transcript shows has the time of its first record, which may come after the run was asked; it is still not the turn of the run's latest prompt, so its interrupt or its end never stands for that prompt's."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.14 the turns and prompts are those the agent recorded'>
	<return: #GtLAgentRun>
	| aStart aRun theRecords aChat |
	aStart := DateAndTime fromString: '2026-12-02T10:00:00Z'.
	aRun := GtLAgentRun new
			launchId: 'L1';
			startedAt: aStart;
			yourself.
	aRun
		consume: (GtLAgentEvent
				launchId: 'L1'
				kind: #prompted
				time: aStart + 1 second).
	theRecords := GtLClaudeTranscriptRecords new.
	aChat := GtLSessionChatFixtures new
			chatOfRecords: ((theRecords
					assistant: 'm1'
					content: {theRecords text: 'Resumed.'}
					context: 1000
					output: 10
					at: aStart + 5 seconds) , {theRecords user: 'Go on' at: aStart + 5 seconds}
					collect: [ :each | STONJSON fromString: each ]).
	self assert: aChat turns first isBeforeFirstPrompt.
	self assert: (aRun isTurnOfLatestPrompt: aChat turns first) not.
	self assert: (aRun isTurnOfLatestPrompt: aChat turns second).
	^ aRun
]

{ #category : 'examples - claude' }
GtLWorkSessionAgentExamples >> twoHundredKContextDisablesTheOneMillionWindow [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.5 the 200K context is enforced with two variables: CLAUDE_CODE_DISABLE_1M_CONTEXT and CLAUDE_CODE_AUTO_COMPACT_WINDOW, in the resolved environment and the environment file the wrapper reads'>
	| aRequest anOperation aWorkSession anEnvironment aRun aFile |
	aRequest := GtLWorkbenchExamples new request.
	aRequest claudeContextSize: #standard.
	anOperation := aRequest workbench create: aRequest.
	self assert: anOperation isDone description: [ anOperation summary ].
	aWorkSession := anOperation workSession.
	anEnvironment := aWorkSession resolvedAgentEnvironment.
	self assert: (anEnvironment at: 'CLAUDE_CODE_DISABLE_1M_CONTEXT') equals: '1'.
	self
		assert: (anEnvironment at: 'CLAUDE_CODE_AUTO_COMPACT_WINDOW')
		equals: '200000'.
	aRun := aWorkSession agent currentRun.
	aFile := aWorkSession spec runMode environmentFileOf: aRun in: aWorkSession.
	self
		assert: (aFile contents includesSubstring: 'export CLAUDE_CODE_DISABLE_1M_CONTEXT=''1''').
	self
		assert: (aFile contents
				includesSubstring: 'export CLAUDE_CODE_AUTO_COMPACT_WINDOW=''200000''').
	self
		assert: ((aWorkSession fileNamed: 'launch-' , aRun launchId , '.sh') contents
				includesSubstring: '--model') not.
	self
		assert: (aWorkSession spec agentKind settings contextWindowFor: nil)
		equals: 200000.
	^ aWorkSession
]

{ #category : 'examples - claude' }
GtLWorkSessionAgentExamples >> ultracodeIsANoteNotAProblem [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.5 ultracode works at any effort, so it is never refused; for a model not known to offer it the form shows a note and Create stays allowed'>
	| aRequest aForm |
	aRequest := GtLWorkbenchExamples new request.
	aRequest claudeUltracode: true.
	self assert: aRequest validate isEmpty.
	self
		assert: (aRequest notes noneSatisfy: [ :each | each includesSubstring: 'ultracode' ]).
	aRequest claudeModel: 'haiku'.
	self assert: aRequest validate isEmpty.
	aForm := GtLWorkSessionRequestElement new request: aRequest.
	self
		assert: (aForm noteTexts
				anySatisfy: [ :each | each includesSubstring: 'ultracode may not be offered for the model ''haiku''' ]).
	self assert: aForm problemTexts isEmpty.
	self assert: aForm isCreateEnabled.
	^ aForm
]
