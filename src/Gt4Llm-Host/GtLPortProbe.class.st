"
I tell whether a local TCP port is in use, and whether an MCP server answers on it.

{{gtMethod:GtLPortProbe>>#isHeld:}} counts a port as held when something listens on it or when it cannot be bound: a process that listens but does not accept refuses a connection as a free port does. {{gtMethod:GtLPortProbe>>#answersMcpAt:}} posts a JSON-RPC request to 127.0.0.1 on the port and counts any JSON-RPC answer, an error too, since not every MCP server answers a ping.
"
Class {
	#name : 'GtLPortProbe',
	#superclass : 'GtLHostService',
	#category : 'Gt4Llm-Host-Host',
	#package : 'Gt4Llm-Host',
	#tag : 'Host'
}

{ #category : 'probing' }
GtLPortProbe >> answersMcpAt: aPort [
	^ [ | aClient |
	aClient := ZnClient new
			timeout: 2;
			url: (GtLHost loopbackUrlOfPort: aPort);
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
