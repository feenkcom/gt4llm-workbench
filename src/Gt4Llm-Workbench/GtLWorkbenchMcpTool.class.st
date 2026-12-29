"
I am one of the workbench MCP tools: an MCP tool that the workbench agent calls, over the API of the workbench.

{{gtMethod:GtLWorkbenchMcpTool class>>#allFor:}} makes the whole set, in the order the workbench agent's instructions list them; it lists the tools by name, so a new tool is a subclass added there (no pragma collects them); the workbench MCP tools server serves them ({{gtClass:GtLWorkbenchMcpToolsService}}). I never call an agent image myself: I answer from what the monitor last observed (the latest probes), and a call that changes something submits an operation, as the workbench's actions do. The operations that can need a confirmation are submitted without one, since the agent cannot confirm: a plan that would lose work is refused with what it would lose.

Every call runs with the requester ""MCP tool `<name>`"" ({{gtClass:GtLOperationRequester}}), so the operations show who asked, and, when the workbench has a Beacon emitter, between a start and an end signal ({{gtClass:GtLMcpToolCallSignal}}). I answer a summary ({{gtClass:GtLWorkSessionSummary}}, {{gtClass:GtLWorkSessionSummaries}}, {{gtClass:GtLProfileSummaries}}), or, when the call did not get its outcome, an error with the reason ({{gtClass:GtLWorkbenchMcpToolProblem}}, {{gtMethod:GtLWorkbenchMcpTool>>#outcomeOf:}}). A tool made without a workbench takes the image's activated workbench ({{gtMethod:GtLWorkbenchActivation class>>#workbench}}), which fails with the reason where the workbench is not enabled.
"
Class {
	#name : 'GtLWorkbenchMcpTool',
	#superclass : 'GtLAbstractMagritteFunctionTool',
	#instVars : [
		'workbench'
	],
	#category : 'Gt4Llm-Workbench-McpTools',
	#package : 'Gt4Llm-Workbench',
	#tag : 'McpTools'
}

{ #category : 'instance creation' }
GtLWorkbenchMcpTool class >> allFor: aWorkbench [
	^ {GtLListProfilesTool new.
		GtLLaunchWorkSessionTool new.
		GtLListWorkSessionsTool new.
		GtLWaitUntilWorkSessionTool new.
		GtLSendPromptTool new.
		GtLWorkSessionOperationTool stopAgent.
		GtLWorkSessionOperationTool startImage.
		GtLShutdownWorkSessionsTool new.
		GtLDeleteUnusedWorkSessionsTool new.
		GtLWorkSessionOperationTool updateImage.
		GtLWorkSessionOperationTool stopImage.
		GtLDeleteWorkSessionTool deleteOne}
		collect: [ :each | each workbench: aWorkbench ]
]

{ #category : 'testing' }
GtLWorkbenchMcpTool class >> isAbstract [
	^ self = GtLWorkbenchMcpTool
]

{ #category : 'magritte' }
GtLWorkbenchMcpTool class >> workSessionIdDescription [
	^ MAStringDescription new
		label: 'Work session id';
		accessor: #workSessionId;
		comment: 'The workSessionId of a work session, as listWorkSessions answers it.';
		beRequired
]

{ #category : 'answering' }
GtLWorkbenchMcpTool >> outcomeOf: anOperation [
	"A refused operation, or one that ended without doing it, is an MCP error with its reason; otherwise the summary of its work session with the outcome so far."

	(anOperation isRefused or: [ anOperation endedWithoutDoingIt ])
		ifTrue: [ ^ GtLWorkbenchMcpToolProblem operation: anOperation ].
	^ (GtLWorkSessionSummary of: anOperation workSession)
		lastOutcome: anOperation summary;
		yourself
]

{ #category : 'performing' }
GtLWorkbenchMcpTool >> performToolCall: aToolCall inContext: anExecutionContext [
	^ GtLOperationRequester
		value: 'MCP tool ' , self name
		during: [ self
				signalCall: aToolCall
				during: [ super performToolCall: aToolCall inContext: anExecutionContext ] ]
]

{ #category : 'signals' }
GtLWorkbenchMcpTool >> signalCall: aToolCall during: aBlock [
	"The call's start and end signals around aBlock, with the tool's name, the requester, the duration and how it ended; aBlock alone while the workbench has no Beacon emitter."

	| anEmitter |
	anEmitter := (workbench
			ifNil: [ nil ]
			ifNotNil: [ :aWorkbench | aWorkbench beaconLog emitter ])
			ifNil: [ ^ aBlock value ].
	^ GtLMcpToolCallSignal
		key: (anEmitter nextKeyWith: 'mcp')
		event: 'toolCall'
		data: (Dictionary new
				at: 'tool' put: self name asString;
				at: 'requester' put: GtLOperationRequester value asString;
				yourself)
		around: aBlock
		emit: [ :aSignal | anEmitter emit: aSignal ]
]

{ #category : 'answering' }
GtLWorkbenchMcpTool >> waitUntilEnded: anOperations [
	^ self workbench operationEnvironment
		waitForTheEndsOf: anOperations
		within: self workbench settings stopAllTimeout
]

{ #category : 'answering' }
GtLWorkbenchMcpTool >> workSessionIn: aToolCall ifFound: aBlock [
	| anId |
	anId := aToolCall arguments at: 'workSessionId' ifAbsent: [ nil ].
	^ aBlock
		value: (self workbench
				workSessionWithId: anId
				ifNone: [ ^ GtLWorkbenchMcpToolProblem unknownWorkSessionId: anId ])
]

{ #category : 'accessing' }
GtLWorkbenchMcpTool >> workbench [
	"Through the gate of the image's enablement: an agent image, and an image where the workbench is not enabled, serve no workbench MCP tools."

	^ workbench ifNil: [ workbench := GtLWorkbenchActivation workbench ]
]

{ #category : 'accessing' }
GtLWorkbenchMcpTool >> workbench: aWorkbench [
	workbench := aWorkbench
]
