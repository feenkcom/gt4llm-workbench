"
I give Claude Code only the run's own servers: --mcp-config <session>/mcp-<launchId>.json --strict-mcp-config, so neither the folder's .mcp.json, nor the user's servers, nor a sub-agent's inline servers load (checked with claude 2.1.345). Through ACP the request carries the same servers, but there is no strict: the adapter loads the folder's .mcp.json and the user's servers too (claude-agent-acp 0.114.0), so through ACP I am the same as the run file without strict and the form offers one choice for both. I am the default.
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

{ #category : 'launching' }
GtLStrictRunMcpDelivery >> loadsInlineSubAgentServers [
	"claude 2.1.345: Skipping frontmatter MCP servers: blocked by --strict-mcp-config."

	^ false
]
