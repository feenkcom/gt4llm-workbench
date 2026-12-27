"
I am a client-shaped known MCP server for examples: a fixed HTTP server configuration that the New session form lists with a checkbox.

A client defines its known servers the same way: a subclass of an MCP server kind (here {{gtClass:GtLHttpMcpServer}}) whose class-side default is marked `<gtLWorkbenchKnownMcpServer: n>` ({{gtMethod:GtLExampleClientMcpServer class>>#default}}). I exist for the examples ({{gtMethod:GtLExampleClientMcpServer class>>#isOfferedOnlyInExamples}}), so only workbenches that name me offer me. Used by {{gtMethod:GtLWorkbenchRequestFormExamples>>#formListsTheKnownMcpServers}} and {{gtMethod:GtLWorkbenchRequestFormExamples>>#formSelectsTheMcpServersOfTheNewSession}}.
"
Class {
	#name : 'GtLExampleClientMcpServer',
	#superclass : 'GtLHttpMcpServer',
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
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
