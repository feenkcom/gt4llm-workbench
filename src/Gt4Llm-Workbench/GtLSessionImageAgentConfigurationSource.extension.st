Extension { #name : 'GtLSessionImageAgentConfigurationSource' }

{ #category : '*Gt4Llm-Workbench' }
GtLSessionImageAgentConfigurationSource >> addRefreshStepsTo: anOperation of: anAgentFolderRefresh [
	"The session image writes the workbench's configuration: the manager writes none of it."

	
]

{ #category : '*Gt4Llm-Workbench' }
GtLSessionImageAgentConfigurationSource >> addStartStepsTo: anOperation for: aWorkSession [
	(anOperation
		addStep: 'Read the configuration parts again'
		do: [ :aStep | 
			aWorkSession writeResolvedConfigurationParts.
			aStep message: 'session.json holds the configuration parts as they are now' ])
		intent: 'reads the instructions page again and writes the configuration parts into session.json, which the session image reads when it writes the agent folder'
]

{ #category : '*Gt4Llm-Workbench' }
GtLSessionImageAgentConfigurationSource >> applyTo: aSpec [
	"A step of the workbench's built-in writer, after the steps that start the services."

	aSpec writesBuiltInConfigurationInTheImage
		ifFalse: [ aSpec startupSteps
				add: (GtLWriteAgentConfigurationStep writer: GtLWorkbenchAgentConfigurationWriter new) ]
]

{ #category : '*Gt4Llm-Workbench' }
GtLSessionImageAgentConfigurationSource >> configurationRecordIn: anAgentFolder of: aWorkSession [
	^ anAgentFolder
		imageRecordFor: aWorkSession name
		writer: GtLWorkbenchAgentConfigurationWriter jsonType
]

{ #category : '*Gt4Llm-Workbench' }
GtLSessionImageAgentConfigurationSource >> folderMcpServiceNameOf: aWorkSession [
	^ aWorkSession spec agentMcpServiceName
]

{ #category : '*Gt4Llm-Workbench' }
GtLSessionImageAgentConfigurationSource >> prepare: anAgentFolder for: aWorkSession isNew: aBoolean [
	anAgentFolder saveManifest.
	^ (aBoolean ifTrue: [ 'created' ] ifFalse: [ 'kept the existing folder' ])
		, ': the session image writes the configuration at every start'
]

{ #category : '*Gt4Llm-Workbench' }
GtLSessionImageAgentConfigurationSource >> writeResolvedConfigurationPartsOf: aWorkSession [
	aWorkSession writeResolvedConfigurationPartsIntoTheDescriptor
]
