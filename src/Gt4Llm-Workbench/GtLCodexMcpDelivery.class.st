"
I am the one way the MCP servers of a run reach Codex: the agent folder's .codex/config.toml, which the Codex kind writes before each launch with a table mcp_servers.<name> per server. I have no formLabel on my class side, so the form never offers me among Claude Code's deliveries; the Codex kind offers me alone.
"
Class {
	#name : 'GtLCodexMcpDelivery',
	#superclass : 'GtLMcpDelivery',
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'persistence' }
GtLCodexMcpDelivery class >> jsonType [
	"A type of my own in the role mcpDelivery, though the Codex kind writes no delivery: it has only me."

	^ 'codexConfig'
]

{ #category : 'launching' }
GtLCodexMcpDelivery >> argumentsFor: aMcpConfigurationFile [
	^ #()
]

{ #category : 'validating' }
GtLCodexMcpDelivery >> folderServerNamesOf: theServers [
	"Two work sessions on one agent folder write the one .codex/config.toml: a server name without its port would point both agents at the image of the last launch."

	^ (theServers reject: [ :each | each hasNamePerPort ])
		collect: [ :each | each name ]
		as: Array
]

{ #category : 'accessing' }
GtLCodexMcpDelivery >> formChoice [
	^ #codexConfig
]

{ #category : 'testing' }
GtLCodexMcpDelivery >> isDefault [
	^ true
]

{ #category : 'accessing' }
GtLCodexMcpDelivery >> label [
	"No formLabel on my class side: the form offers me for Codex only, never among Claude Code's deliveries."

	^ 'The agent folder''s .codex/config.toml'
]

{ #category : 'validating' }
GtLCodexMcpDelivery >> notes [
	^ {'Codex gets its MCP servers from the agent folder''s .codex/config.toml, which the workbench writes before each launch'}
]
