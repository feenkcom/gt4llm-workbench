"
I am the startup step that starts the agent image's control channel, the PharoLink server through which the workbench image drives the image.

I bind the service (control unless named otherwise) like {{gtClass:GtLStartMcpServerAction}} does, with a fallback port when the requested one is taken, and put the port I bound in my output boundPorts. The server is a {{gtClass:GtLLoopbackPharoLinkServer}}, which listens on this machine only.
"
Class {
	#name : 'GtLStartPharoLinkAction',
	#superclass : 'GtLStartupAction',
	#instVars : [
		'serviceName'
	],
	#category : 'Gt4Llm-Workbench-AgentImage-Image',
	#package : 'Gt4Llm-Workbench-AgentImage',
	#tag : 'Image'
}

{ #category : 'persistence' }
GtLStartPharoLinkAction class >> jsonType [
	^ 'startPharoLink'
]

{ #category : 'instance creation' }
GtLStartPharoLinkAction class >> service: aName [
	^ self new serviceName: aName
]

{ #category : 'accessing' }
GtLStartPharoLinkAction >> label [
	^ 'Start PharoLink server (' , self serviceName , ')'
]

{ #category : 'running' }
GtLStartPharoLinkAction >> performIn: aContext [
	super performIn: aContext.
	self noteBoundPortIn: aContext
]

{ #category : 'converting' }
GtLStartPharoLinkAction >> readSpecParameters: aDictionary [
	serviceName := aDictionary at: 'service' ifAbsent: [ 'control' ]
]

{ #category : 'running' }
GtLStartPharoLinkAction >> runIn: anAgentImageStartup [
	anAgentImageStartup
		bindService: self serviceName
		with: [ :aPort | anAgentImageStartup imageEnvironment startPharoLinkOn: aPort for: anAgentImageStartup ]
]

{ #category : 'accessing' }
GtLStartPharoLinkAction >> serviceName [
	^ serviceName ifNil: [ 'control' ]
]

{ #category : 'accessing' }
GtLStartPharoLinkAction >> serviceName: aName [
	serviceName := aName
]

{ #category : 'testing' }
GtLStartPharoLinkAction >> startsService: aName [
	^ self serviceName = aName
]

{ #category : 'converting' }
GtLStartPharoLinkAction >> writeSpecParametersTo: aDictionary [
	aDictionary at: 'service' put: self serviceName
]
