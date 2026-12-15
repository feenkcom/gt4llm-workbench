"
I am what an agent did in one conversation, as read from its transcript: title, prompts, messages, current and last tool, tool counts, sub-agents, tokens per model (deduplicated by message id), context size, last activity, agent version. The work session that reads me gives me itself, and I give it to the tool calls I record.
"
Class {
	#name : 'GtLAgentActivity',
	#superclass : 'Object',
	#instVars : [
		'customTitle',
		'aiTitle',
		'prompts',
		'messageCount',
		'currentTool',
		'lastTool',
		'toolCounts',
		'subagents',
		'tokensByModel',
		'latestModel',
		'seenMessageIds',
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
		'contextWindow'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'consuming' }
GtLAgentActivity >> addAnswerText: aString [
	"An answer of the agent in the current turn; a text the turn has already is not added again (an agent may record one answer in several records)."

	| aTurn |
	(aString isNil or: [ aString trimBoth isEmpty ]) ifTrue: [ ^ self ].
	aTurn := self currentTurn.
	aTurn noteTime: lastActivity.
	(aTurn texts includes: aString) ifTrue: [ ^ self ].
	messageCount := messageCount + 1.
	aTurn addText: aString
]

{ #category : 'consuming' }
GtLAgentActivity >> addPrompt: aString [
	"Texts that start with a tag are command output or reminders that Claude Code injects, not prompts of the user."

	(aString isEmpty or: [ aString first = $< ]) ifTrue: [ ^ self ].
	messageCount := messageCount + 1.
	currentTool := nil.
	prompts add: lastActivity -> aString.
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
	lastTool := aToolCall name.
	toolCounts add: aToolCall name.
	self currentTurn
		noteTime: lastActivity;
		addToolCall: aToolCall
]

{ #category : 'consuming' }
GtLAgentActivity >> addToolUse: aDictionary [
	| aName |
	aName := aDictionary at: 'name' ifAbsent: [ '?' ].
	currentTool := aName.
	lastTool := aName.
	toolCounts add: aName.
	(#('Task' 'Agent') includes: aName)
		ifTrue: [ subagents
				add: ((aDictionary at: 'input' ifAbsent: [ Dictionary new ])
						at: 'description'
						ifAbsent: [ aName ]) ]
]

{ #category : 'consuming' }
GtLAgentActivity >> addUsage: aUsage model: aModel [
	"The usage of one Claude Code message; its context is what the message read."

	| theCounts |
	theCounts := OrderedDictionary new.
	{'input' -> 'input_tokens'.
		'output' -> 'output_tokens'.
		'cacheCreation' -> 'cache_creation_input_tokens'.
		'cacheRead' -> 'cache_read_input_tokens'}
		do: [ :each | theCounts at: each key put: (aUsage at: each value ifAbsent: [ 0 ]) ].
	self
		addTokens: theCounts
		model: aModel
		contextSize: (theCounts at: 'input') + (theCounts at: 'cacheCreation')
				+ (theCounts at: 'cacheRead')
]

{ #category : 'accessing' }
GtLAgentActivity >> agentColor [
	"The colour the agent last took (/color writes an agent-color record), or nil."

	^ agentColor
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

{ #category : 'accessing' }
GtLAgentActivity >> allToolCalls [
	^ turns flatCollect: [ :each | each toolCalls ]
]

{ #category : 'consuming' }
GtLAgentActivity >> consume: aRecord [
	self noteRecordAt: (aRecord at: 'timestamp' ifAbsent: [ nil ]).
	aRecord at: 'version' ifPresent: [ :aString | agentVersion := aString ].
	aRecord at: 'customTitle' ifPresent: [ :aString | customTitle := aString ].
	aRecord at: 'aiTitle' ifPresent: [ :aString | aiTitle := aString ].
	aRecord at: 'agentColor' ifPresent: [ :aString | agentColor := aString ].
	(aRecord at: 'type' ifAbsent: [ nil ]) = 'user'
		ifTrue: [ ^ self consumeUser: aRecord ].
	(aRecord at: 'type' ifAbsent: [ nil ]) = 'assistant'
		ifTrue: [ ^ self consumeAssistant: aRecord ]
]

{ #category : 'consuming' }
GtLAgentActivity >> consumeAssistant: aRecord [
	"Claude Code writes one record per content block; the records of one message share its id and repeat its usage."

	| aMessage |
	aMessage := aRecord at: 'message' ifAbsent: [ ^ self ].
	(seenMessageIds includes: (aMessage at: 'id' ifAbsent: [ nil ]))
		ifFalse: [ seenMessageIds add: (aMessage at: 'id' ifAbsent: [ recordCount ]).
			messageCount := messageCount + 1.
			aMessage
				at: 'usage'
				ifPresent: [ :aUsage | self addUsage: aUsage model: (aMessage at: 'model' ifAbsent: [ 'unknown' ]) ] ].
	(aRecord at: 'isSidechain' ifAbsent: [ false ]) = true ifTrue: [ ^ self ].
	self currentTurn noteTime: lastActivity.
	((aMessage at: 'content' ifAbsent: [ #() ]) ifNil: [ #() ])
		do: [ :each | 
			each isDictionary
				ifTrue: [ (each at: 'type' ifAbsent: [ nil ]) = 'tool_use'
						ifTrue: [ self addToolUse: each.
							self currentTurn
								addToolCall: ((GtLAgentToolCall fromDictionary: each)
										startedAt: lastActivity;
										workSession: workSession;
										yourself) ].
					(each at: 'type' ifAbsent: [ nil ]) = 'text'
						ifTrue: [ self currentTurn addText: (each at: 'text' ifAbsent: [ '' ]) ] ] ]
]

{ #category : 'consuming' }
GtLAgentActivity >> consumeToolResult: aDictionary [
	turns ifEmpty: [ ^ self ].
	turns last noteTime: lastActivity.
	(turns last toolCallWithId: (aDictionary at: 'tool_use_id' ifAbsent: [ nil ]))
		ifNotNil: [ :aToolCall | 
			aToolCall
				result: (aDictionary at: 'content' ifAbsent: [ '' ])
					failed: (aDictionary at: 'is_error' ifAbsent: [ false ]);
				endedAt: lastActivity ]
]

{ #category : 'consuming' }
GtLAgentActivity >> consumeUser: aRecord [
	| aContent |
	(aRecord at: 'isMeta' ifAbsent: [ false ]) = true ifTrue: [ ^ self ].
	aContent := (aRecord at: 'message' ifAbsent: [ Dictionary new ])
			at: 'content'
			ifAbsent: [ nil ].
	aContent isString ifTrue: [ ^ self addPrompt: aContent ].
	(aContent ifNil: [ #() ])
		do: [ :each | 
			(each at: 'type' ifAbsent: [ nil ]) = 'tool_result'
				ifTrue: [ currentTool := nil.
					self consumeToolResult: each ].
			(each at: 'type' ifAbsent: [ nil ]) = 'text'
				ifTrue: [ self addPrompt: (each at: 'text' ifAbsent: [ '' ]) ] ]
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

{ #category : 'consuming' }
GtLAgentActivity >> currentTurn [
	turns ifEmpty: [ turns add: (GtLAgentTurn prompt: nil at: lastActivity) ].
	^ turns last
]

{ #category : 'accessing' }
GtLAgentActivity >> customTitle [
	^ customTitle
]

{ #category : 'consuming' }
GtLAgentActivity >> endToolCall: aToolCall result: aContent failed: aBoolean [
	aToolCall
		result: aContent failed: aBoolean;
		endedAt: lastActivity.
	currentTool = aToolCall name ifTrue: [ currentTool := nil ].
	self currentTurn noteTime: lastActivity
]

{ #category : 'accessing' }
GtLAgentActivity >> firstPrompt [
	^ prompts ifEmpty: [ nil ] ifNotEmpty: [ prompts first value ]
]

{ #category : 'gt-extensions' }
GtLAgentActivity >> gtPromptsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Prompts';
		priority: 20;
		question: 'What did the user ask the agent, and when?';
		items: [ prompts ];
		column: 'Time'
			text: [ :each | each key ifNil: [ '' ] ]
			width: 160;
		column: 'Prompt'
			text: [ :each | each value lines ifEmpty: [ '' ] ifNotEmpty: [ :theLines | theLines first ] ];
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
				'Now' -> self nowText.
				'Context size' -> contextSize.
				'Messages' -> messageCount.
				'Tool calls' -> toolCounts size.
				'Sub-agents' -> subagents size.
				'Tokens' -> self totalTokens.
				'Last activity' -> lastActivity.
				'Agent version' -> agentVersion.
				'Records read' -> recordCount.
				'Malformed lines' -> malformedLines} ];
		column: 'Property' text: [ :each | each key ];
		column: 'Value' text: [ :each | each value ifNil: [ '' ] ];
		send: [ :each | each value ]
]

{ #category : 'gt-extensions' }
GtLAgentActivity >> gtTokensFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Tokens';
		priority: 40;
		question: 'How many tokens did each model use (deduplicated by message id)?';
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
GtLAgentActivity >> gtToolsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Tools';
		priority: 30;
		question: 'Which tools did the agent call, how often, and which sub-agents did it start?';
		items: [ (toolCounts asSet
				asSortedCollection: [ :a :b | (toolCounts occurrencesOf: a) >= (toolCounts occurrencesOf: b) ])
				asArray , (subagents collect: [ :each | 'sub-agent: ' , each ]) asArray ];
		column: 'Tool' text: [ :each | each ];
		column: 'Calls'
			text: [ :each | toolCounts occurrencesOf: each ]
			width: 60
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
GtLAgentActivity >> lastPrompt [
	^ prompts ifEmpty: [ nil ] ifNotEmpty: [ prompts last value ]
]

{ #category : 'accessing' }
GtLAgentActivity >> lastTool [
	^ lastTool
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
GtLAgentActivity >> noteMalformedLine [
	malformedLines := malformedLines + 1
]

{ #category : 'consuming' }
GtLAgentActivity >> noteRecordAt: aTimestampString [
	"One more record read; its time, when it has a valid one, is the last activity."

	recordCount := recordCount + 1.
	aTimestampString
		ifNotNil: [ lastActivity := [ aTimestampString asDateAndTime ]
					on: Error
					do: [ :anError | lastActivity ] ]
]

{ #category : 'consuming' }
GtLAgentActivity >> noteWorking: aBoolean [
	working := aBoolean
]

{ #category : 'accessing' }
GtLAgentActivity >> nowText [
	currentTool ifNotNil: [ ^ 'running ' , currentTool ].
	^ self lastPrompt
		ifNil: [ '' ]
		ifNotNil: [ :aString | 
			'prompt: '
				, (aString lines ifEmpty: [ '' ] ifNotEmpty: [ :theLines | theLines first ]) ]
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
	^ prompts
]

{ #category : 'accessing' }
GtLAgentActivity >> recordCount [
	^ recordCount
]

{ #category : 'initialization' }
GtLAgentActivity >> reset [
	customTitle := nil.
	aiTitle := nil.
	prompts := OrderedCollection new.
	messageCount := 0.
	currentTool := nil.
	lastTool := nil.
	toolCounts := Bag new.
	subagents := OrderedCollection new.
	tokensByModel := OrderedDictionary new.
	latestModel := nil.
	seenMessageIds := Set new.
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
	"What a row needs before its transcript is read again after a manager restart."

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
	^ subagents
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

{ #category : 'accessing' }
GtLAgentActivity >> toolCallCount [
	^ toolCounts size
]

{ #category : 'accessing' }
GtLAgentActivity >> toolCounts [
	^ toolCounts
]

{ #category : 'accessing' }
GtLAgentActivity >> totalTokens [
	^ tokensByModel
		inject: 0
		into: [ :aSum :each | aSum + (each inject: 0 into: [ :aModelSum :aCount | aModelSum + aCount ]) ]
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
