"
I am a client-shaped known MCP server for examples: a subclass of an MCP server kind (here GtLHttpMcpServer) whose class-side default, marked <gtLWorkbenchKnownMcpServer: n>, gives a fixed configuration that the New session form lists with a checkbox. A client defines its known servers the same way. I exist for the examples (isOfferedOnlyInExamples), so only workbenches that name me offer me.
"
Class {
	#name : 'GtLExampleClientMcpServer',
	#superclass : 'GtLHttpMcpServer',
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
}

{ #category : 'accessing' }
GtLExampleClientMcpServer class >> default [
	<gtLWorkbenchKnownMcpServer: 10>
	^ self new
		name: 'docs-example';
		url: 'https://mcp.example.com/docs';
		header: 'Authorization' value: 'Bearer ${EXAMPLE_DOCS_TOKEN}';
		yourself
]

{ #category : 'testing' }
GtLExampleClientMcpServer class >> isOfferedOnlyInExamples [
	^ true
]

{ #category : 'persistence' }
GtLExampleClientMcpServer class >> jsonType [
	^ 'example.client'
]
