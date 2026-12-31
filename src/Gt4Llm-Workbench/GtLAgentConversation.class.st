"
I am one agent conversation: the agent's session id (Claude Code) or thread id (Codex), its runs and its transcript.

- Each launch of the agent for me is a run ({{gtClass:GtLAgentRun}}). The agent part of a work session ({{gtClass:GtLWorkSessionAgent}}) holds its conversations. A /clear in Claude Code starts a new conversation in the same process, and the run goes on there as a copy of itself ({{gtMethod:GtLAgentRun>>#continuationAfter:}}).
- My id is either given before the launch or captured from the agent once it starts (Codex, and every ACP run). The run mode decides which ({{gtMethod:GtLAgentKind>>#identityModeIn:}}). A captured id can come before the agent writes its transcript, so the transcript is looked up again until it is there ({{gtMethod:GtLAgentConversation>>#findTranscriptWith:in:}}).
- My transcript ({{gtClass:GtLTranscript}}) is read by the monitor, and my turns come from it ({{gtMethod:GtLAgentConversation>>#turns}}).
- I decide whether the agent ended a turn, from the transcript and from what my runs report ({{gtMethod:GtLAgentConversation>>#endReasonOf:}}). That decides which text is my last answer ({{gtMethod:GtLAgentConversation>>#lastAnswer}}).
- A conversation that a work session continues from an agent's own store keeps where it came from as its origin ({{gtClass:GtLConversationToContinue}}).

I persist into the work session's session.json. A key that I do not know is kept and written back. When another writer changed the file, I merge with it key by key, and my runs merge one by one ({{gtMethod:GtLAgentConversation>>#mergeFrom:base:in:}}).
"
Class {
	#name : 'GtLAgentConversation',
	#superclass : 'Object',
	#traits : 'TGtLKeepsUnknownKeys',
	#classTraits : 'TGtLKeepsUnknownKeys classTrait',
	#instVars : [
		'conversationId',
		'identityMode',
		'runs',
		'origin',
		'transcript',
		'keptAnswerText'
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
	^ transcript activity
]

{ #category : 'activity' }
GtLAgentConversation >> activitySnapshot [
	^ transcript snapshotToWrite
]

{ #category : 'initialization' }
GtLAgentConversation >> addRunsFrom: aCollection [
	aCollection do: [ :each | runs add: (GtLAgentRun fromDictionary: each) ]
]

{ #category : 'private - activity' }
GtLAgentConversation >> answerReportedBy: aRun [
	^ GtLAgentAnswer
		text: aRun eventAnswer
		time: (aRun answerEvent ifNotNil: [ :anEvent | anEvent time ])
		turn: nil
		conversation: self
]

{ #category : 'gt-extensions' }
GtLAgentConversation >> answerText [
	"The text of my last answer (lastAnswer), or an empty text. The Conversations view asks it of every conversation at each refresh: while my chat is gone (an earlier conversation's chat is held weakly) and nothing my answer depends on changed since it was last found (answerTextSignature), it is the text found then, so that my file is not read again for it."

	| aSignature aText |
	aSignature := self answerTextSignature.
	(self liveChat isNil
		and: [ keptAnswerText notNil and: [ keptAnswerText key = aSignature ] ])
		ifTrue: [ ^ keptAnswerText value ].
	aText := self lastAnswer ifNil: [ '' ] ifNotNil: [ :anAnswer | anAnswer text ].
	self liveChat ifNotNil: [ keptAnswerText := aSignature -> aText ].
	^ aText
]

{ #category : 'gt-extensions' }
GtLAgentConversation >> answerTextSignature [
	"What my last answer depends on besides my chat: how far my transcript read its file, and my runs with what the latest one reported (GtLAgentRun>>#eventAnswer) and its end."

	| aRun |
	aRun := self latestStartedRun.
	^ {transcript ifNotNil: [ :aTranscript | aTranscript readerOffset ].
		runs size.
		aRun ifNotNil: [ :each | each eventAnswer ].
		aRun ifNotNil: [ :each | each endedAt ]}
]

{ #category : 'converting' }
GtLAgentConversation >> asDictionary [
	^ self withUnknownKeys: self writtenDictionary
]

{ #category : 'testing' }
GtLAgentConversation >> canBeContinued [
	"The agent keeps a conversation only once a run that started was sent a prompt: an adapter cannot load one that never was (ACP answers Resource not found). A prompt typed in the agent's own chat writes the transcript; a failed launch sent nothing."

	^ (runs
		anySatisfy: [ :each | each isStarted and: [ each hasPrompt or: [ each eventAnswer notNil ] ] ])
		or: [ transcript exists ]
]

{ #category : 'accessing' }
GtLAgentConversation >> captureFrom: aStartEvent in: aLayout [
	"A start event's transcript path is resolved in the file system of my transcript, or else of the workbench (aLayout)."

	aStartEvent transcriptPath
		ifNotNil: [ :aPath | 
			self
				transcriptFile: (self transcriptFile
						ifNil: [ aLayout fileAt: aPath ]
						ifNotNil: [ :aFile | aFile fileSystem referenceTo: aPath ]) ].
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
GtLAgentConversation >> chat [
	"The chat of my transcript (gt4llm's GtLSessionChat), read by the Chat, the condensed chat, the Timeline, the Last answer, the summaries and the workbench MCP tools: kept while I am my work session's current conversation, else made when a view asks and held weakly (GtLTranscript>>#chat). Never asked for under my transcript's lock: making it takes the transcript's reading mutex first."

	^ transcript chat
]

{ #category : 'launching' }
GtLAgentConversation >> continueRun: aRun after: aStartEvent [
	"aRun of another conversation goes on in me after the agent started me (aStartEvent): my run of its launch when the agent comes back to me, else a continuation of it. Answers the run that goes on."

	^ (self runWithLaunchId: aRun launchId)
		ifNil: [ runs add: (aRun continuationAfter: aStartEvent) ]
		ifNotNil: [ :aMyRun | 
			aMyRun goesOnAfter: aStartEvent.
			aMyRun ]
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

{ #category : 'testing' }
GtLAgentConversation >> endReasonOf: aTurn [
	"Why the agent ended aTurn, a turn of my chat, or nil while it has not: a later turn of the agent follows it in the file, the file says that it ended (Claude Code's turn_duration, Codex's task_complete), the run's next prompt follows it before the file shows that prompt (GtLSessionChatRun>>#pendingTurnIn:), or one of my runs reports its end (GtLAgentRun>>#endReportOf:: a Stop hook, an ACP end of turn). A local command (a slash or bash-mode command the agent does not see) is no turn of the agent: it ends none and is ended by none. A turn the user interrupted (isInterrupted:), or that the file does not show yet, has not ended. The one rule of the end of a turn: the Chat's states (GtLWorkSessionChatRun>>#stateOfLastFileTurn:) and the Last answer (lastAnswer) both ask it."

	| theTurns anIndex |
	aTurn isLocalCommand ifTrue: [ ^ nil ].
	(self isInterrupted: aTurn) ifTrue: [ ^ nil ].
	theTurns := aTurn chat turns.
	anIndex := (aTurn index notNil
			and: [ (theTurns at: aTurn index ifAbsent: [ nil ]) == aTurn ])
			ifTrue: [ aTurn index ]
			ifFalse: [ theTurns identityIndexOf: aTurn ].
	anIndex = 0 ifTrue: [ ^ nil ].
	(anIndex + 1 to: theTurns size)
		do: [ :i | (theTurns at: i) isLocalCommand ifFalse: [ ^ 'ended by the next turn' ] ].
	aTurn turnEnd ifNotNil: [ ^ 'ended in the transcript' ].
	(aTurn chat run ifNotNil: [ :aRun | aRun pendingTurnIn: aTurn chat ])
		ifNotNil: [ ^ 'ended by the next prompt, which the transcript does not show yet' ].
	runs
		do: [ :each | (each endReportOf: aTurn) ifNotNil: [ :aReason | ^ aReason ] ].
	^ nil
]

{ #category : 'accessing' }
GtLAgentConversation >> findTranscriptWith: anAgentKind in: aWorkSession [
	"A captured id may come before the agent writes its transcript (Codex through ACP writes its rollout later): it is looked up again until it is there."

	(self transcriptFile isNil
		and: [ conversationId notNil and: [ anAgentKind notNil ] ])
		ifFalse: [ ^ self ].
	(anAgentKind awaitedTranscriptFileOf: self in: aWorkSession)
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
		menuDisable: [ transcript exists not ];
		menuItemPreview: [ self transcriptFile
				ifNil: [ 'no transcript yet' ]
				ifNotNil: [ :aFile | aFile fullName ] ];
		action: [ :anElement | anElement phlow spawnObject: self transcriptFile ]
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

{ #category : 'gt-extensions' }
GtLAgentConversation >> gtTranscriptFor: aView [
	<gtView>
	^ aView forward
		title: 'Transcript';
		priority: 15;
		question: 'Which file is this conversation''s transcript, how much of it was read, and does the activity or the persisted snapshot stand for it?';
		object: [ transcript ];
		view: #gtReadingFor:
]

{ #category : 'gt-extensions' }
GtLAgentConversation >> gtTurnsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Turns';
		priority: 12;
		question: 'Which turns does the chat of the transcript show, and did the agent end each, and why (endReasonOf:)?';
		items: [ self turns ];
		column: '#'
			text: [ :each | each index ]
			width: 35;
		column: 'Prompt'
			text: [ :each | GtLAgentAnswer firstLineOf: each shownPromptText ]
			width: 180;
		column: 'Answers'
			text: [ :each | each shownAnswers size ]
			width: 60;
		column: 'Tool calls'
			text: [ :each | each toolCalls size ]
			width: 65;
		column: 'Ended'
			text: [ :each | 
				(each chat critical: [ self endReasonOf: each ])
					ifNil: [ ((self isInterrupted: each)
							ifTrue: [ 'no: interrupted' ]
							ifFalse: [ each isLocalCommand ifTrue: [ 'a local command' ] ifFalse: [ 'not yet' ] ])
							asRopedText foreground: GtLTextStyles hintColor ] ];
		send: [ :each | each ]
]

{ #category : 'testing' }
GtLAgentConversation >> hasEnded: aTurn [
	"Whether the agent ended aTurn (endReasonOf:)."

	^ (self endReasonOf: aTurn) notNil
]

{ #category : 'merging' }
GtLAgentConversation >> hasIdOf: aDictionary [
	"Whether aDictionary persists a conversation with my id."

	^ conversationId notNil
		and: [ conversationId = (aDictionary at: 'conversationId' ifAbsent: [ nil ]) ]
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

{ #category : 'testing' }
GtLAgentConversation >> isAnotherConversationThanIn: aStartEvent [
	"Whether aStartEvent of one of my runs names a conversation other than me: the agent started a new one in the same run (Claude Code after /clear)."

	^ conversationId notNil
		and: [ aStartEvent conversationId notNil
				and: [ aStartEvent conversationId ~= conversationId ] ]
]

{ #category : 'testing' }
GtLAgentConversation >> isAwaitingImport [
	"Recorded by Create before its transcript was brought into the agent folder."

	^ origin notNil and: [ origin isResolved and: [ origin isBroughtIn not ] ]
]

{ #category : 'testing' }
GtLAgentConversation >> isInterrupted: aTurn [
	"Whether the user interrupted aTurn, a turn of my chat: its file says so (an interrupt record, an aborted turn), or one of my runs noted the cancel of its prompt (an ACP session's transcript does not say it: GtLAgentRun>>#hasCancelled:)."

	aTurn isInterrupted ifTrue: [ ^ true ].
	^ runs anySatisfy: [ :each | each hasCancelled: aTurn ]
]

{ #category : 'merging' }
GtLAgentConversation >> isPersistedAs: aDictionary [
	"The same conversation: its id, or, before the id was captured or after another writer replaced it, one of its runs. After /clear two conversations share a run: GtLWorkSessionAgent>>#conversationPersistedAs:among: and #dictionaryIn:persisting: look for the id first."

	| theLaunchIds |
	(self hasIdOf: aDictionary) ifTrue: [ ^ true ].
	theLaunchIds := (aDictionary at: 'runs' ifAbsent: [ #() ])
			collect: [ :each | each at: 'launchId' ifAbsent: [ nil ] ].
	^ runs
		anySatisfy: [ :each | each launchId notNil and: [ theLaunchIds includes: each launchId ] ]
]

{ #category : 'accessing' }
GtLAgentConversation >> lastAgentTurnIn: aChat [
	"The last turn of aChat on the latest branch of its file that the agent worked on: not a local command; nil when there is none."

	aChat turns
		reverseDo: [ :each | (each isLocalCommand not and: [ each isOnLatestBranch ]) ifTrue: [ ^ each ] ].
	^ nil
]

{ #category : 'accessing' }
GtLAgentConversation >> lastAnswer [
	"The last answer: the answers on the latest branch of the last turn of my chat that the agent ended (hasEnded:), together, with their Markdown and their turn; a retried answer is not one of them, as the chat shows. The latest run's own answer comes first when it is newer (GtLAgentRun>>#answersAfter:), before the file shows it, and while a workbench image that read me back reads my transcript up to its end (GtLTranscript>>#isCatchingUp). The texts of a turn the agent has not ended are not an answer."

	| aTurn aRun aChat |
	aRun := self latestStartedRun.
	(transcript notNil
		and: [ transcript isCatchingUp
				and: [ aRun notNil and: [ aRun eventAnswer isEmptyOrNil not ] ] ])
		ifTrue: [ ^ self answerReportedBy: aRun ].
	aChat := self chat.
	^ aChat
		critical: [ aTurn := aChat turns reversed
					detect: [ :each | each shownAnswers notEmpty and: [ self hasEnded: each ] ]
					ifNone: [ nil ].
			(aRun notNil and: [ aRun answersAfter: aTurn ])
				ifTrue: [ self answerReportedBy: aRun ]
				ifFalse: [ aTurn
						ifNotNil: [ GtLAgentAnswer
								text: aTurn shownAnswerText
								time: aTurn lastTime
								turn: aTurn
								conversation: self ] ] ]
]

{ #category : 'accessing' }
GtLAgentConversation >> lastMcpServiceNames [
	^ self latestStartedRun
		ifNil: [ runs ifEmpty: [ #() ] ifNotEmpty: [ runs last mcpServers serviceNames ] ]
		ifNotNil: [ :aRun | aRun mcpServers serviceNames ]
]

{ #category : 'accessing' }
GtLAgentConversation >> latestStartTime [
	"When the agent last started in me: the latest start of my runs (GtLAgentRun>>#latestStartTime), nil without one."

	^ runs
		inject: nil
		into: [ :aLatest :each | 
			| aTime |
			aTime := each latestStartTime.
			(aLatest isNil or: [ aTime notNil and: [ aTime > aLatest ] ])
				ifTrue: [ aTime ]
				ifFalse: [ aLatest ] ]
]

{ #category : 'accessing' }
GtLAgentConversation >> latestStartedRun [
	^ runs reversed detect: [ :each | each isStarted ] ifNone: [ nil ]
]

{ #category : 'accessing' }
GtLAgentConversation >> liveChat [
	"The chat my transcript grows, or nil when none is made or the one of an earlier conversation is gone: what the monitor's rules read, as they never make a chat (GtLTranscript>>#liveChat)."

	^ transcript liveChat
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
GtLAgentConversation >> noteCancelsKeptIn: aChat [
	"My chat was made (GtLTranscript>>#announceChatMade): each of my runs notes the cancel it kept while the chat was not made (GtLAgentRun>>#notePendingCancelIn:chat:)."

	aChat
		critical: [ runs do: [ :each | each notePendingCancelIn: self chat: aChat ] ]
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
	"A conversation shown from its transcript alone has no id and no run, and never gets them: it prints as its transcript file."

	(conversationId isNil and: [ runs isEmpty and: [ self transcriptFile notNil ] ])
		ifTrue: [ ^ aStream
				nextPutAll: 'Conversation of the transcript file ';
				nextPutAll: self transcriptFile basename ].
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
	"One key at a time, as a merge takes it from disk: the keys of writtenDictionary are read, any other is kept as it is on disk, and written back. An origin that is not a record, as another writer may have put there, is kept the same way. Another transcript file is another transcript, with the snapshot persisted with it."

	| aValue |
	aValue := aDictionary at: aKey ifAbsent: [ nil ].
	aKey = 'conversationId' ifTrue: [ ^ conversationId := aValue ].
	aKey = 'identityMode'
		ifTrue: [ ^ identityMode := (aValue ifNil: [ #preAssigned ]) asSymbol ].
	aKey = 'transcript'
		ifTrue: [ | aTranscript |
			aTranscript := transcript.
			self transcriptFile: (aValue ifNotNil: [ aLayout fileAt: aValue ]).
			transcript == aTranscript
				ifFalse: [ transcript snapshot: (aDictionary at: 'activity' ifAbsent: [ nil ]) ].
			^ transcript ].
	(aKey = 'origin' and: [ aValue isNil or: [ aValue isDictionary ] ])
		ifTrue: [ self unknownKeys removeKey: aKey ifAbsent: [ nil ].
			^ origin := aValue ifNotNil: [ self originFrom: aValue in: aLayout ] ].
	aKey = 'activity' ifTrue: [ ^ transcript snapshot: aValue ].
	(aDictionary includesKey: aKey)
		ifTrue: [ self unknownKeys at: aKey put: aValue ]
		ifFalse: [ self unknownKeys removeKey: aKey ifAbsent: [ nil ] ]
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

{ #category : 'activity' }
GtLAgentConversation >> readTranscriptWith: anAgentKind maxChunks: aCount [
	"Called only by the monitor."

	^ transcript readWith: anAgentKind maxChunks: aCount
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
	runs := OrderedCollection new.
	transcript := GtLTranscript on: nil
]

{ #category : 'activity' }
GtLAgentConversation >> snapshot: aDictionary [
	transcript snapshot: aDictionary
]

{ #category : 'activity' }
GtLAgentConversation >> title [
	^ transcript title
]

{ #category : 'accessing' }
GtLAgentConversation >> transcript [
	"My GtLTranscript: the file, its reader, the activity read from it and the snapshot persisted of it, which change together."

	^ transcript
]

{ #category : 'accessing' }
GtLAgentConversation >> transcript: aTranscript [
	"A whole transcript, as a tool that shows a transcript file without a work session gives it."

	transcript := aTranscript
]

{ #category : 'accessing' }
GtLAgentConversation >> transcriptFile [
	^ transcript file
]

{ #category : 'accessing' }
GtLAgentConversation >> transcriptFile: aFileOrNil [
	"Another file is another transcript: its reader, activity and snapshot start empty. The same file keeps what was read of it."

	(aFileOrNil notNil
		and: [ self transcriptFile notNil
				and: [ self transcriptFile fullName = aFileOrNil fullName ] ])
		ifTrue: [ ^ self ].
	transcript := GtLTranscript on: aFileOrNil
]

{ #category : 'accessing' }
GtLAgentConversation >> transcriptReader [
	^ transcript reader
]

{ #category : 'gt-extensions' }
GtLAgentConversation >> treeChildren [
	^ runs reversed
]

{ #category : 'accessing' }
GtLAgentConversation >> turns [
	"My turns as the chat of my transcript shows them, without the turn of a prompt it does not show yet, read under its lock."

	| aChat |
	aChat := self chat.
	^ aChat critical: [ aChat turns asArray ]
]

{ #category : 'converting' }
GtLAgentConversation >> writtenDictionary [
	| aDictionary |
	aDictionary := OrderedDictionary new
			at: 'conversationId' put: conversationId;
			at: 'identityMode' put: identityMode;
			at: 'transcript'
				put: (self transcriptFile ifNotNil: [ :aFile | aFile fullName ]);
			yourself.
	origin ifNotNil: [ aDictionary at: 'origin' put: origin asSpecDictionary ].
	^ aDictionary
		at: 'activity' put: self activitySnapshot;
		at: 'runs' put: (runs collect: [ :each | each asDictionary ]) asArray;
		yourself
]
