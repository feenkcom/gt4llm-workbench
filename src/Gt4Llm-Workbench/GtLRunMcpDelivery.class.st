"
I give Claude Code the run's servers with --mcp-config, without --strict-mcp-config: the folder's .mcp.json, the user's servers and the inline servers of sub-agents load too, and a run server wins over a folder server of the same name (checked with claude 2.1.345). Through ACP the request carries the run's servers.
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
