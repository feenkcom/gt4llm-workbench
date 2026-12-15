"
I am a client-shaped agent kind for examples that is not Claude Code and can still run the manager's own agent: my command line names the MCP configuration and the prompt file, so an example can see which agent kind the manager agent's wrapper execs. A client adds another agent the same way, as a subclass of GtLAgentKind with a jsonType, and lets it run the manager agent with canRunTheManagerAgent and freshCommandLineWithMcpConfiguration:prompt:shell:.
"
Class {
	#name : 'GtLExampleManagerAgentKind',
	#superclass : 'GtLScriptAgentKind',
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
}

{ #category : 'persistence' }
GtLExampleManagerAgentKind class >> jsonType [
	^ 'example.managerAgent'
]

{ #category : 'testing' }
GtLExampleManagerAgentKind >> canRunTheManagerAgent [
	^ true
]

{ #category : 'launching' }
GtLExampleManagerAgentKind >> freshCommandLineWithMcpConfiguration: aFile prompt: aPromptFileOrNil shell: aShell [
	^ (aShell quoted: self executable) , ' --servers '
		, (aShell quoted: aFile fullName)
		, (aPromptFileOrNil
				ifNil: [ '' ]
				ifNotNil: [ ' --prompt-file ' , (aShell quoted: aPromptFileOrNil fullName) ])
]

{ #category : 'accessing' }
GtLExampleManagerAgentKind >> label [
	^ 'Example manager agent'
]
