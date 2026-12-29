"
I am one tool call that this agent image's MCP server ran, as {{gtClass:GtLExecutedToolCalls}} found it for the workbench image.

I hold the tool message gt4llm keeps for the call, the port of its server, its error record if it failed, and how the agent's call was matched to me (by tool use id, or by name, arguments and time). The workbench image shows my summary ({{gtMethod:GtLExecutedToolCall>>#summaryString}}, plain STON) and inspects my tool message as a remote object; in the agent image my Facts and Error views show the call.
"
Class {
	#name : 'GtLExecutedToolCall',
	#superclass : 'Object',
	#instVars : [
		'toolMessage',
		'port',
		'errorRecord',
		'matchedBy'
	],
	#category : 'Gt4Llm-Workbench-AgentImage-Image',
	#package : 'Gt4Llm-Workbench-AgentImage',
	#tag : 'Image'
}

{ #category : 'accessing' }
GtLExecutedToolCall >> createdAt [
	^ toolMessage createdAt
]

{ #category : 'accessing' }
GtLExecutedToolCall >> errorRecord [
	^ errorRecord
]

{ #category : 'accessing' }
GtLExecutedToolCall >> errorText [
	errorRecord ifNil: [ ^ nil ].
	^ errorRecord exception
		ifNil: [ 'failed without a recorded exception' ]
		ifNotNil: [ :anException | anException description ]
]

{ #category : 'accessing' }
GtLExecutedToolCall >> factPairs [
	^ {'Tool' -> self toolName.
		'Id' -> (self id ifNil: [ 'none: the client sent no tool use id' ]).
		'Port' -> port.
		'Created' -> self createdAt.
		'State' -> self stateText.
		'Matched by' -> self matchedByText.
		'Tool message' -> toolMessage}
]

{ #category : 'views' }
GtLExecutedToolCall >> gtErrorFor: aView [
	<gtView>
	self isFailed ifFalse: [ ^ aView empty ].
	^ aView textEditor
		title: 'Error';
		priority: 5;
		question: 'Why did the tool fail, and where?';
		text: [ String cr join: {self errorText} , self stackLines ]
]

{ #category : 'views' }
GtLExecutedToolCall >> gtFactsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Facts';
		priority: 10;
		question: 'Which tool ran, when, on which port, how did it end, and how was it matched?';
		items: [ self factPairs ];
		column: 'Fact'
			text: [ :each | each key ]
			width: 100;
		column: 'Value' text: [ :each | each value ifNil: [ '' ] ];
		send: [ :each | each value ]
]

{ #category : 'accessing' }
GtLExecutedToolCall >> id [
	^ toolMessage toolCall id
]

{ #category : 'testing' }
GtLExecutedToolCall >> isFailed [
	^ errorRecord notNil
]

{ #category : 'accessing' }
GtLExecutedToolCall >> matchedBy [
	^ matchedBy
]

{ #category : 'accessing' }
GtLExecutedToolCall >> matchedByText [
	matchedBy = #toolUseId ifTrue: [ ^ 'the tool use id' ].
	matchedBy = #nameArgumentsAndTime
		ifTrue: [ ^ 'the tool name, the arguments and the time (no tool use id was sent)' ].
	^ 'not matched'
]

{ #category : 'accessing' }
GtLExecutedToolCall >> output [
	^ toolMessage output
]

{ #category : 'accessing' }
GtLExecutedToolCall >> port [
	^ port
]

{ #category : 'printing' }
GtLExecutedToolCall >> printOn: aStream [
	aStream
		nextPutAll: self toolName asString;
		nextPutAll: ' on port ';
		print: port;
		nextPutAll: ' (';
		nextPutAll: self stateText;
		nextPut: $)
]

{ #category : 'initialization' }
GtLExecutedToolCall >> setToolMessage: aToolMessage port: aPort errorRecord: anErrorRecord matchedBy: aSymbol [
	toolMessage := aToolMessage.
	port := aPort.
	errorRecord := anErrorRecord.
	matchedBy := aSymbol
]

{ #category : 'accessing' }
GtLExecutedToolCall >> stackLines [
	"Kept only while the exception's contexts are; an exception that was never signalled has none."

	| aContext |
	aContext := errorRecord
			ifNotNil: [ errorRecord exception
					ifNotNil: [ :anException | anException signalContext ifNotNil: [ anException signalerContext ] ] ].
	^ aContext
		ifNil: [ #() ]
		ifNotNil: [ (aContext stackOfSize: 30) collect: [ :each | each printString ] ]
]

{ #category : 'accessing' }
GtLExecutedToolCall >> stateText [
	self isFailed ifTrue: [ ^ 'failed' ].
	^ self output ifNil: [ 'no result yet' ] ifNotNil: [ 'done' ]
]

{ #category : 'converting' }
GtLExecutedToolCall >> summaryString [
	"What the workbench image shows without a remote object, as STON."

	^ STON
		toString: (Dictionary new
				at: 'tool' put: self toolName;
				at: 'id' put: self id;
				at: 'port' put: port;
				at: 'created' put: self createdAt printString;
				at: 'state' put: self stateText;
				at: 'failed' put: self isFailed;
				at: 'errorText' put: self errorText;
				at: 'matchedBy' put: (matchedBy ifNotNil: [ :aSymbol | aSymbol asString ]);
				yourself)
]

{ #category : 'accessing' }
GtLExecutedToolCall >> toolMessage [
	^ toolMessage
]

{ #category : 'accessing' }
GtLExecutedToolCall >> toolName [
	^ toolMessage toolCall name
]
