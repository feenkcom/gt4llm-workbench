"
I am the agent part of a work session: its conversations and their runs, the current conversation and run, and the launch core around a launch mode's steps (a pending run before anything starts, the outcome the mode reports, a failure for a run still pending when its operation ends). The work session persists and announces; I decide what the agent's runs are.
"
Class {
	#name : 'GtLWorkSessionAgent',
	#superclass : 'Object',
	#instVars : [
		'workSession',
		'conversations'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'instance creation' }
GtLWorkSessionAgent class >> workSession: aWorkSession conversations: aCollection [
	^ self new setWorkSession: aWorkSession conversations: aCollection
]

{ #category : 'launching' }
GtLWorkSessionAgent >> abandon: aRun after: anOperation [
	(workSession spec launchMode
		abandon: aRun
		in: workSession
		after: anOperation)
		ifNotNil: [ :aReport | 
			(anOperation failedStep
				ifNil: [ anOperation steps detect: [ :each | each state = #cancelled ] ifNone: [ nil ] ])
				ifNotNil: [ :aStep | 
					aStep
						message: (aStep message ifNil: [ '' ] ifNotNil: [ :aMessage | aMessage , '; ' ])
								, aReport ] ]
]

{ #category : 'launching' }
GtLWorkSessionAgent >> addContinued: aConversation [
	"Brought in from an agent's own store; it replaces its record awaiting the import."

	conversations
		removeAll: (conversations
				select: [ :each | 
					each conversationId = aConversation conversationId
						and: [ each isAwaitingImport ] ]).
	conversations add: aConversation
]

{ #category : 'launching' }
GtLWorkSessionAgent >> awaitImportOf: aConversationToContinue identityMode: aSymbol [
	(conversations
		anySatisfy: [ :each | each conversationId = aConversationToContinue conversationId ])
		ifTrue: [ ^ self ].
	conversations
		add: ((GtLAgentConversation
				id: aConversationToContinue conversationId
				identityMode: aSymbol)
				origin: aConversationToContinue;
				yourself)
]

{ #category : 'accessing' }
GtLWorkSessionAgent >> conversationAwaitingImport [
	^ conversations detect: [ :each | each isAwaitingImport ] ifNone: [ nil ]
]

{ #category : 'accessing' }
GtLWorkSessionAgent >> conversationOf: aRun [
	^ conversations detect: [ :each | each runs includes: aRun ] ifNone: [ nil ]
]

{ #category : 'accessing' }
GtLWorkSessionAgent >> conversations [
	^ conversations
]

{ #category : 'printing' }
GtLWorkSessionAgent >> conversationsText [
	| aRunCount |
	aRunCount := conversations
			inject: 0
			into: [ :aSum :each | aSum + each runs size ].
	^ conversations size printString , ' '
		, ('conversation' asPluralBasedOn: conversations size) , ', '
		, aRunCount printString , ' ' , ('run' asPluralBasedOn: aRunCount)
]

{ #category : 'accessing' }
GtLWorkSessionAgent >> currentConversation [
	"The last conversation with a started run, or brought in from an agent's own store: its launch continues it."

	^ conversations reversed
		detect: [ :each | each hasStartedRun or: [ each hasOrigin and: [ each isAwaitingImport not ] ] ]
		ifNone: [ nil ]
]

{ #category : 'accessing' }
GtLWorkSessionAgent >> currentRun [
	"The latest started run of the current conversation: the agent process that is or was alive."

	^ self currentConversation
		ifNotNil: [ :aConversation | aConversation latestStartedRun ]
]

{ #category : 'private - launch' }
GtLWorkSessionAgent >> endPending: aRun after: anOperation at: aStepLabel [
	"A run still pending when its launch operation ended failed at the step that stopped it, or was cancelled there."

	anOperation isCancelled ifTrue: [ ^ aRun cancelAt: aStepLabel ].
	aRun
		failAt: aStepLabel
		because: (anOperation isDone ifTrue: [ 'no outcome reported' ] ifFalse: [ 'failed' ])
]

{ #category : 'accessing' }
GtLWorkSessionAgent >> firstPrompt [
	conversations
		do: [ :aConversation | 
			aConversation runs
				do: [ :aRun | (aRun prompt ifNil: [ '' ]) ifNotEmpty: [ :aPrompt | ^ aPrompt ] ] ].
	^ nil
]

{ #category : 'gt-extensions' }
GtLWorkSessionAgent >> gtConversationsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Conversations';
		priority: 10;
		question: 'Which conversations did this agent have, how many runs each, and how did the latest one end?';
		items: [ self conversations reversed ];
		column: 'Conversation'
			text: [ :each | each conversationId ifNil: [ 'not captured yet' ] ]
			width: 280;
		column: 'Runs'
			text: [ :each | each runs size ]
			width: 50;
		column: 'Latest run'
			text: [ :each | each runs ifEmpty: [ '' ] ifNotEmpty: [ :theRuns | theRuns last outcomeText ] ]
]

{ #category : 'gt-extensions' }
GtLWorkSessionAgent >> gtOverviewFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Overview';
		priority: 5;
		question: 'Which conversation and run are current, was the run alive at the last probe, and how does a user continue it outside the workbench?';
		items: [ {'Conversations' -> self conversations size.
				'Current conversation' -> self currentConversation.
				'Current run' -> self currentRun.
				'Liveness (last probe)'
					-> (workSession facts
							ifNil: [ 'not probed yet' ]
							ifNotNil: [ :theFacts | theFacts agentLiveness ]).
				'Resume line' -> self resumeLine} ];
		column: 'What'
			text: [ :each | each key ]
			width: 150;
		column: 'Value' text: [ :each | each value ifNil: [ '' ] ];
		send: [ :each | each value ]
]

{ #category : 'testing' }
GtLWorkSessionAgent >> hasRuns [
	^ conversations anySatisfy: [ :each | each runs notEmpty ]
]

{ #category : 'testing' }
GtLWorkSessionAgent >> isRunAlive [
	"Fresh, from the launch mode, not from the cached facts."

	^ self currentRun notNil
		and: [ workSession launchMode isRunning: self currentRun in: workSession ]
]

{ #category : 'accessing' }
GtLWorkSessionAgent >> lastResponse [
	"The current conversation's last answer (a GtLAgentResponse), or nil before the agent answered."

	^ self currentConversation
		ifNotNil: [ :aConversation | aConversation lastResponse ]
]

{ #category : 'accessing' }
GtLWorkSessionAgent >> latestRun [
	"The most recent launch, whatever its outcome."

	| theRuns |
	theRuns := conversations flatCollect: [ :each | each runs ].
	theRuns ifEmpty: [ ^ nil ].
	^ theRuns
		inject: theRuns first
		into: [ :aLatest :each | 
			(each startedAt notNil
				and: [ aLatest startedAt isNil or: [ each startedAt >= aLatest startedAt ] ])
				ifTrue: [ each ]
				ifFalse: [ aLatest ] ]
]

{ #category : 'launching' }
GtLWorkSessionAgent >> launchToRun: anAgentLaunch [
	"Continuing a conversation that was never prompted starts a new one on the same MCP services: there is nothing to load."

	| aConversation |
	aConversation := self currentConversation.
	(anAgentLaunch isResume
		and: [ aConversation notNil and: [ aConversation canBeResumed not ] ])
		ifFalse: [ ^ anAgentLaunch ].
	^ anAgentLaunch asNewConversation
		onMcpServiceNamed: ((aConversation lastMcpServiceNames
				select: [ :each | (workSession mcpServiceNamed: each) notNil ])
				ifEmpty: [ nil ]
				ifNotEmpty: [ :theNames | theNames first ]);
		yourself

]

{ #category : 'persistence' }
GtLWorkSessionAgent >> mergeConversationsFrom: aDescriptorOnDisk base: aDescriptorOrNil [
	"Another object may have written this file since the work session read it (a second workbench on the root, a stale row). Its conversations and runs are kept; a conversation both know is merged per key against what was read; a conversation that was read and is no longer here is not brought back."

	| theBase aLayout |
	aLayout := workSession workbench layout.
	theBase := aDescriptorOrNil
			ifNil: [ #() ]
			ifNotNil: [ aDescriptorOrNil conversations ].
	aDescriptorOnDisk conversations
		do: [ :aDictionary | 
			(conversations
				detect: [ :each | each isPersistedAs: aDictionary ]
				ifNone: [ nil ])
				ifNil: [ | aConversation |
					aConversation := GtLAgentConversation
							fromDictionary: aDictionary
							in: aLayout.
					(theBase anySatisfy: [ :each | aConversation isPersistedAs: each ])
						ifFalse: [ conversations add: aConversation ] ]
				ifNotNil: [ :aConversation | 
					aConversation
						mergeFrom: aDictionary
						base: (theBase
								detect: [ :each | aConversation isPersistedAs: each ]
								ifNone: [ nil ])
						in: aLayout ] ]
]

{ #category : 'launching' }
GtLWorkSessionAgent >> prepare: aRun for: anAgentLaunch [
	"A pending run in its conversation, persisted before the launch mode starts anything. It keeps the settings it starts with, so the next run's can differ."

	| aSpec theMcpServiceNames aConversation aLaunchId |
	aSpec := workSession spec.
	theMcpServiceNames := anAgentLaunch mcpServiceNamesIn: workSession.
	aConversation := anAgentLaunch isResume
			ifTrue: [ self currentConversation
					ifNil: [ self error: 'there is no started conversation to continue' ] ]
			ifFalse: [ conversations
					add: (aSpec agentKind newConversationIn: workSession) ].
	aLaunchId := workSession environment idGenerator newLaunchId.
	aRun
		launchId: aLaunchId;
		launchModeName: aSpec launchMode jsonType;
		prompt: (workSession promptFor: anAgentLaunch prompt);
		mcpServiceNames: theMcpServiceNames;
		mcpConfigurationFileName: 'mcp-' , aLaunchId , '.json';
		claudeSettings: aSpec agentKind settingsDictionaryForARun;
		startedAt: workSession now;
		startedBy: #manager.
	aConversation runs add: aRun.
	workSession writeDescriptor.
	^ aRun
]

{ #category : 'printing' }
GtLWorkSessionAgent >> printOn: aStream [
	aStream
		nextPutAll: 'Agent of ';
		print: workSession name;
		nextPutAll: ': ';
		nextPutAll: self conversationsText
]

{ #category : 'launching' }
GtLWorkSessionAgent >> record: aLaunchOutcome of: aRun step: aStep [
	"The launch mode's last start step answers the outcome; it is recorded here, and a run that did not start fails that step."

	aRun
		outcome: (aLaunchOutcome isStarted
				ifTrue: [ aLaunchOutcome ]
				ifFalse: [ aLaunchOutcome atStep: aStep label ]).
	workSession writeDescriptor.
	aLaunchOutcome isStarted ifFalse: [ self error: aLaunchOutcome message ].
	aStep message: aLaunchOutcome message.
	^ aLaunchOutcome
]

{ #category : 'launching' }
GtLWorkSessionAgent >> recordOutcomeOf: aRun after: anOperation [
	"A run that did not start is abandoned: what its launch mode started outside this VM is stopped."

	| aStepLabel |
	aStepLabel := anOperation endStep ifNotNil: [ :aStep | aStep label ].
	aRun isPending
		ifTrue: [ self
				endPending: aRun
				after: anOperation
				at: aStepLabel ]
		ifFalse: [ aRun noteFailedStepIfUnknown: aStepLabel ].
	aRun isStarted ifFalse: [ self abandon: aRun after: anOperation ].
	workSession writeDescriptor
]

{ #category : 'accessing' }
GtLWorkSessionAgent >> resumeLine [
	^ self currentConversation
		ifNotNil: [ :aConversation | workSession launchMode resumeLineFor: aConversation in: workSession ]
]

{ #category : 'accessing' }
GtLWorkSessionAgent >> runWithLaunchId: aString [
	conversations
		do: [ :each | (each runWithLaunchId: aString) ifNotNil: [ :aRun | ^ aRun ] ].
	^ nil
]

{ #category : 'initialization' }
GtLWorkSessionAgent >> setWorkSession: aWorkSession conversations: aCollection [
	workSession := aWorkSession.
	conversations := aCollection asOrderedCollection
]
