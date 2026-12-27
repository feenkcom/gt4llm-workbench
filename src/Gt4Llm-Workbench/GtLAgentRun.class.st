"
I am one launch of the agent for a conversation, from the pending run before the agent starts to its end.

I record what the run was started with: its launch id, run mode, agent process, prompt, the MCP servers given to the agent and the agent settings. I also record how the launch went ({{gtClass:GtLLaunchOutcome}}) and when and why the run ended. {{gtClass:GtLPrepareLaunchAction}} adds me before anything starts. A run still pending when its operation ends is recorded as failed, or as cancelled when the operation was cancelled.

While I run, the agent's hook records and an ACP session's prompts and turn ends reach me as events ({{gtClass:GtLAgentEvent}}, {{gtMethod:GtLAgentRun>>#consume:}}). From them I know my latest prompt, the answer the agent reported and when it last ended a turn. My conversation uses these before the transcript shows them: to say that a turn ended ({{gtMethod:GtLAgentRun>>#endReportOf:}}), to give an answer that is newer than the transcript's ({{gtMethod:GtLAgentRun>>#answersAfter:}}), and to show the turn of a prompt the transcript does not have yet ({{gtMethod:GtLAgentRun>>#pendingTurn}}).

The work session's session.json keeps me ({{gtMethod:GtLAgentRun>>#writtenDictionary}}), with my latest event only. A run read back works from that event and from the answer and the last turn end it kept. When Claude Code starts a new conversation in the same process (after /clear), I go on in that conversation as a copy of myself without the prompt and answer of the one before ({{gtMethod:GtLAgentRun>>#continuationAfter:}}).
"
Class {
	#name : 'GtLAgentRun',
	#superclass : 'Object',
	#traits : 'TGtLKeepsUnknownKeys',
	#classTraits : 'TGtLKeepsUnknownKeys classTrait',
	#instVars : [
		'launchId',
		'launchModeName',
		'identity',
		'prompt',
		'mcpServiceNames',
		'mcpConfigurationFileName',
		'startedAt',
		'endedAt',
		'endReason',
		'outcome',
		'agentVersion',
		'events',
		'startedBy',
		'latestEvent',
		'claudeSettings',
		'eventAnswer',
		'pendingTurn',
		'latestTurnEndAt',
		'wentOnAt',
		'ownMcpServers',
		'givenMcpServerNames',
		'notStrict'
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
	"Whether my answer (eventAnswer) is newer than aTurnOrNil, the last turn the agent ended with a text: it answers a prompt I was given after aTurnOrNil's, or aTurnOrNil does not end with it yet and its event came at or after aTurnOrNil's last record."

	eventAnswer isEmptyOrNil ifTrue: [ ^ false ].
	aTurnOrNil ifNil: [ ^ true ].
	self isAnsweredSinceAsked ifFalse: [ ^ false ].
	(self wasAskedAfter: aTurnOrNil) ifTrue: [ ^ true ].
	(aTurnOrNil endsWithText: eventAnswer) ifTrue: [ ^ false ].
	^ aTurnOrNil
		isLastRecordNotAfter: (self answerEvent ifNotNil: [ :anEvent | anEvent time ])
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

{ #category : 'accessing' }
GtLAgentRun >> beNotStrict [
	notStrict := true
]

{ #category : 'outcome' }
GtLAgentRun >> cancelAt: aStepLabel [
	outcome := GtLLaunchOutcome cancelledAt: aStepLabel
]

{ #category : 'accessing' }
GtLAgentRun >> claudeSettings [
	"The spec dictionary of the agent kind's settings the run started with, Claude Code's or Codex's (the record key is claudeSettings from before Codex; GtLWorkSession>>#runAgentSettings reads it with the kind's settings class); nil for older runs."

	^ claudeSettings
]

{ #category : 'accessing' }
GtLAgentRun >> claudeSettings: aDictionary [
	claudeSettings := aDictionary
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
	"Why I report that the agent ended aTurn, or nil when I do not; aTurn is not the turn of a prompt I was given after that end: aTurn ends with the answer I reported, or the agent ended a turn at or after aTurn's last record. A run read back from an older session.json without latestTurnEndAt knows the time of its latest event only when that event ended a turn."

	(self isTurnEndedSinceAsked or: [ self wasAskedAfter: aTurn ])
		ifFalse: [ ^ nil ].
	(aTurn endsWithText: eventAnswer)
		ifTrue: [ ^ 'ended with the answer run ' , launchId asString , ' reported'
				, (self timeTextOf: (self answerEvent ifNotNil: [ :anEvent | anEvent time ])) ].
	(aTurn isLastRecordNotAfter: self latestTurnEndTime)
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

{ #category : 'accessing' }
GtLAgentRun >> givenMcpServerNames [
	"The names of the servers this run gave the agent, as written for its launch (the port resolved)."

	^ givenMcpServerNames ifNil: [ #() ]
]

{ #category : 'accessing' }
GtLAgentRun >> givenMcpServerNames: theNames [
	givenMcpServerNames := theNames asArray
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
		question: 'Was this run given a prompt, when was it last asked and with which prompt, did the agent end a turn or answer since, and which turn does the Chat show while the transcript does not show that prompt yet?';
		items: [ {'Given a prompt' -> self isAsked.
				'Last asked at' -> self askedAt.
				'Latest prompt' -> self latestPrompt.
				'Turn ended since asked' -> self isTurnEndedSinceAsked.
				'Answered since asked' -> self isAnsweredSinceAsked.
				'Latest turn end' -> self latestTurnEndTime.
				'Answer reported' -> eventAnswer.
				'Answer event' -> self answerEvent.
				'Pending turn' -> (self isAsked ifTrue: [ self pendingTurn ])} ];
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
GtLAgentRun >> hasRecordedItsMcpServers [
	"Whether my launch recorded the servers it gave the agent (a run of an older workbench image, or read without them, did not)."

	^ givenMcpServerNames notNil
]

{ #category : 'accessing' }
GtLAgentRun >> identity [
	^ identity
]

{ #category : 'accessing' }
GtLAgentRun >> identity: aProcessIdentity [
	identity := aProcessIdentity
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

{ #category : 'accessing' }
GtLAgentRun >> isNotStrict [
	"Whether the run was to be strict but its agent image could not pass the Claude Code options through ACP (GtLAcpLaunchMode>>#start:in:), so the agent's own servers reached it too."

	^ notStrict = true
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
	"Whether aTurn is the turn of the prompt I was last asked: its prompt came then or later, or up to a second before with the text of that prompt (an agent stamps its prompt record a moment before the hook names its record file). A turn before the first prompt (GtLAgentTurn>>#isBeforeFirstPrompt), which has the time of its first record, or a turn without a prompt time is not."

	| anAskedAt |
	anAskedAt := self askedAt.
	(aTurn promptTime isNil or: [ aTurn isBeforeFirstPrompt ]) ifTrue: [ ^ false ].
	anAskedAt ifNil: [ ^ true ].
	(aTurn isPromptedBefore: anAskedAt) ifFalse: [ ^ true ].
	^ aTurn prompt notNil
		and: [ self latestPrompt notNil
				and: [ aTurn prompt trimBoth = self latestPrompt trimBoth
						and: [ (aTurn isPromptedBefore: anAskedAt - 1 second) not ] ] ]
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
GtLAgentRun >> launchModeName: aString [
	launchModeName := aString
]

{ #category : 'accessing' }
GtLAgentRun >> mcpConfigurationFileName [
	^ mcpConfigurationFileName
]

{ #category : 'accessing' }
GtLAgentRun >> mcpConfigurationFileName: aString [
	mcpConfigurationFileName := aString
]

{ #category : 'accessing' }
GtLAgentRun >> mcpServiceNames [
	^ mcpServiceNames ifNil: [ #() ]
]

{ #category : 'accessing' }
GtLAgentRun >> mcpServiceNames: aCollection [
	mcpServiceNames := aCollection
]

{ #category : 'printing' }
GtLAgentRun >> mcpText [
	^ ', ' join: self mcpServiceNames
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
	"Hook records of one second are ordered with the end of a turn before a prompt (GtLAgentKind>>#sameSecondRecordOrder). When my latest prompt and the turn end before it share a second, that end's answer says which turn it ended: the transcript's turn of that prompt (the last of theTurns) ends with it, and the turn before does not, so the whole turn fell within that second and the end came after the prompt. Then I move it there and answer true; else I change nothing and answer false."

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
	((self isTurnOfLatestPrompt: aTurn) and: [ aTurn endsWithText: anEnd answer ])
		ifFalse: [ ^ false ].
	(theTurns size > 1
		and: [ (theTurns at: theTurns size - 1) endsWithText: anEnd answer ])
		ifTrue: [ ^ false ].
	theEvents
		removeLast;
		removeLast;
		add: aPrompt;
		add: anEnd.
	latestEvent := anEnd.
	^ true
]

{ #category : 'accessing' }
GtLAgentRun >> noteFailedStepIfUnknown: aStepLabel [
	(self hasFailed and: [ self failedStep isNil ])
		ifTrue: [ self failedStep: aStepLabel ]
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

{ #category : 'accessing' }
GtLAgentRun >> ownMcpServers [
	"The servers of the agent's own configuration read before this run (GtLAgentOwnMcpServers), or nil when they were not read."

	^ ownMcpServers
]

{ #category : 'accessing' }
GtLAgentRun >> ownMcpServers: anOwnMcpServersOrNil [
	ownMcpServers := anOwnMcpServersOrNil
]

{ #category : 'accessing' }
GtLAgentRun >> pendingTurn [
	"The turn of my latest prompt while the transcript does not show it yet (GtLConversationChat>>#workingTurn), without a prompt when a #prompted event does not say it: the same object while that prompt stays my latest, so that the views keep it."

	| anAskedAt aPrompt |
	anAskedAt := self askedAt.
	aPrompt := self latestPrompt.
	(pendingTurn notNil
		and: [ pendingTurn promptTime = anAskedAt and: [ pendingTurn prompt = aPrompt ] ])
		ifFalse: [ pendingTurn := GtLAgentTurn prompt: aPrompt at: anAskedAt ].
	^ pendingTurn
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
	launchModeName := aDictionary at: 'launchMode' ifAbsent: [ nil ].
	identity := GtLProcessIdentity
			fromDictionary: (aDictionary at: 'identity' ifAbsent: [ nil ]).
	prompt := aDictionary at: 'prompt' ifAbsent: [ nil ].
	mcpServiceNames := aDictionary at: 'mcpServices' ifAbsent: [ #() ].
	mcpConfigurationFileName := aDictionary
			at: 'mcpConfiguration'
			ifAbsent: [ nil ].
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
	claudeSettings := aDictionary at: 'claudeSettings' ifAbsent: [ nil ].
	wentOnAt := (aDictionary at: 'wentOnAt' ifAbsent: [ nil ])
			ifNotNil: [ :aString | DateAndTime fromString: aString ].
	ownMcpServers := GtLAgentOwnMcpServers
			fromDictionary: (aDictionary at: 'ownMcpServers' ifAbsent: [ nil ]).
	givenMcpServerNames := aDictionary at: 'givenMcpServers' ifAbsent: [ nil ].
	notStrict := aDictionary at: 'notStrict' ifAbsent: [ nil ].
	self keepUnknownKeysOf: aDictionary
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
	"Everything the workbench image must remember after a restart: the outcome, the latest agent event (turn state), the last answer and when the agent last ended a turn, the end, who started the run and when it went on in its conversation after the agent was in another (wentOnAt), and the MCP servers it gave the agent and those of the agent's own configuration read before it, and whether a strict run could not be strict (notStrict). Every key is written, nil or not, so each key read is a key written."

	| aDictionary |
	aDictionary := OrderedDictionary new
			at: 'launchId' put: launchId;
			at: 'launchMode' put: launchModeName;
			at: 'identity' put: (identity ifNotNil: [ identity asDictionary ]);
			at: 'prompt' put: prompt;
			at: 'mcpServices' put: self mcpServiceNames asArray;
			at: 'mcpConfiguration' put: self mcpConfigurationFileName;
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
		at: 'claudeSettings' put: claudeSettings;
		at: 'latestEvent' put: (latestEvent ifNotNil: [ latestEvent asDictionary ]);
		at: 'lastAnswer' put: eventAnswer;
		at: 'latestTurnEndAt'
			put: (self latestTurnEndTime ifNotNil: [ :aTime | aTime printString ]);
		at: 'agentVersion' put: agentVersion;
		at: 'givenMcpServers' put: givenMcpServerNames;
		at: 'notStrict' put: notStrict;
		at: 'ownMcpServers'
			put: (ownMcpServers ifNotNil: [ ownMcpServers asDictionary ]);
		yourself
]
