"
I am the port probe of the examples' fake environment: I answer which ports listen from the fake processes, without opening a socket.

I stand for the {{gtClass:GtLPortProbe}}, which connects to local TCP ports. I ask a {{gtClass:GtLFakeWorkbenchProcesses}} instead: a port listens when a fake process holds it and accepts connections ({{gtMethod:GtLFakePortProbe>>#isListening:}}), can be bound when no one holds it ({{gtMethod:GtLFakePortProbe>>#canBind:}}), and answers MCP when a fake image holds it and does not hang ({{gtMethod:GtLFakePortProbe>>#answersMcpAt:}}). {{gtMethod:GtLFakePortProbe>>#connections}} records the ports I connected to, in order, since a real probe's connection is one the image must accept. {{gtMethod:GtLWorkbenchExamples>>#fakeEnvironmentWithHome:host:}} makes me with {{gtMethod:GtLFakePortProbe class>>#processes:}}, so the port allocation and the readiness checks of every workbench example go through me.
"
Class {
	#name : 'GtLFakePortProbe',
	#superclass : 'GtLPortProbe',
	#instVars : [
		'processes',
		'connections'
	],
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'instance creation' }
GtLFakePortProbe class >> processes: aFakeProcessService [
	^ self new setProcesses: aFakeProcessService
]

{ #category : 'probing' }
GtLFakePortProbe >> answersMcpAt: aPort [
	self connections add: aPort.
	^ (processes imageHoldingPort: aPort)
		ifNil: [ false ]
		ifNotNil: [ :aProcess | aProcess isHanging not ]
]

{ #category : 'probing' }
GtLFakePortProbe >> canBind: aPort [
	^ (processes isPortHeld: aPort) not
]

{ #category : 'accessing' }
GtLFakePortProbe >> connections [
	"The ports I connected to, in order: a real probe opens a connection that the image must accept and close."

	^ connections ifNil: [ connections := OrderedCollection new ]
]

{ #category : 'probing' }
GtLFakePortProbe >> isListening: aPort [
	self connections add: aPort.
	^ processes acceptsConnectionsOn: aPort
]

{ #category : 'initialization' }
GtLFakePortProbe >> setProcesses: aFakeProcessService [
	processes := aFakeProcessService
]
