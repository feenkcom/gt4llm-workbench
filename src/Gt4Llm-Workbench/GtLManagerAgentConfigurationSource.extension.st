Extension { #name : 'GtLManagerAgentConfigurationSource' }

{ #category : '*Gt4Llm-Workbench' }
GtLManagerAgentConfigurationSource >> addRefreshStepsTo: anOperation of: anAgentFolderRefresh [
	anAgentFolderRefresh addManagerStepsTo: anOperation
]

{ #category : '*Gt4Llm-Workbench' }
GtLManagerAgentConfigurationSource >> addStartStepsTo: anOperation for: aWorkSession [
	
]

{ #category : '*Gt4Llm-Workbench' }
GtLManagerAgentConfigurationSource >> applyTo: aSpec [
	aSpec startupSteps
		removeAll: (aSpec startupSteps select: [ :each | each writesBuiltInConfiguration ])
]

{ #category : '*Gt4Llm-Workbench' }
GtLManagerAgentConfigurationSource >> configurationRecordIn: anAgentFolder of: aWorkSession [
	^ anAgentFolder configuration
]

{ #category : '*Gt4Llm-Workbench' }
GtLManagerAgentConfigurationSource >> folderMcpServiceNameOf: aWorkSession [
	^ nil
]

{ #category : '*Gt4Llm-Workbench' }
GtLManagerAgentConfigurationSource >> prepare: anAgentFolder for: aWorkSession isNew: aBoolean [
	"A plan of the configuration's record, the one code path the manager shares with the session image."

	| aPlan theWritten |
	aPlan := aWorkSession
			managerConfigurationPlanIn: anAgentFolder
			parts: aWorkSession spec configurationParts.
	aPlan applyAs: nil vmSession: nil.
	theWritten := (aPlan changedRows
			collect: [ :each | (each path substrings: '/') last ]) asOrderedCollection
			removeDuplicates.
	^ (aBoolean ifTrue: [ 'created' ] ifFalse: [ 'merged into existing folder' ])
		, ': ' , (', ' join: theWritten)
]

{ #category : '*Gt4Llm-Workbench' }
GtLManagerAgentConfigurationSource >> writeResolvedConfigurationPartsOf: aWorkSession [
	
]
