"
I tell whether a local TCP port listens and whether an MCP server answers JSON-RPC on it (any answer counts: GT's server has no ping).
"
Class {
	#name : 'GtLPortProbe',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'probing' }
GtLPortProbe >> answersMcpAt: aPort [
	^ [ | aClient |
	aClient := ZnClient new
			timeout: 2;
			url: 'http://localhost:' , aPort printString , '/';
			entity: (ZnEntity json: '{"jsonrpc":"2.0","id":1,"method":"ping"}');
			headerAt: 'Accept' put: 'application/json, text/event-stream';
			yourself.
	aClient post.
	aClient response contents asString includesSubstring: 'jsonrpc' ]
		on: Error
		do: [ :anError | false ]
]

{ #category : 'probing' }
GtLPortProbe >> canBind: aPort [
	| aSocket |
	aSocket := Socket newTCP.
	^ [ [ aSocket listenOn: aPort backlogSize: 1.
	aSocket isValid ] on: SocketError do: [ :anError | false ] ]
		ensure: [ aSocket destroy ]
]

{ #category : 'probing' }
GtLPortProbe >> isHeld: aPort [
	"A process that listens but does not accept (its backlog full) refuses a connect as a free port does; only a bind tells it apart."

	^ (self isListening: aPort) or: [ (self canBind: aPort) not ]
]

{ #category : 'probing' }
GtLPortProbe >> isListening: aPort [
	| aSocket |
	^ [ [ aSocket := Socket newTCP.
	aSocket
		connectTo: NetNameResolver loopBackAddress
		port: aPort
		waitForConnectionFor: 1.
	aSocket isConnected ] on: Error do: [ :anError | false ] ]
		ensure: [ aSocket ifNotNil: [ aSocket closeAndDestroy ] ]
]
