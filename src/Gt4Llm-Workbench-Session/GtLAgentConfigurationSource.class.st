"
I say who writes the workbench's own configuration into the agent folder of a work session, the manager at Create (the default) or the session image at every start, and I answer what follows from it: the steps of a start and of a refresh, what Create writes, which record holds it and the folder's MCP service. I am not persisted: the spec's startup steps say it (GtLWorkSessionSpec>>agentConfigurationSource), and a request's choice becomes those steps (applyTo:). The New session form offers my subclasses as its choices.
"
Class {
	#name : 'GtLAgentConfigurationSource',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Session-Model',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'Model'
}

{ #category : 'testing' }
GtLAgentConfigurationSource class >> isOfferedOnlyInExamples [
	^ false
]

{ #category : 'comparing' }
GtLAgentConfigurationSource >> = anObject [
	"One writer of the workbench's configuration is like another of its kind."

	^ self class = anObject class
]

{ #category : 'accessing' }
GtLAgentConfigurationSource >> formChoice [
	^ self subclassResponsibility
]

{ #category : 'comparing' }
GtLAgentConfigurationSource >> hash [
	^ self class hash
]

{ #category : 'testing' }
GtLAgentConfigurationSource >> isDefault [
	^ false
]

{ #category : 'accessing' }
GtLAgentConfigurationSource >> label [
	^ self class formLabel
]

{ #category : 'accessing' }
GtLAgentConfigurationSource >> summaryText [
	"How the summary of the New session form names me, mid-sentence."

	^ self subclassResponsibility
]

{ #category : 'testing' }
GtLAgentConfigurationSource >> writesInTheSessionImage [
	^ self subclassResponsibility
]
