"
I am one launch of the agent for a conversation, from the pending run before the agent starts to its end.

I record what the run was started with: its launch id, run mode, agent process, prompt, agent settings and its MCP servers ({{gtClass:GtLRunMcpServers}}), as my Launch view shows. I also record how the launch went ({{gtClass:GtLLaunchOutcome}}) and when and why the run ended. {{gtClass:GtLPrepareLaunchAction}} adds me before anything starts. A run still pending when its operation ends is recorded as failed, or as cancelled when the operation was cancelled.

While I run, the agent's hook records and an ACP session's prompts and turn ends reach me as events ({{gtClass:GtLAgentEvent}}, {{gtMethod:GtLAgentRun>>#consume:}}). From them I know my latest prompt, the answer the agent reported and when it last ended a turn. My conversation uses these before the transcript shows them: to say that a turn ended ({{gtMethod:GtLAgentRun>>#endReportOf:}}), to give an answer that is newer than the transcript's ({{gtMethod:GtLAgentRun>>#answersAfter:}}), and to say whether a turn of the chat is the one of my latest prompt ({{gtMethod:GtLAgentRun>>#isTurnOfLatestPrompt:}}). An ACP session's transcript does not say that the user cancelled a prompt: I note the cancel of its turn ({{gtMethod:GtLAgentRun>>#noteCancelOf:}}), in memory only, and the conversation says that the turn was interrupted ({{gtMethod:GtLAgentConversation>>#isInterrupted:}}).

The work session's session.json keeps me ({{gtMethod:GtLAgentRun>>#writtenDictionary}}), with my latest event only. A run read back works from that event and from the answer and the last turn end it kept. When Claude Code starts a new conversation in the same process (after /clear), I go on in that conversation as a copy of myself without the prompt and answer of the one before ({{gtMethod:GtLAgentRun>>#continuationAfter:}}).
"
Class {
	#name : 'GtLAgentRun',
	#superclass : 'Object',
	#traits : 'TGtLKeepsUnknownKeys',
	#classTraits : 'TGtLKeepsUnknownKeys classTrait',
	#instVars : [
		'launchId',
		'runModeName',
		'identity',
		'prompt',
		'startedAt',
		'endedAt',
		'endReason',
		'outcome',
		'agentVersion',
		'events',
		'startedBy',
		'latestEvent',
		'eventAnswer',
		'cancelledPromptTimes',
		'pendingCancelAskedAt',
		'latestTurnEndAt',
		'wentOnAt',
		'agentSettings',
		'mcpServers',
		'unknownKeys'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'instance creation' }
GtLAgentRun class >> fromDictionary: aDictionary [
	^ self new readFrom: aDictionary
]

{ #category : 'accessing' }
GtLAgentRun >> agentSettings [
	"The spec dictionary of the agent kind's settings the run started with, Claude Code's or Codex's (GtLWorkSession>>#runAgentSettings reads it with the kind's settings class); nil when the run said none."

	^ agentSettings
]

{ #category : 'accessing' }
GtLAgentRun >> agentSettings: aDictionary [
	agentSettings := aDictionary
]

{ #category : 'accessing' }
GtLAgentRun >> agentVersion [
	^ agentVersion
]

{ #category : 'accessing' }
GtLAgentRun >> agentVersion: aString [
	agentVersion := aString
]

{ #category : 'events' }
GtLAgentRun >> answerEvent [
	"The latest event that carried an answer (a Stop hook, an ACP turn end), or nil. A run read back keeps only its latest event, without its answer: when that event ended a turn and I keep an answer, it is the answer's event."

	self events
		ifEmpty: [ ^ (eventAnswer notNil
				and: [ latestEvent notNil and: [ latestEvent isTurnEnd ] ])
				ifTrue: [ latestEvent ] ].
	^ self events reversed detect: [ :each | each answer notNil ] ifNone: [ nil ]
]

{ #category : 'gt-extensions' }
GtLAgentRun >> answerText [
	^ self eventAnswer ifNil: [ '' ]
]

{ #category : 'testing' }
GtLAgentRun >> answersAfter: aTurnOrNil [
	"Whether my answer (eventAnswer) is newer than aTurnOrNil, the last turn of the chat the agent ended with an answer: it answers a prompt I was given after aTurnOrNil's, or aTurnOrNil does not end with it yet and its event came at or after aTurnOrNil's last item."

	eventAnswer isEmptyOrNil ifTrue: [ ^ false ].
	aTurnOrNil ifNil: [ ^ true ].
	self isAnsweredSinceAsked ifFalse: [ ^ false ].
	(self wasAskedAfter: aTurnOrNil) ifTrue: [ ^ true ].
	(self turn: aTurnOrNil endsWithText: eventAnswer) ifTrue: [ ^ false ].
	^ self
		isLastTimeOf: aTurnOrNil
		notAfter: (self answerEvent ifNotNil: [ :anEvent | anEvent time ])
]

{ #category : 'converting' }
GtLAgentRun >> asDictionary [
	^ self withUnknownKeys: self writtenDictionary
]

{ #category : 'accessing' }
GtLAgentRun >> askedAt [
	"When I was last asked: my start, or a later prompt (a #prompted event)."

	^ (self knownEvents reversed
		detect: [ :each | each isPrompted and: [ each time notNil ] ]
		ifNone: [ nil ])
		ifNil: [ startedAt ]
		ifNotNil: [ :anEvent | startedAt ifNil: [ anEvent time ] ifNotNil: [ anEvent time max: startedAt ] ]
]

{ #category : 'outcome' }
GtLAgentRun >> cancelAt: aStepLabel [
	outcome := GtLLaunchOutcome cancelledAt: aStepLabel
]

{ #category : 'private - turns' }
GtLAgentRun >> cancelledPromptTimes [
	"The seconds of the prompts the user cancelled in an ACP session (noteCancelOf:), kept while the workbench image runs, as the transcript keeps no trace of them."

	^ cancelledPromptTimes ifNil: [ cancelledPromptTimes := Set new ]
]

{ #category : 'events' }
GtLAgentRun >> consume: anAgentEvent [
	"An end is recorded once: a later end event, such as the SessionEnd of an adapter closed after a continue, is kept as an event only."

	self events add: anAgentEvent.
	latestEvent := anAgentEvent.
	anAgentEvent answer ifNotNil: [ :anAnswer | eventAnswer := anAnswer ].
	(anAgentEvent isEnd and: [ self hasEnded not ])
		ifTrue: [ endedAt := anAgentEvent time.
			endReason := anAgentEvent detail ifNil: [ 'the agent reported its end' ] ]
]

{ #category : 'accessing' }
GtLAgentRun >> continuationAfter: aStartEvent [
	"The run as it goes on in a new conversation the agent started (aStartEvent): the same launch, process and settings, without the prompt, the answer, the turn ends and the end of the conversation before; it went on at aStartEvent's time."

	^ GtLAgentRun
		fromDictionary: (self asDictionary copy
				at: 'prompt' put: nil;
				at: 'lastAnswer' put: nil;
				at: 'latestTurnEndAt' put: nil;
				at: 'endedAt' put: nil;
				at: 'endReason' put: nil;
				at: 'latestEvent' put: aStartEvent asDictionary;
				at: 'wentOnAt'
					put: (aStartEvent time ifNotNil: [ :aTime | aTime printString ]);
				yourself)
]

{ #category : 'outcome' }
GtLAgentRun >> endBecause: aString at: aDateAndTime [
	endedAt := aDateAndTime.
	endReason := aString
]

{ #category : 'accessing' }
GtLAgentRun >> endReason [
	^ endReason
]

{ #category : 'testing' }
GtLAgentRun >> endReportOf: aTurn [
	"Why I report that the agent ended aTurn, a turn of the chat, or nil when I do not; aTurn is not the turn of a prompt I was given after that end: aTurn ends with the answer I reported, or the agent ended a turn at or after aTurn's last item. A run read back from an older session.json without latestTurnEndAt knows the time of its latest event only when that event ended a turn."

	(self isTurnEndedSinceAsked or: [ self wasAskedAfter: aTurn ])
		ifFalse: [ ^ nil ].
	(self turn: aTurn endsWithText: eventAnswer)
		ifTrue: [ ^ 'ended with the answer run ' , launchId asString , ' reported'
				, (self timeTextOf: (self answerEvent ifNotNil: [ :anEvent | anEvent time ])) ].
	(self isLastTimeOf: aTurn notAfter: self latestTurnEndTime)
		ifTrue: [ ^ 'ended by the turn end run ' , launchId asString , ' reported'
				, (self timeTextOf: self latestTurnEndTime) ].
	^ nil
]

{ #category : 'accessing' }
GtLAgentRun >> endedAt [
	^ endedAt
]

{ #category : 'accessing' }
GtLAgentRun >> eventAnswer [
	"The answer the latest agent event that carried one reported (a Stop hook, an ACP turn end); session.json keeps it as lastAnswer."

	^ eventAnswer
]

{ #category : 'events' }
GtLAgentRun >> events [
	^ events ifNil: [ events := OrderedCollection new ]
]

{ #category : 'outcome' }
GtLAgentRun >> failAt: aStepLabel because: aString [
	outcome := GtLLaunchOutcome failed: aString at: aStepLabel
]

{ #category : 'accessing' }
GtLAgentRun >> failedStep [
	^ outcome ifNotNil: [ outcome step ]
]

{ #category : 'accessing' }
GtLAgentRun >> failedStep: aStepLabel [
	outcome := outcome atStep: aStepLabel
]

{ #category : 'events' }
GtLAgentRun >> goesOnAfter: aStartEvent [
	"The agent came back to my conversation in the same run (aStartEvent): I go on from its time, and the end the switch to another conversation gave me no longer holds."

	endedAt := nil.
	endReason := nil.
	wentOnAt := aStartEvent time.
	self consume: aStartEvent
]

{ #category : 'views' }
GtLAgentRun >> gtActionsDropdownFor: anAction [
	<gtAction>
	^ anAction dropdown
		tooltip: 'Run actions: copy its prompt or its last answer, inspect its events';
		icon: BrGlamorousVectorIcons hamburger;
		id: #'run-actions';
		priority: 5;
		menuItemsForObject: self fromTarget: GtLAgentRunActionTarget
]

{ #category : 'views' }
GtLAgentRun >> gtAskedAndAnsweredFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Asked and answered';
		priority: 25;
		question: 'Was this run given a prompt, when was it last asked and with which prompt, did the agent end a turn or answer since, and which prompts did the user cancel?';
		items: [ {'Given a prompt' -> self isAsked.
				'Last asked at' -> self askedAt.
				'Latest prompt' -> self latestPrompt.
				'Turn ended since asked' -> self isTurnEndedSinceAsked.
				'Answered since asked' -> self isAnsweredSinceAsked.
				'Latest turn end' -> self latestTurnEndTime.
				'Answer reported' -> eventAnswer.
				'Answer event' -> self answerEvent.
				'Cancelled prompts'
					-> (cancelledPromptTimes isEmptyOrNil
							ifFalse: [ (cancelledPromptTimes asSortedCollection
									collect: [ :each | DateAndTime fromUnixTime: each ]) asArray ])} ];
		column: 'Property'
			text: [ :each | each key ]
			width: 170;
		column: 'Value'
			text: [ :each | (each value ifNil: [ '' ]) gtDisplayString ifEmpty: [ '—' ] ];
		send: [ :each | each value ]
]

{ #category : 'views' }
GtLAgentRun >> gtCopyLastAnswerActionFor: anAction [
	<gtAction>
	^ anAction button
		target: GtLAgentRunActionTarget;
		label: 'Copy the last answer';
		id: #'run-copy-answer';
		priority: 11;
		menuItemGroup: BrMenuItemGroupConfiguration editing;
		menuDisable: [ self answerText isEmptyOrNil ];
		menuItemPreview: [ self answerText isEmptyOrNil
				ifTrue: [ 'no answer yet' ]
				ifFalse: [ self answerText ] ];
		action: [ Clipboard clipboardText: self answerText ]
]

{ #category : 'views' }
GtLAgentRun >> gtCopyPromptActionFor: anAction [
	<gtAction>
	^ anAction button
		target: GtLAgentRunActionTarget;
		label: 'Copy the prompt';
		id: #'run-copy-prompt';
		priority: 10;
		menuItemGroup: BrMenuItemGroupConfiguration editing;
		menuDisable: [ prompt isEmptyOrNil ];
		menuItemPreview: [ prompt isEmptyOrNil ifTrue: [ 'no prompt' ] ifFalse: [ prompt ] ];
		action: [ Clipboard clipboardText: prompt ]
]

{ #category : 'gt-extensions' }
GtLAgentRun >> gtEventsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Events';
		priority: 10;
		question: 'What did the agent of this run report through its hooks, and when?';
		items: [ self events reversed ];
		column: 'Time'
			text: [ :each | each time ifNil: [ '' ] ]
			width: 230;
		column: 'Kind'
			text: [ :each | each kind ]
			width: 120;
		column: 'Detail'
			text: [ :each | each detail ifNil: [ each answer ifNil: [ '' ] ] ]
]

{ #category : 'views' }
GtLAgentRun >> gtInspectEventsActionFor: anAction [
	<gtAction>
	^ anAction button
		target: GtLAgentRunActionTarget;
		label: 'Inspect the events';
		id: #'run-events';
		priority: 12;
		menuItemGroup: BrMenuItemGroupConfiguration inspection;
		menuDisable: [ events isEmptyOrNil ];
		menuItemPreview: [ (events ifNil: [ #() ]) size printString , ' events' ];
		action: [ :anElement | anElement phlow spawnObject: events ]
]

{ #category : 'views' }
GtLAgentRun >> gtLaunchFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Launch';
		priority: 4;
		question: 'How was this run launched: in which mode, with which prompt, settings, agent version, process and MCP servers?';
		items: [ {'Launch' -> launchId.
				'Mode' -> runModeName.
				'Prompt' -> prompt.
				'Agent settings' -> agentSettings.
				'Agent version' -> agentVersion.
				'Process' -> identity.
				'MCP servers' -> mcpServers} ];
		column: 'What'
			text: [ :each | each key ]
			width: 110;
		column: 'Value' text: [ :each | GtLViewText of: each value ];
		send: [ :each | each value ]
]

{ #category : 'views' }
GtLAgentRun >> gtMcpServersFor: aView [
	<gtView>
	^ aView forward
		title: 'MCP servers';
		priority: 6;
		object: [ mcpServers ];
		view: #gtServersFor:
]

{ #category : 'views' }
GtLAgentRun >> gtOutcomeFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Outcome';
		priority: 5;
		question: 'Did this run start, and if not, why and at which step; when and why did it end?';
		items: [ {'Outcome' -> (outcome ifNil: [ 'pending' ] ifNotNil: [ outcome kind ]).
				'Reason' -> (outcome ifNotNil: [ outcome message ]).
				'At step' -> self failedStep.
				'Process' -> identity.
				'Started' -> startedAt.
				'Started by' -> startedBy.
				'Ended' -> endedAt.
				'End reason' -> endReason.
				'Events' -> self events size} ];
		column: 'What'
			text: [ :each | each key ]
			width: 100;
		column: 'Value' text: [ :each | each value ifNil: [ '' ] ];
		send: [ :each | each value ]
]

{ #category : 'testing' }
GtLAgentRun >> hasCancelled: aTurn [
	"Whether the user cancelled the prompt of aTurn, a turn of the chat, as I noted it (noteCancelOf:)."

	cancelledPromptTimes isEmptyOrNil ifTrue: [ ^ false ].
	^ (self startTimeOf: aTurn)
		ifNil: [ false ]
		ifNotNil: [ :aTime | cancelledPromptTimes includes: aTime asUnixTime ]
]

{ #category : 'testing' }
GtLAgentRun >> hasEnded [
	^ endedAt notNil
]

{ #category : 'testing' }
GtLAgentRun >> hasFailed [
	^ outcome notNil and: [ outcome isFailed ]
]

{ #category : 'testing' }
GtLAgentRun >> hasPrompt [
	^ (prompt ifNil: [ '' ]) trimBoth notEmpty

]

{ #category : 'accessing' }
GtLAgentRun >> identity [
	^ identity
]

{ #category : 'accessing' }
GtLAgentRun >> identity: aProcessIdentity [
	identity := aProcessIdentity
]

{ #category : 'initialization' }
GtLAgentRun >> initialize [
	super initialize.
	mcpServers := GtLRunMcpServers new
]

{ #category : 'testing' }
GtLAgentRun >> isAnsweredSinceAsked [
	"Whether an event with an answer came after my latest #prompted event; false without an answer. A run read back keeps only its latest event: without a #prompted one, its answer is its latest."

	| theEvents |
	eventAnswer ifNil: [ ^ false ].
	theEvents := self knownEvents asArray.
	^ (theEvents indexOf: self answerEvent)
		>= (theEvents findLast: [ :each | each isPrompted ])
]

{ #category : 'testing' }
GtLAgentRun >> isAsked [
	"Whether I was given a prompt: at my start or later (a #prompted event)."

	^ self hasPrompt
		or: [ self knownEvents anySatisfy: [ :each | each isPrompted ] ]
]

{ #category : 'private - turns' }
GtLAgentRun >> isLastTimeOf: aTurn notAfter: aDateAndTime [
	"Whether the last item of aTurn came at or before aDateAndTime's second: hook times name only their second."

	^ aDateAndTime notNil
		and: [ aTurn lastTime notNil
				and: [ aTurn lastTime asUnixTime <= aDateAndTime asUnixTime ] ]
]

{ #category : 'testing' }
GtLAgentRun >> isPending [
	"A run is pending until it has an outcome."

	^ outcome isNil
]

{ #category : 'testing' }
GtLAgentRun >> isStarted [
	^ outcome notNil and: [ outcome isStarted ]
]

{ #category : 'testing' }
GtLAgentRun >> isTurnEndedSinceAsked [
	"Whether the agent ended a turn after my latest #prompted event; false when it ended none."

	| theEvents anEndIndex |
	theEvents := self knownEvents asArray.
	anEndIndex := theEvents findLast: [ :each | each isTurnEnd ].
	^ anEndIndex > 0
		and: [ anEndIndex > (theEvents findLast: [ :each | each isPrompted ]) ]
]

{ #category : 'testing' }
GtLAgentRun >> isTurnOfLatestPrompt: aTurn [
	"Whether aTurn, a turn of the chat, is the turn of the prompt I was last asked or came after it: it started then or later (its prompt; for a turn a background task's notification started, that notification), or its prompt came up to a second before with the text of that prompt (an agent stamps its prompt record a moment before the hook names its record file). The turn before the first prompt, which has the time of its first record, is not."

	| anAskedAt aStart |
	aStart := self startTimeOf: aTurn.
	aStart ifNil: [ ^ false ].
	anAskedAt := self askedAt.
	anAskedAt ifNil: [ ^ true ].
	aStart asUnixTime < anAskedAt asUnixTime ifFalse: [ ^ true ].
	^ aTurn promptTime notNil
		and: [ self latestPrompt notNil
				and: [ aTurn promptText trimBoth = self latestPrompt trimBoth
						and: [ aStart asUnixTime >= (anAskedAt - 1 second) asUnixTime ] ] ]
]

{ #category : 'private - events' }
GtLAgentRun >> knownEvents [
	"My events; a run read back from session.json keeps none but its latest event."

	^ self events
		ifEmpty: [ latestEvent ifNil: [ #() ] ifNotNil: [ {latestEvent} ] ]
]

{ #category : 'events' }
GtLAgentRun >> latestEvent [
	^ latestEvent
]

{ #category : 'accessing' }
GtLAgentRun >> latestEvent: anAgentEvent [
	latestEvent := anAgentEvent
]

{ #category : 'accessing' }
GtLAgentRun >> latestPrompt [
	"The text of my latest prompt: a #prompted event's, or the one I started with; nil when a #prompted event does not say it."

	^ (self knownEvents reversed
		detect: [ :each | each isPrompted ]
		ifNone: [ nil ]) ifNil: [ prompt ] ifNotNil: [ :anEvent | anEvent promptText ]
]

{ #category : 'accessing' }
GtLAgentRun >> latestStartTime [
	"When my agent last started in my conversation: when it went on in it after it was in another conversation of the same run (wentOnAt), else my start."

	^ wentOnAt ifNil: [ startedAt ]
]

{ #category : 'events' }
GtLAgentRun >> latestTurnEndTime [
	"When the agent last ended a turn of mine (a Stop hook, an ACP end of turn), or nil; session.json keeps it as latestTurnEndAt."

	^ (self knownEvents reversed
		detect: [ :each | each isTurnEnd and: [ each time notNil ] ]
		ifNone: [ nil ])
		ifNil: [ latestTurnEndAt ]
		ifNotNil: [ :anEvent | anEvent time ]
]

{ #category : 'accessing' }
GtLAgentRun >> launchId [
	^ launchId
]

{ #category : 'accessing' }
GtLAgentRun >> launchId: aString [
	launchId := aString
]

{ #category : 'accessing' }
GtLAgentRun >> mcpServers [
	"The MCP servers the run gave the agent and those of the agent's own configuration (GtLRunMcpServers)."

	^ mcpServers
]

{ #category : 'printing' }
GtLAgentRun >> mcpText [
	^ mcpServers text
]

{ #category : 'merging' }
GtLAgentRun >> mergeFrom: aDiskDictionary base: aBaseDictionary [
	"Per key of my dictionary: the value on disk wins unless this object changed it since it read aBaseDictionary."

	| theMine theKeys |
	theMine := self asDictionary.
	theKeys := GtLPersistedMerge
			keysWhereDisk: aDiskDictionary
			changedOver: aBaseDictionary
			mine: theMine.
	theKeys ifEmpty: [ ^ self ].
	theKeys
		do: [ :aKey | theMine at: aKey put: (aDiskDictionary at: aKey ifAbsent: [ nil ]) ].
	self readFrom: theMine
]

{ #category : 'events' }
GtLAgentRun >> moveSameSecondTurnEndAfterItsPromptIn: theTurns [
	"Hook records of one second are ordered with the end of a turn before a prompt (GtLAgentKind>>#sameSecondRecordOrder). When my latest prompt and the turn end before it share a second, that end's answer says which turn it ended: the turn of that prompt (the last of theTurns, the agent's turns of the chat) ends with it, and the turn before does not, so the whole turn fell within that second and the end came after the prompt. Then I move it there and answer true; else I change nothing and answer false."

	| theEvents anEnd aPrompt aTurn |
	theEvents := self events.
	(theEvents size >= 2 and: [ theTurns notEmpty ]) ifFalse: [ ^ false ].
	anEnd := theEvents at: theEvents size - 1.
	aPrompt := theEvents last.
	(anEnd isTurnEnd
		and: [ aPrompt isPrompted
				and: [ anEnd answer notNil
						and: [ anEnd time notNil
								and: [ aPrompt time notNil and: [ anEnd time asUnixTime = aPrompt time asUnixTime ] ] ] ] ])
		ifFalse: [ ^ false ].
	aTurn := theTurns last.
	((self isTurnOfLatestPrompt: aTurn)
		and: [ self turn: aTurn endsWithText: anEnd answer ]) ifFalse: [ ^ false ].
	(theTurns size > 1
		and: [ self turn: (theTurns at: theTurns size - 1) endsWithText: anEnd answer ])
		ifTrue: [ ^ false ].
	theEvents
		removeLast;
		removeLast;
		add: aPrompt;
		add: anEnd.
	latestEvent := anEnd.
	^ true
]

{ #category : 'events' }
GtLAgentRun >> noteCancelOf: aTurn [
	"The user cancelled the prompt of aTurn, a turn of the chat, in an ACP session, whose transcript does not say so: I keep its prompt's second, so that every view says it was interrupted (hasCancelled:)."

	(self startTimeOf: aTurn)
		ifNotNil: [ :aTime | self cancelledPromptTimes add: aTime asUnixTime ]
]

{ #category : 'accessing' }
GtLAgentRun >> noteCancelOfLatestPromptIn: aConversation chat: aChat [
	"The user cancelled my latest prompt: the last turn of aChat, the chat of aConversation, that the agent worked on is interrupted when it is the turn of that prompt (noteCancelOf:). Under aChat's lock."

	pendingCancelAskedAt := nil.
	(aConversation lastAgentTurnIn: aChat)
		ifNotNil: [ :aTurn | (self isTurnOfLatestPrompt: aTurn) ifTrue: [ self noteCancelOf: aTurn ] ]
]

{ #category : 'accessing' }
GtLAgentRun >> noteFailedStepIfUnknown: aStepLabel [
	(self hasFailed and: [ self failedStep isNil ])
		ifTrue: [ self failedStep: aStepLabel ]
]

{ #category : 'accessing' }
GtLAgentRun >> notePendingCancel [
	"The user cancelled my latest prompt while the chat of its conversation was not made: I keep when I was asked, so that the cancel is noted once the chat is made (notePendingCancelIn:chat:), if I was not asked again by then."

	pendingCancelAskedAt := self askedAt
]

{ #category : 'accessing' }
GtLAgentRun >> notePendingCancelIn: aConversation chat: aChat [
	"aChat, the chat of aConversation, was made: a cancel I kept while it was not (notePendingCancel) is noted, unless I was asked again since. Under aChat's lock."

	pendingCancelAskedAt ifNil: [ ^ self ].
	pendingCancelAskedAt = self askedAt ifFalse: [ ^ pendingCancelAskedAt := nil ].
	self noteCancelOfLatestPromptIn: aConversation chat: aChat
]

{ #category : 'accessing' }
GtLAgentRun >> outcome [
	^ outcome
]

{ #category : 'accessing' }
GtLAgentRun >> outcome: aLaunchOutcome [
	outcome := aLaunchOutcome
]

{ #category : 'gt-extensions' }
GtLAgentRun >> outcomeText [
	^ (outcome ifNil: [ 'pending' ] ifNotNil: [ outcome printString ])
		, (endReason ifNil: [ '' ] ifNotNil: [ :aReason | ', ended: ' , aReason ])
]

{ #category : 'printing' }
GtLAgentRun >> printOn: aStream [
	aStream
		nextPutAll: 'Run ';
		nextPutAll: (launchId ifNil: [ '?' ]);
		nextPutAll: ' ';
		nextPutAll: (outcome ifNil: [ 'pending' ] ifNotNil: [ outcome kind ]);
		nextPutAll: (endedAt ifNil: [ '' ] ifNotNil: [ ', ended' ])
]

{ #category : 'accessing' }
GtLAgentRun >> prompt [
	^ prompt
]

{ #category : 'accessing' }
GtLAgentRun >> prompt: aString [
	prompt := aString
]

{ #category : 'converting' }
GtLAgentRun >> readFrom: aDictionary [
	launchId := aDictionary at: 'launchId' ifAbsent: [ nil ].
	runModeName := aDictionary at: 'runMode' ifAbsent: [ nil ].
	identity := GtLProcessIdentity
			fromDictionary: (aDictionary at: 'identity' ifAbsent: [ nil ]).
	prompt := aDictionary at: 'prompt' ifAbsent: [ nil ].
	mcpServers := GtLRunMcpServers
			fromDictionary: (aDictionary at: 'mcpServers' ifAbsent: [ nil ]).
	startedAt := (aDictionary at: 'startedAt' ifAbsent: [ nil ])
			ifNotNil: [ :aString | DateAndTime fromString: aString ].
	endedAt := (aDictionary at: 'endedAt' ifAbsent: [ nil ])
			ifNotNil: [ :aString | DateAndTime fromString: aString ].
	endReason := aDictionary at: 'endReason' ifAbsent: [ nil ].
	outcome := GtLLaunchOutcome fromRunDictionary: aDictionary.
	startedBy := aDictionary at: 'startedBy' ifAbsent: [ nil ].
	latestEvent := GtLAgentEvent
			fromDictionary: (aDictionary at: 'latestEvent' ifAbsent: [ nil ])
			launchId: launchId.
	eventAnswer := aDictionary at: 'lastAnswer' ifAbsent: [ nil ].
	latestTurnEndAt := (aDictionary at: 'latestTurnEndAt' ifAbsent: [ nil ])
			ifNotNil: [ :aString | DateAndTime fromString: aString ].
	agentVersion := aDictionary at: 'agentVersion' ifAbsent: [ nil ].
	agentSettings := aDictionary at: 'agentSettings' ifAbsent: [ nil ].
	wentOnAt := (aDictionary at: 'wentOnAt' ifAbsent: [ nil ])
			ifNotNil: [ :aString | DateAndTime fromString: aString ].
	self keepUnknownKeysOf: aDictionary
]

{ #category : 'accessing' }
GtLAgentRun >> runModeName [
	"The json type of the run mode the run started in (terminal, acp, ...)."

	^ runModeName
]

{ #category : 'accessing' }
GtLAgentRun >> runModeName: aString [
	runModeName := aString
]

{ #category : 'private - turns' }
GtLAgentRun >> startTimeOf: aTurn [
	"When aTurn started, compared with my prompts: its prompt's time, else the time of the background task's notification that started it; nil for the turn before the first prompt."

	aTurn promptTime ifNotNil: [ :aTime | ^ aTime ].
	^ aTurn trigger ifNotNil: [ :aNotification | aNotification time ]
]

{ #category : 'accessing' }
GtLAgentRun >> startedAt [
	^ startedAt
]

{ #category : 'accessing' }
GtLAgentRun >> startedAt: aDateAndTime [
	startedAt := aDateAndTime
]

{ #category : 'accessing' }
GtLAgentRun >> startedBy [
	"#workbenchImage for a run this workbench launched; a run started outside is not in the descriptor."

	^ startedBy
]

{ #category : 'accessing' }
GtLAgentRun >> startedBy: aSymbol [
	startedBy := aSymbol
]

{ #category : 'printing' }
GtLAgentRun >> timeTextOf: aDateAndTimeOrNil [
	^ aDateAndTimeOrNil
		ifNil: [ '' ]
		ifNotNil: [ ' at ' , aDateAndTimeOrNil asLocal asTime print24 ]
]

{ #category : 'gt-extensions' }
GtLAgentRun >> treeChildren [
	^ #()
]

{ #category : 'private - turns' }
GtLAgentRun >> turn: aTurn endsWithText: aString [
	"Whether the last answer aTurn shows is aString, an answer a turn-end event reported; compared as plain text, so that its Markdown marks do not matter."

	| theAnswers |
	aString ifNil: [ ^ false ].
	theAnswers := aTurn shownAnswers.
	theAnswers ifEmpty: [ ^ false ].
	^ (GtLAgentAnswer plainTextOf: (theAnswers last text ifNil: [ '' ]))
		= (GtLAgentAnswer plainTextOf: aString)
]

{ #category : 'testing' }
GtLAgentRun >> waitsForAPromptAfterStart [
	"Whether my agent waits for a prompt when its latest event is a start: I was given none, or the agent ended a turn or its conversation after my latest prompt and then came back to my conversation (/resume). A run read back from session.json keeps its latest event only: it waits when it went on in my conversation after the agent was in another (wentOnAt) and it knows a turn end; any other start, such as a compact during a turn, leaves it working."

	| theEvents anEndIndex |
	self hasPrompt ifFalse: [ ^ true ].
	self events ifEmpty: [ ^ wentOnAt notNil and: [ latestTurnEndAt notNil ] ].
	theEvents := self events asArray.
	anEndIndex := theEvents
			findLast: [ :each | each isTurnEnd or: [ each isConversationEnd ] ].
	^ anEndIndex > (theEvents findLast: [ :each | each isPrompted ])
]

{ #category : 'testing' }
GtLAgentRun >> wasAskedAfter: aTurn [
	"Whether aTurn is an earlier turn than the one of the prompt I was last asked."

	^ self askedAt notNil and: [ (self isTurnOfLatestPrompt: aTurn) not ]
]

{ #category : 'converting' }
GtLAgentRun >> writtenDictionary [
	"Everything the workbench image must remember after a restart: the outcome, the latest agent event (turn state), the last answer and when the agent last ended a turn, the end, who started the run and when it went on in its conversation after the agent was in another (wentOnAt), and its MCP servers (GtLRunMcpServers>>#asDictionary). Every key is written, nil or not, so each key read is a key written."

	| aDictionary |
	aDictionary := OrderedDictionary new
			at: 'launchId' put: launchId;
			at: 'runMode' put: runModeName;
			at: 'identity' put: (identity ifNotNil: [ identity asDictionary ]);
			at: 'prompt' put: prompt;
			at: 'startedAt' put: (startedAt ifNotNil: [ startedAt printString ]);
			at: 'startedBy' put: startedBy;
			at: 'wentOnAt' put: (wentOnAt ifNotNil: [ wentOnAt printString ]);
			at: 'endedAt' put: (endedAt ifNotNil: [ endedAt printString ]);
			at: 'endReason' put: endReason;
			yourself.
	outcome
		ifNil: [ aDictionary
				at: 'outcome' put: nil;
				at: 'outcomeReason' put: nil;
				at: 'failedStep' put: nil ]
		ifNotNil: [ outcome addTo: aDictionary ].
	^ aDictionary
		at: 'agentSettings' put: agentSettings;
		at: 'latestEvent' put: (latestEvent ifNotNil: [ latestEvent asDictionary ]);
		at: 'lastAnswer' put: eventAnswer;
		at: 'latestTurnEndAt'
			put: (self latestTurnEndTime ifNotNil: [ :aTime | aTime printString ]);
		at: 'agentVersion' put: agentVersion;
		at: 'mcpServers' put: mcpServers asDictionary;
		yourself
]
