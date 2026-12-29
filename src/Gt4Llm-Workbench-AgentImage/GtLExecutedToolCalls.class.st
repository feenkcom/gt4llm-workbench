"
I find, in this agent image, the tool calls its MCP servers ran, so that the workbench image can show the call behind a tool use of the agent.

{{gtMethod:GtLExecutedToolCalls class>>#inImage}} takes the MCP servers the image's startup kept, one per MCP service, or else the current MCP server. {{gtMethod:GtLExecutedToolCalls>>#detectId:name:arguments:from:to:}} finds one call, as a {{gtClass:GtLExecutedToolCall}}: by the tool use id Claude Code sends with each call ({{gtMethod:GtLExecutedToolCalls>>#withId:}}), else, for a client that sends none, by the same tool with equal arguments created within five seconds of the agent's call ({{gtMethod:GtLExecutedToolCalls>>#withName:arguments:from:to:}}). I only read the servers' histories and errors; the workbench image asks me through the control channel.
"
Class {
	#name : 'GtLExecutedToolCalls',
	#superclass : 'Object',
	#instVars : [
		'servers'
	],
	#category : 'Gt4Llm-Workbench-AgentImage-Image',
	#package : 'Gt4Llm-Workbench-AgentImage',
	#tag : 'Image'
}

{ #category : 'remote' }
GtLExecutedToolCalls class >> detectIdSource: anId name: aName arguments: anArgumentsLine from: aStartTime to: anEndTime answering: aSelector [
	"The source of the look-up of a tool call the MCP servers of the agent image ran, answering aSelector of it (summaryString or toolMessage), or nil when none matches; the times are DateAndTimes or nil."

	^ '('
		, (GtLRemoteSource
				to: 'GtLExecutedToolCalls inImage'
				send: #detectId:name:arguments:from:to:
				with: {anId.
						aName.
						anArgumentsLine.
						self timeExpressionOf: aStartTime.
						self timeExpressionOf: anEndTime}) , ') ifNotNil: [ :aCall | '
		, (GtLRemoteSource
				to: 'aCall'
				send: aSelector
				with: #()) , ' ]'
]

{ #category : 'instance creation' }
GtLExecutedToolCalls class >> inImage [
	"The MCP servers the startup kept, one per MCP service (kept as mcp:<port>); an image started without the workbench has only the current server. A startup of the examples keeps ports instead of servers."

	| theServers |
	theServers := GtLAgentImageStartup current
			ifNil: [ #() ]
			ifNotNil: [ :aRun | 
				(aRun keptObjects associations
					select: [ :each | (each key beginsWith: 'mcp:') and: [ each value respondsTo: #historySnapshot ] ])
					collect: [ :each | (each key allButFirst: 4) asInteger -> each value ] ].
	theServers
		ifEmpty: [ theServers := GtLMcpServer current
					ifNil: [ #() ]
					ifNotNil: [ :aServer | {aServer port -> aServer} ] ].
	^ self servers: theServers asArray
]

{ #category : 'instance creation' }
GtLExecutedToolCalls class >> servers: theAssociations [
	"Port -> MCP server."

	^ self new setServers: theAssociations
]

{ #category : 'private' }
GtLExecutedToolCalls class >> timeExpressionOf: aDateAndTime [
	^ aDateAndTime
		ifNotNil: [ GtLRemoteSource
				expression: (GtLRemoteSource
						to: 'DateAndTime'
						send: #fromString:
						with: {aDateAndTime printString}) ]
]

{ #category : 'accessing' }
GtLExecutedToolCalls >> all [
	"Every call of my servers, the newest first."

	^ (servers
		flatCollect: [ :aPortAndServer | 
			aPortAndServer value historySnapshot
				collect: [ :each | 
					self
						call: each
						on: aPortAndServer
						matchedBy: nil ] ])
		asSortedCollection: [ :a :b | a createdAt >= b createdAt ]
]

{ #category : 'private' }
GtLExecutedToolCalls >> call: aToolMessage on: aPortAndServer matchedBy: aSymbol [
	^ GtLExecutedToolCall new
		setToolMessage: aToolMessage
		port: aPortAndServer key
		errorRecord: (self errorRecordOf: aToolMessage in: aPortAndServer value)
		matchedBy: aSymbol
]

{ #category : 'finding' }
GtLExecutedToolCalls >> detectId: anId name: aToolName arguments: aJsonString from: aStart to: anEnd [
	^ (self withId: anId)
		ifNil: [ self
				withName: aToolName
				arguments: aJsonString
				from: aStart
				to: anEnd ]
]

{ #category : 'private' }
GtLExecutedToolCalls >> errorRecordOf: aToolMessage in: aServer [
	"Newer gt4llm keeps the tool message in the error record; older releases (v1.1.721) keep only the request, whose meta carries the tool use id."

	^ aServer errorsSnapshot
		detect: [ :each | 
			(each respondsTo: #toolMessage)
				ifTrue: [ each toolMessage == aToolMessage ]
				ifFalse: [ aToolMessage toolCall id notNil
						and: [ (each respondsTo: #jsonRpc)
								and: [ each jsonRpc notNil
										and: [ (aServer toolCallIdFrom: each jsonRpc) = aToolMessage toolCall id ] ] ] ] ]
		ifNone: [ nil ]
]

{ #category : 'views' }
GtLExecutedToolCalls >> gtExecutedToolCallsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Executed tool calls';
		priority: 10;
		question: 'Which tool calls did this image''s MCP servers run, on which port and when?';
		items: [ self all asArray ];
		column: 'Created'
			text: [ :each | each createdAt ifNil: [ '' ] ]
			width: 230;
		column: 'Port'
			text: [ :each | each port ]
			width: 60;
		column: 'Tool' text: [ :each | each toolName ];
		column: 'Id' text: [ :each | each id ifNil: [ '' ] ];
		column: 'Failed'
			text: [ :each | each isFailed ifTrue: [ 'failed' ] ifFalse: [ '' ] ]
			width: 60
]

{ #category : 'printing' }
GtLExecutedToolCalls >> printOn: aStream [
	aStream
		nextPutAll: 'Executed tool calls of ';
		print: servers size;
		nextPutAll: ' MCP server'.
	servers size = 1 ifFalse: [ aStream nextPut: $s ]
]

{ #category : 'accessing' }
GtLExecutedToolCalls >> servers [
	^ servers
]

{ #category : 'initialization' }
GtLExecutedToolCalls >> setServers: theAssociations [
	servers := theAssociations
]

{ #category : 'finding' }
GtLExecutedToolCalls >> withId: anId [
	"Claude Code sends the tool use id of its transcript with each call; the MCP server keeps it as the id of the call."

	anId isEmptyOrNil ifTrue: [ ^ nil ].
	servers
		do: [ :aPortAndServer | 
			(aPortAndServer value historySnapshot
				detect: [ :each | each toolCall id = anId ]
				ifNone: [ nil ])
				ifNotNil: [ :aMessage | 
					^ self
						call: aMessage
						on: aPortAndServer
						matchedBy: #toolUseId ] ].
	^ nil
]

{ #category : 'finding' }
GtLExecutedToolCalls >> withName: aToolName arguments: aJsonString from: aStart to: anEnd [
	"For clients that send no tool use id: a call of the same tool with equal arguments, created within five seconds of the agent's call, the closest to its start."

	| theArguments theCandidates aBest |
	(aStart isNil or: [ aToolName isNil ]) ifTrue: [ ^ nil ].
	theArguments := GtLCanonicalJson lineOf: (GtLCanonicalJson read: aJsonString).
	theCandidates := servers
			flatCollect: [ :aPortAndServer | 
				(aPortAndServer value historySnapshot
					select: [ :each | 
						each toolCall name = aToolName
							and: [ (each createdAt
									between: aStart - 5 seconds
									and: (anEnd ifNil: [ aStart ]) + 5 seconds)
									and: [ (GtLCanonicalJson lineOf: each toolCall rawArguments) = theArguments ] ] ])
					collect: [ :each | aPortAndServer -> each ] ].
	theCandidates ifEmpty: [ ^ nil ].
	aBest := theCandidates
			detectMin: [ :each | (each value createdAt - aStart) abs ].
	^ self
		call: aBest value
		on: aBest key
		matchedBy: #nameArgumentsAndTime
]
