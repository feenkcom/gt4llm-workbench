"
I am the examples of the work session's views of what happened: the chat, the descriptor, the last response, the cards, the timeline and the condensed chat, on a fake work session with a transcript shaped like Claude Code's. My class side holds a client-shaped card, as a client package would add one.
"
Class {
	#name : 'GtLWorkSessionViewsExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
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

{ #category : 'support' }
GtLWorkSessionViewsExamples >> assertNoRenderingErrorsIn: aScripter [
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter
]

{ #category : 'fixtures' }
GtLWorkSessionViewsExamples >> assistant: aMessageId content: aBlock context: aContextSize output: anOutputCount at: aDateAndTime [
	"One record per content block, as Claude Code writes them; the records of a message repeat its usage."

	^ aBlock
		collect: [ :each | 
			self
				line: (OrderedDictionary new
						at: 'type' put: 'assistant';
						at: 'message'
							put: (OrderedDictionary new
									at: 'id' put: aMessageId;
									at: 'model' put: 'claude-opus-5-5';
									at: 'role' put: 'assistant';
									at: 'content' put: {each};
									at: 'usage'
										put: (OrderedDictionary new
												at: 'input_tokens' put: 3;
												at: 'cache_creation_input_tokens' put: 0;
												at: 'cache_read_input_tokens' put: aContextSize - 3;
												at: 'output_tokens' put: anOutputCount;
												yourself);
									yourself);
						yourself)
				at: aDateAndTime ]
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
	self assert: (theTexts includes: 'Code changes').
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
		equals: #('Agent' 'Conversations' 'Image' 'Operations' 'Code changes').
	self assert: theCards first figure equals: 'no agent'.
	self
		assert: (theCards detect: [ :each | each title = 'Operations' ]) detail
		equals: 'none yet'.
	^ theCards
]

{ #category : 'examples - cards' }
GtLWorkSessionViewsExamples >> cardsShowTheSessionAtAGlanceAndOpenTheirObjects [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.5 the At a glance view shows one fact per card (context, agent, last answer, tool calls, sub-agents, tokens, conversations, image, operations, code changes); a click opens the object behind the card in the next pane'>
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
	self assert: (anInspected allSatisfy: [ :each | each respondsTo: #statusText ]).
	self click: #'card-last-answer' in: aScripter.
	self assert: ((self tabLabelsOfTheLastPageIn: aScripter) includes: 'Response').
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples - chat' }
GtLWorkSessionViewsExamples >> chatComposerContinuesTheConversation [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.2 the Chat has a composer as the ACP chat does: type a prompt and Send continues the current conversation when the work session allows it; the prompt is sent as a new run of that conversation and the editor is emptied'>
	| aWorkSession aScripter aComposer theConversations |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkSession stopAgent.
	theConversations := aWorkSession conversations size.
	aScripter := self scripterOn: aWorkSession tab: 'Chat'.
	aComposer := (aScripter element query // GtLAgentComposerElement) anyOne.
	self assert: aComposer sendButton isEnabled.
	self assert: aComposer sendButton label asString equals: 'Continue the conversation'.
	self assert: aComposer otherChoiceIds asArray equals: #(#'chat-launchAgent-mcp').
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
	self assert: (aWorkSession currentRun prompt includesSubstring: 'Now run the tests').
	self assert: aWorkSession conversations size equals: theConversations.
	self assert: aComposer prompt isEmpty.
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter

]

{ #category : 'examples - chat' }
GtLWorkSessionViewsExamples >> chatComposerSaysWhyItCannotSendWhileTheAgentWorks [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.2 while the agent works the Chat''s Send is disabled and says in a few words why; a prompt never interrupts a working turn'>
	| aWorkSession aScripter aComposer |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aScripter := self scripterOn: aWorkSession tab: 'Chat'.
	aComposer := (aScripter element query // GtLAgentComposerElement) anyOne.
	self assert: aComposer sendButton isEnabled not.
	self assert: aComposer reasonText equals: 'agent running'.
	self assert: aComposer send isNil.
	self assertNoRenderingErrorsIn: aScripter.
	^ aComposer

]

{ #category : 'examples - chat' }
GtLWorkSessionViewsExamples >> chatFollowsTheTranscriptWhileTheAgentWorks [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.2 the Chat is live: when the agent writes more of its transcript, the monitor reads it and the open chat shows the new answer and the next prompt, in place (no rebuild of the earlier turns)'>
	| aWorkSession aScripter aStart aChat theTurns |
	aWorkSession := self workSessionWithThreeTurns.
	aScripter := self scripterOn: aWorkSession tab: 'Chat'.
	aChat := (aScripter element query // GtLAgentTurnsElement) anyOne.
	aStart := aWorkSession currentRun startedAt + 2 seconds.
	self
		write: (Array
				streamContents: [ :aStream | 
					aStream
						nextPut: (self
								result: 't6'
								content: 'a.st'
								failed: false
								at: aStart + 184 seconds);
						nextPutAll: (self
								assistant: 'm9'
								content: {self text: 'The session added **one** method.'}
								context: 20100
								output: 60
								at: aStart + 190 seconds);
						nextPut: (self user: 'Thanks.' at: aStart + 240 seconds) ])
		intoTranscriptOf: aWorkSession.
	aWorkSession workbench monitor tick.
	aScripter pulseUntilReady.
	self assert: (aScripter element query // GtLAgentTurnsElement) anyOne == aChat.
	theTurns := aChat turnElements.
	self assert: theTurns size equals: 4.
	self assert: (theTurns third answerString includesSubstring: '**one**').
	self assert: theTurns last answerString equals: 'working…'.
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples - chat' }
GtLWorkSessionViewsExamples >> chatRendersMarkdownAndCompactToolCalls [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.2 the Chat reads like the ACP chat: prompts and answers as cards, Markdown styled as Gt4Llm styles it, tool calls as compact lines with their state that open the tool call'>
	| aWorkSession aScripter theTurns aSecond aFailed |
	aWorkSession := self workSessionWithThreeTurns.
	aScripter := self scripterOn: aWorkSession tab: 'Chat'.
	theTurns := (aScripter element query // GtLAgentTurnsElement) anyOne
			turnElements.
	self assert: theTurns size equals: 3.
	self
		assert: ((self attributeClassesOf: theTurns first answerEditorText at: 'README.md**')
				includes: BlFontWeightAttribute).
	aSecond := theTurns second.
	self
		assert: ((self attributeClassesOf: aSecond answerEditorText at: 'missing.txt')
				includes: BlFontFamilyAttribute).
	self
		assert: (aSecond toolCallElements collect: [ :each | each statusString ]) asArray
		equals: #('done · 2 s' 'done · 27 s' 'failed · 1 s').
	aFailed := aSecond toolCallElements last.
	self
		assert: (self foregroundOf: (aFailed childWithId: #toolStatus))
		equals: Color red darker.
	self assert: theTurns third answerString equals: 'working…'.
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Expand the tool calls of the second turn';
				onChildFromBlock: [ :anElement | (aSecond query // #work) anyOne ] ].
	aScripter pulseUntilReady.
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

{ #category : 'examples - tabs' }
GtLWorkSessionViewsExamples >> chatToggleSwitchesToTheCondensedChatAndBack [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.5 the condensed chat is a mode of the Chat tab: its Condensed toggle shows the bars, and toggled again the full chat comes back as it was'>
	| aWorkSession aScripter aChat aFull |
	aWorkSession := self workSessionWithThreeTurns.
	aScripter := self scripterOn: aWorkSession tab: 'Chat'.
	aChat := (aScripter element query // GtLWorkSessionChatElement) anyOne.
	aFull := (aChat query // GtLAgentTurnsElement) anyOne.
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
	self assert: (aChat query // GtLAgentTurnsElement) anyOne == aFull.
	^ aScripter
]

{ #category : 'examples - chat' }
GtLWorkSessionViewsExamples >> chatTurnKeepsWhatTheUserCollapsed [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.2 each turn of the Chat collapses as the ACP chat does: the prompt and the answer start expanded, the tool calls collapsed under their one-line summary; a section the user collapses stays collapsed when the list builds the turn again while scrolling, and only for that turn'>
	| aWorkSession aScripter theTurnsElement aTurnElement aRebuilt |
	aWorkSession := self workSessionWithThreeTurns.
	aScripter := self scripterOn: aWorkSession tab: 'Chat'.
	theTurnsElement := (aScripter element query // GtLAgentTurnsElement) anyOne.
	aTurnElement := theTurnsElement turnElements first.
	self
		assert: (aTurnElement expanders collect: [ :each | each isExpanded ]) asArray
		equals: #(true false true).
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Collapse the first answer';
				onChildFromBlock: [ :anElement | 
					(aTurnElement expanders last childNamed: #sidebar) childNamed: #'expander--toggle' ] ].
	aScripter pulseUntilReady.
	self assert: aTurnElement expanders last isExpanded not.
	self assert: aTurnElement answerPreviewText notEmpty.
	aRebuilt := GtLAgentTurnElement new
			markdownSource: theTurnsElement;
			expansionSource: theTurnsElement;
			turn: aTurnElement turn at: 1.
	self
		assert: (aRebuilt expanders collect: [ :each | each isExpanded ]) asArray
		equals: #(true false false).
	self
		assert: ((GtLAgentTurnElement new
				markdownSource: theTurnsElement;
				expansionSource: theTurnsElement;
				turn: (GtLAgentTurn prompt: 'A turn of another conversation' at: DateAndTime now) at: 1)
				expanders collect: [ :each | each isExpanded ]) asArray
		equals: #(true false true).
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter

]

{ #category : 'examples - chat' }
GtLWorkSessionViewsExamples >> chatWithThreeHundredTurnsBuildsOnlyTheVisibleTurns [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.2 many messages stay fast: the Chat is a list that builds an element only for the turns it shows, and it shows the latest'>
	| aScripter theShown |
	aScripter := self scripterOn: self workSessionWithThreeHundredTurns tab: 'Chat'.
	theShown := (aScripter element query // GtLAgentTurnsElement) anyOne
			turnElements.
	self assert: theShown size < 40.
	self
		assert: (theShown anySatisfy: [ :each | each promptString = 'Question 300' ]).
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples - chat' }
GtLWorkSessionViewsExamples >> chatWorkSummaryIsInTheTextFontNotTheCodeFont [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.2 the one-line work summary under an answer (tool calls by tool, duration) is a small button in GT''s text font, not a large monospace link'>
	| aScripter theButtons theAttributes |
	aScripter := self scripterOn: self workSessionWithThreeTurns tab: 'Chat'.
	theButtons := (aScripter element query // #work) all.
	self assert: theButtons notEmpty.
	theAttributes := ((theButtons first query // BlTextElement) all
			collect: [ :each | (each text attributesAt: 1) printString ]) asArray.
	self assert: theAttributes notEmpty.
	self
		assert: (theAttributes
				noneSatisfy: [ :each | each includesSubstring: 'Source Code Pro' ]).
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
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
			workSession: GtLWorkbenchExamples new memoryWorkbench newRequest preview workSession.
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
		assert: (theShown anySatisfy: [ :each | each turn prompt = 'Question 300' ]).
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
	<gtLRequirement: 'agent-workbench/request-4.5 the Chat tab''s Condensed toggle shows each prompt and answer as a bar whose length grows with the message, coloured by author and failure, with a line of time, tokens and tools; a click opens the turn'>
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
	self assert: ((theMessages at: 6) infoString endsWith: 'working…').
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Open the second answer';
				onChildFromBlock: [ :anElement | theMessages at: 4 ] ].
	aScripter pulseUntilReady.
	self
		assert: ((self tabLabelsOfTheLastPageIn: aScripter) includes: 'Tool calls').
	self assertNoRenderingErrorsIn: aScripter.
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

{ #category : 'fixtures' }
GtLWorkSessionViewsExamples >> firstAnswer [
	^ 'The folder holds a small sample project: a `README.md`, a `notes.txt` with two notes, and a `src/` folder with one Smalltalk file.

- **README.md** describes the project
- **notes.txt** has two notes
- **src/Sample.st** defines `Sample`

The README says that the folder is for checking the chat views of the Agent Workbench.'
]

{ #category : 'support' }
GtLWorkSessionViewsExamples >> foregroundOf: aLabel [
	^ ((aLabel text attributesAt: 1)
		detect: [ :each | each class = BlTextForegroundAttribute ]
		ifNone: [ nil ]) ifNotNil: [ :anAttribute | anAttribute paint ]
]

{ #category : 'examples - last response' }
GtLWorkSessionViewsExamples >> lastResponseBeforeTheTranscriptIsTheStopHooksAnswer [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.4 before the transcript is read, the last response is the answer the run''s Stop hook reported, without a turn'>
	| aWorkSession aResponse |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	self assert: aWorkSession lastResponse isNil.
	GtLWorkbenchExamples new
		writeHookRecord: 'stop'
		of: aWorkSession
		data: (Dictionary new
				at: 'last_assistant_message' put: 'READY';
				yourself).
	aWorkSession workbench monitor tick.
	aResponse := aWorkSession lastResponse.
	self assert: aResponse text equals: 'READY'.
	self assert: aResponse turn isNil.
	self assert: (aResponse headerText includesSubstring: 'Stop hook').
	^ aResponse
]

{ #category : 'examples - last response' }
GtLWorkSessionViewsExamples >> lastResponseIsTheLatestAnsweredTurn [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.4 the last response is an object with the agent''s latest answer, its time and its turn; a turn still working is not an answer; its preview is plain text'>
	| aWorkSession aResponse theTurns |
	aWorkSession := self workSessionWithThreeTurns.
	theTurns := aWorkSession activity turns.
	aResponse := aWorkSession lastResponse.
	self assert: aResponse text equals: self secondAnswer.
	self assert: aResponse turn == theTurns second.
	self assert: aResponse turnNumber equals: 2.
	self assert: aResponse time equals: theTurns second lastTime.
	self assert: (aResponse preview: 20) equals: 'Done: greeting ^ ''He…'.
	^ aResponse
]

{ #category : 'examples - last response' }
GtLWorkSessionViewsExamples >> lastResponseIsTheStopHooksAnswerUntilTheTranscriptHoldsIt [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.4 agent-workbench/request-10.7 after a new prompt the last response is the new answer: the latest run''s Stop hook answer while the transcript''s last answered turn ended before that run was asked (the transcript lags the hook), and the transcript''s turn, with its Markdown, once it holds the new answer'>
	| aWorkSession theScripts aMonitor theSeen |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	theScripts := GtLWorkbenchScriptingExamples new.
	aMonitor := aWorkSession workbench monitor.
	theScripts
		transcriptOf: aWorkSession
		prompt: 'First'
		answer: 'OLD ANSWER'
		at: aWorkSession currentRun startedAt + 1 second.
	GtLWorkbenchExamples new
		writeHookRecord: 'stop'
		of: aWorkSession
		data: {'last_assistant_message' -> 'OLD ANSWER'} asDictionary.
	aMonitor tick.
	theSeen := OrderedCollection with: aWorkSession lastResponse turnNumber.
	aWorkSession environment clock advance: 1 minute.
	aWorkSession stopAgent.
	aWorkSession sendPrompt: 'Second'.
	GtLWorkbenchExamples new
		writeHookRecord: 'stop'
		of: aWorkSession
		data: {'last_assistant_message' -> 'NEW ANSWER'} asDictionary.
	aMonitor tick.
	theSeen
		add: aWorkSession lastResponse text;
		add: aWorkSession lastResponse turn.
	theScripts
		transcriptOf: aWorkSession
		prompt: 'Second'
		answer: 'NEW **ANSWER**'
		at: aWorkSession now.
	aMonitor tick.
	theSeen
		add: aWorkSession lastResponse text;
		add: aWorkSession lastResponse turnNumber.
	self
		assert: theSeen asArray
		equals: {1.
				'NEW ANSWER'.
				nil.
				'NEW **ANSWER**'.
				2}.
	^ aWorkSession lastResponse
]

{ #category : 'examples - last response' }
GtLWorkSessionViewsExamples >> lastResponseViewSaysWhenThereIsNoAnswerYet [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.4 agent-workbench/rule-25 the Last response tab is present before the agent answered, with an empty state'>
	| aWorkSession aScripter |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aScripter := self scripterOn: aWorkSession tab: 'Last response'.
	self
		assert: ((aScripter element pages last contentElement query // BrEditor) all
				anySatisfy: [ :each | each text asString beginsWith: 'No answer yet' ]).
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples - last response' }
GtLWorkSessionViewsExamples >> lastResponseViewShowsTheAnswerAndOpensItsTurn [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.4 the Last response view shows the answer as Markdown under its time and turn, opens the turn, and says when there is no answer yet'>
	| aWorkSession aScripter anEditor |
	aWorkSession := self workSessionWithThreeTurns.
	aScripter := self scripterOn: aWorkSession tab: 'Last response'.
	anEditor := (aScripter element pages last contentElement query // BrEditor) all
			detect: [ :each | each text asString includesSubstring: 'turn 2' ].
	self
		assert: ((self attributeClassesOf: anEditor text at: 'missing.txt')
				includes: BlFontFamilyAttribute).
	self click: #'response-inspect-turn' in: aScripter.
	self assert: aScripter element pages size equals: 2.
	self
		assert: ((self tabLabelsOfTheLastPageIn: aScripter) includes: 'Tool calls').
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'fixtures' }
GtLWorkSessionViewsExamples >> line: aDictionary at: aDateAndTime [
	aDictionary at: 'timestamp' put: aDateAndTime asUTC printString.
	^ NeoJSONWriter toString: aDictionary
]

{ #category : 'fixtures' }
GtLWorkSessionViewsExamples >> result: aToolUseId content: aContent failed: aBoolean at: aDateAndTime [
	^ self
		user: {OrderedDictionary new
					at: 'type' put: 'tool_result';
					at: 'tool_use_id' put: aToolUseId;
					at: 'content' put: aContent;
					at: 'is_error' put: aBoolean;
					yourself}
		at: aDateAndTime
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

{ #category : 'fixtures' }
GtLWorkSessionViewsExamples >> secondAnswer [
	^ 'Done:

```smalltalk
greeting
	^ ''Hello''
```

The example passes; `missing.txt` does not exist.'
]

{ #category : 'support' }
GtLWorkSessionViewsExamples >> tabLabelsOfTheLastPageIn: aScripter [
	^ GtLWorkbenchScripterExamples new tabLabelsOfTheLastPageIn: aScripter
]

{ #category : 'fixtures' }
GtLWorkSessionViewsExamples >> text: aString [
	^ OrderedDictionary new
		at: 'type' put: 'text';
		at: 'text' put: aString;
		yourself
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
GtLWorkSessionViewsExamples >> timelineOfManyTurnsHasOneLanePerConversation [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.5 a long session stays readable: its turns are bars on one lane of their conversation, its tool calls on another, and the axis has time ticks at a round step'>
	| aTimeline theTicks |
	aTimeline := GtLWorkSessionTimeline of: self workSessionWithThreeHundredTurns.
	self
		assert: (aTimeline lanes collect: [ :each | each depth ]) asArray
		equals: #(0 1 1 1).
	self assert: (aTimeline lanes at: 3) label equals: '300 turns'.
	self assert: (aTimeline lanes at: 3) bars size equals: 300.
	self assert: (aTimeline countOf: #turn) equals: 300.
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
	<gtLRequirement: 'agent-workbench/request-4.5 the timeline has a row per conversation and run, one row with the conversation''s turns and one with its tool calls, and a row per sub-agent; the running turn is open-ended'>
	| aTimeline |
	aTimeline := GtLWorkSessionTimeline of: self workSessionWithThreeTurns.
	self
		assert: (aTimeline lanes collect: [ :each | each depth ]) asArray
		equals: #(0 1 1 1 2).
	self
		assert: ((aTimeline lanes at: 3) bars collect: [ :each | each kind ]) asArray
		equals: #(#turn #turn #turn).
	self
		assert: ((aTimeline lanes at: 4) bars collect: [ :each | each kind ]) asArray
		equals: #(#tool #tool #tool #failedTool #tool).
	self assert: (aTimeline lanes at: 5) bars first kind equals: #subagent.
	self assert: (aTimeline lanes at: 3) bars last end isNil.
	self assert: (aTimeline countOf: #conversation) equals: 1.
	self assert: (aTimeline countOf: #turn) equals: 3.
	self assert: (aTimeline fractionOf: aTimeline start) equals: 0.0.
	^ aTimeline
]

{ #category : 'examples - timeline' }
GtLWorkSessionViewsExamples >> timelineViewDrawsBarsOnOneAxisThatOpenTheirObjects [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.5 the Timeline view draws each bar where its time lies on one axis, wider for longer work, and a click on a bar opens its object'>
	| aWorkSession aScripter theLanes aToolsLane aSubagentBar |
	aWorkSession := self workSessionWithThreeTurns.
	aScripter := self scripterOn: aWorkSession tab: 'Timeline'.
	theLanes := (aScripter element query // GtLTimelineLaneElement) all.
	self assert: theLanes size equals: 5.
	aToolsLane := theLanes at: 4.
	self
		assert: (theLanes at: 3) barElements first position x
				< (theLanes at: 5) barElements first position x.
	aSubagentBar := (theLanes at: 5) barElements first.
	self assert: aSubagentBar width > aToolsLane barElements first width.
	self assert: (aScripter element query // #timelineTick) all notEmpty.
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Open the sub-agent';
				onChildFromBlock: [ :anElement | aSubagentBar ] ].
	aScripter pulseUntilReady.
	self assert: ((self tabLabelsOfTheLastPageIn: aScripter) includes: 'Result').
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'fixtures' }
GtLWorkSessionViewsExamples >> tool: aName id: anId input: aDictionary [
	^ OrderedDictionary new
		at: 'type' put: 'tool_use';
		at: 'id' put: anId;
		at: 'name' put: aName;
		at: 'input' put: aDictionary;
		yourself
]

{ #category : 'fixtures' }
GtLWorkSessionViewsExamples >> transcriptLinesFrom: aDateAndTime [
	"Three turns as Claude Code writes them: a listing and a read answered in Markdown; a compile, a sub-agent and a failed Bash call answered with a code block; a third turn still running a Glob."

	| at |
	at := [ :aSecond | aDateAndTime + aSecond seconds ].
	^ Array
		streamContents: [ :aStream | 
			aStream
				nextPut: (self
						user: 'List the files in this folder, then read README if there is one, and reply in two short paragraphs with a Markdown list.'
						at: (at value: 0));
				nextPutAll: (self
						assistant: 'm1'
						content: {self text: 'I will list the files first.'.
								self
									tool: 'Bash'
									id: 't1'
									input: {'command' -> 'ls -la'.
											'description' -> 'List the files in the folder'} asOrderedDictionary}
						context: 16200
						output: 80
						at: (at value: 3));
				nextPut: (self
						result: 't1'
						content: 'README.md
notes.txt
src'
						failed: false
						at: (at value: 4));
				nextPutAll: (self
						assistant: 'm2'
						content: {self
									tool: 'Read'
									id: 't2'
									input: {'file_path' -> 'README.md'} asOrderedDictionary}
						context: 16500
						output: 60
						at: (at value: 6));
				nextPut: (self
						result: 't2'
						content: {self text: '# Sample project'}
						failed: false
						at: (at value: 7));
				nextPutAll: (self
						assistant: 'm3'
						content: {self text: self firstAnswer}
						context: 16900
						output: 140
						at: (at value: 12));
				nextPut: (self
						user: 'Compile Sample>>#greeting in the session image and run its example.'
						at: (at value: 60));
				nextPutAll: (self
						assistant: 'm4'
						content: {self text: 'Compiling the method.'.
								self
									tool: 'mcp__gt-image__compileMethods'
									id: 't3'
									input: {'methods' -> #()} asOrderedDictionary}
						context: 18000
						output: 120
						at: (at value: 64));
				nextPut: (self
						result: 't3'
						content: {self text: 'compiled'}
						failed: false
						at: (at value: 66));
				nextPutAll: (self
						assistant: 'm5'
						content: {self
									tool: 'Task'
									id: 't4'
									input: {'description' -> 'Check the example'.
											'prompt' -> 'Run SampleExamples and report'} asOrderedDictionary}
						context: 18400
						output: 90
						at: (at value: 68));
				nextPut: (self
						result: 't4'
						content: {self text: '1 example, 1 success'}
						failed: false
						at: (at value: 95));
				nextPutAll: (self
						assistant: 'm6'
						content: {self
									tool: 'Bash'
									id: 't5'
									input: {'command' -> 'cat missing.txt'.
											'description' -> 'Read a missing file'} asOrderedDictionary}
						context: 19000
						output: 50
						at: (at value: 97));
				nextPut: (self
						result: 't5'
						content: 'cat: missing.txt: No such file or directory'
						failed: true
						at: (at value: 98));
				nextPutAll: (self
						assistant: 'm7'
						content: {self text: self secondAnswer}
						context: 19400
						output: 110
						at: (at value: 102));
				nextPut: (self user: 'Now summarise the session.' at: (at value: 180));
				nextPutAll: (self
						assistant: 'm8'
						content: {self
									tool: 'Glob'
									id: 't6'
									input: {'pattern' -> '**/*.st'} asOrderedDictionary}
						context: 19800
						output: 40
						at: (at value: 183)) ]
]

{ #category : 'examples - last response' }
GtLWorkSessionViewsExamples >> turnTextsAreMarkdown [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.2 the Texts view of a turn shows what the agent wrote as Markdown, each text its own paragraph and styled as the Chat styles the answer; the turn styles its texts once, again only after a new text, and each view gets its own copy'>
	| aTurn anElement aText anIndex aChatText aSecond aLonger |
	aTurn := self workSessionWithThreeTurns activity turns second.
	anElement := (aTurn gtAnswerFor: GtPhlowEmptyView new)
			asElementDo: [ :each | each ].
	(BlScripter new element: anElement) pulseUntilReady.
	aText := (anElement query // BrEditor) anyOne text.
	self assert: aText asString equals: (String cr , String cr join: aTurn texts).
	anIndex := aText asString indexOfSubCollection: 'missing.txt'.
	self assert: (aText attributesAt: anIndex) notEmpty.
	aChatText := GtLAgentTurnElement markdownTextOf: aTurn answer.
	self
		assert: (((aText attributesAt: anIndex) collect: [ :each | each class ]) asSet
				includesAll: ((aChatText
						attributesAt: (aChatText asString indexOfSubCollection: 'missing.txt'))
						collect: [ :each | each class ])).
	aSecond := aTurn styledTexts.
	self assert: aSecond ~~ aText.
	self assert: aSecond rope == aText rope.
	aTurn addText: 'One more text'.
	aLonger := aTurn styledTexts.
	self assert: aLonger rope ~~ aText rope.
	self assert: (aLonger asString endsWith: 'One more text').
	^ aText
]

{ #category : 'fixtures' }
GtLWorkSessionViewsExamples >> user: aContent at: aDateAndTime [
	^ self
		line: (OrderedDictionary new
				at: 'type' put: 'user';
				at: 'message'
					put: (OrderedDictionary new
							at: 'role' put: 'user';
							at: 'content' put: aContent;
							yourself);
				yourself)
		at: aDateAndTime
]

{ #category : 'examples - tabs' }
GtLWorkSessionViewsExamples >> workSessionTabsFitAPaneInTheirOrder [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.4 agent-workbench/request-4.5 agent-workbench/request-4.2 the work session tool opens in a pane of about 760 px (half of a 1600 px window, as GT gives it) with its most asked views first and visible: Chat (with its Condensed toggle), Overview, Last response, At a glance and Timeline, then Work; no tab is titled just View; Chat is the first tab of the work session, Overview the second'>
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
		equals: #('Chat' 'Overview' 'Last response' 'At a glance' 'Timeline' 'Work').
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
	aBase := aWorkSession currentRun startedAt.
	aTranscript := self
			write: ((1 to: 300)
					flatCollect: [ :each | 
						{self user: 'Question ' , each printString at: aBase + (each * 10) seconds}
							, (self
									assistant: 'm' , each printString
									content: {self text: 'Answer **' , each printString , '**'}
									context: 1000 + each
									output: 5
									at: aBase + (each * 10 + 5) seconds) ])
			intoTranscriptOf: aWorkSession.
	GtLWorkbenchExamples new
		writeHookRecord: 'sessionstart'
		of: aWorkSession
		data: (Dictionary new
				at: 'session_id' put: aWorkSession currentConversation conversationId;
				at: 'transcript_path' put: aTranscript fullName;
				yourself).
	aWorkSession workbench monitor tick.
	self assert: aWorkSession activity turns size equals: 300.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkSessionViewsExamples >> workSessionWithThreeTurns [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.2 the monitor reads a transcript shaped like Claude Code''s into turns with tool calls, their times, sub-agents and tokens'>
	| aWorkSession aTranscript theTurns |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aTranscript := self
			write: (self transcriptLinesFrom: aWorkSession currentRun startedAt + 2 seconds)
			intoTranscriptOf: aWorkSession.
	GtLWorkbenchExamples new
		writeHookRecord: 'sessionstart'
		of: aWorkSession
		data: (Dictionary new
				at: 'session_id' put: aWorkSession currentConversation conversationId;
				at: 'transcript_path' put: aTranscript fullName;
				yourself).
	aWorkSession workbench monitor tick.
	theTurns := aWorkSession activity turns.
	self assert: theTurns size equals: 3.
	self assert: theTurns first answer equals: self firstAnswer.
	self assert: theTurns first toolCalls first duration equals: 1 second.
	self assert: theTurns second subagentCalls size equals: 1.
	self assert: theTurns second subagentCalls first duration equals: 27 seconds.
	self assert: theTurns second outputTokens equals: 370.
	self assert: theTurns third isWorking.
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
