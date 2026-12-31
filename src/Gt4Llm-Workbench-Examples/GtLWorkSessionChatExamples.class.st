"
I show the Chat of a work session on gt4llm's chat ({{gtClass:GtLSessionChat}}): the chat its transcript grows equals the chat of the whole file, what it shows as the stored-session viewer shows it (what the agent said before its calls, local and bash-mode commands, image-only prompts, interrupted and rejected calls, left branches, the Sub-agent button), and its live part ({{gtClass:GtLWorkSessionChatRun}}, {{gtClass:GtLWorkSessionLiveChatElement}}): working, waiting for permission, the pending prompt, the extras of a call after an update, a new chat after /clear.
"
Class {
	#name : 'GtLWorkSessionChatExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-UI',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'UI'
}

{ #category : 'examples - one rule set' }
GtLWorkSessionChatExamples >> aBackgroundTasksTurnIsATurnOfItsOwnInTheTimeline [
	"A turn that a background task's notification started, without a prompt, is a turn of its own in the Timeline, as in the Chat, with the time of the notification and a colour of its own, so that it does not look like a part of the turn before it. While the agent works on it, now says what started it, as the Timeline does."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.2 the Timeline shows the turns of the Chat: a turn a background task started is a turn of its own'>
	<return: #GtLWorkSessionTimeline>
	| aWorkSession aTimeline theTurns aLane aTriggered |
	aWorkSession := self workSessionWithRecords: self fixtures triggeredTurnRecords.
	theTurns := aWorkSession sessionChat shownTurns.
	aTriggered := theTurns detect: [ :each | each trigger notNil ].
	aTimeline := GtLWorkSessionTimeline of: aWorkSession.
	aLane := aTimeline lanes detect: [ :each | each object = theTurns asArray ].
	self assert: aLane bars size equals: theTurns size.
	self
		assert: (aLane bars detect: [ :each | each object == aTriggered ]) start
		equals: aTriggered time.
	self
		assert: (GtLWorkSessionTimeline titleOf: aTriggered)
		equals: '(a background task finished)'.
	self
		assert: (aLane bars collect: [ :each | each kind key ]) asArray
		equals: (theTurns
				collect: [ :each | each trigger ifNil: [ #turn ] ifNotNil: [ #triggeredTurn ] ])
				asArray.
	self assert: aTriggered == theTurns last.
	self assert: aWorkSession status agentState equals: #working.
	self assert: aWorkSession nowText equals: 'a background task finished'.
	^ aTimeline
]

{ #category : 'examples - live' }
GtLWorkSessionChatExamples >> aCallOfTheAgentImageHasTheInTheImageButton [
	"A call of the agent image's MCP server gets from the run a small button with the label In the image (GtLWorkSessionChatRun>>#inTheImageButtonOf:), which the chat's element shows after the call's status; the button opens the call as the agent image ran it (GtLImageToolCallExamples>>#chatToolCallOffersTheImageToolCall)."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.2 a call of the agent image''s MCP server has a button in the Chat that opens the call as the agent image ran it'>
	<return: #BlScripter>
	| aScripter aLive aChat theCalls theExtras |
	aScripter := GtLImageToolCallExamples new chatToolCallOffersTheImageToolCall.
	aLive := aScripter element
			allChildrenBreadthFirstDetect: [ :each | each isKindOf: GtLSessionChatElement ]
			ifFound: [ :each | each ]
			ifNone: [ nil ].
	self assert: aLive notNil.
	aChat := aLive chat.
	theCalls := (aChat turns flatCollect: [ :each | each toolCalls ])
			select: [ :each | (aChat run extrasOfToolCall: each) notEmpty ].
	self assert: theCalls size equals: 1.
	theExtras := aChat run extrasOfToolCall: theCalls first.
	self assert: theExtras size equals: 1.
	self assert: (theExtras first isKindOf: BrButton).
	self assert: theExtras first id asSymbol equals: #'tool-call-in-image'.
	self assert: theExtras first label asString equals: 'In the image'.
	self assert: (aLive query // #'tool-call-in-image') all size equals: 1.
	^ aScripter
]

{ #category : 'examples - memory' }
GtLWorkSessionChatExamples >> aChatMadeForAnEarlierConversationLivesUntilAViewAsksForIt [
	"A view (the Timeline, the Conversations) asks for the chat of an earlier conversation, which is gone: a background process makes it, and it is held until the view asks again, over the monitor's ticks, which tell the transcript every time that it does not keep its chat; so it is not made again and again. Once the view has it, only the view keeps it."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-7.5 a chat asked for after part of its file was read is made in the background, once, and lives until the view that asked for it has it'>
	<return: #GtLWorkSession>
	| aWorkSession anEarlier aTranscriptChat aWaited theChats |
	aWorkSession := GtLWorkSessionViewsExamples new workSessionWithThreeTurns.
	anEarlier := aWorkSession agent currentConversation.
	self clear: aWorkSession named: 'after-clear'.
	aTranscriptChat := anEarlier transcript transcriptChat.
	aTranscriptChat reset.
	aTranscriptChat buildInTheBackground.
	aWaited := 0.
	[ aTranscriptChat isBuilding and: [ aWaited < 400 ] ]
		whileTrue: [ (Delay forMilliseconds: 50) wait.
			aWaited := aWaited + 1 ].
	theChats := WeakArray with: aTranscriptChat liveChat.
	self assert: (theChats at: 1) notNil.
	aWorkSession workbench monitor tick.
	aWorkSession workbench monitor tick.
	Smalltalk garbageCollect.
	self assert: aTranscriptChat liveChat == (theChats at: 1).
	self assert: aTranscriptChat chat == (theChats at: 1).
	Smalltalk garbageCollect.
	self assert: aTranscriptChat liveChat isNil.
	^ aWorkSession
]

{ #category : 'examples - memory' }
GtLWorkSessionChatExamples >> aChatMadeForAnEarlierConversationNobodyAsksForIsLetGo [
	"A view asks for the chat of an earlier conversation and is closed before the background process made it: nobody asks for it again, so the transcript holds it for a few ticks of the monitor (GtLTranscriptChat class>>#madeChatTicksLimit) and then lets it go; it is not made again meanwhile."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-7.5 a chat asked for after part of its file was read is made in the background, once, and lives until the view that asked for it has it'>
	<return: #GtLWorkSession>
	| aWorkSession anEarlier aTranscriptChat aWaited theChats |
	aWorkSession := GtLWorkSessionViewsExamples new workSessionWithThreeTurns.
	anEarlier := aWorkSession agent currentConversation.
	self clear: aWorkSession named: 'after-clear'.
	aTranscriptChat := anEarlier transcript transcriptChat.
	aTranscriptChat reset.
	aTranscriptChat buildInTheBackground.
	aWaited := 0.
	[ aTranscriptChat isBuilding and: [ aWaited < 400 ] ]
		whileTrue: [ (Delay forMilliseconds: 50) wait.
			aWaited := aWaited + 1 ].
	theChats := WeakArray with: aTranscriptChat liveChat.
	self assert: (theChats at: 1) notNil.
	GtLTranscriptChat madeChatTicksLimit
		timesRepeat: [ aWorkSession workbench monitor tick ].
	Smalltalk garbageCollect.
	self assert: aTranscriptChat liveChat == (theChats at: 1).
	aWorkSession workbench monitor tick.
	Smalltalk garbageCollect.
	self assert: (theChats at: 1) isNil.
	self assert: aTranscriptChat liveChat isNil.
	self assert: aTranscriptChat isBuilding not.
	^ aWorkSession
]

{ #category : 'examples - memory' }
GtLWorkSessionChatExamples >> aChatMadeInTheBackgroundForAnEarlierConversationIsLetGo [
	"A chat the monitor's read had made in the background for the current conversation, which no Chat asked for, is let go when the conversation stops being the current one (GtLTranscriptChat>>#keepsChat:): it is collected."

	<gtExample>
	<return: #GtLWorkSession>
	| aViews aWorkSession aTranscript theChats aWaited |
	aViews := GtLWorkSessionViewsExamples new.
	aWorkSession := aViews workSessionWithThreeHundredTurns.
	aTranscript := aWorkSession agent currentConversation transcript.
	aTranscript transcriptChat reset.
	aWorkSession workbench monitor tick.
	aWaited := 0.
	[ aTranscript isMakingItsChat and: [ aWaited < 400 ] ]
		whileTrue: [ (Delay forMilliseconds: 50) wait.
			aWaited := aWaited + 1 ].
	self assert: aTranscript isMakingItsChat not.
	theChats := WeakArray new: 1.
	theChats at: 1 put: aTranscript liveChat.
	self assert: (theChats at: 1) turns size equals: 300.
	self clear: aWorkSession named: 'after-clear'.
	self assert: aTranscript keepsChat not.
	Smalltalk garbageCollect.
	self assert: (theChats at: 1) isNil.
	^ aWorkSession
]

{ #category : 'examples - following' }
GtLWorkSessionChatExamples >> aChatOfFewTurnsInASmallPaneOpensAtItsEndAndFollows [
	"A Chat of three turns that is a little taller than its pane opens at its end once the rows have their real heights, and a turn that comes is followed, in a small pane as in a large one: the end is reached on the rows as the layouts measure them, also when a row grows after a layout that showed the end (GtLSessionChatElement>>#onListLayoutDone)."

	<gtExample>
	<return: #Array>
	| theResults |
	theResults := {640 @ 600.
			760 @ 900.
			1280 @ 600.
			640 @ 400}
			collect: [ :anExtent | anExtent -> (self chatOfFewTurnsInPane: anExtent) ].
	theResults
		do: [ :each | 
			self
				assert: each value = #(true true 4)
				description: [ 'at ' , each key printString , ': ' , each value printString ] ].
	^ theResults
]

{ #category : 'examples - following' }
GtLWorkSessionChatExamples >> aChatOpenedOnLongTurnsShowsItsEnd [
	"A Chat opened on a long conversation whose turns are high shows the end of its last turn, not a place the estimated row heights give."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.9 the Chat keeps what the user reads while the agent writes'>
	| aViews aWorkSession aScripter aChat |
	aViews := GtLWorkSessionViewsExamples new.
	aWorkSession := aViews workSessionWithThreeTurns.
	self
		writeLongTurnsFrom: 1
		to: 40
		at: aWorkSession agent currentRun startedAt + 600 seconds
		into: aWorkSession.
	aWorkSession workbench monitor
		tick;
		tick;
		tick.
	aScripter := aViews scripterOn: aWorkSession tab: 'Chat'.
	aChat := aViews liveChatIn: aScripter.
	self assert: aChat list items size equals: 43.
	self assert: aChat isAtTheEnd.
	self assert: (self lastBoundTurnIndexIn: aChat) equals: 43.
	^ aScripter
]

{ #category : 'examples - states' }
GtLWorkSessionChatExamples >> aChatWhoseBuildFailedSaysWhatWentWrong [
	"The notice of a chat without turns says what went wrong when its chat could not be made in the background."

	<gtExample>
	<return: #GtLWorkSession>
	| aWorkSession aConversation aTranscript aHolder aDeadline aPlaceholder |
	aWorkSession := GtLWorkSessionViewsExamples new workSessionWithThreeTurns.
	aConversation := aWorkSession agent currentConversation.
	aTranscript := aConversation transcript.
	aHolder := GtLFailingTranscriptChat on: aTranscript.
	aHolder run: (aWorkSession chatRunOf: aConversation).
	aTranscript transcriptChat: aHolder.
	aPlaceholder := aHolder chatWhileItIsMade.
	aDeadline := DateAndTime now + 10 seconds.
	[ aTranscript isMakingItsChat and: [ DateAndTime now < aDeadline ] ]
		whileTrue: [ (Delay forMilliseconds: 10) wait ].
	self
		assert: (aPlaceholder run noticeIn: aPlaceholder)
		equals: 'The Chat could not read the transcript: Error: the transcript cannot be decoded'.
	^ aWorkSession
]

{ #category : 'examples - conversations' }
GtLWorkSessionChatExamples >> aCodexChatMadeAfterItsRolloutWasReadHasEveryTurn [
	"A Codex rollout has no stored session in gt4llm: its transcript's chat grows on the agent kind's entry reader (GtLSessionChat class>>#growingWith:) and, made after the rollout was read, catches up with what was read (GtLSessionChat>>#readUpTo:): it holds what the chat of the whole file holds, and names its agent by its kind."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.2 a Codex conversation has a Chat with every turn of its rollout, also when the Chat is made after the rollout was read, and the Chat names the agent by its kind'>
	<return: #GtLSessionChat>
	| aWorkSession aFile aTranscript aChat aWhole |
	aWorkSession := GtLWorkbenchCodexSessionExamples new
			idComesFromTheRolloutWithoutHooks.
	aFile := aWorkSession agent currentConversation transcriptFile.
	aTranscript := GtLTranscript on: aFile.
	[ aTranscript readWith: aWorkSession spec agentKind maxChunks: 100 ] whileTrue.
	self assert: aTranscript chat turns notEmpty.
	aChat := aTranscript chat.
	aWhole := GtLSessionChat on: (GtLSessionEntryReader codexOn: aFile) readAll.
	self assert: aChat entries entries size equals: aWhole entries entries size.
	self
		assert: (aChat turns collect: [ :each | each promptText ]) asArray
		equals: (aWhole turns collect: [ :each | each promptText ]) asArray.
	self assert: aChat turns first promptText notEmpty.
	self assert: aChat agentName equals: 'Codex'.
	^ aChat
]

{ #category : 'examples - conversations' }
GtLWorkSessionChatExamples >> aCodexChatMadeBeforeItsRolloutWasReadIsACodexChat [
	"A Codex conversation's Chat asked for before the monitor read the rollout (after a restart, before the first tick) grows on Codex's entry reader and is named Codex: the work session gives its agent kind to the transcript's chat (GtLTranscript>>#chatShownWith:ofAgentKind:); the reads that follow grow it to every turn of the rollout."

	<gtExample>
	<return: #GtLSessionChat>
	| aWorkSession aConversation aTranscript aChat aWhole |
	aWorkSession := GtLWorkbenchCodexSessionExamples new
			idComesFromTheRolloutWithoutHooks.
	aConversation := aWorkSession agent currentConversation.
	aTranscript := GtLTranscript on: aConversation transcriptFile.
	aConversation transcript: aTranscript.
	self assert: aTranscript hasReadSomething not.
	aChat := aWorkSession sessionChat.
	self assert: aChat agentName equals: 'Codex'.
	self assert: aChat turns isEmpty.
	[ aWorkSession readTranscriptOf: aConversation maxChunks: 100 ] whileTrue.
	self assert: aWorkSession sessionChat == aChat.
	aWhole := GtLSessionChat
			on: (GtLSessionEntryReader codexOn: aConversation transcriptFile) readAll.
	self
		assert: (aChat turns collect: [ :each | each promptText ]) asArray
		equals: (aWhole turns collect: [ :each | each promptText ]) asArray.
	self assert: aChat agentName equals: 'Codex'.
	^ aChat
]

{ #category : 'examples - one rule set' }
GtLWorkSessionChatExamples >> aFirstTurnAfterClearTheNextPromptEndedIsAnsweredEverywhere [
	"After /clear, the first turn of the new conversation that the next prompt ended is answered in the Chat, in the condensed chat and in the Timeline: its bar ends with its last record."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.12 a new conversation in the same run is a new conversation'>
	<return: #GtLWorkSession>
	| aWorkSession aChat aFirst aTimeline aBar |
	aWorkSession := self views workSessionWithThreeTurns.
	self clear: aWorkSession named: 'conversation-after-clear'.
	aWorkSession system clock advance: 5 seconds.
	GtLWorkbenchExamples new
		writeHookRecord: 'userpromptsubmit'
		of: aWorkSession
		data: {'prompt' -> 'Next after clear'} asDictionary.
	aWorkSession workbench monitor tick.
	aChat := aWorkSession sessionChat.
	aFirst := aChat shownTurns first.
	self assert: (aChat stateOf: aFirst) kind equals: #answered.
	self assert: (aChat stateOf: aChat shownTurns last) kind equals: #working.
	aTimeline := GtLWorkSessionTimeline of: aWorkSession.
	aBar := (aTimeline lanes flatCollect: [ :each | each bars ])
			detect: [ :each | each object == aFirst ].
	self assert: aBar end equals: aFirst lastTime.
	self assertTheChatsOfTheWorkSessionAgree: aWorkSession.
	^ aWorkSession
]

{ #category : 'examples - memory' }
GtLWorkSessionChatExamples >> aLastAnswerViewMakesNoChatInTheMonitorsTick [
	"With a Last answer view open (its work session's chat source announces to it: GtLWorkSessionChatSource>>#announcer), /resume back to a conversation whose chat is gone: the monitor's tick, which tells the view that the work session changed, does not make that chat (GtLWorkSessionChatSource>>#lastAnswerSignature); a background process does, below the example's priority, and once it has made it the view hears that the last answer is that conversation's again (that of its turn 299: the last turn has not ended) (GtLTranscript>>#announceChatMade)."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-7.5 a chat asked for after part of its file was read is made in the background, never in the UI process nor in the monitor''s tick'>
	<return: #GtLWorkSession>
	| aWorkSession anEarlier aLater aTranscriptChat theAnnouncements aWaited |
	aWorkSession := GtLWorkSessionViewsExamples new
			workSessionWithThreeHundredTurns.
	anEarlier := aWorkSession agent currentConversation.
	self clear: aWorkSession named: 'after-clear'.
	aLater := aWorkSession agent currentConversation.
	aTranscriptChat := anEarlier transcript transcriptChat.
	aTranscriptChat reset.
	theAnnouncements := OrderedCollection new.
	aWorkSession chatSource announcer
		when: GtLLastAnswerChanged
		do: [ :each | theAnnouncements add: each ]
		for: self.
	aWorkSession system clock advance: 2 seconds.
	GtLWorkbenchExamples new
		writeHookRecord: 'sessionend'
		of: aWorkSession
		data: (Dictionary new
				at: 'session_id' put: aLater conversationId;
				at: 'reason' put: 'resume';
				yourself).
	aWorkSession workbench monitor tick.
	GtLWorkbenchExamples new
		writeHookRecord: 'sessionstart'
		of: aWorkSession
		data: (Dictionary new
				at: 'session_id' put: anEarlier conversationId;
				at: 'transcript_path' put: anEarlier transcriptFile fullName;
				at: 'source' put: 'resume';
				yourself).
	aWorkSession workbench monitor tick.
	self assert: aWorkSession agent currentConversation == anEarlier.
	self assert: aTranscriptChat liveChat isNil.
	aWaited := 0.
	[ aTranscriptChat liveChat isNil and: [ aWaited < 400 ] ]
		whileTrue: [ (Delay forMilliseconds: 50) wait.
			aWaited := aWaited + 1 ].
	self assert: aTranscriptChat liveChat turns size equals: 300.
	self assert: theAnnouncements notEmpty.
	self assert: aWorkSession lastAnswer text equals: 'Answer **299**'.
	^ aWorkSession
]

{ #category : 'examples - memory' }
GtLWorkSessionChatExamples >> aPendingTurnOfAnEarlierConversationDoesNotKeepItsChat [
	"After /clear while a prompt was pending (the working turn of a prompt the transcript does not show yet), the earlier conversation's run forgets the turn of that prompt (GtLWorkSessionChatRun>>#forgetPendingTurn), so that once its Chat is closed nothing keeps the earlier chat: two garbage collections, as a closed element's events may hold it through the first, collect it."

	<gtExample>
	<return: #GtLWorkSession>
	| aViews aWorkSession aScripter theChats anEarlier |
	aViews := GtLWorkSessionViewsExamples new.
	aWorkSession := aViews promptQueuedInTheSecondTheTurnEndedIsTheWorkingTurn.
	aScripter := BlScripter new
			extent: 900 @ 600;
			element: (GtLWorkSessionLiveChatElement new workSession: aWorkSession);
			yourself.
	aScripter pulseUntilReady.
	theChats := WeakArray new: 1.
	theChats at: 1 put: aScripter element chat.
	self
		assert: ((theChats at: 1) stateOf: (theChats at: 1) shownTurns last) kind
		equals: #working.
	anEarlier := self clear: aWorkSession named: 'after-clear'.
	aScripter pulseUntilReady.
	self assert: (aScripter element chat == (theChats at: 1)) not.
	aScripter := nil.
	Smalltalk garbageCollect.
	Smalltalk garbageCollect.
	self assert: (theChats at: 1) isNil.
	self assert: anEarlier transcript liveChat isNil.
	^ aWorkSession
]

{ #category : 'examples - what the chat shows' }
GtLWorkSessionChatExamples >> aRetriedAnswerIsHiddenUntilLeftBranches [
	"The answer a retry left is not the answer of its turn: the Chat hides it until its Left branches toggle shows it, and the toggle changes the view only, not the chat the transcript grows."

	<gtExample>
	<return: #BlScripter>
	| aScripter aLive theAnswers |
	aScripter := self
			chatScripterOn: (self workSessionWithRecords: self fixtures realShapeRecords).
	aLive := self views liveChatIn: aScripter.
	theAnswers := [ ((aLive query // #'session-chat-answer') all
			, (aLive query // #'session-chat-left-answer') all
			collect: [ :each | each text asString ]) asArray ].
	self
		assert: (theAnswers value anySatisfy: [ :each | each includesSubstring: 'retried' ]) not.
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Show the left branches';
				id: #'session-chat-left-branches' ].
	aScripter pulseUntilReady.
	self
		assert: (theAnswers value anySatisfy: [ :each | each includesSubstring: 'retried' ]).
	self assert: aLive chat includesLeftBranches not.
	^ aScripter
]

{ #category : 'examples - one rule set' }
GtLWorkSessionChatExamples >> aRetriedAnswerIsNotTheLastAnswer [
	"Claude Code's real-shaped transcript has an answer that a retry left: the Last answer, the summary the workbench MCP tools answer and the Chat show the answer of the latest branch, never the retried one."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.2 the last answer is the answer of the latest branch: a retried answer is not the last answer'>
	<return: #GtLWorkSession>
	| aWorkSession anAnswer aChat |
	aWorkSession := self workSessionWithRecords: self fixtures realShapeRecords.
	anAnswer := aWorkSession lastAnswer.
	self assert: anAnswer notNil.
	self
		assert: (anAnswer text includesSubstring: 'An answer that was retried.') not.
	aChat := aWorkSession sessionChat.
	self assert: anAnswer turn chat == aChat.
	self assert: anAnswer text equals: anAnswer turn shownAnswerText.
	self
		assert: (GtLWorkSessionSummary of: aWorkSession) lastAnswer
		equals: anAnswer text.
	^ aWorkSession
]

{ #category : 'examples - following' }
GtLWorkSessionChatExamples >> aScrollbarSeekUpThenLastTurnFollowsTheAgentAgain [
	"A user who moved up with the scrollbar stays there while the agent writes; Last turn shows the end, and the turns the agent writes then are followed."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.9 the Chat keeps what the user reads while the agent writes'>
	<return: #BlScripter>
	| aWorkSession aScripter aChat aStart aFirst |
	aScripter := self theChatFollowsTheAgentThroughLongAnswers.
	aChat := aScripter element
			allChildrenBreadthFirstDetect: [ :each | each isKindOf: GtLWorkSessionLiveChatElement ]
			ifFound: [ :each | each ]
			ifNone: [ nil ].
	aWorkSession := aChat workSession.
	aStart := aWorkSession agent currentRun startedAt + 600 seconds.
	GtLSessionChatElementExamples new seekScrollbarOf: aScripter to: 0.25.
	self assert: aChat isAtTheEnd not.
	aFirst := self firstBoundTurnIndexIn: aChat.
	self
		writeLongTurnsFrom: 7
		to: 7
		at: aStart
		into: aWorkSession.
	aWorkSession workbench monitor tick.
	aScripter pulseUntilReady.
	self assert: aChat isAtTheEnd not.
	self assert: (self firstBoundTurnIndexIn: aChat) equals: aFirst.
	BlSpace simulateClickOn: (aChat query // #'session-chat-last-turn') anyOne.
	aScripter pulseUntilReady.
	self assert: aChat isAtTheEnd.
	self
		writeLongTurnsFrom: 8
		to: 8
		at: aStart
		into: aWorkSession.
	aWorkSession workbench monitor tick.
	aScripter pulseUntilReady.
	self assert: aChat isAtTheEnd.
	self assert: (self lastBoundTurnIndexIn: aChat) equals: 11.
	^ aScripter
]

{ #category : 'examples - run' }
GtLWorkSessionChatExamples >> aSessionWaitingForPermissionSaysSo [
	"A permission prompt of the agent (a Notification hook of the kind permission_prompt) makes the turn the agent works on wait for the user's permission: the chat's state says so, and the turn's caption in the Chat says waiting for your permission (GtLSessionChatTurnElement>>#agentCaptionParts)."

	<gtExample>
	<return: #GtLSessionChat>
	| aWorkSession aChat aScripter aCaption |
	aWorkSession := self views workSessionWithThreeTurns.
	GtLWorkbenchExamples new
		writeHookRecord: 'notification'
		of: aWorkSession
		data: {'notification_type' -> 'permission_prompt'.
				'message' -> 'Claude needs your permission to use Bash'} asDictionary.
	aWorkSession workbench monitor tick.
	aChat := aWorkSession sessionChat.
	self
		assert: (aChat stateOf: aChat turns last) kind
		equals: #waitingForPermission.
	aScripter := BlScripter new
			extent: 900 @ 600;
			element: (GtLWorkSessionLiveChatElement new workSession: aWorkSession);
			yourself.
	aScripter pulseUntilReady.
	aCaption := ((aScripter element query // GtLSessionChatTurnElement) all
			detect: [ :each | each turn == aChat turns last ]) agentCaptionParts.
	self
		assert: (aCaption anySatisfy: [ :each | each asString = 'waiting for your permission' ]).
	^ aChat
]

{ #category : 'examples - one rule set' }
GtLWorkSessionChatExamples >> aStopHookEndsTheTurnBeforeABashCommand [
	"A bash-mode command the user ran after the agent's answer (! git status) is a turn of the Chat, a local command: it does not end the agent's turn, and the Stop hook after it does; the answer is the last answer and no view says the turn did not end."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.2 a turn has an answer only once the agent ended it: a local command after it does not end it, its Stop hook does'>
	<return: #GtLWorkSession>
	| aViews aWorkbenchExamples theRecords aWorkSession aTime aChat aTurn |
	aViews := GtLWorkSessionViewsExamples new.
	aWorkbenchExamples := GtLWorkbenchExamples new.
	theRecords := aViews records.
	aWorkSession := aWorkbenchExamples createdWorkSession.
	aTime := aWorkSession agent currentRun startedAt + 2 seconds.
	self
		workSession: aWorkSession
		withLines: {theRecords user: 'Say hello' at: aTime}
				, (theRecords
						assistant: 'm1'
						content: {theRecords text: 'Hello.'}
						context: 1000
						output: 10
						at: aTime + 1 second)
				, {theRecords user: '<bash-input>git status</bash-input>' at: aTime + 2 seconds.
						theRecords
							user: '<bash-stdout>nothing to commit</bash-stdout><bash-stderr></bash-stderr>'
							at: aTime + 2 seconds}.
	aChat := aWorkSession sessionChat.
	self assert: aChat turns last isLocalCommand.
	aTurn := aChat turns first.
	self
		assert: (aWorkSession agent currentConversation lastAgentTurnIn: aChat) == aTurn.
	self assert: (aWorkSession agent currentConversation endReasonOf: aTurn) isNil.
	aWorkSession system clock advance: 10 seconds.
	aWorkbenchExamples
		writeHookRecord: 'stop'
		of: aWorkSession
		data: {'last_assistant_message' -> 'Hello.'} asDictionary.
	aWorkSession workbench monitor tick.
	self assert: (aWorkSession agent currentConversation endReasonOf: aTurn) notNil.
	self assert: aWorkSession lastAnswer text equals: 'Hello.'.
	self assert: (aChat stateOf: aTurn) kind equals: #answered.
	self assert: (aChat stateOf: aChat turns last) kind equals: #localCommand.
	self assert: (aWorkSession nowText beginsWith: 'answered: Hello.').
	self assertTheChatsOfTheWorkSessionAgree: aWorkSession.
	^ aWorkSession
]

{ #category : 'examples - one rule set' }
GtLWorkSessionChatExamples >> aStopHooksAnswerBeforeTheFileHasItIsTheSameInEveryView [
	"A Stop hook carries the agent's answer before the transcript has its final message: the Chat and the condensed chat say that the turn was answered and that the answer is not in the transcript yet, with its text, the Last answer and now are that answer."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.2 the answer a Stop hook carries is the answer of the turn in every view until the transcript has it'>
	<return: #GtLWorkSession>
	| aViews aWorkbenchExamples theRecords aWorkSession aTime aChat aTurn aState |
	aViews := GtLWorkSessionViewsExamples new.
	aWorkbenchExamples := GtLWorkbenchExamples new.
	theRecords := aViews records.
	aWorkSession := aWorkbenchExamples createdWorkSession.
	aTime := aWorkSession agent currentRun startedAt + 2 seconds.
	self
		workSession: aWorkSession
		withLines: {theRecords user: 'Say hello' at: aTime}.
	aWorkSession system clock advance: 10 seconds.
	aWorkbenchExamples
		writeHookRecord: 'stop'
		of: aWorkSession
		data: {'last_assistant_message' -> 'Hello from the hook.'} asDictionary.
	aWorkSession workbench monitor tick.
	aChat := aWorkSession sessionChat.
	aTurn := aChat shownTurns last.
	aState := aChat stateOf: aTurn.
	self assert: aState kind equals: #notInTheFileYet.
	self assert: (aState text includesSubstring: 'Hello from the hook.').
	self
		assert: ((GtLCondensedMessageElement agentInfoPartsOf: aTurn state: aState)
				includes: aState text).
	self assert: aWorkSession lastAnswer text equals: 'Hello from the hook.'.
	self
		assert: (GtLWorkSessionSummary of: aWorkSession) lastAnswer
		equals: 'Hello from the hook.'.
	self assertTheChatsOfTheWorkSessionAgree: aWorkSession.
	^ aWorkSession
]

{ #category : 'examples - what the chat shows' }
GtLWorkSessionChatExamples >> aSubagentCallHasItsButtonAndOpensTheCallWithItsUsage [
	"A call that started a sub-agent has a Sub-agent button below it; a click on the call opens the call of the chat (GtLWorkSessionChatRun>>#toolCallToOpen:), whose views show its input and, when Claude Code reports it, the sub-agent's usage."

	<gtExample>
	<return: #BlScripter>
	| aWorkSession aScripter aTurn aTask anOpened |
	aWorkSession := self views workSessionWithThreeTurns.
	aScripter := self chatScripterOn: aWorkSession.
	aTurn := (self views turnElementsIn: aScripter element) second.
	self views expandWorkOf: aTurn in: aScripter.
	self assert: (aTurn query // #'session-chat-subagent') all size equals: 1.
	aTask := (aTurn query // #'session-chat-tool-call') all
			detect: [ :each | 
				(each query // #'session-chat-tool-name') all
					anySatisfy: [ :aBadge | (GtLSessionChatElementExamples new textsIn: aBadge) includes: 'Task' ] ].
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Open the Task call';
				onChildFromBlock: [ :anElement | aTask ] ].
	aScripter pulseUntilReady.
	anOpened := GtLImageToolCallExamples new objectOfTheLastPageIn: aScripter.
	self assert: anOpened class equals: GtLSessionChatToolCall.
	self assert: anOpened startsSubagent.
	self
		assert: ((self views tabLabelsOfTheLastPageIn: aScripter) includes: 'Input').
	^ aScripter
]

{ #category : 'examples - growing' }
GtLWorkSessionChatExamples >> aTranscriptReplacedByOneOfAsManyTurnsShowsItsNewTurns [
	"A transcript replaced by a file of as many turns, at other times, is read again from its start: the chat shows the turns of the new file, each ended by the next one, and the last answer is the new file's."

	<gtExample>
	<return: #GtLWorkSession>
	| aWorkSession aConversation aChat aFile aStart theLines |
	aWorkSession := GtLWorkSessionViewsExamples new workSessionWithThreeTurns.
	aConversation := aWorkSession agent currentConversation.
	self assert: aWorkSession sessionChat turns size equals: 3.
	aFile := aConversation transcriptFile.
	aStart := aWorkSession now + 1 hour.
	theLines := (1 to: 3)
			flatCollect: [ :i | 
				GtLConversationTranscriptExamples new
					linesOfTurn: 10 + i
					at: aStart + (i * 10) seconds ].
	aFile ensureDelete.
	aFile
		writeStreamDo: [ :aStream | 
			theLines
				do: [ :each | 
					aStream
						nextPutAll: each;
						lf ] ].
	aWorkSession workbench monitor tick.
	aChat := aWorkSession sessionChat.
	self
		assert: (aChat turns collect: [ :each | each promptText ]) asArray
		equals: #('Question 11' 'Question 12' 'Question 13').
	self
		assert: (aChat turns allButLast collect: [ :each | aConversation endReasonOf: each ])
				asSet
		equals: (Set with: 'ended by the next turn').
	^ aWorkSession
]

{ #category : 'examples - states' }
GtLWorkSessionChatExamples >> aTurnABackgroundTaskStartedEndsWithItsStopHook [
	"A background task's notification starts a turn that the agent answers and a Stop hook ends: the Chat says that it is answered, as the condensed chat does: a turn of its own, the last turn of the agent (GtLAgentConversation>>#lastAgentTurnIn:), which its Stop hook ends."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.2 a turn has an answer only once the agent ended it: a turn a background task started ends with the Stop hook after it'>
	<return: #GtLWorkSession>
	| aViews aWorkbenchExamples theRecords aWorkSession aTime aFile aChat |
	aViews := GtLWorkSessionViewsExamples new.
	aWorkbenchExamples := GtLWorkbenchExamples new.
	theRecords := aViews records.
	aWorkSession := aWorkbenchExamples createdWorkSession.
	aTime := aWorkSession agent currentRun startedAt + 2 seconds.
	aFile := aViews
			write: {theRecords user: 'Run the tests in the background' at: aTime}
					, (theRecords
							assistant: 'm1'
							content: {theRecords text: 'Started the tests.'}
							context: 1000
							output: 10
							at: aTime + 1 second)
			intoTranscriptOf: aWorkSession.
	aWorkbenchExamples
		writeHookRecord: 'sessionstart'
		of: aWorkSession
		data: (Dictionary new
				at: 'session_id' put: aWorkSession agent currentConversation conversationId;
				at: 'transcript_path' put: aFile fullName;
				yourself).
	aWorkSession workbench monitor tick.
	aWorkSession system clock advance: 10 seconds.
	aWorkbenchExamples
		writeHookRecord: 'stop'
		of: aWorkSession
		data: {'last_assistant_message' -> 'Started the tests.'} asDictionary.
	aWorkSession workbench monitor tick.
	aWorkSession system clock advance: 20 seconds.
	aTime := aWorkSession now.
	aViews
		write: {theRecords
					user: '<task-notification><task-id>bg1</task-id><status>completed</status><summary>Background command "make test" completed</summary></task-notification>'
					at: aTime}
				, (theRecords
						assistant: 'm2'
						content: {theRecords text: 'The tests passed.'}
						context: 1100
						output: 10
						at: aTime + 1 second)
		intoTranscriptOf: aWorkSession.
	aWorkSession workbench monitor tick.
	aWorkSession system clock advance: 5 seconds.
	aWorkbenchExamples
		writeHookRecord: 'stop'
		of: aWorkSession
		data: {'last_assistant_message' -> 'The tests passed.'} asDictionary.
	aWorkSession workbench monitor tick.
	aChat := aWorkSession sessionChat.
	self assert: aChat shownTurns size equals: 2.
	self assert: aChat shownTurns last prompt isNil.
	self assert: (aChat stateOf: aChat shownTurns last) kind equals: #answered.
	self assertTheChatsOfTheWorkSessionAgree: aWorkSession.
	^ aWorkSession
]

{ #category : 'examples - states' }
GtLWorkSessionChatExamples >> aTurnEndedWithoutAnAnswerAfterAnAnsweredOneHasNoAnswer [
	"A Stop hook that carried an answer ends the first turn; the second turn has only a call and a Stop hook without an answer ends it: the Chat says that it has no answer, as the condensed chat does, and not that an answer is still to come (the run's answer is the first turn's: GtLWorkSessionChatRun>>#hasAnAnswerNotInTheFile). The first turn has only an interim text in the file, which the condensed chat takes for an answer and the Chat does not (DEC-94), so only the last turns are compared."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.2 a turn has an answer only once the agent ended it, and a turn the agent ended without a text has no answer'>
	<return: #GtLWorkSession>
	| aViews aWorkbenchExamples theRecords aWorkSession aTime aChat |
	aViews := GtLWorkSessionViewsExamples new.
	aWorkbenchExamples := GtLWorkbenchExamples new.
	theRecords := aViews records.
	aWorkSession := aViews stopHookInTheSecondOfTheLastRecordEndsTheTurn.
	aWorkSession system clock advance: 10 seconds.
	aTime := aWorkSession now.
	aWorkbenchExamples
		writeHookRecord: 'userpromptsubmit'
		of: aWorkSession
		data: {'prompt' -> 'Second'} asDictionary.
	aWorkSession workbench monitor tick.
	aViews
		write: {theRecords user: 'Second' at: aTime}
				, (theRecords
						assistant: 'm2'
						content: {theRecords
									tool: 'Bash'
									id: 't2'
									input: {'command' -> 'pwd'} asOrderedDictionary}
						context: 1100
						output: 10
						at: aTime + 1 second)
				, {theRecords
							result: 't2'
							content: '/work'
							failed: false
							at: aTime + 2 seconds}
		intoTranscriptOf: aWorkSession.
	aWorkSession workbench monitor tick.
	aWorkSession system clock advance: 5 seconds.
	aWorkbenchExamples
		writeHookRecord: 'stop'
		of: aWorkSession
		data: Dictionary new.
	aWorkSession workbench monitor tick.
	aChat := aWorkSession sessionChat.
	self assert: (aChat stateOf: aChat shownTurns last) kind equals: #noAnswer.
	self assertTheChatsOfTheWorkSessionAgree: aWorkSession.
	^ aWorkSession
]

{ #category : 'examples - answers' }
GtLWorkSessionChatExamples >> aTurnTheNextPromptEndsHasEndedForTheLastAnswerToo [
	"Without a Stop hook, the run's next prompt ends the turn before it while the transcript does not show that prompt yet: the conversation decides it (GtLAgentConversation>>#endReasonOf:), so the Chat says why the turn ended and the Last answer is that turn's answer, from the same rule."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.2 a turn ends when the next prompt follows it, also before the transcript shows that prompt: the Chat and the Last answer read the same end'>
	<return: #GtLWorkSession>
	| aWorkSession aMonitor aTurn aChat |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aMonitor := aWorkSession workbench monitor.
	GtLWorkbenchScriptingExamples new
		transcriptOf: aWorkSession
		prompt: 'First'
		answer: 'FIRST DONE'
		at: aWorkSession agent currentRun startedAt + 18 seconds.
	aWorkSession system clock advance: 20 seconds.
	aMonitor tick.
	aChat := aWorkSession sessionChat.
	aTurn := aChat turns last.
	self assert: (aWorkSession agent currentConversation hasEnded: aTurn) not.
	self assert: aWorkSession lastAnswer isNil.
	aWorkSession system clock advance: 5 seconds.
	GtLWorkbenchExamples new
		writeHookRecord: 'userpromptsubmit'
		of: aWorkSession
		data: {'prompt' -> 'Second'} asDictionary.
	aMonitor tick.
	self
		assert: (aWorkSession agent currentConversation endReasonOf: aTurn)
		equals: 'ended by the next prompt, which the transcript does not show yet'.
	self
		assert: (aChat critical: [ (aChat stateOf: aTurn) reason ])
		equals: 'ended by the next prompt, which the transcript does not show yet'.
	self assert: aWorkSession lastAnswer turn == aTurn.
	self assert: aWorkSession lastAnswer text equals: 'FIRST DONE'.
	^ aWorkSession
]

{ #category : 'examples - following' }
GtLWorkSessionChatExamples >> aUserWhoScrolledUpStaysAndBackAtTheEndFollowsAgain [
	"A user who scrolled up keeps reading where they are while the agent writes; scrolled back down to the end, the Chat follows the agent again, since only being at the end when content comes counts."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.9 the Chat keeps what the user reads while the agent writes'>
	| aWorkSession aScripter aChat aStart aFirst |
	aScripter := self theChatFollowsTheAgentThroughLongAnswers.
	aChat := aScripter element
			allChildrenBreadthFirstDetect: [ :each | each isKindOf: GtLWorkSessionLiveChatElement ]
			ifFound: [ :each | each ]
			ifNone: [ nil ].
	aWorkSession := aChat workSession.
	aStart := aWorkSession agent currentRun startedAt + 600 seconds.
	aChat scrollable scrollBy: 0 @ -600.
	aScripter pulseUntilReady.
	self assert: aChat isAtTheEnd not.
	aFirst := self firstBoundTurnIndexIn: aChat.
	self
		writeLongTurnsFrom: 7
		to: 8
		at: aStart
		into: aWorkSession.
	aWorkSession workbench monitor tick.
	aScripter pulseUntilReady.
	self assert: aChat list items size equals: 11.
	self assert: aChat isAtTheEnd not.
	self assert: (self firstBoundTurnIndexIn: aChat) equals: aFirst.
	aChat scrollable scrollBy: 0 @ 100000.
	aScripter pulseUntilReady.
	self assert: aChat isAtTheEnd.
	self
		writeLongTurnsFrom: 9
		to: 9
		at: aStart
		into: aWorkSession.
	aWorkSession workbench monitor tick.
	aScripter pulseUntilReady.
	self assert: aChat isAtTheEnd.
	self assert: (self lastBoundTurnIndexIn: aChat) equals: 12.
	^ aScripter
]

{ #category : 'examples - live' }
GtLWorkSessionChatExamples >> aWorkingTurnIsPlainAndSaysWorking [
	"While the agent works on a turn, its caption says working… and what it said is in the colour of the chat's text, not grey; it has no answer section yet."

	<gtExample>
	<return: #BlScripter>
	| aWorkSession aScripter aTurn theSaid |
	aWorkSession := self views workSessionInTheMiddleOfATurnFor: 4 seconds.
	aScripter := self chatScripterOn: aWorkSession.
	aTurn := (self views turnElementsIn: aScripter element) last.
	self assert: ((self views agentDetailsOf: aTurn) endsWith: 'working…').
	self assert: (aTurn query // #'session-chat-answer-section') all isEmpty.
	self views expandWorkOf: aTurn in: aScripter.
	theSaid := (aTurn query // GtLSessionChatEllipsisTextElement) all
			reject: [ :each | 
				each text asString = 'Interim answer'
					or: [ each
							allParentsDetect: [ :aParent | aParent id asSymbol = #'session-chat-caption' ]
							ifFound: [ :x | true ]
							ifNone: [ false ] ] ].
	self assert: theSaid notEmpty.
	self
		assert: (theSaid anySatisfy: [ :each | (self views isGray: each text) not ]).
	^ aScripter
]

{ #category : 'examples - one rule set' }
GtLWorkSessionChatExamples >> anAcpCancelIsInterruptedEverywhere [
	"The transcript of an ACP session does not say that the user cancelled a prompt: once the run noted the cancel of its turn (GtLAgentRun>>#noteCancelOf:, as the monitor does: GtLWorkbenchMonitor>>#noteCancelOf:in:), the Chat's and the condensed chat's captions, the now text of the summaries and of the rows, and the conversation say that the turn was interrupted, it has not ended, its bar in the Timeline ends with its last record, and its text is not the last answer."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.5 a turn the user interrupted has no answer, also a prompt cancelled in an ACP session, whose transcript does not say so'>
	<return: #GtLWorkSession>
	| aViews theRecords aWorkSession aTime aRun aTurn aChat aConversation |
	aViews := GtLWorkSessionViewsExamples new.
	theRecords := aViews records.
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aTime := aWorkSession agent currentRun startedAt + 2 seconds.
	aWorkSession := self
			workSession: aWorkSession
			withLines: {theRecords user: 'Write the report' at: aTime}
					, (theRecords
							assistant: 'm1'
							content: {theRecords text: 'Half of the report.'}
							context: 1000
							output: 10
							at: aTime + 1 second).
	aConversation := aWorkSession agent currentConversation.
	aRun := aWorkSession agent currentRun.
	aChat := aWorkSession sessionChat.
	aTurn := aChat turns last.
	aRun noteCancelOf: aTurn.
	self assert: (aRun hasCancelled: aTurn).
	self assert: (aConversation isInterrupted: aTurn).
	self assert: (aChat stateOf: aTurn) kind equals: #interrupted.
	self
		assert: ((GtLSessionChatTurnElement new turn: aTurn) agentCaptionParts
				includes: 'interrupted').
	self
		assert: ((GtLCondensedMessageElement
				agentInfoPartsOf: aTurn
				state: (aChat stateOf: aTurn)) includes: 'interrupted').
	self assert: (aConversation endReasonOf: aTurn) isNil.
	self assert: aWorkSession lastAnswer isNil.
	self
		assert: aWorkSession nowText
		equals: 'no answer: the turn was interrupted (prompt: Write the report)'.
	self assert: aWorkSession nowTextWithoutAnswer equals: aWorkSession nowText.
	self
		assert: ((GtLWorkSessionTimeline of: aWorkSession) lanes
				flatCollect: [ :each | each bars select: [ :aBar | aBar object == aTurn ] ])
				asArray first end
		equals: aTurn lastTime.
	self assertTheChatsOfTheWorkSessionAgree: aWorkSession.
	^ aWorkSession
]

{ #category : 'examples - acp' }
GtLWorkSessionChatExamples >> anAcpCancelWhileTheChatIsNotMadeIsKept [
	"The monitor sees an ACP cancel while the chat of the conversation is not made, as after the workbench image went back to a conversation (/resume): the run keeps the cancel (GtLAgentRun>>#notePendingCancel), and once the chat is made the turn of its latest prompt is interrupted (GtLTranscript>>#announceChatMade)."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.5 a prompt cancelled in an ACP session has no answer, also when the workbench image saw the cancel before it made the chat of the conversation'>
	<return: #GtLWorkSession>
	| theRecords aWorkSession aTime aRun aConversation aChat |
	theRecords := GtLWorkSessionViewsExamples new records.
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aTime := aWorkSession agent currentRun startedAt + 2 seconds.
	aWorkSession := self
			workSession: aWorkSession
			withLines: {theRecords user: 'Write the report' at: aTime}
					, (theRecords
							assistant: 'm1'
							content: {theRecords text: 'Half of the report.'}
							context: 1000
							output: 10
							at: aTime + 1 second).
	aConversation := aWorkSession agent currentConversation.
	aRun := aWorkSession agent currentRun.
	aConversation transcript transcriptChat reset.
	self assert: aConversation liveChat isNil.
	aWorkSession workbench monitor noteCancelOf: aRun in: aWorkSession.
	self assert: aConversation liveChat isNil.
	aChat := aWorkSession sessionChat.
	self assert: (aConversation isInterrupted: aChat turns last).
	self assert: (aChat stateOf: aChat turns last) kind equals: #interrupted.
	self
		assert: (aWorkSession nowText beginsWith: 'no answer: the turn was interrupted').
	^ aWorkSession
]

{ #category : 'examples - what the chat shows' }
GtLWorkSessionChatExamples >> anImageOnlyPromptIsATurnAndARejectedCallSaysSo [
	"A prompt that is only an image is a turn of its own, whose calls stay in it; a call the user rejected says rejected, not failed."

	<gtExample>
	<return: #GtLSessionChat>
	| aChat theStatuses |
	aChat := (self workSessionWithRecords: self fixtures oddTurnRecords)
			sessionChat.
	self assert: (aChat turns noneSatisfy: [ :each | each isBeforeFirstPrompt ]).
	self assert: (aChat turns anySatisfy: [ :each | each promptLine = 'Image' ]).
	theStatuses := aChat toolCalls collect: [ :each | each status ].
	self assert: (theStatuses includes: #rejected).
	^ aChat
]

{ #category : 'examples - what the chat shows' }
GtLWorkSessionChatExamples >> anInterruptedCallSaysSo [
	"A call the user interrupted says interrupted, not failed."

	<gtExample>
	<return: #BlScripter>
	| aScripter aTurn theStatuses |
	aScripter := self
			chatScripterOn: (self workSessionWithRecords: self fixtures interruptedToolRecords).
	aTurn := (self views turnElementsIn: aScripter element) first.
	self views expandWorkOf: aTurn in: aScripter.
	theStatuses := (aTurn query // #'session-chat-tool-status') all
			collect: [ :each | each text asString ].
	self
		assert: (theStatuses anySatisfy: [ :each | each beginsWith: 'interrupted' ]).
	self assert: (theStatuses noneSatisfy: [ :each | each beginsWith: 'failed' ]).
	^ aScripter
]

{ #category : 'examples - live' }
GtLWorkSessionChatExamples >> anUpdateKeepsWhatTheUserCollapsed [
	"A section the user collapsed stays collapsed when the transcript grows and the Chat updates."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.2 each turn of the Chat collapses as the ACP chat does: the prompt and the answer start expanded, the tool calls collapsed under their one-line summary; a section the user collapses stays collapsed when the list builds the turn again while scrolling, and only for that turn'>
	<return: #BlScripter>
	| aWorkSession aScripter aLive aKey |
	aWorkSession := self views workSessionWithThreeTurns.
	aScripter := self chatScripterOn: aWorkSession.
	aLive := self views liveChatIn: aScripter.
	aKey := aLive chat turns first.
	self assert: (aLive isSection: #answer expandedIn: aKey).
	aLive
		section: #answer
		of: aKey
		expanded: false.
	self views
		write: (GtLConversationTranscriptExamples new linesOfTurn: 4 at: aWorkSession now)
		intoTranscriptOf: aWorkSession.
	aWorkSession workbench monitor tick.
	aScripter pulseUntilReady.
	self assert: aLive chat turns size equals: 4.
	self assert: (aLive isSection: #answer expandedIn: aLive chat turns first) not.
	self assert: (aLive isSection: #answer expandedIn: aLive chat turns second).
	^ aScripter
]

{ #category : 'support' }
GtLWorkSessionChatExamples >> assertTheChatsOfTheWorkSessionAgree: aWorkSession [
	"The condensed chat and the full chat of aWorkSession agree: both read the one chat of its current conversation with its run (GtLWorkSession>>#sessionChat), so each answer's bar says what the full chat's caption of the agent says, and what the turn says in the place of its answer (assertTheCondensedChatAgreesWithTheFullChatOf:)."

	^ self assertTheCondensedChatAgreesWithTheFullChatOf: aWorkSession sessionChat
]

{ #category : 'asserting' }
GtLWorkSessionChatExamples >> assertTheCondensedChatAgreesWithTheFullChatOf: aChat [
	"For each turn aChat shows, the condensed chat's line under the answer's bar is the agent's name, then the full chat's caption of the agent, part for part (one rule: GtLSessionChatTurn>>#agentCaptionPartsWith:), then what only the condensed chat says, since it shows no text: the answer's characters, the work, and what the full chat says in the place of an answer unless the caption says it; the line under the prompt's bar is the full chat's caption of the prompt (GtLSessionChatTurn>>#promptRole, #promptCaptionParts) and the prompt's characters. Both show the state of the chat (GtLSessionChat>>#stateOf:), and no part is made of a missing value."

	| aCondensed |
	aCondensed := GtLCondensedChatElement new chat: aChat.
	aChat
		critical: [ aChat shownTurns
				do: [ :aTurn | 
					| aFull aState theParts theCaption thePromptParts |
					aFull := GtLSessionChatTurnElement new turn: aTurn.
					aState := aChat stateOf: aTurn.
					self assert: aFull state equals: aState.
					theCaption := aFull agentCaptionParts.
					theParts := GtLCondensedMessageElement
							agentInfoPartsOf: aTurn
							state: aState.
					self assert: theParts first equals: aChat agentName.
					self
						assert: (theParts copyFrom: 2 to: theCaption size + 1)
						equals: theCaption.
					self
						assert: (theParts allButFirst: theCaption size + 1)
						equals: {aTurn shownAnswerText size printString , ' characters'.
								aTurn workSummary}
								, ((aState noAnswerText isEmpty or: [ theCaption includes: aState noAnswerText ])
										ifTrue: [ #() ]
										ifFalse: [ {aState noAnswerText} ]).
					thePromptParts := GtLCondensedMessageElement promptInfoPartsOf: aTurn.
					self
						assert: thePromptParts allButLast
						equals: {aTurn promptRole} , aFull promptCaptionParts.
					theParts , thePromptParts
						do: [ :each | 
							self
								assert: (each asString includesSubstring: 'nil') not
								description: [ 'the condensed chat says ' , each asString ] ] ] ].
	self
		assert: (aCondensed messages select: [ :each | each value = #agent ]) size
		equals: aChat shownTurns size.
	^ aCondensed
]

{ #category : 'examples - run' }
GtLWorkSessionChatExamples >> bashModeAndLocalCommandsAreTurns [
	"A bash-mode command (! git status) and a slash command Claude Code ran itself (/model) are turns of the Chat, with their output, as the stored-session viewer shows them."

	<gtExample>
	<return: #GtLSessionChat>
	| aChat aBash |
	aChat := (self workSessionWithRecords: self fixtures bashModeRecords)
			sessionChat.
	aBash := aChat turns detect: [ :each | each promptLine = '! git status' ].
	self assert: (aChat stateOf: aBash) kind equals: #localCommand.
	aChat := (self workSessionWithRecords: self fixtures claudeRecords) sessionChat.
	self
		assert: (aChat stateOf: (aChat turns detect: [ :each | each promptLine = '/model' ]))
				kind
		equals: #localCommand.
	^ aChat
]

{ #category : 'examples - run' }
GtLWorkSessionChatExamples >> beforeTheTranscriptTheChatShowsThePromptOfTheRun [
	"Before the agent wrote its transcript, the Chat shows the prompt of its run as the turn it works on, and says nothing above it."

	<gtExample>
	<return: #GtLSessionChat>
	| aWorkSession aChat |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aChat := aWorkSession sessionChat.
	self assert: aChat turns isEmpty.
	self assert: aChat shownTurns size equals: 1.
	self assert: (aChat stateOf: aChat shownTurns first) kind equals: #working.
	self assert: aChat noticeText isNil.
	^ aChat
]

{ #category : 'examples - following' }
GtLWorkSessionChatExamples >> chatOfFewTurnsInPane: anExtent [
	"A Chat of the work session of three turns, as its tab shows it, in a pane of anExtent, opened and laid out; then a long turn comes and is read."

	| aViews aWorkSession aScripter aLive theStates |
	aViews := GtLWorkSessionViewsExamples new.
	aWorkSession := aViews workSessionWithThreeTurns.
	aScripter := BlScripter new
			extent: anExtent;
			element: (GtLWorkSessionLiveChatElement new workSession: aWorkSession);
			yourself.
	aScripter pulseUntilReady.
	aLive := aScripter element.
	theStates := OrderedCollection new.
	theStates add: aLive isAtTheEnd.
	self
		writeLongTurnsFrom: 4
		to: 4
		at: aWorkSession agent currentRun startedAt + 600 seconds
		into: aWorkSession.
	aWorkSession workbench monitor tick.
	aScripter pulseUntilReady.
	theStates
		add: aLive isAtTheEnd;
		add: ((aLive query // GtLSessionChatTurnElement) all
				collect: [ :each | each turn index ]) max.
	^ theStates asArray
]

{ #category : 'support' }
GtLWorkSessionChatExamples >> chatScripterOn: aWorkSession [
	^ self views scripterOn: aWorkSession tab: 'Chat'
]

{ #category : 'support' }
GtLWorkSessionChatExamples >> clear: aWorkSession named: aName [
	"/clear as Claude Code reports it: the current conversation ends with the reason clear, and a conversation aName with a transcript of one turn starts in the same run."

	| aBefore aFile |
	aBefore := aWorkSession agent currentConversation.
	GtLWorkbenchExamples new
		writeHookRecord: 'sessionend'
		of: aWorkSession
		data: (Dictionary new
				at: 'session_id' put: aBefore conversationId;
				at: 'reason' put: 'clear';
				yourself).
	aWorkSession workbench monitor tick.
	aFile := GtLConversationTranscriptExamples new
			append: (GtLConversationTranscriptExamples new linesOfTurn: 1 at: aWorkSession now)
			to: aWorkSession agentHome / (aName , '.jsonl').
	GtLWorkbenchExamples new
		writeHookRecord: 'sessionstart'
		of: aWorkSession
		data: (Dictionary new
				at: 'session_id' put: aName;
				at: 'transcript_path' put: aFile fullName;
				at: 'source' put: 'clear';
				yourself).
	aWorkSession workbench monitor tick.
	^ aBefore
]

{ #category : 'examples - one model' }
GtLWorkSessionChatExamples >> condensedAndFullAgreeOnEveryFixture [
	"On every transcript fixture of the stored-session viewer, Claude Code's and Codex's, the condensed chat says of each turn what the full chat says (assertTheCondensedChatAgreesWithTheFullChatOf:), as both read one chat: with the viewer's run, and, for Claude Code's, as a work session shows it, with its chat's run (GtLWorkSessionChatRun). A local command, an interrupted turn or a side chain has no output tokens: neither chat names them."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.2 the condensed chat and the full chat show the same conversation: one chat of the transcript with one run'>
	<return: #Array>
	| theWorkSessions |
	theWorkSessions := #(#realShapeRecords #claudeRecords #bashModeRecords #oddTurnRecords #interruptedToolRecords #rewoundRecords #severalAnswersRecords #triggeredTurnRecords)
			collect: [ :aSelector | 
				| aWorkSession |
				aWorkSession := self
						workSessionWithRecords: (self fixtures perform: aSelector).
				self assert: (aWorkSession sessionChat run isKindOf: GtLWorkSessionChatRun).
				self assertTheCondensedChatAgreesWithTheFullChatOf: aWorkSession sessionChat.
				aSelector -> aWorkSession sessionChat shownTurns size ].
	^ theWorkSessions
		, (self fixtures readersOfAllSessions asArray
				collect: [ :each | 
					| aReader aChat |
					aReader := each value value.
					aChat := self fixtures growingChatOf: aReader.
					self fixtures
						grow: aChat
						from: aReader
						inBatchesOf: 4096.
					self assertTheCondensedChatAgreesWithTheFullChatOf: aChat.
					each key -> aChat shownTurns size ])
]

{ #category : 'support' }
GtLWorkSessionChatExamples >> firstBoundTurnIndexIn: aChatElement [
	| theBound |
	theBound := aChatElement scrollable children
			select: [ :each | (each isKindOf: GtLSessionChatTurnElement) and: [ each turn notNil ] ].
	^ theBound
		ifEmpty: [ 0 ]
		ifNotEmpty: [ (theBound detectMin: [ :each | each turn index ]) turn index ]
]

{ #category : 'support' }
GtLWorkSessionChatExamples >> fixtures [
	^ GtLSessionChatFixtures new
]

{ #category : 'support' }
GtLWorkSessionChatExamples >> lastBoundTurnIndexIn: aChatElement [
	"The index of the last turn whose row the list shows, or 0."

	| theBound |
	theBound := aChatElement scrollable children
			select: [ :each | (each isKindOf: GtLSessionChatTurnElement) and: [ each turn notNil ] ].
	^ theBound
		ifEmpty: [ 0 ]
		ifNotEmpty: [ (theBound detectMax: [ :each | each turn index ]) turn index ]
]

{ #category : 'fixtures' }
GtLWorkSessionChatExamples >> longAnswer: anIndex [
	"An answer of several paragraphs, higher than a turn the list estimates."

	^ String
		streamContents: [ :aStream | 
			aStream nextPutAll: 'Answer ' , anIndex printString.
			1
				to: 6
				do: [ :aParagraph | 
					aStream
						lf;
						lf.
					12 timesRepeat: [ aStream nextPutAll: ' some words of the answer' ] ] ]
]

{ #category : 'examples - timeline' }
GtLWorkSessionChatExamples >> rejectedAndInterruptedCallsAreFailedInTheTimeline [
	"A tool call the user rejected or interrupted did not do its work: the Timeline draws it as a failed call, as the Chat colours it, and a call that ended as a tool call."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.2 the Timeline shows the tool calls of the Chat: a call that failed, that the user rejected or interrupted is drawn as failed'>
	<return: #Dictionary>
	| theKinds |
	theKinds := Dictionary new.
	{self fixtures oddTurnRecords.
		self fixtures interruptedToolRecords.
		self fixtures claudeRecords}
		do: [ :theRecords | 
			| aWorkSession |
			aWorkSession := self workSessionWithRecords: theRecords.
			(GtLWorkSessionTimeline of: aWorkSession) lanes
				do: [ :aLane | 
					aLane bars
						do: [ :aBar | 
							(aBar object isKindOf: GtLSessionChatToolCall)
								ifTrue: [ theKinds at: aBar object status put: aBar kind key ] ] ] ].
	self assert: (theKinds at: 'rejected') equals: #failedTool.
	self assert: (theKinds at: 'interrupted') equals: #failedTool.
	self assert: (theKinds at: 'done') equals: #tool.
	^ theKinds
]

{ #category : 'examples - run' }
GtLWorkSessionChatExamples >> runOfAWorkingSession [
	"The chat run of a work session whose agent works on the last turn: that turn is working, the earlier ones say what the file says."

	<gtExample>
	<return: #GtLWorkSessionChatRun>
	| aWorkSession aChat aRun |
	aWorkSession := self views workSessionWithThreeTurns.
	aChat := aWorkSession sessionChat.
	aRun := aChat run.
	self assert: aRun == aWorkSession chatRun.
	self assert: (aRun workingTurnIn: aChat) == aChat turns last.
	self assert: (aChat stateOf: aChat turns last) kind equals: #working.
	self assert: (aChat stateOf: aChat turns first) kind equals: #answered.
	self assert: (aRun noticeIn: aChat) isNil.
	^ aRun
]

{ #category : 'examples - one rule set' }
GtLWorkSessionChatExamples >> severalAnswersAreTheLastAnswerTogether [
	"A turn that the agent ended (its Stop hook) with several answer messages has them all as its last answer, in their order, as the Chat shows them. The Stop hook carries the last message alone (last_assistant_message), here the fixture's second message, of 5000 characters: the last answer is both messages, as the transcript says the turn ended with them, not the hook's text alone."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.2 the last answer is everything the agent ended its turn with: several answer messages together'>
	<return: #GtLWorkSession>
	| aWorkSession anAnswer aTurn aLastMessage |
	aWorkSession := self
			workSessionWithRecords: self fixtures severalAnswersRecords.
	aLastMessage := String new: 5000 withAll: $a.
	aWorkSession system clock advance: 10 seconds.
	GtLWorkbenchExamples new
		writeHookRecord: 'stop'
		of: aWorkSession
		data: {'last_assistant_message' -> aLastMessage} asDictionary.
	aWorkSession workbench monitor tick.
	anAnswer := aWorkSession lastAnswer.
	aTurn := anAnswer turn.
	self assert: aTurn shownAnswers size > 1.
	self assert: anAnswer text equals: aTurn shownAnswerText.
	self assert: aTurn shownAnswers last text equals: aLastMessage.
	self assert: anAnswer text size > aLastMessage size.
	aTurn shownAnswers
		do: [ :each | self assert: (anAnswer text includesSubstring: each text) ].
	^ aWorkSession
]

{ #category : 'support' }
GtLWorkSessionChatExamples >> signatureOf: aChat [
	"What a chat shows of each turn, to compare two chats of one file."

	^ aChat
		critical: [ aChat turns asArray
				collect: [ :each | 
					{each promptLine.
						each workSummary.
						each answerLine.
						each storedState kind.
						each toolCalls collect: [ :aCall | aCall status ]} ] ]
]

{ #category : 'examples - following' }
GtLWorkSessionChatExamples >> theChatFollowsTheAgentThroughLongAnswers [
	"While the user stays at the end, the Chat keeps the end of the last turn in view after each turn the agent writes, also when the turns are higher than the pane and than the list estimates them."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.9 the Chat keeps what the user reads while the agent writes'>
	| aViews aWorkSession aScripter aChat aStart |
	aViews := GtLWorkSessionViewsExamples new.
	aWorkSession := aViews workSessionWithThreeTurns.
	aScripter := aViews scripterOn: aWorkSession tab: 'Chat'.
	aChat := aViews liveChatIn: aScripter.
	aStart := aWorkSession agent currentRun startedAt + 600 seconds.
	1
		to: 6
		do: [ :i | 
			self
				writeLongTurnsFrom: i
				to: i
				at: aStart
				into: aWorkSession.
			aWorkSession workbench monitor tick.
			aScripter pulseUntilReady.
			self assert: aChat list items size equals: 3 + i.
			self assert: aChat isAtTheEnd.
			self assert: (self lastBoundTurnIndexIn: aChat) equals: 3 + i ].
	self assert: (self firstBoundTurnIndexIn: aChat) > 1.
	^ aScripter
]

{ #category : 'examples - growing' }
GtLWorkSessionChatExamples >> theChatGrowsUnderTheTranscriptsLock [
	"The chat grows under the transcript's lock, which the chat's readers take (GtLSessionChat>>#critical:): while a view holds it, a read in another process reads its chunk but adds nothing to the chat; once the view lets go, the batch is added, and the turns the chat had stay the same objects."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.2 the Chat is live: it grows under the transcript''s lock, so a view that holds the lock sees no half-added batch'>
	<return: #GtLSessionChat>
	| aTranscript aChat aFirst aCount isDone aRead |
	aTranscript := self transcriptOfRecords: self fixtures realShapeRecords.
	aChat := aTranscript chat.
	self assert: aChat lock == aTranscript.
	aTranscript readWith: nil maxChunks: 3.
	aFirst := aChat turns first.
	aCount := aChat entries entries size.
	isDone := Semaphore new.
	aChat
		critical: [ aRead := [ [ aTranscript readWith: nil maxChunks: 1 ] whileTrue.
				isDone signal ] forkAt: Processor activePriority - 1.
			(Delay forMilliseconds: 100) wait.
			self assert: aChat entries entries size equals: aCount ].
	self assert: (isDone waitTimeoutMilliseconds: 10000) not.
	self assert: aChat entries entries size > aCount.
	self assert: aChat turns first == aFirst.
	self assert: aTranscript chat == aChat.
	^ aChat
]

{ #category : 'examples - conversations' }
GtLWorkSessionChatExamples >> theChatOfAnEarlierConversationKeepsItsOwnRun [
	"After /clear the agent works in a new conversation: the chat of the conversation before keeps a run of its own (GtLWorkSession>>#chatRunOf:), so it shows neither the new prompt nor a working turn, and its last turn says that it did not end; the new conversation's chat shows the new prompt as the turn the agent works on."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.12 a new conversation in the same run is a new conversation'>
	| aWorkSession aBefore anOldChat aFile aNewChat |
	aWorkSession := self views workSessionWithThreeTurns.
	aBefore := aWorkSession agent currentConversation.
	anOldChat := aWorkSession sessionChat.
	GtLWorkbenchExamples new
		writeHookRecord: 'sessionend'
		of: aWorkSession
		data: (Dictionary new
				at: 'session_id' put: aBefore conversationId;
				at: 'reason' put: 'clear';
				yourself).
	aWorkSession workbench monitor tick.
	aFile := GtLConversationTranscriptExamples new
			append: (GtLConversationTranscriptExamples new linesOfTurn: 1 at: aWorkSession now)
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
	aWorkSession system clock advance: 5 seconds.
	GtLWorkbenchExamples new
		writeHookRecord: 'userpromptsubmit'
		of: aWorkSession
		data: {'prompt' -> 'Next after clear'} asDictionary.
	aWorkSession workbench monitor tick.
	aNewChat := aWorkSession sessionChat.
	self assert: aNewChat ~~ anOldChat.
	self assert: anOldChat run ~~ aNewChat run.
	self assert: anOldChat run == (aWorkSession chatRunOf: aBefore).
	self assert: anOldChat run isOfTheCurrentConversation not.
	self assert: anOldChat shownTurns size equals: 3.
	self assert: (anOldChat run workingTurnIn: anOldChat) isNil.
	self
		assert: (anOldChat shownTurns collect: [ :each | (anOldChat stateOf: each) kind ])
				asArray
		equals: #(#answered #answered #notEnded).
	self
		assert: (aNewChat shownTurns collect: [ :each | each promptText ]) asArray
		equals: #('Question 1' 'Next after clear').
	self assert: (aNewChat stateOf: aNewChat shownTurns last) kind equals: #working.
	self
		assert: (aNewChat stateOf: aNewChat shownTurns first) kind
		equals: #answered.
	^ aWorkSession
]

{ #category : 'examples - growing' }
GtLWorkSessionChatExamples >> theCurrentConversationKeepsItsChatAndANewOneGetsANewChat [
	"The transcript of the current conversation keeps the chat it grows; after /clear the agent goes on in a new conversation, whose transcript grows a new chat, which the open Chat shows; the transcript of the conversation before holds its chat only weakly."

	<gtExample>
	<return: #BlScripter>
	| aWorkSession aBefore aScripter aLive aBeforeChat aFile |
	aWorkSession := self views workSessionWithThreeTurns.
	aBefore := aWorkSession agent currentConversation.
	self assert: aBefore transcript keepsChat.
	aScripter := self chatScripterOn: aWorkSession.
	aLive := self views liveChatIn: aScripter.
	aBeforeChat := aLive chat.
	self assert: aBeforeChat == aBefore transcript chat.
	GtLWorkbenchExamples new
		writeHookRecord: 'sessionend'
		of: aWorkSession
		data: (Dictionary new
				at: 'session_id' put: aBefore conversationId;
				at: 'reason' put: 'clear';
				yourself).
	aWorkSession workbench monitor tick.
	aFile := GtLConversationTranscriptExamples new
			append: (GtLConversationTranscriptExamples new linesOfTurn: 1 at: aWorkSession now)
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
	aScripter pulseUntilReady.
	self assert: aWorkSession agent currentConversation ~~ aBefore.
	self assert: aLive chat ~~ aBeforeChat.
	self
		assert: aLive chat == aWorkSession agent currentConversation transcript chat.
	self
		assert: (aLive chat turns collect: [ :each | each promptText ]) asArray
		equals: #('Question 1').
	self assert: aBefore transcript keepsChat not.
	self assert: aWorkSession agent currentConversation transcript keepsChat.
	^ aScripter
]

{ #category : 'examples - live' }
GtLWorkSessionChatExamples >> theOutsideServerFlagFollowsTheRunAfterAnUpdate [
	"The outside-server flag of a call is what the run adds to its row (GtLWorkSessionChatRun>>#extrasOfToolCall:): when only the run changes (the MCP servers it gave the agent), the file stays as it was, the run's version changes, and the next update shows the row without the flag."

	<gtExample>
	<return: #BlScripter>
	| aWorkSession aScripter aTurn aVersion aRun |
	aWorkSession := self views workSessionWithThreeTurns.
	aScripter := self chatScripterOn: aWorkSession.
	aTurn := (self views turnElementsIn: aScripter element) second.
	self views expandWorkOf: aTurn in: aScripter.
	self assert: (aScripter element query // #outsideServer) all size equals: 1.
	aRun := aWorkSession chatRun.
	aVersion := aRun version.
	aWorkSession agent currentRun mcpServers givenNames: #('gt-image').
	aWorkSession announceAspect: #agent.
	aScripter pulseUntilReady.
	self assert: aRun version > aVersion.
	self assert: (aScripter element query // #outsideServer) all isEmpty.
	^ aScripter
]

{ #category : 'examples - live' }
GtLWorkSessionChatExamples >> thePendingPromptIsTheLastTurnUntilTheFileShowsIt [
	"A prompt the run was given that the transcript does not show yet is the last turn of the Chat, working, the same object at each update; once the file shows it, the file's turn takes its place."

	<gtExample>
	<return: #BlScripter>
	| aWorkSession aScripter aLive aPending |
	aWorkSession := self views promptQueuedInTheSecondTheTurnEndedIsTheWorkingTurn.
	aScripter := self chatScripterOn: aWorkSession.
	aLive := self views liveChatIn: aScripter.
	aPending := aLive chat shownTurns last.
	self assert: aPending == (aLive chat run pendingTurnIn: aLive chat).
	self assert: (aLive chat turns identityIncludes: aPending) not.
	self
		assert: ((self views agentDetailsOf: (self views turnElementsIn: aLive) last)
				endsWith: 'working…').
	aWorkSession announceAspect: #status.
	aScripter pulseUntilReady.
	self assert: aLive chat shownTurns last == aPending.
	^ aScripter
]

{ #category : 'examples - growing' }
GtLWorkSessionChatExamples >> theTranscriptsChatEqualsTheChatOfTheWholeFile [
	"The chat a transcript grows with each batch it reads (GtLTranscript>>#chat) equals the chat of the whole file read at once, on every fixture of the stored-session viewer; a chat asked for after half the file was read catches up first, and equals it too."

	<gtExample>
	<return: #Array>
	| theResults |
	theResults := #(#realShapeRecords #claudeRecords #bashModeRecords #oddTurnRecords #interruptedToolRecords #rewoundRecords #severalAnswersRecords #triggeredTurnRecords)
			collect: [ :aSelector | 
				| theRecords aTranscript aLate aWhole |
				theRecords := self fixtures perform: aSelector.
				aTranscript := self transcriptOfRecords: theRecords.
				aTranscript chat.
				[ aTranscript readWith: nil maxChunks: 1 ] whileTrue.
				aLate := self transcriptOfRecords: theRecords.
				aLate readWith: nil maxChunks: theRecords size // 2.
				aLate chat.
				[ aLate readWith: nil maxChunks: 1 ] whileTrue.
				aWhole := GtLSessionChat on: aTranscript storedSession readEntries.
				self
					assert: (self signatureOf: aTranscript chat)
					equals: (self signatureOf: aWhole).
				self
					assert: (self signatureOf: aLate chat)
					equals: (self signatureOf: aWhole).
				aSelector -> aWhole turns size ].
	^ theResults
]

{ #category : 'support' }
GtLWorkSessionChatExamples >> transcriptOfRecords: theRecords [
	"A transcript alone of theRecords, in a file of its own, read with chunks of 300 bytes, about a record each."

	| aFile aTranscript |
	aFile := FileSystem memory / 'transcript.jsonl'.
	aFile
		writeStreamDo: [ :aStream | 
			theRecords
				do: [ :each | 
					aStream
						nextPutAll: (STONJSON toString: each);
						lf ] ].
	aTranscript := GtLTranscript on: aFile.
	aTranscript
		reader: ((GtLSessionEntryReader claudeCodeOn: aFile)
				chunkSize: 300;
				yourself).
	^ aTranscript
]

{ #category : 'support' }
GtLWorkSessionChatExamples >> views [
	^ GtLWorkSessionViewsExamples new
]

{ #category : 'examples - what the chat shows' }
GtLWorkSessionChatExamples >> whatTheAgentSaidBeforeItsCallsIsShown [
	"The Chat shows what the agent said before its calls, as a step of its work, where the Chat of the workbench showed only the answer."

	<gtExample>
	<return: #BlScripter>
	| aScripter aTurn theSteps |
	aScripter := self chatScripterOn: self views workSessionWithThreeTurns.
	aTurn := (self views turnElementsIn: aScripter element) first.
	self views expandWorkOf: aTurn in: aScripter.
	theSteps := (aTurn query // #'session-chat-step-kind') all
			collect: [ :each | each text asString ].
	self assert: (theSteps includes: 'Interim answer').
	self
		assert: ((aTurn query // GtLSessionChatEllipsisTextElement) all
				anySatisfy: [ :each | each text asString = 'I will list the files first.' ]).
	^ aScripter
]

{ #category : 'support' }
GtLWorkSessionChatExamples >> workSession: aWorkSession withLines: theLines [
	"aWorkSession whose agent wrote theLines (JSON lines of GtLClaudeTranscriptRecords) into its transcript, read by the monitor."

	| aFile |
	aFile := self views write: theLines intoTranscriptOf: aWorkSession.
	GtLWorkbenchExamples new
		writeHookRecord: 'sessionstart'
		of: aWorkSession
		data: (Dictionary new
				at: 'session_id' put: aWorkSession agent currentConversation conversationId;
				at: 'transcript_path' put: aFile fullName;
				yourself).
	aWorkSession workbench monitor tick.
	^ aWorkSession
]

{ #category : 'support' }
GtLWorkSessionChatExamples >> workSessionWithRecords: theRecords [
	"A work session whose agent wrote theRecords (gt4llm's chat fixtures) into its transcript, read by the monitor."

	| aWorkSession aTranscript |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aTranscript := self views
			write: (theRecords collect: [ :each | STONJSON toString: each ])
			intoTranscriptOf: aWorkSession.
	GtLWorkbenchExamples new
		writeHookRecord: 'sessionstart'
		of: aWorkSession
		data: (Dictionary new
				at: 'session_id' put: aWorkSession agent currentConversation conversationId;
				at: 'transcript_path' put: aTranscript fullName;
				yourself).
	aWorkSession workbench monitor tick.
	^ aWorkSession
]

{ #category : 'fixtures' }
GtLWorkSessionChatExamples >> writeLongTurnsFrom: aFirst to: aLast at: aStart into: aWorkSession [
	"Turns aFirst to aLast, each a prompt and an answer of several lines, ten seconds apart from aStart."

	| aViews theRecords |
	aViews := GtLWorkSessionViewsExamples new.
	theRecords := aViews records.
	aFirst
		to: aLast
		do: [ :i | 
			| aTime |
			aTime := aStart + (i * 10) seconds.
			aViews
				write: {theRecords user: 'Prompt ' , i printString at: aTime}
						, (theRecords
								assistant: 'long' , i printString
								content: {theRecords text: (self longAnswer: i)}
								context: 20100 + i
								output: 60
								at: aTime + 3 seconds)
				intoTranscriptOf: aWorkSession ]
]
