"
I am an MCP server for examples that records its port, its tools and whether it was started, and never opens a socket.

I stand for the `GtLMcpServer` of gt4llm that the workbench tools service runs ({{gtClass:GtLWorkbenchToolsService}}): an example gives me to the service (`aWorkbench workbenchToolsService server: GtLExampleMcpServer new`) and then starts it on a port, so the workbench agent folder and its settings are written for that port while nothing listens. Used by {{gtClass:GtLWorkbenchClaudeSettingsExamples}}, {{gtClass:GtLWorkbenchEnablementExamples}}, GtLWorkbenchLifecycleExamples, GtLWorkbenchHostExamples and GtLWorkbenchScripterExamples.
"
Class {
	#name : 'GtLExampleMcpServer',
	#superclass : 'Object',
	#instVars : [
		'port',
		'isRunning',
		'tools'
	],
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'accessing' }
GtLExampleMcpServer >> addTools: aCollection [
	self tools addAll: aCollection
]

{ #category : 'accessing' }
GtLExampleMcpServer >> isRunning [
	^ isRunning ifNil: [ false ]
]

{ #category : 'accessing' }
GtLExampleMcpServer >> port [
	^ port
]

{ #category : 'accessing' }
GtLExampleMcpServer >> port: aPort [
	port := aPort
]

{ #category : 'actions' }
GtLExampleMcpServer >> start [
	isRunning := true
]

{ #category : 'actions' }
GtLExampleMcpServer >> stop [
	isRunning := false
]

{ #category : 'accessing' }
GtLExampleMcpServer >> tools [
	^ tools ifNil: [ tools := OrderedCollection new ]
]
