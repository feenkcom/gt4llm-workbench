"
I am the step of the provisioning (Create, Retry) that creates the agent folder of a work session with an agent, or keeps the one that is there.

{{gtMethod:GtLAgentFolder>>#prepareFor:}} creates the folder when it is missing and records in its manifest that this work session's spec configures it, unless the folder is configured by another already (a folder several work sessions share). I write no configuration: the agent image writes it into the folder from what {{gtClass:GtLRenderAgentConfigurationAction}} rendered, at every start for a folder of the work session's own, and for a shared or existing folder only what a new render holds (its first start, Refresh configuration).

{{gtMethod:GtLStartImagePlanner>>#addInstallationStepsTo:from:}} adds me after the image source's provisioning steps; a plain Start does not. What one run needs in the folder, such as its MCP files, is written later by {{gtClass:GtLPrepareLaunchAction}}.
"
Class {
	#name : 'GtLPrepareAgentFolderAction',
	#superclass : 'GtLWorkSessionAction',
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'declaring' }
GtLPrepareAgentFolderAction class >> jsonType [
	^ 'agent.prepareFolder'
]

{ #category : 'accessing' }
GtLPrepareAgentFolderAction >> intent [
	^ 'creates the agent folder, or reuses it, and records which work session configures it; the agent image writes the configuration at every start'
]

{ #category : 'accessing' }
GtLPrepareAgentFolderAction >> label [
	^ 'Prepare agent folder'
]

{ #category : 'running' }
GtLPrepareAgentFolderAction >> performIn: aContext [
	^ (self workSessionIn: aContext) prepareAgentFolder: aContext
]
