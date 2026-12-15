"
I describe one service of a work session: its name (mcp, control, ...), kind (mcp / control / other), the requested port (nil until allocated) and options (for MCP: the server name used in the agent's MCP configuration). The session image starts every service I describe; a service the manager starts (a client's daemon) is a manager hook, not a service. An older descriptor's starter key is ignored.
"
Class {
	#name : 'GtLServiceSpec',
	#superclass : 'GtLWorkbenchStrategy',
	#instVars : [
		'name',
		'kind',
		'port',
		'options'
	],
	#category : 'Gt4Llm-Workbench-Session-Model',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'Model'
}

{ #category : 'instance creation' }
GtLServiceSpec class >> control [
	^ self new
		name: 'control';
		kind: #control;
		yourself
]

{ #category : 'persistence' }
GtLServiceSpec class >> jsonRole [
	^ #service
]

{ #category : 'instance creation' }
GtLServiceSpec class >> mcp [
	^ self new
		name: 'mcp';
		kind: #mcp;
		yourself
]

{ #category : 'testing' }
GtLServiceSpec >> isControl [
	^ kind = #control
]

{ #category : 'testing' }
GtLServiceSpec >> isMcp [
	^ kind = #mcp
]

{ #category : 'accessing' }
GtLServiceSpec >> kind [
	^ kind
]

{ #category : 'accessing' }
GtLServiceSpec >> kind: aSymbol [
	kind := aSymbol asSymbol
]

{ #category : 'accessing' }
GtLServiceSpec >> label [
	^ name , ' (' , kind , ')'
		, (port ifNil: [ '' ] ifNotNil: [ ' :' , port printString ])
]

{ #category : 'accessing' }
GtLServiceSpec >> name [
	^ name
]

{ #category : 'accessing' }
GtLServiceSpec >> name: aString [
	name := aString
]

{ #category : 'accessing' }
GtLServiceSpec >> option: aKey put: aValue [
	self options at: aKey put: aValue
]

{ #category : 'accessing' }
GtLServiceSpec >> options [
	^ options ifNil: [ options := OrderedDictionary new ]
]

{ #category : 'accessing' }
GtLServiceSpec >> port [
	^ port
]

{ #category : 'accessing' }
GtLServiceSpec >> port: anInteger [
	port := anInteger
]

{ #category : 'converting' }
GtLServiceSpec >> readSpecParameters: aDictionary [
	name := aDictionary at: 'name' ifAbsent: [ 'service' ].
	kind := (aDictionary at: 'kind' ifAbsent: [ #other ]) asSymbol.
	port := aDictionary at: 'port' ifAbsent: [ nil ].
	options := (aDictionary at: 'options' ifAbsent: [ OrderedDictionary new ]) copy
]

{ #category : 'accessing' }
GtLServiceSpec >> serverNameFor: aPort [
	^ (self options at: 'serverName' ifAbsent: [ 'gtoolkit' ])
		copyReplaceAll: '<port>'
		with: aPort printString
]

{ #category : 'accessing' }
GtLServiceSpec >> urlFor: aPort [
	^ 'http://localhost:' , aPort printString , '/'
]

{ #category : 'converting' }
GtLServiceSpec >> writeSpecParametersTo: aDictionary [
	aDictionary
		at: 'name' put: name;
		at: 'kind' put: kind;
		at: 'port' put: port;
		at: 'options' put: self options
]
