"
I am a workbench tool: one MCP tool of the workbench agent, over the API of the workbench.

{{gtMethod:GtLWorkbenchTool class>>#allFor:}} makes the whole set, in the order the workbench agent's instructions list them; it lists the tools by name, so a new tool is a subclass added there (no pragma collects them); the workbench tools server serves them ({{gtClass:GtLWorkbenchToolsService}}). I never call an agent image myself: I answer from the facts the monitor last observed, and a call that changes something submits an operation, as the workbench's actions do. The operations that can need a confirmation are submitted without one, since the agent cannot confirm: a plan that would lose work is refused with what it would lose.

Every call runs with the requester ""MCP tool `<name>`"" ({{gtClass:GtLOperationRequester}}), so the operations show who asked, and, when the workbench has a Beacon observer, between a start and an end signal ({{gtClass:GtLMcpToolCallSignal}}). I answer a summary ({{gtClass:GtLWorkSessionSummary}}, {{gtClass:GtLWorkSessionSummaries}}, {{gtClass:GtLProfileSummaries}}), or, when the call did not get its outcome, an error with the reason ({{gtClass:GtLWorkbenchToolProblem}}, {{gtMethod:GtLWorkbenchTool>>#outcomeOf:}}). A tool made without a workbench takes the image's activated workbench ({{gtMethod:GtLWorkbenchActivation class>>#workbench}}), which fails with the reason where the workbench is not enabled.
"
Class {
	#name : 'GtLWorkbenchTool',
	#superclass : 'GtLAbstractMagritteFunctionTool',
	#instVars : [
		'workbench'
	],
	#category : 'Gt4Llm-Workbench-WorkbenchTools',
	#package : 'Gt4Llm-Workbench',
	#tag : 'WorkbenchTools'
}

{ #category : 'instance creation' }
GtLWorkbenchTool class >> allFor: aWorkbench [
	^ {GtLListProfilesTool new.
		GtLLaunchWorkSessionTool new.
		GtLListWorkSessionsTool new.
		GtLWaitUntilWorkSessionTool new.
		GtLSendPromptTool new.
		GtLWorkSessionOperationTool stopAgent.
		GtLWorkSessionOperationTool startWorkSession.
		GtLShutdownWorkSessionsTool new.
		GtLDeleteUnusedWorkSessionsTool new.
		GtLWorkSessionOperationTool updateImage.
		GtLWorkSessionOperationTool stopImage.
		GtLDeleteWorkSessionTool deleteOne}
		collect: [ :each | each workbench: aWorkbench ]
]

{ #category : 'testing' }
GtLWorkbenchTool class >> isAbstract [
	^ self = GtLWorkbenchTool
]

{ #category : 'magritte' }
GtLWorkbenchTool class >> workSessionIdDescription [
	^ MAStringDescription new
		label: 'Work session id';
		accessor: #workSessionId;
		comment: 'The workSessionId of a work session, as listWorkSessions answers it.';
		beRequired
]

{ #category : 'answering' }
GtLWorkbenchTool >> outcomeOf: anOperation [
	"A refused operation, or one that ended without doing it, is an MCP error with its reason; otherwise the summary of its work session with the outcome so far."

	(anOperation isRefused or: [ anOperation endedWithoutDoingIt ])
		ifTrue: [ ^ GtLWorkbenchToolProblem operation: anOperation ].
	^ (GtLWorkSessionSummary of: anOperation workSession)
		lastOutcome: anOperation summary;
		yourself
]

{ #category : 'performing' }
GtLWorkbenchTool >> performToolCall: aToolCall inContext: anExecutionContext [
	^ GtLOperationRequester
		value: 'MCP tool ' , self name
		during: [ self
				signalCall: aToolCall
				during: [ super performToolCall: aToolCall inContext: anExecutionContext ] ]
]

{ #category : 'signals' }
GtLWorkbenchTool >> signalCall: aToolCall during: aBlock [
	"The call's start and end signals around aBlock, with the tool's name, the requester, the duration and how it ended; aBlock alone while the workbench has no Beacon observer."

	| anObserver |
	anObserver := (workbench
			ifNil: [ nil ]
			ifNotNil: [ :aWorkbench | aWorkbench beaconObserver ])
			ifNil: [ ^ aBlock value ].
	^ GtLMcpToolCallSignal
		key: (anObserver nextKeyWith: 'mcp')
		event: 'toolCall'
		data: (Dictionary new
				at: 'tool' put: self name asString;
				at: 'requester' put: GtLOperationRequester value asString;
				yourself)
		around: aBlock
		emit: [ :aSignal | anObserver emit: aSignal ]
]

{ #category : 'answering' }
GtLWorkbenchTool >> waitUntilEnded: anOperations [
	^ self workbench environment waiter
		waitUntil: [ anOperations allSatisfy: [ :each | each isEnded ] ]
		timeout: self workbench settings stopAllTimeout
]

{ #category : 'answering' }
GtLWorkbenchTool >> workSessionIn: aToolCall ifFound: aBlock [
	| anId |
	anId := aToolCall arguments at: 'workSessionId' ifAbsent: [ nil ].
	^ aBlock
		value: (self workbench
				workSessionWithId: anId
				ifNone: [ ^ GtLMissingDomainObject new objectName: anId printString ])
]

{ #category : 'accessing' }
GtLWorkbenchTool >> workbench [
	"Through the gate of the image's enablement: an agent image, and an image where the workbench is not enabled, serve no workbench tools."

	^ workbench ifNil: [ workbench := GtLWorkbenchActivation workbench ]
]

{ #category : 'accessing' }
GtLWorkbenchTool >> workbench: aWorkbench [
	workbench := aWorkbench
]
