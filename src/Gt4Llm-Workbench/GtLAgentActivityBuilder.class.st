"
I build a {{gtClass:GtLAgentActivity}} from the entries that gt4llm's session reading layer decodes from a transcript, one batch at a time ({{gtMethod:GtLAgentActivityBuilder>>#applyBatch:}}); a {{gtClass:GtLTranscript}} makes me.

I am the one place where entries become the facts of the activity: the first prompt, answer and command texts counted as messages, the tool that runs, tokens and context, the end of a turn. The turns, their texts and their tool calls are the transcript's chat's (gt4llm's {{gtClass:GtLSessionChat}}), grown by the same batches. Each entry visits me and I call the activity's own messages; a batch read again from the start resets the activity. Another agent fits when its decoder ({{gtClass:GtLSessionDecoder}}) answers the same kinds of entries, because my rules follow what an entry says, not its format:
- a tool use is the running tool until a result comes;
- a turn end (Claude Code's turn_duration, Codex's task_complete) says that the agent stopped working only when the transcript also says when it works (a turn start, as Codex's);
- what a subagent did stays out of the main tokens and context, as Claude Code counts them.

I keep no record and no content: no prompt or pasted image is kept once its batch is applied.
"
Class {
	#name : 'GtLAgentActivityBuilder',
	#superclass : 'Object',
	#instVars : [
		'activity'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'instance creation' }
GtLAgentActivityBuilder class >> on: anActivity [
	^ self new setActivity: anActivity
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
	aBatch isRestart ifTrue: [ activity reset ].
	aBatch entries do: [ :each | self apply: each ].
	activity
		noteRecords: aBatch recordCount
		malformed: aBatch malformedLineCount
		lastAt: aBatch lastTime.
	^ aBatch bytes > 0 or: [ aBatch isRestart ]
]

{ #category : 'initialization' }
GtLAgentActivityBuilder >> setActivity: anActivity [
	activity := anActivity
]

{ #category : 'visiting' }
GtLAgentActivityBuilder >> visitAnswer: anEntry [
	anEntry isSubagentContent ifTrue: [ ^ self ].
	anEntry isRepeat == true ifTrue: [ ^ self ].
	activity addAnswerText: anEntry text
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
GtLAgentActivityBuilder >> visitPrompt: anEntry [
	| aKind |
	anEntry isSubagentContent ifTrue: [ ^ self ].
	aKind := anEntry kind.
	(aKind = #prompt or: [ aKind = #queued ])
		ifTrue: [ ^ activity addPrompt: anEntry text ].
	aKind = #command ifTrue: [ ^ activity addCommand: anEntry text ]
]

{ #category : 'visiting' }
GtLAgentActivityBuilder >> visitTitle: anEntry [
	anEntry kind = #custom ifTrue: [ ^ activity customTitle: anEntry text ].
	anEntry kind = #ai ifTrue: [ ^ activity aiTitle: anEntry text ]
]

{ #category : 'visiting' }
GtLAgentActivityBuilder >> visitToolResult: anEntry [
	anEntry isSubagentContent ifTrue: [ ^ self ].
	activity noteToolEndedOf: anEntry toolUseId
]

{ #category : 'visiting' }
GtLAgentActivityBuilder >> visitToolUse: anEntry [
	anEntry isSubagentContent ifTrue: [ ^ self ].
	activity noteToolStarted: anEntry name id: anEntry toolUseId
]

{ #category : 'visiting' }
GtLAgentActivityBuilder >> visitTurnEnd: anEntry [
	"Work stops with the turn when the transcript says when work goes on (Codex's turn starts); else whether the agent works stays unknown (nil)."

	activity noteTurnEnded.
	activity isWorking ifNotNil: [ activity noteWorking: false ]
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
