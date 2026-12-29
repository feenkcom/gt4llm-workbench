"
I am a workbench MCP tool that submits one kind of operation to one work session: stopAgent, startImage, updateImage or stopImage.

My class side makes one instance per kind ({{gtMethod:GtLWorkSessionOperationTool class>>#stopAgent}}, {{gtMethod:GtLWorkSessionOperationTool class>>#startImage}}, {{gtMethod:GtLWorkSessionOperationTool class>>#updateImage}}, {{gtMethod:GtLWorkSessionOperationTool class>>#stopImage}}), with its tool name, the key of the kind in the workbench's registry, and its description. I submit the kind as the work session's action does, but with no person confirming it ({{gtMethod:GtLWorkSession>>#submitOperation:}}): the runner's confirmation rule refuses a plan that needs one, with what it would lose. I answer the work session's summary with the outcome, or an error with the reason. My subclass {{gtClass:GtLDeleteWorkSessionTool}} is deleteWorkSession.
"
Class {
	#name : 'GtLWorkSessionOperationTool',
	#superclass : 'GtLWorkbenchMcpTool',
	#instVars : [
		'kindKey',
		'toolName',
		'toolDescription'
	],
	#category : 'Gt4Llm-Workbench-McpTools',
	#package : 'Gt4Llm-Workbench',
	#tag : 'McpTools'
}

{ #category : 'instance creation' }
GtLWorkSessionOperationTool class >> kindKey: aSymbol name: aName description: aDescription [
	^ self new
		setKindKey: aSymbol
		name: aName
		description: aDescription
]

{ #category : 'instance creation' }
GtLWorkSessionOperationTool class >> startImage [
	^ self
		kindKey: #startImage
		name: 'startImage'
		description: 'Starts only the image of a stopped work session (its MCP server and control channel), not its agent: when the session is running (waitUntilWorkSession state running), give it a prompt with sendPrompt. Answers the summary with the outcome, or an error with the reason when the start is refused (not stopped, busy, running limit, ...).'
]

{ #category : 'instance creation' }
GtLWorkSessionOperationTool class >> stopAgent [
	^ self
		kindKey: #stopAgent
		name: 'stopAgent'
		description: 'Stops the agent of a work session (its process and terminal); the image keeps running, so a later sendPrompt can continue the conversation. Answers the summary with the outcome, or an error with the reason when the stop is refused (no live agent, busy with another operation, ...).'
]

{ #category : 'instance creation' }
GtLWorkSessionOperationTool class >> stopImage [
	^ self
		kindKey: #stopImage
		name: 'stopImage'
		description: 'Stops only the image of a work session: Save and quit, or Quit keeping the unsaved work for the next start when the image cannot save. A plan that would lose work is refused, and the error says what would be lost. An agent that runs in a terminal keeps running without its image (state imageDownAgentAlive): shutdownWorkSessions stops both.'
]

{ #category : 'instance creation' }
GtLWorkSessionOperationTool class >> updateImage [
	^ self
		kindKey: #updateImage
		name: 'updateImage'
		description: 'Replaces the image of a stopped work session with a fresh one of its image source and carries the work session''s own work into it. Answers the summary with the outcome, or an error with the reason when Update is refused (the image runs, the session does not own its image, ...) or fails.'
]

{ #category : 'accessing' }
GtLWorkSessionOperationTool >> description [
	^ toolDescription
]

{ #category : 'accessing' }
GtLWorkSessionOperationTool >> kindKey [
	^ kindKey
]

{ #category : 'accessing' }
GtLWorkSessionOperationTool >> name [
	^ toolName
]

{ #category : 'private' }
GtLWorkSessionOperationTool >> privatePerformToolCall: aToolCall inContext: anExecutionContext [
	^ self
		workSessionIn: aToolCall
		ifFound: [ :aWorkSession | self outcomeOf: (self submitTo: aWorkSession) ]
]

{ #category : 'initialization' }
GtLWorkSessionOperationTool >> setKindKey: aSymbol name: aName description: aDescription [
	kindKey := aSymbol.
	toolName := aName.
	toolDescription := aDescription
]

{ #category : 'private' }
GtLWorkSessionOperationTool >> submitTo: aWorkSession [
	^ aWorkSession submitOperation: kindKey
]

{ #category : 'accessing' }
GtLWorkSessionOperationTool >> workSessionIdDescription [
	<magritteDescription>
	^ self class workSessionIdDescription
]
