"
I build a {{gtClass:GtLAgentActivity}} from the entries that gt4llm's session reading layer decodes from a transcript, one batch at a time ({{gtMethod:GtLAgentActivityBuilder>>#applyBatch:}}).

I am the one place where entries become turns, texts, tool calls and tokens. This keeps the activity agent-neutral and keeps each agent's format in gt4llm's decoders ({{gtClass:GtLSessionDecoder}}). Each entry visits me (one visit method per kind of entry), and I call the activity's own messages. A batch that is read again from the start resets the activity. A {{gtClass:GtLTranscript}} makes me for the format name of its entry reader, #claudeCode or #codex.

A third format fits when its gt4llm decoder answers the same kinds of entries. Only two of my rules differ by format (a Codex tool result ends its own call, and a Codex turn end says the agent stopped working); any format other than #codex follows Claude Code's there, so a format with other rules needs its branch here.

My rules:
- A prompt starts its own turn, also one queued while the agent was working. A slash command that the agent runs itself, without the model, is no turn.
- Claude Code's turn_duration and Codex's task_complete end a turn. An interrupt marks the turn interrupted.
- A tool result ends its call: in Claude Code the call with that id in the last turn, in Codex its own call. A task notification gives a background call its final result and ends it, also when the call is in an earlier turn.
- What a sub-agent did stays out of the main turns, tokens and context, as Claude Code counts them. An Agent call's result or task notification gives the call what Claude Code reports of its sub-agent ({{gtClass:GtLSubagentUsage}}).

I keep the record that each turn, text and tool call came from ({{gtMethod:GtLAgentActivityBuilder>>#branchRecords}}), so the transcript can tell which of them a rewind or a retry left off the latest branch. A record holds no content, so no prompt or pasted image is kept for it.
"
Class {
	#name : 'GtLAgentActivityBuilder',
	#superclass : 'Object',
	#instVars : [
		'activity',
		'format',
		'callsByUse',
		'notedRecord',
		'callsById',
		'transcript',
		'recordsByObject',
		'lastRecordOffset'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'instance creation' }
GtLAgentActivityBuilder class >> on: anActivity format: aSymbol [
	^ self new setActivity: anActivity format: aSymbol
]

{ #category : 'accessing' }
GtLAgentActivityBuilder >> activity [
	^ activity
]

{ #category : 'building' }
GtLAgentActivityBuilder >> apply: anEntry [
	anEntry time ifNotNil: [ :aTime | activity noteTime: aTime ].
	anEntry accept: self
]

{ #category : 'building' }
GtLAgentActivityBuilder >> applyBatch: aBatch [
	"Answers whether the batch read anything."

	aBatch isUnchanged ifTrue: [ ^ false ].
	aBatch isRestart
		ifTrue: [ activity reset.
			self resetState ].
	aBatch entries do: [ :each | self apply: each ].
	aBatch records
		ifNotEmpty: [ :theRecords | lastRecordOffset := theRecords last offset ].
	activity
		noteRecords: aBatch recordCount
		malformed: aBatch malformedLineCount
		lastAt: aBatch lastTime.
	^ aBatch bytes > 0 or: [ aBatch isRestart ]
]

{ #category : 'branches' }
GtLAgentActivityBuilder >> branchRecords [
	"The record each turn, text and tool call of my activity came from (gt4llm's GtLSessionRecord), by the object: what the transcript asks the latest branch about. A record holds no content, so no prompt, pasted image or answer is kept for it."

	^ recordsByObject
]

{ #category : 'accessing' }
GtLAgentActivityBuilder >> format [
	"The format of the entries I apply: #claudeCode or #codex (the entry reader's formatName)."

	^ format
]

{ #category : 'branches' }
GtLAgentActivityBuilder >> lastRecordOffset [
	"Where the line of the last record I applied starts in the file, or nil: the latest branch is found over the records up to it, the ones my activity holds."

	^ lastRecordOffset
]

{ #category : 'building' }
GtLAgentActivityBuilder >> noteAgentRecordOf: anEntry [
	"A main agent record of Claude Code, whatever it holds, lasts the turn until its time."

	(anEntry record isAgentRecord == true
		and: [ anEntry isSubagentContent not and: [ anEntry record ~~ notedRecord ] ])
		ifTrue: [ notedRecord := anEntry record.
			activity noteTurnActivity ]
]

{ #category : 'initialization' }
GtLAgentActivityBuilder >> resetState [
	callsByUse := IdentityDictionary new.
	callsById := Dictionary new.
	recordsByObject := IdentityDictionary new.
	lastRecordOffset := nil.
	notedRecord := nil
]

{ #category : 'initialization' }
GtLAgentActivityBuilder >> setActivity: anActivity format: aSymbol [
	activity := anActivity.
	format := aSymbol.
	self resetState
]

{ #category : 'accessing' }
GtLAgentActivityBuilder >> transcript: aTranscript [
	"The transcript I fill the activity of: the tool calls I make reach the content of their sub-agent through it."

	transcript := aTranscript
]

{ #category : 'visiting' }
GtLAgentActivityBuilder >> visitAnswer: anEntry [
	| aTurn |
	self noteAgentRecordOf: anEntry.
	anEntry isSubagentContent ifTrue: [ ^ self ].
	anEntry isRepeat == true ifTrue: [ ^ activity noteTurnActivity ].
	activity addAnswerText: anEntry text.
	aTurn := activity currentTurn.
	(aTurn texts notEmpty and: [ aTurn texts last == anEntry text ])
		ifTrue: [ recordsByObject at: anEntry text put: anEntry record ]
]

{ #category : 'visiting' }
GtLAgentActivityBuilder >> visitEntry: anEntry [
	"An entry of a kind I do not take (GtLSessionEntry>>#dispatchTo:selector:): nothing to apply."

	^ nil
]

{ #category : 'visiting' }
GtLAgentActivityBuilder >> visitInfo: anEntry [
	anEntry name = #version ifTrue: [ ^ activity agentVersion: anEntry value ].
	anEntry name = #agentColor ifTrue: [ ^ activity agentColor: anEntry value ]
]

{ #category : 'visiting' }
GtLAgentActivityBuilder >> visitOther: anEntry [
	self noteAgentRecordOf: anEntry
]

{ #category : 'visiting' }
GtLAgentActivityBuilder >> visitPrompt: anEntry [
	| aKind aCount |
	anEntry isSubagentContent ifTrue: [ ^ self ].
	aKind := anEntry kind.
	aKind = #localCommandOutput ifTrue: [ ^ activity noteLocalCommand ].
	aKind = #interrupt ifTrue: [ ^ activity noteTurnInterrupted ].
	aCount := activity turns size.
	(aKind = #prompt or: [ aKind = #queued ])
		ifTrue: [ activity addPrompt: anEntry text ].
	aKind = #command ifTrue: [ activity addCommand: anEntry text ].
	activity turns size > aCount
		ifTrue: [ recordsByObject at: activity turns last put: anEntry record ]
]

{ #category : 'visiting' }
GtLAgentActivityBuilder >> visitSubagentLink: anEntry [
	"The result of an Agent or Task call run in the foreground says what Claude Code reports of its sub-agent: its tool uses, tokens and duration. A result whose tokens are no number says nothing."

	anEntry isSubagentContent ifTrue: [ ^ self ].
	anEntry totalTokens isNumber ifFalse: [ ^ self ].
	(callsById at: anEntry toolUseId ifAbsent: [ nil ])
		ifNotNil: [ :aCall | 
			aCall
				subagentUsage: (GtLSubagentUsage
						toolUses: anEntry toolUses
						tokens: anEntry totalTokens
						durationMs: anEntry durationMs) ]
]

{ #category : 'visiting' }
GtLAgentActivityBuilder >> visitTaskNotification: anEntry [
	"A background task stopped: its call (an Agent run in the background, a background command) gets the final result and ends then, and a sub-agent's call what Claude Code reports of it, when its tokens are a number; the call may be in an earlier turn."

	(anEntry isSubagentContent or: [ anEntry isFinal not ]) ifTrue: [ ^ self ].
	(callsById at: anEntry toolUseId ifAbsent: [ nil ])
		ifNotNil: [ :aCall | 
			aCall result: anEntry resultText failed: anEntry isFailed.
			aCall endedAt: (anEntry time ifNil: [ activity lastActivity ]).
			anEntry subagentTokens isNumber
				ifTrue: [ aCall
						subagentUsage: (GtLSubagentUsage
								toolUses: anEntry toolUses
								tokens: anEntry subagentTokens
								durationMs: anEntry durationMs) ] ]
]

{ #category : 'visiting' }
GtLAgentActivityBuilder >> visitThought: anEntry [
	self noteAgentRecordOf: anEntry
]

{ #category : 'visiting' }
GtLAgentActivityBuilder >> visitTitle: anEntry [
	anEntry kind = #custom ifTrue: [ ^ activity customTitle: anEntry text ].
	anEntry kind = #ai ifTrue: [ ^ activity aiTitle: anEntry text ]
]

{ #category : 'visiting' }
GtLAgentActivityBuilder >> visitToolResult: anEntry [
	anEntry isSubagentContent ifTrue: [ ^ self ].
	format = #codex
		ifTrue: [ ^ callsByUse
				at: anEntry toolUse
				ifPresent: [ :aCall | 
					activity
						endToolCall: aCall
						result: anEntry content
						failed: anEntry isError ] ].
	activity
		endToolCallWithId: anEntry toolUseId
		result: anEntry content
		failed: anEntry isError
]

{ #category : 'visiting' }
GtLAgentActivityBuilder >> visitToolUse: anEntry [
	| aCall |
	self noteAgentRecordOf: anEntry.
	anEntry isSubagentContent ifTrue: [ ^ self ].
	aCall := (GtLAgentToolCall
			fromDictionary: (Dictionary new
					at: 'id' put: anEntry toolUseId;
					at: 'name' put: anEntry name;
					at: 'input' put: anEntry input;
					yourself))
			startedAt: activity lastActivity;
			workSession: activity workSession;
			transcript: transcript;
			yourself.
	callsByUse at: anEntry put: aCall.
	recordsByObject at: aCall put: anEntry record.
	anEntry toolUseId ifNotNil: [ :anId | callsById at: anId put: aCall ].
	activity addToolCall: aCall
]

{ #category : 'visiting' }
GtLAgentActivityBuilder >> visitTurnEnd: anEntry [
	anEntry reason = #interrupted
		ifTrue: [ activity noteTurnInterrupted ]
		ifFalse: [ activity noteTurnEnded ].
	format = #codex ifTrue: [ activity noteWorking: false ]
]

{ #category : 'visiting' }
GtLAgentActivityBuilder >> visitTurnStart: anEntry [
	activity noteWorking: true.
	anEntry contextWindow ifNotNil: [ :aWindow | activity contextWindow: aWindow ]
]

{ #category : 'visiting' }
GtLAgentActivityBuilder >> visitUsage: anEntry [
	anEntry isSubagentContent ifTrue: [ ^ self ].
	anEntry contextWindow ifNotNil: [ :aWindow | activity contextWindow: aWindow ].
	activity
		addTokens: anEntry counts
		model: anEntry model
		contextSize: anEntry contextSize
]
