"
I am a client-shaped agent kind for examples that is not Claude Code and can still run the workbench agent.

A client lets another agent run the workbench agent the same way: a subclass of {{gtClass:GtLAgentKind}} (here {{gtClass:GtLScriptAgentKind}}) with a jsonType (the name of its type in session.json) that answers true to {{gtMethod:GtLExampleWorkbenchAgentKind>>#canRunTheWorkbenchAgent}} and gives its command line in {{gtMethod:GtLExampleWorkbenchAgentKind>>#freshCommandLineWithMcpConfiguration:prompt:shell:}}. My command line names the MCP configuration and the prompt file, so an example sees which agent kind the workbench agent's wrapper runs. Used by {{gtMethod:GtLWorkbenchLifecycleExamples>>#workbenchAgentWrapperUsesTheAgentKindsCommandLine}} and {{gtMethod:GtLWorkbenchHostExamples>>#workbenchAgentOnAnotherHostUsesItsShell}}.
"
Class {
	#name : 'GtLExampleWorkbenchAgentKind',
	#superclass : 'GtLScriptAgentKind',
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'persistence' }
GtLExampleWorkbenchAgentKind class >> jsonType [
	^ 'example.workbenchAgent'
]

{ #category : 'testing' }
GtLExampleWorkbenchAgentKind >> canRunTheWorkbenchAgent [
	^ true
]

{ #category : 'launching' }
GtLExampleWorkbenchAgentKind >> freshCommandLineWithMcpConfiguration: aFile prompt: aPromptFileOrNil shell: aShell [
	^ (aShell quoted: self executable) , ' --servers '
		, (aShell quoted: aFile fullName)
		, (aPromptFileOrNil
				ifNil: [ '' ]
				ifNotNil: [ ' --prompt-file ' , (aShell quoted: aPromptFileOrNil fullName) ])
]

{ #category : 'accessing' }
GtLExampleWorkbenchAgentKind >> label [
	^ 'Example workbench agent'
]
