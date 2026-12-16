"
I am how the MCP servers of a run reach the agent: for Claude Code, the run's own file with --mcp-config, with or without --strict-mcp-config, or the agent folder's .mcp.json, which the workbench writes before each launch; for Codex, the mcp_servers tables of its .codex/config.toml (GtLCodexMcpDelivery). I give the command-line arguments, say whether the ACP request carries the servers and which servers I cannot carry in a run mode (problemsOfMcpServers:in:, the one place for both run modes), and prepare the folder for a launch. The agent kind holds me (mcpDelivery) and offers the deliveries made for it (agentKindClass); Claude Code delivers strictly (GtLStrictRunMcpDelivery) unless another is chosen.
"
Class {
	#name : 'GtLMcpDelivery',
	#superclass : 'GtLWorkbenchStrategy',
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'accessing' }
GtLMcpDelivery class >> agentKindClass [
	"The agent kind that offers me: Claude Code, unless a subclass says otherwise."

	^ GtLClaudeCodeAgentKind
]

{ #category : 'testing' }
GtLMcpDelivery class >> isAbstract [
	^ self == GtLMcpDelivery
]

{ #category : 'persistence' }
GtLMcpDelivery class >> jsonRole [
	^ #mcpDelivery
]

{ #category : 'launching' }
GtLMcpDelivery >> argumentsFor: aMcpConfigurationFile [
	"The words of Claude Code's command line that give it the run's servers."

	^ self subclassResponsibility
]

{ #category : 'launching' }
GtLMcpDelivery >> enablingEntriesFor: theServerNames [
	"The settings entries that let Claude in Terminal use servers of the folder's .mcp.json without asking: none when the run's servers do not come from there."

	^ #()
]

{ #category : 'validating' }
GtLMcpDelivery >> folderServerNamesOf: theServers [
	"The names of theServers that I write into the agent folder's .mcp.json and that are the same for every work session (no port in them)."

	^ #()
]

{ #category : 'accessing' }
GtLMcpDelivery >> formChoice [
	^ self subclassResponsibility
]

{ #category : 'validating' }
GtLMcpDelivery >> headersHelperRemedy [
	"What carries a server's headers helper, which the ACP request cannot: for Claude Code, the agent folder's .mcp.json, which the adapter reads, or Claude Code in Terminal."

	^ 'the agent folder''s .mcp.json or Claude Code in Terminal'
]

{ #category : 'launching' }
GtLMcpDelivery >> imageEntriesIn: aContext [
	"The entries the session image writes for its own MCP servers into the agent folder, with the ports it bound: none when the run's servers do not come from the folder."

	^ #()
]

{ #category : 'testing' }
GtLMcpDelivery >> isDefault [
	^ false
]

{ #category : 'accessing' }
GtLMcpDelivery >> label [
	^ self class formLabel
]

{ #category : 'launching' }
GtLMcpDelivery >> loadsInlineSubAgentServers [
	"Whether Claude Code loads the servers a sub-agent's frontmatter lists inline."

	^ true
]

{ #category : 'validating' }
GtLMcpDelivery >> notes [
	"What the New session form tells about me."

	^ #()
]

{ #category : 'launching' }
GtLMcpDelivery >> prepareAgentFolderFor: aRun in: aWorkSession [
	"Writes what the agent folder needs before the run starts. Answers what the Prepare launch step says, empty for nothing."

	^ ''
]

{ #category : 'validating' }
GtLMcpDelivery >> problemsOfMcpServers: theServers in: aLaunchMode [
	"Why I cannot carry some of theServers to the agent in aLaunchMode: through ACP the request carries them when I send them so, and a server that needs more than an ACP server entry is refused; in a terminal what I write carries any."

	(aLaunchMode drivesTheAgentThroughAcp and: [ self sendsServersThroughAcp ])
		ifFalse: [ ^ #() ].
	^ (theServers collect: [ :each | each acpRefusalReasonFor: self ])
		reject: [ :each | each isNil ]
]

{ #category : 'validating' }
GtLMcpDelivery >> refusalOfImageServices: theNames in: aWorkSession [
	"Why a run cannot get these MCP services of the image, or nil: the run's own file gives it any."

	^ nil
]

{ #category : 'launching' }
GtLMcpDelivery >> releaseAgentFolderOf: aWorkSession [
	"The work session is deleted while another one keeps its agent folder: what I wrote there for it goes. Answers what the step says, empty for nothing."

	^ ''
]

{ #category : 'validating' }
GtLMcpDelivery >> releaseIntent [
	"What Delete does with what I wrote, when another work session keeps the agent folder."

	^ ''
]

{ #category : 'launching' }
GtLMcpDelivery >> sendsServersThroughAcp [
	"Whether the ACP request carries the run's servers (session/new)."

	^ true
]
