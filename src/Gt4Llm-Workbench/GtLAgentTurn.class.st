"
I am one turn of a conversation: a prompt and what the agent did for it, its texts and its tool calls, up to its end.

My last text is my answer once the agent has ended me ({{gtMethod:GtLAgentConversation>>#endReasonOf:}}). Until then my texts are interim. A turn the user interrupted has no answer.

Besides the turns of a prompt, there are two special turns. The turn before the first prompt holds what the agent did before the first prompt the transcript shows, for example after a resume ({{gtMethod:GtLAgentTurn class>>#beforeFirstPromptAt:}}). A run also keeps the turn of its latest prompt while the transcript does not show that prompt yet ({{gtMethod:GtLAgentRun>>#pendingTurn}}); its prompt text is unknown when the prompt event did not include it.

My times are compared with hook event times in whole seconds ({{gtMethod:GtLAgentTurn>>#isPromptedBefore:}}, {{gtMethod:GtLAgentTurn>>#isLastRecordNotAfter:}}), because a hook record file names only its second.
"
Class {
	#name : 'GtLAgentTurn',
	#superclass : 'Object',
	#instVars : [
		'prompt',
		'promptTime',
		'texts',
		'toolCalls',
		'lastTime',
		'outputTokens',
		'contextSize',
		'endedInTranscript',
		'interrupted',
		'beforeFirstPrompt',
		'command'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'instance creation' }
GtLAgentTurn class >> beforeFirstPromptAt: aDateAndTime [
	"The turn that holds what the agent did before the first prompt its transcript shows, from its first record on (aDateAndTime), as after a resume."

	^ (self prompt: nil at: aDateAndTime)
		beBeforeFirstPrompt;
		yourself
]

{ #category : 'instance creation' }
GtLAgentTurn class >> prompt: aString at: aDateAndTime [
	^ self new setPrompt: aString at: aDateAndTime
]

{ #category : 'accessing' }
GtLAgentTurn >> addOutputTokens: anInteger contextSize: aContextSize [
	outputTokens := self outputTokens + anInteger.
	contextSize := aContextSize
]

{ #category : 'consuming' }
GtLAgentTurn >> addText: aString [
	aString trimBoth ifNotEmpty: [ texts add: aString ]
]

{ #category : 'consuming' }
GtLAgentTurn >> addToolCall: aToolCall [
	toolCalls add: aToolCall
]

{ #category : 'accessing' }
GtLAgentTurn >> answer [
	^ texts ifEmpty: [ '' ] ifNotEmpty: [ texts last ]
]

{ #category : 'accessing' }
GtLAgentTurn >> answerSize [
	^ self answer size
]

{ #category : 'initialization' }
GtLAgentTurn >> beBeforeFirstPrompt [
	beforeFirstPrompt := true
]

{ #category : 'initialization' }
GtLAgentTurn >> beCommand [
	command := true
]

{ #category : 'accessing' }
GtLAgentTurn >> contextSize [
	^ contextSize
]

{ #category : 'accessing' }
GtLAgentTurn >> duration [
	(promptTime isNil or: [ lastTime isNil ]) ifTrue: [ ^ nil ].
	^ lastTime - promptTime
]

{ #category : 'accessing' }
GtLAgentTurn >> durationText [
	^ self durationTextUntil: lastTime
]

{ #category : 'accessing' }
GtLAgentTurn >> durationTextUntil: aDateAndTime [
	"How long I lasted from my prompt until aDateAndTime, in seconds or minutes; empty without either. The turn the agent works on lasts until now (GtLTurnState>>#durationTextOf:)."

	| aDuration |
	(promptTime isNil or: [ aDateAndTime isNil ]) ifTrue: [ ^ '' ].
	aDuration := aDateAndTime - promptTime.
	^ aDuration totalSeconds < 60
		ifTrue: [ aDuration totalSeconds rounded printString , ' s' ]
		ifFalse: [ (aDuration totalSeconds / 60) rounded printString , ' min' ]
]

{ #category : 'testing' }
GtLAgentTurn >> endsWithText: aString [
	"Whether my last text is aString, an answer a turn-end event reported; compared as plain text, so that its Markdown marks do not matter."

	^ self hasText
		and: [ aString notNil
				and: [ (GtLAgentAnswer plainTextOf: self answer)
						= (GtLAgentAnswer plainTextOf: aString) ] ]
]

{ #category : 'accessing' }
GtLAgentTurn >> failedToolCalls [
	^ toolCalls select: [ :each | each isFailed ]
]

{ #category : 'gt-extensions' }
GtLAgentTurn >> gtAnswerFor: aView [
	<gtView>
	^ aView textEditor
		title: 'Texts';
		priority: 20;
		question: 'What did the agent write in this turn, the answer last?';
		aptitude: BrGlamorousRegularEditorAptitude;
		text: [ self styledTexts ]
]

{ #category : 'gt-extensions' }
GtLAgentTurn >> gtToolCallsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Tool calls';
		priority: 10;
		question: 'Which tools did the agent call in this turn, with what, did they work, and what does Claude Code report of each sub-agent?';
		items: [ toolCalls ];
		column: 'Tool'
			text: [ :each | each shortName ]
			width: 220;
		column: 'Input' text: [ :each | each summary ];
		column: 'Status'
			text: [ :each | 
				each isFailed
					ifTrue: [ each statusText asRopedText foreground: Color red ]
					ifFalse: [ each statusText ] ]
			width: 70;
		column: 'Sub-agent'
			text: [ :each | each subagentUsageText ]
			width: 220
]

{ #category : 'testing' }
GtLAgentTurn >> hasText [
	^ texts notEmpty
]

{ #category : 'initialization' }
GtLAgentTurn >> initialize [
	super initialize.
	texts := OrderedCollection new.
	toolCalls := OrderedCollection new
]

{ #category : 'testing' }
GtLAgentTurn >> isBeforeFirstPrompt [
	"Whether I hold what the agent did before the first prompt the transcript shows (for example after a resume), as I was made (beforeFirstPromptAt:). A turn without a prompt text otherwise is a prompt whose text is not known (a run's pending turn of a #prompted event without the prompt)."

	^ beforeFirstPrompt == true
]

{ #category : 'testing' }
GtLAgentTurn >> isCommand [
	"Whether my prompt is a slash command the user typed, as I was made (GtLAgentActivity>>#addCommand:): one the agent runs itself, without the model, is no turn (GtLAgentActivity>>#noteLocalCommand)."

	^ command == true
]

{ #category : 'testing' }
GtLAgentTurn >> isEndedInTranscript [
	^ endedInTranscript = true
]

{ #category : 'testing' }
GtLAgentTurn >> isInterrupted [
	^ interrupted = true
]

{ #category : 'testing' }
GtLAgentTurn >> isLastRecordNotAfter: aDateAndTime [
	^ aDateAndTime notNil
		and: [ lastTime notNil and: [ lastTime asUnixTime <= aDateAndTime asUnixTime ] ]
]

{ #category : 'testing' }
GtLAgentTurn >> isPromptedBefore: aDateAndTime [
	^ promptTime notNil and: [ promptTime asUnixTime < aDateAndTime asUnixTime ]
]

{ #category : 'accessing' }
GtLAgentTurn >> lastTime [
	^ lastTime
]

{ #category : 'consuming' }
GtLAgentTurn >> noteEnded [
	"The transcript says that the agent ended me (Claude Code's turn_duration, Codex's task_complete)."

	endedInTranscript := true
]

{ #category : 'consuming' }
GtLAgentTurn >> noteInterrupted [
	"The transcript says that the user interrupted me (Claude Code's interrupt record, Codex's turn_aborted): I have no answer."

	interrupted := true
]

{ #category : 'consuming' }
GtLAgentTurn >> noteTime: aDateAndTime [
	aDateAndTime ifNotNil: [ lastTime := aDateAndTime ]
]

{ #category : 'accessing' }
GtLAgentTurn >> outputTokens [
	^ outputTokens ifNil: [ 0 ]
]

{ #category : 'printing' }
GtLAgentTurn >> printOn: aStream [
	aStream nextPutAll: self promptTitle
]

{ #category : 'accessing' }
GtLAgentTurn >> prompt [
	^ prompt
]

{ #category : 'accessing' }
GtLAgentTurn >> promptSize [
	^ prompt ifNil: [ 0 ] ifNotNil: [ :aString | aString size ]
]

{ #category : 'accessing' }
GtLAgentTurn >> promptTime [
	^ promptTime
]

{ #category : 'accessing' }
GtLAgentTurn >> promptTitle [
	"My prompt, or what stands for it in the views: before the first prompt, or a prompt whose text is not known."

	^ prompt
		ifNil: [ self isBeforeFirstPrompt
				ifTrue: [ '(before the first prompt)' ]
				ifFalse: [ '(the prompt''s text is not known)' ] ]
]

{ #category : 'initialization' }
GtLAgentTurn >> setPrompt: aString at: aDateAndTime [
	prompt := aString.
	promptTime := aDateAndTime.
	lastTime := aDateAndTime
]

{ #category : 'printing' }
GtLAgentTurn >> styledTexts [
	"Each text a paragraph of Markdown, styled as the Chat styles the answer (GtLAnswerStyler)."

	^ GtLAnswerStyler styledTextOf: (String cr , String cr join: texts)
]

{ #category : 'accessing' }
GtLAgentTurn >> subagentCalls [
	^ toolCalls select: [ :each | each isSubagent ]
]

{ #category : 'accessing' }
GtLAgentTurn >> texts [
	^ texts
]

{ #category : 'accessing' }
GtLAgentTurn >> toolCallWithId: anId [
	^ toolCalls detect: [ :each | each id = anId ] ifNone: [ nil ]
]

{ #category : 'accessing' }
GtLAgentTurn >> toolCalls [
	^ toolCalls
]

{ #category : 'accessing' }
GtLAgentTurn >> toolCallsSummary [
	"One line on the tool calls: how many, by tool, and the failures; a turn's bubble shows it under its caption, which gives the duration."

	| theCounts theParts |
	toolCalls ifEmpty: [ ^ 'no tool calls' ].
	theCounts := (toolCalls collect: [ :each | each shortName ]) asBag.
	theParts := OrderedCollection new.
	theParts
		add: toolCalls size printString
				, (toolCalls size = 1 ifTrue: [ ' tool call' ] ifFalse: [ ' tool calls' ]).
	theParts
		addAll: ((theCounts sortedCounts
				collect: [ :each | each value , ' ' , each key printString ])
				first: (theCounts sortedCounts size min: 4)).
	self failedToolCalls
		ifNotEmpty: [ :theFailed | theParts add: theFailed size printString , ' failed' ].
	^ ' · ' join: theParts
]

{ #category : 'printing' }
GtLAgentTurn >> transcriptEndText [
	"What the transcript itself says of my end, for the views."

	self isInterrupted ifTrue: [ ^ 'interrupted' ].
	self isEndedInTranscript ifTrue: [ ^ 'ended' ].
	^ ''
]

{ #category : 'accessing' }
GtLAgentTurn >> workSummary [
	"One line on the work done: the tool calls (toolCallsSummary) and the duration."

	^ self durationText
		ifEmpty: [ self toolCallsSummary ]
		ifNotEmpty: [ :aText | self toolCallsSummary , ' · ' , aText ]
]
