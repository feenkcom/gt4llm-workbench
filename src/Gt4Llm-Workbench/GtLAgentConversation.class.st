"
I am one agent conversation (the agent's session id); I have runs and a cached activity that only the monitor updates. A conversation a work session continued from an agent's own store keeps where it came from as its origin (a GtLConversationToContinue).
"
Class {
	#name : 'GtLAgentConversation',
	#superclass : 'Object',
	#traits : 'TGtLKeepsUnknownKeys',
	#classTraits : 'TGtLKeepsUnknownKeys classTrait',
	#instVars : [
		'conversationId',
		'identityMode',
		'transcriptFile',
		'activity',
		'runs',
		'transcriptReader',
		'snapshot',
		'origin'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'instance creation' }
GtLAgentConversation class >> fromDictionary: aDictionary in: aLayout [
	^ (self id: nil identityMode: #preAssigned)
		readFrom: aDictionary in: aLayout;
		addRunsFrom: (aDictionary at: 'runs' ifAbsent: [ #() ]);
		yourself
]

{ #category : 'instance creation' }
GtLAgentConversation class >> id: aString identityMode: aSymbol [
	^ self new setId: aString identityMode: aSymbol
]

{ #category : 'accessing' }
GtLAgentConversation >> activity [
	^ activity ifNil: [ activity := GtLAgentActivity new ]
]

{ #category : 'activity' }
GtLAgentConversation >> activitySnapshot [
	"The snapshot read back stays until the transcript was read again up to its end."

	^ (snapshot notNil and: [ self isActivityCaughtUp not ])
		ifTrue: [ snapshot ]
		ifFalse: [ transcriptReader ifNotNil: [ self activity snapshot ] ]
]

{ #category : 'initialization' }
GtLAgentConversation >> addRunsFrom: aCollection [
	aCollection do: [ :each | runs add: (GtLAgentRun fromDictionary: each) ]
]

{ #category : 'gt-extensions' }
GtLAgentConversation >> answerText [
	^ ''
]

{ #category : 'converting' }
GtLAgentConversation >> asDictionary [
	^ self withUnknownKeys: self writtenDictionary
]

{ #category : 'testing' }
GtLAgentConversation >> canBeResumed [
	"The agent keeps a conversation only once a run that started was sent a prompt: an adapter cannot load one that never was (ACP answers Resource not found). A prompt typed in the agent's own chat writes the transcript; a failed launch sent nothing."

	^ (runs
		anySatisfy: [ :each | each isStarted and: [ each hasPrompt or: [ each lastAnswer notNil ] ] ])
		or: [ transcriptFile notNil and: [ transcriptFile exists ] ]

]

{ #category : 'accessing' }
GtLAgentConversation >> captureFrom: aStartEvent in: aLayout [
	"A start event's transcript path is resolved in the file system of my transcript, or else of the workbench (aLayout)."

	aStartEvent transcriptPath
		ifNotNil: [ :aPath | 
			(transcriptFile notNil and: [ transcriptFile fullName = aPath ])
				ifFalse: [ transcriptFile := transcriptFile
							ifNil: [ aLayout fileAt: aPath ]
							ifNotNil: [ transcriptFile fileSystem referenceTo: aPath ].
					transcriptReader := nil ] ].
	identityMode = #captured
		ifTrue: [ aStartEvent conversationId
				ifNotNil: [ :anId | self captureId: anId transcriptFile: nil ] ]
]

{ #category : 'accessing' }
GtLAgentConversation >> captureId: anId transcriptFile: aFileOrNil [
	"Where a captured id ends, however it came: the SessionStart hook record, the ACP session, or the agent's own files (GtLAgentKind>>#capturedIdentityOf:in:). The same id keeps the transcript and what was read of it."

	conversationId = anId ifTrue: [ ^ self ].
	conversationId := anId.
	aFileOrNil ifNotNil: [ self transcriptFile: aFileOrNil ]
]

{ #category : 'accessing' }
GtLAgentConversation >> conversationId [
	^ conversationId
]

{ #category : 'accessing' }
GtLAgentConversation >> conversationId: aString [
	conversationId := aString
]

{ #category : 'accessing' }
GtLAgentConversation >> currentRun [
	^ runs ifEmpty: [ nil ] ifNotEmpty: [ runs last ]
]

{ #category : 'accessing' }
GtLAgentConversation >> findTranscriptWith: anAgentKind in: aWorkSession [
	"A captured id may come before the agent writes its transcript (Codex through ACP writes its rollout later): it is looked up again until it is there."

	(transcriptFile isNil
		and: [ conversationId notNil and: [ anAgentKind notNil ] ])
		ifFalse: [ ^ self ].
	(anAgentKind transcriptFileFor: conversationId in: aWorkSession)
		ifNotNil: [ :aFile | self transcriptFile: aFile ]
]

{ #category : 'views' }
GtLAgentConversation >> gtActionsDropdownFor: anAction [
	<gtAction>
	^ anAction dropdown
		tooltip: 'Conversation actions: copy its id or its last answer, inspect its transcript';
		icon: BrGlamorousVectorIcons hamburger;
		id: #'conversation-actions';
		priority: 5;
		menuItemsForObject: self fromTarget: GtLAgentConversationActionTarget
]

{ #category : 'views' }
GtLAgentConversation >> gtCopyIdActionFor: anAction [
	<gtAction>
	^ anAction button
		target: GtLAgentConversationActionTarget;
		label: 'Copy the conversation id';
		id: #'conversation-copy-id';
		priority: 10;
		menuItemGroup: BrMenuItemGroupConfiguration editing;
		menuDisable: [ conversationId isNil ];
		menuItemPreview: [ conversationId ifNil: [ 'no id yet' ] ];
		action: [ Clipboard clipboardText: conversationId ]
]

{ #category : 'views' }
GtLAgentConversation >> gtCopyLastAnswerActionFor: anAction [
	<gtAction>
	^ anAction button
		target: GtLAgentConversationActionTarget;
		label: 'Copy the last answer';
		id: #'conversation-copy-answer';
		priority: 11;
		menuItemGroup: BrMenuItemGroupConfiguration editing;
		menuDisable: [ self answerText isEmptyOrNil ];
		menuItemPreview: [ self answerText isEmptyOrNil
				ifTrue: [ 'no answer yet' ]
				ifFalse: [ self answerText ] ];
		action: [ Clipboard clipboardText: self answerText ]
]

{ #category : 'views' }
GtLAgentConversation >> gtInspectTranscriptActionFor: anAction [
	<gtAction>
	^ anAction button
		target: GtLAgentConversationActionTarget;
		label: 'Inspect the transcript file';
		id: #'conversation-transcript';
		priority: 12;
		menuItemGroup: BrMenuItemGroupConfiguration inspection;
		menuDisable: [ transcriptFile isNil or: [ transcriptFile exists not ] ];
		menuItemPreview: [ transcriptFile
				ifNil: [ 'no transcript yet' ]
				ifNotNil: [ :aFile | aFile fullName ] ];
		action: [ :anElement | anElement phlow spawnObject: transcriptFile ]
]

{ #category : 'gt-extensions' }
GtLAgentConversation >> gtRunsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Runs';
		priority: 10;
		question: 'Which agent runs continued this conversation, who started each, and how did each end?';
		items: [ runs reversed ];
		column: 'Run'
			text: [ :each | each launchId ]
			width: 90;
		column: 'Started'
			text: [ :each | each startedAt ifNil: [ '' ] ]
			width: 230;
		column: 'Outcome' text: [ :each | each outcomeText ]
]

{ #category : 'testing' }
GtLAgentConversation >> hasOrigin [
	^ origin notNil
]

{ #category : 'testing' }
GtLAgentConversation >> hasStartedRun [
	^ runs anySatisfy: [ :each | each isStarted ]
]

{ #category : 'accessing' }
GtLAgentConversation >> identityMode [
	^ identityMode
]

{ #category : 'activity' }
GtLAgentConversation >> isActivityCaughtUp [
	"A transcript that is gone never catches up: its snapshot stays."

	^ transcriptReader notNil
		and: [ transcriptFile notNil
				and: [ transcriptFile exists and: [ transcriptReader remainingBytes = 0 ] ] ]
]

{ #category : 'testing' }
GtLAgentConversation >> isAwaitingImport [
	"Recorded by Create before its transcript was brought into the agent folder."

	^ origin notNil and: [ origin isResolved and: [ origin isBroughtIn not ] ]
]

{ #category : 'merging' }
GtLAgentConversation >> isPersistedAs: aDictionary [
	"The same conversation: its id, or, before the id was captured, one of its runs."

	| theLaunchIds |
	((aDictionary at: 'conversationId' ifAbsent: [ nil ])
		ifNotNil: [ :anId | anId = conversationId ]) == true ifTrue: [ ^ true ].
	theLaunchIds := (aDictionary at: 'runs' ifAbsent: [ #() ])
			collect: [ :each | each at: 'launchId' ifAbsent: [ nil ] ].
	^ runs
		anySatisfy: [ :each | each launchId notNil and: [ theLaunchIds includes: each launchId ] ]
]

{ #category : 'accessing' }
GtLAgentConversation >> lastMcpServiceNames [
	^ self latestStartedRun
		ifNil: [ runs ifEmpty: [ #() ] ifNotEmpty: [ runs last mcpServiceNames ] ]
		ifNotNil: [ :aRun | aRun mcpServiceNames ]
]

{ #category : 'activity' }
GtLAgentConversation >> lastResponse [
	"The last answer: the transcript's last answered turn, with its Markdown and its turn, unless the latest run's Stop hook answered after that turn (GtLAgentRun>>#answersAfter:), before the transcript is read or while it lags the hook."

	| aTurn aRun |
	aTurn := self activity turns reversed
			detect: [ :each | each hasAnswer ]
			ifNone: [ nil ].
	aRun := self latestStartedRun.
	(aRun notNil and: [ aRun answersAfter: aTurn ])
		ifTrue: [ ^ self responseOfTheStopHookOf: aRun ].
	^ aTurn
		ifNotNil: [ GtLAgentResponse
				text: aTurn answer
				time: aTurn lastTime
				turn: aTurn
				conversation: self ]
]

{ #category : 'accessing' }
GtLAgentConversation >> latestStartedRun [
	^ runs reversed detect: [ :each | each isStarted ] ifNone: [ nil ]
]

{ #category : 'printing' }
GtLAgentConversation >> mcpText [
	^ ', ' join: self lastMcpServiceNames
]

{ #category : 'merging' }
GtLAgentConversation >> mergeFrom: aDiskDictionary base: aBaseDictionary in: aLayout [
	"Per key of my dictionary: the value on disk wins unless this conversation changed it since it read aBaseDictionary (a captured id, a transcript); the runs merge one by one."

	((GtLPersistedMerge
		keysWhereDisk: aDiskDictionary
		changedOver: aBaseDictionary
		mine: self asDictionary) copyWithout: 'runs')
		do: [ :aKey | 
			self
				read: aKey
				from: aDiskDictionary
				in: aLayout ].
	self
		mergeRunsFrom: (aDiskDictionary at: 'runs' ifAbsent: [ #() ])
		base: (aBaseDictionary
				ifNil: [ #() ]
				ifNotNil: [ aBaseDictionary at: 'runs' ifAbsent: [ #() ] ])
]

{ #category : 'merging' }
GtLAgentConversation >> mergeRunsFrom: theDiskRuns base: theBaseRuns [
	"Runs another writer persisted are added; a run both know is merged per fact."

	theDiskRuns
		do: [ :aDiskRun | 
			| aLaunchId |
			aLaunchId := aDiskRun at: 'launchId' ifAbsent: [ nil ].
			(self runWithLaunchId: aLaunchId)
				ifNil: [ runs add: (GtLAgentRun fromDictionary: aDiskRun) ]
				ifNotNil: [ :aRun | 
					aRun
						mergeFrom: aDiskRun
						base: (theBaseRuns
								detect: [ :each | (each at: 'launchId' ifAbsent: [ nil ]) = aLaunchId ]
								ifNone: [ nil ]) ] ]
]

{ #category : 'accessing' }
GtLAgentConversation >> origin [
	"Where the conversation came from when a work session continues one of an agent's own store (a GtLConversationToContinue), else nil."

	^ origin
]

{ #category : 'accessing' }
GtLAgentConversation >> origin: aConversationToContinue [
	origin := aConversationToContinue
]

{ #category : 'private' }
GtLAgentConversation >> originFrom: aDictionary in: aLayout [
	| anOrigin |
	anOrigin := GtLConversationToContinue fromSpecDictionary: aDictionary.
	anOrigin isResolved ifTrue: [ anOrigin layout: aLayout ].
	^ anOrigin
]

{ #category : 'gt-extensions' }
GtLAgentConversation >> outcomeText [
	^ self title ifNil: [ '' ]
]

{ #category : 'printing' }
GtLAgentConversation >> printOn: aStream [
	aStream
		nextPutAll: 'Conversation ';
		nextPutAll: (conversationId ifNil: [ '(not captured yet)' ]);
		nextPutAll: ' (';
		print: runs size;
		space;
		nextPutAll: ('run' asPluralBasedOn: runs size);
		nextPut: $)
]

{ #category : 'converting' }
GtLAgentConversation >> read: aKey from: aDictionary in: aLayout [
	"One key at a time, as a merge takes it from disk: the keys of writtenDictionary are read, any other is kept as it is on disk, and written back. An origin that is not a record, as another writer may have put there, is kept the same way."

	| aValue |
	aValue := aDictionary at: aKey ifAbsent: [ nil ].
	aKey = 'conversationId' ifTrue: [ ^ conversationId := aValue ].
	aKey = 'identityMode'
		ifTrue: [ ^ identityMode := (aValue ifNil: [ #preAssigned ]) asSymbol ].
	aKey = 'transcript'
		ifTrue: [ transcriptReader := nil.
			^ transcriptFile := aValue ifNotNil: [ aLayout fileAt: aValue ] ].
	(aKey = 'origin' and: [ aValue isNil or: [ aValue isDictionary ] ])
		ifTrue: [ self unknownKeys removeKey: aKey ifAbsent: [ nil ].
			^ origin := aValue ifNotNil: [ self originFrom: aValue in: aLayout ] ].
	aKey = 'activity' ifTrue: [ ^ snapshot := aValue ].
	(aDictionary includesKey: aKey)
		ifTrue: [ self unknownKeys at: aKey put: aValue ]
		ifFalse: [ self unknownKeys removeKey: aKey ifAbsent: [ nil ] ]
]

{ #category : 'activity' }
GtLAgentConversation >> readActivityWith: anAgentKind maxChunks: aCount [
	"Called only by the monitor. The reader comes from the agent kind."

	transcriptFile ifNil: [ ^ false ].
	transcriptReader
		ifNil: [ transcriptReader := anAgentKind
					ifNil: [ GtLClaudeTranscriptReader on: transcriptFile ]
					ifNotNil: [ anAgentKind activityReaderFor: self ] ].
	^ transcriptReader readInto: self activity maxChunks: aCount
]

{ #category : 'converting' }
GtLAgentConversation >> readFrom: aDictionary in: aLayout [
	(aDictionary keys copyWithout: 'runs')
		do: [ :aKey | 
			self
				read: aKey
				from: aDictionary
				in: aLayout ]
]

{ #category : 'private - activity' }
GtLAgentConversation >> responseOfTheStopHookOf: aRun [
	^ GtLAgentResponse
		text: aRun lastAnswer
		time: (aRun latestEvent ifNotNil: [ :anEvent | anEvent time ])
		turn: nil
		conversation: self
]

{ #category : 'accessing' }
GtLAgentConversation >> runWithLaunchId: aString [
	^ runs detect: [ :each | each launchId = aString ] ifNone: [ nil ]
]

{ #category : 'accessing' }
GtLAgentConversation >> runs [
	^ runs
]

{ #category : 'initialization' }
GtLAgentConversation >> setId: aString identityMode: aSymbol [
	conversationId := aString.
	identityMode := aSymbol.
	runs := OrderedCollection new
]

{ #category : 'activity' }
GtLAgentConversation >> snapshot: aDictionary [
	snapshot := aDictionary
]

{ #category : 'activity' }
GtLAgentConversation >> title [
	"The agent's title: from the snapshot of the last manager until this manager read the transcript up to its end."

	^ (snapshot notNil and: [ self isActivityCaughtUp not ])
		ifTrue: [ snapshot at: 'title' ifAbsent: [ self activity title ] ]
		ifFalse: [ self activity title ]
]

{ #category : 'accessing' }
GtLAgentConversation >> transcriptFile [
	^ transcriptFile
]

{ #category : 'accessing' }
GtLAgentConversation >> transcriptFile: aFile [
	transcriptFile := aFile.
	transcriptReader := nil
]

{ #category : 'accessing' }
GtLAgentConversation >> transcriptReader [
	^ transcriptReader
]

{ #category : 'gt-extensions' }
GtLAgentConversation >> treeChildren [
	^ runs reversed
]

{ #category : 'converting' }
GtLAgentConversation >> writtenDictionary [
	| aDictionary |
	aDictionary := OrderedDictionary new
			at: 'conversationId' put: conversationId;
			at: 'identityMode' put: identityMode;
			at: 'transcript' put: (transcriptFile ifNotNil: [ transcriptFile fullName ]);
			yourself.
	origin ifNotNil: [ aDictionary at: 'origin' put: origin asSpecDictionary ].
	^ aDictionary
		at: 'activity' put: self activitySnapshot;
		at: 'runs' put: (runs collect: [ :each | each asDictionary ]) asArray;
		yourself
]
