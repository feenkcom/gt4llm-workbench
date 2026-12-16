"
I am a startup step of a session image: I start the PharoLink server of the service named serviceName, the control channel the manager uses.
"
Class {
	#name : 'GtLStartPharoLinkStep',
	#superclass : 'GtLStartupStep',
	#instVars : [
		'serviceName'
	],
	#category : 'Gt4Llm-Workbench-Session-Image',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'Image'
}

{ #category : 'persistence' }
GtLStartPharoLinkStep class >> jsonType [
	^ 'startPharoLink'
]

{ #category : 'instance creation' }
GtLStartPharoLinkStep class >> service: aName [
	^ self new serviceName: aName
]

{ #category : 'accessing' }
GtLStartPharoLinkStep >> label [
	^ 'Start PharoLink server (' , self serviceName , ')'
]

{ #category : 'converting' }
GtLStartPharoLinkStep >> readSpecParameters: aDictionary [
	serviceName := aDictionary at: 'service' ifAbsent: [ 'control' ]
]

{ #category : 'running' }
GtLStartPharoLinkStep >> runIn: aStartupRun [
	aStartupRun
		bindService: self serviceName
		with: [ :aPort | aStartupRun imageEnvironment startPharoLinkOn: aPort for: aStartupRun ]
]

{ #category : 'accessing' }
GtLStartPharoLinkStep >> serviceName [
	^ serviceName ifNil: [ 'control' ]
]

{ #category : 'accessing' }
GtLStartPharoLinkStep >> serviceName: aName [
	serviceName := aName
]

{ #category : 'testing' }
GtLStartPharoLinkStep >> startsService: aName [
	^ serviceName = aName
]

{ #category : 'converting' }
GtLStartPharoLinkStep >> writeSpecParametersTo: aDictionary [
	aDictionary at: 'service' put: self serviceName
]
