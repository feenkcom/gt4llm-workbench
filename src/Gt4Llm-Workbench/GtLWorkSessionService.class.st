"
I am one service the agent image of a work session serves, such as its MCP server or its control channel.

I hold the service spec of the work session's spec (name, kind, requested port) and the port the image reported it bound.

My port is the bound one once the image reported it, else the requested one; my url names that port on the loopback address (127.0.0.1).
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
