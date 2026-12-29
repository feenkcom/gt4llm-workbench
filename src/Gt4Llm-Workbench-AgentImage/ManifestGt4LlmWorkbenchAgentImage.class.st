"
What runs inside the agent image of a work session; it needs only {{gtPackage:Gt4Llm-Host}} and {{gtPackage:Gt4Llm-Operations}}, not the workbench.

At each start the image runs the startup steps of its {{gtClass:GtLWorkSessionSpec}} ({{gtClass:GtLAgentImageStartup}}): it starts its services, such as the MCP server ({{gtClass:GtLWorkSessionMcpServer}}), and configures the agent's folder ({{gtClass:GtLAgentFolder}}). It talks to the workbench image through the files of their contract ({{gtClass:GtLImageContract}}). The examples are in `Gt4Llm-Workbench-AgentImage-Examples`.
"
Class {
	#name : 'ManifestGt4LlmWorkbenchAgentImage',
	#superclass : 'PackageManifest',
	#category : 'Gt4Llm-Workbench-AgentImage-Manifest',
	#package : 'Gt4Llm-Workbench-AgentImage',
	#tag : 'Manifest'
}
