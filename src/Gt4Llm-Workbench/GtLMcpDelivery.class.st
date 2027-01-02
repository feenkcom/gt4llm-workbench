"
I am how the MCP servers of a run reach the agent.

The choice matters because a strict delivery keeps the user's own servers out of a work session, while some setups need them: the servers a subagent lists inline, or a folder whose .mcp.json is also used by Claude Code started by hand. A coding agent kind holds me ({{gtMethod:GtLCodingAgentKind>>#mcpDelivery}}) and offers the deliveries made for it ({{gtMethod:GtLMcpDelivery class>>#agentKindClass}}) in the MCP servers section of the New session form:
- for Claude Code, {{gtClass:GtLStrictRunMcpDelivery}}, the default, gives only the run's servers in a file of the run; {{gtClass:GtLRunMcpDelivery}} gives that file and lets the folder's and the user's servers load too; {{gtClass:GtLFolderMcpDelivery}} writes the run's servers into the agent folder's .mcp.json before each launch, where Claude Code started by hand finds them too;
- for Codex, {{gtClass:GtLCodexTurnsOffItsOwnMcpDelivery}}, the default, gives only the run's servers; {{gtClass:GtLCodexMcpDelivery}} keeps Codex's own servers too.

I give the words of Claude Code's command line ({{gtMethod:GtLMcpDelivery>>#argumentsFor:}}), say whether the ACP request carries the servers ({{gtMethod:GtLMcpDelivery>>#sendsServersThroughAcp}}) and which servers I cannot carry in a run mode ({{gtMethod:GtLMcpDelivery>>#problemsOfMcpServers:in:}}), and write into the agent folder before a launch ({{gtMethod:GtLMcpDelivery>>#prepareAgentFolderFor:in:}}).
"
Class {
	#name : 'GtLMcpDelivery',
	#superclass : 'GtLTypedRecord',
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

{ #category : 'rendering' }
GtLMcpDelivery >> imageContributionsIn: aWorkSession [
	"The records of the agent image's own MCP servers that the agent image writes into the agent folder (GtLRenderedAgentConfiguration class>>#imageMcpServerRecordOf:entry:enabling:from:): none when the run's servers do not come from the folder."

	^ #()
]

{ #category : 'validating' }
GtLMcpDelivery >> imageServerProblemIn: aWorkSession [
	"Why the agent folder lacks the MCP server of the agent image that the agent image writes there (imageContributionsIn:), or nil: none when the run's servers do not come from the folder."

	^ nil
]

{ #category : 'testing' }
GtLMcpDelivery >> isDefault [
	^ false
]

{ #category : 'testing' }
GtLMcpDelivery >> isStrict [
	"Whether only the run's servers reach the agent."

	^ false
]

{ #category : 'accessing' }
GtLMcpDelivery >> label [
	^ self class formLabel
]

{ #category : 'launching' }
GtLMcpDelivery >> loadsInlineSubAgentServers [
	"Whether Claude Code loads the servers a subagent's frontmatter lists inline."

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
GtLMcpDelivery >> problemsOfMcpServers: theServers in: aRunMode [
	"Why I cannot carry some of theServers to the agent in aRunMode: through ACP the request carries them when I send them so, and a server that needs more than an ACP server entry is refused; in a terminal what I write carries any."

	(aRunMode drivesTheAgentThroughAcp and: [ self sendsServersThroughAcp ])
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

{ #category : 'testing' }
GtLMcpDelivery >> turnsOffItsOwnServers [
	"Whether a Codex run turns off the servers of Codex's own configuration."

	^ false
]

{ #category : 'testing' }
GtLMcpDelivery >> writesIntoTheAgentFolder [
	"Whether I write the run's servers into the agent folder, so that the work sessions sharing it must agree on me (GtLAgentKind>>#folderRecord)."

	^ false
]
