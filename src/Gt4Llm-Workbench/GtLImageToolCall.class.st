"
I link a tool call of the agent's transcript to the tool message (a GtLToolMessage) the session image's MCP server keeps for it, matched by the tool use id, else by the tool name, the arguments and the time. I ask the image through the control channel in the background and fetch the remote (PharoLink) tool message only when it is inspected, keeping it only while that image process runs; my views show what only the workbench knows about the call (port, match, outcome, error, image process) and say why a call cannot be found.
"
Class {
	#name : 'GtLImageToolCall',
	#superclass : 'Object',
	#instVars : [
		'workSession',
		'toolCall',
		'evaluation',
		'remoteObject',
		'vmSessionId',
		'acpProblem'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'instance creation' }
GtLImageToolCall class >> forToolCall: anAgentToolCall in: aWorkSession [
	^ self new setWorkSession: aWorkSession toolCall: anAgentToolCall
]

{ #category : 'accessing' }
GtLImageToolCall >> acpProblem [
	^ acpProblem
]

{ #category : 'accessing' }
GtLImageToolCall >> acpToolCallSource [
	^ workSession launchMode acpToolCallSourceFor: self lookupId in: workSession
]

{ #category : 'looking up' }
GtLImageToolCall >> acpToolCallThen: aBlock [
	"aBlock gets the ACP tool call of the session image's driver as a remote object, or myself, whose acpProblem then says why there is none."

	acpProblem := nil.
	(GtLImageEvaluation
		workSession: workSession
		source: self acpToolCallSource
		whenDone: [ :anEvaluation | 
			anEvaluation result isSuccess
				ifFalse: [ acpProblem := 'this session image cannot look up ACP tool calls: '
							, anEvaluation result errorText asString ]
				ifTrue: [ anEvaluation result value
						ifNil: [ acpProblem := 'the ACP session of the current run has no tool call with this id' ] ].
			workSession announceAspect: #imageToolCall.
			aBlock
				value: (acpProblem ifNil: [ anEvaluation result value ] ifNotNil: [ self ]) ])
		start
]

{ #category : 'private' }
GtLImageToolCall >> currentVmSessionId [
	^ workSession controlChannel
		ifNotNil: [ :aChannel | aChannel isConnected ifTrue: [ aChannel remoteVmSessionId ] ]
]

{ #category : 'accessing' }
GtLImageToolCall >> evaluation [
	"The last look-up in the session image, a GtLImageEvaluation; nil before the first."

	^ evaluation
]

{ #category : 'accessing' }
GtLImageToolCall >> facts [
	"What the session image recorded for the call, as it summarised it; empty until it found the call."

	^ self state = #available
		ifTrue: [ STON fromString: evaluation result value ]
		ifFalse: [ Dictionary new ]
]

{ #category : 'views' }
GtLImageToolCall >> gtInTheImageFor: aView [
	<gtView>
	^ aView columnedList
		title: 'In the image';
		priority: 10;
		question: 'Can this tool call be inspected in the session image, and if not, why not?';
		items: [ self rows ];
		column: 'Property'
			text: [ :each | each first ]
			width: 110;
		column: 'Value' text: [ :each | each second ];
		send: [ :each | each third ];
		updateWhen: GtLWorkSessionChanged in: [ workSession announcer ];
		actionButtonIcon: BrGlamorousVectorIcons inspect
			id: #'image-tool-call-inspect-button'
			tooltip: 'Inspect the tool message of the session image''s MCP server'
			action: [ :aButton | self inspectFrom: aButton ];
		actionButtonIcon: BrGlamorousVectorIcons refresh
			id: #'image-tool-call-refresh'
			tooltip: 'Look the call up again in the session image'
			action: [ :aButton | self refresh ]
]

{ #category : 'views' }
GtLImageToolCall >> gtInputFor: aView [
	<gtView>
	^ aView forward
		title: 'Input';
		priority: 30;
		question: 'What did the agent send to the tool?';
		object: [ toolCall ];
		view: #gtInputFor:
]

{ #category : 'actions' }
GtLImageToolCall >> gtInspectAcpToolCallActionFor: anAction [
	<gtAction>
	self hasAcpToolCall ifFalse: [ ^ anAction noAction ].
	^ anAction button
		icon: BrGlamorousVectorIcons inspect;
		label: 'ACP';
		tooltip: 'Inspect the ACP tool call';
		id: #'image-tool-call-acp';
		priority: 11;
		action: [ :aButton | 
			self
				acpToolCallThen: [ :anObject | 
					BlTaskAction
						enqueueElement: aButton
						action: [ aButton phlow spawnObject: anObject ] ] ]
]

{ #category : 'actions' }
GtLImageToolCall >> gtInspectInTheImageActionFor: anAction [
	<gtAction>
	self isServedByTheSessionImage ifFalse: [ ^ anAction noAction ].
	^ anAction button
		icon: BrGlamorousVectorIcons inspect;
		label: 'Inspect';
		tooltip: 'Inspect the tool message of the session image''s MCP server';
		id: #'image-tool-call-inspect';
		priority: 10;
		action: [ :aButton | self inspectFrom: aButton ]
]

{ #category : 'views' }
GtLImageToolCall >> gtResultFor: aView [
	<gtView>
	^ aView forward
		title: 'Result';
		priority: 40;
		question: 'What did the agent get back from the tool?';
		object: [ toolCall ];
		view: #gtResultFor:
]

{ #category : 'views' }
GtLImageToolCall >> gtSummaryFor: aView [
	<gtView>
	^ aView textEditor
		title: 'Summary';
		priority: 20;
		question: 'What did the session image record for this call?';
		text: [ self summaryText ];
		updateWhen: GtLWorkSessionChanged in: [ workSession announcer ]
]

{ #category : 'testing' }
GtLImageToolCall >> hasAcpToolCall [
	^ self acpToolCallSource notNil
]

{ #category : 'looking up' }
GtLImageToolCall >> inspectFrom: anElement [
	self
		remoteObjectThen: [ :anObject | 
			BlTaskAction
				enqueueElement: anElement
				action: [ anElement phlow spawnObject: anObject ] ]
]

{ #category : 'testing' }
GtLImageToolCall >> isOfTheCurrentImageProcess [
	^ vmSessionId notNil and: [ vmSessionId = self currentVmSessionId ]
]

{ #category : 'testing' }
GtLImageToolCall >> isServedByTheSessionImage [
	^ toolCall isServedByTheSessionImage
]

{ #category : 'looking up' }
GtLImageToolCall >> lookedUp [
	"Looked up on request, and again unless the image found it or is being asked."

	(#(#available #looking) includes: self state) ifFalse: [ self refresh ].
	^ self
]

{ #category : 'accessing' }
GtLImageToolCall >> lookupId [
	"Only an id of letters, digits, _ and - goes into the code sent to the image; a call without one is found by name, arguments and time."

	| anId |
	anId := toolCall id.
	^ (anId notNil
		and: [ anId notEmpty
				and: [ anId allSatisfy: [ :each | each isAlphaNumeric or: [ '_-' includes: each ] ] ] ])
		ifTrue: [ anId ]
		ifFalse: [ nil ]
]

{ #category : 'private' }
GtLImageToolCall >> lookupSourceAnswering: aSummaryBoolean [
	"One expression that also works in an image whose session package has no GtLExecutedToolCalls: a missing class would fail at compile time, so it is looked up, and such an image is searched with gt4llm alone. It answers the summary of the call, or else the tool message the MCP server keeps for it."

	^ String
		streamContents: [ :aStream | 
			aStream
				nextPutAll: '(Smalltalk at: #GtLExecutedToolCalls ifAbsent: [ nil ])';
				cr;
				tab;
				nextPutAll: 'ifNil: [ ';
				nextPutAll: (self olderLookupSourceAnswering: aSummaryBoolean);
				nextPutAll: ' ]';
				cr;
				tab;
				nextPutAll: 'ifNotNil: [ :aClass | (aClass inImage detectId: ';
				print: self lookupId;
				nextPutAll: ' name: ';
				print: toolCall toolName;
				nextPutAll: ' arguments: ';
				print: (STONJSON toString: toolCall input);
				nextPutAll: ' from: ';
				nextPutAll: (self timeSourceOf: toolCall startedAt);
				nextPutAll: ' to: ';
				nextPutAll: (self timeSourceOf: toolCall endedAt);
				nextPutAll: ') ifNotNil: [ :aCall | aCall ';
				nextPutAll: (aSummaryBoolean ifTrue: [ 'summaryString' ] ifFalse: [ 'toolMessage' ]);
				nextPutAll: ' ] ]' ]
]

{ #category : 'accessing' }
GtLImageToolCall >> matchedByText [
	| aKey |
	aKey := self facts at: 'matchedBy' ifAbsent: [ nil ].
	aKey = 'toolUseId' ifTrue: [ ^ 'the tool use id' ].
	aKey = 'nameArgumentsAndTime'
		ifTrue: [ ^ 'the tool name, the arguments and the time ('
				, (self lookupId
						ifNil: [ 'the transcript has no tool use id for it' ]
						ifNotNil: [ 'no call in the session image has its tool use id' ]) , ')' ].
	^ ''
]

{ #category : 'private' }
GtLImageToolCall >> notFoundReason [
	self ranBeforeTheImageStarted
		ifTrue: [ ^ 'the call ran in an earlier run of the image: an MCP server keeps only the calls of its own run' ].
	^ self lookupId
		ifNil: [ 'the transcript has no tool use id for the call, and the MCP servers of the session image have no call of the same tool with the same arguments at that time (an older session package cannot look it up)' ]
		ifNotNil: [ 'the MCP servers of the session image have no call with this tool use id, nor one of the same tool with the same arguments at that time (an older session package looks only for the id, on its current MCP server)' ]
]

{ #category : 'private' }
GtLImageToolCall >> notServedReason [
	^ toolCall mcpServer
		ifNil: [ toolCall serverName
				ifNil: [ toolCall name , ' is a tool of the agent itself, not of an MCP server' ]
				ifNotNil: [ :aName | 'no MCP server of this work session is named ' , aName ] ]
		ifNotNil: [ :aServer | 
			toolCall name , ' is a tool of ' , aServer summaryText
				, ', which the session image does not serve' ]
]

{ #category : 'private' }
GtLImageToolCall >> olderLookupSourceAnswering: aSummaryBoolean [
	"An older session package: the image's current MCP server, by the tool use id only; it answers the summary, or else the tool message itself."

	self lookupId ifNil: [ ^ 'nil' ].
	^ String
		streamContents: [ :aStream | 
			aStream
				nextPutAll: '(GtLMcpServer current ifNotNil: [ :aServer | aServer historySnapshot detect: [ :each | each toolCall id = ';
				print: self lookupId;
				nextPutAll: ' ] ifNone: [ nil ] ])'.
			aSummaryBoolean
				ifTrue: [ aStream
						nextPutAll: ' ifNotNil: [ :aMessage | STON toString: (Dictionary new at: ''tool'' put: aMessage toolCall name; at: ''id'' put: aMessage toolCall id; at: ''created'' put: aMessage createdAt printString; at: ''matchedBy'' put: ''toolUseId''; at: ''olderSessionPackage'' put: true; yourself) ]' ] ]
]

{ #category : 'printing' }
GtLImageToolCall >> printOn: aStream [
	aStream
		nextPutAll: toolCall shortName;
		nextPutAll: ' in the session image (';
		nextPutAll: self state;
		nextPut: $)
]

{ #category : 'testing' }
GtLImageToolCall >> ranBeforeTheImageStarted [
	| aStart |
	aStart := workSession imageController imageProcess
			ifNotNil: [ :aProcess | aProcess startedAt ].
	^ aStart notNil
		and: [ toolCall startedAt notNil and: [ toolCall startedAt < aStart ] ]
]

{ #category : 'accessing' }
GtLImageToolCall >> reason [
	| aState |
	aState := self state.
	aState = #notServedByTheImage ifTrue: [ ^ self notServedReason ].
	aState = #unknown
		ifTrue: [ ^ evaluation
				ifNil: [ 'not looked up yet' ]
				ifNotNil: [ 'the image process changed since the last look-up: refresh to look again' ] ].
	aState = #looking ifTrue: [ ^ 'asking the session image…' ].
	aState = #failed
		ifTrue: [ ^ evaluation result isSuccess
				ifTrue: [ 'the session image answered ' , evaluation result value printString
						, ' instead of a summary' ]
				ifFalse: [ evaluation result errorText ] ].
	aState = #notFound ifTrue: [ ^ self notFoundReason ].
	^ 'found by ' , self matchedByText
]

{ #category : 'looking up' }
GtLImageToolCall >> refresh [
	"Asks the session image in the background which call of its MCP servers this was; the remote object is fetched only when it is inspected."

	remoteObject := nil.
	vmSessionId := nil.
	self isServedByTheSessionImage ifFalse: [ ^ self ].
	evaluation := GtLImageEvaluation
			workSession: workSession
			source: (self lookupSourceAnswering: true)
			whenDone: [ :anEvaluation | 
				vmSessionId := self currentVmSessionId.
				workSession announceAspect: #imageToolCall ].
	evaluation start
]

{ #category : 'accessing' }
GtLImageToolCall >> remoteObject [
	^ remoteObject
]

{ #category : 'looking up' }
GtLImageToolCall >> remoteObjectThen: aBlock [
	"aBlock gets the remote tool message the session image's MCP server keeps for the call, or what says why there is none: myself for a tool the image does not serve, else the evaluation. Calls on a remote object have no timeout, so it is fetched only on request."

	self isServedByTheSessionImage ifFalse: [ ^ aBlock value: self ].
	(remoteObject notNil and: [ self isOfTheCurrentImageProcess ])
		ifTrue: [ ^ aBlock value: remoteObject ].
	remoteObject := nil.
	(GtLImageEvaluation
		workSession: workSession
		source: (self lookupSourceAnswering: false)
		whenDone: [ :anEvaluation | 
			(anEvaluation result isSuccess and: [ anEvaluation result value notNil ])
				ifTrue: [ remoteObject := anEvaluation result value.
					vmSessionId := self currentVmSessionId ].
			aBlock value: (remoteObject ifNil: [ anEvaluation ]) ]) start
]

{ #category : 'views' }
GtLImageToolCall >> rows [
	| theFacts aServer |
	theFacts := self facts.
	aServer := toolCall mcpServer.
	^ Array
		streamContents: [ :aStream | 
			aStream
				nextPut: {'State'.
						self state asString.
						self};
				nextPut: {'Reason'.
						self reason.
						self};
				nextPut: {'Matched by'.
						self matchedByText.
						theFacts};
				nextPut: {'Tool use id'.
						toolCall id ifNil: [ 'none' ].
						toolCall};
				nextPut: {'Tool'.
						toolCall shortName.
						toolCall};
				nextPut: {'MCP server'.
						aServer ifNil: [ '' ] ifNotNil: [ :each | each summaryText ].
						aServer};
				nextPut: {'Port'.
						(theFacts at: 'port' ifAbsent: [ '' ]) asString.
						theFacts};
				nextPut: {'Created'.
						theFacts at: 'created' ifAbsent: [ '' ].
						theFacts};
				nextPut: {'Outcome'.
						theFacts at: 'state' ifAbsent: [ '' ].
						theFacts}.
			(theFacts at: 'errorText' ifAbsent: [ nil ])
				ifNotNil: [ :aText | 
					aStream
						nextPut: {'Error'.
								aText.
								theFacts} ].
			aStream
				nextPut: {'Image process'.
						vmSessionId ifNil: [ '' ] ifNotNil: [ :anId | 'VM session ' , anId ].
						workSession controlChannel}.
			acpProblem
				ifNotNil: [ :aText | 
					aStream
						nextPut: {'ACP tool call'.
								aText.
								self} ] ]
]

{ #category : 'initialization' }
GtLImageToolCall >> setWorkSession: aWorkSession toolCall: anAgentToolCall [
	workSession := aWorkSession.
	toolCall := anAgentToolCall
]

{ #category : 'accessing' }
GtLImageToolCall >> state [
	self isServedByTheSessionImage ifFalse: [ ^ #notServedByTheImage ].
	evaluation ifNil: [ ^ #unknown ].
	evaluation isPending ifTrue: [ ^ #looking ].
	evaluation result isSuccess ifFalse: [ ^ #failed ].
	self isOfTheCurrentImageProcess ifFalse: [ ^ #unknown ].
	evaluation result value ifNil: [ ^ #notFound ].
	^ evaluation result value isString ifTrue: [ #available ] ifFalse: [ #failed ]
]

{ #category : 'views' }
GtLImageToolCall >> summaryText [
	| theFacts |
	theFacts := self facts.
	theFacts ifEmpty: [ ^ self reason ].
	^ String cr
		join: (theFacts keys asSortedCollection
				collect: [ :aKey | aKey , ': ' , (theFacts at: aKey) asString ])
]

{ #category : 'private' }
GtLImageToolCall >> timeSourceOf: aDateAndTime [
	^ aDateAndTime
		ifNil: [ 'nil' ]
		ifNotNil: [ '(DateAndTime fromString: ' , aDateAndTime printString printString , ')' ]
]

{ #category : 'accessing' }
GtLImageToolCall >> toolCall [
	^ toolCall
]

{ #category : 'accessing' }
GtLImageToolCall >> vmSessionId [
	"The VM session of the image process that answered the last look-up."

	^ vmSessionId
]

{ #category : 'accessing' }
GtLImageToolCall >> workSession [
	^ workSession
]
