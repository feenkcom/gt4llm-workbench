"
I leave the model, the reasoning effort and the provider to the config.toml of my Codex home: the workbench passes no model flag and writes no model key. The approvals and the sandbox are still the request's.
"
Class {
	#name : 'GtLCodexHomeConfigSetup',
	#superclass : 'GtLCodexSetup',
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'form' }
GtLCodexHomeConfigSetup class >> formLabel [
	<gtLWorkbenchFormChoice: 30>
	^ 'Model from the Codex home'
]

{ #category : 'persistence' }
GtLCodexHomeConfigSetup class >> jsonType [
	^ 'codexHome'
]

{ #category : 'persistence' }
GtLCodexHomeConfigSetup class >> jsonTypeAliases [
	"The type was agentFolder in earlier versions, though it never read the agent folder."

	^ #('agentFolder')
]

{ #category : 'accessing' }
GtLCodexHomeConfigSetup >> formChoice [
	^ #codexHome
]

{ #category : 'validating' }
GtLCodexHomeConfigSetup >> notesIn: aWorkbench folder: anAgentFolderOrNil [
	^ {'the workbench passes no model and no reasoning effort: the config.toml of the Codex home '
			, (self codexHomeIn: aWorkbench agentHome) fullName
			, ' decides them, and the provider'}
]

{ #category : 'testing' }
GtLCodexHomeConfigSetup >> passesModelSettings [
	^ false
]

{ #category : 'accessing' }
GtLCodexHomeConfigSetup >> shortLabel [
	^ 'Model from the Codex home'
]
