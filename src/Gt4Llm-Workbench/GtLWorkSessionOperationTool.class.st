"
I am an MCP tool of the manager that submits one registry kind to one work session, as the actions do, for a caller that cannot confirm: a plan that needs a confirmation is refused with what it would lose. I answer the work session's summary with the outcome, or an error with the reason when the operation is refused or fails. One instance per kind, made by my class side: stopAgent (Stop agent), startWorkSession (Start image), gatherChanges, syncChanges, updateImage and stopImage; my subclass GtLDeleteWorkSessionTool is deleteWorkSession.
"
Class {
	#name : 'GtLWorkSessionOperationTool',
	#superclass : 'GtLWorkbenchTool',
	#instVars : [
		'kindKey',
		'toolName',
		'toolDescription'
	],
	#category : 'Gt4Llm-Workbench-Manager',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Manager'
}

{ #category : 'instance creation' }
GtLWorkSessionOperationTool class >> gatherChanges [
	^ self
		kindKey: #gatherChanges
		name: 'gatherChanges'
		description: 'Gathers the work session image''s own code changes into the manager for review, through the session''s code transfer (by default read from its Epicea stores on disk); nothing is applied to the manager. Answers the summary with the outcome, or an error with the reason when Gather is refused or fails.'
]

{ #category : 'instance creation' }
GtLWorkSessionOperationTool class >> kindKey: aSymbol name: aName description: aDescription [
	^ self new
		setKindKey: aSymbol
		name: aName
		description: aDescription
]

{ #category : 'instance creation' }
GtLWorkSessionOperationTool class >> startWorkSession [
	^ self
		kindKey: #startImage
		name: 'startWorkSession'
		description: 'Starts the image of a stopped work session (its MCP server and control channel); the agent does not start: when the session is running (waitUntilWorkSession state running), give it a prompt with sendPrompt. Answers the summary with the outcome, or an error with the reason when the start is refused (not stopped, busy, capacity, ...).'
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
		description: 'Stops only the image of a work session: Save and quit, or Quit keeping the unsaved work for the next start when the image cannot save. A plan that would lose work is refused, and the error says what would be lost.'
]

{ #category : 'instance creation' }
GtLWorkSessionOperationTool class >> syncChanges [
	^ self
		kindKey: #syncChanges
		name: 'syncChanges'
		description: 'Sends all the manager''s code changes to the running work session image through its code transfer, and records them so that every later start replays them. Answers the summary with the outcome, or an error with the reason when Sync is refused (the image does not run, another operation runs, ...) or fails.'
]

{ #category : 'instance creation' }
GtLWorkSessionOperationTool class >> updateImage [
	^ self
		kindKey: #updateImage
		name: 'updateImage'
		description: 'Replaces the image of a stopped work session with a fresh one of its image source and carries the session''s own work into it. Answers the summary with the outcome, or an error with the reason when Update is refused (the image runs, the session does not own its image, ...) or fails.'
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
	^ aWorkSession submitWithoutConfirmation: kindKey
]

{ #category : 'accessing' }
GtLWorkSessionOperationTool >> workSessionIdDescription [
	<magritteDescription>
	^ self class workSessionIdDescription
]
