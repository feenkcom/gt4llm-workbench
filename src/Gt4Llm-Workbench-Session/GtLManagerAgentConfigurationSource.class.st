"
I am the default source of an agent folder's configuration: the manager writes the agent folder at Create, with the manager's code (GtLAgentFolder>>prepareFor:), and again at Refresh configuration: hooks, the setup's settings keys and the configuration parts.
"
Class {
	#name : 'GtLManagerAgentConfigurationSource',
	#superclass : 'GtLAgentConfigurationSource',
	#category : 'Gt4Llm-Workbench-Session-Model',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'Model'
}

{ #category : 'form' }
GtLManagerAgentConfigurationSource class >> formLabel [
	<gtLWorkbenchFormChoice: 10>
	^ 'The manager, at Create'
]

{ #category : 'accessing' }
GtLManagerAgentConfigurationSource >> formChoice [
	^ #manager
]

{ #category : 'testing' }
GtLManagerAgentConfigurationSource >> isDefault [
	^ true
]

{ #category : 'accessing' }
GtLManagerAgentConfigurationSource >> summaryText [
	^ 'the manager, at Create'
]

{ #category : 'testing' }
GtLManagerAgentConfigurationSource >> writesInTheSessionImage [
	^ false
]
