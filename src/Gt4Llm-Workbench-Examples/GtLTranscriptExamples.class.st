"
I test how a transcript is read, through gt4llm's session reading layer, into the activity of a conversation.

My examples use small fixture files in a memory file system, and no agent runs. They cover:
- the chat and the activity: the transcript's chat grows with the entries of a Claude Code transcript and of a Codex rollout of the shapes the agents write ({{gtMethod:GtLTranscriptExamples>>#chatIsBuiltFromTheEntries}}, {{gtMethod:GtLTranscriptExamples>>#claudeCodeTranscriptOfTheRealShape}}), and a {{gtClass:GtLAgentActivityBuilder}} keeps their facts, no content ({{gtMethod:GtLTranscriptExamples>>#theActivityKeepsNoContentOfTheRecords}})
- the chat's rules as the workbench reads them: a queued prompt starts its own turn, turn_duration ends a turn, and a task notification ends its background call ({{gtMethod:GtLTranscriptExamples>>#aQueuedPromptStartsItsOwnTurn}})
- subagents: their tokens count apart from the main conversation's, as Claude Code counts them, and each call has Claude Code's line for its subagent ({{gtMethod:GtLTranscriptExamples>>#subagentTokensAreCountedApartAsClaudeCodeDoes}}); an Agent, Task or Workflow call shows what its subagents did ({{gtMethod:GtLTranscriptExamples>>#anAgentCallShowsWhatItsSubagentDid}}), and a workflow's entries say which subagent wrote each ({{gtMethod:GtLTranscriptExamples>>#aWorkflowCallShowsWhichSubagentWroteEachEntry}})
- branches: what a rewind or a retry left is a left branch of the chat, and parallel tool calls are not ({{gtMethod:GtLTranscriptExamples>>#aRewoundTurnIsLeftOffTheLatestBranch}})
- the {{gtClass:GtLTranscript}} itself: it follows a growing file, reads a replaced file again from its start, and keeps its persisted snapshot until it has caught up ({{gtMethod:GtLTranscriptExamples>>#transcriptFollowsTheGrowingFileKeepingItsTurns}})
- its lock: it reads and decodes outside the lock, one read at a time, and refuses a read from a process that holds the lock

The files are made from gt4llm's session fixtures ({{gtClass:GtLSessionFixtures}}). I use the fixtures without inheriting from them, so that no class definition of the workbench names a class of the layer.

{{gtExample:GtLTranscriptExamples>>#subagentTokensAreCountedApartAsClaudeCodeDoes|codeExpanded=false|previewExpanded=true|previewHeight=250}}

{{gtExample:GtLTranscriptExamples>>#aRewoundTurnIsLeftOffTheLatestBranch|codeExpanded=false|previewExpanded=true|previewShow=#gtTurnsFor:|previewHeight=200}}
"
Class {
	#name : 'GtLTranscriptExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Agent',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Agent'
}

{ #category : 'examples - chat' }
GtLTranscriptExamples >> aChatAskedForAfterAReadIsMadeInTheBackground [
	"The chat of a transcript that read part of its file, asked for the way the UI process asks (GtLTranscriptChat>>#chatWhileItIsMade), is not made in the asking process: an empty chat with the run stands for it, whose run says that the file is read for it, while a background process catches up with the transcript's reader; then the chat holds what the chat of the whole file holds, the transcript announces it, and its next read counts it as a read, so the monitor shows it. No monitor is needed for the chat to be made."

	<gtExample>
	<return: #GtLTranscript>
	| aFixtures theRecords aFile aTranscript aRun aStandIn aDeadline theReads aWhole |
	aFixtures := GtLSessionChatFixtures new.
	theRecords := aFixtures largeClaudeRecordsOfTurns: 60 callsPerTurn: 3.
	aFile := aFixtures fileWithRecords: theRecords.
	aTranscript := GtLTranscript on: aFile.
	[ aTranscript readWith: nil maxChunks: 1000 ] whileTrue.
	aRun := GtLSessionChatRun new.
	aTranscript chatRun: aRun.
	theReads := OrderedCollection new.
	aTranscript announcer
		when: GtLTranscriptRead
		do: [ :anAnnouncement | theReads add: anAnnouncement ]
		for: self.
	aStandIn := aTranscript transcriptChat chatWhileItIsMade.
	self assert: (aStandIn turns isEmpty or: [ aStandIn == aTranscript liveChat ]).
	self assert: aStandIn run == aRun.
	aDeadline := DateAndTime now + 20 seconds.
	[ aTranscript isMakingItsChat and: [ DateAndTime now < aDeadline ] ]
		whileTrue: [ (Delay forMilliseconds: 20) wait ].
	self assert: aTranscript isMakingItsChat not.
	self assert: aTranscript transcriptChat buildError isNil.
	aWhole := GtLSessionChat
			on: (GtLSessionEntryReader claudeCodeOn: aFile) readAll.
	self assert: aTranscript liveChat notNil.
	self assert: aTranscript liveChat turns size equals: aWhole turns size.
	self assert: aTranscript liveChat run == aRun.
	self assert: theReads size equals: 1.
	self assert: aTranscript transcriptChat noteRead.
	self assert: aTranscript transcriptChat noteRead not.
	self
		assert: aTranscript transcriptChat chatWhileItIsMade == aTranscript liveChat.
	^ aTranscript
]

{ #category : 'examples' }
GtLTranscriptExamples >> aChatIsAnnouncedOnlyWhenItIsMade [
	"The transcript announces its chat when the chat is made (GtLTranscriptChat>>#finish:), and not when an asker finishes after the chat was made already: the views of its work session refresh once."

	<gtExample>
	<return: #GtLTranscript>
	| aTranscript theAnnouncements |
	aTranscript := self
			readTranscriptOf: (self fixtures fileWithRecords: self fixtures claudeRecords).
	theAnnouncements := OrderedCollection new.
	aTranscript announcer
		when: GtLTranscriptRead
		do: [ :each | theAnnouncements add: each ]
		for: self.
	aTranscript transcriptChat reset.
	self assert: aTranscript chat notNil.
	self assert: theAnnouncements size equals: 1.
	aTranscript transcriptChat make.
	self assert: theAnnouncements size equals: 1.
	aTranscript announcer unsubscribe: self.
	^ aTranscript
]

{ #category : 'examples - chat' }
GtLTranscriptExamples >> aChatMadeOutsideTheUiProcessReadsTheFileWithoutTheReadingMutex [
	"A chat made in the asking process (GtLTranscriptChat>>#make) reads what the transcript read before it takes the transcript's reading mutex (catchUp:), so that the transcript's next read does not wait for the catch-up; finish: then reads only what came since."

	<gtExample>
	<return: #GtLTranscript>
	| aFixtures aTranscript aHolder aChat |
	aFixtures := GtLSessionChatFixtures new.
	aTranscript := GtLTranscript
			on: (aFixtures
					fileWithRecords: (aFixtures largeClaudeRecordsOfTurns: 40 callsPerTurn: 3)).
	[ aTranscript readWith: nil maxChunks: 1000 ] whileTrue.
	aHolder := GtLTranscriptChat on: aTranscript.
	aChat := aHolder newChat.
	aHolder catchUp: aChat.
	self assert: aChat readOffset equals: aTranscript readerOffset.
	self assert: aChat turns size equals: 40.
	aHolder finish: aChat.
	self assert: aHolder liveChat == aChat.
	self assert: aHolder liveChat turns size equals: 40.
	^ aTranscript
]

{ #category : 'examples - chat' }
GtLTranscriptExamples >> aChatWhoseBuildFailsSaysSoAndIsNotBuiltAgainWithoutEnd [
	"A chat whose background build fails is not retried on every ask: after buildFailuresLimit failures no build starts until the transcript reads its file again, and the Chat's notice says what went wrong (GtLWorkSessionChatRun>>#noticeIn:)."

	<gtExample>
	<return: #GtLTranscript>
	| aFixtures aFile aTranscript aHolder aWait |
	aFixtures := GtLSessionChatFixtures new.
	aFile := aFixtures
			fileWithRecords: (aFixtures largeClaudeRecordsOfTurns: 5 callsPerTurn: 1).
	aTranscript := GtLTranscript on: aFile.
	aHolder := GtLFailingTranscriptChat on: aTranscript.
	aTranscript transcriptChat: aHolder.
	[ aTranscript readWith: nil maxChunks: 1000 ] whileTrue.
	aWait := [ | aDeadline |
		aDeadline := DateAndTime now + 10 seconds.
		[ aTranscript isMakingItsChat and: [ DateAndTime now < aDeadline ] ]
			whileTrue: [ (Delay forMilliseconds: 10) wait ] ].
	1
		to: 6
		do: [ :i | 
			self assert: aHolder chatWhileItIsMade turns isEmpty.
			aWait value ].
	self assert: aHolder builds equals: GtLTranscriptChat buildFailuresLimit.
	self
		assert: (aTranscript chatBuildError includesSubstring: 'cannot be decoded').
	aHolder reset.
	aHolder chatWhileItIsMade.
	aWait value.
	self assert: aHolder builds equals: GtLTranscriptChat buildFailuresLimit + 1.
	^ aTranscript
]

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
	theTurns := aTranscript chat turns.
	self assert: theTurns size equals: 2.
	self assert: theTurns first turnEnd notNil.
	self assert: theTurns first shownAnswerText equals: 'Two.'.
	self assert: theTurns second turnEnd notNil not.
	^ aTranscript
]

{ #category : 'examples - chat' }
GtLTranscriptExamples >> aKeptChatAfterAReadIsMadeOffTheRead [
	"The chat a read keeps (GtLTranscript>>#keepsChat:, the current conversation's), when the transcript already read part of its file, is made in the background, not in the read: the read takes no longer, and a later read finds the chat made and grows it."

	<gtExample>
	<return: #GtLTranscript>
	| aFixtures theRecords aFile aTranscript aDeadline aWhole |
	aFixtures := GtLSessionChatFixtures new.
	theRecords := aFixtures largeClaudeRecordsOfTurns: 60 callsPerTurn: 3.
	aFile := aFixtures fileWithRecords: (theRecords first: theRecords size - 8).
	aTranscript := GtLTranscript on: aFile.
	[ aTranscript readWith: nil maxChunks: 1000 ] whileTrue.
	aTranscript keepsChat: true.
	aTranscript readWith: nil maxChunks: 1000.
	self assert: (aTranscript isMakingItsChat or: [ aTranscript liveChat notNil ]).
	aDeadline := DateAndTime now + 20 seconds.
	[ aTranscript isMakingItsChat and: [ DateAndTime now < aDeadline ] ]
		whileTrue: [ (Delay forMilliseconds: 20) wait ].
	self assert: aTranscript liveChat notNil.
	aFile
		writeStreamDo: [ :aStream | 
			aStream setToEnd.
			(theRecords last: 8)
				do: [ :each | 
					aStream
						nextPutAll: (STONJSON toString: each);
						lf ] ].
	self assert: (aTranscript readWith: nil maxChunks: 1000).
	aWhole := GtLSessionChat
			on: (GtLSessionEntryReader claudeCodeOn: aFile) readAll.
	self assert: aTranscript liveChat turns size equals: aWhole turns size.
	^ aTranscript
]

{ #category : 'examples - reading' }
GtLTranscriptExamples >> aPastedImageIsNotKeptByTheChat [
	"A prompt may hold a pasted image or document, in base64 in its record. The transcript's chat follows the file for as long as the workbench image runs, so it keeps the attachment's type, media type and size, not its data (GtLSessionPrompt>>#forgetAttachmentData); the activity keeps no record, only facts of them."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-7.4 the chat of a transcript keeps no pasted image or document, only its type and size'>
	<return: #GtLSessionChat>
	| anImage aChat aSource |
	anImage := Dictionary new
			at: 'type' put: 'image';
			at: 'source'
				put: (Dictionary new
						at: 'type' put: 'base64';
						at: 'media_type' put: 'image/png';
						at: 'data' put: (String new: 1000000 withAll: $A);
						yourself);
			yourself.
	aChat := (self
			readTranscriptOf: (self fixtures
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
								message: 'm1'})) chat.
	self assert: aChat turns first promptText equals: 'Look at this chart.'.
	aSource := aChat turns first prompt attachments first at: 'source'.
	self assert: (aSource includesKey: 'data') not.
	self assert: (aSource at: 'dataSize') equals: 1000000.
	^ aChat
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
	theTurns := aTranscript chat turns.
	self
		assert: (theTurns collect: [ :each | each promptText ]) asArray
		equals: #('Look around.' 'Also check the docs.').
	self
		assert: (theTurns
				collect: [ :each | (each shownAnswers collect: [ :anAnswer | anAnswer text ]) asArray ])
				asArray
		equals: #(#('Looking.') #('The docs are fine.')).
	^ aTranscript
]

{ #category : 'examples' }
GtLTranscriptExamples >> aRewindIsLeftOnceTheChatHasReadIt [
	"What a rewind left follows the transcript as its chat reads it. The user rewinds to before the second prompt and asks again. While the new prompt's line has no newline yet, the monitor has not read it, and nothing is left; nor while the file grew and the chat has not read it. Once the chat has read the new turn, the turn the rewind left is a left branch."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-7.4 what is not on the latest branch is found over the records the chat read, and found again once it read more'>
	<return: #GtLSessionChat>
	| aFile aTranscript theShape |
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
	theShape := [ {(aTranscript chat turns collect: [ :each | each promptText ])
				asArray.
			aTranscript chat leftBranchCount} ].
	self
		assert: theShape value
		equals: {#('Write a poem.' 'Make it sad.').
				0}.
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
	self
		assert: theShape value
		equals: {#('Write a poem.' 'Make it sad.').
				0}.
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
	self
		assert: theShape value
		equals: {#('Write a poem.' 'Make it sad.').
				0}.
	aTranscript readWith: nil maxChunks: SmallInteger maxVal.
	self
		assert: theShape value
		equals: {#('Write a poem.' 'Make it happy.').
				1}.
	^ aTranscript chat
]

{ #category : 'examples' }
GtLTranscriptExamples >> aRewoundTurnIsLeftOffTheLatestBranch [
	"The user rewound the conversation to before the second prompt and asked again: Claude Code keeps the turn it left in the file. The transcript's chat shows the turns of the latest branch, the one Claude Code resumes, and counts the left one as a left branch."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-7.4 the chat of a Claude Code transcript reads every branch and shows what is not on the latest one apart'>
	<return: #GtLSessionChat>
	| aChat |
	aChat := (self readTranscriptOf: self rewoundFile) chat.
	self
		assert: (aChat turns collect: [ :each | each promptText ]) asArray
		equals: #('Write a poem.' 'Make it happy.').
	self assert: aChat leftBranchCount equals: 1.
	^ aChat
]

{ #category : 'examples - final rules' }
GtLTranscriptExamples >> aTaskNotificationEndsItsBackgroundCall [
	"An Agent call run in the background answers at once that it was launched; Claude Code delivers its end later, as a task notification queued in a later turn. The notification gives the call its final result, ends it at the notification's time, and says what Claude Code reports of the subagent: its tool uses, its tokens (its final context) and its duration."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-7.4 a task notification gives its background call the final result and ends it, with what Claude Code reports of the subagent'>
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
	aCall := aTranscript chat turns first toolCalls first.
	self assert: aTranscript chat turns size equals: 1.
	self assert: aCall status equals: 'completed'.
	self assert: aCall isError not.
	self assert: aCall endTime equals: '2026-12-02T08:00:05Z' asDateAndTime.
	self
		assert: aCall subagentUsage printString
		equals: '5 tool uses · 1.2k tokens · 1.0 s'.
	^ aCall
]

{ #category : 'examples' }
GtLTranscriptExamples >> aWorkflowCallShowsWhichSubagentWroteEachEntry [
	"A workflow starts several subagents, which write in turn: the call's Sub-agent entries view names, for each entry, the subagent that wrote it by its agent id, so two subagents' entries are told apart."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-7.4 the Subagent view of a workflow call says which subagent wrote each entry'>
	<return: #Array>
	| aWorkflowCall theRows theAgents aView |
	aWorkflowCall := (self readTranscriptOf: self workflowSubagentFile) chat
			toolCalls first.
	self assert: aWorkflowCall name equals: 'Workflow'.
	theRows := aWorkflowCall subagentEntries.
	theAgents := (theRows collect: [ :each | each key agentId ]) asSet.
	self
		assert: theAgents
		equals: (aWorkflowCall subagents collect: [ :each | each agentId ]) asSet.
	self assert: theAgents size equals: 2.
	self
		assert: ((theRows
				select: [ :each | (each value respondsTo: #text) and: [ each value text = 'Check the docs.' ] ])
				collect: [ :each | each key agentId ]) asArray
		equals: #('wa').
	aView := aWorkflowCall gtSubagentEntriesFor: GtPhlowEmptyView new.
	self
		assert: (aView columns collect: [ :each | each title asString ]) asArray
		equals: #('Sub-agent' 'Time' 'Kind' 'Entry').
	^ theRows
]

{ #category : 'examples' }
GtLTranscriptExamples >> anAgentCallShowsWhatItsSubagentDid [
	"The content of a subagent is on the call that started it, read when it is asked for: from the subagent's own file (where Claude Code writes one), or from its side chain in the transcript (where it writes none). A Workflow call shows what each of its agents did, from their files in the workflow's run folder. A call whose subagent file is gone has none. Each is shown as a plain view of a conversation shows it, so a side chain and a file show the same kinds of entries."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-7.4 a subagent''s conversation is shown on the Agent, Task or Workflow call that started it, from its own files or from its side chain'>
	<return: #GtLSessionChatToolCall>
	| theCalls anInlineCall aWorkflowCall theTexts theKinds |
	theCalls := (self readTranscriptOf: self sidecarSubagentFile) chat turns first
			toolCalls.
	theTexts := [ :aCall | 
		(aCall subagentEntries
			select: [ :each | (each value respondsTo: #text) and: [ each value text notNil ] ]
			thenCollect: [ :each | each value text ]) asArray ].
	theKinds := [ :aCall | (aCall subagentEntries collect: [ :each | each value kindName ]) asArray ].
	self
		assert: (theTexts value: theCalls first)
		equals: #('Count the files.' 'Counting.' 'Two.').
	self
		assert: (theKinds value: theCalls first)
		equals: #('Prompt' 'Usage' 'Answer' 'Usage' 'Answer').
	self assert: theCalls first subagents size equals: 1.
	self assert: theCalls second subagentEntries isEmpty.
	anInlineCall := (self readTranscriptOf: self inlineSubagentFile) chat turns
			first toolCalls first.
	self
		assert: (theTexts value: anInlineCall)
		equals: #('Count the files.' 'Two.').
	self
		assert: (theKinds value: anInlineCall)
		equals: #('Prompt' 'Usage' 'Answer').
	self
		assert: (anInlineCall subagents allSatisfy: [ :each | each isKindOf: GtLSessionChat ]).
	aWorkflowCall := (self readTranscriptOf: self workflowSubagentFile) chat turns
			first toolCalls first.
	self assert: aWorkflowCall name equals: 'Workflow'.
	self assert: aWorkflowCall subagents size equals: 2.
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
	self assert: aTranscript chat turns notEmpty.
	self assert: (aTranscript snapshotToWrite == aSnapshot) not.
	^ aTranscript
]

{ #category : 'examples' }
GtLTranscriptExamples >> chatIsBuiltFromTheEntries [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-7.4 the chat of a Claude Code transcript is built from the entries gt4llm''s session reading layer decodes: one turn per prompt and per local command, with its tool calls and its answer; the activity keeps the facts of the same entries'>
	<return: #GtLTranscript>
	| aFile aTranscript |
	aFile := self fixtures fileWithRecords: self fixtures claudeRecords.
	aTranscript := (GtLTranscript on: aFile)
			reader: ((GtLSessionEntryReader claudeCodeOn: aFile)
					chunkSize: 7;
					yourself);
			yourself.
	aTranscript readWith: nil maxChunks: SmallInteger maxVal.
	self
		assert: (aTranscript chat turns collect: [ :each | each promptText ]) asArray
		equals: #('Read the file.' '/model' '/review src' 'Thanks.').
	self assert: aTranscript chat turns second isLocalCommand.
	self assert: aTranscript activity firstPrompt equals: 'Read the file.'.
	^ aTranscript
]

{ #category : 'examples' }
GtLTranscriptExamples >> claudeCodeTranscriptOfTheRealShape [
	"A transcript of the shape Claude Code writes, with request records, parallel tool calls, a background Agent call and a background command, a queued prompt, task notifications, a retried answer, a turn duration and a compaction. The queued prompt is a turn of its own, which its turn_duration ends; the task notifications give their calls the final result (the background command failed) and are no prompts, nor is the compaction summary; the retried answer is the one answer off the latest branch. The activity keeps the facts, as its first prompt."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-7.4 the chat and the activity of a Claude Code transcript of the shape it writes follow the final rules'>
	<return: #GtLSessionChat>
	| aTranscript aChat theTurns theCalls |
	aTranscript := self
			readTranscriptOf: (self fixtures fileWithRecords: self fixtures realShapeRecords).
	aChat := aTranscript chat.
	theTurns := aChat turns.
	self
		assert: (theTurns collect: [ :each | each promptText ]) asArray
		equals: #('Look around.' 'Also check the docs.' 'Go on.').
	theCalls := theTurns first toolCalls.
	self
		assert: (theCalls collect: [ :each | each toolUseId ]) asArray
		equals: #('t1' 't2' 'call-agent' 'call-bash').
	self
		assert: (theCalls collect: [ :each | each status ]) asArray
		equals: #('done' 'done' 'completed' 'failed').
	self assert: theTurns second turnEnd notNil.
	self assert: aChat leftBranchCount equals: 1.
	self
		assert: ((aChat withLeftBranches: true) turns collect: [ :each | each leftAnswers size ])
				asArray
		equals: #(0 1 0).
	self assert: aTranscript activity firstPrompt equals: 'Look around.'.
	^ aChat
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
	self assert: aTranscript chat turns size equals: 1.
	self assert: aTranscript chat turns first toolCalls size equals: 2.
	self
		assert: (aTranscript chat turns first shownAnswers collect: [ :each | each text ])
				asArray
		equals: #('Two files.').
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
	"A transcript of an older Claude Code: the subagent of a Task call wrote its records into it, as a side chain, with its own request."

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
	<gtLRequirement: 'agent-workbench/client-7.4 parallel tool calls are no branch: the chat marks nothing of them as off the latest branch'>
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
				assert: (aTranscript chat turns first toolCalls collect: [ :each | each toolUseId ])
						asArray
				equals: #('t1' 't2').
			self assert: aTranscript chat leftBranchCount equals: 0.
			self
				assert: (aTranscript chat turns allSatisfy: [ :each | each isOnLatestBranch ]) ].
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
	self assert: aTranscript chat turns notEmpty.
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

{ #category : 'fixtures' }
GtLTranscriptExamples >> rewoundFile [
	"A transcript whose second prompt the user rewound: the third prompt goes on from the first answer."

	^ self fixtures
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
					message: 'm3'}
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
	<gtLRequirement: 'agent-workbench/client-7.4 a subagent''s records in the main transcript (a side chain) are the content of its Task call, never a prompt of the conversation'>
	| aContent aBuilder aChat |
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
	aBuilder := GtLAgentActivityBuilder on: GtLAgentActivity new.
	aContent entries do: [ :each | aBuilder apply: each ].
	self assert: aBuilder activity firstPrompt equals: 'Delegate.'.
	aChat := GtLSessionChat on: aContent.
	self assert: aChat turns size equals: 1.
	self assert: aChat turns first promptText equals: 'Delegate.'.
	self assert: aChat turns first toolCalls first status equals: 'done'.
	^ aChat
]

{ #category : 'private' }
GtLTranscriptExamples >> sidecarSubagentFile [
	"A transcript of a Claude Code that writes subagent files, in its project folder: two Agent calls run in the foreground, whose results say what Claude Code reports of each subagent. The first subagent's file is there, with two requests of its own; the second's is gone, as Claude Code deletes them after its cleanup period."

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

{ #category : 'examples - subagents' }
GtLTranscriptExamples >> subagentTokensAreCountedApartAsClaudeCodeDoes [
	"Claude Code counts a subagent apart: the main transcript holds only the main conversation's requests, each subagent file its own. The activity's tokens are the main conversation's (two requests); the total with subagents adds every subagent file's own requests, as Claude Code's session totals do, and says how many calls are not counted because their file is gone. Each call of the chat shows Claude Code's line for its subagent, whose tokens are its final context and are never added up."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-7.4 the subagents'' tokens are counted apart from the main conversation''s, with a total that includes them and the number of calls whose file is gone, as Claude Code reports them'>
	| aTranscript theCalls |
	aTranscript := self readTranscriptOf: self sidecarSubagentFile.
	theCalls := aTranscript chat turns first toolCalls.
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
		assert: (theCalls collect: [ :each | each subagentUsage printString ]) asArray
		equals: #('3 tool uses · 4.3k tokens · 2.5 s' '3 tool uses · 4.3k tokens · 2.5 s').
	self
		assert: (aTranscript activity tokensWithSubagentsRows collect: [ :each | each key ])
				asArray
		equals: #('claude-test' 'not counted: 1 subagent call whose file is gone').
	^ aTranscript
]

{ #category : 'examples - subagents' }
GtLTranscriptExamples >> subagentUsageIsRoundedBeforeItsUnit [
	"Claude Code's line for a subagent rounds a count or a duration before it chooses the unit: 999 950 tokens are 1.0M, and 59 960 ms are 1 min. A part that is no number is not known, and a result whose tokens are no number gives its call no usage."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-7.4 each subagent call shows Claude Code''s line for its subagent, rounded before its unit is chosen'>
	| aUsage aResult aTranscript |
	aUsage := GtLSessionChatSubagentUsage
			toolUses: 2
			tokens: 999950
			durationMs: 59960.
	self assert: aUsage printString equals: '2 tool uses · 1.0M tokens · 1 min'.
	self
		assert: (GtLSessionChatSubagentUsage
				toolUses: 1
				tokens: 999949
				durationMs: 59940) printString
		equals: '1 tool use · 999.9k tokens · 59.9 s'.
	self
		assert: (GtLSessionChatSubagentUsage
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
	self assert: aTranscript chat turns first toolCalls first subagentUsage isNil.
	^ aUsage
]

{ #category : 'examples - final rules' }
GtLTranscriptExamples >> subagentUsageStaysOutOfTheMainConversation [
	"Older Claude Code wrote a subagent's requests into the main transcript, as a side chain. Their usage is the subagent's, not the main conversation's: the activity's tokens and context are the main conversation's own requests, as Claude Code counts them, and the total with subagents adds the side chain."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-7.4 the activity''s tokens and context are the main conversation''s; a subagent''s are counted apart, in the total with subagents'>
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

{ #category : 'examples' }
GtLTranscriptExamples >> theActivityKeepsNoContentOfTheRecords [
	"A prompt may hold a pasted image or document, in base64 in its record. The activity keeps only facts of the records it reads (the first prompt, tokens, the running tool, answer and command texts, tool use counts), no record: a pasted image is not kept once its batch is read, although the monitor follows a conversation for as long as the workbench image runs."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-7.4 the activity keeps facts of the records, no content: no pasted image or document'>
	<return: #GtLAgentActivity>
	| anImage aBuilder anActivity |
	anImage := Dictionary new
			at: 'type' put: 'image';
			at: 'source'
				put: (Dictionary new
						at: 'type' put: 'base64';
						at: 'media_type' put: 'image/png';
						at: 'data' put: (String new: 1000000 withAll: $A);
						yourself);
			yourself.
	aBuilder := GtLAgentActivityBuilder on: GtLAgentActivity new.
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
	anActivity := aBuilder activity.
	self assert: anActivity firstPrompt equals: 'Look at this chart.'.
	self
		assert: ((1 to: anActivity class instSize)
				noneSatisfy: [ :i | 
					| aValue |
					aValue := anActivity instVarAt: i.
					aValue isString and: [ aValue size > 1000 ] ]).
	^ anActivity
]

{ #category : 'examples' }
GtLTranscriptExamples >> theRunningToolStaysWhileAnotherCallsResultComes [
	"The agent runs two calls in parallel, a Read and then a Bash command, and their results come in either order, as result records: the result of one leaves the other running, so the running tool is the last call started that has no result yet; once both results came, none runs."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.2 the running tool is the last call the agent started that has no result yet, also when it runs calls in parallel, whichever result comes first'>
	<return: #GtLAgentActivity>
	| aCall aResult anActivityAfter |
	aCall := [ :anId :aName | 
		self fixtures
			record: 'assistant'
			uuid: anId
			parent: 'u1'
			message: {self fixtures toolUse: anId name: aName} ].
	aResult := [ :anId :anIndex | 
		self fixtures
			record: 'user'
			uuid: 'res' , anIndex printString
			parent: 'b1'
			message: {self fixtures toolResult: anId} ].
	anActivityAfter := [ :theIds | 
		| theRecords |
		theRecords := OrderedCollection new.
		theRecords
			add: (self fixtures
					record: 'user'
					uuid: 'u1'
					parent: nil
					message: 'Look.');
			add: (aCall value: 'r1' value: 'Read');
			add: (aCall value: 'b1' value: 'Bash').
		theIds
			doWithIndex: [ :anId :anIndex | theRecords add: (aResult value: anId value: anIndex) ].
		(self readTranscriptOf: (self fixtures fileWithRecords: theRecords asArray))
			activity ].
	self assert: (anActivityAfter value: #()) currentTool equals: 'Bash'.
	self assert: (anActivityAfter value: #('r1')) currentTool equals: 'Bash'.
	self assert: (anActivityAfter value: #('b1')) currentTool equals: 'Read'.
	self assert: (anActivityAfter value: #('b1' 'r1')) currentTool isNil.
	self assert: (anActivityAfter value: #('r1' 'b1')) currentTool isNil.
	^ anActivityAfter value: #('b1')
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
	"A file replaced by a shorter one is read again from its start: its chat is built again and the one announcement says isRestart, so a view drops what it showed."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-7.5 a transcript file that was replaced by a shorter one is read again from its start, and its announcement says so'>
	| aFile aTranscript theAnnouncements |
	aFile := self fixtures fileWithRecords: self fixtures claudeRecords.
	aTranscript := GtLTranscript on: aFile.
	aTranscript
		keepsChat: true;
		chat.
	theAnnouncements := OrderedCollection new.
	aTranscript announcer
		when: GtLTranscriptRead
		do: [ :each | theAnnouncements add: each ]
		for: self.
	aTranscript readWith: nil maxChunks: 10.
	self assert: aTranscript chat turns size equals: 4.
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
	self assert: aTranscript chat turns size equals: 1.
	^ aTranscript
]

{ #category : 'examples - transcript' }
GtLTranscriptExamples >> transcriptFollowsTheGrowingFileKeepingItsTurns [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-7.5 a growing transcript is read from where the last read ended: its turns stay the same objects and only appended records are applied'>
	| aFile aTranscript aFirstTurn theAnnouncements |
	aFile := self fixtures fileWithRecords: (self fixtures claudeRecords first: 7).
	aTranscript := GtLTranscript on: aFile.
	aTranscript
		keepsChat: true;
		chat.
	theAnnouncements := OrderedCollection new.
	aTranscript announcer
		when: GtLTranscriptRead
		do: [ :each | theAnnouncements add: each ]
		for: self.
	self assert: (aTranscript readWith: nil maxChunks: 2).
	aFirstTurn := aTranscript chat turns first.
	self assert: aTranscript chat turns size equals: 1.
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
	self assert: aTranscript chat turns size equals: 4.
	self assert: aTranscript chat turns first == aFirstTurn.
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
		assert: (aTranscript chat turns collect: [ :each | each promptText ]) asArray
		equals: (aReference chat turns collect: [ :each | each promptText ]) asArray.
	self
		assert: (aTranscript chat turns collect: [ :each | each shownAnswerText ]) asArray
		equals: (aReference chat turns collect: [ :each | each shownAnswerText ]) asArray.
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
