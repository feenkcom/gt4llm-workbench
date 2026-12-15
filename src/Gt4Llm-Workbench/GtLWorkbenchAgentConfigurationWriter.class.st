"
I am the workbench's own configuration of an agent folder as one writer, so that the manager and the session image write that folder through the same code. The manager applies me at Create and Refresh configuration (configurationContributionsIn:); the session image applies me at every start when a GtLWriteAgentConfigurationStep with me is among its startup steps (contributionsIn:), adding the image's MCP servers with their bound ports where the folder's .mcp.json delivers them. The agent kind gives the hooks and the settings keys, and the configuration parts, as the manager resolved them last, are rendered into a scratch folder. I live in the manager package, which the session image then loads.
"
Class {
	#name : 'GtLWorkbenchAgentConfigurationWriter',
	#superclass : 'GtLRenderedFolderConfigurationWriter',
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'persistence' }
GtLWorkbenchAgentConfigurationWriter class >> jsonType [
	^ 'workbench'
]

{ #category : 'writing' }
GtLWorkbenchAgentConfigurationWriter >> configurationContributionsIn: aContext [
	"The workbench's own configuration, the one code path of both writers of the agent folder: the manager applies it at Create and Refresh, the session image at every start. The agent kind gives the hooks and the settings keys of the setup and the parts; the parts' files are rendered into a scratch folder."

	^ (aContext spec agentKind configurationContributionsIn: aContext)
		, (super contributionsIn: aContext)
]

{ #category : 'writing' }
GtLWorkbenchAgentConfigurationWriter >> contributionsIn: aContext [
	"In the session image: what the manager writes (configurationContributionsIn:), then the image's own MCP servers with their bound ports when the folder's .mcp.json delivers them."

	^ (self configurationContributionsIn: aContext)
		, (aContext spec agentKind imageMcpEntriesIn: aContext)
]

{ #category : 'accessing' }
GtLWorkbenchAgentConfigurationWriter >> label [
	^ 'the built-in configuration'
]

{ #category : 'writing' }
GtLWorkbenchAgentConfigurationWriter >> renderInto: aDirectory context: aContext [
	"The configuration parts write their files as into an agent folder, as the manager resolved them last, the instructions first; their settings keys are the agent kind's contributions."

	| aFolder |
	aFolder := GtLAgentFolder directory: aDirectory.
	(GtLAgentConfigurationPart inWritingOrder: aContext configurationParts asArray)
		do: [ :each | each writeTo: aFolder for: aContext spec agentKind ]
]

{ #category : 'testing' }
GtLWorkbenchAgentConfigurationWriter >> writesBuiltInConfiguration [
	^ true
]
