"
I am the facts of what an agent did in one conversation, as its transcript says: the title, the tokens by model, the context size and its samples, the tool it runs, the first prompt, the counts of messages and records, the malformed lines and the agent version. I keep no turn, no tool call and no record: the turns are those of the transcript's chat ({{gtMethod:GtLTranscript>>#chat}}, {{gtMethod:GtLAgentConversation>>#chat}}), which every view reads.

A {{gtClass:GtLAgentActivityBuilder}} fills me from the entries of the transcript. It uses my agent-neutral messages ({{gtMethod:GtLAgentActivity>>#addPrompt:}}, {{gtMethod:GtLAgentActivity>>#addAnswerText:}}, {{gtMethod:GtLAgentActivity>>#noteToolStarted:id:}}, {{gtMethod:GtLAgentActivity>>#noteTurnEnded}} and the others), so I know no agent's format. My title is the agent's custom or AI title, else the first line of the first prompt ({{gtMethod:GtLAgentActivity>>#firstPrompt}}).

My tokens are those of the main conversation, each request counted once. Claude Code counts a subagent's requests apart, in the subagent's own file. My Tokens with subagents view adds them; my transcript reads them when the view is shown ({{gtMethod:GtLTranscript>>#tokensByModelWithSubagents}}). A workbench image persists only my {{gtMethod:GtLAgentActivity>>#snapshot}}, which a row needs before the transcript is read again.
"
Class {
	#name : 'GtLAgentActivity',
	#superclass : 'Object',
	#instVars : [
		'customTitle',
		'aiTitle',
		'messageCount',
		'currentTool',
		'runningCalls',
		'tokensByModel',
		'latestModel',
		'contextSize',
		'lastActivity',
		'agentVersion',
		'malformedLines',
		'recordCount',
		'firstPrompt',
		'contextSamples',
		'workSession',
		'agentColor',
		'working',
		'contextWindow',
		'transcript'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'accessing' }
GtLAgentActivity class >> totalOf: theCountsByModel [
	"All the tokens of counts per model (each a dictionary of input, output, cacheCreation and cacheRead), together."

	^ theCountsByModel
		inject: 0
		into: [ :aSum :each | aSum + (each inject: 0 into: [ :aModelSum :aCount | aModelSum + aCount ]) ]
]

{ #category : 'consuming' }
GtLAgentActivity >> addAnswerText: aString [
	"An answer of the agent: one message more (an agent that records one answer in several records has the copies left out before: GtLCodexDecoder marks them isRepeat)."

	(aString isNil or: [ aString trimBoth isEmpty ]) ifTrue: [ ^ self ].
	messageCount := messageCount + 1
]

{ #category : 'consuming' }
GtLAgentActivity >> addCommand: aString [
	"A slash command the user typed (GtLClaudeCodeDecoder>>#commandOf:): one message more; no tool runs any more."

	aString isEmpty ifTrue: [ ^ self ].
	messageCount := messageCount + 1.
	self forgetRunningCalls
]

{ #category : 'consuming' }
GtLAgentActivity >> addPrompt: aString [
	"A prompt of the user: one message more, no tool runs any more, and the first prompt names the conversation until the agent titles it; what its agent injects is left out before (GtLClaudeCodeDecoder class>>#injectedTagNames)."

	aString isEmpty ifTrue: [ ^ self ].
	messageCount := messageCount + 1.
	self forgetRunningCalls.
	firstPrompt ifNil: [ firstPrompt := aString ]
]

{ #category : 'consuming' }
GtLAgentActivity >> addTokens: theCounts model: aModel contextSize: anInteger [
	"theCounts are keyed as my totals per model (input, output, cacheCreation, cacheRead); anInteger is the context after them."

	| theTotals |
	latestModel := aModel.
	theTotals := tokensByModel
			at: aModel
			ifAbsentPut: [ OrderedDictionary new
					at: 'input' put: 0;
					at: 'output' put: 0;
					at: 'cacheCreation' put: 0;
					at: 'cacheRead' put: 0;
					yourself ].
	theCounts
		keysAndValuesDo: [ :aKey :aCount | theTotals at: aKey put: (theTotals at: aKey ifAbsent: [ 0 ]) + aCount ].
	contextSize := anInteger.
	self contextSamples add: lastActivity -> contextSize
]

{ #category : 'accessing' }
GtLAgentActivity >> agentColor [
	"The colour the agent last took (/color writes an agent-color record), or nil."

	^ agentColor
]

{ #category : 'consuming' }
GtLAgentActivity >> agentColor: aString [
	agentColor := aString
]

{ #category : 'accessing' }
GtLAgentActivity >> agentVersion [
	^ agentVersion
]

{ #category : 'accessing' }
GtLAgentActivity >> agentVersion: aString [
	agentVersion := aString
]

{ #category : 'accessing' }
GtLAgentActivity >> aiTitle [
	^ aiTitle
]

{ #category : 'consuming' }
GtLAgentActivity >> aiTitle: aString [
	aiTitle := aString
]

{ #category : 'accessing' }
GtLAgentActivity >> contextSamples [
	"Context size after each message, with its time: the series of the overview's context chart."

	^ contextSamples ifNil: [ contextSamples := OrderedCollection new ]
]

{ #category : 'accessing' }
GtLAgentActivity >> contextSize [
	^ contextSize
]

{ #category : 'accessing' }
GtLAgentActivity >> contextWindow [
	"The size of the model's context window when the transcript says it (Codex's token counts), else nil."

	^ contextWindow
]

{ #category : 'consuming' }
GtLAgentActivity >> contextWindow: anInteger [
	contextWindow := anInteger
]

{ #category : 'accessing' }
GtLAgentActivity >> currentTool [
	^ currentTool
]

{ #category : 'accessing' }
GtLAgentActivity >> customTitle [
	^ customTitle
]

{ #category : 'consuming' }
GtLAgentActivity >> customTitle: aString [
	customTitle := aString
]

{ #category : 'accessing' }
GtLAgentActivity >> firstPrompt [
	"The first prompt the transcript shows, or nil: it names the conversation until the agent titles it (title)."

	^ firstPrompt
]

{ #category : 'consuming' }
GtLAgentActivity >> forgetRunningCalls [
	"No call runs any more: a prompt, a command or the end of the turn came."

	runningCalls := OrderedCollection new.
	currentTool := nil
]

{ #category : 'gt-extensions' }
GtLAgentActivity >> gtSummaryFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Activity';
		priority: 10;
		question: 'What does the transcript say of the conversation as a whole: its title, the running tool, how big is its context and how much has it done? Its turns are those of its chat (GtLTranscript>>#chat).';
		items: [ {'Title' -> self title.
				'Running tool' -> currentTool.
				'Context size' -> contextSize.
				'Messages' -> messageCount.
				'Tokens of the main conversation' -> self totalTokens.
				'Last activity' -> lastActivity.
				'Agent version' -> agentVersion.
				'Records read' -> recordCount.
				'Malformed lines' -> malformedLines} ];
		column: 'Property' text: [ :each | each key ];
		column: 'Value'
			text: [ :each | (each value ifNil: [ '' ]) gtDisplayString ifEmpty: [ '—' ] ];
		send: [ :each | each value ]
]

{ #category : 'gt-extensions' }
GtLAgentActivity >> gtTokensFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Tokens';
		priority: 40;
		question: 'How many tokens did the main conversation use per model, each request once (by message id)? Its subagents are counted apart (Tokens with subagents).';
		items: [ tokensByModel associations ];
		column: 'Model' text: [ :each | each key ];
		column: 'Input'
			text: [ :each | each value at: 'input' ]
			width: 70;
		column: 'Output'
			text: [ :each | each value at: 'output' ]
			width: 70;
		column: 'Cache creation'
			text: [ :each | each value at: 'cacheCreation' ]
			width: 100;
		column: 'Cache read'
			text: [ :each | each value at: 'cacheRead' ]
			width: 90
]

{ #category : 'gt-extensions' }
GtLAgentActivity >> gtTokensWithSubagentsFor: aView [
	<gtView>
	(transcript isNil or: [ transcript storedSession isNil ])
		ifTrue: [ ^ aView empty ].
	^ aView columnedList
		title: 'Tokens with subagents';
		priority: 41;
		question: 'How many tokens did the conversation use with its subagents, per model, as Claude Code''s session totals count them (read from the subagents'' files when this view is shown), and how many subagent calls are not counted because their file is gone?';
		items: [ self tokensWithSubagentsRows ];
		column: 'Model' text: [ :each | each key ];
		column: 'Input'
			text: [ :each | 
				each value
					ifNil: [ '' ]
					ifNotNil: [ :theCounts | theCounts at: 'input' ifAbsent: [ 0 ] ] ]
			width: 70;
		column: 'Output'
			text: [ :each | 
				each value
					ifNil: [ '' ]
					ifNotNil: [ :theCounts | theCounts at: 'output' ifAbsent: [ 0 ] ] ]
			width: 70;
		column: 'Cache creation'
			text: [ :each | 
				each value
					ifNil: [ '' ]
					ifNotNil: [ :theCounts | theCounts at: 'cacheCreation' ifAbsent: [ 0 ] ] ]
			width: 100;
		column: 'Cache read'
			text: [ :each | 
				each value
					ifNil: [ '' ]
					ifNotNil: [ :theCounts | theCounts at: 'cacheRead' ifAbsent: [ 0 ] ] ]
			width: 90
]

{ #category : 'initialization' }
GtLAgentActivity >> initialize [
	super initialize.
	self reset
]

{ #category : 'accessing' }
GtLAgentActivity >> isWorking [
	"Whether the transcript says that the agent works on a turn (a turn started and did not end), or nil when its records do not say (Claude Code's transcripts)."

	^ working
]

{ #category : 'accessing' }
GtLAgentActivity >> lastActivity [
	^ lastActivity
]

{ #category : 'accessing' }
GtLAgentActivity >> latestModel [
	"The model the transcript named last; nil before any usage."

	^ latestModel
]

{ #category : 'accessing' }
GtLAgentActivity >> malformedLines [
	^ malformedLines
]

{ #category : 'accessing' }
GtLAgentActivity >> messageCount [
	^ messageCount
]

{ #category : 'consuming' }
GtLAgentActivity >> noteRecords: aCount malformed: aMalformedCount lastAt: aDateAndTimeOrNil [
	"A read gave aCount more records and aMalformedCount lines that are no records; its last record time, when there is one, is the last activity."

	recordCount := recordCount + aCount.
	malformedLines := malformedLines + aMalformedCount.
	aDateAndTimeOrNil ifNotNil: [ lastActivity := aDateAndTimeOrNil ]
]

{ #category : 'consuming' }
GtLAgentActivity >> noteTime: aDateAndTime [
	"The time of the record just read: the last activity."

	lastActivity := aDateAndTime
]

{ #category : 'consuming' }
GtLAgentActivity >> noteToolEndedOf: aToolUseId [
	"A result came for the call of aToolUseId: its tool runs no more, and the running tool is the last call started that has no result yet (runningCalls), so that, when the agent runs calls in parallel, the result of either leaves the other running. A result of no known call (without an id, or while a call started without one runs) ends them all."

	| aRunning |
	aRunning := self runningCalls
			detect: [ :each | each key = aToolUseId ]
			ifNone: [ nil ].
	(aToolUseId isNil
		or: [ aRunning isNil
				and: [ self runningCalls anySatisfy: [ :each | each key isNil ] ] ])
		ifTrue: [ ^ self forgetRunningCalls ].
	aRunning ifNotNil: [ self runningCalls remove: aRunning ].
	currentTool := self runningCalls
			ifEmpty: [ nil ]
			ifNotEmpty: [ :theCalls | theCalls last value ]
]

{ #category : 'consuming' }
GtLAgentActivity >> noteToolStarted: aToolName id: aToolUseId [
	"The agent started the call aToolUseId of aToolName: it is the running tool until its result comes, or until a call started after it while it runs has no result yet (noteToolEndedOf:)."

	self runningCalls add: aToolUseId -> aToolName.
	currentTool := aToolName
]

{ #category : 'consuming' }
GtLAgentActivity >> noteTurnEnded [
	"The transcript says that the agent ended its current turn (Claude Code's turn_duration, Codex's task_complete): no tool runs any more."

	self forgetRunningCalls
]

{ #category : 'consuming' }
GtLAgentActivity >> noteWorking: aBoolean [
	working := aBoolean
]

{ #category : 'accessing' }
GtLAgentActivity >> outputTokens [
	^ tokensByModel inject: 0 into: [ :aSum :each | aSum + (each at: 'output') ]
]

{ #category : 'printing' }
GtLAgentActivity >> printOn: aStream [
	aStream
		nextPutAll: (self title ifNil: [ 'no activity yet' ]);
		nextPutAll: ' · context ';
		print: contextSize;
		nextPutAll: ' · ';
		print: messageCount;
		nextPutAll: ' messages'
]

{ #category : 'accessing' }
GtLAgentActivity >> recordCount [
	^ recordCount
]

{ #category : 'initialization' }
GtLAgentActivity >> reset [
	customTitle := nil.
	aiTitle := nil.
	messageCount := 0.
	self forgetRunningCalls.
	tokensByModel := OrderedDictionary new.
	latestModel := nil.
	contextSize := 0.
	malformedLines := 0.
	recordCount := 0.
	firstPrompt := nil.
	contextSamples := OrderedCollection new.
	working := nil.
	contextWindow := nil
]

{ #category : 'accessing' }
GtLAgentActivity >> runningCalls [
	"The calls the agent started that have no result yet, in the order it started them, each its tool use id -> its tool's name: the last is the running tool (currentTool)."

	^ runningCalls ifNil: [ runningCalls := OrderedCollection new ]
]

{ #category : 'converting' }
GtLAgentActivity >> snapshot [
	"What a row needs before its transcript is read again after a workbench image restart."

	^ OrderedDictionary new
		at: 'title' put: self title;
		at: 'messageCount' put: messageCount;
		at: 'outputTokens' put: self outputTokens;
		at: 'contextSize' put: contextSize;
		at: 'lastActivity' put: (lastActivity ifNotNil: [ lastActivity printString ]);
		at: 'agentVersion' put: agentVersion;
		yourself
]

{ #category : 'accessing' }
GtLAgentActivity >> title [
	^ customTitle
		ifNil: [ aiTitle
				ifNil: [ self firstPrompt
						ifNotNil: [ :aString | aString lines ifEmpty: [ aString ] ifNotEmpty: [ :theLines | theLines first ] ] ] ]
]

{ #category : 'accessing' }
GtLAgentActivity >> tokensByModel [
	^ tokensByModel
]

{ #category : 'gt-extensions' }
GtLAgentActivity >> tokensWithSubagentsRows [
	"One row per model of the tokens with subagents, then, when subagent files are gone, a row that says how many calls are not counted."

	| theRows aMissing |
	theRows := (transcript tokensByModelWithSubagents ifNil: [ Dictionary new ])
			associations asSortedCollection: [ :a :b | a key <= b key ].
	aMissing := transcript subagentCallsWithoutSidecar size.
	aMissing > 0
		ifTrue: [ theRows := theRows asArray
					, {('not counted: ' , aMissing printString
								, (aMissing = 1
										ifTrue: [ ' subagent call whose file is gone' ]
										ifFalse: [ ' subagent calls whose files are gone' ])) -> nil} ].
	^ theRows asArray
]

{ #category : 'accessing' }
GtLAgentActivity >> totalTokens [
	"All the tokens of the main conversation, input and output together: its subagents' are counted apart (GtLTranscript>>#tokensByModelWithSubagents)."

	^ self class totalOf: tokensByModel
]

{ #category : 'accessing' }
GtLAgentActivity >> transcript [
	"The transcript that fills me (GtLTranscript), or nil for an activity built without one."

	^ transcript
]

{ #category : 'accessing' }
GtLAgentActivity >> transcript: aTranscript [
	transcript := aTranscript
]

{ #category : 'accessing' }
GtLAgentActivity >> workSession [
	^ workSession
]

{ #category : 'accessing' }
GtLAgentActivity >> workSession: aWorkSession [
	workSession := aWorkSession
]
