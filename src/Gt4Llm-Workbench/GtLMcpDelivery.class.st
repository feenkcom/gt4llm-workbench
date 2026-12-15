"
I am how the MCP servers of a run reach Claude Code: the run's own file with --mcp-config, with or without --strict-mcp-config, or the agent folder's .mcp.json, which the workbench writes before each launch. I give the command-line arguments, say whether the ACP request carries the servers, and prepare the folder for a launch. The Claude agent kind holds me (mcpDelivery) and delivers strictly (GtLStrictRunMcpDelivery) unless another is chosen.
"
Class {
	#name : 'GtLMcpDelivery',
	#superclass : 'GtLWorkbenchStrategy',
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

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
