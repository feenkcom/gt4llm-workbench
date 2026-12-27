"
I am one tool call of an agent turn, as the transcript records it.

I hold the tool and its input and, once its result is in, whether it failed and the first 2000 characters of the result.

- An MCP tool is named `mcp__<server>__<tool>`, and I show it as `<server>: <tool>` ({{gtMethod:GtLAgentToolCall>>#shortName}}).
- When I come from a work session's transcript, I know the work session. So a call to the agent image's MCP server links to the call the image ran ({{gtMethod:GtLAgentToolCall>>#imageToolCall}}, a {{gtClass:GtLImageToolCall}}). A call to a server that the run did not give the agent is flagged ({{gtMethod:GtLAgentToolCall>>#isOfAnOutsideServer}}).
- An Agent or Task call starts one sub-agent, and a Workflow call starts several. I show what they did, through the transcript I was read from ({{gtMethod:GtLAgentToolCall>>#subagentEntries}}): from their own files, or from the inline side chain of an older transcript. I also show what Claude Code reports of the sub-agent ({{gtClass:GtLSubagentUsage}}).
"
Class {
	#name : 'GtLAgentToolCall',
	#superclass : 'Object',
	#instVars : [
		'id',
		'name',
		'input',
		'resultText',
		'failed',
		'startedAt',
		'endedAt',
		'workSession',
		'imageToolCall',
		'transcript',
		'subagentUsage'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'accessing' }
GtLAgentToolCall class >> displayNameOf: aToolName [
	"A tool's name as the Chat, the header and the MCP servers view show it: <server>: <tool> for an MCP tool (mcp__<server>__<tool>), else the name."

	^ (self new setFrom: (Dictionary with: 'name' -> aToolName)) shortName
]

{ #category : 'instance creation' }
GtLAgentToolCall class >> fromDictionary: aDictionary [
	^ self new setFrom: aDictionary
]

{ #category : 'accessing' }
GtLAgentToolCall >> duration [
	(startedAt isNil or: [ endedAt isNil ]) ifTrue: [ ^ nil ].
	^ endedAt - startedAt
]

{ #category : 'accessing' }
GtLAgentToolCall >> endedAt [
	^ endedAt
]

{ #category : 'consuming' }
GtLAgentToolCall >> endedAt: aDateAndTime [
	endedAt := aDateAndTime
]

{ #category : 'views' }
GtLAgentToolCall >> gtInTheImageFor: aView [
	<gtView>
	self isServedByTheAgentImage ifFalse: [ ^ aView empty ].
	^ aView forward
		title: 'In the agent image';
		priority: 30;
		question: 'Can this tool call be inspected in the agent image, and if not, why not?';
		object: [ self imageToolCall lookedUp ];
		view: #gtInTheImageFor:
]

{ #category : 'gt-extensions' }
GtLAgentToolCall >> gtInputFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Input';
		priority: 20;
		question: 'With which input was the tool called?';
		items: [ input associations ];
		column: 'Name'
			text: [ :each | each key ]
			width: 120;
		column: 'Value' text: [ :each | each value asString ];
		send: [ :each | each value ]
]

{ #category : 'views' }
GtLAgentToolCall >> gtInspectInTheImageActionFor: anAction [
	<gtAction>
	self isServedByTheAgentImage ifFalse: [ ^ anAction noAction ].
	^ anAction button
		icon: BrGlamorousVectorIcons inspect;
		label: 'In the image';
		tooltip: 'Inspect in the agent image';
		id: #'tool-call-inspect-in-image';
		priority: 10;
		action: [ :aButton | aButton phlow spawnObject: self imageToolCall lookedUp ]
]

{ #category : 'gt-extensions' }
GtLAgentToolCall >> gtResultFor: aView [
	<gtView>
	resultText ifNil: [ ^ aView empty ].
	^ aView textEditor
		title: 'Result';
		priority: 10;
		question: 'What did the tool answer (the first 2000 characters)?';
		text: [ resultText ]
]

{ #category : 'gt-extensions' }
GtLAgentToolCall >> gtSubagentFor: aView [
	<gtView>
	self startsSubagents ifFalse: [ ^ aView empty ].
	^ aView columnedList
		title: 'Sub-agent';
		priority: 15;
		question: 'What did the sub-agents of this call do (an Agent call''s one, a workflow''s several), as their own conversations show it, and which sub-agent wrote each entry?';
		items: [ self subagentEntriesByAgent asArray ];
		column: 'Agent'
			text: [ :each | each key ifNil: [ '' ] ifNotNil: [ :aSession | aSession agentId ifNil: [ '' ] ] ]
			width: 90;
		column: 'Time'
			text: [ :each | 
				each value time
					ifNil: [ '' ]
					ifNotNil: [ :aTime | aTime asLocal asTime print24 ] ]
			width: 65;
		column: 'Kind'
			text: [ :each | each value kindName ]
			width: 110;
		column: 'Entry'
			text: [ :each | GtLAgentAnswer firstLineOf: each value summary ];
		send: [ :each | each value ]
]

{ #category : 'gt-extensions' }
GtLAgentToolCall >> gtSubagentUsageFor: aView [
	<gtView>
	self startsSubagents ifFalse: [ ^ aView empty ].
	^ aView columnedList
		title: 'Sub-agent usage';
		priority: 16;
		question: 'What does Claude Code report of this sub-agent (its tool uses, its final context and its duration), which files hold its conversation, and how many tokens did it use?';
		items: [ self subagentUsageRows ];
		column: 'Property'
			text: [ :each | each key ]
			width: 250;
		column: 'Value'
			text: [ :each | (each value ifNil: [ '' ]) gtDisplayString ifEmpty: [ '—' ] ];
		send: [ :each | each value ]
]

{ #category : 'testing' }
GtLAgentToolCall >> hasResult [
	^ failed notNil
]

{ #category : 'accessing' }
GtLAgentToolCall >> id [
	^ id
]

{ #category : 'accessing' }
GtLAgentToolCall >> imageToolCall [
	^ imageToolCall ifNil: [ imageToolCall := workSession imageToolCallFor: self ]
]

{ #category : 'accessing' }
GtLAgentToolCall >> input [
	^ input
]

{ #category : 'testing' }
GtLAgentToolCall >> isFailed [
	^ failed = true
]

{ #category : 'testing' }
GtLAgentToolCall >> isOfAnOutsideServer [
	"Whether my MCP server is none of the servers the run live at my start gave the agent, names compared after rewriting every character outside [A-Za-z0-9] to _; a call no run holds, or of a run that did not record its servers, is not flagged."

	| aRun theNames |
	(self serverName isNil or: [ workSession isNil ]) ifTrue: [ ^ false ].
	aRun := workSession runAt: startedAt.
	(aRun isNil or: [ aRun hasRecordedItsMcpServers not ]) ifTrue: [ ^ false ].
	theNames := aRun givenMcpServerNames
			collect: [ :each | GtLAgentOwnMcpServer normalizedName: each ].
	^ (theNames includes: (GtLAgentOwnMcpServer normalizedName: self serverName))
		not
]

{ #category : 'testing' }
GtLAgentToolCall >> isServedByTheAgentImage [
	^ self mcpServer
		ifNil: [ false ]
		ifNotNil: [ :aServer | aServer isServedByTheAgentImage ]
]

{ #category : 'testing' }
GtLAgentToolCall >> isSubagent [
	"Whether I am a sub-agent call (Agent, Task), as the activity's sub-agents and the card count them; a Workflow call starts sub-agents too (startsSubagents), but is no sub-agent itself."

	^ #('Task' 'Agent') includes: name
]

{ #category : 'accessing' }
GtLAgentToolCall >> kindName [
	"The built-in tool, or the MCP server of an MCP tool."

	^ self serverName ifNil: [ name ]
]

{ #category : 'accessing' }
GtLAgentToolCall >> mcpServer [
	"The configuration of the work session's MCP server that offers this tool, or nil for a built-in tool."

	(workSession isNil or: [ self serverName isNil ]) ifTrue: [ ^ nil ].
	^ workSession mcpServerOfTool: name
]

{ #category : 'accessing' }
GtLAgentToolCall >> name [
	^ name
]

{ #category : 'printing' }
GtLAgentToolCall >> printOn: aStream [
	aStream
		nextPutAll: self shortName;
		nextPutAll: ' ';
		nextPutAll: self summary
]

{ #category : 'consuming' }
GtLAgentToolCall >> result: aContent failed: aBoolean [
	| aText |
	aText := aContent isString
			ifTrue: [ aContent ]
			ifFalse: [ String
					streamContents: [ :aStream | 
						(aContent ifNil: [ #() ])
							do: [ :each | 
								(each isDictionary and: [ each includesKey: 'text' ])
									ifTrue: [ aStream nextPutAll: (each at: 'text') ] ] ] ].
	resultText := aText size > 2000
			ifTrue: [ aText first: 2000 ]
			ifFalse: [ aText ].
	failed := aBoolean = true
]

{ #category : 'accessing' }
GtLAgentToolCall >> resultText [
	^ resultText
]

{ #category : 'accessing' }
GtLAgentToolCall >> serverName [
	"MCP tools are named mcp__<server>__<tool>; a server name may contain single underscores."

	| aRest anEnd |
	(name beginsWith: 'mcp__') ifFalse: [ ^ nil ].
	aRest := name allButFirst: 5.
	anEnd := aRest indexOfSubCollection: '__'.
	^ anEnd < 2 ifTrue: [ nil ] ifFalse: [ aRest first: anEnd - 1 ]
]

{ #category : 'initialization' }
GtLAgentToolCall >> setFrom: aDictionary [
	id := aDictionary at: 'id' ifAbsent: [ nil ].
	name := aDictionary at: 'name' ifAbsent: [ '?' ].
	input := (aDictionary at: 'input' ifAbsent: [ nil ]) ifNil: [ Dictionary new ]
]

{ #category : 'accessing' }
GtLAgentToolCall >> shortName [
	^ self serverName
		ifNil: [ name ]
		ifNotNil: [ :aServerName | aServerName , ': ' , self toolName ]
]

{ #category : 'accessing' }
GtLAgentToolCall >> startedAt [
	^ startedAt
]

{ #category : 'consuming' }
GtLAgentToolCall >> startedAt: aDateAndTime [
	startedAt := aDateAndTime
]

{ #category : 'testing' }
GtLAgentToolCall >> startsSubagents [
	"Whether I start sub-agents, whose content I then show: an Agent or Task call starts one, a Workflow call several."

	^ #('Task' 'Agent' 'Workflow') includes: name
]

{ #category : 'accessing' }
GtLAgentToolCall >> statusColor [
	self hasResult ifFalse: [ ^ BrGlamorousColors primaryBorderColor ].
	^ self isFailed
		ifTrue: [ BrGlamorousColors errorBackgroundColor ]
		ifFalse: [ BrGlamorousColors successBackgroundColor ]
]

{ #category : 'accessing' }
GtLAgentToolCall >> statusText [
	self hasResult ifFalse: [ ^ 'running' ].
	^ self isFailed ifTrue: [ 'failed' ] ifFalse: [ 'done' ]
]

{ #category : 'accessing' }
GtLAgentToolCall >> subagentEntries [
	"What my sub-agents did: the entries of their own conversations, read from their files, or from my inline side chain in an older transcript; empty for a call that starts no sub-agent."

	(self startsSubagents and: [ transcript notNil ]) ifFalse: [ ^ #() ].
	^ transcript subagentEntriesOfCall: id
]

{ #category : 'accessing' }
GtLAgentToolCall >> subagentEntriesByAgent [
	"subagentEntries with the sub-agent file that wrote each (nil for an inline side chain), for a workflow whose several sub-agents write in turn."

	(self startsSubagents and: [ transcript notNil ]) ifFalse: [ ^ #() ].
	^ transcript subagentEntriesByAgentOfCall: id
]

{ #category : 'accessing' }
GtLAgentToolCall >> subagentSessions [
	"The files of my sub-agents (gt4llm's GtLClaudeCodeSubagentSession: one for an Agent call, several for a workflow), empty when it ran inline, its files are gone, or I start no sub-agent."

	(self startsSubagents and: [ transcript notNil ]) ifFalse: [ ^ #() ].
	^ transcript subagentSessionsOfCall: id
]

{ #category : 'accessing' }
GtLAgentToolCall >> subagentUsage [
	"What Claude Code reports of my sub-agent (a GtLSubagentUsage), once my result or my task notification gave it; nil before, and for any other call."

	^ subagentUsage
]

{ #category : 'consuming' }
GtLAgentToolCall >> subagentUsage: aSubagentUsage [
	subagentUsage := aSubagentUsage
]

{ #category : 'gt-extensions' }
GtLAgentToolCall >> subagentUsageRows [
	| theSessions |
	theSessions := self subagentSessions.
	^ {'Reported by Claude Code' -> self subagentUsageText.
		'Tool uses' -> (subagentUsage ifNotNil: [ :aUsage | aUsage toolUses ]).
		'Tokens (its final context)'
			-> (subagentUsage ifNotNil: [ :aUsage | aUsage tokens ]).
		'Duration (ms)' -> (subagentUsage ifNotNil: [ :aUsage | aUsage durationMs ])}
		, (theSessions
				ifEmpty: [ {'Its file' -> 'none: it ran inline, or its file is gone'} ]
				ifNotEmpty: [ theSessions asArray collect: [ :each | 'Its file' -> each ] ])
		, {'Tokens it used, with its sub-agents'
					-> (theSessions
							ifEmpty: [ nil ]
							ifNotEmpty: [ theSessions
									inject: 0
									into: [ :aSum :each | aSum + (GtLAgentActivity totalOf: each tokenCountsByModelWithSubagents) ] ])}
]

{ #category : 'accessing' }
GtLAgentToolCall >> subagentUsageText [
	"Claude Code's line for my sub-agent (5 tool uses · 1.2k tokens · 1.0 s), empty when it is not known."

	^ subagentUsage ifNil: [ '' ] ifNotNil: [ :aUsage | aUsage printString ]
]

{ #category : 'accessing' }
GtLAgentToolCall >> summary [
	"The input that tells most about the call, on one line."

	#('description' 'command' 'cmd' 'file_path' 'path' 'pattern' 'url' 'query' 'code' 'prompt')
		do: [ :aKey | 
			(input at: aKey ifAbsent: [ nil ])
				ifNotNil: [ :aValue | 
					| aLine |
					aLine := (aValue asString lines ifEmpty: [ #('') ]) first trimBoth.
					^ aLine size > 100 ifTrue: [ (aLine first: 100) , '…' ] ifFalse: [ aLine ] ] ].
	^ ''
]

{ #category : 'accessing' }
GtLAgentToolCall >> toolName [
	"The tool's own name: without the mcp__<server>__ prefix of an MCP tool."

	^ self serverName
		ifNil: [ name ]
		ifNotNil: [ :aServerName | name allButFirst: aServerName size + 7 ]
]

{ #category : 'accessing' }
GtLAgentToolCall >> transcript: aTranscript [
	"The transcript I was read from (GtLTranscript): a sub-agent call reaches its sub-agent's content through it."

	transcript := aTranscript
]

{ #category : 'accessing' }
GtLAgentToolCall >> workSession [
	^ workSession
]

{ #category : 'accessing' }
GtLAgentToolCall >> workSession: aWorkSession [
	workSession := aWorkSession
]
