"
I am one tool call of an agent turn, as read from the transcript: the tool, its input, and once its result is in, whether it failed and the start of the result. When I come from a work session's transcript I know the work session, so a call of the session image's MCP server links to the tool call the image ran (my GtLImageToolCall).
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
		'imageToolCall'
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
	self isServedByTheSessionImage ifFalse: [ ^ aView empty ].
	^ aView forward
		title: 'In the session image';
		priority: 30;
		question: 'Can this tool call be inspected in the session image, and if not, why not?';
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
	self isServedByTheSessionImage ifFalse: [ ^ anAction noAction ].
	^ anAction button
		icon: BrGlamorousVectorIcons inspect;
		label: 'In the image';
		tooltip: 'Inspect in the session image';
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
GtLAgentToolCall >> isServedByTheSessionImage [
	^ self mcpServer
		ifNil: [ false ]
		ifNotNil: [ :aServer | aServer isServedByTheSessionImage ]
]

{ #category : 'testing' }
GtLAgentToolCall >> isSubagent [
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
GtLAgentToolCall >> workSession [
	^ workSession
]

{ #category : 'accessing' }
GtLAgentToolCall >> workSession: aWorkSession [
	workSession := aWorkSession
]
