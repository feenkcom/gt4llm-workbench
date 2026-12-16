"
I am a startup step of a session image: I start the MCP service named serviceName on the port of the work session's spec.
"
Class {
	#name : 'GtLStartMcpServerStep',
	#superclass : 'GtLStartupStep',
	#instVars : [
		'serviceName'
	],
	#category : 'Gt4Llm-Workbench-Session-Image',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'Image'
}

{ #category : 'persistence' }
GtLStartMcpServerStep class >> jsonType [
	^ 'startMcpServer'
]

{ #category : 'instance creation' }
GtLStartMcpServerStep class >> service: aName [
	^ self new serviceName: aName
]

{ #category : 'accessing' }
GtLStartMcpServerStep >> label [
	^ 'Start MCP server (' , self serviceName , ')'
]

{ #category : 'converting' }
GtLStartMcpServerStep >> readSpecParameters: aDictionary [
	serviceName := aDictionary at: 'service' ifAbsent: [ 'mcp' ]
]

{ #category : 'running' }
GtLStartMcpServerStep >> runIn: aStartupRun [
	aStartupRun
		bindService: self serviceName
		with: [ :aPort | aStartupRun imageEnvironment startMcpServerOn: aPort for: aStartupRun ]
]

{ #category : 'accessing' }
GtLStartMcpServerStep >> serviceName [
	^ serviceName ifNil: [ 'mcp' ]
]

{ #category : 'accessing' }
GtLStartMcpServerStep >> serviceName: aName [
	serviceName := aName
]

{ #category : 'testing' }
GtLStartMcpServerStep >> startsService: aName [
	^ serviceName = aName
]

{ #category : 'converting' }
GtLStartMcpServerStep >> writeSpecParametersTo: aDictionary [
	aDictionary at: 'service' put: self serviceName
]
