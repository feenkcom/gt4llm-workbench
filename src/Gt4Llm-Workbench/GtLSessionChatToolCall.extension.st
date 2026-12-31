Extension { #name : 'GtLSessionChatToolCall' }

{ #category : '*Gt4Llm-Workbench' }
GtLSessionChatToolCall >> gtInTheImageFor: aView [
	<gtView>
	| anImageToolCall |
	anImageToolCall := self imageToolCall ifNil: [ ^ aView empty ].
	^ aView forward
		title: 'In the agent image';
		priority: 30;
		object: [ anImageToolCall lookedUp ];
		view: #gtInTheImageFor:
]

{ #category : '*Gt4Llm-Workbench' }
GtLSessionChatToolCall >> gtInspectInTheImageActionFor: anAction [
	<gtAction>
	| anImageToolCall |
	anImageToolCall := self imageToolCall ifNil: [ ^ anAction noAction ].
	^ anAction button
		icon: BrGlamorousVectorIcons inspect;
		label: 'In the image';
		tooltip: 'Inspect in the agent image';
		id: #'tool-call-inspect-in-image';
		priority: 10;
		action: [ :aButton | aButton phlow spawnObject: anImageToolCall lookedUp ]
]

{ #category : '*Gt4Llm-Workbench' }
GtLSessionChatToolCall >> imageToolCall [
	"How the agent image ran me, when the run of my chat is a work session's and I called the MCP server the agent image serves (GtLSessionChatRun>>#imageToolCallOf:); else nil."

	^ turn
		ifNotNil: [ :aTurn | 
			aTurn chat
				ifNotNil: [ :aChat | aChat run ifNotNil: [ :aRun | aRun imageToolCallOf: self ] ] ]
]

{ #category : '*Gt4Llm-Workbench' }
GtLSessionChatToolCall >> subagentTasks [
	"What each sub-agent of the call was given to do, as the Subagents card and the Timeline name them: an Agent or Task call's one task (taskLine); each agent of a Workflow call, as the call's Sub-agents view names it (taskLineOfSubagent:), or the call's task while none of their files is found."

	self name = 'Workflow' ifFalse: [ ^ {self taskLine} ].
	^ (self subagents asArray collect: [ :each | self taskLineOfSubagent: each ])
		ifEmpty: [ {self taskLine} ]
]

{ #category : '*Gt4Llm-Workbench' }
GtLSessionChatToolCall >> toolKind [
	"The kind of my tool, as the cards and the charts group calls: the MCP server of an MCP tool, else the built-in tool."

	^ self serverName ifNil: [ self name ]
]
