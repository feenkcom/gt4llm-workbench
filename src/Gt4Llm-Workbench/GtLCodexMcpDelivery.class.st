"
I am the MCP delivery of Codex that keeps Codex's own servers: the agent gets the run's servers and those of its own configuration.

In a terminal the run's servers are the entries of one -c mcp_servers={…} inline table of the command line ({{gtMethod:GtLCodexMcpDelivery>>#mcpServersTableFor:in:}}), which Codex merges per server over its configuration files; a server that table cannot carry, as Codex expands no ${NAME}, is refused ({{gtMethod:GtLCodexMcpDelivery>>#problemsOfMcpServers:in:}}). Through ACP the servers go in the request.

Before each launch the plan reads Codex's own servers ({{gtClass:GtLAgentOwnMcpServers}}) and refuses the launch when one is named like a server of the run, which it would replace. My subclass {{gtClass:GtLCodexTurnsOffItsOwnMcpDelivery}}, the default, also turns Codex's own servers off. Only the Codex kind offers the two of us ({{gtMethod:GtLMcpDelivery class>>#agentKindClass}}).
"
Class {
	#name : 'GtLCodexMcpDelivery',
	#superclass : 'GtLMcpDelivery',
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'accessing' }
GtLCodexMcpDelivery class >> agentKindClass [
	^ GtLCodexAgentKind
]

{ #category : 'accessing' }
GtLCodexMcpDelivery class >> formLabel [
	<gtLWorkbenchFormChoice: 40>
	^ 'The run''s and the Codex configuration''s servers'
]

{ #category : 'persistence' }
GtLCodexMcpDelivery class >> jsonType [
	"The delivery that keeps Codex's own servers: the run's come in the -c mcp_servers table of the command line in a terminal, in the ACP request through ACP, and Codex adds its own."

	^ 'codexConfig'
]

{ #category : 'launching' }
GtLCodexMcpDelivery >> argumentsFor: aMcpConfigurationFile [
	^ #()
]

{ #category : 'accessing' }
GtLCodexMcpDelivery >> formChoice [
	^ #codexConfig
]

{ #category : 'validating' }
GtLCodexMcpDelivery >> headersHelperRemedy [
	"Codex reads no headers helper in any run mode: only Claude Code in Terminal carries one."

	^ 'Claude Code in Terminal'
]

{ #category : 'launching' }
GtLCodexMcpDelivery >> mcpServersTableFor: aRun in: aWorkSession [
	"One entry <name> of mcp_servers per server of the run, by the name the agent sees, for the -c override of a Terminal run (GtLCodexAgentKind>>#mcpServersArgumentFor:in:). A run that acts without asking approves the tools of these servers too: Codex asks for MCP tools even with approvals never, and then refuses them (checked live)."

	| aKind theServers |
	aKind := aWorkSession spec agentKind.
	theServers := OrderedDictionary new.
	(aKind mcpServersOf: aRun in: aWorkSession)
		do: [ :aServer | 
			| anEntry |
			anEntry := aServer codexEntryIn: aWorkSession.
			aKind actsWithoutAsking
				ifTrue: [ anEntry at: 'default_tools_approval_mode' put: 'approve' ].
			theServers at: (aServer serverNameIn: aWorkSession) put: anEntry ].
	^ theServers
]

{ #category : 'validating' }
GtLCodexMcpDelivery >> problemsOfMcpServers: theServers in: aRunMode [
	"In a terminal, what the -c mcp_servers override cannot carry."

	aRunMode drivesTheAgentThroughAcp
		ifTrue: [ ^ super problemsOfMcpServers: theServers in: aRunMode ].
	^ (theServers collect: [ :each | each codexRefusalReason ])
		reject: [ :each | each isNil ]
]
