Extension { #name : 'GtLAgentConfigurationSource' }

{ #category : '*Gt4Llm-Workbench' }
GtLAgentConfigurationSource >> addRefreshStepsTo: anOperation of: anAgentFolderRefresh [
	"The steps of Refresh configuration that the manager runs itself."

	^ self subclassResponsibility
]

{ #category : '*Gt4Llm-Workbench' }
GtLAgentConfigurationSource >> addStartStepsTo: anOperation for: aWorkSession [
	"The steps of a start that bring what the writer reads up to date, before the startup script."

	^ self subclassResponsibility
]

{ #category : '*Gt4Llm-Workbench' }
GtLAgentConfigurationSource >> applyTo: aSpec [
	"Gives aSpec the startup steps of this choice: the steps are what says who writes."

	^ self subclassResponsibility
]

{ #category : '*Gt4Llm-Workbench' }
GtLAgentConfigurationSource >> configurationRecordIn: anAgentFolder of: aWorkSession [
	"The record of the agent folder that holds what the work session's configuration writes there."

	^ self subclassResponsibility
]

{ #category : '*Gt4Llm-Workbench' }
GtLAgentConfigurationSource >> folderMcpServiceNameOf: aWorkSession [
	"The MCP service the writer puts into the agent folder's .mcp.json for every launch, or nil when a launch's own service goes there."

	^ self subclassResponsibility
]

{ #category : '*Gt4Llm-Workbench' }
GtLAgentConfigurationSource >> prepare: anAgentFolder for: aWorkSession isNew: aBoolean [
	"What Create writes into the agent folder, which it has just created when aBoolean; answers what it did, for the step's message."

	^ self subclassResponsibility
]

{ #category : '*Gt4Llm-Workbench' }
GtLAgentConfigurationSource >> writeResolvedConfigurationPartsOf: aWorkSession [
	"Hands the writer the configuration parts as they are now, when it reads them from the descriptor."

	^ self subclassResponsibility
]
