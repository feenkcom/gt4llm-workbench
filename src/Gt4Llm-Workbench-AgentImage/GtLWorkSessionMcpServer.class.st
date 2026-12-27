"
I am the MCP server that an agent image starts for its work session: gt4llm's MCP server, served by a {{gtClass:GtLGuardedHttpServer}}.

The guarded server listens on this machine only, binds its port in the process that starts me, so that a taken port fails my start and the startup run can take another one ({{gtMethod:GtLAgentImageEnvironment>>#startMcpServerOn:for:}}), and keeps a bounded number of connections while the image is busy.
"
Class {
	#name : 'GtLWorkSessionMcpServer',
	#superclass : 'GtLMcpServer',
	#category : 'Gt4Llm-Workbench-AgentImage-Image',
	#package : 'Gt4Llm-Workbench-AgentImage',
	#tag : 'Image'
}

{ #category : 'starting' }
GtLWorkSessionMcpServer >> start [
	| anHttpServer |
	anHttpServer := (GtLGuardedHttpServer onPort: self port)
			delegate: (ZnDispatcherDelegate new
					map: '/'
					to: [ :request :response | self handleRequest: request ]);
			yourself.
	anHttpServer start.
	server := anHttpServer
]
