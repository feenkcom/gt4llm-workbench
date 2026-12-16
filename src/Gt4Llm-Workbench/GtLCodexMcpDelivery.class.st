"
I am the one way the MCP servers of a run reach Codex. In a terminal they are the tables mcp_servers.<name> of the agent folder's .codex/config.toml, one per server (mcpServersTableFor:in:), which the Codex kind writes before each launch, and I say what that file cannot carry (problemsOfMcpServers:in:). Through ACP the servers go in the request, as for Claude Code. The Codex kind offers me alone (my agentKindClass), so Claude Code's form never lists me.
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
	^ 'The agent folder''s .codex/config.toml'
]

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

{ #category : 'validating' }
GtLCodexMcpDelivery >> headersHelperRemedy [
	"Codex reads no headers helper in any run mode: only Claude Code in Terminal carries one."

	^ 'Claude Code in Terminal'
]

{ #category : 'testing' }
GtLCodexMcpDelivery >> isDefault [
	^ true
]

{ #category : 'launching' }
GtLCodexMcpDelivery >> mcpServersTableFor: aRun in: aWorkSession [
	"One table mcp_servers.<name> per server of the run, by the name the agent sees. A run that acts without asking approves the tools of these servers too: Codex asks for MCP tools even with approvals never, and then refuses them (checked live)."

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
GtLCodexMcpDelivery >> problemsOfMcpServers: theServers in: aLaunchMode [
	"In a terminal, what .codex/config.toml cannot carry."

	aLaunchMode drivesTheAgentThroughAcp
		ifTrue: [ ^ super problemsOfMcpServers: theServers in: aLaunchMode ].
	^ (theServers collect: [ :each | each codexRefusalReason ])
		reject: [ :each | each isNil ]
]
