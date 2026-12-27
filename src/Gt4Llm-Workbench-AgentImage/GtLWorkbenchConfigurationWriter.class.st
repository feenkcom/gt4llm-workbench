"
I am the built-in writer of the agent configuration, which writes in the agent image what the workbench image rendered.

My contributions ({{gtMethod:GtLWorkbenchConfigurationWriter>>#contributionsIn:}}) are the records of agent-configuration.json ({{gtClass:GtLRenderedAgentConfiguration}}), with the name, URL and port of the image's own MCP servers filled in. I know no hook or settings shape myself, so the agent image writes the workbench's configuration with the agent-image package alone; without the rendered file I fail and say so.

Every spec with an agent has one {{gtClass:GtLWriteAgentConfigurationAction}} with me, run at every start, and Refresh configuration runs it again in a running image. My failure does not stop the image: the work session shows it as a problem while the image's status says so.
"
Class {
	#name : 'GtLWorkbenchConfigurationWriter',
	#superclass : 'GtLImageAgentConfigurationWriter',
	#category : 'Gt4Llm-Workbench-AgentImage-Agent',
	#package : 'Gt4Llm-Workbench-AgentImage',
	#tag : 'Agent'
}

{ #category : 'persistence' }
GtLWorkbenchConfigurationWriter class >> jsonType [
	^ 'workbench'
]

{ #category : 'writing' }
GtLWorkbenchConfigurationWriter >> contributionsIn: aContext [
	"What the workbench image rendered into agent-configuration.json at the last Start or Refresh configuration, with this image's MCP servers at the ports it bound."

	^ ((GtLRenderedAgentConfiguration readFromDirectory: aContext sessionDirectory)
		ifNil: [ ^ self
				error: 'there is no ' , GtLRenderedAgentConfiguration fileName
						, ' in the session folder: the workbench image renders it at every start' ])
		contributionsIn: aContext
]

{ #category : 'accessing' }
GtLWorkbenchConfigurationWriter >> label [
	^ 'the built-in configuration'
]

{ #category : 'testing' }
GtLWorkbenchConfigurationWriter >> writesBuiltInConfiguration [
	^ true
]
