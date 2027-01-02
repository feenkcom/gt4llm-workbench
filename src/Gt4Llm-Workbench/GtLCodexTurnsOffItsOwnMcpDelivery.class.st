"
I am the default MCP delivery of Codex: only the run's servers reach the agent, and every enabled server of Codex's own configuration is turned off for the run.

The run's servers come as with {{gtClass:GtLCodexMcpDelivery}}. The servers to turn off are those the plan read before the launch ({{gtClass:GtLAgentOwnMcpServers}}): in a terminal in the same -c mcp_servers={…} argument as the run's servers ({{gtMethod:GtLCodexAgentKind>>#mcpServersArgumentFor:in:}}), through ACP the variable CODEX_CONFIG, which the adapter reads ({{gtMethod:GtLCodexAgentKind>>#launchVariablesFor:in:}}).
"
Class {
	#name : 'GtLCodexTurnsOffItsOwnMcpDelivery',
	#superclass : 'GtLCodexMcpDelivery',
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'accessing' }
GtLCodexTurnsOffItsOwnMcpDelivery class >> formLabel [
	<gtLWorkbenchFormChoice: 35>
	^ 'Only the run''s servers (the Codex configuration''s own are turned off)'
]

{ #category : 'persistence' }
GtLCodexTurnsOffItsOwnMcpDelivery class >> jsonType [
	^ 'codexRunOnly'
]

{ #category : 'accessing' }
GtLCodexTurnsOffItsOwnMcpDelivery >> formChoice [
	^ #codexRunOnly
]

{ #category : 'testing' }
GtLCodexTurnsOffItsOwnMcpDelivery >> isDefault [
	^ true
]

{ #category : 'testing' }
GtLCodexTurnsOffItsOwnMcpDelivery >> isStrict [
	^ true
]

{ #category : 'testing' }
GtLCodexTurnsOffItsOwnMcpDelivery >> turnsOffItsOwnServers [
	^ true
]
