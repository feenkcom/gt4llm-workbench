"
I am a client-shaped worker export for examples: my sub-agents name the tools they may use and a model, as a client's would. A client does the same in a subclass of GtLClaudeSubAgentWorkerExport that overrides frontmatterFieldsFor:, and instructionsFor: for the sub-agent's text.
"
Class {
	#name : 'GtLExampleWorkerSubAgentExport',
	#superclass : 'GtLClaudeSubAgentWorkerExport',
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
}

{ #category : 'writing' }
GtLExampleWorkerSubAgentExport >> frontmatterFieldsFor: aWorkSession [
	"A client's sub-agents name the tools they may use and their model."

	^ (super frontmatterFieldsFor: aWorkSession)
		at: 'tools' put: 'Read, Grep, Glob, ' , (self toolPermissionOf: aWorkSession);
		at: 'model' put: 'sonnet';
		yourself
]
