"
I am the MCP delivery of Claude Code that gives the run's own file and lets the other servers load too.

The command line has `--mcp-config <the run's file>` without `--strict-mcp-config`, so the folder's .mcp.json, the user's servers and the servers a sub-agent lists inline load too.

A server of the run wins over a folder's server of the same name (checked with claude 2.1.345). Through ACP the request carries the run's servers, and the adapter loads the folder's and the user's servers too. I am for setups that need those servers, which {{gtClass:GtLStrictRunMcpDelivery}} keeps out.
"
Class {
	#name : 'GtLRunMcpDelivery',
	#superclass : 'GtLMcpDelivery',
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'form' }
GtLRunMcpDelivery class >> formLabel [
	<gtLWorkbenchFormChoice: 20>
	^ 'The run''s, the folder''s and the user''s servers'
]

{ #category : 'persistence' }
GtLRunMcpDelivery class >> jsonType [
	^ 'runFile'
]

{ #category : 'launching' }
GtLRunMcpDelivery >> argumentsFor: aMcpConfigurationFile [
	^ {'--mcp-config'.
		aMcpConfigurationFile fullName}
]

{ #category : 'accessing' }
GtLRunMcpDelivery >> formChoice [
	^ #runFile
]
