"
I am an MCP server for examples that records its port, its tools and whether it was started, and never opens a socket.

I stand for the {{gtClass:GtLMcpServer}} of gt4llm that the workbench MCP tools service runs ({{gtClass:GtLWorkbenchMcpToolsService}}): an example gives me to the service (`aWorkbench workbenchMcpToolsService server: GtLExampleMcpServer new`) and then starts it on a port, so the workbench agent folder and its settings are written for that port while nothing listens. Used by {{gtClass:GtLWorkbenchClaudeSettingsExamples}}, {{gtClass:GtLWorkbenchEnablementExamples}}, {{gtClass:GtLWorkbenchLifecycleExamples}}, {{gtClass:GtLWorkbenchHostExamples}} and {{gtClass:GtLWorkbenchScripterExamples}}.
"
Class {
	#name : 'GtLExampleMcpServer',
	#superclass : 'Object',
	#instVars : [
		'port',
		'isRunning',
		'tools',
		'portsInUse'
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
GtLExampleMcpServer >> failToListenOn: aPort [
	self portsInUse add: aPort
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

{ #category : 'accessing' }
GtLExampleMcpServer >> portsInUse [
	^ portsInUse ifNil: [ portsInUse := Set new ]
]

{ #category : 'actions' }
GtLExampleMcpServer >> start [
	"Listens unless the port is one I fail to listen on (failToListenOn:), as a real server does when another process bound the port in the meantime."

	isRunning := (self portsInUse includes: port) not
]

{ #category : 'actions' }
GtLExampleMcpServer >> stop [
	isRunning := false
]

{ #category : 'accessing' }
GtLExampleMcpServer >> tools [
	^ tools ifNil: [ tools := OrderedCollection new ]
]
