"
I am the startup step that starts the agent image's MCP server for one MCP service of the work session.

I bind the service (mcp unless named otherwise) on its port with {{gtMethod:GtLAgentImageStartup>>#bindService:with:}}, which falls back to another free port of the range when it is taken, and put the port I bound in my output boundPorts. The server is a {{gtClass:GtLWorkSessionMcpServer}}. The workbench image also runs me alone in a running image, for a service it added ({{gtMethod:GtLAgentImageStartup>>#startAddedServiceNamed:causedBy:}}).
"
Class {
	#name : 'GtLStartMcpServerAction',
	#superclass : 'GtLStartupAction',
	#instVars : [
		'serviceName'
	],
	#category : 'Gt4Llm-Workbench-AgentImage-Image',
	#package : 'Gt4Llm-Workbench-AgentImage',
	#tag : 'Image'
}

{ #category : 'persistence' }
GtLStartMcpServerAction class >> jsonType [
	^ 'startMcpServer'
]

{ #category : 'instance creation' }
GtLStartMcpServerAction class >> service: aName [
	^ self new serviceName: aName
]

{ #category : 'accessing' }
GtLStartMcpServerAction >> label [
	^ 'Start MCP server (' , self serviceName , ')'
]

{ #category : 'running' }
GtLStartMcpServerAction >> performIn: aContext [
	super performIn: aContext.
	self noteBoundPortIn: aContext
]

{ #category : 'converting' }
GtLStartMcpServerAction >> readSpecParameters: aDictionary [
	serviceName := aDictionary at: 'service' ifAbsent: [ 'mcp' ]
]

{ #category : 'running' }
GtLStartMcpServerAction >> runIn: anAgentImageStartup [
	anAgentImageStartup
		bindService: self serviceName
		with: [ :aPort | anAgentImageStartup imageEnvironment startMcpServerOn: aPort for: anAgentImageStartup ]
]

{ #category : 'accessing' }
GtLStartMcpServerAction >> serviceName [
	^ serviceName ifNil: [ 'mcp' ]
]

{ #category : 'accessing' }
GtLStartMcpServerAction >> serviceName: aName [
	serviceName := aName
]

{ #category : 'testing' }
GtLStartMcpServerAction >> startsService: aName [
	^ self serviceName = aName
]

{ #category : 'converting' }
GtLStartMcpServerAction >> writeSpecParametersTo: aDictionary [
	aDictionary at: 'service' put: self serviceName
]
