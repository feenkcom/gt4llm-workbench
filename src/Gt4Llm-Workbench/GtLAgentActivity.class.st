"
I am what an agent did in one conversation, as its transcript says: the turns, the title, the tokens, the context size and what the agent is doing.

A {{gtClass:GtLAgentActivityBuilder}} fills me from the entries of the transcript. It uses my agent-neutral messages ({{gtMethod:GtLAgentActivity>>#addPrompt:}}, {{gtMethod:GtLAgentActivity>>#addAnswerText:}}, {{gtMethod:GtLAgentActivity>>#addToolCall:}}, {{gtMethod:GtLAgentActivity>>#noteTurnEnded}} and the others), so I know no agent's format. My turns ({{gtClass:GtLAgentTurn}}) hold the prompts, the texts and the tool calls. My title is the agent's custom or AI title, else the first line of the first prompt. The work session that reads me gives me itself, and I pass it on to the tool calls I record, so they can be looked up in its image.

My tokens are those of the main conversation, each request counted once. Claude Code counts a sub-agent's requests apart, in the sub-agent's own file. My Tokens with sub-agents view adds them; my transcript reads them when the view is shown ({{gtMethod:GtLTranscript>>#tokensByModelWithSubagents}}). My Turns view marks what a rewind or a retry left off the latest branch, which is the one Claude Code resumes. A workbench image persists only my {{gtMethod:GtLAgentActivity>>#snapshot}}, which a row needs before the transcript is read again.
"
Class {
	#name : 'GtLAgentActivity',
	#superclass : 'Object',
	#instVars : [
		'customTitle',
		'aiTitle',
		'messageCount',
		'currentTool',
		'tokensByModel',
		'latestModel',
		'contextSize',
		'lastActivity',
		'agentVersion',
		'malformedLines',
		'recordCount',
		'turns',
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
	"An answer of the agent in the current turn, after the texts it has: an agent that records one answer in several records has the copies left out before (GtLCodexDecoder marks them isRepeat)."

	| aTurn |
	(aString isNil or: [ aString trimBoth isEmpty ]) ifTrue: [ ^ self ].
	aTurn := self currentTurn.
	aTurn noteTime: lastActivity.
	messageCount := messageCount + 1.
	aTurn addText: aString
]

{ #category : 'consuming' }
GtLAgentActivity >> addCommand: aString [
	"A slash command the user typed (GtLClaudeCodeDecoder>>#commandOf:) starts a turn as a prompt does, marked as a command."

	aString isEmpty ifTrue: [ ^ self ].
	self addPrompt: aString.
	turns last beCommand
]

{ #category : 'consuming' }
GtLAgentActivity >> addPrompt: aString [
	"A prompt of the user starts a turn; what its agent injects is left out before (GtLClaudeCodeDecoder class>>#injectedTagNames)."

	aString isEmpty ifTrue: [ ^ self ].
	messageCount := messageCount + 1.
	currentTool := nil.
	turns add: (GtLAgentTurn prompt: aString at: lastActivity)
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
	self contextSamples add: lastActivity -> contextSize.
	self currentTurn
		addOutputTokens: (theCounts at: 'output' ifAbsent: [ 0 ])
		contextSize: contextSize
]

{ #category : 'consuming' }
GtLAgentActivity >> addToolCall: aToolCall [
	"A tool call the agent started in the current turn."

	currentTool := aToolCall name.
	self currentTurn
		noteTime: lastActivity;
		addToolCall: aToolCall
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
GtLAgentActivity >> allToolCalls [
	^ turns flatCollect: [ :each | each toolCalls ]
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
GtLAgentActivity >> currentTurn [
	turns ifEmpty: [ turns add: (GtLAgentTurn beforeFirstPromptAt: lastActivity) ].
	^ turns last
]

{ #category : 'accessing' }
GtLAgentActivity >> customTitle [
	^ customTitle
]

{ #category : 'consuming' }
GtLAgentActivity >> customTitle: aString [
	customTitle := aString
]

{ #category : 'consuming' }
GtLAgentActivity >> endToolCall: aToolCall result: aContent failed: aBoolean [
	aToolCall
		result: aContent failed: aBoolean;
		endedAt: lastActivity.
	currentTool = aToolCall name ifTrue: [ currentTool := nil ].
	self currentTurn noteTime: lastActivity
]

{ #category : 'consuming' }
GtLAgentActivity >> endToolCallWithId: anId result: aContent failed: aBoolean [
	"The result of a tool call of the current turn: no tool runs any more, and the call of anId, when the turn has it, ends with aContent."

	currentTool := nil.
	turns ifEmpty: [ ^ self ].
	turns last noteTime: lastActivity.
	(turns last toolCallWithId: anId)
		ifNotNil: [ :aToolCall | 
			aToolCall
				result: aContent failed: aBoolean;
				endedAt: lastActivity ]
]

{ #category : 'accessing' }
GtLAgentActivity >> firstPrompt [
	^ turns
		detect: [ :each | each prompt notNil ]
		ifFound: [ :aTurn | aTurn prompt ]
		ifNone: [ nil ]
]

{ #category : 'gt-extensions' }
GtLAgentActivity >> gtPromptsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Prompts';
		priority: 20;
		question: 'What did the user ask the agent, and when?';
		items: [ self prompts ];
		column: 'Time'
			text: [ :each | each key ifNil: [ '' ] ]
			width: 160;
		column: 'Prompt' text: [ :each | GtLAgentAnswer firstLineOf: each value ];
		send: [ :each | each value ]
]

{ #category : 'gt-extensions' }
GtLAgentActivity >> gtSummaryFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Activity';
		priority: 10;
		question: 'What is the agent doing now, how big is its context and how much has it done?';
		items: [ {'Title' -> self title.
				'Now in the transcript' -> (self nowText ifEmpty: [ 'no prompt yet' ]).
				'Context size' -> contextSize.
				'Messages' -> messageCount.
				'Tool calls' -> self toolCallCount.
				'Sub-agents' -> self subagents size.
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
		question: 'How many tokens did the main conversation use per model, each request once (by message id)? Its sub-agents are counted apart (Tokens with sub-agents).';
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
		title: 'Tokens with sub-agents';
		priority: 41;
		question: 'How many tokens did the conversation use with its sub-agents, per model, as Claude Code''s session totals count them (read from the sub-agents'' files when this view is shown), and how many sub-agent calls are not counted because their file is gone?';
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

{ #category : 'gt-extensions' }
GtLAgentActivity >> gtToolsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Tools';
		priority: 30;
		question: 'Which tools did the agent call, how often, and which sub-agents did it start?';
		items: [ | theCounts |
			theCounts := self toolCounts.
			(theCounts asSet
				asSortedCollection: [ :a :b | (theCounts occurrencesOf: a) >= (theCounts occurrencesOf: b) ])
				asArray , (self subagents collect: [ :each | 'sub-agent: ' , each ]) asArray ];
		column: 'Tool' text: [ :each | each ];
		column: 'Calls'
			text: [ :each | self toolCounts occurrencesOf: each ]
			width: 60
]

{ #category : 'gt-extensions' }
GtLAgentActivity >> gtTurnsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Turns';
		priority: 15;
		question: 'Which turns did the transcript give, as read, before a chat adds the turn the agent works on, and which of them a rewind or a retry left off the latest branch?';
		items: [ turns asArray ];
		column: '#'
			text: [ :each | turns identityIndexOf: each ]
			width: 35;
		column: 'Prompt'
			text: [ :each | 
				| aText |
				aText := (GtLAgentAnswer firstLineOf: each promptTitle) asRopedText.
				(self isOnLatestBranch: each)
					ifTrue: [ aText ]
					ifFalse: [ aText foreground: BrGlamorousColors disabledButtonTextColor ] ];
		column: 'Asked'
			text: [ :each | 
				each promptTime
					ifNil: [ '' ]
					ifNotNil: [ :aTime | aTime asLocal asTime print24 ] ]
			width: 65;
		column: 'Last record'
			text: [ :each | each lastTime ifNil: [ '' ] ifNotNil: [ :aTime | aTime asLocal asTime print24 ] ]
			width: 75;
		column: 'Texts'
			text: [ :each | each texts size ]
			width: 45;
		column: 'Tool calls'
			text: [ :each | each toolCalls size ]
			width: 65;
		column: 'In the transcript'
			text: [ :each | each transcriptEndText ]
			width: 100;
		column: 'Latest branch'
			text: [ :each | self latestBranchTextOf: each ]
			width: 220
]

{ #category : 'initialization' }
GtLAgentActivity >> initialize [
	super initialize.
	self reset
]

{ #category : 'branches' }
GtLAgentActivity >> isOnLatestBranch: anObject [
	"Whether one of my turns, texts or tool calls is on the latest branch of the transcript, the one Claude Code resumes; without a transcript everything is."

	^ transcript isNil or: [ transcript isOnLatestBranch: anObject ]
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
GtLAgentActivity >> lastPrompt [
	^ turns reversed
		detect: [ :each | each prompt notNil ]
		ifFound: [ :aTurn | aTurn prompt ]
		ifNone: [ nil ]
]

{ #category : 'accessing' }
GtLAgentActivity >> lastTool [
	^ self allToolCalls
		ifEmpty: [ nil ]
		ifNotEmpty: [ :theCalls | theCalls last name ]
]

{ #category : 'branches' }
GtLAgentActivity >> latestBranchTextOf: aTurn [
	"What of aTurn is not on the latest branch: empty when all of it is, 'not on it' when its prompt is not (a rewind left the turn), else its texts and tool calls that are not (a retried answer): 1 text not on it."

	| theParts aTextCount aCallCount |
	(self isOnLatestBranch: aTurn) ifFalse: [ ^ 'not on it' ].
	aTextCount := (aTurn texts reject: [ :each | self isOnLatestBranch: each ])
			size.
	aCallCount := (aTurn toolCalls reject: [ :each | self isOnLatestBranch: each ])
			size.
	theParts := OrderedCollection new.
	aTextCount > 0
		ifTrue: [ theParts
				add: aTextCount printString
						, (aTextCount = 1 ifTrue: [ ' text' ] ifFalse: [ ' texts' ]) ].
	aCallCount > 0
		ifTrue: [ theParts
				add: aCallCount printString
						, (aCallCount = 1 ifTrue: [ ' tool call' ] ifFalse: [ ' tool calls' ]) ].
	theParts ifEmpty: [ ^ '' ].
	^ (' and ' join: theParts) , ' not on it'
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
GtLAgentActivity >> noteLocalCommand [
	"The prompt of the current turn was a command the agent ran itself, without the model (Claude Code's /model or /cost): a command turn without a text or a tool call is no turn, and the turn before it stays the last. The output of such a command after a prompt removes nothing."

	| aTurn |
	turns ifEmpty: [ ^ self ].
	aTurn := turns last.
	(aTurn isCommand and: [ aTurn texts isEmpty and: [ aTurn toolCalls isEmpty ] ])
		ifTrue: [ turns removeLast ]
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
GtLAgentActivity >> noteTurnActivity [
	"A record of the agent in the current turn, whatever it holds: the turn lasts at least until its time."

	self currentTurn noteTime: lastActivity
]

{ #category : 'consuming' }
GtLAgentActivity >> noteTurnEnded [
	"The transcript says that the agent ended its current turn (Claude Code's turn_duration, Codex's task_complete)."

	turns ifNotEmpty: [ turns last noteEnded ]
]

{ #category : 'consuming' }
GtLAgentActivity >> noteTurnInterrupted [
	"The transcript says that the user interrupted the current turn (Claude Code's interrupt record, Codex's turn_aborted)."

	turns ifNotEmpty: [ turns last noteInterrupted ]
]

{ #category : 'consuming' }
GtLAgentActivity >> noteWorking: aBoolean [
	working := aBoolean
]

{ #category : 'accessing' }
GtLAgentActivity >> nowText [
	currentTool
		ifNotNil: [ ^ 'running ' , (GtLAgentToolCall displayNameOf: currentTool) ].
	^ self lastPrompt
		ifNil: [ '' ]
		ifNotNil: [ :aString | 'prompt: ' , (GtLAgentAnswer firstLineOf: aString) ]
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
GtLAgentActivity >> prompts [
	"Each prompt of my turns with its time."

	^ (turns select: [ :each | each prompt notNil ])
		collect: [ :each | each promptTime -> each prompt ]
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
	currentTool := nil.
	tokensByModel := OrderedDictionary new.
	latestModel := nil.
	contextSize := 0.
	malformedLines := 0.
	recordCount := 0.
	turns := OrderedCollection new.
	contextSamples := OrderedCollection new.
	working := nil.
	contextWindow := nil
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
GtLAgentActivity >> subagents [
	"What each sub-agent the agent started was given to do (the description of its Task or Agent tool call)."

	^ (self allToolCalls select: [ :each | each isSubagent ])
		collect: [ :each | (each input ifNil: [ Dictionary new ]) at: 'description' ifAbsent: [ each name ] ]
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
	"One row per model of the tokens with sub-agents, then, when sub-agent files are gone, a row that says how many calls are not counted."

	| theRows aMissing |
	theRows := (transcript tokensByModelWithSubagents ifNil: [ Dictionary new ])
			associations asSortedCollection: [ :a :b | a key <= b key ].
	aMissing := transcript subagentCallsWithoutSidecar size.
	aMissing > 0
		ifTrue: [ theRows := theRows asArray
					, {('not counted: ' , aMissing printString
								, (aMissing = 1
										ifTrue: [ ' sub-agent call whose file is gone' ]
										ifFalse: [ ' sub-agent calls whose files are gone' ])) -> nil} ].
	^ theRows asArray
]

{ #category : 'accessing' }
GtLAgentActivity >> toolCallCount [
	^ turns inject: 0 into: [ :aSum :each | aSum + each toolCalls size ]
]

{ #category : 'accessing' }
GtLAgentActivity >> toolCounts [
	^ (self allToolCalls collect: [ :each | each name ]) asBag
]

{ #category : 'accessing' }
GtLAgentActivity >> totalTokens [
	"All the tokens of the main conversation, input and output together: its sub-agents' are counted apart (GtLTranscript>>#tokensByModelWithSubagents)."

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
GtLAgentActivity >> turns [
	^ turns
]

{ #category : 'accessing' }
GtLAgentActivity >> workSession [
	^ workSession
]

{ #category : 'accessing' }
GtLAgentActivity >> workSession: aWorkSession [
	workSession := aWorkSession
]
