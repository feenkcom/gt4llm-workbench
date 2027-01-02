"
I test the views of a work session that show what its agent did, and the turns and the last answer they show.

The views are the Chat, Last answer, At a glance, Timeline and Descriptor tabs.

My examples run on a work session of a fake workbench ({{gtMethod:GtLWorkbenchExamples>>#createdWorkSession}}). They write a transcript shaped like Claude Code's (records of {{gtClass:GtLClaudeTranscriptRecords}}) and the records of the agent's hooks into the work session's folder, let the monitor ({{gtClass:GtLWorkbenchMonitor}}) read them with a tick, then check the model or drive the work session's tool in a pager with a BlScripter ({{gtMethod:GtLWorkSessionViewsExamples>>#scripterOn:tab:}}). They cover:
- turns: which prompt is the turn the agent works on, and when a turn has ended and has an answer (a Stop hook, an interrupt, the agent stopping), also when the transcript lags the hooks ({{gtMethod:GtLWorkSessionViewsExamples>>#answerOfATurnComesOnlyOnceTheAgentEndedIt}})
- the last answer: the answer of the latest ended turn, or the Stop hook's answer until the transcript holds it, and the Last answer view ({{gtMethod:GtLWorkSessionViewsExamples>>#lastAnswerIsTheStopHooksAnswerUntilTheTranscriptHoldsIt}})
- the Chat: it renders answers in Markdown and tool calls as compact lines that open their call, and builds only the turns it shows ({{gtMethod:GtLWorkSessionViewsExamples>>#chatRendersMarkdownAndCompactToolCalls}}), as a turn's Answer view does ({{gtMethod:GtLWorkSessionViewsExamples>>#turnTextsAreMarkdown}}); each section's triangle is centred on its first line ({{gtMethod:GtLWorkSessionViewsExamples>>#chatTrianglesAreCentredOnTheFirstLineOfTheirSection}})
- the Chat's controls: the composer continues the conversation or says why it cannot, and the Condensed toggle shows a bar per message
- At a glance: one card per fact that opens its object, the empty states, and a card a client package adds with a class-side method marked `<gtLWorkSessionCard:>`, as my class side does ({{gtMethod:GtLWorkSessionViewsExamples>>#cardsShowTheSessionAtAGlanceAndOpenTheirObjects}})
- the Timeline: it draws a lane per conversation with its turns, tool calls and subagents on one time axis, with one element per lane, and its bars (at least three pixels wide) answer the pointer with a tooltip and a click ({{gtMethod:GtLWorkSessionViewsExamples>>#timelineOfThreeTurns}})
- the tabs: their order, the first ones visible in a pane, and the Descriptor view of session.json ({{gtMethod:GtLWorkSessionViewsExamples>>#workSessionTabsFitAPaneInTheirOrder}})

Other example classes reuse my work session with three turns ({{gtMethod:GtLWorkSessionViewsExamples>>#workSessionWithThreeTurns}}) and my helpers that write transcripts.

{{gtExample:GtLWorkSessionViewsExamples>>#workSessionWithThreeTurns|codeExpanded=false|previewExpanded=true|previewHeight=400}}

{{gtExample:GtLWorkSessionViewsExamples>>#timelineOfThreeTurns|codeExpanded=false|previewExpanded=true|previewHeight=250}}
"
Class {
	#name : 'GtLWorkSessionViewsExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-UI',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'UI'
}

{ #category : 'cards' }
GtLWorkSessionViewsExamples class >> clientScopeCardFor: aWorkSession [
	"A client's own card, as a client package adds one: the scope its configuration part wrote into the agent folder; no card when the folder has none."

	<gtLWorkSessionCard: 60>
	| aFile |
	aWorkSession agentFolder ifNil: [ ^ nil ].
	aFile := aWorkSession agentFolder directory / '.claude' / 'client-scope.md'.
	aFile exists ifFalse: [ ^ nil ].
	^ GtLWorkSessionCard
		title: 'Client scope'
		figure: aFile contents lines size printString , ' lines'
		detail: (aFile contents lines
				ifEmpty: [ '' ]
				ifNotEmpty: [ :theLines | theLines first ])
		target: aFile
]

{ #category : 'examples - cards' }
GtLWorkSessionViewsExamples >> aCardMethodThatFailsIsACardNamingItsError [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.5 agent-workbench/rule-24 a card method that fails is shown as a card that names the method and its error and opens the error, never a broken view'>
	| aCard |
	aCard := GtLWorkSessionCard
			cardOf: (self class class >> #clientScopeCardFor: pragmaAt: #gtLWorkSessionCard:)
			for: nil.
	self assert: aCard title equals: 'Card failed'.
	self assert: aCard figure equals: 'clientScopeCardFor:'.
	self assert: (aCard target isKindOf: Error).
	self assert: aCard priority equals: 60.
	^ aCard
]

{ #category : 'examples - chat' }
GtLWorkSessionViewsExamples >> aNarrowChatKeepsEveryPartOfAToolCallRow [
	"A tool call's line shows each part whole while it has room: at 640 px the name of an MCP tool and the outside-server flag are whole. In a narrower pane the input gives way first, down to a few characters, then the badge and the flag, each ending with an ellipsis (GtLSessionChatWorkElement>>#fitPartsOf:): at 380 and 300 px the input keeps at least four characters of the chat's text, about seven points each, and the badge and the flag at least partMinWidth."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.2 the Chat reads like the ACP chat: prompts and answers as cards, Markdown styled as Gt4Llm styles it, tool calls as compact lines with their state that open the tool call'>
	<return: #GtLWorkSession>
	| aWorkSession aWidthOf aNaturalOf |
	aWorkSession := self workSessionWithThreeTurns.
	aWidthOf := [ :aRow :anId | (aRow query // anId) anyOne width ].
	aNaturalOf := [ :aRow :anId | (aRow query // anId) anyOne userData at: #chatNaturalWidth ].
	#(640 380 300)
		do: [ :aWidth | 
			| theRows anOutsideRow |
			theRows := self toolCallRowsOf: aWorkSession at: aWidth.
			self assert: theRows notEmpty.
			anOutsideRow := theRows
					detect: [ :aRow | (aRow query // #outsideServer) all notEmpty ].
			aWidth = 640
				ifTrue: [ #(#'session-chat-tool-name' #outsideServer)
						do: [ :anId | 
							self
								assert: (aWidthOf value: anOutsideRow value: anId)
										>= ((aNaturalOf value: anOutsideRow value: anId) - 0.5) ] ]
				ifFalse: [ #(#'session-chat-tool-name' #outsideServer)
						do: [ :anId | 
							self
								assert: (aWidthOf value: anOutsideRow value: anId)
										>= (GtLSessionChatWorkElement partMinWidth - 0.5) ] ].
			theRows
				do: [ :aRow | 
					self assert: (aWidthOf value: aRow value: #'session-chat-step-input') // 7 >= 4.
					self assert: aRow width <= (aRow parent width + 0.5) ] ].
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkSessionViewsExamples >> aWrappedWorkLineStartsWithoutADot [
	"In a pane of 300 px the badges of a turn's work take more than a line and the latest step starts a line of its own: it has no grey dot before it (GtLSessionChatTurnElement>>#hideSeparatorOfWrappedStepIn:). In a pane of 640 px the work lines fit and keep the dot between their badges and their step."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.2 the Chat view shows each question and answer with an overview of the work in a collapsed expander; expanded, it lists the tool calls and opens the turn'>
	<return: #BlScripter>
	| aScripter theSeparators |
	aScripter := BlScripter new
			extent: 300 @ 1000;
			element: (GtLWorkSessionChatElement new workSession: self workSessionWithThreeTurns);
			yourself.
	aScripter pulseUntilReady.
	aScripter pulseUntilReady.
	theSeparators := (aScripter element query // #'session-chat-work-separator')
			all.
	self assert: (theSeparators anySatisfy: [ :each | each visibility isHidden ]).
	aScripter extent: 640 @ 1000.
	aScripter pulseUntilReady.
	aScripter pulseUntilReady.
	theSeparators := (aScripter element query // #'session-chat-work-separator')
			all.
	self assert: (theSeparators anySatisfy: [ :each | each visibility isVisible ]).
	^ aScripter
]

{ #category : 'examples - cards' }
GtLWorkSessionViewsExamples >> agentCardFigureFitsItsCard [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.5 the Agent card''s figure is a phrase (waiting for your prompt) drawn smaller than the numbers of the other cards, so that it is not cut'>
	| aWorkSession aCard anElement aText |
	aWorkSession := GtLWorkbenchExamples new workSessionWithConversation.
	GtLWorkbenchExamples new
		writeHookRecord: 'stop'
		of: aWorkSession
		data: Dictionary new.
	aWorkSession workbench monitor tick.
	aCard := GtLWorkSessionCard agentCardFor: aWorkSession.
	self assert: aCard figure equals: 'waiting for your prompt'.
	self
		assert: aCard figureFontSize
				< (GtLWorkSessionCard contextCardFor: aWorkSession) figureFontSize.
	anElement := GtLWorkSessionCardElement new card: aCard.
	anElement forceLayout.
	aText := (GtLWorkSessionCardElement new card: aCard) childWithId: #cardFigure.
	aText
		removeFromParent;
		hFitContent;
		forceLayout.
	self assert: aText measuredWidth <= (anElement width - anElement padding width).
	^ anElement
]

{ #category : 'support - chat' }
GtLWorkSessionViewsExamples >> agentDetailsOf: aTurnElement [
	"What the caption of the agent's card of a turn says after the agent's name: its time, duration, tokens and state."

	^ (GtLSessionChatElementExamples new
		captionOf: (aTurnElement query // #'session-chat-agent') anyOne) second
]

{ #category : 'examples - chat' }
GtLWorkSessionViewsExamples >> answerOfATurnComesOnlyOnceTheAgentEndedIt [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.2 a turn has an answer only once the agent ended it: while it works, the Chat, the condensed Chat and the Timeline show its turn as working whatever text it already wrote, and the last shownAnswerText is not that text'>
	<gtLRequirement: 'agent-workbench/client-13.1 the summary''s lastAnswer is the final message once the agent ended its turn, also while the transcript lags the Stop hook'>
	| aWorkSession aTime aTranscript aTurn aScripter aChat theBars |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aTime := aWorkSession agent currentRun startedAt + 2 seconds.
	aTranscript := self
			write: (Array
					streamContents: [ :aStream | 
						aStream nextPut: (self records user: 'Do the work and end with DONE' at: aTime).
						aStream
							nextPutAll: (self records
									assistant: 'm1'
									content: {self records text: 'Let me look first.'.
											self records
												tool: 'Bash'
												id: 't1'
												input: {'command' -> 'ls'} asOrderedDictionary}
									context: 1000
									output: 10
									at: aTime + 1 second).
						aStream
							nextPut: (self records
									result: 't1'
									content: 'a.txt'
									failed: false
									at: aTime + 2 seconds) ])
			intoTranscriptOf: aWorkSession.
	GtLWorkbenchExamples new
		writeHookRecord: 'sessionstart'
		of: aWorkSession
		data: (Dictionary new
				at: 'session_id' put: aWorkSession agent currentConversation conversationId;
				at: 'transcript_path' put: aTranscript fullName;
				yourself).
	aWorkSession workbench monitor tick.
	aTurn := aWorkSession sessionChat turns last.
	self assert: aWorkSession status agentState equals: #working.
	self assert: aTurn work notEmpty.
	self assert: (aWorkSession agent currentConversation hasEnded: aTurn) not.
	self assert: aWorkSession workingTurn == aTurn.
	self assert: aWorkSession lastAnswer isNil.
	self assert: (GtLWorkSessionSummary of: aWorkSession) lastAnswer isNil.
	self assert: (aWorkSession nowText beginsWith: 'answered') not.
	aScripter := self scripterOn: aWorkSession tab: 'Chat'.
	aChat := (aScripter element query // GtLWorkSessionChatElement) anyOne.
	self
		assert: ((self agentDetailsOf: (self turnElementsIn: aChat) last)
				endsWith: ' · working…').
	aScripter
		clickStep: [ :s | 
			s
				label: 'Show the chat condensed';
				id: #'chat-condensed' ].
	aScripter pulseUntilReady.
	self
		assert: ((aChat query // GtLCondensedMessageElement) all last infoString
				includesSubstring: ' · working… · ').
	theBars := (GtLWorkSessionTimeline of: aWorkSession) lanes
			flatCollect: [ :each | each bars select: [ :aBar | aBar object == aTurn ] ].
	self assert: theBars first end isNil.
	aWorkSession system clock advance: 10 seconds.
	GtLWorkbenchExamples new
		writeHookRecord: 'stop'
		of: aWorkSession
		data: (Dictionary new
				at: 'last_assistant_message' put: 'FINAL: DONE';
				yourself).
	aWorkSession workbench monitor tick.
	self assert: aWorkSession status agentState equals: #waitingForYou.
	self assert: aWorkSession workingTurn isNil.
	self assert: aWorkSession lastAnswer text equals: 'FINAL: DONE'.
	self
		assert: (GtLWorkSessionSummary of: aWorkSession) lastAnswer
		equals: 'FINAL: DONE'.
	self
		assert: (GtLWorkSessionSummary of: aWorkSession) now
		equals: 'answered: FINAL: DONE'.
	self assertNoRenderingErrorsIn: aScripter.
	^ aWorkSession
]

{ #category : 'support - chat' }
GtLWorkSessionViewsExamples >> answerTextOf: aTurnElement [
	"What a turn shows in the place of its answer: the answer, or what its state says instead; empty while the agent works on it."

	^ String cr
		join: ((aTurnElement query // #'session-chat-answer') all
				collect: [ :each | each text asString ])
]

{ #category : 'support' }
GtLWorkSessionViewsExamples >> assertNoRenderingErrorsIn: aScripter [
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter
]

{ #category : 'support' }
GtLWorkSessionViewsExamples >> assertTriangleIsCentredOnTheFirstLineOf: anExpander [
	"Centred to the pixel the triangle is drawn at."

	| aTriangle aLine |
	aTriangle := (anExpander childNamed: #sidebar) children first bounds inSpace
			bounds.
	aLine := self firstLineCentreOf: anExpander.
	self assert: (aTriangle center y - aLine) abs <= 1.5
]

{ #category : 'examples - glance' }
GtLWorkSessionViewsExamples >> atAGlanceBeforeAnyMessageSaysSo [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.5 agent-workbench/rule-25 the At a glance tab has an empty state: an agent that wrote nothing yet has its two charts saying so'>
	| aCards theTexts |
	aCards := GtLWorkSessionCardsElement new
			workSession: GtLWorkbenchExamples new createdWorkSession.
	theTexts := (aCards query // BrLabel) all
			collect: [ :each | each text asString ].
	self assert: (theTexts includes: 'no messages yet').
	self assert: (theTexts includes: 'no tool calls yet').
	self assert: (theTexts includes: 'Last answer').
	^ aCards
]

{ #category : 'examples - glance' }
GtLWorkSessionViewsExamples >> atAGlanceShowsTheContextAndTheToolKindsAsWideCards [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.5 At a glance is the cards: after the small cards, a wide card shows a column per message for the context size and another a bar per tool kind (red when one failed); a click on a bar opens the calls of that kind'>
	| aWorkSession aScripter theCards theBars anInspected |
	aWorkSession := self workSessionWithThreeTurns.
	aScripter := self scripterOn: aWorkSession tab: 'At a glance'.
	theCards := (aScripter element query // GtLWorkSessionCardElement) all.
	self
		assert: ((theCards collect: [ :each | each card title ]) last: 2) asArray
		equals: #('Context over time' 'Tool calls by kind').
	self assert: theCards last width > (theCards first width * 2).
	self
		assert: (aScripter element query // #glanceContext) anyOne children size
		equals: aWorkSession activity contextSamples size.
	theBars := (aScripter element query // #glanceTools) anyOne children.
	self
		assert: (theBars collect: [ :each | each children first text asString ]) asArray
		equals: #('Bash' 'Read' 'gt-image' 'Task' 'Glob').
	self
		assert: theBars first children second background paint color
		equals: BrGlamorousColors errorBackgroundColor.
	self click: #'tools-glob' in: aScripter.
	anInspected := (aScripter element pages last contentElement query
			// GtInspector) anyOne objectHolder value object.
	self assert: anInspected size equals: 1.
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'support' }
GtLWorkSessionViewsExamples >> attributeClassesOf: aText at: aSubstring [
	^ ((aText attributesAt: (aText asString indexOfSubCollection: aSubstring))
		collect: [ :each | each class ]) asSet
]

{ #category : 'examples - cards' }
GtLWorkSessionViewsExamples >> cardsBeforeAnyActivitySayWhatIsMissing [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.5 agent-workbench/rule-25 the Cards tab has an empty state: before the agent ran, only the cards that apply are shown, and they say what is missing'>
	| theCards |
	theCards := GtLWorkSessionCard
			cardsFor: GtLWorkbenchExamples new memoryWorkbench newRequest preview workSession.
	self
		assert: (theCards collect: [ :each | each title ]) asArray
		equals: #('Agent' 'Last answer' 'Conversations' 'Image' 'Operations').
	self assert: theCards first figure equals: 'no agent'.
	self
		assert: (theCards detect: [ :each | each title = 'Operations' ]) detail
		equals: 'none yet'.
	^ theCards
]

{ #category : 'examples - cards' }
GtLWorkSessionViewsExamples >> cardsShowTheSessionAtAGlanceAndOpenTheirObjects [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.5 the At a glance view shows one fact per card (context, agent, last shownAnswerText, tool calls, subagents, tokens, conversations, image, operations); a click opens the object behind the card in the next pane'>
	| aWorkSession aScripter theCards anInspected |
	aWorkSession := self workSessionWithThreeTurns.
	aScripter := self scripterOn: aWorkSession tab: 'At a glance'.
	theCards := (aScripter element query // GtLWorkSessionCardElement) all.
	self
		assert: ((theCards collect: [ :each | each card title ]) first: 3) asArray
		equals: #('Context' 'Agent' 'Last answer').
	self
		assert: ((theCards detect: [ :each | each card title = 'Tool calls' ])
				childWithId: #cardFigure) text asString
		equals: '6'.
	self click: #'card-tool-calls' in: aScripter.
	anInspected := (aScripter element pages last contentElement query
			// GtInspector) anyOne objectHolder value object.
	self assert: anInspected size equals: 6.
	self assert: (anInspected allSatisfy: [ :each | each respondsTo: #status ]).
	self click: #'card-last-answer' in: aScripter.
	self assert: ((self tabLabelsOfTheLastPageIn: aScripter) includes: 'Answer').
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkSessionViewsExamples >> cellsThatMayBeCutGiveAllOfTheirTextAsATooltip [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.8 the cells of the Work, Actions and Conversations views that may be cut at the pane''s edge give all of their text as a tooltip'>
	| aWorkSession aScripter theCells |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aScripter := GtLWorkbenchScripterExamples new
			scripterOn: ((aWorkSession gtWorkFor: GtPhlowEmptyView new)
					asElementDo: [ :anElement | anElement ])
			model: aWorkSession.
	theCells := (aScripter element query // BrLabel) all
			select: [ :each | 
				each aptitude children
					anySatisfy: [ :anAptitude | anAptitude isKindOf: BrGlamorousWithExplicitTooltipAptitude ] ].
	self
		assert: (theCells collect: [ :each | each text asString ]) asArray
		equals: (aWorkSession workRows collect: [ :each | each second asString ]) asArray.
	self
		assert: ((GtLViewCells labelWithTooltip: 'a long reason') aptitude children
				anySatisfy: [ :each | each isKindOf: BrGlamorousWithExplicitTooltipAptitude ]).
	^ aScripter
]

{ #category : 'examples - chat' }
GtLWorkSessionViewsExamples >> chatComposerContinuesTheConversation [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.2 the Chat has a composer as the ACP chat does: type a prompt and Send continues the current conversation when the work session allows it; the prompt is sent as a new run of that conversation and the editor is emptied'>
	| aWorkSession aScripter aComposer theConversations |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkSession stopAgent.
	theConversations := aWorkSession agent conversations size.
	aScripter := self scripterOn: aWorkSession tab: 'Chat'.
	aComposer := (aScripter element query // GtLAgentComposerElement) anyOne.
	self assert: aComposer sendButton isEnabled.
	self
		assert: aComposer sendButton label asString
		equals: 'Continue the conversation in Terminal'.
	self
		assert: aComposer otherChoiceIds asArray
		equals: #(#'chat-newConversation-mcp').
	self
		assert: aComposer runModeChoiceIds asArray
		equals: #(#'chat-continueConversation-acp' #'chat-newConversation-mcp-acp').
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Focus the chat input';
				id: #'chat-input' ].
	aScripter
		typeStep: [ :aStep | 
			aStep
				label: 'Type the prompt';
				text: 'Now run the tests' ].
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Send';
				id: #'chat-send' ].
	aScripter pulseUntilReady.
	self
		assert: (aWorkSession agent currentRun prompt includesSubstring: 'Now run the tests').
	self assert: aWorkSession agent conversations size equals: theConversations.
	self assert: aComposer prompt isEmpty.
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples - chat' }
GtLWorkSessionViewsExamples >> chatComposerOfANotRespondingImageSaysWhatFreesIt [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.15 the Chat''s composer of an image that does not respond says so in the badge''s word and names the operations that unblock it, in full, on up to two lines'>
	| aWorkSession aScripter aComposer |
	aWorkSession := GtLWorkbenchExamples new unresponsiveImage.
	aScripter := self scripterOn: aWorkSession tab: 'Chat'.
	aComposer := (aScripter element query // GtLAgentComposerElement) anyOne.
	self assert: aComposer sendButton isEnabled not.
	self
		assert: aComposer reasonText
		equals: 'The image does not respond (Not responding): Interrupt the busy process frees it, or Kill image ends it.'.
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples - chat' }
GtLWorkSessionViewsExamples >> chatComposerOfAStoppedSessionSaysWhatStartsIt [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.7 the Chat''s composer of a work session that cannot take a prompt says why in full and what unblocks it: a stopped image names the operation that starts it with the agent'>
	| aWorkSession aScripter aComposer |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aScripter := self scripterOn: aWorkSession tab: 'Chat'.
	aComposer := (aScripter element query // GtLAgentComposerElement) anyOne.
	self assert: aComposer sendButton isEnabled not.
	self
		assert: aComposer reasonText
		equals: 'The image is not running (Stopped): Start and continue starts it with the agent.'.
	self assertNoRenderingErrorsIn: aScripter.
	^ aComposer
]

{ #category : 'examples - chat' }
GtLWorkSessionViewsExamples >> chatComposerSaysWhyItCannotSendWhileTheAgentWorks [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.2 while the agent works the Chat''s Send is disabled and says why and what unblocks it; a prompt never interrupts a working turn'>
	| aWorkSession aScripter aComposer |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aScripter := self scripterOn: aWorkSession tab: 'Chat'.
	aComposer := (aScripter element query // GtLAgentComposerElement) anyOne.
	self assert: aComposer sendButton isEnabled not.
	self
		assert: aComposer reasonText
		equals: 'The agent runs in its terminal: prompt it there, or stop it to prompt it from here.'.
	self assert: aComposer send isNil.
	self assertNoRenderingErrorsIn: aScripter.
	^ aComposer
]

{ #category : 'examples - chat' }
GtLWorkSessionViewsExamples >> chatFollowsTheTranscriptWhileTheAgentWorks [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.2 the Chat is live: when the agent writes more of its transcript, the monitor reads it and the open chat shows the new answer and the next prompt, in place (no rebuild of the earlier turns)'>
	| aWorkSession aScripter aStart aChat aFirstTurn theTurns |
	aWorkSession := self workSessionWithThreeTurns.
	aScripter := self scripterOn: aWorkSession tab: 'Chat'.
	aChat := self liveChatIn: aScripter.
	aFirstTurn := aChat chat turns first.
	aStart := aWorkSession agent currentRun startedAt + 2 seconds.
	self
		write: (Array
				streamContents: [ :aStream | 
					aStream
						nextPut: (self records
								result: 't6'
								content: 'a.st'
								failed: false
								at: aStart + 184 seconds);
						nextPutAll: (self records
								assistant: 'm9'
								content: {self records text: 'The session added **one** method.'}
								context: 20100
								output: 60
								at: aStart + 190 seconds);
						nextPut: (self records user: 'Thanks.' at: aStart + 240 seconds) ])
		intoTranscriptOf: aWorkSession.
	aWorkSession workbench monitor tick.
	aScripter pulseUntilReady.
	self assert: (self liveChatIn: aScripter) == aChat.
	self assert: aChat chat turns first == aFirstTurn.
	theTurns := self turnElementsIn: aChat.
	self assert: theTurns size equals: 4.
	self assert: ((self answerTextOf: theTurns third) includesSubstring: '**one**').
	self assert: ((self agentDetailsOf: theTurns last) endsWith: 'working…').
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples - chat' }
GtLWorkSessionViewsExamples >> chatOfABrokenDescriptorSaysItsAgentIsNotKnown [
	"The page says once that session.json cannot be read and what to do, in the composer's refusal; the Chat says only that it has no conversation to show."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.15 the Chat and its composer of a work session whose session.json cannot be read say that its agent is not known and point to Open folder'>
	| aWorkSession aScripter aComposer |
	aWorkSession := GtLWorkbenchExamples new brokenDescriptorIsAProblemRow.
	aScripter := self scripterOn: aWorkSession tab: 'Chat'.
	aComposer := (aScripter element query // GtLAgentComposerElement) anyOne.
	self
		assert: aComposer reasonText
		equals: 'The work session''s session.json cannot be read, so its agent and its conversation are not known (Descriptor problem): Open folder shows its folder.'.
	self
		assert: (aWorkSession sessionChat run noticeIn: aWorkSession sessionChat)
		equals: 'No conversation to show: the agent is not known.'.
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples - chat' }
GtLWorkSessionViewsExamples >> chatRendersMarkdownAndCompactToolCalls [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.2 the Chat reads like the ACP chat: prompts and answers as cards, Markdown styled as Gt4Llm styles it, tool calls as compact lines with their state that open the tool call'>
	| aWorkSession aScripter theTurns aSecond theStatuses aFailed |
	aWorkSession := self workSessionWithThreeTurns.
	aScripter := self scripterOn: aWorkSession tab: 'Chat'.
	theTurns := self turnElementsIn: (self liveChatIn: aScripter).
	self assert: theTurns size equals: 3.
	self
		assert: ((self
				attributeClassesOf: (theTurns first query // #'session-chat-answer') anyOne text
				at: 'README.md**') includes: BlFontWeightAttribute).
	aSecond := theTurns second.
	self
		assert: ((self
				attributeClassesOf: (aSecond query // #'session-chat-answer') anyOne text
				at: 'missing.txt') includes: BlFontFamilyAttribute).
	self expandWorkOf: aSecond in: aScripter.
	theStatuses := ((aSecond query // #'session-chat-tool-call') all
			collect: [ :aRow | (aRow query // #'session-chat-tool-status') anyOne ])
			asArray.
	self
		assert: (theStatuses collect: [ :each | each text asString ])
		equals: #('done · 2 s' 'done · 27 s' 'failed · 1 s').
	self
		assert: ((theStatuses last text attributesAt: 1)
				detect: [ :each | each isKindOf: BlTextForegroundAttribute ]
				ifNone: [ nil ]) paint
		equals: BrGlamorousColors errorBorderColor.
	aFailed := (aSecond query // #'session-chat-tool-call') all last.
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Open the failed tool call';
				onChildFromBlock: [ :anElement | aFailed ] ].
	aScripter pulseUntilReady.
	self assert: aScripter element pages size equals: 2.
	self assert: ((self tabLabelsOfTheLastPageIn: aScripter) includes: 'Result').
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples - chat' }
GtLWorkSessionViewsExamples >> chatSaysNoAnswerOnceTheAgentNoLongerWorks [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.2 an unanswered turn says working… only while the agent works on it: once the agent ended, the Chat, the condensed Chat and the Timeline show it as a turn with no answer, ended at its last activity'>
	| aWorkSession aScripter aTurn theBars |
	aWorkSession := self workSessionWithThreeTurns.
	aScripter := self scripterOn: aWorkSession tab: 'Chat'.
	aTurn := aWorkSession sessionChat turns last.
	self assert: aTurn lastTime notNil.
	self assert: aWorkSession workingTurn == aTurn.
	self
		assert: ((self agentDetailsOf: (self turnElementsIn: (self liveChatIn: aScripter)) last)
				endsWith: 'working…').
	aWorkSession system host processes
		crash: aWorkSession agent currentRun identity.
	aWorkSession workbench monitor
		tick;
		probeAll.
	self assert: aWorkSession status agentState equals: #ended.
	aScripter pulseUntilReady.
	self
		assert: (self answerTextOf: (self turnElementsIn: (self liveChatIn: aScripter)) last)
		equals: 'no answer: the agent stopped'.
	aScripter
		clickStep: [ :s | 
			s
				label: 'Show the chat condensed';
				id: #'chat-condensed' ].
	aScripter pulseUntilReady.
	self
		assert: ((aScripter element query // GtLCondensedMessageElement) all last infoString
				endsWith: ' · no answer: the agent stopped').
	theBars := (GtLWorkSessionTimeline of: aWorkSession) lanes
			flatCollect: [ :each | each bars select: [ :aBar | aBar object == aTurn ] ].
	self assert: theBars size equals: 1.
	self assert: theBars first end equals: aTurn lastTime.
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples - chat' }
GtLWorkSessionViewsExamples >> chatShowsTheTextOfATurnWithoutAnswerInGray [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.2 in the Chat, the texts of a turn the agent did not end are not shown as an answer: the place of its answer says, in grey as its caption, that it has none; the answered turn''s text is not gray'>
	| aWorkSession aScripter theTurnElements aNoAnswer |
	aWorkSession := self nowSaysTheLatestTurnHasNoAnswerAfterTheAgentStopped.
	aScripter := self scripterOn: aWorkSession tab: 'Chat'.
	theTurnElements := self turnElementsIn: (self liveChatIn: aScripter).
	self assert: theTurnElements size equals: 2.
	self
		assert: (self
				isGray: (theTurnElements first query // #'session-chat-answer') anyOne text)
				not.
	aNoAnswer := (theTurnElements last query // #'session-chat-answer') anyOne.
	self assert: (self isGray: aNoAnswer text).
	self assert: aNoAnswer text asString equals: 'no answer: the agent stopped'.
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples - tabs' }
GtLWorkSessionViewsExamples >> chatToggleSwitchesToTheCondensedChatAndBack [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.5 the condensed chat is a mode of the Chat tab: its Condensed toggle shows the bars, and toggled again the full chat comes back as it was'>
	| aWorkSession aScripter aChat aFull |
	aWorkSession := self workSessionWithThreeTurns.
	aScripter := self scripterOn: aWorkSession tab: 'Chat'.
	aChat := (aScripter element query // GtLWorkSessionChatElement) anyOne.
	aFull := self liveChatIn: aScripter.
	aScripter
		clickStep: [ :s | 
			s
				label: 'Condensed';
				id: #'chat-condensed' ].
	self assert: aChat isCondensed.
	self assert: (aChat query // GtLCondensedMessageElement) all size equals: 6.
	aScripter
		clickStep: [ :s | 
			s
				label: 'Full';
				id: #'chat-condensed' ].
	self assert: aChat isCondensed not.
	self assert: (self liveChatIn: aScripter) == aFull.
	^ aScripter
]

{ #category : 'examples - chat' }
GtLWorkSessionViewsExamples >> chatTrianglesAreCentredOnTheFirstLineOfTheirSection [
	"Each section's triangle is centred on the first line that the section shows: with the prompt and the answer open and the work collapsed to its summary, then with each section toggled."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.2 the triangle of each section of a turn in the Chat is centred on the first line the section shows, collapsed or expanded'>
	| aWorkSession aScripter aTurnElement theSections aViewer |
	aViewer := GtLSessionChatElementExamples new.
	aWorkSession := self workSessionWithThreeTurns.
	aScripter := self scripterOn: aWorkSession tab: 'Chat'.
	aTurnElement := (self turnElementsIn: (self liveChatIn: aScripter)) first.
	theSections := (aTurnElement query // BrExpander) all
			select: [ :each | 
				(each id asSymbol beginsWith: 'session-chat-')
					and: [ each visibility isVisible ] ].
	self assert: theSections size equals: 3.
	theSections do: [ :each | aViewer assertTriangleIsOnTheFirstLineOf: each ].
	aScripter
		doStep: [ :aStep | 
			aStep
				label: 'Toggle every section';
				block: [ theSections do: [ :each | each toggleExpanded ] ] ].
	theSections do: [ :each | aViewer assertTriangleIsOnTheFirstLineOf: each ].
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples - chat' }
GtLWorkSessionViewsExamples >> chatWithThreeHundredTurnsBuildsOnlyTheVisibleTurns [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.2 many messages stay fast: the Chat is a list that builds an element only for the turns it shows, and it shows the latest'>
	| aScripter theShown |
	aScripter := self scripterOn: self workSessionWithThreeHundredTurns tab: 'Chat'.
	theShown := self turnElementsIn: (self liveChatIn: aScripter).
	self assert: theShown size < 40.
	self
		assert: (theShown anySatisfy: [ :each | each turn promptText = 'Question 300' ]).
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples - chat' }
GtLWorkSessionViewsExamples >> chatWorkSummaryIsInTheTextFontNotTheCodeFont [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.2 the one-line work summary under an answer (tool calls by tool, duration) is a small button in GT''s text font, not a large monospace link'>
	| aScripter theSummaries theAttributes |
	aScripter := self scripterOn: self workSessionWithThreeTurns tab: 'Chat'.
	theSummaries := (aScripter element query // #'session-chat-work-summary') all.
	self assert: theSummaries notEmpty.
	theAttributes := ((theSummaries first query // BlTextElement) all
			collect: [ :each | (each text attributesAt: 1) printString ]) asArray.
	self assert: theAttributes notEmpty.
	self
		assert: (theAttributes
				noneSatisfy: [ :each | each includesSubstring: 'Source Code Pro' ]).
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'support' }
GtLWorkSessionViewsExamples >> click: aScripter at: aPoint of: aTrack [
	aScripter mouseMove
		to: (aTrack localPointToGlobal: aPoint);
		play.
	aScripter mouseDown play.
	aScripter mouseUp play.
	aScripter pulseUntilReady
]

{ #category : 'support' }
GtLWorkSessionViewsExamples >> click: anId in: aScripter [
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Click ' , anId;
				id: anId ].
	aScripter pulseUntilReady
]

{ #category : 'support' }
GtLWorkSessionViewsExamples >> click: aScripter on: aSpan of: aTrack [
	self
		click: aScripter
		at: (aTrack centerOf: aSpan)
		of: aTrack
]

{ #category : 'examples - cards' }
GtLWorkSessionViewsExamples >> clientCardIsAddedByItsPragmaMethod [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.5 a client package adds a card with a class-side <gtLWorkSessionCard:> method; it answers nil where it has nothing to show'>
	| aWorkSession aFile |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	self
		assert: ((GtLWorkSessionCard cardsFor: aWorkSession)
				noneSatisfy: [ :each | each title = 'Client scope' ]).
	aFile := aWorkSession agentFolder directory / '.claude' / 'client-scope.md'.
	aFile parent ensureCreateDirectory.
	aFile
		writeStreamDo: [ :aStream | 
			aStream
				nextPutAll: 'Scope: the debugger';
				lf;
				nextPutAll: 'Owner: the client' ].
	self
		assert: ((GtLWorkSessionCard cardsFor: aWorkSession)
				detect: [ :each | each title = 'Client scope' ]) detail
		equals: 'Scope: the debugger'.
	^ GtLWorkSessionCard cardsFor: aWorkSession
]

{ #category : 'examples - condensed chat' }
GtLWorkSessionViewsExamples >> condensedChatBeforeAnyMessageSaysSo [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.5 agent-workbench/rule-25 the Condensed chat tab has an empty state before the agent wrote anything'>
	| aChat |
	aChat := GtLCondensedChatElement new
			chat: GtLWorkbenchExamples new memoryWorkbench newRequest preview workSession
					sessionChat.
	self assert: aChat messages isEmpty.
	self
		assert: (aChat childWithId: #condensedEmpty) visibility
		equals: BlVisibility visible.
	self
		assert: ((aChat childWithId: #condensedEmpty) text asString
				beginsWith: 'No messages yet').
	^ aChat
]

{ #category : 'examples - big sessions' }
GtLWorkSessionViewsExamples >> condensedChatOfManyTurnsOpensAtTheLatest [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.2 the Condensed chat opens at the latest message, as the Chat does'>
	| aScripter theShown |
	aScripter := self
			condensedChatScripterOn: self workSessionWithThreeHundredTurns.
	theShown := (aScripter element query // GtLCondensedChatElement) anyOne
			messageElements.
	self assert: theShown size < 100.
	self
		assert: (theShown anySatisfy: [ :each | each turn promptText = 'Question 300' ]).
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples - condensed chat' }
GtLWorkSessionViewsExamples >> condensedChatScripterOn: aWorkSession [
	"The Chat tab, switched to its condensed mode by the tab's toggle."

	| aScripter |
	aScripter := self scripterOn: aWorkSession tab: 'Chat'.
	aScripter
		clickStep: [ :s | 
			s
				label: 'Show the chat condensed';
				id: #'chat-condensed' ].
	aScripter pulseUntilReady.
	^ aScripter
]

{ #category : 'examples - condensed chat' }
GtLWorkSessionViewsExamples >> condensedChatShowsMessagesAsBarsByLength [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.5 the Chat tab''s Condensed toggle shows each promptText and answer as a bar whose length grows with the message, coloured by author and failure, with a line of time, tokens and tools; a click opens the turn'>
	| aWorkSession aScripter theMessages |
	aWorkSession := self workSessionWithThreeTurns.
	aScripter := self condensedChatScripterOn: aWorkSession.
	theMessages := (aScripter element query // GtLCondensedMessageElement) all.
	self assert: theMessages size equals: 6.
	self assert: (theMessages at: 2) barWidth > (theMessages at: 4) barWidth.
	self
		assert: ((theMessages at: 4) childWithId: #messageBar) background paint color
		equals: BrGlamorousColors errorBackgroundColor.
	self
		assert: ((theMessages at: 4) infoString includesSubstring: '370 output tokens').
	self
		assert: ((theMessages at: 6) infoString includesSubstring: ' · working… · ').
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Open the second shownAnswerText';
				onChildFromBlock: [ :anElement | theMessages at: 4 ] ].
	aScripter pulseUntilReady.
	self assert: ((self tabLabelsOfTheLastPageIn: aScripter) includes: 'Work').
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples - cards' }
GtLWorkSessionViewsExamples >> contextSizeReadsTheSameInEveryView [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.5 the context size reads the same in every view: the At a glance cards, the row of the sessions list and the workbench Overview show it compact, in tokens'>
	| aWorkSession aCard aStopped |
	aWorkSession := self workSessionWithThreeTurns.
	aCard := GtLWorkSessionCard contextCardFor: aWorkSession.
	self assert: aCard figure equals: '19.8k tokens'.
	self
		assert: ((GtLWorkSessionRowElement new workSession: aWorkSession) detailsText
				includesSubstring: 'context 19.8k tokens').
	self
		assert: (GtLWorkbenchExamples new tableCell: 'Context' of: aWorkSession)
		equals: '19.8k tokens'.
	aStopped := GtLWorkbenchExamples new stoppedWorkSession.
	self
		assert: (GtLWorkbenchExamples new tableCell: 'Context' of: aStopped)
		equals: '—'.
	self
		assert: (GtLContextUsage
				used: 500
				of: 200000
				estimated: true
				from: 'an estimate') labelText
		equals: '≈<1%'.
	self
		assert: (GtLContextUsage
				used: 500
				of: 200000
				estimated: false
				from: 'the adapter') labelText
		equals: '<1%'.
	^ aCard
]

{ #category : 'examples - cards' }
GtLWorkSessionViewsExamples >> conversationsViewPreviewsTheLastAnswerAsPlainText [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.5 the Conversations view previews each conversation''s last shownAnswerText as plain text on one line, as At a glance does, not as Markdown source'>
	| aWorkSession aScripter theTexts |
	aWorkSession := self workSessionWithThreeTurns.
	aScripter := self scripterOn: aWorkSession tab: 'Conversations'.
	theTexts := (aScripter element query // BrLabel) all
			collect: [ :each | each text asString ].
	self
		assert: (theTexts anySatisfy: [ :each | each beginsWith: 'Done: greeting ^ ''Hello''' ]).
	self assert: (theTexts noneSatisfy: [ :each | each includesSubstring: '```' ]).
	^ aScripter
]

{ #category : 'examples - descriptor' }
GtLWorkSessionViewsExamples >> descriptorIsHighlightedJsonWithItsDictionaryDescriptorAndSpec [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.10 the Descriptor view shows session.json with JSON highlighting, and its actions open the parsed dictionary, the descriptor object and its spec, each with its own views'>
	| aWorkSession aScripter anEditor |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aScripter := self scripterOn: aWorkSession tab: 'Descriptor'.
	anEditor := (aScripter element pages last contentElement query // BrEditor) all
			detect: [ :each | each text asString beginsWith: '{' ].
	self
		assert: ((self attributeClassesOf: anEditor text at: '"name"')
				includes: BlTextForegroundAttribute).
	self click: #'descriptor-inspect-json' in: aScripter.
	self assert: aScripter element pages size equals: 2.
	self
		assert: (aScripter element pages last contentElement query // GtInspector) anyOne
				objectHolder value object isDictionary.
	self click: #'descriptor-inspect-model' in: aScripter.
	self assert: aScripter element pages size equals: 2.
	self
		assert: (#('JSON' 'Problems' 'Unknown keys')
				allSatisfy: [ :each | (self tabLabelsOfTheLastPageIn: aScripter) includes: each ]).
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Inspect the spec';
				onChildFromBlock: [ :anElement | 
					(aScripter element pages first contentElement query // BrButton) all
						detect: [ :each | each label asString = 'Spec' ] ] ].
	aScripter pulseUntilReady.
	self
		assert: ((self tabLabelsOfTheLastPageIn: aScripter) includes: 'Strategies').
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples - cards' }
GtLWorkSessionViewsExamples >> emptyContextCardKeepsItsPlaceWithADash [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.7 a value the views have nothing for shows a dash or a phrase, never a blank: the Context card of a conversation without a message keeps its place with a dash, as the Last answer card does'>
	| aWorkSession aCard |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	self assert: aWorkSession activity messageCount equals: 0.
	aCard := GtLWorkSessionCard contextCardFor: aWorkSession.
	self
		assert: aCard figure
		equals: (GtLWorkSessionCard lastAnswerCardFor: aWorkSession) figure.
	self assert: aCard figure equals: '–'.
	self assert: aCard detail equals: 'no messages yet'.
	^ aCard
]

{ #category : 'support - chat' }
GtLWorkSessionViewsExamples >> expandWorkOf: aTurnElement in: aScripter [
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Expand the work of the turn';
				onChildFromBlock: [ :anElement | (aTurnElement query // #'session-chat-work-summary') anyOne ] ].
	aScripter pulseUntilReady
]

{ #category : 'support' }
GtLWorkSessionViewsExamples >> exportTab: aLabel of: aWorkSession as: aFileName [
	"A picture of the tab at the width GT gives a pane; the tab is selected through its model, as a scroll of the tab bar would let a user click it."

	| aScripter aTab |
	aScripter := BlScripter new
			extent: 1600 @ 1000;
			model: aWorkSession;
			element: (GtPager createWrappedOn: aWorkSession gtDefaultInspectorTool);
			yourself.
	aScripter pulseUntilReady.
	aTab := (aScripter element query // BrTab) all
			detect: [ :each | each label asString = aLabel ].
	aTab viewModel select.
	aScripter pulseUntilReady.
	BlExporter png
		element: aScripter element;
		fileName: aFileName;
		export.
	^ aScripter
]

{ #category : 'support' }
GtLWorkSessionViewsExamples >> firstLineCentreOf: anExpander [
	"The height, in the space, of the middle of the first line anExpander shows: in its top-most text, a label's line without its padding, or the first line of an editor's paragraph, which may wrap."

	| theTexts aText aBounds |
	theTexts := (anExpander query // BlTextElement) all
			, (anExpander query // BrTextEditorParagraphElement) all
			select: [ :each | 
				(self isShown: each in: anExpander)
					and: [ each bounds inSpace bounds height > 0
							and: [ (each isKindOf: BlTextElement) not or: [ each text isNotEmpty ] ] ] ].
	aText := theTexts detectMin: [ :each | each bounds inSpace bounds top ].
	aBounds := aText bounds inSpace bounds.
	(aText isKindOf: BrTextEditorParagraphElement)
		ifTrue: [ ^ (aBounds top + (aText globalCursorBoundsForIndex: 0) bottom) / 2 ].
	^ (aBounds top + aText padding top + aBounds bottom - aText padding bottom) / 2
]

{ #category : 'support' }
GtLWorkSessionViewsExamples >> foregroundOf: aLabel [
	^ ((aLabel text attributesAt: 1)
		detect: [ :each | each class = BlTextForegroundAttribute ]
		ifNone: [ nil ]) ifNotNil: [ :anAttribute | anAttribute paint ]
]

{ #category : 'examples - last answer' }
GtLWorkSessionViewsExamples >> interruptInAToolResultAloneEndsTheTurn [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.5 Claude Code records an interrupt during a tool call in the call''s result: that record alone says that the turn was interrupted'>
	| aWorkSession aStart aTurn |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aStart := aWorkSession agent currentRun startedAt + 2 seconds.
	self
		startHookedTranscriptOf: aWorkSession
		with: (Array
				streamContents: [ :aStream | 
					aStream nextPut: (self records user: 'First' at: aStart).
					aStream
						nextPutAll: (self records
								assistant: 'm1'
								content: {self records text: 'Let me look first.'.
										self records
											tool: 'Bash'
											id: 't1'
											input: {'command' -> 'sleep 60'} asOrderedDictionary}
								context: 1000
								output: 10
								at: aStart + 1 second).
					aStream
						nextPut: (self records
								result: 't1'
								content: '[Request interrupted by user for tool use]'
								failed: true
								at: aStart + 5 seconds) ]).
	aWorkSession system clock advance: 10 seconds.
	aWorkSession workbench monitor tick.
	aTurn := aWorkSession sessionChat turns last.
	self assert: aTurn isInterrupted.
	self
		assert: (aWorkSession sessionChat stateOf: aTurn) text
		equals: 'no answer: the turn was interrupted'.
	GtLWorkSessionChatExamples new assertTheChatsOfTheWorkSessionAgree: aWorkSession.
	^ aWorkSession
]

{ #category : 'examples - last answer' }
GtLWorkSessionViewsExamples >> interruptInTheTerminalEndsTheWorkingState [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.5 a turn the user interrupted in the terminal ends the working state, though Claude Code runs no hook on an interrupt: the agent waits for the user and now says the turn has no answer, until the next prompt'>
	| aWorkSession |
	aWorkSession := self interruptedToolUseHasNoAnswer.
	self assert: aWorkSession status agentState equals: #waitingForYou.
	self
		assert: (GtLWorkSessionSummary of: aWorkSession) now
		equals: 'no answer: the turn was interrupted' , ' (prompt: First)'.
	GtLWorkbenchExamples new
		writeHookRecord: 'userpromptsubmit'
		of: aWorkSession
		data: {'prompt' -> 'Go on'} asDictionary.
	self
		write: {self records user: 'Go on' at: aWorkSession now + 100 milliSeconds}
		intoTranscriptOf: aWorkSession.
	aWorkSession workbench monitor tick.
	self assert: aWorkSession status agentState equals: #working.
	self
		assert: (GtLWorkSessionSummary of: aWorkSession) now
		equals: 'prompt: Go on'.
	GtLWorkSessionChatExamples new assertTheChatsOfTheWorkSessionAgree: aWorkSession.
	^ aWorkSession
]

{ #category : 'examples - last answer' }
GtLWorkSessionViewsExamples >> interruptedToolUseHasNoAnswer [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.5 Claude Code records an interrupt during a tool call in the call''s result and as a text: the turn has no answer and the agent does not work on it'>
	| aWorkSession aStart aTurn |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aStart := aWorkSession agent currentRun startedAt + 2 seconds.
	self
		startHookedTranscriptOf: aWorkSession
		with: (Array
				streamContents: [ :aStream | 
					aStream nextPut: (self records user: 'First' at: aStart).
					aStream
						nextPutAll: (self records
								assistant: 'm1'
								content: {self records text: 'Let me look first.'.
										self records
											tool: 'Bash'
											id: 't1'
											input: {'command' -> 'sleep 60'} asOrderedDictionary}
								context: 1000
								output: 10
								at: aStart + 1 second).
					aStream
						nextPut: (self records
								result: 't1'
								content: {self records
											text: '[Request interrupted by user for tool use]'}
								failed: true
								at: aStart + 5 seconds).
					aStream
						nextPut: (self records
								user: {self records text: '[Request interrupted by user for tool use]'}
								at: aStart + 5 seconds) ]).
	aWorkSession system clock advance: 10 seconds.
	aWorkSession workbench monitor tick.
	aTurn := aWorkSession sessionChat turns last.
	self
		assert: (aWorkSession sessionChat shownTurns collect: [ :each | each promptText ])
				asArray
		equals: #('First').
	self assert: aTurn isInterrupted.
	self assert: aWorkSession workingTurn isNil.
	self assert: aWorkSession lastAnswer isNil.
	self
		assert: (aWorkSession sessionChat stateOf: aTurn) text
		equals: 'no answer: the turn was interrupted'.
	GtLWorkSessionChatExamples new assertTheChatsOfTheWorkSessionAgree: aWorkSession.
	^ aWorkSession
]

{ #category : 'examples - last answer' }
GtLWorkSessionViewsExamples >> interruptedTurnHasNoAnswerAndIsNotAPrompt [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.5 a Claude Code turn the user interrupted has no answer also when a later prompt follows it, and its interrupt record is not a prompt'>
	| aWorkSession aMonitor aStart theTurns |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aMonitor := aWorkSession workbench monitor.
	aStart := aWorkSession agent currentRun startedAt + 2 seconds.
	self
		startHookedTranscriptOf: aWorkSession
		with: (Array
				streamContents: [ :aStream | 
					aStream nextPut: (self records user: 'First' at: aStart).
					aStream
						nextPutAll: (self records
								assistant: 'm1'
								content: {self records text: 'Let me look first.'.
										self records
											tool: 'Bash'
											id: 't1'
											input: {'command' -> 'ls'} asOrderedDictionary}
								context: 1000
								output: 10
								at: aStart + 1 second).
					aStream
						nextPut: (self records
								result: 't1'
								content: 'a.txt'
								failed: false
								at: aStart + 2 seconds).
					aStream
						nextPut: (self records
								user: {self records text: '[Request interrupted by user]'}
								at: aStart + 3 seconds) ]).
	aWorkSession system clock advance: 10 seconds.
	GtLWorkbenchExamples new
		writeHookRecord: 'userpromptsubmit'
		of: aWorkSession
		data: {'prompt' -> 'Second'} asDictionary.
	self
		write: {self records user: 'Second' at: aWorkSession now + 100 milliSeconds}
		intoTranscriptOf: aWorkSession.
	aMonitor tick.
	theTurns := aWorkSession sessionChat shownTurns.
	self
		assert: (theTurns collect: [ :each | each promptText ]) asArray
		equals: #('First' 'Second').
	self assert: theTurns first isInterrupted.
	self
		assert: (aWorkSession agent currentConversation hasEnded: theTurns first) not.
	self assert: aWorkSession lastAnswer isNil.
	self
		assert: (theTurns collect: [ :each | (aWorkSession sessionChat stateOf: each) text ])
				asArray
		equals: {'no answer: the turn was interrupted'.
				'working…'}.
	GtLWorkSessionChatExamples new assertTheChatsOfTheWorkSessionAgree: aWorkSession.
	^ aWorkSession
]

{ #category : 'support' }
GtLWorkSessionViewsExamples >> isGray: aText [
	^ aText isEmpty not
		and: [ (aText attributesAt: 1)
				anySatisfy: [ :each | each class = BlTextForegroundAttribute and: [ each paint = Color gray ] ] ]
]

{ #category : 'support' }
GtLWorkSessionViewsExamples >> isShown: anElement in: anExpander [
	| anAncestor |
	anAncestor := anElement.
	[ anAncestor == anExpander ]
		whileFalse: [ (anAncestor visibility isVisible not or: [ anAncestor isKindOf: BrExpander ])
				ifTrue: [ ^ false ].
			anAncestor := anAncestor parent ].
	^ true
]

{ #category : 'support' }
GtLWorkSessionViewsExamples >> lane: aTimeline kind: aKind at: theSeconds [
	"A lane of bars of aKind a tenth of a second long, theSeconds after aTimeline's start; each opens its label."

	| aLane |
	aLane := GtLTimelineLane
			label: 'bars'
			depth: 1
			object: nil.
	theSeconds
		do: [ :each | 
			| aLabel |
			aLabel := 'bar at ' , each printString , ' s'.
			aLane
				addBar: (GtLTimelineBar
						label: aLabel
						start: aTimeline start + each seconds
						end: aTimeline start + (each + 0.1) seconds
						object: aLabel
						kind: aKind) ].
	^ aLane
]

{ #category : 'support' }
GtLWorkSessionViewsExamples >> lane: aTimeline toolCallsAt: theSeconds failedAt: theFailedSeconds [
	"A lane of tool calls a tenth of a second long, theSeconds after aTimeline's start; each opens its label."

	| aLane |
	aLane := GtLTimelineLane
			label: 'tool calls'
			depth: 1
			object: nil.
	(theSeconds collect: [ :each | each -> GtLTimelineBarKind tool ])
		, (theFailedSeconds collect: [ :each | each -> GtLTimelineBarKind failedTool ])
		do: [ :each | 
			| aLabel |
			aLabel := 'call at ' , each key printString , ' s'.
			aLane
				addBar: (GtLTimelineBar
						label: aLabel
						start: aTimeline start + each key seconds
						end: aTimeline start + (each key + 0.1) seconds
						object: aLabel
						kind: each value) ].
	^ aLane
]

{ #category : 'examples - last answer' }
GtLWorkSessionViewsExamples >> lastAnswerBeforeTheTranscriptIsTheStopHooksAnswer [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.4 before the transcript is read, the last shownAnswerText is the answer the run''s Stop hook reported, without a turn'>
	| aWorkSession anAnswer |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	self assert: aWorkSession lastAnswer isNil.
	GtLWorkbenchExamples new
		writeHookRecord: 'stop'
		of: aWorkSession
		data: (Dictionary new
				at: 'last_assistant_message' put: 'READY';
				yourself).
	aWorkSession workbench monitor tick.
	anAnswer := aWorkSession lastAnswer.
	self assert: anAnswer text equals: 'READY'.
	self assert: anAnswer turn isNil.
	self assert: (anAnswer headerText includesSubstring: 'Stop hook').
	^ anAnswer
]

{ #category : 'examples - last answer' }
GtLWorkSessionViewsExamples >> lastAnswerIsTheLatestAnsweredTurn [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.4 the last shownAnswerText is an object with the agent''s latest answer, its time and its turn; a turn still working is not an answer; its preview is plain text'>
	| aWorkSession anAnswer theTurns |
	aWorkSession := self workSessionWithThreeTurns.
	theTurns := aWorkSession sessionChat turns.
	anAnswer := aWorkSession lastAnswer.
	self assert: anAnswer text equals: self records secondAnswer.
	self assert: anAnswer turn == theTurns second.
	self assert: anAnswer turnNumber equals: 2.
	self assert: anAnswer time equals: theTurns second lastTime.
	self assert: (anAnswer preview: 20) equals: 'Done: greeting ^ ''He…'.
	^ anAnswer
]

{ #category : 'examples - last answer' }
GtLWorkSessionViewsExamples >> lastAnswerIsTheStopHooksAnswerUntilTheTranscriptHoldsIt [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.4 agent-workbench/request-10.7 after a new prompt the last shownAnswerText is the new answer: the latest run''s Stop hook answer while the transcript''s last answered turn ended before that run was asked (the transcript lags the hook), and the transcript''s turn, with its Markdown, once it holds the new answer'>
	| aWorkSession theScripts aMonitor theSeen |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	theScripts := GtLWorkbenchScriptingExamples new.
	aMonitor := aWorkSession workbench monitor.
	theScripts
		transcriptOf: aWorkSession
		prompt: 'First'
		answer: 'OLD ANSWER'
		at: aWorkSession agent currentRun startedAt + 1 second.
	GtLWorkbenchExamples new
		writeHookRecord: 'stop'
		of: aWorkSession
		data: {'last_assistant_message' -> 'OLD ANSWER'} asDictionary.
	aMonitor tick.
	theSeen := OrderedCollection with: aWorkSession lastAnswer turnNumber.
	aWorkSession system clock advance: 1 minute.
	aWorkSession stopAgent.
	aWorkSession sendPrompt: 'Second'.
	GtLWorkbenchExamples new
		writeHookRecord: 'stop'
		of: aWorkSession
		data: {'last_assistant_message' -> 'NEW ANSWER'} asDictionary.
	aMonitor tick.
	theSeen
		add: aWorkSession lastAnswer text;
		add: aWorkSession lastAnswer turn.
	theScripts
		transcriptOf: aWorkSession
		prompt: 'Second'
		answer: 'NEW **ANSWER**'
		at: aWorkSession now.
	aMonitor tick.
	theSeen
		add: aWorkSession lastAnswer text;
		add: aWorkSession lastAnswer turnNumber.
	self
		assert: theSeen asArray
		equals: {1.
				'NEW ANSWER'.
				nil.
				'NEW **ANSWER**'.
				2}.
	^ aWorkSession lastAnswer
]

{ #category : 'examples - last answer' }
GtLWorkSessionViewsExamples >> lastAnswerViewSaysWhenThereIsNoAnswerYet [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.4 agent-workbench/rule-25 the Last answer tab is present before the agent answered, with an empty state'>
	| aWorkSession aScripter |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aScripter := self scripterOn: aWorkSession tab: 'Last answer'.
	self
		assert: ((aScripter element pages last contentElement query // BrEditor) all
				anySatisfy: [ :each | each text asString beginsWith: 'No answer yet' ]).
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples - last answer' }
GtLWorkSessionViewsExamples >> lastAnswerViewShowsTheAnswerAndOpensItsTurn [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.4 the Last answer view shows the answer as Markdown under its time and turn, opens the turn, and says when there is no answer yet'>
	| aWorkSession aScripter anEditor |
	aWorkSession := self workSessionWithThreeTurns.
	aScripter := self scripterOn: aWorkSession tab: 'Last answer'.
	anEditor := (aScripter element pages last contentElement query // BrEditor) all
			detect: [ :each | each text asString includesSubstring: 'turn 2' ].
	self
		assert: ((self attributeClassesOf: anEditor text at: 'missing.txt')
				includes: BlFontFamilyAttribute).
	self click: #'answer-inspect-turn' in: aScripter.
	self assert: aScripter element pages size equals: 2.
	self assert: ((self tabLabelsOfTheLastPageIn: aScripter) includes: 'Work').
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'support - chat' }
GtLWorkSessionViewsExamples >> liveChatIn: aScripter [
	"The full chat of the Chat tab the scripter shows."

	^ (aScripter element query // GtLWorkSessionLiveChatElement) anyOne
]

{ #category : 'examples' }
GtLWorkSessionViewsExamples >> mcpServersViewNamesToolsAsTheChatDoes [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.8 the MCP servers view names a server''s tools as the Chat and the header do (gtoolkit: <tool>), with the name the agent gives them beside it'>
	| aWorkSession aView aServer |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aView := aWorkSession gtMcpServersFor: GtPhlowEmptyView new.
	self
		assert: (aView columns collect: [ :each | each title asString ]) asArray
		equals: #('Name' 'Source' 'Kind' 'Where' 'For the agent' 'Tool names').
	aServer := (GtLMcpServerConfiguration allOf: aWorkSession spec) first.
	self
		assert: aServer toolNamesText asString
		equals: 'gtoolkit: <tool>  mcp__gtoolkit__<tool>'.
	self
		assert: (GtLSessionChatToolCall displayNameOf: 'mcp__gtoolkit__examplesInClassesRun')
		equals: 'gtoolkit: examplesInClassesRun'.
	^ aView
]

{ #category : 'examples - last answer' }
GtLWorkSessionViewsExamples >> nowSaysTheLatestTurnHasNoAnswerAfterTheAgentStopped [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.6 after the agent stopped in the middle of a later turn, now says that this turn has no answer, with its prompt, not the answer of an earlier turn, while lastAnswer stays that earlier answer'>
	| aWorkSession aMonitor aStart aSummary |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aMonitor := aWorkSession workbench monitor.
	aStart := aWorkSession agent currentRun startedAt + 2 seconds.
	self
		startHookedTranscriptOf: aWorkSession
		with: (Array
				streamContents: [ :aStream | 
					aStream nextPut: (self records user: 'First' at: aStart).
					aStream
						nextPutAll: (self records
								assistant: 'm1'
								content: {self records text: 'FIRST DONE'}
								context: 1000
								output: 10
								at: aStart + 1 second) ]).
	aWorkSession system clock advance: 4 seconds.
	GtLWorkbenchExamples new
		writeHookRecord: 'stop'
		of: aWorkSession
		data: {'last_assistant_message' -> 'FIRST DONE'} asDictionary.
	aMonitor tick.
	self
		assert: (GtLWorkSessionSummary of: aWorkSession) now
		equals: 'answered: FIRST DONE'.
	aWorkSession system clock advance: 5 seconds.
	GtLWorkbenchExamples new
		writeHookRecord: 'userpromptsubmit'
		of: aWorkSession
		data: {'prompt' -> 'Second'} asDictionary.
	self
		write: {self records user: 'Second' at: aWorkSession now + 100 milliSeconds}
				, (self records
						assistant: 'm2'
						content: {self records text: 'Looking at it.'.
								self records
									tool: 'Bash'
									id: 't2'
									input: {'command' -> 'ls'} asOrderedDictionary}
						context: 1000
						output: 10
						at: aWorkSession now + 1 second)
		intoTranscriptOf: aWorkSession.
	aMonitor tick.
	self
		assert: (GtLWorkSessionSummary of: aWorkSession) now
		equals: 'running Bash'.
	aWorkSession system clock advance: 10 seconds.
	GtLWorkbenchExamples new
		writeHookRecord: 'sessionend'
		of: aWorkSession
		data: {'reason' -> 'other'} asDictionary.
	aMonitor tick.
	aSummary := GtLWorkSessionSummary of: aWorkSession.
	self assert: aSummary agentState equals: 'ended'.
	self
		assert: aSummary now
		equals: 'no answer: the agent stopped (prompt: Second)'.
	self assert: aSummary lastAnswer equals: 'FIRST DONE'.
	^ aWorkSession
]

{ #category : 'examples - chat' }
GtLWorkSessionViewsExamples >> pendingTurnLastsSinceItWasAsked [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.2 the turn of a prompt the transcript does not show yet lasts since the prompt was given: the Chat''s caption counts its time'>
	| aWorkSession aScripter theTurnElements |
	aWorkSession := self promptQueuedInTheSecondTheTurnEndedIsTheWorkingTurn.
	aWorkSession system clock advance: 7 seconds.
	self
		assert: ((aWorkSession sessionChat stateOf: aWorkSession workingTurn)
				durationTextOf: aWorkSession workingTurn)
		equals: '7 s'.
	aScripter := self scripterOn: aWorkSession tab: 'Chat'.
	theTurnElements := self turnElementsIn: (self liveChatIn: aScripter).
	self assert: theTurnElements size equals: 2.
	self
		assert: ((self agentDetailsOf: theTurnElements last) includesSubstring: '7 s').
	self assert: ((self agentDetailsOf: theTurnElements last) endsWith: 'working…').
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'support' }
GtLWorkSessionViewsExamples >> point: aScripter at: aPoint of: aTrack [
	"The pointer moves to aPoint of aTrack, and the space runs one frame (a scripter step would also wait for the tooltip's delay)."

	aScripter space
		dispatchEvent: (BlMouseMoveEvent primary
				position: (aTrack localPointToGlobal: aPoint);
				delta: 0 @ 0;
				timestamp: DateAndTime now;
				yourself).
	aScripter space pulse
]

{ #category : 'examples - chat' }
GtLWorkSessionViewsExamples >> promptQueuedInTheSecondTheTurnEndedIsTheWorkingTurn [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.6 a prompt submitted in the second its previous turn ended, both records read in one tick, is the turn the agent works on'>
	| aWorkSession aMonitor aStart aSummary |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aMonitor := aWorkSession workbench monitor.
	aStart := aWorkSession agent currentRun startedAt + 2 seconds.
	self
		startHookedTranscriptOf: aWorkSession
		with: (Array
				streamContents: [ :aStream | 
					aStream nextPut: (self records user: 'First' at: aStart).
					aStream
						nextPutAll: (self records
								assistant: 'm1'
								content: {self records text: 'FIRST DONE'}
								context: 1000
								output: 10
								at: aStart + 1 second) ]).
	aMonitor tick.
	aWorkSession system clock advance: 4 seconds.
	GtLWorkbenchExamples new
		writeHookRecord: 'stop'
		of: aWorkSession
		data: {'last_assistant_message' -> 'FIRST DONE'} asDictionary.
	aWorkSession system clock advance: 300 milliSeconds.
	GtLWorkbenchExamples new
		writeHookRecord: 'userpromptsubmit'
		of: aWorkSession
		data: {'prompt' -> 'Second'} asDictionary.
	aMonitor tick.
	aSummary := GtLWorkSessionSummary of: aWorkSession.
	self
		assert: (aWorkSession agent currentRun events collect: [ :each | each kind ]) asArray
		equals: #(#started #turnEnded #prompted).
	self assert: aSummary agentState equals: 'working'.
	self assert: aSummary now equals: 'prompt: Second'.
	self assert: aSummary lastAnswer equals: 'FIRST DONE'.
	self assert: aWorkSession workingTurn promptText equals: 'Second'.
	^ aWorkSession
]

{ #category : 'examples - chat' }
GtLWorkSessionViewsExamples >> promptRecordStampedBeforeTheHookSecondIsOneTurn [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.6 the transcript''s record of the latest prompt, stamped just before the second of its UserPromptSubmit record, is the turn of that prompt: the Chat shows it once, working'>
	| aWorkSession aMonitor aStart aSecond theTurns |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aMonitor := aWorkSession workbench monitor.
	aStart := aWorkSession agent currentRun startedAt + 2 seconds.
	self
		startHookedTranscriptOf: aWorkSession
		with: (Array
				streamContents: [ :aStream | 
					aStream nextPut: (self records user: 'First' at: aStart).
					aStream
						nextPutAll: (self records
								assistant: 'm1'
								content: {self records text: 'FIRST DONE'}
								context: 1000
								output: 10
								at: aStart + 1 second) ]).
	aWorkSession system clock advance: 4 seconds.
	GtLWorkbenchExamples new
		writeHookRecord: 'stop'
		of: aWorkSession
		data: {'last_assistant_message' -> 'FIRST DONE'} asDictionary.
	aMonitor tick.
	aWorkSession system clock advance: 5 seconds.
	aSecond := DateAndTime fromUnixTime: aWorkSession now asUnixTime.
	self
		write: {self records user: 'Second' at: aSecond + 950 milliSeconds}
		intoTranscriptOf: aWorkSession.
	aWorkSession system clock advance: 1 second + 20 milliSeconds.
	GtLWorkbenchExamples new
		writeHookRecord: 'userpromptsubmit'
		of: aWorkSession
		data: {'prompt' -> 'Second'} asDictionary.
	aMonitor tick.
	theTurns := aWorkSession sessionChat shownTurns.
	self
		assert: (theTurns collect: [ :each | each promptText ]) asArray
		equals: #('First' 'Second').
	self assert: aWorkSession workingTurn == aWorkSession sessionChat turns last.
	self
		assert: (theTurns collect: [ :each | (aWorkSession sessionChat stateOf: each) text ])
				asArray
		equals: {''.
				'working…'}.
	^ aWorkSession
]

{ #category : 'examples - chat' }
GtLWorkSessionViewsExamples >> promptTheTranscriptDoesNotShowYetIsTheWorkingTurn [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.2 a prompt the agent got in the second its previous turn ended, which the transcript does not show yet, is the turn it works on: the Chat, the condensed Chat and the Timeline show it working, the previous turn keeps its answer, and the summary''s now names the new prompt'>
	| aWorkSession aMonitor aTurn aWorkingTurn aScripter aChat theTurnElements theBars |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aMonitor := aWorkSession workbench monitor.
	GtLWorkbenchScriptingExamples new
		transcriptOf: aWorkSession
		prompt: 'First'
		answer: 'FIRST DONE'
		at: aWorkSession agent currentRun startedAt + 18 seconds + 300 milliSeconds.
	aWorkSession system clock advance: 20 seconds + 400 milliSeconds.
	GtLWorkbenchExamples new
		writeHookRecord: 'stop'
		of: aWorkSession
		data: {'last_assistant_message' -> 'FIRST DONE'} asDictionary.
	aMonitor tick.
	aTurn := aWorkSession sessionChat turns last.
	aWorkSession system clock advance: 100 milliSeconds.
	GtLWorkbenchExamples new
		writeHookRecord: 'userpromptsubmit'
		of: aWorkSession
		data: {'prompt' -> 'Second'} asDictionary.
	aMonitor tick.
	self assert: aWorkSession status agentState equals: #working.
	aWorkingTurn := aWorkSession workingTurn.
	self assert: aWorkingTurn promptText equals: 'Second'.
	self assert: aWorkSession workingTurn == aWorkingTurn.
	self
		assert: aWorkSession sessionChat shownTurns asArray
		equals: {aTurn.
				aWorkingTurn}.
	self assert: aWorkSession lastAnswer turn == aTurn.
	self
		assert: (GtLWorkSessionSummary of: aWorkSession) now
		equals: 'prompt: Second'.
	aScripter := self scripterOn: aWorkSession tab: 'Chat'.
	aChat := (aScripter element query // GtLWorkSessionChatElement) anyOne.
	theTurnElements := self turnElementsIn: aChat.
	self assert: theTurnElements size equals: 2.
	self
		assert: ((self agentDetailsOf: theTurnElements first) endsWith: 'working…') not.
	self assert: theTurnElements last turn promptText equals: 'Second'.
	self assert: ((self agentDetailsOf: theTurnElements last) endsWith: 'working…').
	aScripter
		clickStep: [ :s | 
			s
				label: 'Show the chat condensed';
				id: #'chat-condensed' ].
	aScripter pulseUntilReady.
	self
		assert: ((aChat query // GtLCondensedMessageElement) all last infoString
				includesSubstring: ' · working… · ').
	theBars := (GtLWorkSessionTimeline of: aWorkSession) lanes
			flatCollect: [ :each | each bars select: [ :aBar | aBar kind = GtLTimelineBarKind turn ] ].
	self
		assert: (theBars collect: [ :each | each end ]) asArray
		equals: {aTurn lastTime.
				nil}.
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples - last answer' }
GtLWorkSessionViewsExamples >> promptTheTranscriptNeverShowedHasNoAnswerOnceTheAgentStopped [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.2 a prompt the transcript never showed, when the agent no longer works, stays in the Chat as the latest turn with no answer, and now says it with that prompt, not the answer of the turn before'>
	| aWorkSession aMonitor aStart |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aMonitor := aWorkSession workbench monitor.
	aStart := aWorkSession agent currentRun startedAt + 2 seconds.
	self
		startHookedTranscriptOf: aWorkSession
		with: (Array
				streamContents: [ :aStream | 
					aStream nextPut: (self records user: 'First' at: aStart).
					aStream
						nextPutAll: (self records
								assistant: 'm1'
								content: {self records text: 'FIRST DONE'}
								context: 1000
								output: 10
								at: aStart + 1 second) ]).
	aWorkSession system clock advance: 4 seconds.
	GtLWorkbenchExamples new
		writeHookRecord: 'stop'
		of: aWorkSession
		data: {'last_assistant_message' -> 'FIRST DONE'} asDictionary.
	aMonitor tick.
	aWorkSession system clock advance: 5 seconds.
	GtLWorkbenchExamples new
		writeHookRecord: 'userpromptsubmit'
		of: aWorkSession
		data: {'prompt' -> 'Second'} asDictionary.
	aMonitor tick.
	aWorkSession system clock advance: 5 seconds.
	GtLWorkbenchExamples new
		writeHookRecord: 'sessionend'
		of: aWorkSession
		data: {'reason' -> 'other'} asDictionary.
	aMonitor tick.
	self assert: aWorkSession status agentState equals: #ended.
	self
		assert: (aWorkSession sessionChat shownTurns collect: [ :each | each promptText ])
				asArray
		equals: #('First' 'Second').
	self
		assert: (aWorkSession sessionChat stateOf: aWorkSession sessionChat shownTurns last)
				text
		equals: 'no answer: the agent stopped'.
	self
		assert: (GtLWorkSessionSummary of: aWorkSession) now
		equals: 'no answer: the agent stopped (prompt: Second)'.
	GtLWorkSessionChatExamples new assertTheChatsOfTheWorkSessionAgree: aWorkSession.
	^ aWorkSession
]

{ #category : 'examples - chat' }
GtLWorkSessionViewsExamples >> promptWithAnUnknownTextIsNotTheTurnBeforeTheFirstPrompt [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.2 a turn whose prompt the run knows only by its time is a prompt whose text is not known, not the turn before the first prompt: the Chat shows it as a prompt'>
	| aWorkSession aTurn aChatElement |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	self startHookedTranscriptOf: aWorkSession with: #().
	aWorkSession system clock advance: 5 seconds.
	GtLWorkbenchExamples new
		writeHookRecord: 'userpromptsubmit'
		of: aWorkSession
		data: Dictionary new.
	aWorkSession workbench monitor tick.
	aTurn := aWorkSession sessionChat shownTurns last.
	self assert: aTurn promptText isEmpty.
	self assert: aTurn isBeforeFirstPrompt not.
	self assert: aTurn shownPromptText equals: ''.
	aChatElement := GtLCondensedChatElement new chat: aWorkSession sessionChat.
	self
		assert: (aChatElement messages collect: [ :each | each value ]) asArray
		equals: #(#user #agent).
	GtLWorkSessionChatExamples new assertTheChatsOfTheWorkSessionAgree: aWorkSession.
	^ aWorkSession
]

{ #category : 'fixtures' }
GtLWorkSessionViewsExamples >> records [
	^ GtLClaudeTranscriptRecords new
]

{ #category : 'examples - last answer' }
GtLWorkSessionViewsExamples >> reloadedWorkbenchImageReadingALongTranscriptSaysTheRunsAnswer [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.14 while a workbench image that read a work session back reads its long transcript up to its end, the last shownAnswerText and now are the run''s answer, and the Chat says how far it read the transcript'>
	| aWorkSession aSecondWorkbench aReloaded aConversation |
	aWorkSession := self workSessionWithThreeHundredTurns.
	GtLWorkbenchExamples new
		writeHookRecord: 'stop'
		of: aWorkSession
		data: {'last_assistant_message' -> 'Answer **300**'} asDictionary.
	aWorkSession workbench monitor tick.
	aSecondWorkbench := GtLWorkbenchExamples new
			secondWorkbenchImageOn: aWorkSession workbench.
	aSecondWorkbench catalog scan.
	aReloaded := aSecondWorkbench workSessions
			detect: [ :each | each name = aWorkSession name ].
	aConversation := aReloaded agent currentConversation.
	aConversation readTranscriptWith: aReloaded spec agentKind maxChunks: 0.
	aConversation transcriptReader chunkSize: 20000.
	aSecondWorkbench monitor readTranscripts.
	self assert: aConversation transcript isCatchingUp.
	self assert: aReloaded sessionChat turns size < 300.
	self assert: aReloaded lastAnswer text equals: 'Answer **300**'.
	self assert: aReloaded nowText equals: 'answered: Answer **300**'.
	self
		assert: (aReloaded sessionChat run noticeIn: aReloaded sessionChat)
		equals: 'reading the transcript (' , aConversation transcript readAmountText , ')'.
	^ aReloaded
]

{ #category : 'support' }
GtLWorkSessionViewsExamples >> scripterOn: aWorkSession tab: aLabel [
	"The work session as GT hosts it, its tool in a pager wide enough to show every tab of its views, with the tab aLabel open."

	| aScripter |
	aScripter := BlScripter new
			extent: 4400 @ 1400;
			model: aWorkSession;
			element: (GtPager createWrappedOn: aWorkSession gtDefaultInspectorTool);
			yourself.
	aScripter pulseUntilReady.
	GtLWorkbenchScripterExamples new openTab: aLabel ofTheLastPageIn: aScripter.
	^ aScripter
]

{ #category : 'examples - last answer' }
GtLWorkSessionViewsExamples >> secondAnswerWithTheSameTextIsTheLastAnswer [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.2 two prompts answered with the same text: while the transcript does not show the second turn yet, the last shownAnswerText is the second Stop hook''s, with its time, not the first turn'>
	| aWorkSession aMonitor aFirstTurn anAnswer |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aMonitor := aWorkSession workbench monitor.
	GtLWorkbenchScriptingExamples new
		transcriptOf: aWorkSession
		prompt: 'First, end with DONE'
		answer: 'DONE'
		at: aWorkSession agent currentRun startedAt + 1 second.
	aWorkSession system clock advance: 5 seconds.
	GtLWorkbenchExamples new
		writeHookRecord: 'stop'
		of: aWorkSession
		data: {'last_assistant_message' -> 'DONE'} asDictionary.
	aMonitor tick.
	aFirstTurn := aWorkSession sessionChat turns last.
	self assert: aWorkSession lastAnswer turn == aFirstTurn.
	aWorkSession system clock advance: 5 seconds.
	GtLWorkbenchExamples new
		writeHookRecord: 'userpromptsubmit'
		of: aWorkSession
		data: {'prompt' -> 'Second, end with DONE'} asDictionary.
	aMonitor tick.
	aWorkSession system clock advance: 10 seconds.
	GtLWorkbenchExamples new
		writeHookRecord: 'stop'
		of: aWorkSession
		data: {'last_assistant_message' -> 'DONE'} asDictionary.
	aMonitor tick.
	anAnswer := aWorkSession lastAnswer.
	self assert: anAnswer text equals: 'DONE'.
	self assert: anAnswer turn isNil.
	self
		assert: anAnswer time
		equals: aWorkSession agent currentRun answerEvent time.
	self assert: anAnswer time > aFirstTurn lastTime.
	^ anAnswer
]

{ #category : 'support' }
GtLWorkSessionViewsExamples >> startHookedTranscriptOf: aWorkSession with: theLines [
	"Claude Code with hooks: the transcript with theLines and the SessionStart record that names it."

	| aTranscript |
	aTranscript := self write: theLines intoTranscriptOf: aWorkSession.
	GtLWorkbenchExamples new
		writeHookRecord: 'sessionstart'
		of: aWorkSession
		data: (Dictionary new
				at: 'session_id' put: aWorkSession agent currentConversation conversationId;
				at: 'transcript_path' put: aTranscript fullName;
				yourself).
	^ aTranscript
]

{ #category : 'examples - last answer' }
GtLWorkSessionViewsExamples >> stopHookInTheSecondOfTheLastRecordEndsTheTurn [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.2 a Stop hook in the same second as the transcript''s last record ends the turn: hook event times have whole seconds, so the last shownAnswerText is the hook''s, and the summary''s lastAnswer and now say it'>
	| aWorkSession aSummary |
	aWorkSession := self
			workSessionInTheMiddleOfATurnFor: 5 seconds + 300 milliSeconds.
	aWorkSession system clock advance: 5 seconds + 600 milliSeconds.
	self assert: aWorkSession lastAnswer isNil.
	GtLWorkbenchExamples new
		writeHookRecord: 'stop'
		of: aWorkSession
		data: {'last_assistant_message' -> 'FINAL: DONE'} asDictionary.
	aWorkSession workbench monitor tick.
	self
		assert: aWorkSession agent currentRun answerEvent time asUnixTime
		equals: aWorkSession sessionChat turns last lastTime asUnixTime.
	self assert: aWorkSession status agentState equals: #waitingForYou.
	self
		assert: (aWorkSession agent currentConversation
				hasEnded: aWorkSession sessionChat turns last).
	aSummary := GtLWorkSessionSummary of: aWorkSession.
	self assert: aSummary lastAnswer equals: 'FINAL: DONE'.
	self assert: aSummary now equals: 'answered: FINAL: DONE'.
	GtLWorkSessionChatExamples new assertTheChatsOfTheWorkSessionAgree: aWorkSession.
	^ aWorkSession
]

{ #category : 'support' }
GtLWorkSessionViewsExamples >> tabLabelsOfTheLastPageIn: aScripter [
	^ GtLWorkbenchScripterExamples new tabLabelsOfTheLastPageIn: aScripter
]

{ #category : 'examples' }
GtLWorkSessionViewsExamples >> theDescriptorViewShowsWhatAWriteOfSessionJsonChanged [
	"An open Descriptor tab of a work session shows session.json as the latest write left it: a rename writes the title, and the tab shows it without being opened again."

	<gtExample>
	<return: #GtLWorkSession>
	| aWorkSession aScripter theTexts |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aScripter := BlScripter new
			element: ((aWorkSession gtDescriptorFor: GtPhlowEmptyView new)
					asElementDo: [ :each | each ]);
			yourself.
	aScripter pulseUntilReady.
	theTexts := [ (aScripter element query // BrEditor) all
			collect: [ :each | each text asString ] ].
	self
		assert: (theTexts value anySatisfy: [ :each | each includesSubstring: '"title"' ]).
	self
		assert: (theTexts value anySatisfy: [ :each | each includesSubstring: 'Parser fix' ])
				not.
	self
		assert: ((aWorkSession rename: 'Parser fix') waitWithin: 10 seconds) isDone.
	aScripter pulseUntilReady.
	self
		assert: (theTexts value anySatisfy: [ :each | each includesSubstring: 'Parser fix' ]).
	^ aWorkSession
]

{ #category : 'examples - timeline' }
GtLWorkSessionViewsExamples >> timelineBarLabelsAreComputedWhenShown [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.20 the labels of the bars are computed only when they are shown'>
	| aCount aTimeline aLane aSpan aScripter aShownTimeline theLazyBars |
	aCount := 0.
	aTimeline := GtLWorkSessionTimeline of: self workSessionWithThreeTurns.
	aLane := GtLTimelineLane
			label: 'tool calls'
			depth: 1
			object: nil.
	aLane
		addBar: (GtLTimelineBar
				labelComputedBy: [ aCount := aCount + 1.
					'Read a.st' ]
				start: aTimeline start + 10 seconds
				end: aTimeline start + 11 seconds
				object: 'a.st'
				kind: GtLTimelineBarKind tool).
	aSpan := (aTimeline spansOf: aLane width: 520) first.
	GtLTimelineTrackElement new spans: {aSpan}.
	self assert: aCount equals: 0.
	self
		assert: (GtLTimelineBar tooltipTextOf: aSpan bars)
		equals: 'Read a.st · 1 s'.
	GtLTimelineBar tooltipTextOf: aSpan bars.
	self assert: aCount equals: 1.
	self assert: aSpan bars first isLabelComputed.
	aScripter := self scripterOn: self workSessionWithThreeTurns tab: 'Timeline'.
	aShownTimeline := (aScripter element query // GtLTimelineElement) anyOne
			instVarNamed: #timeline.
	theLazyBars := aShownTimeline lanes
			flatCollect: [ :each | each bars select: [ :aBar | #(#turn #tool #failedTool) includes: aBar kind key ] ].
	self assert: theLazyBars size equals: 8.
	self assert: (theLazyBars noneSatisfy: [ :each | each isLabelComputed ]).
	^ aScripter
]

{ #category : 'examples - timeline' }
GtLWorkSessionViewsExamples >> timelineBeforeAnyRunSaysNothingHappenedYet [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.5 agent-workbench/rule-25 the Timeline tab has an empty state before the agent ran'>
	| aTimeline |
	aTimeline := GtLWorkSessionTimeline
			of: GtLWorkbenchExamples new memoryWorkbench newRequest preview workSession.
	self assert: aTimeline isEmpty.
	self assert: aTimeline spanText equals: 'nothing happened yet'.
	^ aTimeline
]

{ #category : 'examples - big sessions' }
GtLWorkSessionViewsExamples >> timelineDenseLaneIsDrawnWithoutGaps [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.20 a dense stretch of bars, each at least three pixels wide, is drawn without a gap the bars do not leave'>
	| aTimeline aLane theSpans |
	aTimeline := GtLWorkSessionTimeline of: self workSessionWithThreeHundredTurns.
	aLane := aTimeline lanes at: 3.
	theSpans := aTimeline spansOf: aLane width: 520.
	self
		assert: (aLane bars
				allSatisfy: [ :each | 
					| aLeft aRight |
					aLeft := (aTimeline fractionOf: each start) * 520.
					aRight := (aTimeline fractionOf: (each endIn: aTimeline)) * 520
							max: aLeft + GtLTimelineSpan minimumWidth.
					theSpans
						anySatisfy: [ :aSpan | aSpan left <= aLeft and: [ aRight <= aSpan right ] ] ]).
	self assert: theSpans size equals: 1.
	^ theSpans first
]

{ #category : 'examples - big sessions' }
GtLWorkSessionViewsExamples >> timelineDenseLaneTellsTheTurnUnderThePointer [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.20 the tooltip and the click are those of the bars whose time lies in the pointer''s pixel column: across a dense stretch of turns drawn as one bar, the pointer means the turns there, in their order'>
	| aScripter aTrack aSpan theAnswers theIndexes aColumn |
	aScripter := self
			scripterOn: self workSessionWithThreeHundredTurns
			tab: 'Timeline'.
	aTrack := ((aScripter element query // GtLTimelineLaneElement) all at: 3) track.
	self assert: aTrack spans size equals: 1.
	aSpan := aTrack spans first.
	theAnswers := (aSpan left floor to: aSpan right ceiling - 1)
			collect: [ :each | aTrack barsAt: each @ 9 ].
	self assert: (theAnswers allSatisfy: [ :each | each size between: 1 and: 2 ]).
	theIndexes := theAnswers
			flatCollect: [ :each | each collect: [ :aBar | aSpan bars indexOf: aBar ] ].
	self
		assert: ((1 to: theIndexes size - 1)
				allSatisfy: [ :each | (theIndexes at: each + 1) - (theIndexes at: each) between: 0 and: 1 ]).
	self assert: theIndexes asSet size equals: 300.
	aColumn := (aSpan left floor to: aSpan right ceiling - 1)
			detect: [ :each | (aTrack barsAt: each @ 9) = {aSpan bars at: 150} ].
	self
		assert: (GtLTimelineBar tooltipTextOf: (aTrack barsAt: aColumn @ 9))
		equals: (aSpan bars at: 150) printString.
	self assert: ((aSpan bars at: 150) printString beginsWith: 'Turn 150: ').
	self
		click: aScripter
		at: (aColumn + 0.5) @ (aTrack height / 2)
		of: aTrack.
	self
		assert: (GtLImageToolCallExamples new objectOfTheLastPageIn: aScripter)
				== (aSpan bars at: 150) object.
	^ aScripter
]

{ #category : 'examples - timeline' }
GtLWorkSessionViewsExamples >> timelineEndsTheTurnBarWhenTheTurnEnds [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.5 agent-workbench/request-4.2 the Timeline follows the end of the turn the agent works on: a Stop hook that adds no transcript record still ends the turn''s bar, which ran on to now while the agent worked'>
	| aWorkSession anElement aTurnBar |
	aWorkSession := GtLWorkbenchExamples new workSessionWithConversation.
	anElement := GtLTimelineElement new workSession: aWorkSession.
	aTurnBar := [ (anElement timeline lanes
			flatCollect: [ :each | 
				each bars
					select: [ :aBar | aBar object == aWorkSession sessionChat shownTurns last ] ])
			first ].
	self assert: aWorkSession workingTurn notNil.
	self assert: aTurnBar value end isNil.
	GtLWorkbenchExamples new
		writeHookRecord: 'stop'
		of: aWorkSession
		data: Dictionary new.
	aWorkSession workbench monitor tick.
	self assert: aWorkSession workingTurn isNil.
	anElement updateTimeline.
	self
		assert: aTurnBar value end
		equals: aWorkSession sessionChat shownTurns last lastTime.
	^ anElement
]

{ #category : 'examples - timeline' }
GtLWorkSessionViewsExamples >> timelineFailedToolCallStaysVisibleOverToolCalls [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.20 a failed tool call stays visible over the tool calls'>
	| aTimeline theSpans aTrack |
	aTimeline := GtLWorkSessionTimeline of: self workSessionWithThreeTurns.
	theSpans := aTimeline
			spansOf: (self
					lane: aTimeline
					toolCallsAt: #(10 10.3 10.6)
					failedAt: #(10.3))
			width: 520.
	self
		assert: (theSpans collect: [ :each | each kind key ]) asArray
		equals: #(#tool #failedTool).
	self assert: theSpans first bars size equals: 3.
	aTrack := GtLTimelineTrackElement new spans: theSpans.
	self assert: (aTrack spanAt: (aTrack centerOf: theSpans last)) == theSpans last.
	self
		assert: (aTrack barsAt: (aTrack centerOf: theSpans last))
		equals: theSpans last bars asArray.
	^ aTrack
]

{ #category : 'examples - big sessions' }
GtLWorkSessionViewsExamples >> timelineOfALongSessionDrawsEachLaneInOneElement [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.20 each lane of a long session''s Timeline draws its bars in one element, with at most one span per three pixels'>
	| aScripter theLanes |
	aScripter := self
			scripterOn: self workSessionWithThreeHundredTurns
			tab: 'Timeline'.
	theLanes := (aScripter element query // GtLTimelineLaneElement) all.
	self assert: theLanes size equals: 3.
	self assert: (theLanes allSatisfy: [ :each | each track children isEmpty ]).
	self
		assert: (theLanes
				allSatisfy: [ :each | 
					each track spans size
						<= (GtLTimelineLaneElement trackWidth / GtLTimelineSpan minimumWidth) ]).
	self assert: (theLanes at: 3) lane bars size equals: 300.
	self assert: (theLanes at: 3) track spans size < 300.
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples - big sessions' }
GtLWorkSessionViewsExamples >> timelineOfManyTurnsHasOneLanePerConversation [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.5 a long session stays readable: its turns are bars on one lane of their conversation, its tool calls, when it has some, on another, and the axis has time ticks at a round step'>
	| aTimeline theTicks |
	aTimeline := GtLWorkSessionTimeline of: self workSessionWithThreeHundredTurns.
	self
		assert: (aTimeline lanes collect: [ :each | each depth ]) asArray
		equals: #(0 1 1).
	self assert: (aTimeline lanes at: 3) label equals: '300 turns'.
	self assert: (aTimeline lanes at: 3) bars size equals: 300.
	self assert: (aTimeline countOf: GtLTimelineBarKind turn) equals: 300.
	theTicks := aTimeline ticks.
	self assert: (theTicks size between: 2 and: 6).
	self assert: aTimeline tickStep equals: 15 minutes.
	self
		assert: (theTicks collect: [ :each | each key ]) asArray
		equals: (theTicks collect: [ :each | each key ]) asSortedCollection asArray.
	self
		assert: (aTimeline spanText includesSubstring: '1 conversation, 1 run, 300 turns').
	^ aTimeline
]

{ #category : 'examples - timeline' }
GtLWorkSessionViewsExamples >> timelineOfThreeTurns [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.5 the timeline has a row per conversation and run, one row with the conversation''s turns and one with its tool calls, and a row per subagent; the running turn is open-ended'>
	| aTimeline aToolsLane |
	aTimeline := GtLWorkSessionTimeline of: self workSessionWithThreeTurns.
	self
		assert: (aTimeline lanes collect: [ :each | each depth ]) asArray
		equals: #(0 1 1 1 2).
	self
		assert: ((aTimeline lanes at: 3) bars collect: [ :each | each kind key ]) asArray
		equals: #(#turn #turn #turn).
	aToolsLane := aTimeline lanes at: 4.
	self
		assert: (aToolsLane bars collect: [ :each | each kind key ]) asArray
		equals: #(#tool #tool #tool #failedTool #tool).
	self assert: aToolsLane label equals: '5 tool calls'.
	self
		assert: aToolsLane object asArray
		equals: (aToolsLane bars collect: [ :each | each object ]) asArray.
	self assert: (aTimeline lanes at: 5) bars first kind key equals: #subagent.
	self assert: (aTimeline lanes at: 3) bars last end isNil.
	self assert: (aTimeline countOf: GtLTimelineBarKind conversation) equals: 1.
	self assert: (aTimeline countOf: GtLTimelineBarKind turn) equals: 3.
	self assert: (aTimeline fractionOf: aTimeline start) equals: 0.0.
	^ aTimeline
]

{ #category : 'examples - timeline' }
GtLWorkSessionViewsExamples >> timelinePointerMeansTheToolCallUnderAFailedCallsWidenedPart [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.20 the pointer means the bars whose time lies in its pixel column, of the topmost kind there: a tool call under the widened part of a failed call is the tool call'>
	| aTimeline theSpans aTrack aColumn |
	aTimeline := GtLWorkSessionTimeline of: self workSessionWithThreeTurns.
	theSpans := aTimeline
			spansOf: (self
					lane: aTimeline
					toolCallsAt: #(20.8)
					failedAt: #(20))
			width: 520.
	aTrack := GtLTimelineTrackElement new spans: theSpans.
	aColumn := theSpans first left floor.
	self assert: (aTrack spanAt: aColumn @ 9) == theSpans last.
	self assert: theSpans last kind key equals: #failedTool.
	self assert: (aTrack barsAt: aColumn @ 9) equals: theSpans first bars asArray.
	self
		assert: (aTrack barsAt: theSpans last left floor @ 9)
		equals: theSpans last bars asArray.
	^ aTrack
]

{ #category : 'examples - timeline' }
GtLWorkSessionViewsExamples >> timelineSpanIsAtLeastThreePixelsWide [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.20 a bar is at least three pixels wide'>
	| aTimeline aSpan |
	aTimeline := GtLWorkSessionTimeline of: self workSessionWithThreeTurns.
	aSpan := (aTimeline
			spansOf: (self
					lane: aTimeline
					toolCallsAt: #(10)
					failedAt: #())
			width: 520) first.
	self
		assert: (aTimeline fractionOf: aSpan bars first end) * 520 - aSpan left < 1.
	self assert: (aSpan right - aSpan left closeTo: GtLTimelineSpan minimumWidth).
	^ aSpan
]

{ #category : 'examples - timeline' }
GtLWorkSessionViewsExamples >> timelineSpanOfOneBarLiesWhereItsTimeLies [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.20 a bar of one item keeps its place, its tooltip and the object its click opens'>
	| aTimeline aBar theSpans aTrack theBars |
	aTimeline := GtLWorkSessionTimeline of: self workSessionWithThreeTurns.
	aBar := (aTimeline lanes at: 5) bars first.
	theSpans := aTimeline spansOf: (aTimeline lanes at: 5) width: 520.
	self assert: theSpans size equals: 1.
	self assert: theSpans first bars asArray equals: {aBar}.
	self
		assert: theSpans first left
		equals: (aTimeline fractionOf: aBar start) * 520.
	self
		assert: theSpans first right
		equals: (aTimeline fractionOf: aBar end) * 520.
	aTrack := GtLTimelineTrackElement new spans: theSpans.
	theBars := aTrack barsAt: (aTrack centerOf: theSpans first).
	self assert: theBars equals: {aBar}.
	self assert: (GtLTimelineBar tooltipTextOf: theBars) equals: aBar printString.
	self assert: (GtLTimelineBar objectOf: theBars) == aBar object.
	^ aTrack
]

{ #category : 'examples - timeline' }
GtLWorkSessionViewsExamples >> timelineToolCallsOnTheSamePixelsAreOneSpan [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.20 tool calls in the same pixel column are answered together, wherever the pointer lies in that column: the tooltip counts them, gives their time and lists the first few, and a click opens the list of their objects'>
	| aTimeline aLane theSpans aSpan aTrack aColumn theLines |
	aTimeline := GtLWorkSessionTimeline of: self workSessionWithThreeTurns.
	aLane := self
			lane: aTimeline
			toolCallsAt: #(10 10.01 10.02 10.03 10.04 10.05 10.06 60)
			failedAt: #().
	theSpans := aTimeline spansOf: aLane width: 520.
	self
		assert: (theSpans collect: [ :each | each bars size ]) asArray
		equals: #(7 1).
	aSpan := theSpans first.
	aTrack := GtLTimelineTrackElement new spans: theSpans.
	aColumn := aSpan left floor.
	self assert: (aTrack barsAt: aColumn @ 9) equals: aSpan bars asArray.
	self assert: (aTrack barsAt: (aColumn + 0.5) @ 9) equals: aSpan bars asArray.
	self
		assert: (GtLTimelineBar objectOf: (aTrack barsAt: aColumn @ 9))
		equals: ((aLane bars first: 7) collect: [ :each | each object ]) asArray.
	theLines := (GtLTimelineBar tooltipTextOf: (aTrack barsAt: aColumn @ 9)) lines.
	self assert: (theLines first beginsWith: '7 tool calls · ').
	self
		assert: (theLines copyFrom: 2 to: 6)
		equals: ((aLane bars first: 5) collect: [ :each | each printString ]) asArray.
	self assert: theLines last equals: 'and 2 more'.
	self
		assert: (GtLTimelineBar objectOf: (aTrack barsAt: (aTrack centerOf: theSpans last)))
		equals: 'call at 60 s'.
	^ aTrack
]

{ #category : 'examples - timeline' }
GtLWorkSessionViewsExamples >> timelineTooltipFollowsALaneBuiltAgainUnderThePointer [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.20 when the lanes are built again under a shown tooltip, it stays for the same things under the pointer, shows other bars at once, and hides after GT''s hide delay when nothing lies there'>
	| aWorkSession aScripter aTrack theLines aTimeline aStart aLane |
	aWorkSession := self workSessionWithThreeTurns.
	aScripter := self scripterOn: aWorkSession tab: 'Timeline'.
	aTrack := ((aScripter element query // GtLTimelineLaneElement) all at: 4) track.
	self
		point: aScripter
		at: (aTrack centerOf: aTrack spans first)
		of: aTrack.
	aScripter pulseUntilReady.
	theLines := (self timelineTooltipLinesIn: aScripter) asArray.
	self assert: theLines notEmpty.
	aTimeline := GtLWorkSessionTimeline of: aWorkSession.
	aTrack spans: (aTimeline spansOf: (aTimeline lanes at: 4) width: 520).
	self assert: aTrack pendingTooltipDelay isNil.
	aScripter pulseUntilReady.
	self assert: (self timelineTooltipLinesIn: aScripter) asArray equals: theLines.
	aStart := aTrack spans first bars first start.
	aLane := self
			lane: aTimeline
			kind: GtLTimelineBarKind tool
			at: {(aStart - aTimeline start) asMilliSeconds / 1000}.
	aTrack spans: (aTimeline spansOf: aLane width: 520).
	self assert: aTrack pendingTooltipDelay equals: 0 seconds.
	aScripter pulseUntilReady.
	self
		assert: (self timelineTooltipLinesIn: aScripter) asArray
		equals: {aLane bars first printString}.
	aTrack spans: #().
	self
		assert: aTrack pendingTooltipDelay
		equals: BrPopoverMouseHoverEventHandler defaultHideDelay.
	aScripter pulseUntilReady.
	self assert: (self timelineTooltipLinesIn: aScripter) isEmpty.
	^ aScripter
]

{ #category : 'examples - timeline' }
GtLWorkSessionViewsExamples >> timelineTooltipFollowsThePointerFromSpanToSpan [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.20 the tooltip shows after GT''s tooltip delay, follows the pointer from one bar of a lane to the next at once, and hides after GT''s hide delay when the pointer leaves the bars'>
	| aScripter aTrack theSpans |
	aScripter := self scripterOn: self workSessionWithThreeTurns tab: 'Timeline'.
	aTrack := ((aScripter element query // GtLTimelineLaneElement) all at: 4) track.
	theSpans := aTrack spans.
	self
		point: aScripter
		at: (aTrack centerOf: theSpans first)
		of: aTrack.
	self
		assert: aTrack pendingTooltipDelay
		equals: BrPopoverMouseHoverEventHandler defaultShowDelay.
	aScripter pulseUntilReady.
	self
		assert: (self timelineTooltipLinesIn: aScripter) asArray
		equals: theSpans first bars first printString lines asArray.
	self
		point: aScripter
		at: (aTrack centerOf: (theSpans at: 2))
		of: aTrack.
	self
		assert: (aTrack pendingTooltipDelay ifNil: [ 0 seconds ])
		equals: 0 seconds.
	aScripter pulseUntilReady.
	self
		assert: (self timelineTooltipLinesIn: aScripter) asArray
		equals: (theSpans at: 2) bars first printString lines asArray.
	self
		point: aScripter
		at: 100 @ (aTrack height / 2)
		of: aTrack.
	self
		assert: aTrack pendingTooltipDelay
		equals: BrPopoverMouseHoverEventHandler defaultHideDelay.
	self assert: (self timelineTooltipLinesIn: aScripter) notEmpty.
	aScripter pulseUntilReady.
	self assert: (self timelineTooltipLinesIn: aScripter) isEmpty.
	^ aScripter
]

{ #category : 'support' }
GtLWorkSessionViewsExamples >> timelineTooltipLinesIn: aScripter [
	^ (aScripter space root query // #timelineTooltip // BrLabel) all
		collect: [ :each | each text asString ]
]

{ #category : 'examples - timeline' }
GtLWorkSessionViewsExamples >> timelineTwoTurnsStartingInOneColumnAreAnsweredTogether [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.20 two bars whose time lies in the same pixel column are answered together'>
	| aTimeline aLane aTrack theBars |
	aTimeline := GtLWorkSessionTimeline of: self workSessionWithThreeTurns.
	aLane := self
			lane: aTimeline
			kind: GtLTimelineBarKind turn
			at: #(10 10.2).
	aTrack := GtLTimelineTrackElement new
			spans: (aTimeline spansOf: aLane width: 520).
	self assert: aTrack spans size equals: 1.
	theBars := aTrack barsAt: aTrack spans first left floor @ 9.
	self assert: theBars equals: aLane bars asArray.
	self
		assert: ((GtLTimelineBar tooltipTextOf: theBars) lines first beginsWith: '2 turns · ').
	^ aTrack
]

{ #category : 'examples - timeline' }
GtLWorkSessionViewsExamples >> timelineViewDrawsBarsOnOneAxisThatOpenTheirObjects [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.5 the Timeline view draws each bar where its time lies on one axis, wider for longer work, and a click on a bar opens its object'>
	| aWorkSession aScripter theLanes aToolSpan aSubagentSpan |
	aWorkSession := self workSessionWithThreeTurns.
	aScripter := self scripterOn: aWorkSession tab: 'Timeline'.
	theLanes := (aScripter element query // GtLTimelineLaneElement) all.
	self assert: theLanes size equals: 5.
	aToolSpan := (theLanes at: 4) track spans first.
	aSubagentSpan := (theLanes at: 5) track spans first.
	self assert: (theLanes at: 3) track spans first left < aSubagentSpan left.
	self
		assert: aSubagentSpan right - aSubagentSpan left > (aToolSpan right - aToolSpan left).
	self assert: (aScripter element query // #timelineTick) all notEmpty.
	self
		click: aScripter
		on: aSubagentSpan
		of: (theLanes at: 5) track.
	self assert: ((self tabLabelsOfTheLastPageIn: aScripter) includes: 'Result').
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples - cards' }
GtLWorkSessionViewsExamples >> tokensCardSaysWhatItCounts [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.5 the Output tokens card counts the output tokens and says that its second number is all the tokens of the main conversation, input and output; before any token it says so'>
	| aWorkSession aCard anEmpty |
	aWorkSession := self workSessionWithThreeTurns.
	aCard := GtLWorkSessionCard tokensCardFor: aWorkSession.
	self assert: aCard figure equals: '690'.
	self
		assert: aCard detail
		equals: '144.9k tokens of the main conversation (input and output), 1 model'.
	anEmpty := GtLWorkSessionCard
			tokensCardFor: GtLWorkbenchExamples new createdWorkSession.
	self assert: anEmpty detail equals: 'no tokens yet'.
	^ aCard
]

{ #category : 'support' }
GtLWorkSessionViewsExamples >> toolCallRowsOf: aWorkSession at: aWidth [
	"The tool call lines of the Chat of aWorkSession in a pane aWidth wide, with the work of each turn open."

	| aScripter |
	aScripter := BlScripter new
			extent: aWidth @ 1000;
			element: (GtLWorkSessionChatElement new workSession: aWorkSession);
			yourself.
	aScripter pulseUntilReady.
	(aScripter element query // #'session-chat-work-summary') all
		do: [ :each | BlSpace simulateClickOn: each ].
	aScripter pulseUntilReady.
	aScripter pulseUntilReady.
	^ (aScripter element query // #'session-chat-tool-call') all
		select: [ :each | (each query // #'session-chat-step-input') all notEmpty ]
]

{ #category : 'support - chat' }
GtLWorkSessionViewsExamples >> turnElementsIn: anElement [
	"The turns the full chat in anElement shows now, in their order."

	^ ((anElement query // GtLSessionChatTurnElement) all
		select: [ :each | each turn notNil ])
		asSortedCollection: [ :a :b | a turn index <= b turn index ]
]

{ #category : 'examples - chat' }
GtLWorkSessionViewsExamples >> turnTextsAreMarkdown [
	"The Answer view of a turn shows what the agent answered as Markdown, styled as the Chat styles the answer; the texts it wrote before its answer are steps of the turn's Work."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.2 the Answer view of a turn shows what the agent answered as Markdown, styled as the Chat styles the answer, and its earlier texts are steps of its Work'>
	<return: #BlText>
	| aTurn anElement aText anIndex aChatText |
	aTurn := self workSessionWithThreeTurns sessionChat turns second.
	anElement := (aTurn gtAnswerFor: GtPhlowEmptyView new)
			asElementDo: [ :each | each ].
	(BlScripter new element: anElement) pulseUntilReady.
	aText := (anElement query // BrEditor) anyOne text.
	self assert: aText asString equals: aTurn answerText.
	anIndex := aText asString indexOfSubCollection: 'missing.txt'.
	self assert: (aText attributesAt: anIndex) notEmpty.
	aChatText := GtLSessionChatElement styledTextOf: aTurn answerText.
	self
		assert: (((aText attributesAt: anIndex) collect: [ :each | each class ]) asSet
				includesAll: ((aChatText
						attributesAt: (aChatText asString indexOfSubCollection: 'missing.txt'))
						collect: [ :each | each class ])).
	self
		assert: ((aTurn work select: [ :each | each isKindOf: GtLSessionAnswer ])
				collect: [ :each | aTurn answers includes: each ]) asArray
		equals: #(false).
	^ aText
]

{ #category : 'examples - chat' }
GtLWorkSessionViewsExamples >> turnTheAgentStoppedInHasNoAnswer [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.2 a turn the agent ended its session in, without ending the turn, has no answer: its interim text is not the last shownAnswerText, and the Chat, the condensed Chat and the Timeline say why'>
	| aWorkSession aTurn aScripter aChat theBars |
	aWorkSession := self workSessionInTheMiddleOfATurnFor: 4 seconds.
	aTurn := aWorkSession sessionChat turns last.
	aWorkSession system clock advance: 10 seconds.
	GtLWorkbenchExamples new
		writeHookRecord: 'sessionend'
		of: aWorkSession
		data: {'reason' -> 'other'} asDictionary.
	aWorkSession workbench monitor tick.
	self assert: aWorkSession status agentState equals: #ended.
	self assert: aWorkSession lastAnswer isNil.
	self assert: (GtLWorkSessionSummary of: aWorkSession) lastAnswer isNil.
	self assert: (aWorkSession nowText beginsWith: 'answered') not.
	aScripter := self scripterOn: aWorkSession tab: 'Chat'.
	aChat := (aScripter element query // GtLWorkSessionChatElement) anyOne.
	self
		assert: (self answerTextOf: (self turnElementsIn: aChat) last)
		equals: 'no answer: the agent stopped'.
	aScripter
		clickStep: [ :s | 
			s
				label: 'Show the chat condensed';
				id: #'chat-condensed' ].
	aScripter pulseUntilReady.
	self
		assert: ((aChat query // GtLCondensedMessageElement) all last infoString
				endsWith: ' · no answer: the agent stopped').
	theBars := (GtLWorkSessionTimeline of: aWorkSession) lanes
			flatCollect: [ :each | each bars select: [ :aBar | aBar object == aTurn ] ].
	self assert: theBars first end equals: aTurn lastTime.
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples - views' }
GtLWorkSessionViewsExamples >> viewsComeInTheOrderTheDocumentationGives [
	"The views of a work session and of the workbench come in the order the documentation gives: each has a priority of its own, so the order does not depend on how GT orders views with the same priority."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.15 the words of the views, menus and composer are said once and plainly'>
	| aWorkSession aScripter theLabels aWorkbenchScripter theWorkbenchLabels |
	aWorkSession := GtLWorkbenchExamples new workSessionWithConversation.
	aScripter := BlScripter new
			extent: 3000 @ 600;
			element: (GtPager createWrappedOn: aWorkSession gtDefaultInspectorTool);
			yourself.
	aScripter pulseUntilReady.
	theLabels := (self tabLabelsOfTheLastPageIn: aScripter) asArray.
	self
		assert: (theLabels
				select: [ :each | 
					#('MCP servers' 'Agent settings' 'Environment' 'Claude settings' 'Chat run' 'Problems' 'Probe' 'Journal')
						includes: each ])
		equals: #('MCP servers' 'Agent settings' 'Environment' 'Claude settings' 'Chat run' 'Problems' 'Probe' 'Journal').
	aWorkbenchScripter := BlScripter new
			extent: 3000 @ 600;
			element: (GtPager createWrappedOn: aWorkSession workbench gtDefaultInspectorTool);
			yourself.
	aWorkbenchScripter pulseUntilReady.
	theWorkbenchLabels := (self tabLabelsOfTheLastPageIn: aWorkbenchScripter)
			asArray.
	self
		assert: (theWorkbenchLabels
				select: [ :each | #('Settings' 'Quit policy' 'Journal') includes: each ])
		equals: #('Settings' 'Quit policy' 'Journal').
	^ aScripter
]

{ #category : 'examples - last answer' }
GtLWorkSessionViewsExamples >> wholeTurnWithinOneSecondEndsByItsAnswer [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.6 a whole turn within one second, whose Stop record comes before its prompt''s in that second, ends once the transcript shows it: the Stop''s answer is the last text of the prompt''s turn and not of the turn before, so the end came after the prompt'>
	| aWorkSession aMonitor aStart aSecond |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aMonitor := aWorkSession workbench monitor.
	aStart := aWorkSession agent currentRun startedAt + 2 seconds.
	self
		startHookedTranscriptOf: aWorkSession
		with: (Array
				streamContents: [ :aStream | 
					aStream nextPut: (self records user: 'First' at: aStart).
					aStream
						nextPutAll: (self records
								assistant: 'm1'
								content: {self records text: 'FIRST DONE'}
								context: 1000
								output: 10
								at: aStart + 1 second) ]).
	aWorkSession system clock advance: 4 seconds.
	GtLWorkbenchExamples new
		writeHookRecord: 'stop'
		of: aWorkSession
		data: {'last_assistant_message' -> 'FIRST DONE'} asDictionary.
	aMonitor tick.
	aWorkSession system clock advance: 5 seconds.
	aSecond := DateAndTime fromUnixTime: aWorkSession now asUnixTime.
	aWorkSession system clock advance: 100 milliSeconds.
	GtLWorkbenchExamples new
		writeHookRecord: 'userpromptsubmit'
		of: aWorkSession
		data: {'prompt' -> 'Second'} asDictionary.
	self
		write: {self records user: 'Second' at: aSecond + 150 milliSeconds}
				, (self records
						assistant: 'm2'
						content: {self records text: 'SECOND DONE'}
						context: 1000
						output: 10
						at: aSecond + 600 milliSeconds)
		intoTranscriptOf: aWorkSession.
	aWorkSession system clock advance: 600 milliSeconds.
	GtLWorkbenchExamples new
		writeHookRecord: 'stop'
		of: aWorkSession
		data: {'last_assistant_message' -> 'SECOND DONE'} asDictionary.
	aMonitor tick.
	self
		assert: (aWorkSession agent currentRun events collect: [ :each | each kind ]) asArray
		equals: #(#started #turnEnded #prompted #turnEnded).
	self assert: aWorkSession status agentState equals: #waitingForYou.
	self
		assert: (aWorkSession agent currentConversation
				hasEnded: aWorkSession sessionChat shownTurns last).
	self
		assert: (GtLWorkSessionSummary of: aWorkSession) now
		equals: 'answered: SECOND DONE'.
	^ aWorkSession
]

{ #category : 'fixtures' }
GtLWorkSessionViewsExamples >> workSessionInTheMiddleOfATurnFor: aDuration [
	"A Claude Code work session whose transcript shows one prompt and an interim text with a finished Bash call, the call's result aDuration after the run started; the agent works."

	| aWorkSession aTime aTranscript |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aTime := aWorkSession agent currentRun startedAt + 2 seconds.
	aTranscript := self
			write: (Array
					streamContents: [ :aStream | 
						aStream nextPut: (self records user: 'Do the work and end with DONE' at: aTime).
						aStream
							nextPutAll: (self records
									assistant: 'm1'
									content: {self records text: 'Let me look first.'.
											self records
												tool: 'Bash'
												id: 't1'
												input: {'command' -> 'ls'} asOrderedDictionary}
									context: 1000
									output: 10
									at: aTime + 1 second).
						aStream
							nextPut: (self records
									result: 't1'
									content: 'a.txt'
									failed: false
									at: aWorkSession agent currentRun startedAt + aDuration) ])
			intoTranscriptOf: aWorkSession.
	GtLWorkbenchExamples new
		writeHookRecord: 'sessionstart'
		of: aWorkSession
		data: (Dictionary new
				at: 'session_id' put: aWorkSession agent currentConversation conversationId;
				at: 'transcript_path' put: aTranscript fullName;
				yourself).
	aWorkSession workbench monitor tick.
	self assert: aWorkSession status agentState equals: #working.
	^ aWorkSession
]

{ #category : 'examples - tabs' }
GtLWorkSessionViewsExamples >> workSessionTabsFitAPaneInTheirOrder [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.4 agent-workbench/request-4.5 agent-workbench/request-4.2 the work session tool opens in a pane of about 760 px (half of a 1600 px window, as GT gives it) with its views in the order of use, the most asked first and visible: Chat (with its Condensed toggle), Last answer, At a glance, Overview and Timeline, then Work; the diagnostic views (Facts, Journal, Operations, Processes, Descriptor) come after the settings views, and Gates is part of Actions; no tab is titled just View; Chat is the first tab of the work session'>
	| aWorkSession aScripter aPane theTabs theLabels |
	aWorkSession := self workSessionWithThreeTurns.
	aScripter := BlScripter new
			extent: 1600 @ 900;
			model: aWorkSession;
			element: (GtPager createWrappedOn: aWorkSession gtDefaultInspectorTool);
			yourself.
	aScripter pulseUntilReady.
	aPane := aScripter element pages last contentElement.
	self assert: aPane width < 800.
	theTabs := (aPane query // BrTab) all
			reject: [ :each | #('Work session' 'inspector') includes: each label asString ].
	theLabels := theTabs collect: [ :each | each label asString ].
	self
		assert: (theLabels first: 6) asArray
		equals: #('Chat' 'Last answer' 'At a glance' 'Overview' 'Timeline' 'Work').
	self
		assert: ((theLabels
				select: [ :each | #('Probe' 'Journal' 'Operations' 'Processes' 'Descriptor') includes: each ])
				asArray first: 3)
		equals: #('Probe' 'Journal' 'Operations').
	self
		assert: (theLabels indexOf: 'Probe') > (theLabels indexOf: 'Claude settings').
	self assert: (theLabels includes: 'Gates') not.
	self
		assert: ((theTabs first: 6)
				allSatisfy: [ :each | each bounds inSpace right <= aPane bounds inSpace right ]).
	self assert: (theLabels includes: 'View') not.
	self assert: (theLabels includes: 'Cards') not.
	self assert: (theLabels includes: 'Condensed chat') not.
	^ aScripter
]

{ #category : 'examples - big sessions' }
GtLWorkSessionViewsExamples >> workSessionWithThreeHundredTurns [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.2 a long session: 300 turns of one conversation, ten seconds apart'>
	| aWorkSession aTranscript aBase |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aBase := aWorkSession agent currentRun startedAt.
	aTranscript := self
			write: ((1 to: 300)
					flatCollect: [ :each | 
						{self records
								user: 'Question ' , each printString
								at: aBase + (each * 10) seconds}
							, (self records
									assistant: 'm' , each printString
									content: {self records text: 'Answer **' , each printString , '**'}
									context: 1000 + each
									output: 5
									at: aBase + (each * 10 + 5) seconds) ])
			intoTranscriptOf: aWorkSession.
	GtLWorkbenchExamples new
		writeHookRecord: 'sessionstart'
		of: aWorkSession
		data: (Dictionary new
				at: 'session_id' put: aWorkSession agent currentConversation conversationId;
				at: 'transcript_path' put: aTranscript fullName;
				yourself).
	aWorkSession workbench monitor tick.
	self assert: aWorkSession sessionChat turns size equals: 300.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkSessionViewsExamples >> workSessionWithThreeTurns [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.2 the monitor reads a transcript shaped like Claude Code''s into turns with tool calls, their times, subagents and tokens'>
	| aWorkSession aTranscript theTurns |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aTranscript := self
			write: (self records
					threeTurnsFrom: aWorkSession agent currentRun startedAt + 2 seconds)
			intoTranscriptOf: aWorkSession.
	GtLWorkbenchExamples new
		writeHookRecord: 'sessionstart'
		of: aWorkSession
		data: (Dictionary new
				at: 'session_id' put: aWorkSession agent currentConversation conversationId;
				at: 'transcript_path' put: aTranscript fullName;
				yourself).
	aWorkSession workbench monitor tick.
	theTurns := aWorkSession sessionChat turns.
	self assert: theTurns size equals: 3.
	self assert: theTurns first shownAnswerText equals: self records firstAnswer.
	self assert: theTurns first toolCalls first duration equals: 1 second.
	self
		assert: (theTurns second toolCalls select: [ :aCall | aCall startsSubagent ]) size
		equals: 1.
	self
		assert: (theTurns second toolCalls select: [ :aCall | aCall startsSubagent ]) first
				duration
		equals: 27 seconds.
	self assert: theTurns second outputTokens equals: 370.
	self
		assert: (aWorkSession agent currentConversation hasEnded: theTurns third) not.
	self assert: aWorkSession activity contextSamples size equals: 8.
	^ aWorkSession
]

{ #category : 'fixtures' }
GtLWorkSessionViewsExamples >> write: theLines intoTranscriptOf: aWorkSession [
	| aTranscript |
	aTranscript := aWorkSession agentHome / 'transcript.jsonl'.
	aTranscript
		writeStreamDo: [ :aStream | 
			aStream setToEnd.
			theLines
				do: [ :each | 
					aStream
						nextPutAll: each;
						lf ] ].
	^ aTranscript
]
