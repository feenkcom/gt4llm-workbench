"
I am a manager MCP tool over the workbench API. I never call a session image: I answer from cached facts, and mutating calls only submit operations.
"
Class {
	#name : 'GtLWorkbenchTool',
	#superclass : 'GtLAbstractMagritteFunctionTool',
	#instVars : [
		'workbench'
	],
	#category : 'Gt4Llm-Workbench-Manager',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Manager'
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
		GtLWorkSessionOperationTool gatherChanges.
		GtLWorkSessionOperationTool syncChanges.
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
	"A refused or failed operation is an MCP error with its reason; otherwise the summary of its work session with the outcome so far."

	(anOperation isRefused or: [ anOperation isFailed ])
		ifTrue: [ ^ GtLWorkbenchToolProblem operation: anOperation ].
	^ (GtLWorkSessionSummary of: anOperation workSession)
		lastOutcome: anOperation summary;
		yourself
]

{ #category : 'performing' }
GtLWorkbenchTool >> performToolCall: aToolCall inContext: anExecutionContext [
	^ GtLOperationRequester
		value: 'MCP tool ' , self name
		during: [ super performToolCall: aToolCall inContext: anExecutionContext ]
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
	"Through the gate of the image's enablement: a session image, and an image where the workbench is not enabled, serve no manager tools."

	^ workbench ifNil: [ workbench := GtLWorkbenchActivation workbench ]
]

{ #category : 'accessing' }
GtLWorkbenchTool >> workbench: aWorkbench [
	workbench := aWorkbench
]
