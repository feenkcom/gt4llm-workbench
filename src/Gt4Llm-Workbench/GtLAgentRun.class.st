"
I am one launch of the agent for a conversation: launch id, launch mode, process identity, prompt, the MCP services it was given, the agent settings it started with, start and end, outcome and the hook events consumed for me.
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
		'lastAnswer',
		'claudeSettings'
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

{ #category : 'gt-extensions' }
GtLAgentRun >> answerText [
	^ self lastAssistantMessage ifNil: [ '' ]
]

{ #category : 'testing' }
GtLAgentRun >> answersAfter: aTurnOrNil [
	"Whether my Stop hook's answer is newer than aTurnOrNil, the transcript's last answered turn: I answered since I was last asked, and that turn ended before I was asked, so the transcript does not hold my answer yet."

	lastAnswer isEmptyOrNil ifTrue: [ ^ false ].
	aTurnOrNil ifNil: [ ^ true ].
	self isAnsweredSinceAsked ifFalse: [ ^ false ].
	^ aTurnOrNil lastTime notNil
		and: [ self askedAt notNil and: [ aTurnOrNil lastTime < self askedAt ] ]
]

{ #category : 'converting' }
GtLAgentRun >> asDictionary [
	^ self withUnknownKeys: self writtenDictionary
]

{ #category : 'accessing' }
GtLAgentRun >> askedAt [
	"When I was last asked: my start, or a later prompt (a #prompted event)."

	^ (self events reversed
		detect: [ :each | each isPrompted and: [ each time notNil ] ]
		ifNone: [ nil ])
		ifNil: [ startedAt ]
		ifNotNil: [ :anEvent | startedAt ifNil: [ anEvent time ] ifNotNil: [ anEvent time max: startedAt ] ]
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
	anAgentEvent answer ifNotNil: [ :anAnswer | lastAnswer := anAnswer ].
	(anAgentEvent isEnd and: [ self hasEnded not ])
		ifTrue: [ endedAt := anAgentEvent time.
			endReason := anAgentEvent detail ifNil: [ 'the agent reported its end' ] ]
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

{ #category : 'accessing' }
GtLAgentRun >> endedAt [
	^ endedAt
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
GtLAgentRun >> identity [
	^ identity
]

{ #category : 'accessing' }
GtLAgentRun >> identity: aProcessIdentity [
	identity := aProcessIdentity
]

{ #category : 'testing' }
GtLAgentRun >> isAnsweredSinceAsked [
	"Whether an event with an answer came after my latest #prompted event. A run read back keeps no events: its answer is its latest."

	| theEvents |
	theEvents := self events.
	^ (theEvents findLast: [ :each | each answer notNil ])
		>= (theEvents findLast: [ :each | each isPrompted ])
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

{ #category : 'accessing' }
GtLAgentRun >> lastAnswer [
	^ lastAnswer
]

{ #category : 'accessing' }
GtLAgentRun >> lastAssistantMessage [
	^ lastAnswer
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
	lastAnswer := aDictionary at: 'lastAnswer' ifAbsent: [ nil ].
	agentVersion := aDictionary at: 'agentVersion' ifAbsent: [ nil ].
	claudeSettings := aDictionary at: 'claudeSettings' ifAbsent: [ nil ].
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
	"#manager for a run this workbench launched; a run started outside is not in the descriptor."

	^ startedBy
]

{ #category : 'accessing' }
GtLAgentRun >> startedBy: aSymbol [
	startedBy := aSymbol
]

{ #category : 'gt-extensions' }
GtLAgentRun >> treeChildren [
	^ #()
]

{ #category : 'converting' }
GtLAgentRun >> writtenDictionary [
	"Everything the manager must remember after a restart: the outcome, the latest agent event (turn state), the last answer, the end and who started the run. Every key is written, nil or not, so each key read is a key written."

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
		at: 'lastAnswer' put: lastAnswer;
		at: 'agentVersion' put: agentVersion;
		yourself
]
