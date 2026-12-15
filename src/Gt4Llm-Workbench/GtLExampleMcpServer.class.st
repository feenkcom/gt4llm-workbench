"
I stand for a GtLMcpServer in examples: I record the port and whether I was started, and never open a socket.
"
Class {
	#name : 'GtLExampleMcpServer',
	#superclass : 'Object',
	#instVars : [
		'port',
		'isRunning',
		'tools'
	],
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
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
