"
I am the source of an agent folder's configuration that lets the session image write it: the image writes the workbench's own configuration into the agent folder at every start, with the image's code, through a GtLWriteAgentConfigurationStep with the workbench's built-in writer, and the manager then writes none of it. The image needs the workbench code for that (GtLWorkSessionSpec>>agentConfigurationProblems).
"
Class {
	#name : 'GtLSessionImageAgentConfigurationSource',
	#superclass : 'GtLAgentConfigurationSource',
	#category : 'Gt4Llm-Workbench-Session-Model',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'Model'
}

{ #category : 'form' }
GtLSessionImageAgentConfigurationSource class >> formLabel [
	<gtLWorkbenchFormChoice: 20>
	^ 'The session image, at every start'
]

{ #category : 'accessing' }
GtLSessionImageAgentConfigurationSource >> formChoice [
	^ #sessionImage
]

{ #category : 'accessing' }
GtLSessionImageAgentConfigurationSource >> summaryText [
	^ 'the session image, at every start'
]

{ #category : 'testing' }
GtLSessionImageAgentConfigurationSource >> writesInTheSessionImage [
	^ true
]
