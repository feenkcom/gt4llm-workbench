"
I am the chat of one conversation: its turns as the Chat shows them, the turn the agent works on, what each turn says of its answer, and the last answer.

I am the one model behind the Chat, the Timeline and the Last answer views, so they agree: the full and the condensed chat ({{gtClass:GtLFullChatElement}}, {{gtClass:GtLCondensedChatElement}}) follow my announcer and show what I decide. {{gtMethod:GtLConversationChat>>#stateOf:}} answers a {{gtClass:GtLTurnState}} (working, waiting for your permission, answered, interrupted or no answer) with the reason; {{gtMethod:GtLConversationChat>>#workingTurn}} and {{gtMethod:GtLConversationChat>>#nowText}} say what the agent does now. While the transcript does not show the run's latest prompt yet, the run's pending turn stands for it.

My source gives me the conversation and the facts of its run through a small protocol (chatConversation, chatRun, chatIsAgentWorking, …, subscribeChat:): a work session for its current conversation ({{gtMethod:GtLWorkSession>>#chat}}), or a transcript file alone ({{gtMethod:GtLConversationChat class>>#onTranscript:}}), which has no run, so no turn of it is working. On each change of the source I announce a {{gtClass:GtLConversationChatChanged}} with its aspect, and a {{gtClass:GtLConversationLastAnswerChanged}} only when the last answer's text or turn changed.
"
Class {
	#name : 'GtLConversationChat',
	#superclass : 'Object',
	#instVars : [
		'source',
		'announcer',
		'lastAnswerSignature'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'accessing' }
GtLConversationChat class >> aspectsThatKeepTheLastAnswer [
	"The aspects of a source's change that cannot change the last answer: a change of them computes it not again."

	^ #(#settings #agentSessionProperties #imageToolCall #title #codePolicy #pendingRequests)
]

{ #category : 'instance creation' }
GtLConversationChat class >> on: aChatSource [
	^ self new setSource: aChatSource
]

{ #category : 'instance creation' }
GtLConversationChat class >> onTranscript: aTranscript [
	"A chat of a transcript alone, without a work session or a run: its turns end only as the transcript ends them."

	^ self on: (GtLTranscriptOnlyChatSource transcript: aTranscript)
]

{ #category : 'announcing' }
GtLConversationChat >> announcer [
	^ announcer ifNil: [ announcer := Announcer new ]
]

{ #category : 'accessing' }
GtLConversationChat >> conversation [
	^ source chatConversation
]

{ #category : 'accessing' }
GtLConversationChat >> critical: aBlock [
	"Reads the turns as the monitor does not write them (GtLTranscript>>#critical:)."

	^ self transcript
		ifNil: [ aBlock value ]
		ifNotNil: [ :aTranscript | aTranscript critical: aBlock ]
]

{ #category : 'accessing' }
GtLConversationChat >> emptyText [
	"What the chat says before it has a turn: why there is no agent (its source's chatNoAgentText), or that the transcript is read once the agent writes it."

	^ source chatNoAgentText
		ifNil: [ 'No conversation yet: the transcript is read when the agent writes it.' ]
]

{ #category : 'gt-extensions' }
GtLConversationChat >> gtOverviewFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Overview';
		priority: 5;
		question: 'Which conversation and run does the chat show, from which source, does the agent work, on which turn and why, how many turns in which states, and what is the last answer?';
		items: [ {'Source' -> source.
				'Conversation' -> self conversation.
				'Transcript' -> self transcript.
				'Run' -> source chatRun.
				'Agent works' -> source chatIsAgentWorking.
				'Waits for your permission' -> source chatIsWaitingForPermission.
				'Working turn' -> self workingTurn.
				'Working turn: why'
					-> (self workingTurn ifNotNil: [ :aTurn | (self stateOf: aTurn) reason ]).
				'Turns' -> self turnsText.
				'Last answer' -> self lastAnswer.
				'Now' -> self nowText} ];
		column: 'Property'
			text: [ :each | each key ]
			width: 170;
		column: 'Value'
			text: [ :each | (each value ifNil: [ '' ]) gtDisplayString ifEmpty: [ '—' ] ];
		send: [ :each | each value ]
]

{ #category : 'gt-extensions' }
GtLConversationChat >> gtTurnsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Turns';
		priority: 10;
		question: 'Which turns does the chat show, with the one the agent works on, and what does each say of its answer, and why (stateOf:)?';
		items: [ self turns ];
		column: '#'
			text: [ :each | self turns identityIndexOf: each ]
			width: 35;
		column: 'Prompt'
			text: [ :each | GtLAgentAnswer firstLineOf: each promptTitle ]
			width: 180;
		column: 'State'
			text: [ :each | self stateTextOf: each ]
			width: 150;
		column: 'Why' text: [ :each | (self stateOf: each) reason ];
		send: [ :each | each ]
]

{ #category : 'testing' }
GtLConversationChat >> isPendingTurnOf: aRun after: aTurnOrNil [
	^ aRun notNil
		and: [ aRun isAsked and: [ aTurnOrNil isNil or: [ aRun wasAskedAfter: aTurnOrNil ] ] ]
]

{ #category : 'testing' }
GtLConversationChat >> isTranscriptCaughtUp [
	"Whether the transcript is read up to its end, or there is none to read."

	^ self transcript
		ifNil: [ true ]
		ifNotNil: [ :aTranscript | aTranscript file isNil or: [ aTranscript isCaughtUp ] ]
]

{ #category : 'accessing' }
GtLConversationChat >> lastAnswer [
	"The conversation's last answer (GtLAgentConversation>>#lastAnswer), or nil."

	^ self conversation
		ifNotNil: [ :aConversation | self critical: [ aConversation lastAnswer ] ]
]

{ #category : 'private' }
GtLConversationChat >> lastAnswerSignature [
	^ self lastAnswer
		ifNotNil: [ :anAnswer | 
			{anAnswer text.
				anAnswer turn} ]
]

{ #category : 'private' }
GtLConversationChat >> lastTranscriptTurn [
	^ self
		critical: [ self conversation
				ifNotNil: [ :aConversation | 
					aConversation activity turns
						ifEmpty: [ nil ]
						ifNotEmpty: [ :theTurns | theTurns last ] ] ]
]

{ #category : 'accessing' }
GtLConversationChat >> noticeText [
	"What the Chat says above its turns, or nil: that there is no turn yet (emptyText), or how far it read the transcript while it catches up (readingText)."

	self turns ifEmpty: [ ^ self emptyText ].
	^ self readingText
]

{ #category : 'accessing' }
GtLConversationChat >> nowText [
	"What the agent does now: while it works, the running tool or the prompt of its turn; else its last answer when that answers the latest turn, or, while the transcript is read up to its end, how far (readingText), or what the latest turn says of its answer (stateOf:), with its prompt; the latest turn is the run's latest prompt when the transcript does not show it (pendingTurn)."

	| aTurn |
	source chatIsAgentWorking ifTrue: [ ^ self nowTextWithoutAnswer ].
	aTurn := self turns ifEmpty: [ nil ] ifNotEmpty: [ :theTurns | theTurns last ].
	self lastAnswer
		ifNotNil: [ :anAnswer | 
			(aTurn isNil or: [ anAnswer turn isNil or: [ anAnswer turn == aTurn ] ])
				ifTrue: [ ^ 'answered: ' , (GtLAgentAnswer firstLineOf: anAnswer text) ] ].
	self readingText ifNotNil: [ :aText | ^ aText ].
	(aTurn notNil and: [ aTurn isBeforeFirstPrompt not ])
		ifTrue: [ (self stateOf: aTurn) textOrNil
				ifNotNil: [ :aText | ^ aText , ' (prompt: ' , (GtLAgentAnswer firstLineOf: aTurn promptTitle) , ')' ] ].
	^ self nowTextWithoutAnswer
]

{ #category : 'accessing' }
GtLConversationChat >> nowTextWithoutAnswer [
	"What the agent does now without its answer, for the list's rows: the running tool, the prompt of the turn it works on, or the last prompt. The answer, usually long, is in the Chat and Last answer tabs."

	| anActivity |
	anActivity := self conversation
			ifNotNil: [ :aConversation | aConversation activity ].
	(anActivity notNil and: [ anActivity currentTool notNil ])
		ifTrue: [ ^ anActivity nowText ].
	(self workingTurn ifNotNil: [ :aTurn | aTurn prompt ])
		ifNotNil: [ :aPrompt | ^ 'prompt: ' , (GtLAgentAnswer firstLineOf: aPrompt) ].
	^ anActivity ifNil: [ '' ] ifNotNil: [ anActivity nowText ]
]

{ #category : 'accessing' }
GtLConversationChat >> pendingTurn [
	"The run's turn of its latest prompt while the transcript does not show it (GtLAgentRun>>#pendingTurn): the turn the agent works on, or, once it no longer works, a prompt that got no answer, when the transcript is read up to its end; nil otherwise."

	| aRun |
	aRun := source chatRun.
	(self isPendingTurnOf: aRun after: self lastTranscriptTurn) ifFalse: [ ^ nil ].
	(source chatIsAgentWorking or: [ self isTranscriptCaughtUp ])
		ifFalse: [ ^ nil ].
	^ aRun pendingTurn
]

{ #category : 'printing' }
GtLConversationChat >> printOn: aStream [
	"A conversation without an id yet, as the one of a transcript alone, prints as its source."

	aStream nextPutAll: 'Chat of '.
	self conversation
		ifNil: [ aStream nextPutAll: 'no conversation yet' ]
		ifNotNil: [ :aConversation | 
			aConversation conversationId
				ifNil: [ source printOn: aStream ]
				ifNotNil: [ aConversation printOn: aStream ] ]
]

{ #category : 'accessing' }
GtLConversationChat >> readingText [
	"While a workbench image that read the work session back reads the transcript up to its end, what the Chat says of it; nil otherwise."

	^ self transcript
		ifNotNil: [ :aTranscript | 
			aTranscript isCatchingUp
				ifTrue: [ 'reading the transcript (' , aTranscript readAmountText , ')' ] ]
]

{ #category : 'initialization' }
GtLConversationChat >> setSource: aChatSource [
	source := aChatSource.
	lastAnswerSignature := self lastAnswerSignature.
	aChatSource subscribeChat: self
]

{ #category : 'accessing' }
GtLConversationChat >> source [
	"Who supplies the conversation and the facts of its run (chatConversation, chatRun, chatIsAgentWorking, chatIsWaitingForPermission, chatNoAnswerText, chatNoAgentText, chatAgentText, chatNow, subscribeChat:): a work session, or a GtLTranscriptOnlyChatSource."

	^ source
]

{ #category : 'announcing' }
GtLConversationChat >> sourceChanged: anAnnouncement [
	"The source announced a change (a GtLWorkSessionChanged, a GtLTranscriptRead): the elements hear it with its aspect, and the views of the last answer only when the answer changed, its text or its turn; an aspect that cannot change it (aspectsThatKeepTheLastAnswer) does not compute it."

	| aSignature |
	self announcer
		announce: (GtLConversationChatChanged new
				chat: self;
				aspect: anAnnouncement aspect;
				yourself).
	(self class aspectsThatKeepTheLastAnswer includes: anAnnouncement aspect)
		ifTrue: [ ^ self ].
	aSignature := self lastAnswerSignature.
	aSignature = lastAnswerSignature ifTrue: [ ^ self ].
	lastAnswerSignature := aSignature.
	self announcer
		announce: (GtLConversationLastAnswerChanged new
				chat: self;
				aspect: #lastAnswer;
				yourself)
]

{ #category : 'accessing' }
GtLConversationChat >> stateOf: aTurn [
	"What aTurn says of its answer, the same in the full and the condensed chat (a GtLTurnState): while the agent works on it, that it works or waits for your permission; answered once the agent ended it with a text; else that it has no answer, and why (the user interrupted it, the agent ended it without a text, the transcript does not show its prompt, or it did not end: GtLWorkSessionStatus>>#noAnswerText, with what the agent does)."

	| aWorkingTurn |
	aWorkingTurn := self workingTurn.
	aTurn == aWorkingTurn ifTrue: [ ^ self stateOfWorkingTurn: aTurn ].
	aTurn isInterrupted ifTrue: [ ^ GtLTurnState interrupted ].
	aTurn == self pendingTurn
		ifTrue: [ ^ GtLTurnState notInTheTranscript: source chatNoAnswerText ].
	(self conversation
		ifNotNil: [ :aConversation | self critical: [ aConversation endReasonOf: aTurn ] ])
		ifNotNil: [ :aReason | 
			^ aTurn hasText
				ifTrue: [ GtLTurnState answered: aReason ]
				ifFalse: [ GtLTurnState endedWithoutText: aReason ] ].
	^ GtLTurnState notEnded: source chatNoAnswerText agent: source chatAgentText
]

{ #category : 'private' }
GtLConversationChat >> stateOfWorkingTurn: aTurn [
	| aReason |
	aReason := (self
			critical: [ self conversation activity turns identityIncludes: aTurn ])
			ifTrue: [ 'the agent works: this is the last turn of the transcript' ]
			ifFalse: [ 'pending: the run was asked after the last turn of the transcript' ].
	^ source chatIsWaitingForPermission
		ifTrue: [ GtLTurnState waitingForPermission: aReason ]
		ifFalse: [ GtLTurnState working: aReason until: source chatNow ]
]

{ #category : 'accessing' }
GtLConversationChat >> stateTextOf: aTurn [
	"What the Turns view says of aTurn's answer: answered, or the words of its state (stateOf:)."

	^ (self stateOf: aTurn)
		in: [ :aState | aState isAnswer ifTrue: [ 'answered' ] ifFalse: [ aState text ] ]
]

{ #category : 'accessing' }
GtLConversationChat >> transcript [
	^ self conversation ifNotNil: [ :aConversation | aConversation transcript ]
]

{ #category : 'accessing' }
GtLConversationChat >> turns [
	"The conversation's turns as its transcript shows them, with the run's turn of its latest prompt when the transcript does not show it (pendingTurn)."

	| theTurns aPendingTurn |
	theTurns := self conversation
			ifNil: [ ^ #() ]
			ifNotNil: [ :aConversation | self critical: [ aConversation activity turns asArray ] ].
	aPendingTurn := self pendingTurn.
	(aPendingTurn isNil or: [ theTurns identityIncludes: aPendingTurn ])
		ifTrue: [ ^ theTurns ].
	^ theTurns copyWith: aPendingTurn
]

{ #category : 'accessing' }
GtLConversationChat >> turnsText [
	"How many turns the chat shows and in which states, as '3 turns: 2 answered, 1 working…'."

	| theTurns theCounts |
	theTurns := self turns.
	theCounts := OrderedDictionary new.
	theTurns
		do: [ :each | 
			| aText |
			aText := self stateTextOf: each.
			theCounts at: aText put: (theCounts at: aText ifAbsent: [ 0 ]) + 1 ].
	^ String
		streamContents: [ :aStream | 
			aStream
				print: theTurns size;
				nextPutAll: (' turn' asPluralBasedOn: theTurns size).
			theCounts
				keysAndValuesDo: [ :aText :aCount | 
					aStream
						nextPutAll: (theCounts keys first = aText ifTrue: [ ': ' ] ifFalse: [ ', ' ]);
						print: aCount;
						space;
						nextPutAll: aText ] ]
]

{ #category : 'accessing' }
GtLConversationChat >> workingTurn [
	"The turn the agent works on now, while it is in the middle of one: the last turn, whatever text it already has, unless the user interrupted it, or, while the transcript does not show the run's latest prompt yet, the run's pending turn of that prompt (pendingTurn); nil otherwise."

	| aTurn |
	source chatIsAgentWorking ifFalse: [ ^ nil ].
	self pendingTurn ifNotNil: [ :aPendingTurn | ^ aPendingTurn ].
	aTurn := self lastTranscriptTurn.
	^ (aTurn notNil and: [ aTurn isInterrupted ])
		ifTrue: [ nil ]
		ifFalse: [ aTurn ]
]
