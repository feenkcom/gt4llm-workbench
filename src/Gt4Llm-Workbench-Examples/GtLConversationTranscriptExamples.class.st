"
I test how a conversation is shown live from its transcript file.

- The transcript file: Claude Code's JSON lines are read in chunks into the turns of the transcript's chat ({{gtClass:GtLTranscript}}, {{gtMethod:GtLTranscript>>#chat}}), also when the file grows, is only touched, or is replaced by a longer one.
- Turns: some texts are no prompt (a compact summary, texts that start with a tag) and a local slash command is a turn of its own; an answer said again later in the turn is the answer, and a transcript may start with an answer.
- A conversation and its runs ({{gtClass:GtLAgentConversation}}, {{gtClass:GtLAgentRun}}): they say which turns ended and why, and a run's turn end ends the last one.
- The chat of a work session: it says the state of each turn and why ({{gtMethod:GtLSessionChat>>#stateOf:}}, with the run {{gtClass:GtLWorkSessionChatRun}}) and which turn is working, a turn without an answer says whether the agent ended it ({{gtMethod:GtLConversationTranscriptExamples>>#turnStatesTellAnEndWithoutATextFromATurnThatDidNotEnd}}), the Overview counts the turns by state ({{gtMethod:GtLConversationTranscriptExamples>>#chatOverviewSaysHowManyTurnsInWhichStates}}), and the last answer is computed only for the changes that can change it.
- The chat elements (the full chat, gt4llm's {{gtClass:GtLSessionChatElement}} on the transcript's chat, and {{gtClass:GtLCondensedChatElement}}) follow the growing file, keep the user's scroll position, and keep at most one update while hidden.
- The views: the Chat tab keeps its mode, and the Last answer and Timeline views stay while what they show does not change.
- A conversation changes: another transcript file is another transcript, and a new conversation can start in the same run, also when the agent goes back to an earlier one.

The files are in a memory file system, with records from {{gtClass:GtLClaudeTranscriptRecords}}; the work sessions are those of the examples' workbench, with a fake operating system and a fake clock. No agent runs.

{{gtExample:GtLConversationTranscriptExamples>>#chatOfAWorkSession|codeExpanded=false|previewExpanded=true|previewShow=#gtTurnsFor:|previewHeight=250}}
"
Class {
	#name : 'GtLConversationTranscriptExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Agent',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Agent'
}

{ #category : '10 - a new conversation in the run' }
GtLConversationTranscriptExamples >> aStaleWriteKeepsTheConversationTheAgentWentBackTo [
	"Which conversation is current is a fact of the runs (when the agent last started in each), not of where a writer put it in the list: a copy of the work session read before the agent went back to its earlier conversation writes, and a workbench image that reads the file then still finds the earlier conversation current, its run going on, and the resume line naming it."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.12 a new conversation in the same run is a new conversation'>
	| aWorkSession aBefore aSecondWorkbenchImage aStaleCopy aThirdWorkbenchImage aReadBack |
	aWorkSession := self newConversationInTheSameRunIsANewConversation.
	aBefore := aWorkSession agent conversations first.
	aSecondWorkbenchImage := GtLWorkbenchExamples new
			secondWorkbenchImageOn: aWorkSession workbench.
	aSecondWorkbenchImage catalog scan.
	aStaleCopy := aSecondWorkbenchImage workSessionNamed: aWorkSession name.
	aWorkSession workbench system clock advance: 2 seconds.
	GtLWorkbenchExamples new
		writeHookRecord: 'sessionstart'
		of: aWorkSession
		data: (Dictionary new
				at: 'session_id' put: aBefore conversationId;
				at: 'transcript_path' put: aBefore transcriptFile fullName;
				at: 'source' put: 'resume';
				yourself).
	aWorkSession workbench monitor tick.
	aStaleCopy writeDescriptor.
	aThirdWorkbenchImage := GtLWorkbenchExamples new
			secondWorkbenchImageOn: aWorkSession workbench.
	aThirdWorkbenchImage catalog scan.
	aReadBack := aThirdWorkbenchImage workSessionNamed: aWorkSession name.
	self
		assert: aReadBack agent currentConversation conversationId
		equals: aBefore conversationId.
	self assert: aReadBack agent currentRun hasEnded not.
	self
		assert: (aReadBack agent resumeLine includesSubstring: aBefore conversationId).
	self
		assert: aStaleCopy agent currentConversation conversationId
		equals: aBefore conversationId.
	^ aReadBack
]

{ #category : '9 - another file' }
GtLConversationTranscriptExamples >> anotherTranscriptFileIsAnotherTranscript [
	"When a conversation's transcript file changes, its transcript changes whole: the reader, the turns read and the snapshot; the turns of the two files are never mixed."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.11 another transcript file is another transcript'>
	| aConversation aTranscript anotherFile |
	aConversation := self conversationOfThreeTurns.
	aTranscript := aConversation transcript.
	aConversation
		snapshot: (Dictionary new
				at: 'title' put: 'Read back';
				yourself).
	aConversation transcriptFile: aTranscript file.
	self assert: aConversation transcript == aTranscript.
	anotherFile := self
			append: (self linesOfTurn: 1 at: self start + 1 hour)
			to: aTranscript file parent / 'other.jsonl'.
	aConversation transcriptFile: anotherFile.
	self assert: aConversation transcript ~~ aTranscript.
	self assert: aConversation turns isEmpty.
	self assert: aConversation transcript snapshot isNil.
	self assert: (aConversation readTranscriptWith: nil maxChunks: 10).
	self
		assert: (aConversation turns collect: [ :each | each promptText ]) asArray
		equals: #('Question 1').
	self assert: aTranscript chat turns size equals: 3.
	^ aConversation
]

{ #category : '3 - turns' }
GtLConversationTranscriptExamples >> answerSaidAgainLaterInTheTurnIsTheAnswer [
	"Claude Code writes each text of a turn once: a text the turn had before and the agent writes again is the turn's last text, its answer, and the activity counts it as a message."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.14 the turns and prompts are those the agent recorded'>
	| theLines aTranscript aTurn |
	theLines := {self records
				user: 'Run the tests and update the docs'
				at: self start}
			, (self records
					assistant: 'm1'
					content: {self records text: 'All tests pass.'}
					context: 10
					output: 1
					at: self start + 1 second)
			, (self records
					assistant: 'm2'
					content: {self records text: 'Now the docs.'}
					context: 10
					output: 1
					at: self start + 2 seconds)
			, (self records
					assistant: 'm3'
					content: {self records text: 'All tests pass.'}
					context: 10
					output: 1
					at: self start + 3 seconds).
	aTranscript := self
			readTranscript: (self append: theLines to: FileSystem memory / 'transcript.jsonl').
	self assert: aTranscript chat turns size equals: 1.
	aTurn := aTranscript chat turns first.
	self assert: (aTurn shownAnswerText endsWith: 'All tests pass.').
	self assert: aTranscript activity messageCount equals: 4.
	^ aTranscript
]

{ #category : 'private' }
GtLConversationTranscriptExamples >> append: theLines to: aFile [
	aFile
		writeStreamDo: [ :aStream | 
			aStream setToEnd.
			theLines
				do: [ :each | 
					aStream
						nextPutAll: each;
						lf ] ].
	^ aFile
]

{ #category : '8 - the file grows' }
GtLConversationTranscriptExamples >> chatKeepsTheScrollPositionWhenTheFileGrows [
	"Step 8, for a user who scrolled up: the agent writes, the transcript is read again, and the Chat stays at the turns the user reads; once the user scrolled back down to the end, the next content shows the end again (GtLSessionChatElement>>#wasAtTheEndBeforeTheChange)."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.9 the Chat keeps what the user reads while the agent writes'>
	| aViews aWorkSession aScripter aChat aShownPrompts |
	aViews := GtLWorkSessionViewsExamples new.
	aWorkSession := aViews workSessionWithThreeHundredTurns.
	aScripter := aViews scripterOn: aWorkSession tab: 'Chat'.
	aChat := aViews liveChatIn: aScripter.
	aShownPrompts := [ ((aViews turnElementsIn: aChat)
			collect: [ :each | each turn promptText ]) asSet ].
	self assert: (aShownPrompts value includes: 'Question 300').
	aChat scrollable scrollBy: 0 @ -1.
	aChat list scrollToIndex: 20.
	aScripter pulseUntilReady.
	self assert: (aShownPrompts value includes: 'Question 20').
	aViews
		write: (self linesOfTurn: 301 at: aWorkSession now)
		intoTranscriptOf: aWorkSession.
	aWorkSession workbench monitor tick.
	aScripter pulseUntilReady.
	self assert: aChat chat turns size equals: 301.
	self assert: (aShownPrompts value includes: 'Question 20').
	self assert: (aShownPrompts value includes: 'Question 301') not.
	aChat scrollable scrollBy: 0 @ 1000000.
	aScripter pulseUntilReady.
	aViews
		write: (self linesOfTurn: 302 at: aWorkSession now + 1 second)
		intoTranscriptOf: aWorkSession.
	aWorkSession workbench monitor tick.
	aScripter pulseUntilReady.
	self assert: (aShownPrompts value includes: 'Question 302').
	^ aScripter
]

{ #category : '6 - the chat of a work session' }
GtLConversationTranscriptExamples >> chatOfAWorkSession [
	"Step 6, in a work session: the chat of the transcript has the run of the work session (GtLWorkSessionChatRun), which says that the agent works on the last turn."

	<gtExample>
	<return: #GtLSessionChat>
	<gtLRequirement: 'agent-workbench/request-15.10 the work session''s Chat is the chat of its transcript with the run''s facts'>
	| aWorkSession aChat theTurns |
	aWorkSession := GtLWorkSessionViewsExamples new workSessionWithThreeTurns.
	aChat := aWorkSession sessionChat.
	self assert: aChat run == aWorkSession chatRun.
	self assert: aChat run conversation == aWorkSession agent currentConversation.
	theTurns := aChat turns.
	self assert: theTurns size equals: 3.
	self assert: aWorkSession workingTurn == theTurns third.
	self assert: (aChat stateOf: theTurns third) kind equals: #working.
	self assert: (aChat stateOf: theTurns third) text equals: 'working…'.
	self assert: (aChat stateOf: theTurns second) kind equals: #answered.
	self
		assert: aWorkSession sessionChat shownTurns asArray
		equals: theTurns asArray.
	^ aChat
]

{ #category : '6 - the chat of a work session' }
GtLConversationTranscriptExamples >> chatOverviewSaysHowManyTurnsInWhichStates [
	"The chat's Overview says how many turns it shows and in which states, as the Chat names them: here two answered and the one the agent works on."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.10 the work session''s Chat is the chat of its transcript with the run''s facts'>
	<return: #GtLSessionChat>
	| aChat |
	aChat := self chatOfAWorkSession.
	self
		assert: (aChat critical: [ aChat run turnsTextIn: aChat ])
		equals: '3 turns: 2 answered, 1 working'.
	self
		assert: (aChat turns collect: [ :each | (aChat stateOf: each) kind ]) asArray
		equals: #(#answered #answered #working).
	^ aChat
]

{ #category : '3 - turns' }
GtLConversationTranscriptExamples >> chatTurnsFromTranscript [
	"Step 3: the chat of the transcript holds it as turns: a prompt, the texts of the agent with its answer last, and the tool calls in between; the activity keeps the facts (the messages)."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-7.4 the chat reads the transcript as turns: prompt, answer (the last text), tool calls with failures, work summary'>
	<return: #GtLTranscript>
	| aFile aTranscript theTurns aFirst aSecond |
	aFile := self
			append: self records twoTurnsTheSecondRunning
			to: FileSystem memory / 'transcript.jsonl'.
	aTranscript := self readTranscript: aFile.
	theTurns := aTranscript chat turns.
	self assert: theTurns size equals: 2.
	aFirst := theTurns first.
	self assert: aFirst promptText equals: 'Fix the debugger stack filter'.
	self
		assert: aFirst shownAnswerText
		equals: 'Fixed: the filter now keeps the example frames.'.
	self
		assert: (aFirst toolCalls collect: [ :each | each displayName ]) asArray
		equals: #('Bash' 'gt-image: compileMethods').
	self
		assert: (aFirst toolCalls collect: [ :each | each status ]) asArray
		equals: #('failed' 'done').
	aSecond := theTurns second.
	self assert: aSecond promptText equals: 'Run the examples'.
	self assert: aSecond shownAnswers isEmpty.
	self assert: aSecond toolCalls first status equals: 'no result'.
	self assert: aTranscript activity messageCount equals: 4.
	^ aTranscript
]

{ #category : '1 - the transcript file' }
GtLConversationTranscriptExamples >> claudeTranscriptFile [
	"Step 1: Claude Code writes the conversation as JSON lines, one record per user text, tool result and content block of a message."

	<gtExample>
	| aFile |
	aFile := self
			append: (self records threeTurnsFrom: self start)
			to: FileSystem memory / 'transcript.jsonl'.
	self assert: aFile exists.
	self assert: (aFile contents lines allSatisfy: [ :each | each first = ${ ]).
	^ aFile
]

{ #category : '3 - turns' }
GtLConversationTranscriptExamples >> compactSummaryIsNoPrompt [
	"When Claude Code compacts the conversation (/compact, or when the context is full) it writes the summary as a user record marked isCompactSummary: it is no prompt: /compact is a local command, a turn of its own that the agent did not answer."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.14 the turns and prompts are those the agent recorded'>
	| aTranscript |
	aTranscript := GtLTranscript
			on: (self
					append: {self records user: 'First question' at: self start}
							, (self records
									assistant: 'm1'
									content: {self records text: 'First answer.'}
									context: 10
									output: 1
									at: self start + 1 second)
							, {self records
										user: '<command-name>/compact</command-name>
<command-message>compact</command-message>
<command-args></command-args>'
										at: self start + 10 seconds.
									self records
										line: (OrderedDictionary new
												at: 'type' put: 'user';
												at: 'isCompactSummary' put: true;
												at: 'isVisibleInTranscriptOnly' put: true;
												at: 'message'
													put: (OrderedDictionary new
															at: 'role' put: 'user';
															at: 'content'
																put: 'This session is being continued from a previous conversation that ran out of context. The conversation is summarized below: …';
															yourself);
												yourself)
										at: self start + 20 seconds.
									self records
										user: '<local-command-stdout>Compacted</local-command-stdout>'
										at: self start + 21 seconds}
					to: FileSystem memory / 'transcript.jsonl').
	aTranscript readWith: nil maxChunks: 10.
	self
		assert: (aTranscript chat turns collect: [ :each | each promptText ]) asArray
		equals: #('First question' '/compact').
	self assert: aTranscript chat turns last isLocalCommand.
	^ aTranscript
]

{ #category : '8 - the file grows' }
GtLConversationTranscriptExamples >> condensedChatKeepsTheScrollPositionWhenTheFileGrows [
	"Step 8, condensed: as the full Chat, the condensed one keeps the user's place, and an announcement that changes nothing it shows does not move it."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.9 the Chat keeps what the user reads while the agent writes'>
	| aViews aWorkSession aScripter aCondensed aShownPrompts |
	aViews := GtLWorkSessionViewsExamples new.
	aWorkSession := aViews workSessionWithThreeHundredTurns.
	aScripter := aViews condensedChatScripterOn: aWorkSession.
	aCondensed := (aScripter element query // GtLCondensedChatElement) anyOne.
	aShownPrompts := [ (aCondensed messageElements
			collect: [ :each | each turn promptText ]) asSet ].
	self assert: (aShownPrompts value includes: 'Question 300').
	(aCondensed instVarNamed: #list) scrollToIndex: 20.
	aScripter pulseUntilReady.
	self assert: (aShownPrompts value includes: 'Question 300') not.
	aWorkSession announceAspect: #settings.
	aScripter pulseUntilReady.
	self assert: (aShownPrompts value includes: 'Question 300') not.
	aViews
		write: (self linesOfTurn: 301 at: aWorkSession now)
		intoTranscriptOf: aWorkSession.
	aWorkSession workbench monitor tick.
	aScripter pulseUntilReady.
	self assert: (aShownPrompts value includes: 'Question 301') not.
	self
		assert: (aShownPrompts value
				anySatisfy: [ :each | each = 'Question 12' or: [ each = 'Question 20' ] ]).
	^ aScripter
]

{ #category : '11 - the tab' }
GtLConversationTranscriptExamples >> condensedToggleShowsTheModeAfterATabSwitch [
	"The Chat tab makes its Condensed toggle again each time it is selected; the Chat, which keeps its mode, sets the toggle to it, so one click switches back."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.13 back on the Chat tab, the Condensed toggle shows the mode the Chat shows'>
	| aViews aScripter aChatElement |
	aViews := GtLWorkSessionViewsExamples new.
	aScripter := aViews condensedChatScripterOn: aViews workSessionWithThreeTurns.
	GtLWorkbenchScripterExamples new openTab: 'Timeline' ofTheLastPageIn: aScripter.
	GtLWorkbenchScripterExamples new openTab: 'Chat' ofTheLastPageIn: aScripter.
	aScripter pulseUntilReady.
	aChatElement := (aScripter element query // GtLWorkSessionChatElement) anyOne.
	self assert: aChatElement isCondensed.
	self assert: (aScripter element query // #'chat-condensed') anyOne isActivated.
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Show the full chat again';
				id: #'chat-condensed' ].
	aScripter pulseUntilReady.
	self assert: aChatElement isCondensed not.
	^ aScripter
]

{ #category : '4 - a conversation' }
GtLConversationTranscriptExamples >> conversationOfThreeTurns [
	"Step 4: a conversation on that transcript decides whether the agent ended a turn, and why: a later turn ends the one before; with no run, nothing ends the last one."

	<gtExample>
	| aConversation theTurns |
	aConversation := (GtLAgentConversation
			id: 'conversation-1'
			identityMode: #preAssigned)
			transcript: self transcriptOfThreeTurns;
			yourself.
	theTurns := aConversation turns.
	self
		assert: (aConversation endReasonOf: theTurns first)
		equals: 'ended by the next turn'.
	self
		assert: (aConversation endReasonOf: theTurns second)
		equals: 'ended by the next turn'.
	self assert: (aConversation endReasonOf: theTurns third) isNil.
	self assert: (aConversation hasEnded: theTurns third) not.
	^ aConversation
]

{ #category : '8 - the file grows' }
GtLConversationTranscriptExamples >> fullChatFollowsTheGrowingFile [
	"Step 8: the agent writes a fourth turn; once the monitor read the transcript again, its chat grew with the read (GtLTranscript>>#chat), and the element, sent update, shows the new last turn; the turns it showed stay the same objects."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.10 the Chat shows what the file holds once it is read again and its element is updated'>
	<return: #BlScripter>
	| aWorkSession aScripter anElement aChat aFirst aViews |
	aViews := GtLWorkSessionViewsExamples new.
	aWorkSession := aViews workSessionWithThreeTurns.
	aChat := aWorkSession sessionChat.
	anElement := GtLSessionChatElement new chat: aChat.
	aScripter := BlScripter new
			extent: 900 @ 1600;
			element: anElement;
			yourself.
	aScripter pulseUntilReady.
	aFirst := aChat turns first.
	self
		append: (self linesOfTurn: 4 at: aWorkSession now + 10 minutes)
		to: aWorkSession agent currentConversation transcriptFile.
	aWorkSession workbench monitor tick.
	aScripter
		doStep: [ :aStep | 
			aStep
				label: 'Update the chat after the read';
				block: [ anElement update ] ].
	aScripter pulseUntilReady.
	self assert: aChat turns size equals: 4.
	self assert: aChat turns first == aFirst.
	self
		assert: ((aViews turnElementsIn: anElement)
				anySatisfy: [ :each | each turn promptText = 'Question 4' ]).
	^ aScripter
]

{ #category : '10 - a new conversation in the run' }
GtLConversationTranscriptExamples >> goingBackToAnEarlierConversationContinuesIt [
	"After /clear the agent may go back to the conversation before (/resume inside Claude Code): Claude Code ends the conversation it leaves (SessionEnd, reason resume), then starts the earlier one again (a start with its id). The end ends the conversation, not the run. The work session continues that conversation, no second one with the same id: the run goes on in it and it is current again, and the agent waits for your prompt there; the conversations stay in the order they first started, and the one after the clear stays, ended by the switch. A workbench image that reads the work session back shows the same two and the same current one."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.12 a new conversation in the same run is a new conversation'>
	| aWorkSession aBefore anAfter aSecondWorkbenchImage aReadBack |
	aWorkSession := self newConversationInTheSameRunIsANewConversation.
	aBefore := aWorkSession agent conversations first.
	anAfter := aWorkSession agent currentConversation.
	aWorkSession workbench system clock advance: 2 seconds.
	GtLWorkbenchExamples new
		writeHookRecord: 'sessionend'
		of: aWorkSession
		data: (Dictionary new
				at: 'session_id' put: anAfter conversationId;
				at: 'reason' put: 'resume';
				yourself).
	aWorkSession workbench monitor tick.
	self assert: aWorkSession agent currentRun hasEnded not.
	self assert: aWorkSession status agentState equals: #waitingForYou.
	GtLWorkbenchExamples new
		writeHookRecord: 'sessionstart'
		of: aWorkSession
		data: (Dictionary new
				at: 'session_id' put: aBefore conversationId;
				at: 'transcript_path' put: aBefore transcriptFile fullName;
				at: 'source' put: 'resume';
				yourself).
	aWorkSession workbench monitor tick.
	self
		assert: (aWorkSession agent conversations collect: [ :each | each conversationId ])
				asArray
		equals: {aBefore conversationId.
				anAfter conversationId}.
	self assert: aWorkSession agent currentConversation == aBefore.
	self assert: aBefore runs size equals: 1.
	self assert: aWorkSession agent currentRun == aBefore runs first.
	self assert: aWorkSession agent currentRun hasEnded not.
	self assert: aWorkSession status agentState equals: #waitingForYou.
	self
		assert: anAfter runs last endReason
		equals: 'the agent started conversation ' , aBefore conversationId , ' in the same run'.
	self assert: aWorkSession sessionChat shownTurns size equals: 3.
	aSecondWorkbenchImage := GtLWorkbenchExamples new
			secondWorkbenchImageOn: aWorkSession workbench.
	aSecondWorkbenchImage catalog scan.
	aReadBack := aSecondWorkbenchImage workSessions
			detect: [ :each | each name = aWorkSession name ].
	self
		assert: (aReadBack agent conversations collect: [ :each | each conversationId ]) asArray
		equals: {aBefore conversationId.
				anAfter conversationId}.
	self
		assert: aReadBack agent currentConversation conversationId
		equals: aBefore conversationId.
	^ aWorkSession
]

{ #category : '11 - the tab' }
GtLConversationTranscriptExamples >> hiddenChatKeepsAtMostOneUpdate [
	"The mode of the Chat that is not shown still follows the chat, but keeps at most one update waiting, however many changes come; it runs it when shown again."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.13 an element that is not shown keeps at most one update waiting'>
	| aViews aWorkSession aScripter aChatElement aCondensed |
	aViews := GtLWorkSessionViewsExamples new.
	aWorkSession := aViews workSessionWithThreeTurns.
	aScripter := aViews scripterOn: aWorkSession tab: 'Chat'.
	aChatElement := (aScripter element query // GtLWorkSessionChatElement) anyOne.
	aChatElement showCondensed.
	aScripter pulseUntilReady.
	aChatElement showFull.
	aScripter pulseUntilReady.
	aCondensed := aChatElement instVarNamed: #condensed.
	self assert: aCondensed isAttachedToSceneGraph not.
	100 timesRepeat: [ aWorkSession announceAspect: #status ].
	self assert: aCondensed taskQueue tasks size <= 1.
	self assert: aCondensed hasPendingUpdate.
	aChatElement showCondensed.
	aScripter pulseUntilReady.
	self assert: aCondensed hasPendingUpdate not.
	^ aScripter
]

{ #category : '6 - the chat of a work session' }
GtLConversationTranscriptExamples >> lastAnswerIsComputedOnlyForAspectsThatCanChangeIt [
	"A change of a work session's aspect that cannot change the last answer (here #imageToolCall, a tool call of the image) does not compute it (GtLWorkSessionChatSource class>>#aspectsThatKeepTheLastAnswer), so the Last answer view is not told, although the transcript was read meanwhile; an aspect that can change it (#agent) computes it, and the view is told once."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.13 the Chat tab keeps its mode and its views stay while nothing they show changed'>
	<return: #GtLWorkSession>
	| aWorkSession aBefore theAnswerChanges aTranscript |
	aWorkSession := GtLWorkSessionViewsExamples new workSessionWithThreeTurns.
	aBefore := aWorkSession lastAnswer text.
	theAnswerChanges := OrderedCollection new.
	aWorkSession chatSource announcer
		when: GtLLastAnswerChanged
		do: [ :anAnnouncement | theAnswerChanges add: anAnnouncement ]
		for: self.
	aTranscript := aWorkSession agent currentConversation transcript.
	self
		append: (self linesOfTurn: 4 at: aWorkSession now + 10 minutes)
				, (self linesOfTurn: 5 at: aWorkSession now + 11 minutes)
		to: aTranscript file.
	aTranscript readWith: nil maxChunks: 100.
	self assert: aWorkSession lastAnswer text ~= aBefore.
	aWorkSession announcer
		announce: (GtLWorkSessionChanged new
				aspect: #imageToolCall;
				yourself).
	self assert: theAnswerChanges isEmpty.
	aWorkSession announcer
		announce: (GtLWorkSessionChanged new
				aspect: #agent;
				yourself).
	self assert: theAnswerChanges size equals: 1.
	self assert: theAnswerChanges first workSession == aWorkSession.
	^ aWorkSession
]

{ #category : '11 - the tab' }
GtLConversationTranscriptExamples >> lastAnswerViewStaysWhileTheAnswerDoesNotChange [
	"A change of the work session that does not change the last shownAnswerText leaves the Last answer view as it is, with the user's selection; a new answer builds it again."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.13 the Last answer view is built again only when the answer changed'>
	| aViews aWorkSession aScripter anEditor theEditors |
	aViews := GtLWorkSessionViewsExamples new.
	aWorkSession := aViews workSessionWithThreeTurns.
	aScripter := aViews scripterOn: aWorkSession tab: 'Last answer'.
	theEditors := [ (aScripter element pages last contentElement query // BrEditor)
			all ].
	anEditor := theEditors value
			detect: [ :each | each text asString includesSubstring: 'turn 2' ].
	aWorkSession announceAspect: #status.
	aScripter pulseUntilReady.
	self assert: (theEditors value includes: anEditor).
	aViews
		write: (self linesOfTurn: 4 at: aWorkSession now)
		intoTranscriptOf: aWorkSession.
	aWorkSession system clock advance: 5 seconds.
	GtLWorkbenchExamples new
		writeHookRecord: 'stop'
		of: aWorkSession
		data: (Dictionary new
				at: 'last_assistant_message' put: 'Answer **4**';
				yourself).
	aWorkSession workbench monitor tick.
	aScripter pulseUntilReady.
	self
		assert: aWorkSession lastAnswer turn == aWorkSession sessionChat shownTurns last.
	self assert: (theEditors value includes: anEditor) not.
	^ aScripter
]

{ #category : 'private' }
GtLConversationTranscriptExamples >> linesOfTurn: aNumber at: aDateAndTime [
	^ {self records user: 'Question ' , aNumber printString at: aDateAndTime}
		, (self records
				assistant: 'm' , aNumber printString
				content: {self records text: 'Answer **' , aNumber printString , '**'}
				context: 1000 + aNumber
				output: 5
				at: aDateAndTime + 2 seconds)
]

{ #category : '3 - turns' }
GtLConversationTranscriptExamples >> localCommandOutputAfterAPromptKeepsThePrompt [
	"Only the turn of a slash command the user typed is removed by the output of a command Claude Code ran itself: such an output after a prompt the agent has not answered yet (a /cost typed while it works) leaves that prompt's turn."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.14 the turns and prompts are those the agent recorded'>
	| aTranscript |
	aTranscript := GtLTranscript
			on: (self
					append: {self records user: 'First question' at: self start}
							, (self records
									assistant: 'm1'
									content: {self records text: 'First answer.'}
									context: 10
									output: 1
									at: self start + 1 second)
							, {self records user: 'Second question' at: self start + 20 seconds.
									self records
										user: '<local-command-stdout>Total cost: $0.01</local-command-stdout>'
										at: self start + 21 seconds}
					to: FileSystem memory / 'transcript.jsonl').
	aTranscript readWith: nil maxChunks: 10.
	self
		assert: (aTranscript chat turns collect: [ :each | each promptText ]) asArray
		equals: #('First question' 'Second question').
	^ aTranscript
]

{ #category : '3 - turns' }
GtLConversationTranscriptExamples >> localSlashCommandIsATurnOfItsOwn [
	"A slash command Claude Code runs itself, without the model (/model, /cost), writes the command and its output, and no answer: it is a turn of its own, a local command, and what the agent does now and the last answer stay those of the turn before. Alone, it is the one turn."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.14 the turns and prompts are those the agent recorded'>
	| aViews aWorkSession aTime aTranscript aCostOnly |
	aViews := GtLWorkSessionViewsExamples new.
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aTime := aWorkSession agent currentRun startedAt + 2 seconds.
	aTranscript := aViews
			write: {self records user: 'First question' at: aTime}
					, (self records
							assistant: 'm1'
							content: {self records text: 'First answer.'}
							context: 10
							output: 1
							at: aTime + 1 second)
			intoTranscriptOf: aWorkSession.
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
		data: (Dictionary new
				at: 'last_assistant_message' put: 'First answer.';
				yourself).
	aWorkSession workbench monitor tick.
	aViews
		write: {self records
					user: '<command-name>/model</command-name>
<command-message>model</command-message>
<command-args></command-args>'
					at: aTime + 10 seconds.
				self records
					user: '<local-command-stdout>Set model to opus</local-command-stdout>'
					at: aTime + 11 seconds}
		intoTranscriptOf: aWorkSession.
	aWorkSession workbench monitor tick.
	self
		assert: (aWorkSession sessionChat shownTurns collect: [ :each | each promptText ])
				asArray
		equals: #('First question' '/model').
	self assert: aWorkSession sessionChat turns last isLocalCommand.
	self assert: aWorkSession lastAnswer text equals: 'First answer.'.
	self assert: aWorkSession nowText equals: 'answered: First answer.'.
	aCostOnly := GtLTranscript
			on: (self
					append: {self records
								user: '<local-command-caveat>Caveat: The messages below were generated by the user while running local commands.</local-command-caveat>'
								at: self start.
							self records
								user: '<command-name>/cost</command-name>
<command-message>cost</command-message>
<command-args></command-args>'
								at: self start + 1 second.
							self records
								user: '<local-command-stdout>Total cost: $0.01</local-command-stdout>'
								at: self start + 2 seconds}
					to: FileSystem memory / 'transcript.jsonl').
	aCostOnly readWith: nil maxChunks: 10.
	self
		assert: (aCostOnly chat turns collect: [ :each | each isLocalCommand ]) asArray
		equals: #(true).
	^ aWorkSession
]

{ #category : '10 - a new conversation in the run' }
GtLConversationTranscriptExamples >> newConversationInTheSameRunIsANewConversation [
	"After /clear, Claude Code ends the conversation (SessionEnd, reason clear) and starts a new one in the same run: a start with a new session id and a new transcript. The end ends the conversation, not the run; the work session gets a new conversation, which the Chat shows and Continue resumes, and the run goes on in it, not ended; the one before stays, with its turns and the run as it was until then."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.12 a new conversation in the same run is a new conversation'>
	| aViews aWorkSession aBefore aFile aSecondWorkbenchImage aReadBack |
	aViews := GtLWorkSessionViewsExamples new.
	aWorkSession := aViews workSessionWithThreeTurns.
	aBefore := aWorkSession agent currentConversation.
	GtLWorkbenchExamples new
		writeHookRecord: 'sessionend'
		of: aWorkSession
		data: (Dictionary new
				at: 'session_id' put: aBefore conversationId;
				at: 'reason' put: 'clear';
				yourself).
	aWorkSession workbench monitor tick.
	self assert: aBefore runs last hasEnded not.
	self assert: aWorkSession status agentState equals: #waitingForYou.
	aFile := self
			append: (self linesOfTurn: 1 at: aWorkSession now)
			to: aWorkSession agentHome / 'cleared.jsonl'.
	GtLWorkbenchExamples new
		writeHookRecord: 'sessionstart'
		of: aWorkSession
		data: (Dictionary new
				at: 'session_id' put: 'conversation-after-clear';
				at: 'transcript_path' put: aFile fullName;
				at: 'source' put: 'clear';
				yourself).
	aWorkSession workbench monitor tick.
	self assert: aWorkSession agent conversations size equals: 2.
	self
		assert: aWorkSession agent currentConversation conversationId
		equals: 'conversation-after-clear'.
	self
		assert: aWorkSession agent currentConversation transcriptFile basename
		equals: 'cleared.jsonl'.
	self
		assert: (aWorkSession sessionChat shownTurns collect: [ :each | each promptText ])
				asArray
		equals: #('Question 1').
	self assert: aBefore chat turns size equals: 3.
	self assert: aBefore transcriptFile basename equals: 'transcript.jsonl'.
	self
		assert: aBefore runs last endReason
		equals: 'the agent started conversation conversation-after-clear in the same run'.
	self
		assert: aWorkSession agent currentRun launchId
		equals: aBefore runs last launchId.
	self assert: aWorkSession agent currentRun ~~ aBefore runs last.
	self assert: aWorkSession agent currentRun hasEnded not.
	self
		assert: (aWorkSession agent resumeLine includesSubstring: 'conversation-after-clear').
	aSecondWorkbenchImage := GtLWorkbenchExamples new
			secondWorkbenchImageOn: aWorkSession workbench.
	aSecondWorkbenchImage catalog scan.
	aReadBack := aSecondWorkbenchImage workSessions
			detect: [ :each | each name = aWorkSession name ].
	aSecondWorkbenchImage monitor tick.
	self assert: aReadBack agent conversations size equals: 2.
	self
		assert: (aReadBack sessionChat turns collect: [ :each | each promptText ]) asArray
		equals: #('Question 1').
	self assert: aReadBack agent conversations first chat turns size equals: 3.
	^ aWorkSession
]

{ #category : '3 - turns' }
GtLConversationTranscriptExamples >> promptThatQuotesTheCommandTagsIsTheUsersPrompt [
	"Only a user text that starts with Claude Code's command tags is a slash command: a prompt that quotes them stays the user's prompt."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.14 the turns and prompts are those the agent recorded'>
	| aPrompt theLines aChat |
	aPrompt := 'Why does the reader treat <command-name>/x</command-name> as a command?'.
	theLines := {self records user: aPrompt at: self start}
			, (self records
					assistant: 'm1'
					content: {self records text: 'Because of its tags.'}
					context: 10
					output: 1
					at: self start + 1 second).
	aChat := (self
			readTranscript: (self append: theLines to: FileSystem memory / 'transcript.jsonl'))
			chat.
	self
		assert: (aChat turns collect: [ :each | each promptText ]) asArray
		equals: {aPrompt}.
	^ aChat
]

{ #category : 'accessing' }
GtLConversationTranscriptExamples >> readTranscript: aFile [
	"The transcript of a whole Claude Code file, read to its end: its activity is built from gt4llm's entries."

	^ (GtLTranscript on: aFile)
		readWith: nil maxChunks: SmallInteger maxVal;
		yourself
]

{ #category : 'accessing' }
GtLConversationTranscriptExamples >> records [
	^ GtLClaudeTranscriptRecords new
]

{ #category : '5 - a run\'s events' }
GtLConversationTranscriptExamples >> runReportsTheEndOfTheLastTurn [
	"Step 5: a run of the conversation reports the agent's events (here a turn end, as a Stop hook writes it): the last turn ends at that event, which the reason names."

	<gtExample>
	| aConversation aRun theTurns anEndTime |
	aConversation := self conversationOfThreeTurns.
	theTurns := aConversation turns.
	anEndTime := theTurns third lastTime + 1 second.
	aRun := GtLAgentRun new
			launchId: 'L1';
			startedAt: self start - 1 second;
			yourself.
	aRun
		consume: (GtLAgentEvent
				launchId: 'L1'
				kind: #turnEnded
				time: anEndTime).
	aConversation runs add: aRun.
	self assert: aRun isTurnEndedSinceAsked.
	self
		assert: (aConversation endReasonOf: theTurns third)
		equals: 'ended by the turn end run L1 reported' , (aRun timeTextOf: anEndTime).
	^ aConversation
]

{ #category : 'accessing' }
GtLConversationTranscriptExamples >> start [
	^ DateAndTime fromString: '2026-12-02T10:00:00Z'
]

{ #category : '6 - the chat of a work session' }
GtLConversationTranscriptExamples >> theLastAnswerOfAnEarlierConversationIsNotReadAgain [
	"The Conversations view asks every conversation for its last answer at each refresh. Once the chat of an earlier conversation is gone, its last answer is the text found while it was there, and its file is not read again (no chat is made); a read of more of its file finds it again."

	<gtExample>
	<return: #GtLWorkSession>
	| aWorkSession anEarlier aText |
	aWorkSession := GtLWorkSessionViewsExamples new workSessionWithThreeTurns.
	anEarlier := aWorkSession agent currentConversation.
	GtLWorkSessionChatExamples new clear: aWorkSession named: 'after-clear'.
	aText := anEarlier answerText.
	self assert: aText notEmpty.
	Smalltalk garbageCollect.
	self assert: anEarlier liveChat isNil.
	self assert: anEarlier answerText equals: aText.
	self assert: anEarlier liveChat isNil.
	(aWorkSession gtConversationsFor: GtPhlowEmptyView new)
		asElementDo: [ :each | each ].
	self assert: anEarlier liveChat isNil.
	^ aWorkSession
]

{ #category : '11 - the tab' }
GtLConversationTranscriptExamples >> timelineStaysWhileItsLanesDoNotChange [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.13 the Timeline is built again only when its lanes changed'>
	| aViews aWorkSession aScripter aTimelineElement aTimeline |
	aViews := GtLWorkSessionViewsExamples new.
	aWorkSession := aViews workSessionWithThreeHundredTurns.
	aScripter := aViews scripterOn: aWorkSession tab: 'Timeline'.
	aTimelineElement := (aScripter element query // GtLTimelineElement) anyOne.
	aTimeline := aTimelineElement instVarNamed: #timeline.
	aWorkSession announceAspect: #settings.
	aScripter pulseUntilReady.
	self assert: (aTimelineElement instVarNamed: #timeline) == aTimeline.
	aViews
		write: (self linesOfTurn: 301 at: aWorkSession now)
		intoTranscriptOf: aWorkSession.
	aWorkSession workbench monitor tick.
	aScripter pulseUntilReady.
	self assert: (aTimelineElement instVarNamed: #timeline) ~~ aTimeline.
	^ aScripter
]

{ #category : 'examples' }
GtLConversationTranscriptExamples >> touchedTranscriptIsNotRead [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.10 a transcript file that was only touched (a new modification time, no new bytes) is not read: its Last read time stays and no read is announced'>
	| aFile aTranscript aReadAt theReads |
	aFile := self
			append: (self records threeTurnsFrom: self start)
			to: FileSystem memory root / 'transcript.jsonl'.
	aTranscript := GtLTranscript on: aFile.
	self assert: (aTranscript readWith: nil maxChunks: 10).
	aReadAt := aTranscript lastReadAt.
	theReads := OrderedCollection new.
	aTranscript announcer
		when: GtLTranscriptRead
		do: [ :anAnnouncement | theReads add: anAnnouncement ]
		for: self.
	(Delay forMilliseconds: 5) wait.
	aFile writeStreamDo: [ :aStream | aStream setToEnd ].
	self assert: (aTranscript readWith: nil maxChunks: 10) not.
	self assert: aTranscript lastReadAt equals: aReadAt.
	self assert: theReads isEmpty.
	^ aTranscript
]

{ #category : '2 - read in chunks' }
GtLConversationTranscriptExamples >> transcriptOfThreeTurns [
	"Step 2, for a conversation: its transcript owns the file, the reader, the chat it grows and the activity of its facts; until it read the file to its end it is not caught up, and it announces each read."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.10 a conversation shown from its transcript file alone'>
	<return: #GtLTranscript>
	| aTranscript theReads |
	aTranscript := GtLTranscript on: self claudeTranscriptFile.
	aTranscript
		reader: ((GtLSessionEntryReader claudeCodeOn: aTranscript file)
				chunkSize: 2000;
				yourself).
	aTranscript
		keepsChat: true;
		chat.
	theReads := OrderedCollection new.
	aTranscript announcer
		when: GtLTranscriptRead
		do: [ :anAnnouncement | theReads add: anAnnouncement ]
		for: self.
	self assert: (aTranscript readWith: nil maxChunks: 1).
	self assert: aTranscript isCaughtUp not.
	self assert: (aTranscript progressText beginsWith: 'reading: ').
	self assert: (aTranscript readWith: nil maxChunks: 100).
	self assert: aTranscript isCaughtUp.
	self assert: (aTranscript readWith: nil maxChunks: 100) not.
	self assert: aTranscript chat turns size equals: 3.
	self
		assert: (theReads collect: [ :each | each transcript ]) asArray
		equals: {aTranscript.
				aTranscript}.
	self assert: aTranscript lastReadAt notNil.
	^ aTranscript
]

{ #category : '2 - read in chunks' }
GtLConversationTranscriptExamples >> transcriptReadInChunks [
	"Step 2: the reader reads only what was appended since its last read, in bounded chunks; a torn last line waits for its end, and a shorter file is read again from its start."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-7.5 first transcript read is chunked; incremental; partial line kept; reset on truncation'>
	| aFile aReader anActivity aTranscript aChat |
	aFile := FileSystem memory / 'transcript.jsonl'.
	aFile
		writeStreamDo: [ :aStream | 
			self records oneTurnWithASubAgentAndATitle
				do: [ :each | 
					aStream
						nextPutAll: each;
						nextPut: Character lf ].
			aStream nextPutAll: '{"type":"user","message":{"content":"half' ].
	aReader := (GtLSessionEntryReader claudeCodeOn: aFile)
			chunkSize: 100;
			yourself.
	aTranscript := (GtLTranscript on: aFile)
			reader: aReader;
			yourself.
	anActivity := aTranscript activity.
	aChat := aTranscript chat.
	self assert: (aTranscript readWith: nil maxChunks: SmallInteger maxVal).
	self assert: aReader chunksRead > 5.
	self assert: anActivity title equals: 'Debugger stack filter'.
	self assert: aChat turns size equals: 1.
	self assert: anActivity contextSize equals: 21010.
	self assert: anActivity outputTokens equals: 5.
	self
		assert: ((aChat toolCalls select: [ :each | each startsSubagent ])
				collect: [ :each | each inputSummary ]) asArray
		equals: #('Find the filter').
	self assert: anActivity currentTool isNil.
	self assert: anActivity agentVersion equals: '2.1.334'.
	self assert: (aTranscript readWith: nil maxChunks: SmallInteger maxVal) not.
	aFile
		writeStreamDo: [ :aStream | 
			aStream
				setToEnd;
				nextPutAll: ' done"}}';
				nextPut: Character lf ].
	self assert: (aTranscript readWith: nil maxChunks: SmallInteger maxVal).
	self assert: aChat turns last promptText equals: 'half done'.
	aFile
		ensureDelete;
		writeStreamDo: [ :aStream | 
			aStream
				nextPutAll: self records oneTurnWithASubAgentAndATitle first;
				nextPut: Character lf ].
	self assert: (aTranscript readWith: nil maxChunks: SmallInteger maxVal).
	self assert: aChat turns size equals: 1.
	^ anActivity
]

{ #category : '2 - read in chunks' }
GtLConversationTranscriptExamples >> transcriptReplacedByALongerOneIsReadFromItsStart [
	"A transcript replaced by another file, longer than what was read of it, is read again from its start, as a shorter one is."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.14 a transcript file replaced by another, longer one is read again from its start: the chat has only the turns of the new file'>
	| aFile aReader anActivity aStart aTranscript |
	aStart := DateAndTime now.
	aFile := FileSystem memory / 'transcript.jsonl'.
	aFile
		writeStreamDo: [ :aStream | 
			aStream
				nextPutAll: (self records user: 'Only' at: aStart);
				nextPut: Character lf ].
	aReader := GtLSessionEntryReader claudeCodeOn: aFile.
	aTranscript := (GtLTranscript on: aFile)
			reader: aReader;
			yourself.
	aTranscript
		keepsChat: true;
		chat.
	self assert: (aTranscript readWith: nil maxChunks: SmallInteger maxVal).
	self
		assert: (aTranscript chat turns collect: [ :each | each promptText ]) asArray
		equals: #('Only').
	aFile
		ensureDelete;
		writeStreamDo: [ :aStream | 
			aStream
				nextPutAll: (self records
						user: 'Another conversation, with a longer first promptText'
						at: aStart);
				nextPut: Character lf;
				nextPutAll: (self records user: 'Its second promptText' at: aStart + 3 seconds);
				nextPut: Character lf ].
	self assert: (aTranscript readWith: nil maxChunks: SmallInteger maxVal).
	self
		assert: (aTranscript chat turns collect: [ :each | each promptText ]) asArray
		equals: #('Another conversation, with a longer first promptText' 'Its second promptText').
	self assert: aTranscript activity malformedLines equals: 0.
	^ aTranscript
]

{ #category : '3 - turns' }
GtLConversationTranscriptExamples >> transcriptThatStartsWithAnAnswerHasATurnBeforeTheFirstPrompt [
	"A transcript that starts with what the agent wrote, as after a resume, has a turn before the first prompt it shows: the chat makes it one, though it has a time, and the Chats show no prompt for it."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.14 the turns and prompts are those the agent recorded'>
	<return: #GtLSessionChat>
	| theLines aTranscript aChat aTurn |
	theLines := (self records
			assistant: 'm0'
			content: {self records text: 'Resumed work.'}
			context: 10
			output: 1
			at: self start) , {self records user: 'Next' at: self start + 5 seconds}
			, (self records
					assistant: 'm1'
					content: {self records text: 'Next answer.'}
					context: 10
					output: 1
					at: self start + 6 seconds).
	aTranscript := GtLTranscript
			on: (self append: theLines to: FileSystem memory / 'transcript.jsonl').
	aTranscript
		keepsChat: true;
		chat.
	aTranscript readWith: nil maxChunks: 10.
	aChat := aTranscript chat.
	aTurn := aChat turns first.
	self assert: aTurn prompt isNil.
	self assert: aTurn time notNil.
	self assert: aTurn isBeforeFirstPrompt.
	self assert: aChat turns second isBeforeFirstPrompt not.
	self
		assert: ((GtLCondensedChatElement new chat: aChat) messages
				collect: [ :each | each value ]) asArray
		equals: #(#agent #user #agent).
	^ aChat
]

{ #category : '4 - a conversation' }
GtLConversationTranscriptExamples >> turnStatesTellAnEndWithoutATextFromATurnThatDidNotEnd [
	"Two turns without an answer say different things: the agent ended the first without a text (the next turn ended it, and the file shows no answer after its last call), and it did not end the last one, which it works on."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.17 a turn without an answer says whether the agent ended it'>
	<return: #GtLWorkSession>
	| aWorkSession aConversation aStart theLines aChat theTurns aFirst aLast |
	aWorkSession := GtLWorkSessionViewsExamples new workSessionWithThreeTurns.
	aConversation := aWorkSession agent currentConversation.
	aStart := aWorkSession now + 1 hour.
	theLines := {self records user: 'Look at the failing example' at: aStart.
			self records user: 'Fix it' at: aStart + 5 seconds}.
	aConversation transcriptFile ensureDelete.
	self append: theLines to: aConversation transcriptFile.
	aWorkSession workbench monitor tick.
	aChat := aWorkSession sessionChat.
	theTurns := aChat turns.
	self
		assert: (theTurns collect: [ :each | each promptText ]) asArray
		equals: #('Look at the failing example' 'Fix it').
	aFirst := aChat stateOf: theTurns first.
	aLast := aChat stateOf: theTurns last.
	self assert: aFirst kind equals: #noAnswer.
	self
		assert: (aConversation endReasonOf: theTurns first)
		equals: 'ended by the next turn'.
	self assert: aLast kind equals: #working.
	self assert: (aConversation hasEnded: theTurns last) not.
	^ aWorkSession
]

{ #category : 'examples - prompts' }
GtLConversationTranscriptExamples >> userTextsThatStartWithATagArePromptsUnlessClaudeCodeWroteThem [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.14 a user text that starts with a tag is a prompt, unless it is what Claude Code writes itself (a command''s output, a reminder, the shell mode); a slash command the user typed is a turn whose prompt is the command'>
	| aRecords aFile aChat aStart |
	aRecords := GtLClaudeTranscriptRecords new.
	aStart := self start.
	aFile := FileSystem memory root / 'transcript.jsonl'.
	aFile
		writeStreamDo: [ :aStream | 
			{aRecords user: 'First question' at: aStart}
				, (aRecords
						assistant: 'm1'
						content: {aRecords text: 'FIRST ANSWER'}
						context: 10
						output: 1
						at: aStart + 1 second)
				, {aRecords
							user: '<command-message>review is running…</command-message>
<command-name>/review</command-name>
<command-args>src</command-args>'
							at: aStart + 10 seconds}
				, (aRecords
						assistant: 'm2'
						content: {aRecords text: 'REVIEW ANSWER'}
						context: 10
						output: 1
						at: aStart + 11 seconds)
				, {aRecords
							user: '<local-command-stdout>Compacted</local-command-stdout>'
							at: aStart + 15 seconds.
						aRecords
							user: '<div class="x"> why is this div not centred?'
							at: aStart + 20 seconds}
				, (aRecords
						assistant: 'm3'
						content: {aRecords text: 'CSS ANSWER'}
						context: 10
						output: 1
						at: aStart + 21 seconds)
				do: [ :each | 
					aStream
						nextPutAll: each;
						lf ] ].
	aChat := (self readTranscript: aFile) chat.
	self
		assert: (aChat turns collect: [ :each | each promptText ]) asArray
		equals: #('First question' '/review src' '<div class="x"> why is this div not centred?').
	self
		assert: (aChat turns collect: [ :each | each shownAnswerText ]) asArray
		equals: #('FIRST ANSWER' 'REVIEW ANSWER' 'CSS ANSWER').
	^ aChat
]

{ #category : 'examples' }
GtLConversationTranscriptExamples >> workingTurnLastsAtLeastUntilItsLastRecord [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.14 the turn the agent works on lasts until now, and never less than until its last record, also when the clock is behind the agent''s records'>
	<return: #GtLSessionChatTurn>
	| aStart aTurn |
	aStart := DateAndTime
			year: 2026
			month: 12
			day: 2
			hour: 11
			minute: 5
			second: 0.
	aTurn := (GtLSessionChatFixtures new
			chatOfRecords: ({self records user: 'Run the examples' at: aStart}
					, (self records
							assistant: 'm1'
							content: {self records text: 'Running them.'}
							context: 10
							output: 1
							at: aStart + 2 seconds) collect: [ :each | STONJSON fromString: each ]))
			turns first.
	self
		assert: ((GtLSessionChatTurnState working: 'working…' until: aStart + 7 seconds)
				durationTextOf: aTurn)
		equals: '7 s'.
	self
		assert: ((GtLSessionChatTurnState working: 'working…' until: aStart - 1 hour)
				durationTextOf: aTurn)
		equals: '2 s'.
	^ aTurn
]
