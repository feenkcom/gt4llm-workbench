"
I read a Codex rollout ($CODEX_HOME/sessions/YYYY/MM/DD/rollout-<time>-<id>.jsonl) into the workbench's activity: prompts, answers, tool calls (commands, MCP calls, custom and function tool calls with their outputs), turns, token counts and the context window. Each line is a gt4llm GtLACPCodexRolloutEntry; Codex records a prompt, an answer and a tool call both as a response item and as an event, so I keep each once: a prompt once per turn, an answer once per turn, a tool call once per call id. A task started and not completed means the agent works (GtLAgentActivity>>#isWorking), which gives a run without hook records its state.
"
Class {
	#name : 'GtLCodexTranscriptReader',
	#superclass : 'GtLAgentTranscriptReader',
	#instVars : [
		'model',
		'promptsOfTurn',
		'toolCalls',
		'totals',
		'hasUserMessageItems'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'reading' }
GtLCodexTranscriptReader >> addAnswerText: aString to: anActivity [
	"Codex records one answer in several records one after the other (an agent_message event, an assistant response item, an AgentMessage item, the task_complete's last message): a text the same as the turn's last text is that answer again, which only lasts the turn until its record. The same words said again later in the turn are a text of their own."

	(aString notNil
		and: [ anActivity turns notEmpty
				and: [ anActivity turns last texts notEmpty
						and: [ anActivity turns last texts last = aString ] ] ])
		ifTrue: [ ^ anActivity noteTurnActivity ].
	anActivity addAnswerText: aString
]

{ #category : 'reading' }
GtLCodexTranscriptReader >> addPrompt: aString to: anActivity [
	(aString isEmptyOrNil or: [ promptsOfTurn includes: aString ])
		ifTrue: [ ^ self ].
	promptsOfTurn add: aString.
	anActivity addPrompt: aString
]

{ #category : 'reading' }
GtLCodexTranscriptReader >> consumeCommand: anItem into: anActivity [
	| aCall |
	aCall := self
			toolCallWithId: (anItem at: 'id' ifAbsent: [ nil ])
			name: 'shell'
			input: (OrderedDictionary new
					at: 'command' put: (anItem at: 'command' ifAbsent: [ '' ]);
					at: 'cwd' put: (anItem at: 'cwd' ifAbsent: [ nil ]);
					yourself)
			into: anActivity.
	anActivity
		endToolCall: aCall
		result: ((anItem at: 'aggregated_output' ifAbsent: [ nil ]) ifNil: [ '' ])
		failed: ((anItem at: 'exit_code' ifAbsent: [ 0 ]) ~= 0
				or: [ self isFailedStatus: (anItem at: 'status' ifAbsent: [ nil ]) ])
]

{ #category : 'reading' }
GtLCodexTranscriptReader >> consumeEvent: aPayload into: anActivity [
	| aType |
	aType := aPayload at: 'type' ifAbsent: [ nil ].
	aType = 'task_started'
		ifTrue: [ anActivity noteWorking: true.
			^ self noteContextWindowOf: aPayload into: anActivity ].
	aType = 'task_complete'
		ifTrue: [ self
				addAnswerText: (self textOf: (aPayload at: 'last_agent_message' ifAbsent: [ nil ]))
				to: anActivity.
			anActivity noteTurnEnded.
			^ self endTurnOf: anActivity ].
	aType = 'turn_aborted'
		ifTrue: [ anActivity noteTurnInterrupted.
			^ self endTurnOf: anActivity ].
	aType = 'item_completed'
		ifTrue: [ ^ self consumeItem: (aPayload at: 'item' ifAbsent: [ nil ]) into: anActivity ].
	aType = 'user_message'
		ifTrue: [ ^ self
				addPrompt: (self textOf: (aPayload at: 'message' ifAbsent: [ nil ]))
				to: anActivity ].
	aType = 'agent_message'
		ifTrue: [ ^ self
				addAnswerText: (self textOf: (aPayload at: 'message' ifAbsent: [ nil ]))
				to: anActivity ].
	aType = 'token_count'
		ifTrue: [ ^ self
				consumeTokenCount: (aPayload at: 'info' ifAbsent: [ nil ])
				into: anActivity ]
]

{ #category : 'reading' }
GtLCodexTranscriptReader >> consumeItem: anItem into: anActivity [
	| aType |
	anItem isDictionary ifFalse: [ ^ self ].
	aType := anItem at: 'type' ifAbsent: [ nil ].
	aType = 'UserMessage'
		ifTrue: [ hasUserMessageItems := true.
			^ self
				addPrompt: (self textOf: (anItem at: 'content' ifAbsent: [ nil ]))
				to: anActivity ].
	aType = 'AgentMessage'
		ifTrue: [ ^ self
				addAnswerText: (self textOf: (anItem at: 'content' ifAbsent: [ nil ]))
				to: anActivity ].
	aType = 'CommandExecution'
		ifTrue: [ ^ self consumeCommand: anItem into: anActivity ].
	aType = 'McpToolCall'
		ifTrue: [ ^ self consumeMcpToolCall: anItem into: anActivity ]
]

{ #category : 'reading' }
GtLCodexTranscriptReader >> consumeMcpToolCall: anItem into: anActivity [
	"Named as Claude Code and the ACP adapter name an MCP tool, mcp__<server>__<tool>, so the call finds the work session's server (GtLWorkSession>>#mcpServerOfTool:)."

	| aCall aResult |
	aCall := self
			toolCallWithId: (anItem at: 'id' ifAbsent: [ nil ])
			name: (GtLMcpServerConfiguration
					toolPrefixFor: (anItem at: 'server' ifAbsent: [ '?' ]) asString) , '__'
					, (anItem at: 'tool' ifAbsent: [ '?' ]) asString
			input: (self inputOf: (anItem at: 'arguments' ifAbsent: [ nil ]))
			into: anActivity.
	aResult := anItem at: 'result' ifAbsent: [ nil ].
	anActivity
		endToolCall: aCall
		result: (aResult isDictionary
				ifTrue: [ (self textOf: (aResult at: 'content' ifAbsent: [ nil ])) ifNil: [ '' ] ]
				ifFalse: [ (self textOf: aResult) ifNil: [ '' ] ])
		failed: ((self isFailedStatus: (anItem at: 'status' ifAbsent: [ nil ]))
				or: [ aResult isDictionary
						and: [ (aResult at: 'is_error' ifAbsent: [ false ]) = true ] ])
]

{ #category : 'reading' }
GtLCodexTranscriptReader >> consumeMessage: aPayload into: anActivity [
	"A developer message is the agent's own context. A user message is a prompt only in a rollout without UserMessage items, which record the real prompts (checked live), and never the instructions Codex injects (isInjectedContext:) or its tagged context (<environment_context>, <user_instructions>: a text that starts with <)."

	| aRole theTexts |
	aRole := aPayload at: 'role' ifAbsent: [ nil ].
	theTexts := ((aPayload at: 'content' ifAbsent: [ #() ]) ifNil: [ #() ])
			select: [ :each | each isDictionary ]
			thenCollect: [ :each | each at: 'text' ifAbsent: [ nil ] ].
	aRole = 'user'
		ifTrue: [ (hasUserMessageItems == true or: [ self isInjectedContext: theTexts ])
				ifTrue: [ ^ self ].
			^ theTexts
				do: [ :each | 
					(each notNil and: [ each beginsWith: '<' ])
						ifFalse: [ self addPrompt: each to: anActivity ] ] ].
	aRole = 'assistant'
		ifTrue: [ ^ theTexts do: [ :each | self addAnswerText: each to: anActivity ] ]
]

{ #category : 'reading' }
GtLCodexTranscriptReader >> consumeRecord: aDictionary into: anActivity [
	| anEntry aPayload |
	anEntry := GtLACPCodexRolloutEntry new
			rawData: aDictionary;
			yourself.
	anActivity noteRecordAt: (aDictionary at: 'timestamp' ifAbsent: [ nil ]).
	aPayload := anEntry payload.
	aPayload isDictionary ifFalse: [ ^ self ].
	anEntry kind = 'session_meta'
		ifTrue: [ ^ anActivity agentVersion: (aPayload at: 'cli_version' ifAbsent: [ nil ]) ].
	anEntry kind = 'turn_context'
		ifTrue: [ ^ model := aPayload at: 'model' ifAbsent: [ model ] ].
	anEntry kind = 'event_msg'
		ifTrue: [ ^ self consumeEvent: aPayload into: anActivity ].
	anEntry kind = 'response_item'
		ifTrue: [ ^ self consumeResponseItem: aPayload into: anActivity ]
]

{ #category : 'reading' }
GtLCodexTranscriptReader >> consumeResponseItem: aPayload into: anActivity [
	| aType |
	aType := aPayload at: 'type' ifAbsent: [ nil ].
	aType = 'message' ifTrue: [ ^ self consumeMessage: aPayload into: anActivity ].
	(#('function_call' 'custom_tool_call') includes: aType)
		ifTrue: [ ^ self
				toolCallWithId: (aPayload at: 'call_id' ifAbsent: [ nil ])
				name: (aPayload at: 'name' ifAbsent: [ '?' ])
				input: (self
						inputOf: (aPayload at: 'arguments' ifAbsent: [ aPayload at: 'input' ifAbsent: [ nil ] ]))
				into: anActivity ].
	(#('function_call_output' 'custom_tool_call_output') includes: aType)
		ifTrue: [ ^ self consumeToolOutput: aPayload into: anActivity ]
]

{ #category : 'reading' }
GtLCodexTranscriptReader >> consumeTokenCount: anInfo into: anActivity [
	"Codex reports the session's running totals: the activity gets what was added since the last report, for the model of the turn; the context is the last request's tokens."

	| aTotal theCounts theAdded aLast |
	anInfo isDictionary ifFalse: [ ^ self ].
	aTotal := anInfo at: 'total_token_usage' ifAbsent: [ nil ].
	aTotal isDictionary ifFalse: [ ^ self ].
	theCounts := self countsOf: aTotal.
	theAdded := OrderedDictionary new.
	theCounts
		keysAndValuesDo: [ :aKey :aCount | 
			theAdded
				at: aKey
				put: (aCount - (totals ifNil: [ 0 ] ifNotNil: [ :theTotals | theTotals at: aKey ])
						max: 0) ].
	totals := theCounts.
	aLast := anInfo at: 'last_token_usage' ifAbsent: [ aTotal ].
	aLast isDictionary ifFalse: [ aLast := aTotal ].
	self noteContextWindowOf: anInfo into: anActivity.
	anActivity
		addTokens: theAdded
		model: (model ifNil: [ 'unknown' ])
		contextSize: (aLast
				at: 'total_tokens'
				ifAbsent: [ (aLast at: 'input_tokens' ifAbsent: [ 0 ])
						+ (aLast at: 'output_tokens' ifAbsent: [ 0 ]) ])
]

{ #category : 'reading' }
GtLCodexTranscriptReader >> consumeToolOutput: aPayload into: anActivity [
	| anOutput |
	anOutput := aPayload at: 'output' ifAbsent: [ nil ].
	toolCalls
		at: (aPayload at: 'call_id' ifAbsent: [ nil ])
		ifPresent: [ :aCall | 
			anActivity
				endToolCall: aCall
				result: ((anOutput isDictionary
						ifTrue: [ self textOf: (anOutput at: 'content' ifAbsent: [ nil ]) ]
						ifFalse: [ self textOf: anOutput ]) ifNil: [ '' ])
				failed: (anOutput isDictionary
						and: [ (anOutput at: 'success' ifAbsent: [ true ]) = false ]) ]
]

{ #category : 'reading' }
GtLCodexTranscriptReader >> countsOf: aUsage [
	"Codex's input tokens include the cached ones."

	| anInput aCached |
	anInput := aUsage at: 'input_tokens' ifAbsent: [ 0 ].
	aCached := aUsage at: 'cached_input_tokens' ifAbsent: [ 0 ].
	^ OrderedDictionary new
		at: 'input' put: anInput - aCached;
		at: 'output' put: (aUsage at: 'output_tokens' ifAbsent: [ 0 ]);
		at: 'cacheCreation' put: 0;
		at: 'cacheRead' put: aCached;
		yourself
]

{ #category : 'reading' }
GtLCodexTranscriptReader >> endTurnOf: anActivity [
	"A prompt recorded twice belongs to one turn: the prompts seen are forgotten only when the turn ends."

	anActivity noteWorking: false.
	promptsOfTurn := Set new
]

{ #category : 'reading' }
GtLCodexTranscriptReader >> inputOf: anArguments [
	"Arguments are a JSON object, or its text."

	| aValue |
	anArguments isDictionary ifTrue: [ ^ anArguments ].
	anArguments isString ifFalse: [ ^ Dictionary new ].
	aValue := [ GtLAtomicFile jsonFromString: anArguments ]
			on: Error
			do: [ :anError | nil ].
	^ aValue isDictionary
		ifTrue: [ aValue ]
		ifFalse: [ Dictionary new
				at: 'input' put: anArguments;
				yourself ]
]

{ #category : 'reading' }
GtLCodexTranscriptReader >> isFailedStatus: aString [
	^ #('failed' 'declined' 'error') includes: aString
]

{ #category : 'reading' }
GtLCodexTranscriptReader >> isInjectedContext: theTexts [
	"Codex gives the instructions files to the model as a user message of its own: # AGENTS.md instructions for <folder>, then the environment context."

	^ theTexts notEmpty
		and: [ theTexts first notNil
				and: [ theTexts first beginsWith: '# AGENTS.md instructions for ' ] ]
]

{ #category : 'reading' }
GtLCodexTranscriptReader >> noteContextWindowOf: aDictionary into: anActivity [
	(aDictionary at: 'model_context_window' ifAbsent: [ nil ])
		ifNotNil: [ :aWindow | aWindow isInteger ifTrue: [ anActivity contextWindow: aWindow ] ]
]

{ #category : 'initialization' }
GtLCodexTranscriptReader >> reset [
	super reset.
	model := nil.
	promptsOfTurn := Set new.
	toolCalls := Dictionary new.
	totals := nil.
	hasUserMessageItems := false
]

{ #category : 'reading' }
GtLCodexTranscriptReader >> textOf: aContent [
	"A text, or a list of parts ({type, text}), as Codex records message contents."

	aContent isString ifTrue: [ ^ aContent ].
	aContent isDictionary
		ifTrue: [ ^ self textOf: (aContent at: 'text' ifAbsent: [ nil ]) ].
	(aContent isNil or: [ aContent isCollection not ]) ifTrue: [ ^ nil ].
	^ String
		streamContents: [ :aStream | 
			aContent
				do: [ :each | 
					(self textOf: each)
						ifNotNil: [ :aText | 
							aStream position = 0 ifFalse: [ aStream lf ].
							aStream nextPutAll: aText ] ] ]
]

{ #category : 'reading' }
GtLCodexTranscriptReader >> toolCallWithId: anId name: aName input: anInput into: anActivity [
	"One call per call id: the first record of a call names it, a later one of the same id completes it."

	| aCall |
	anId ifNotNil: [ toolCalls at: anId ifPresent: [ :aKnownCall | ^ aKnownCall ] ].
	aCall := (GtLAgentToolCall
			fromDictionary: (Dictionary new
					at: 'id' put: anId;
					at: 'name' put: aName;
					at: 'input' put: anInput;
					yourself))
			startedAt: anActivity lastActivity;
			workSession: anActivity workSession;
			yourself.
	anId ifNotNil: [ toolCalls at: anId put: aCall ].
	anActivity addToolCall: aCall.
	^ aCall
]
