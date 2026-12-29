"
I am one service an agent image starts for its work session, such as its MCP server or its control channel.

I have a name (mcp, control, ...), a kind (mcp, control or other), the requested port (nil until the workbench image allocates one) and options; for an MCP server the option serverName is the name the agent's MCP configuration gives it ({{gtMethod:GtLServiceSpec>>#serverNameFor:}}). {{gtMethod:GtLServiceSpec class>>#mcp}} and {{gtMethod:GtLServiceSpec class>>#control}} make the two usual ones.

I only describe the service: it runs when a startup step names it ({{gtClass:GtLStartMcpServerAction}}, {{gtClass:GtLStartPharoLinkAction}}), which binds my port or a free port of my kind's range ({{gtClass:GtLPortPlan}}). A process the workbench image starts beside the image, such as a client's daemon, is a lifecycle hook, not a service.
"
Class {
	#name : 'GtLServiceSpec',
	#superclass : 'GtLTypedRecord',
	#instVars : [
		'name',
		'kind',
		'port',
		'options'
	],
	#category : 'Gt4Llm-Workbench-AgentImage-Model',
	#package : 'Gt4Llm-Workbench-AgentImage',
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
	^ GtLHost loopbackUrlOfPort: aPort
]

{ #category : 'converting' }
GtLServiceSpec >> writeSpecParametersTo: aDictionary [
	aDictionary
		at: 'name' put: name;
		at: 'kind' put: kind;
		at: 'port' put: port;
		at: 'options' put: self options
]
