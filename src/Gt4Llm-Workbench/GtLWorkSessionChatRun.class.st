"
I am what a work session's agent adds to the chat of its current conversation ({{gtClass:GtLSessionChatRun}}, {{gtMethod:GtLSessionChat>>#run}}): the facts of the run that the transcript does not say. {{gtMethod:GtLWorkSession>>#sessionChat}} gives me to the chat its Chat shows.

My source answers the facts of the run ({{gtClass:GtLWorkSessionChatSource}}): whether the agent works or waits for the user's permission, the run's latest prompt, the text of a turn without an answer. I match them with the turns of the chat, by the rules of the conversation, the same for every view (the Chat, the condensed chat, the Timeline, the Last answer, the summaries):
- {{gtMethod:GtLWorkSessionChatRun>>#stateOf:in:}}: the turn the agent works on is working or waits for permission; a local command (a slash or bash-mode command the agent does not see) stays one; a turn the user interrupted, as its file says or as a run noted (an ACP cancel: {{gtMethod:GtLAgentConversation>>#isInterrupted:}}), is interrupted; the last turn of the file ends as the file says, or as a run reports it (a Stop hook, an ACP end of turn: {{gtMethod:GtLAgentConversation>>#endReasonOf:}}), else it did not end; the other turns say what the file says ({{gtMethod:GtLSessionChatTurn>>#storedState}}).
- {{gtMethod:GtLWorkSessionChatRun>>#lastAgentTurnIn:}}: the last turn of the file that the agent worked on, not a local command, also a turn a background task's notification started, so that its Stop hook ends it.
- {{gtMethod:GtLWorkSessionChatRun>>#hasAnAnswerNotInTheFileFor:}}: the conversation's last answer is one a run reported for no turn of the file (as {{gtMethod:GtLAgentRun>>#answersAfter:}} says), after the last turn started, so an answer of an earlier turn never stands for a later one.
- {{gtMethod:GtLWorkSessionChatRun>>#pendingTurnIn:}}: the turn of the run's latest prompt while the transcript does not show it, the same object until it does.
- {{gtMethod:GtLWorkSessionChatRun>>#noticeIn:}}: why there is no turn yet, or how far a workbench image that read the work session back has read the transcript.
- {{gtMethod:GtLWorkSessionChatRun>>#extrasOfToolCall:}}: the outside-server flag and, for a call of the agent image's MCP server, the In the image button, which opens the call as the image ran it ({{gtMethod:GtLWorkSessionChatRun>>#imageToolCallOf:}}), made when it is clicked and found by its tool use id in the chat of the moment, so that the button keeps no chat. A click on a call in any view opens the chat's call itself, with its sub-agent's usage. My {{gtMethod:GtLWorkSessionChatRun>>#version}} changes when what they depend on changes ({{gtMethod:GtLWorkSessionChatRun>>#refreshFacts}}), so that the next update of the Chat shows them.

I read the chat under the transcript's lock, which is the chat's lock: the element reads me under it.

{{gtExample:GtLWorkSessionChatExamples>>#runOfAWorkingSession|codeExpanded=false|previewExpanded=true|previewHeight=250}}
"
Class {
	#name : 'GtLWorkSessionChatRun',
	#superclass : 'GtLSessionChatRun',
	#instVars : [
		'source',
		'pendingTurn',
		'extrasFacts',
		'version',
		'conversation'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'instance creation' }
GtLWorkSessionChatRun class >> source: aChatSource [
	^ self source: aChatSource conversation: nil
]

{ #category : 'instance creation' }
GtLWorkSessionChatRun class >> source: aChatSource conversation: aConversation [
	"The run of the chat of aConversation: the live facts of aChatSource's run only while aConversation is its current conversation; nil for whichever is current (a chat before any transcript, a transcript alone)."

	^ self new setSource: aChatSource conversation: aConversation
]

{ #category : 'private' }
GtLWorkSessionChatRun >> agentText [
	^ self isOfTheCurrentConversation
		ifTrue: [ source chatAgentText ]
		ifFalse: [ 'an earlier conversation' ]
]

{ #category : 'private' }
GtLWorkSessionChatRun >> answerNotInTheFileText [
	"What a turn says in the place of an answer a run reported that the file does not show yet: that answer's beginning, as the Last answer shows it whole."

	^ self conversation lastAnswer
		ifNil: [ 'the answer is not in the transcript yet' ]
		ifNotNil: [ :anAnswer | 
			'answered (not in the transcript yet): '
				, (GtLAgentAnswer previewOf: anAnswer text size: 120) ]
]

{ #category : 'accessing' }
GtLWorkSessionChatRun >> conversation [
	"The conversation whose chat I am the run of; the source's current one when I was made for none."

	^ conversation ifNil: [ source chatConversation ]
]

{ #category : 'private' }
GtLWorkSessionChatRun >> endReasonOf: aTurn [
	"Why the agent ended aTurn, the last turn of the agent in the file, as its conversation knows it (GtLAgentConversation>>#endReasonOf:); nil when nothing says so."

	^ self conversation
		ifNotNil: [ :aConversation | aConversation endReasonOf: aTurn ]
]

{ #category : 'accessing' }
GtLWorkSessionChatRun >> extrasFactsNow [
	"What the extras of a call depend on, as my source says it now; refreshFacts compares it with what I took last (extrasFacts)."

	^ source chatToolCallFacts
]

{ #category : 'accessing' }
GtLWorkSessionChatRun >> extrasOfToolCall: aToolCall [
	"A call of an MCP server the run did not give the agent (one of the agent's own that was not turned off) is flagged as an outside server, as the MCP servers view counts it (strict delivery, DEC-20); a call of the agent image's MCP server has a button In the image that opens it as the agent image ran it (inTheImageButtonOf:). The flag is data (GtLSessionChatToolCallExtra), which the chat's element renders; the button is an element, so that it says its label."

	| aWorkSession theExtras |
	aWorkSession := source workSession ifNil: [ ^ #() ].
	theExtras := OrderedCollection new.
	(aWorkSession isOfAnOutsideServer: aToolCall)
		ifTrue: [ theExtras add: (self outsideServerFlagOf: aToolCall) ].
	(aWorkSession isServedByTheAgentImage: aToolCall)
		ifTrue: [ theExtras add: (self inTheImageButtonOf: aToolCall) ].
	^ theExtras asArray
]

{ #category : 'updating' }
GtLWorkSessionChatRun >> forgetPendingTurn [
	"My conversation is no longer the current one: the turn of a prompt it waited for is dropped, so that it does not keep the chat it belongs to."

	pendingTurn := nil
]

{ #category : 'gt-extensions' }
GtLWorkSessionChatRun >> gtFactsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Facts';
		priority: 5;
		question: 'Which conversation and run does this chat run read, does the agent work or wait for permission, which prompt does the transcript not show yet, what do the turns say of their answers, what is the last answer and what does the agent do now, and which version do the extras of the tool calls have?';
		items: [ | aChat |
			aChat := self conversation
					ifNil: [ GtLSessionChat on: GtLSessionEntries new ]
					ifNotNil: [ :aConversation | 
						aConversation transcript liveChat
							ifNil: [ GtLSessionChat on: GtLSessionEntries new ] ].
			{'Source' -> source.
				'Conversation' -> self conversation.
				'Of the current conversation' -> self isOfTheCurrentConversation.
				'Run' -> source chatRun.
				'Agent works' -> source chatIsAgentWorking.
				'Waits for your permission' -> source chatIsWaitingForPermission.
				'Pending turn' -> pendingTurn.
				'Working turn' -> (aChat critical: [ self workingTurnIn: aChat ]).
				'Turns' -> (aChat critical: [ self turnsTextIn: aChat ]).
				'Last answer'
					-> (self conversation ifNotNil: [ :aConversation | aConversation lastAnswer ]).
				'Now' -> (aChat critical: [ self nowTextIn: aChat ]).
				'Version' -> version.
				'Facts of the extras' -> extrasFacts} ];
		column: 'Property'
			text: [ :each | each key ]
			width: 170;
		column: 'Value'
			text: [ :each | (each value ifNil: [ '' ]) gtDisplayString ifEmpty: [ '—' ] ];
		send: [ :each | each value ]
]

{ #category : 'private' }
GtLWorkSessionChatRun >> hasAnAnswerNotInTheFileFor: aTurn [
	"Whether the latest answer of my conversation is one a run reported (a Stop hook's last message, an ACP end of turn) for aTurn, the last turn of the agent the file shows, that the file does not show yet, as the Last answer says (GtLAgentConversation>>#lastAnswer, GtLAgentRun>>#answersAfter:): the answer has no turn of the file and came at or after aTurn started. An answer a run reported for an earlier turn is not one for aTurn."

	self isOfTheCurrentConversation ifFalse: [ ^ false ].
	^ self conversation lastAnswer
		ifNil: [ false ]
		ifNotNil: [ :anAnswer | 
			anAnswer turn isNil
				and: [ anAnswer text isEmptyOrNil not
						and: [ anAnswer time isNil
								or: [ aTurn time isNil or: [ anAnswer time >= aTurn time ] ] ] ] ]
]

{ #category : 'accessing' }
GtLWorkSessionChatRun >> imageToolCallOf: aToolCall [
	"How the agent image ran aToolCall, a tool call of my chat, when it called the MCP server the agent image serves (GtLWorkSession>>#imageToolCallFor:); else nil."

	| aWorkSession |
	aWorkSession := source workSession ifNil: [ ^ nil ].
	^ (aWorkSession isServedByTheAgentImage: aToolCall)
		ifTrue: [ aWorkSession imageToolCallFor: aToolCall ]
		ifFalse: [ nil ]
]

{ #category : 'accessing' }
GtLWorkSessionChatRun >> imageToolCallOfId: anId [
	"How the agent image ran the tool call with the tool use id anId of my conversation's chat (imageToolCallOf:): a call of its latest branch, else one that a rewind or a retry left, which the Chat shows with Left branches; nil when that chat or call is gone."

	| aChat aCall |
	aChat := self conversation
			ifNotNil: [ :aConversation | aConversation liveChat ].
	aChat ifNil: [ ^ nil ].
	aCall := aChat
			critical: [ (aChat toolCalls detect: [ :each | each toolUseId = anId ] ifNone: [ nil ])
					ifNil: [ (aChat withLeftBranches: true) toolCalls
							detect: [ :each | each toolUseId = anId ]
							ifNone: [ nil ] ] ].
	^ aCall ifNotNil: [ self imageToolCallOf: aCall ]
]

{ #category : 'accessing' }
GtLWorkSessionChatRun >> inTheImageActionOfCall: aToolCall [
	"The action of the In the image button of aToolCall, a call without a tool use id (inTheImageButtonOf:), which it keeps."

	^ [ :aButton | 
	(self imageToolCallOf: aToolCall)
		ifNotNil: [ :anImageToolCall | aButton phlow spawnObject: anImageToolCall lookedUp ] ]
]

{ #category : 'accessing' }
GtLWorkSessionChatRun >> inTheImageActionOfId: anId [
	"The action of the In the image button of the call with the tool use id anId (inTheImageButtonOf:): it opens that call of my conversation's chat as the agent image ran it (imageToolCallOfId:). It keeps the id, not the call, so that a button kept longer than its row keeps no chat (GtLImageToolCallExamples>>#anImageToolCallKeepsNoChatOfAnEarlierConversation)."

	^ [ :aButton | 
	(self imageToolCallOfId: anId)
		ifNotNil: [ :anImageToolCall | aButton phlow spawnObject: anImageToolCall lookedUp ] ]
]

{ #category : 'accessing' }
GtLWorkSessionChatRun >> inTheImageButtonOf: aToolCall [
	"A small button with the label In the image, which opens aToolCall as the agent image ran it, looked up when it is clicked (inTheImageActionOfId:); a click on it does not open the row's call. The button is made where aToolCall is not in reach of its blocks (inTheImageButtonWith:), so that it keeps only the call's id."

	^ self
		inTheImageButtonWith: (aToolCall toolUseId
				ifNil: [ self inTheImageActionOfCall: aToolCall ]
				ifNotNil: [ :anId | self inTheImageActionOfId: anId ])
]

{ #category : 'accessing' }
GtLWorkSessionChatRun >> inTheImageButtonWith: anAction [
	^ BrButton new
		aptitude: BrGlamorousButtonWithLabelAptitude;
		label: 'In the image';
		beTinySize;
		addAptitude: (BrGlamorousWithLabelTooltipAptitude new
				text: 'Inspect this call in the agent image');
		when: BlClickEvent do: [ :anEvent | anEvent consumed: true ];
		action: anAction;
		id: #'tool-call-in-image';
		yourself
]

{ #category : 'accessing' }
GtLWorkSessionChatRun >> isInterrupted: aTurn [
	"Whether the user interrupted aTurn, as its file says or as a run of my conversation noted (GtLAgentConversation>>#isInterrupted:)."

	^ self conversation
		ifNil: [ aTurn isInterrupted ]
		ifNotNil: [ :aConversation | aConversation isInterrupted: aTurn ]
]

{ #category : 'testing' }
GtLWorkSessionChatRun >> isOfTheCurrentConversation [
	"Whether my conversation is the one the agent works in: only then the run's live facts (the working turn, the pending prompt, waiting for permission) are about my chat."

	^ conversation isNil or: [ conversation == source chatConversation ]
]

{ #category : 'accessing' }
GtLWorkSessionChatRun >> isPendingAfter: aTurn [
	"Whether the run was given a prompt that the transcript does not show yet: it was asked after aTurn, the last turn of the agent the file shows; while the agent works, or once the transcript is read up to its end. Never for the chat of an earlier conversation."

	| aRun |
	self isOfTheCurrentConversation ifFalse: [ ^ false ].
	aRun := source chatRun.
	(aRun notNil
		and: [ aRun isAsked and: [ aTurn isNil or: [ aRun wasAskedAfter: aTurn ] ] ])
		ifFalse: [ ^ false ].
	^ source chatIsAgentWorking or: [ self isTranscriptCaughtUp ]
]

{ #category : 'private' }
GtLWorkSessionChatRun >> isReadingTheChatOfTheTranscript [
	"Whether a background process makes the chat of my conversation's transcript, or could not make it (GtLTranscript>>#chatBuildError)."

	^ (self conversation ifNotNil: [ :aConversation | aConversation transcript ])
		ifNil: [ false ]
		ifNotNil: [ :aTranscript | aTranscript isMakingItsChat or: [ aTranscript chatBuildError notNil ] ]
]

{ #category : 'accessing' }
GtLWorkSessionChatRun >> isTranscriptCaughtUp [
	^ (self conversation ifNotNil: [ :aConversation | aConversation transcript ])
		ifNil: [ true ]
		ifNotNil: [ :aTranscript | aTranscript file isNil or: [ aTranscript isCaughtUp ] ]
]

{ #category : 'accessing' }
GtLWorkSessionChatRun >> lastAgentTurnIn: aChat [
	"The last turn of aChat's file on its latest branch that the agent worked on, the one it goes on with, as my conversation says it (GtLAgentConversation>>#lastAgentTurnIn:: not a local command); nil without a conversation."

	^ self conversation
		ifNotNil: [ :aConversation | aConversation lastAgentTurnIn: aChat ]
]

{ #category : 'private' }
GtLWorkSessionChatRun >> noAnswerText [
	^ self isOfTheCurrentConversation
		ifTrue: [ source chatNoAnswerText ]
		ifFalse: [ GtLSessionChatTurnState noAnswerText ]
]

{ #category : 'accessing' }
GtLWorkSessionChatRun >> noticeIn: aChat [
	"Above the turns: before the first turn, why there is none (while a background process makes the chat of a file the transcript read, that it reads it for the Chat; when that failed, what went wrong; for the current conversation the source's chatNoAgentText, else that the transcript is read once the agent writes it); while a workbench image that read the work session back reads the transcript up to its end, how far."

	| aTranscript |
	aTranscript := self conversation
			ifNotNil: [ :aConversation | aConversation transcript ].
	aChat shownTurns
		ifEmpty: [ aTranscript
				ifNotNil: [ aTranscript isMakingItsChat
						ifTrue: [ ^ 'reading the transcript for the Chat (' , aTranscript readAmountText , ')' ].
					aTranscript chatBuildError
						ifNotNil: [ :anError | ^ 'The Chat could not read the transcript: ' , anError ] ].
			^ (self isOfTheCurrentConversation ifTrue: [ source chatNoAgentText ])
				ifNil: [ 'No conversation yet: the transcript is read when the agent writes it.' ] ].
	^ aTranscript
		ifNotNil: [ aTranscript isCatchingUp
				ifTrue: [ 'reading the transcript (' , aTranscript readAmountText , ')' ] ]
]

{ #category : 'accessing' }
GtLWorkSessionChatRun >> nowTextIn: aChat [
	"What the agent does now, as the rows, the summaries and the Overview say it: while it works, the running tool or what started its turn (nowTextWithoutAnswerIn:); else its last answer when that answers the latest turn of the agent, or, while the transcript is read up to its end, how far, or what that turn says of its answer (stateOf:in:: why it has none, an interruption too), with what started it (text:startedBy:); the latest turn is the run's latest prompt when the transcript does not show it (pendingTurnIn:)."

	| aTurn aTranscript |
	source chatIsAgentWorking ifTrue: [ ^ self nowTextWithoutAnswerIn: aChat ].
	aTurn := (self pendingTurnIn: aChat) ifNil: [ self lastAgentTurnIn: aChat ].
	self conversation
		ifNotNil: [ :aConversation | 
			aConversation lastAnswer
				ifNotNil: [ :anAnswer | 
					(aTurn isNil or: [ anAnswer turn isNil or: [ anAnswer turn == aTurn ] ])
						ifTrue: [ ^ 'answered: ' , (GtLAgentAnswer firstLineOf: anAnswer text) ] ].
			aTranscript := aConversation transcript ].
	(aTranscript notNil and: [ aTranscript isCatchingUp ])
		ifTrue: [ ^ 'reading the transcript (' , aTranscript readAmountText , ')' ].
	(aTurn notNil and: [ aTurn isBeforeFirstPrompt not ])
		ifTrue: [ (self stateOf: aTurn in: aChat) text
				ifNotEmpty: [ :aText | ^ self text: aText startedBy: aTurn ] ].
	^ self nowTextWithoutAnswerIn: aChat
]

{ #category : 'accessing' }
GtLWorkSessionChatRun >> nowTextWithoutAnswerIn: aChat [
	"What the agent does now without its answer, for the list's rows: the running tool (the activity's current tool), what started the turn it works on, or, when it does not work, that its last turn was interrupted, with what started it (as nowTextIn: says it), else what started that turn (startTextOf:). The answer, usually long, is in the Chat and Last answer tabs."

	| aTurn aState |
	(self conversation
		ifNotNil: [ :aConversation | aConversation activity currentTool ])
		ifNotNil: [ :aTool | ^ 'running ' , (GtLSessionChatToolCall displayNameOf: aTool) ].
	aTurn := self workingTurnIn: aChat.
	aTurn
		ifNil: [ aTurn := self lastAgentTurnIn: aChat.
			(aTurn notNil
				and: [ (aState := self stateOf: aTurn in: aChat) isInterrupted ])
				ifTrue: [ ^ self text: aState text startedBy: aTurn ] ].
	^ (self startTextOf: aTurn) ifNil: [ '' ]
]

{ #category : 'building' }
GtLWorkSessionChatRun >> outsideServerFlagOf: aToolCall [
	^ (GtLSessionChatToolCallExtra
		flag: 'outside server ' , aToolCall serverName
		color: Color orange darker)
		id: #outsideServer;
		yourself
]

{ #category : 'accessing' }
GtLWorkSessionChatRun >> pendingTurnIn: aChat [
	"The turn of the run's latest prompt while the transcript does not show it (isPendingAfter:), the same object while that prompt stays the latest: the elements keep its row by identity. None while the chat of the transcript is made or could not be made (isReadingTheChatOfTheTranscript): the chat that stands for it has no turn to follow."

	| aRun |
	(self isReadingTheChatOfTheTranscript not
		and: [ self isPendingAfter: (self lastAgentTurnIn: aChat) ])
		ifFalse: [ ^ pendingTurn := nil ].
	aRun := source chatRun.
	(pendingTurn notNil
		and: [ pendingTurn chat == aChat
				and: [ pendingTurn promptTime = aRun askedAt
						and: [ pendingTurn promptText = (aRun latestPrompt ifNil: [ '' ]) ] ] ])
		ifFalse: [ pendingTurn := aChat
					turnOfPrompt: (aRun latestPrompt ifNil: [ '' ])
					at: aRun askedAt ].
	^ pendingTurn
]

{ #category : 'printing' }
GtLWorkSessionChatRun >> printOn: aStream [
	aStream nextPutAll: 'Run of the chat of '.
	conversation
		ifNil: [ aStream nextPutAll: 'the current conversation' ]
		ifNotNil: [ aStream nextPutAll: (conversation conversationId ifNil: [ 'a conversation' ]) ]
]

{ #category : 'updating' }
GtLWorkSessionChatRun >> refreshFacts [
	"Takes what the extras of a call depend on again (extrasFacts: the MCP servers the runs gave the agent, which servers the agent image serves); a new version when they changed, so the chat's element binds its rows again. Answers whether they changed."

	| theFacts |
	theFacts := self extrasFactsNow.
	theFacts = extrasFacts ifTrue: [ ^ false ].
	extrasFacts := theFacts.
	version := version + 1.
	^ true
]

{ #category : 'initialization' }
GtLWorkSessionChatRun >> setSource: aChatSource conversation: aConversation [
	source := aChatSource.
	conversation := aConversation.
	extrasFacts := self extrasFactsNow.
	version := 0
]

{ #category : 'accessing' }
GtLWorkSessionChatRun >> source [
	"Who tells me the conversation and the facts of its run (a GtLWorkSessionChatSource)."

	^ source
]

{ #category : 'accessing' }
GtLWorkSessionChatRun >> startTextOf: aTurn [
	"What started aTurn, as the now text says it: its prompt's first line, or that a background task finished when its notification started it (GtLSessionChatTurn>>#trigger); nil when neither is known."

	aTurn ifNil: [ ^ nil ].
	aTurn shownPromptText
		ifNotEmpty: [ :aText | ^ 'prompt: ' , (GtLAgentAnswer firstLineOf: aText) ].
	^ aTurn trigger ifNotNil: [ 'a background task finished' ]
]

{ #category : 'accessing' }
GtLWorkSessionChatRun >> stateOf: aTurn in: aChat [
	"What aTurn says of its answer, the same in every view of the work session (the Chat, the condensed chat, the Timeline, the summaries): while the agent works on it, that it works or waits for the user's permission; for the turn of a prompt the transcript does not show yet (pendingTurnIn:, asked here, so that a state never depends on an earlier ask), that it is not in the file yet; a local command is one, whatever else came in its second; a turn the user interrupted, as the file says or a run noted (an ACP cancel: isInterrupted:), is interrupted; for the last turn of the agent in the file, how the file or a run says it ended, or that it did not end; else what the file says (GtLSessionChatTurn>>#storedState)."

	| aStored |
	aTurn == (self workingTurnIn: aChat)
		ifTrue: [ ^ self stateOfWorkingTurn: aTurn in: aChat ].
	(aTurn chat == aChat and: [ aTurn == (self pendingTurnIn: aChat) ])
		ifTrue: [ ^ GtLSessionChatTurnState notInTheFileYet: source chatNoAnswerText ].
	aStored := aTurn storedState.
	aStored kind = #localCommand ifTrue: [ ^ aStored ].
	(self isInterrupted: aTurn) ifTrue: [ ^ GtLSessionChatTurnState interrupted ].
	aTurn == (self lastAgentTurnIn: aChat)
		ifTrue: [ ^ self stateOfLastFileTurn: aTurn ].
	^ aStored
]

{ #category : 'accessing' }
GtLWorkSessionChatRun >> stateOfLastFileTurn: aTurn [
	"The last turn of the agent in the file: what its file says when that ends it (a turn end, an interrupt, a local command); else ended when its conversation says so (GtLAgentConversation>>#endReasonOf:, the one rule the Last answer follows too: the run's next prompt follows it, a Stop hook, an ACP end of turn), with the answer the file shows, or, when the run reported an answer for it that the file does not show yet, that answer (hasAnAnswerNotInTheFileFor:), as the Last answer shows it; else it did not end, also when it has a text, as the agent may still write."

	| aStored aReason |
	aStored := aTurn storedState.
	(#(#answered #noAnswer) includes: aStored kind) ifFalse: [ ^ aStored ].
	aTurn turnEnd ifNotNil: [ ^ aStored ].
	aReason := self endReasonOf: aTurn.
	aReason
		ifNil: [ ^ GtLSessionChatTurnState
				notEnded: self noAnswerText
				reason: 'nothing says that the agent ended the last turn: ' , self agentText ].
	(aStored kind = #noAnswer and: [ self hasAnAnswerNotInTheFileFor: aTurn ])
		ifTrue: [ ^ GtLSessionChatTurnState
				kind: #notInTheFileYet
				text: self answerNotInTheFileText
				reason: aReason ].
	^ GtLSessionChatTurnState
		kind: aStored kind
		text: aStored text
		reason: aReason
]

{ #category : 'private' }
GtLWorkSessionChatRun >> stateOfWorkingTurn: aTurn in: aChat [
	| aReason |
	aReason := aTurn == pendingTurn
			ifTrue: [ 'pending: the run was asked after the last turn of the transcript' ]
			ifFalse: [ 'the agent works: this is the last turn of the transcript' ].
	^ source chatIsWaitingForPermission
		ifTrue: [ GtLSessionChatTurnState waitingForPermission: aReason until: source chatNow ]
		ifFalse: [ GtLSessionChatTurnState working: aReason until: source chatNow ]
]

{ #category : 'accessing' }
GtLWorkSessionChatRun >> text: aString startedBy: aTurn [
	"aString, what aTurn's state says, with what started aTurn when that is known (startTextOf:): the now text of a turn without an answer."

	^ (self startTextOf: aTurn)
		ifNil: [ aString ]
		ifNotNil: [ :aStart | aString , ' (' , aStart , ')' ]
]

{ #category : 'accessing' }
GtLWorkSessionChatRun >> turnsTextIn: aChat [
	"How many turns aChat shows and in which states, as '3 turns: 2 answered, 1 working': each state by its kind."

	| theTurns theCounts |
	theTurns := aChat shownTurns.
	theCounts := OrderedDictionary new.
	theTurns
		do: [ :each | 
			| aKind |
			aKind := (self stateOf: each in: aChat) kind.
			theCounts at: aKind put: (theCounts at: aKind ifAbsent: [ 0 ]) + 1 ].
	^ String
		streamContents: [ :aStream | 
			aStream
				print: theTurns size;
				nextPutAll: (' turn' asPluralBasedOn: theTurns size).
			theCounts keys
				doWithIndex: [ :aKind :anIndex | 
					aStream
						nextPutAll: (anIndex = 1 ifTrue: [ ': ' ] ifFalse: [ ', ' ]);
						print: (theCounts at: aKind);
						space;
						nextPutAll: aKind ] ]
]

{ #category : 'accessing' }
GtLWorkSessionChatRun >> version [
	"Changes when what the extras of a call depend on changed (refreshFacts)."

	^ version
]

{ #category : 'accessing' }
GtLWorkSessionChatRun >> workingTurnIn: aChat [
	"The turn the agent works on, while it is in the middle of one of my conversation: the turn of a prompt the transcript does not show yet (pendingTurnIn:), else the last turn of the agent in the file unless the user interrupted it; nil while the agent does not work, and in the chat of an earlier conversation."

	| aTurn |
	(self isOfTheCurrentConversation and: [ source chatIsAgentWorking ])
		ifFalse: [ ^ nil ].
	(self pendingTurnIn: aChat) ifNotNil: [ :aPendingTurn | ^ aPendingTurn ].
	aTurn := self lastAgentTurnIn: aChat.
	^ (aTurn notNil and: [ self isInterrupted: aTurn ])
		ifTrue: [ nil ]
		ifFalse: [ aTurn ]
]
