"
I am a client-shaped worker export for examples: the Claude Code sub-agents I write name the tools they may use and a model, as a client's would.

A client does the same with a subclass of {{gtClass:GtLClaudeSubAgentWorkerExport}} that overrides {{gtMethod:GtLExampleWorkerSubAgentExport>>#frontmatterFieldsFor:}}, and instructionsFor: for the sub-agent's text. Used by {{gtMethod:GtLWorkbenchWorkerExportExamples>>#clientSubAgentExportNamesToolsAndModel}}.
"
Class {
	#name : 'GtLExampleWorkerSubAgentExport',
	#superclass : 'GtLClaudeSubAgentWorkerExport',
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'writing' }
GtLExampleWorkerSubAgentExport >> frontmatterFieldsFor: aWorkSession [
	"A client's sub-agents name the tools they may use and their model."

	^ (super frontmatterFieldsFor: aWorkSession)
		at: 'tools' put: 'Read, Grep, Glob, ' , (self toolPermissionOf: aWorkSession);
		at: 'model' put: 'sonnet';
		yourself
]
