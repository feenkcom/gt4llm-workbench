"
I am the default MCP delivery of Claude Code: only the run's own servers reach the agent.

In a terminal the command line has `--mcp-config <session folder>/mcp-<launch id>.json --strict-mcp-config`, so neither the folder's .mcp.json, nor the user's servers, nor the servers a sub-agent lists inline load (checked with claude 2.1.345). Through ACP the request carries the same servers and asks claude-agent-acp for strictMcpConfig in its Claude Code options; an agent image whose gt4llm cannot pass these options runs with the run's servers but not strict, and the start step says so.
"
Class {
	#name : 'GtLStrictRunMcpDelivery',
	#superclass : 'GtLMcpDelivery',
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'form' }
GtLStrictRunMcpDelivery class >> formLabel [
	<gtLWorkbenchFormChoice: 10>
	^ 'Only the run''s servers (strict)'
]

{ #category : 'persistence' }
GtLStrictRunMcpDelivery class >> jsonType [
	^ 'strictRunFile'
]

{ #category : 'launching' }
GtLStrictRunMcpDelivery >> argumentsFor: aMcpConfigurationFile [
	^ {'--mcp-config'.
		aMcpConfigurationFile fullName.
		'--strict-mcp-config'}
]

{ #category : 'accessing' }
GtLStrictRunMcpDelivery >> formChoice [
	^ #strictRunFile
]

{ #category : 'testing' }
GtLStrictRunMcpDelivery >> isDefault [
	^ true
]

{ #category : 'testing' }
GtLStrictRunMcpDelivery >> isStrict [
	^ true
]

{ #category : 'launching' }
GtLStrictRunMcpDelivery >> loadsInlineSubAgentServers [
	"claude 2.1.345: Skipping frontmatter MCP servers: blocked by --strict-mcp-config."

	^ false
]
