"
I am a workbench MCP tool that submits one kind of operation to one work session: stopAgent, startImage, updateImage or stopImage.

My class side makes one instance per kind ({{gtMethod:GtLWorkSessionOperationTool class>>#stopAgent}}, {{gtMethod:GtLWorkSessionOperationTool class>>#startImage}}, {{gtMethod:GtLWorkSessionOperationTool class>>#updateImage}}, {{gtMethod:GtLWorkSessionOperationTool class>>#stopImage}}), with its tool name, the key of the kind in the workbench's registry, and what it answers. My description ({{gtMethod:GtLWorkSessionOperationTool>>#description}}) is written for the calling agent: the first sentence of my kind's description ({{gtMethod:GtLOperationKind>>#leadSentence}}), which the menus and their previews start with too, then what the tool does further and answers, naming only tools and states that exist. The kind's other sentences speak to a person at a menu, of labels and confirmations no tool has. I submit the kind as the work session's action does, but with no person confirming it ({{gtMethod:GtLWorkSession>>#submitOperation:}}): the runner's confirmation rule refuses a plan that needs one, with what it would lose. I answer the work session's summary with the outcome, or an error with the reason. My subclass {{gtClass:GtLDeleteWorkSessionTool}} is deleteWorkSession.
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
		description: 'The agent does not start: when the session is running (waitUntilWorkSession state running), give it a prompt with sendPrompt. Answers the summary with the outcome, or an error with the reason when the start is refused (not stopped, busy, running limit, ...).'
]

{ #category : 'instance creation' }
GtLWorkSessionOperationTool class >> stopAgent [
	^ self
		kindKey: #stopAgent
		name: 'stopAgent'
		description: 'The image keeps running, and a later sendPrompt continues the conversation. Answers the summary with the outcome, or an error with the reason when the stop is refused (no live agent, busy with another operation, ...).'
]

{ #category : 'instance creation' }
GtLWorkSessionOperationTool class >> stopImage [
	^ self
		kindKey: #stopImage
		name: 'stopImage'
		description: 'An agent that runs in a terminal keeps running: the work session is then in the state imageDownAgentAlive, and shutdownWorkSessions stops both. A plan that would lose work is refused, and the error says what would be lost.'
]

{ #category : 'instance creation' }
GtLWorkSessionOperationTool class >> updateImage [
	^ self
		kindKey: #updateImage
		name: 'updateImage'
		description: 'The old image is not kept. Answers the summary with the outcome, or an error with the reason when the update is refused (the image runs, the session does not own its image, ...) or fails.'
]

{ #category : 'accessing' }
GtLWorkSessionOperationTool >> description [
	"What the kind does (the first sentence of GtLOperationKind>>#description, true for any caller), then what this tool does further and answers, written for the calling agent: the kind's other sentences speak to a person at a menu, of labels and confirmations no tool has."

	| aRegistry |
	aRegistry := workbench
			ifNil: [ GtLOperationRegistry default ]
			ifNotNil: [ :aWorkbench | aWorkbench registry ].
	^ (aRegistry kindAt: kindKey) leadSentence , ' ' , toolDescription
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
