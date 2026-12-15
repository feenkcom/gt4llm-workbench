"
I am one service of a work session: its spec (name, kind, requested port) and the port the image reported as bound.
"
Class {
	#name : 'GtLWorkSessionService',
	#superclass : 'Object',
	#instVars : [
		'spec',
		'boundPort'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'instance creation' }
GtLWorkSessionService class >> spec: aServiceSpec [
	^ self new setSpec: aServiceSpec
]

{ #category : 'accessing' }
GtLWorkSessionService >> boundPort [
	^ boundPort
]

{ #category : 'accessing' }
GtLWorkSessionService >> boundPort: anInteger [
	boundPort := anInteger
]

{ #category : 'accessing' }
GtLWorkSessionService >> name [
	^ spec name
]

{ #category : 'accessing' }
GtLWorkSessionService >> playgroundIn: aWorkSession [
	"Every service opens the same playground: evaluation goes through the control channel, whichever service row the user clicked."

	^ GtLImagePlayground workSession: aWorkSession
]

{ #category : 'accessing' }
GtLWorkSessionService >> port [
	^ boundPort ifNil: [ spec port ]
]

{ #category : 'printing' }
GtLWorkSessionService >> printOn: aStream [
	aStream
		nextPutAll: self name;
		nextPutAll: ' :';
		print: self port
]

{ #category : 'initialization' }
GtLWorkSessionService >> setSpec: aServiceSpec [
	spec := aServiceSpec
]

{ #category : 'accessing' }
GtLWorkSessionService >> spec [
	^ spec
]

{ #category : 'accessing' }
GtLWorkSessionService >> url [
	^ spec urlFor: self port
]
