"
I am the sign-in type Model from the Codex home: the config.toml of my Codex home decides the model, the reasoning effort and the provider.

The workbench passes no model and no effort and writes no effort key into the agent folder ({{gtMethod:GtLCodexHomeConfigSetup>>#passesModelSettings}}), and a note says so. The approvals and the sandbox are still the request's, passed at every launch. I offer no login. My name in the form, in the setting codexSignInTypes and as a record type is codexHome.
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
