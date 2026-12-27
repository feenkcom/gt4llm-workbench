"
I test how a transcript is read, through gt4llm's session reading layer, into the activity of a conversation.

My examples use small fixture files in a memory file system, and no agent runs. They cover:
- the activity: a {{gtClass:GtLAgentActivityBuilder}} builds it from a Claude Code transcript and from a Codex rollout of the shapes the agents write ({{gtMethod:GtLTranscriptExamples>>#claudeCodeTranscriptOfTheRealShape}})
- the builder's rules: a queued prompt starts its own turn, turn_duration ends a turn, and a task notification ends its background call ({{gtMethod:GtLTranscriptExamples>>#aQueuedPromptStartsItsOwnTurn}})
- sub-agents: an Agent, Task or Workflow call shows what its sub-agent did, read from the sub-agent's file or an inline side chain, and their tokens count apart from the main conversation's, as Claude Code counts them ({{gtMethod:GtLTranscriptExamples>>#anAgentCallShowsWhatItsSubagentDid}})
- branches: what a rewind or a retry left is marked as off the latest branch, and parallel tool calls are not ({{gtMethod:GtLTranscriptExamples>>#aRewoundTurnIsMarkedOffTheLatestBranch}})
- the {{gtClass:GtLTranscript}} itself: it follows a growing file, reads a replaced file again from its start, and keeps its persisted snapshot until it has caught up ({{gtMethod:GtLTranscriptExamples>>#transcriptFollowsTheGrowingFileKeepingItsTurns}})
- its lock: it reads and decodes outside the lock, one read at a time, and refuses a read from a process that holds the lock

The files are made from gt4llm's session fixtures ({{gtClass:GtLSessionFixtures}}). I use the fixtures without inheriting from them, so that no class definition of the workbench names a class of the layer.

{{gtExample:GtLTranscriptExamples>>#subagentTokensAreCountedApartAsClaudeCodeDoes|codeExpanded=false|previewExpanded=true|previewHeight=250}}

{{gtExample:GtLTranscriptExamples>>#aRewoundTurnIsMarkedOffTheLatestBranch|codeExpanded=false|previewExpanded=true|previewShow=#gtTurnsFor:|previewHeight=200}}
"
Class {
	#name : 'GtLTranscriptExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Agent',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Agent'
}

{ #category : 'examples - final rules' }
GtLTranscriptExamples >> aClaudeTurnEndsAtItsTurnDuration [
	"Claude Code writes a turn_duration record when the agent ends its turn: the turn has ended in the transcript, so its last text is its answer before a hook or a later prompt says so."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.2 a Claude Code turn ends in the transcript at its turn_duration record'>
	| aTranscript theTurns |
	aTranscript := self
			readTranscriptOf: (self fixtures
					fileWithRecords: {self fixtures
								record: 'user'
								uuid: 'u1'
								parent: nil
								message: 'Count the files.'.
							self
								answerRecord: 'a1'
								parent: 'u1'
								text: 'Two.'
								message: 'm1'.
							Dictionary new
								at: 'type' put: 'system';
								at: 'subtype' put: 'turn_duration';
								at: 'uuid' put: 'd1';
								at: 'parentUuid' put: 'a1';
								at: 'durationMs' put: 5000;
								yourself.
							self fixtures
								record: 'user'
								uuid: 'u2'
								parent: 'd1'
								message: 'And the folders?'}).
	theTurns := aTranscript turns.
	self assert: theTurns size equals: 2.
	self assert: theTurns first isEndedInTranscript.
	self assert: theTurns first transcriptEndText equals: 'ended'.
	self assert: theTurns first answer equals: 'Two.'.
	self assert: theTurns second isEndedInTranscript not.
	^ aTranscript
]

{ #category : 'examples - branches' }
GtLTranscriptExamples >> aPastedImageIsNotKeptForTheBranches [
	"A prompt may hold a pasted image or document, in base64 in its record. For the branches the builder keeps the record each turn, text and tool call came from, which holds no content, so a pasted image is not kept once its turn is built, although the monitor follows a conversation for as long as the workbench image runs."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-7.4 what the activity keeps of a record for its branches holds no content: no pasted image or document'>
	| anImage aBuilder |
	anImage := Dictionary new
			at: 'type' put: 'image';
			at: 'source'
				put: (Dictionary new
						at: 'type' put: 'base64';
						at: 'media_type' put: 'image/png';
						at: 'data' put: (String new: 1000000 withAll: $A);
						yourself);
			yourself.
	aBuilder := GtLAgentActivityBuilder
			on: GtLAgentActivity new
			format: #claudeCode.
	(GtLSessionEntryReader
		claudeCodeOn: (self fixtures
				fileWithRecords: {self fixtures
							record: 'user'
							uuid: 'u1'
							parent: nil
							message: {self fixtures text: 'Look at this chart.'.
									anImage}.
						self
							answerRecord: 'a1'
							parent: 'u1'
							text: 'It rises.'
							message: 'm1'})) readAll entries do: [ :each | aBuilder apply: each ].
	self assert: aBuilder activity turns first prompt equals: 'Look at this chart.'.
	self assert: aBuilder branchRecords size equals: 2.
	self
		assert: (aBuilder branchRecords allSatisfy: [ :each | each class == GtLSessionRecord ]).
	^ aBuilder
]

{ #category : 'examples - final rules' }
GtLTranscriptExamples >> aQueuedPromptStartsItsOwnTurn [
	"A prompt the user typed while the agent worked reaches Claude Code's transcript as a queued command when the agent takes it: it starts a turn of its own, and what the agent writes after it belongs to that turn."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.6 a prompt queued while the agent works starts its own turn'>
	| aTranscript theTurns |
	aTranscript := self
			readTranscriptOf: (self fixtures
					fileWithRecords: {self fixtures
								record: 'user'
								uuid: 'u1'
								parent: nil
								message: 'Look around.'.
							self
								answerRecord: 'a1'
								parent: 'u1'
								text: 'Looking.'
								message: 'm1'.
							self
								queuedRecord: 'q1'
								parent: 'a1'
								prompt: 'Also check the docs.'
								mode: 'prompt'.
							self
								answerRecord: 'a2'
								parent: 'q1'
								text: 'The docs are fine.'
								message: 'm2'}).
	theTurns := aTranscript turns.
	self
		assert: (theTurns collect: [ :each | each prompt ]) asArray
		equals: #('Look around.' 'Also check the docs.').
	self
		assert: (theTurns collect: [ :each | each texts asArray ]) asArray
		equals: #(#('Looking.') #('The docs are fine.')).
	^ aTranscript
]

{ #category : 'examples - branches' }
GtLTranscriptExamples >> aRewindIsMarkedOnceTheActivityHasReadIt [
	"The marks follow the transcript as the activity reads it. The user rewinds to before the second prompt and asks again. While the new prompt's line has no newline yet, the monitor has not read it, and nothing is marked; nor while the file grew and the activity has not read it. Once the activity has read the new turn, the turn the rewind left is marked: the marks found before are not kept."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-7.4 what is not on the latest branch is marked over the records the activity read, and found again once it read more'>
	| aFile aTranscript theMarks |
	aFile := self fixtures
			fileWithRecords: {self fixtures
						record: 'user'
						uuid: 'u1'
						parent: nil
						message: 'Write a poem.'.
					self
						answerRecord: 'a1'
						parent: 'u1'
						text: 'Roses.'
						message: 'm1'.
					self fixtures
						record: 'user'
						uuid: 'u2'
						parent: 'a1'
						message: 'Make it sad.'.
					self
						answerRecord: 'a2'
						parent: 'u2'
						text: 'Rain.'
						message: 'm2'}.
	aTranscript := self readTranscriptOf: aFile.
	theMarks := [ (aTranscript turns
			collect: [ :each | aTranscript activity latestBranchTextOf: each ]) asArray ].
	self assert: theMarks value equals: #('' '').
	aFile
		writeStreamDo: [ :aStream | 
			aStream
				setToEnd;
				nextPutAll: (self fixtures
						lineOf: (self fixtures
								record: 'user'
								uuid: 'u3'
								parent: 'a1'
								message: 'Make it happy.')) ].
	aTranscript readWith: nil maxChunks: SmallInteger maxVal.
	self assert: aTranscript turns size equals: 2.
	self assert: theMarks value equals: #('' '').
	aFile
		writeStreamDo: [ :aStream | 
			aStream
				setToEnd;
				lf;
				nextPutAll: (self fixtures
						lineOf: (self
								answerRecord: 'a3'
								parent: 'u3'
								text: 'Sun.'
								message: 'm3'));
				lf ].
	self assert: theMarks value equals: #('' '').
	aTranscript readWith: nil maxChunks: SmallInteger maxVal.
	self assert: aTranscript turns size equals: 3.
	self assert: theMarks value equals: #('' 'not on it' '').
	^ aTranscript activity
]

{ #category : 'examples - branches' }
GtLTranscriptExamples >> aRewoundTurnIsMarkedOffTheLatestBranch [
	"The user rewound the conversation to before the second prompt and asked again: Claude Code keeps the turn it left in the file. Every turn is read and shown, and the activity's Turns view marks the left one as not on the latest branch, the one Claude Code resumes."

	<gtExample>
	<return: #GtLAgentActivity>
	<gtLRequirement: 'agent-workbench/client-7.4 the activity shows every branch of a Claude Code transcript and marks what is not on the latest one'>
	| aTranscript anActivity |
	aTranscript := self
			readTranscriptOf: (self fixtures
					fileWithRecords: {self fixtures
								record: 'user'
								uuid: 'u1'
								parent: nil
								message: 'Write a poem.'.
							self
								answerRecord: 'a1'
								parent: 'u1'
								text: 'Roses.'
								message: 'm1'.
							self fixtures
								record: 'user'
								uuid: 'u2'
								parent: 'a1'
								message: 'Make it sad.'.
							self
								answerRecord: 'a2'
								parent: 'u2'
								text: 'Rain.'
								message: 'm2'.
							self fixtures
								record: 'user'
								uuid: 'u3'
								parent: 'a1'
								message: 'Make it happy.'.
							self
								answerRecord: 'a3'
								parent: 'u3'
								text: 'Sun.'
								message: 'm3'}).
	anActivity := aTranscript activity.
	self
		assert: (anActivity turns collect: [ :each | each prompt ]) asArray
		equals: #('Write a poem.' 'Make it sad.' 'Make it happy.').
	self
		assert: (anActivity turns collect: [ :each | anActivity latestBranchTextOf: each ])
				asArray
		equals: #('' 'not on it' '').
	self
		assert: (anActivity isOnLatestBranch: anActivity turns second texts first) not.
	^ anActivity
]

{ #category : 'examples - final rules' }
GtLTranscriptExamples >> aTaskNotificationEndsItsBackgroundCall [
	"An Agent call run in the background answers at once that it was launched; Claude Code delivers its end later, as a task notification queued in a later turn. The notification gives the call its final result, ends it at the notification's time, and says what Claude Code reports of the sub-agent: its tool uses, its tokens (its final context) and its duration."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-7.4 a task notification gives its background call the final result and ends it, with what Claude Code reports of the sub-agent'>
	| aTranscript aCall |
	aTranscript := self
			readTranscriptOf: (self fixtures
					fileWithRecords: {self fixtures
								record: 'user'
								uuid: 'u1'
								parent: nil
								message: 'Find the tests.'.
							self
								toolUseRecord: 'a1'
								parent: 'u1'
								call: 'call-agent'
								name: 'Agent'
								input: (Dictionary new
										at: 'description' put: 'Find';
										at: 'run_in_background' put: true;
										yourself)
								message: 'm1'.
							(self fixtures
								record: 'user'
								uuid: 'r1'
								parent: 'a1'
								message: {self fixtures toolResult: 'call-agent'})
								at: 'toolUseResult'
									put: (Dictionary new
											at: 'status' put: 'async_launched';
											at: 'agentId' put: 'agX';
											at: 'isAsync' put: true;
											yourself);
								yourself.
							self
								answerRecord: 'a2'
								parent: 'r1'
								text: 'Waiting for the agent.'
								message: 'm2'.
							self
								queuedRecord: 'q5'
								parent: 'a2'
								prompt: (self
										notificationOf: 'call-agent'
										task: 'agX'
										status: 'completed'
										result: 'Found 3 files.')
								mode: 'task-notification'}).
	aCall := aTranscript turns first toolCalls first.
	self assert: aTranscript turns size equals: 1.
	self assert: aCall resultText equals: 'Found 3 files.'.
	self assert: aCall isFailed not.
	self assert: aCall endedAt equals: '2026-12-02T08:00:05Z' asDateAndTime.
	self
		assert: aCall subagentUsageText
		equals: '5 tool uses · 1.2k tokens · 1.0 s'.
	^ aCall
]

{ #category : 'examples' }
GtLTranscriptExamples >> aWorkflowCallShowsWhichSubagentWroteEachEntry [
	"A workflow starts several sub-agents, which write in turn: the call's Sub-agent view names, for each entry, the sub-agent file that wrote it by its agent id, so two sub-agents' entries are told apart."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-7.4 the Sub-agent view of a workflow call says which sub-agent wrote each entry'>
	| aWorkflowCall theRows theAgents aView |
	aWorkflowCall := (self readTranscriptOf: self workflowSubagentFile) turns first
			toolCalls first.
	theRows := aWorkflowCall subagentEntriesByAgent.
	self assert: theRows size equals: aWorkflowCall subagentEntries size.
	theAgents := (theRows collect: [ :each | each key agentId ]) asSet.
	self
		assert: theAgents
		equals: (aWorkflowCall subagentSessions collect: [ :each | each agentId ]) asSet.
	self assert: theAgents size equals: 2.
	self
		assert: ((theRows
				select: [ :each | (each value respondsTo: #text) and: [ each value text = 'Check the docs.' ] ])
				collect: [ :each | each key agentId ]) size
		equals: 1.
	aView := aWorkflowCall gtSubagentFor: GtPhlowView empty.
	self
		assert: (aView columns collect: [ :each | each title asString ]) asArray
		equals: #('Agent' 'Time' 'Kind' 'Entry').
	^ theRows
]

{ #category : 'examples - activity' }
GtLTranscriptExamples >> activityIsBuiltFromTheEntries [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-7.4 the activity of a Claude Code transcript is built from the entries gt4llm''s session reading layer decodes: one turn per prompt, with its tool calls and its answer'>
	| aFile aTranscript anActivity |
	aFile := self fixtures fileWithRecords: self fixtures claudeRecords.
	aTranscript := (GtLTranscript on: aFile)
			reader: ((GtLSessionEntryReader claudeCodeOn: aFile)
					chunkSize: 7;
					yourself);
			yourself.
	aTranscript readWith: nil maxChunks: SmallInteger maxVal.
	anActivity := aTranscript activity.
	self assert: anActivity turns size equals: 3.
	self
		assert: (anActivity turns collect: [ :each | each prompt ]) asArray
		equals: #('Read the file.' '/review src' 'Thanks.').
	^ anActivity
]

{ #category : 'examples - sub-agents' }
GtLTranscriptExamples >> anAgentCallShowsWhatItsSubagentDid [
	"The content of a sub-agent is on the call that started it, read when it is asked for: from the sub-agent's own file (where Claude Code writes one), or from its side chain in the transcript (where it writes none). A Workflow call shows what each of its agents did, from their files in the workflow's run folder. A call whose sub-agent file is gone has none. Each is shown as a plain view of a conversation shows it, so a side chain and a file show the same kinds of entries."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-7.4 a sub-agent''s conversation is shown on the Agent, Task or Workflow call that started it, from its own files or from its side chain'>
	| theCalls anInlineCall aWorkflowCall theTexts theKinds |
	theCalls := (self readTranscriptOf: self sidecarSubagentFile) turns first
			toolCalls.
	theTexts := [ :aCall | 
		(aCall subagentEntries
			select: [ :each | (each respondsTo: #text) and: [ each text notNil ] ]
			thenCollect: [ :each | each text ]) asArray ].
	theKinds := [ :aCall | (aCall subagentEntries collect: [ :each | each kindName ]) asArray ].
	self
		assert: (theTexts value: theCalls first)
		equals: #('Count the files.' 'Counting.' 'Two.').
	self
		assert: (theKinds value: theCalls first)
		equals: #('Prompt' 'Usage' 'Answer' 'Usage' 'Answer').
	self assert: theCalls first subagentSessions size equals: 1.
	self assert: theCalls second subagentEntries isEmpty.
	anInlineCall := (self readTranscriptOf: self inlineSubagentFile) turns first
			toolCalls first.
	self
		assert: (theTexts value: anInlineCall)
		equals: #('Count the files.' 'Two.').
	self
		assert: (theKinds value: anInlineCall)
		equals: #('Prompt' 'Usage' 'Answer').
	self assert: anInlineCall subagentSessions isEmpty.
	aWorkflowCall := (self readTranscriptOf: self workflowSubagentFile) turns first
			toolCalls first.
	self assert: aWorkflowCall name equals: 'Workflow'.
	self assert: aWorkflowCall subagentSessions size equals: 2.
	self
		assert: (theTexts value: aWorkflowCall) asSortedCollection asArray
		equals: #('Check the docs.' 'Check the tests.' 'Checked.' 'Green.').
	^ theCalls first
]

{ #category : 'private' }
GtLTranscriptExamples >> answerRecord: aUuid parent: aParent text: aString message: aMessageId [
	^ (self fixtures
		record: 'assistant'
		uuid: aUuid
		parent: aParent
		message: nil)
		at: 'message'
			put: (self fixtures
					assistantMessage: aMessageId
					blocks: {self fixtures text: aString});
		yourself
]

{ #category : 'examples - reading' }
GtLTranscriptExamples >> caughtUpOnlyOnceTheChunkIsApplied [
	"After a chunk is read and before it is applied (the reader paused there), the transcript is not caught up: its title and the snapshot it would write are still the snapshot's, so session.json never gets a partial activity; once the chunk is applied it is caught up."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-12 agent-workbench/client-7.5 a transcript is caught up only once the chunk it read is applied, so the activity written to session.json is never a partial one'>
	| aFile aTranscript aReader aDone aSnapshot theDuring isPaused |
	aFile := self fixtures fileWithRecords: self fixtures claudeRecords.
	aTranscript := GtLTranscript on: aFile.
	aSnapshot := Dictionary new
			at: 'title' put: 'Snapshot title';
			yourself.
	aTranscript snapshot: aSnapshot.
	aReader := (GtLPausingSessionEntryReader claudeCodeOn: aFile)
			chunkSize: 1000000;
			yourself.
	aReader pauseOnce.
	aTranscript reader: aReader.
	aDone := Semaphore new.
	[ [ aTranscript readWith: nil maxChunks: 1000 ]
		on: Error
		do: [ :anError | nil ].
	aDone signal ]
		forkAt: Processor activePriority + 1
		named: 'GtLTranscriptExamples read paused before the apply'.
	isPaused := (aReader paused waitTimeoutMilliseconds: 5000) not.
	theDuring := {aTranscript isCaughtUp.
			aTranscript title.
			aTranscript snapshotToWrite == aSnapshot}.
	aReader resume.
	aDone waitTimeoutMilliseconds: 5000.
	self assert: isPaused.
	self
		assert: theDuring
		equals: {false.
				'Snapshot title'.
				true}.
	self assert: aTranscript isCaughtUp.
	self assert: aTranscript turns notEmpty.
	self assert: (aTranscript snapshotToWrite == aSnapshot) not.
	^ aTranscript
]

{ #category : 'examples - activity' }
GtLTranscriptExamples >> claudeCodeTranscriptOfTheRealShape [
	"A transcript of the shape Claude Code writes, with request records, parallel tool calls, a background Agent call and a background command, a queued prompt, task notifications, a retried answer, a turn duration and a compaction. The queued prompt is a turn of its own, which its turn_duration ends; the task notifications give their calls the final result (the background command failed) and are no prompts, nor is the compaction summary; the retried answer is the one text off the latest branch."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-7.4 the activity of a Claude Code transcript of the shape it writes follows the final rules'>
	| anActivity theTurns theCalls |
	anActivity := (self
			readTranscriptOf: (self fixtures fileWithRecords: self fixtures realShapeRecords))
			activity.
	theTurns := anActivity turns.
	self
		assert: (theTurns collect: [ :each | each prompt ]) asArray
		equals: #('Look around.' 'Also check the docs.' 'Go on.').
	theCalls := theTurns first toolCalls.
	self
		assert: (theCalls collect: [ :each | each id ]) asArray
		equals: #('t1' 't2' 'call-agent' 'call-bash').
	self
		assert: (theCalls detect: [ :each | each id = 'call-agent' ]) resultText
		equals: 'Found 3 files.'.
	self assert: (theCalls detect: [ :each | each id = 'call-bash' ]) isFailed.
	self assert: theTurns second isEndedInTranscript.
	self
		assert: (theTurns collect: [ :each | anActivity latestBranchTextOf: each ]) asArray
		equals: #('' '1 text not on it' '').
	^ anActivity
]

{ #category : 'examples - activity' }
GtLTranscriptExamples >> codexRolloutOfTheRealShape [
	"A rollout written as Codex writes them: a reasoning item is a thought, not an answer, and the records the workbench does not show (world_state, token_usage_record) are still counted."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-7.4 the activity of a Codex rollout is built from the entries of gt4llm''s Codex decoder'>
	| aFile aTranscript |
	aFile := self fixtures fileWithRecords: self fixtures codexRealShapeRecords.
	aTranscript := (GtLTranscript on: aFile)
			reader: (GtLSessionEntryReader codexOn: aFile);
			yourself.
	aTranscript readWith: GtLCodexAgentKind new maxChunks: SmallInteger maxVal.
	self assert: aTranscript turns size equals: 1.
	self assert: aTranscript turns first toolCalls size equals: 2.
	self assert: aTranscript turns first texts asArray equals: #('Two files.').
	self
		assert: aTranscript activity recordCount
		equals: self fixtures codexRealShapeRecords size.
	^ aTranscript
]

{ #category : 'private' }
GtLTranscriptExamples >> countsInput: anInput output: anOutput [
	"Token counts of one model as sortedCounts: gives them: the keys of the activity and of the layer, sorted."

	^ {'cacheCreation' -> 0.
		'cacheRead' -> 0.
		'input' -> anInput.
		'output' -> anOutput}
]

{ #category : 'fixtures' }
GtLTranscriptExamples >> fixtures [
	"The layer's session fixtures, used, not inherited: no workbench class names a layer class in its definition."

	^ GtLSessionFixtures new
]

{ #category : 'examples - transcript' }
GtLTranscriptExamples >> goneFileKeepsItsSnapshot [
	"A transcript whose file is gone never catches up, so the snapshot a workbench image persisted stays its title and what it writes."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.10 a conversation whose transcript file is gone keeps the activity the workbench image persisted'>
	| aFile aTranscript aSnapshot |
	aFile := self fixtures fileWithRecords: self fixtures claudeRecords.
	aSnapshot := Dictionary new
			at: 'title' put: 'Persisted title';
			yourself.
	aTranscript := GtLTranscript on: aFile.
	aTranscript snapshot: aSnapshot.
	self assert: aTranscript isCatchingUp.
	self assert: aTranscript snapshotToWrite == aSnapshot.
	self assert: aTranscript title equals: 'Persisted title'.
	aTranscript readWith: nil maxChunks: 100.
	self assert: aTranscript isCaughtUp.
	self assert: aTranscript isCatchingUp not.
	self assert: aTranscript snapshotToWrite ~~ aSnapshot.
	aFile delete.
	self assert: aTranscript isCaughtUp not.
	self assert: aTranscript title equals: 'Persisted title'.
	self assert: aTranscript progressText equals: 'the file does not exist (yet)'.
	^ aTranscript
]

{ #category : 'private' }
GtLTranscriptExamples >> inlineSubagentFile [
	"A transcript of an older Claude Code: the sub-agent of a Task call wrote its records into it, as a side chain, with its own request."

	^ self fixtures
		fileWithRecords: {self fixtures
					record: 'user'
					uuid: 'u1'
					parent: nil
					message: 'Delegate.'.
				self
					toolUseRecord: 'a1'
					parent: 'u1'
					call: 'task1'
					name: 'Task'
					input: (Dictionary new
							at: 'description' put: 'Count';
							at: 'prompt' put: 'Count the files.';
							yourself)
					message: 'm1'.
				self
					sideChain: (self fixtures
							record: 'user'
							uuid: 'v1'
							parent: nil
							message: 'Count the files.').
				self
					sideChain: (self
							answerRecord: 'v2'
							parent: 'v1'
							text: 'Two.'
							message: 'm2').
				(self fixtures
					record: 'user'
					uuid: 'r1'
					parent: 'a1'
					message: {self fixtures toolResult: 'task1'})
					at: 'toolUseResult'
						put: (Dictionary new
								at: 'agentId' put: 'ag1';
								at: 'status' put: 'completed';
								yourself);
					yourself}
]

{ #category : 'private' }
GtLTranscriptExamples >> notificationOf: aCallId task: aTaskId status: aStatus result: aString [
	^ '<task-notification>' , String lf , '<task-id>' , aTaskId , '</task-id>'
		, String lf , '<tool-use-id>' , aCallId , '</tool-use-id>' , String lf
		, '<status>' , aStatus , '</status>' , String lf , '<summary>Agent "Find" '
		, aStatus , '</summary>' , String lf , '<result>' , aString , '</result>'
		, String lf
		, '<usage><subagent_tokens>1234</subagent_tokens><tool_uses>5</tool_uses><duration_ms>999</duration_ms></usage>'
		, String lf , '</task-notification>'
]

{ #category : 'examples - branches' }
GtLTranscriptExamples >> parallelToolCallsLeaveNothingOffTheLatestBranch [
	"Parallel tool calls look like forks in the file and are none. Claude Code writes one record per tool use of an answer, and hangs each result off its own call (the layer's fixture), or the next result off the first, which leaves the second call's record off the chain of parents. Neither marks a turn, a text or a tool call as off the latest branch."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-7.4 parallel tool calls are no branch: the activity marks nothing of them as off the latest branch'>
	| theTranscripts |
	theTranscripts := {self fixtures claudeRecords.
			{self fixtures
					record: 'user'
					uuid: 'u1'
					parent: nil
					message: 'Read both files.'.
				self
					toolUseRecord: 'a1'
					parent: 'u1'
					call: 't1'
					name: 'Read'
					input: Dictionary new
					message: 'm1'.
				self
					toolUseRecord: 'a2'
					parent: 'a1'
					call: 't2'
					name: 'Read'
					input: Dictionary new
					message: 'm1'.
				self fixtures
					record: 'user'
					uuid: 'r1'
					parent: 'a1'
					message: {self fixtures toolResult: 't1'}.
				self fixtures
					record: 'user'
					uuid: 'r2'
					parent: 'r1'
					message: {self fixtures toolResult: 't2'}.
				self
					answerRecord: 'a3'
					parent: 'r2'
					text: 'Both read.'
					message: 'm2'}}
			collect: [ :theRecords | self readTranscriptOf: (self fixtures fileWithRecords: theRecords) ].
	theTranscripts
		do: [ :aTranscript | 
			self
				assert: (aTranscript turns first toolCalls collect: [ :each | each id ]) asArray
				equals: #('t1' 't2').
			self assert: aTranscript objectsOffTheLatestBranch isEmpty.
			self
				assert: (aTranscript turns
						allSatisfy: [ :each | (aTranscript activity latestBranchTextOf: each) isEmpty ]) ].
	^ theTranscripts
]

{ #category : 'private' }
GtLTranscriptExamples >> queuedRecord: aUuid parent: aParent prompt: aString mode: aMode [
	^ (self fixtures
		record: 'attachment'
		uuid: aUuid
		parent: aParent
		message: nil)
		at: 'attachment'
			put: (Dictionary new
					at: 'type' put: 'queued_command';
					at: 'commandMode' put: aMode;
					at: 'prompt' put: aString;
					yourself);
		yourself
]

{ #category : 'examples - reading' }
GtLTranscriptExamples >> readDecodesOutsideTheLock [
	"While a read is paused between reading and decoding a chunk and applying it, another process (a chat) gets the transcript's lock at once: the reading and decoding happen outside the lock, and only the apply takes it."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-12 agent-workbench/client-7.5 a transcript reads and decodes its file outside its lock, so a chat waits for one apply at most'>
	| aFile aTranscript aReader aDone aGot isPaused hasGotTheLock |
	aFile := self fixtures fileWithRecords: self fixtures claudeRecords.
	aTranscript := GtLTranscript on: aFile.
	aReader := (GtLPausingSessionEntryReader claudeCodeOn: aFile)
			chunkSize: 1000000;
			yourself.
	aReader pauseOnce.
	aTranscript reader: aReader.
	aDone := Semaphore new.
	aGot := Semaphore new.
	[ [ aTranscript readWith: nil maxChunks: 1000 ]
		on: Error
		do: [ :anError | nil ].
	aDone signal ]
		forkAt: Processor activePriority + 1
		named: 'GtLTranscriptExamples read paused before the apply'.
	isPaused := (aReader paused waitTimeoutMilliseconds: 5000) not.
	[ aTranscript critical: [ nil ].
	aGot signal ]
		forkAt: Processor activePriority + 1
		named: 'GtLTranscriptExamples chat taking the lock'.
	[ hasGotTheLock := (aGot waitTimeoutMilliseconds: 1000) not ]
		ensure: [ aReader resume.
			aDone waitTimeoutMilliseconds: 5000 ].
	self assert: isPaused.
	self assert: hasGotTheLock.
	self assert: aTranscript turns notEmpty.
	^ aTranscript
]

{ #category : 'private' }
GtLTranscriptExamples >> readTranscriptOf: aFile [
	| aTranscript |
	aTranscript := GtLTranscript on: aFile.
	aTranscript readWith: nil maxChunks: SmallInteger maxVal.
	^ aTranscript
]

{ #category : 'examples - reading' }
GtLTranscriptExamples >> readingWhileHoldingTheLockIsRefused [
	"A read takes the read mutex, then the lock for each apply. A process that holds the lock and reads could wait for the monitor's read while the monitor waits for the lock, so that read is refused at once instead."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-12 a transcript is never read while its lock is held, so a Chat and the monitor never wait for each other'>
	| aTranscript aRefusal |
	aTranscript := GtLTranscript
			on: (self fixtures fileWithRecords: self fixtures claudeRecords).
	aTranscript
		critical: [ aRefusal := [ aTranscript readWith: nil maxChunks: 10.
				nil ] on: Error do: [ :anError | anError messageText ] ].
	self assert: (aRefusal includesSubstring: 'never read while its lock is held').
	self assert: (aTranscript readWith: nil maxChunks: 1000).
	^ aTranscript
]

{ #category : 'private' }
GtLTranscriptExamples >> sideChain: aRecord [
	^ aRecord
		at: 'isSidechain' put: true;
		at: 'agentId' put: 'ag1';
		yourself
]

{ #category : 'examples - activity' }
GtLTranscriptExamples >> sideChainIsSubagentContentNeverAPrompt [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-7.4 a sub-agent''s records in the main transcript (a side chain) are the content of its Task call, never a prompt of the conversation'>
	| aContent aBuilder |
	aContent := (GtLSessionEntryReader
			claudeCodeOn: (self fixtures
					fileWithRecords: {self fixtures
								record: 'user'
								uuid: 'u1'
								parent: nil
								message: 'Delegate.'.
							(self fixtures
								record: 'assistant'
								uuid: 'a1'
								parent: 'u1'
								message: nil)
								at: 'message'
									put: (self fixtures
											assistantMessage: 'm1'
											blocks: {self fixtures toolUse: 'task1' name: 'Task'});
								yourself.
							(self fixtures
								record: 'user'
								uuid: 'v1'
								parent: nil
								message: 'Count the files.')
								at: 'isSidechain' put: true;
								at: 'agentId' put: 'ag1';
								yourself.
							((self fixtures
								record: 'assistant'
								uuid: 'v2'
								parent: 'v1'
								message: nil)
								at: 'message'
									put: (self fixtures assistantMessage: 'm2' blocks: {self fixtures text: 'Two.'});
								yourself)
								at: 'isSidechain' put: true;
								at: 'agentId' put: 'ag1';
								yourself.
							(self fixtures
								record: 'user'
								uuid: 'r1'
								parent: 'a1'
								message: {self fixtures toolResult: 'task1'})
								at: 'toolUseResult'
									put: (Dictionary new
											at: 'agentId' put: 'ag1';
											at: 'status' put: 'completed';
											yourself);
								yourself})) readAll.
	self assert: aContent subagentIds asArray equals: #('ag1').
	self assert: (aContent subagentEntriesOfCall: 'task1') size equals: 4.
	aBuilder := GtLAgentActivityBuilder
			on: GtLAgentActivity new
			format: #claudeCode.
	aContent entries do: [ :each | aBuilder apply: each ].
	self assert: aBuilder activity turns size equals: 1.
	self assert: aBuilder activity turns first prompt equals: 'Delegate.'.
	self
		assert: aBuilder activity turns first toolCalls first resultText
		equals: 'done'.
	^ aBuilder activity
]

{ #category : 'private' }
GtLTranscriptExamples >> sidecarSubagentFile [
	"A transcript of a Claude Code that writes sub-agent files, in its project folder: two Agent calls run in the foreground, whose results say what Claude Code reports of each sub-agent. The first sub-agent's file is there, with two requests of its own; the second's is gone, as Claude Code deletes them after its cleanup period."

	| aFolder aFile theSubagents |
	aFolder := FileSystem memory root / 'projects' / '-tmp-p'.
	aFolder ensureCreateDirectory.
	aFile := aFolder / 's.jsonl'.
	aFile
		writeStreamDo: [ :aStream | 
			{self fixtures
					record: 'user'
					uuid: 'u1'
					parent: nil
					message: 'Delegate twice.'.
				self
					toolUseRecord: 'a1'
					parent: 'u1'
					call: 'call-1'
					name: 'Agent'
					input: (Dictionary new
							at: 'description' put: 'Count';
							yourself)
					message: 'm1'.
				self
					subagentResultRecord: 'r1'
					parent: 'a1'
					call: 'call-1'
					agent: 'ag1'.
				self
					toolUseRecord: 'a2'
					parent: 'r1'
					call: 'call-2'
					name: 'Agent'
					input: (Dictionary new
							at: 'description' put: 'List';
							yourself)
					message: 'm2'.
				self
					subagentResultRecord: 'r2'
					parent: 'a2'
					call: 'call-2'
					agent: 'ag2'}
				do: [ :each | 
					aStream
						nextPutAll: (self fixtures lineOf: each);
						lf ] ].
	theSubagents := (aFolder / 's' / 'subagents') ensureCreateDirectory.
	theSubagents / 'agent-ag1.jsonl'
		writeStreamDo: [ :aStream | 
			{self
					sideChain: (self fixtures
							record: 'user'
							uuid: 'v1'
							parent: nil
							message: 'Count the files.').
				self
					sideChain: (self
							answerRecord: 'v2'
							parent: 'v1'
							text: 'Counting.'
							message: 'n1').
				self
					sideChain: (self
							answerRecord: 'v3'
							parent: 'v2'
							text: 'Two.'
							message: 'n2')}
				do: [ :each | 
					aStream
						nextPutAll: (self fixtures lineOf: each);
						lf ] ].
	theSubagents / 'agent-ag1.meta.json'
		writeStreamDo: [ :aStream | 
			aStream
				nextPutAll: '{"toolUseId":"call-1","agentType":"general-purpose","description":"Count"}' ].
	^ aFile
]

{ #category : 'private' }
GtLTranscriptExamples >> sortedCounts: aDictionary [
	^ (aDictionary associations asSortedCollection: [ :a :b | a key <= b key ])
		asArray
]

{ #category : 'private' }
GtLTranscriptExamples >> subagentResultRecord: aUuid parent: aParent call: aCallId agent: anAgentId [
	^ (self fixtures
		record: 'user'
		uuid: aUuid
		parent: aParent
		message: {self fixtures toolResult: aCallId})
		at: 'toolUseResult'
			put: (Dictionary new
					at: 'status' put: 'completed';
					at: 'agentId' put: anAgentId;
					at: 'totalTokens' put: 4321;
					at: 'totalToolUseCount' put: 3;
					at: 'totalDurationMs' put: 2500;
					yourself);
		yourself
]

{ #category : 'examples - sub-agents' }
GtLTranscriptExamples >> subagentTokensAreCountedApartAsClaudeCodeDoes [
	"Claude Code counts a sub-agent apart: the main transcript holds only the main conversation's requests, each sub-agent file its own. The activity's tokens are the main conversation's (two requests); the total with sub-agents adds every sub-agent file's own requests, as Claude Code's session totals do, and says how many calls are not counted because their file is gone. Each call shows Claude Code's line for its sub-agent, whose tokens are its final context and are never added up."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-7.4 the sub-agents'' tokens are counted apart from the main conversation''s, with a total that includes them and the number of calls whose file is gone, as Claude Code reports them'>
	| aTranscript theCalls |
	aTranscript := self readTranscriptOf: self sidecarSubagentFile.
	theCalls := aTranscript turns first toolCalls.
	self
		assert: (self sortedCounts: (aTranscript activity tokensByModel at: 'claude-test'))
		equals: (self countsInput: 6 output: 14).
	self
		assert: (self sortedCounts: (aTranscript tokensByModelWithSubagents at: 'claude-test'))
		equals: (self countsInput: 12 output: 28).
	self
		assert: (aTranscript subagentCallsWithoutSidecar collect: [ :each | each toolUseId ])
				asArray
		equals: #('call-2').
	self
		assert: (theCalls collect: [ :each | each subagentUsageText ]) asArray
		equals: #('3 tool uses · 4.3k tokens · 2.5 s' '3 tool uses · 4.3k tokens · 2.5 s').
	self
		assert: (aTranscript activity tokensWithSubagentsRows collect: [ :each | each key ])
				asArray
		equals: #('claude-test' 'not counted: 1 sub-agent call whose file is gone').
	^ aTranscript
]

{ #category : 'examples - sub-agents' }
GtLTranscriptExamples >> subagentUsageIsRoundedBeforeItsUnit [
	"Claude Code's line for a sub-agent rounds a count or a duration before it chooses the unit: 999 950 tokens are 1.0M, and 59 960 ms are 1 min. A part that is no number is not known, and a result whose tokens are no number gives its call no line."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-7.4 each sub-agent call shows Claude Code''s line for its sub-agent, rounded before its unit is chosen'>
	| aUsage aResult aTranscript |
	aUsage := GtLSubagentUsage
			toolUses: 2
			tokens: 999950
			durationMs: 59960.
	self assert: aUsage printString equals: '2 tool uses · 1.0M tokens · 1 min'.
	self
		assert: (GtLSubagentUsage
				toolUses: 1
				tokens: 999949
				durationMs: 59940) printString
		equals: '1 tool use · 999.9k tokens · 59.9 s'.
	self
		assert: (GtLSubagentUsage
				toolUses: 3
				tokens: 'many'
				durationMs: 133000) printString
		equals: '3 tool uses · 2 min 13 s'.
	aResult := self
			subagentResultRecord: 'r1'
			parent: 'a1'
			call: 'call-1'
			agent: 'ag1'.
	(aResult at: 'toolUseResult') at: 'totalTokens' put: 'many'.
	aTranscript := self
			readTranscriptOf: (self fixtures
					fileWithRecords: {self fixtures
								record: 'user'
								uuid: 'u1'
								parent: nil
								message: 'Delegate.'.
							self
								toolUseRecord: 'a1'
								parent: 'u1'
								call: 'call-1'
								name: 'Agent'
								input: (Dictionary new
										at: 'description' put: 'Count';
										yourself)
								message: 'm1'.
							aResult}).
	self
		assert: aTranscript turns first toolCalls first subagentUsageText
		equals: ''.
	^ aUsage
]

{ #category : 'examples - final rules' }
GtLTranscriptExamples >> subagentUsageStaysOutOfTheMainConversation [
	"Older Claude Code wrote a sub-agent's requests into the main transcript, as a side chain. Their usage is the sub-agent's, not the main conversation's: the activity's tokens and context are the main conversation's own requests, as Claude Code counts them, and the total with sub-agents adds the side chain."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-7.4 the activity''s tokens and context are the main conversation''s; a sub-agent''s are counted apart, in the total with sub-agents'>
	| aTranscript anActivity |
	aTranscript := self readTranscriptOf: self inlineSubagentFile.
	anActivity := aTranscript activity.
	self
		assert: ((anActivity tokensByModel at: 'claude-test') at: 'output')
		equals: 7.
	self assert: anActivity totalTokens equals: 10.
	self assert: anActivity contextSize equals: 3.
	self
		assert: ((aTranscript tokensByModelWithSubagents at: 'claude-test') at: 'output')
		equals: 14.
	self assert: aTranscript subagentCallsWithoutSidecar isEmpty.
	^ anActivity
]

{ #category : 'private' }
GtLTranscriptExamples >> toolUseRecord: aUuid parent: aParent call: aCallId name: aName input: anInput message: aMessageId [
	^ (self fixtures
		record: 'assistant'
		uuid: aUuid
		parent: aParent
		message: nil)
		at: 'message'
			put: (self fixtures
					assistantMessage: aMessageId
					blocks: {(self fixtures toolUse: aCallId name: aName)
								at: 'input' put: anInput;
								yourself});
		yourself
]

{ #category : 'examples - transcript' }
GtLTranscriptExamples >> transcriptAnnouncesARestartWhenTheFileIsReplaced [
	"A file replaced by a shorter one is read again from its start: the activity is rebuilt and the one announcement says isRestart, so a view drops what it showed."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-7.5 a transcript file that was replaced by a shorter one is read again from its start, and its announcement says so'>
	| aFile aTranscript theAnnouncements |
	aFile := self fixtures fileWithRecords: self fixtures claudeRecords.
	aTranscript := GtLTranscript on: aFile.
	theAnnouncements := OrderedCollection new.
	aTranscript announcer
		when: GtLTranscriptRead
		do: [ :each | theAnnouncements add: each ]
		for: self.
	aTranscript readWith: nil maxChunks: 10.
	self assert: aTranscript activity turns size equals: 3.
	aFile ensureDelete.
	aFile
		writeStreamDo: [ :aStream | 
			(self fixtures claudeRecords first: 3)
				do: [ :each | 
					aStream
						nextPutAll: (self fixtures lineOf: each);
						lf ] ].
	self assert: (aTranscript readWith: nil maxChunks: 10).
	self
		assert: (theAnnouncements collect: [ :each | each isRestart ]) asArray
		equals: #(false true).
	self assert: aTranscript activity turns size equals: 1.
	^ aTranscript
]

{ #category : 'examples - transcript' }
GtLTranscriptExamples >> transcriptFollowsTheGrowingFileKeepingItsTurns [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-7.5 a growing transcript is read from where the last read ended: its turns stay the same objects and only appended records are applied'>
	| aFile aTranscript aFirstTurn theAnnouncements |
	aFile := self fixtures fileWithRecords: (self fixtures claudeRecords first: 7).
	aTranscript := GtLTranscript on: aFile.
	theAnnouncements := OrderedCollection new.
	aTranscript announcer
		when: GtLTranscriptRead
		do: [ :each | theAnnouncements add: each ]
		for: self.
	self assert: (aTranscript readWith: nil maxChunks: 2).
	aFirstTurn := aTranscript activity turns first.
	self assert: aTranscript activity turns size equals: 1.
	aFile
		writeStreamDo: [ :aStream | 
			aStream setToEnd.
			(self fixtures claudeRecords allButFirst: 7)
				do: [ :each | 
					aStream
						nextPutAll: (self fixtures lineOf: each);
						lf ] ].
	self assert: (aTranscript readWith: nil maxChunks: 2).
	self assert: (aTranscript readWith: nil maxChunks: 2) not.
	self assert: aTranscript activity turns size equals: 3.
	self assert: aTranscript activity turns first == aFirstTurn.
	self assert: theAnnouncements size equals: 2.
	^ aTranscript
]

{ #category : 'examples - transcript' }
GtLTranscriptExamples >> transcriptWithoutAFileYet [
	"A conversation whose id is not known yet has a transcript without a file: it reads nothing, writes no snapshot of its own, and says so."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.10 a conversation whose transcript file is not known yet reads nothing and writes no activity of its own'>
	| aTranscript |
	aTranscript := GtLTranscript on: nil.
	self assert: (aTranscript readWith: nil maxChunks: 10) not.
	self assert: aTranscript isCaughtUp not.
	self assert: aTranscript snapshotToWrite isNil.
	self assert: aTranscript progressText equals: 'no transcript file yet'.
	self assert: aTranscript exists not.
	self assert: aTranscript readAmountText equals: '0 B of 0 B'.
	^ aTranscript
]

{ #category : 'examples - reading' }
GtLTranscriptExamples >> twoReadersReadEachRecordOnce [
	"Reads run outside the transcript's lock. When a read stops inside the reader (preempted after reading a chunk, before applying it) and a second read comes, the second waits, so the Chat shows the turns of one read in order."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-12 two reads of one transcript run one after the other, so each record is applied once and in order'>
	| aFile aReference aTranscript aReader aDone theProblems |
	aFile := self fixtures fileWithRecords: self fixtures claudeRecords.
	aReference := self readTranscriptOf: aFile.
	aTranscript := GtLTranscript on: aFile.
	aReader := (GtLPausingSessionEntryReader claudeCodeOn: aFile)
			chunkSize: 200;
			yourself.
	aReader pauseOnce.
	aTranscript reader: aReader.
	aDone := Semaphore new.
	theProblems := OrderedCollection new.
	[ [ aTranscript readWith: nil maxChunks: 1000 ]
		on: Error
		do: [ :anError | theProblems add: anError printString ].
	aDone signal ]
		forkAt: Processor activePriority + 1
		named: 'GtLTranscriptExamples first reader'.
	self assert: (aReader paused waitTimeoutMilliseconds: 5000) not.
	[ [ aTranscript readWith: nil maxChunks: 1000 ]
		on: Error
		do: [ :anError | theProblems add: anError printString ].
	aDone signal ]
		forkAt: Processor activePriority + 1
		named: 'GtLTranscriptExamples second reader'.
	aReader resume.
	self assert: (aDone waitTimeoutMilliseconds: 5000) not.
	self assert: (aDone waitTimeoutMilliseconds: 5000) not.
	self assert: theProblems isEmpty.
	self
		assert: (aTranscript turns collect: [ :each | each prompt ]) asArray
		equals: (aReference turns collect: [ :each | each prompt ]) asArray.
	self
		assert: (aTranscript turns collect: [ :each | each texts asArray ]) asArray
		equals: (aReference turns collect: [ :each | each texts asArray ]) asArray.
	self
		assert: aTranscript activity recordCount
		equals: aReference activity recordCount.
	^ aTranscript
]

{ #category : 'private' }
GtLTranscriptExamples >> workflowSubagentFile [
	"A transcript of Claude Code with a Workflow call: its result names the workflow's run, and the run's two agents wrote their files in the run's folder, whose meta names no call."

	| aFolder aFile aRun |
	aFolder := FileSystem memory root / 'projects' / '-tmp-w'.
	aFolder ensureCreateDirectory.
	aFile := aFolder / 's.jsonl'.
	aFile
		writeStreamDo: [ :aStream | 
			{self fixtures
					record: 'user'
					uuid: 'u1'
					parent: nil
					message: 'Run the checks.'.
				self
					toolUseRecord: 'a1'
					parent: 'u1'
					call: 'w1'
					name: 'Workflow'
					input: (Dictionary new
							at: 'description' put: 'Checks';
							yourself)
					message: 'm1'.
				(self fixtures
					record: 'user'
					uuid: 'r1'
					parent: 'a1'
					message: {self fixtures toolResult: 'w1'})
					at: 'toolUseResult'
						put: (Dictionary new
								at: 'taskId' put: 'run1';
								at: 'status' put: 'completed';
								yourself);
					yourself}
				do: [ :each | 
					aStream
						nextPutAll: (self fixtures lineOf: each);
						lf ] ].
	aRun := (aFolder / 's' / 'subagents' / 'workflows' / 'run1')
			ensureCreateDirectory.
	{'wa' -> #('Check the docs.' 'Checked.').
		'wb' -> #('Check the tests.' 'Green.')}
		do: [ :anAgent | 
			aRun / ('agent-' , anAgent key , '.jsonl')
				writeStreamDo: [ :aStream | 
					{(self
							sideChain: (self fixtures
									record: 'user'
									uuid: anAgent key , '1'
									parent: nil
									message: anAgent value first))
							at: 'agentId' put: anAgent key;
							yourself.
						(self
							sideChain: (self
									answerRecord: anAgent key , '2'
									parent: anAgent key , '1'
									text: anAgent value second
									message: anAgent key , 'm'))
							at: 'agentId' put: anAgent key;
							yourself}
						do: [ :each | 
							aStream
								nextPutAll: (self fixtures lineOf: each);
								lf ] ].
			aRun / ('agent-' , anAgent key , '.meta.json')
				writeStreamDo: [ :aStream | 
					aStream
						nextPutAll: '{"agentType":"workflow","description":"' , anAgent value first , '"}' ] ].
	^ aFile
]
