"
I am the MCP server a session image's startup run starts: GT's MCP server served by a GtLGuardedHttpServer, so that a taken port fails my start and a busy image keeps a bounded number of connections.
"
Class {
	#name : 'GtLSessionMcpServer',
	#superclass : 'GtLMcpServer',
	#category : 'Gt4Llm-Workbench-Session-Image',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'Image'
}

{ #category : 'starting' }
GtLSessionMcpServer >> start [
	| anHttpServer |
	anHttpServer := (GtLGuardedHttpServer onPort: self port)
			delegate: (ZnDispatcherDelegate new
					map: '/'
					to: [ :request :response | self handleRequest: request ]);
			yourself.
	anHttpServer start.
	server := anHttpServer
]
