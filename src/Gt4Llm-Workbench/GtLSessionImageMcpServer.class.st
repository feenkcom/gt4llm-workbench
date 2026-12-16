"
I am an MCP server of the session image itself, one per MCP service of its spec; the image starts it at startup with every GT tool. I am never stored: the spec's services give me, so services added at runtime are servers too. A run gets the one its launch chose.
"
Class {
	#name : 'GtLSessionImageMcpServer',
	#superclass : 'GtLMcpServerConfiguration',
	#instVars : [
		'serviceName',
		'service'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'entries' }
GtLSessionImageMcpServer class >> claudeEntryAt: aUrl [
	"The entry of Claude Code's MCP configuration for a server of the session image at aUrl."

	^ OrderedDictionary new
		at: 'type' put: 'http';
		at: 'url' put: aUrl;
		yourself
]

{ #category : 'persistence' }
GtLSessionImageMcpServer class >> jsonType [
	^ 'sessionImage'
]

{ #category : 'instance creation' }
GtLSessionImageMcpServer class >> service: aServiceSpec [
	^ self new setService: aServiceSpec
]

{ #category : 'entries' }
GtLSessionImageMcpServer >> acpEntryIn: aWorkSession [
	^ OrderedDictionary new
		at: 'type' put: 'http';
		at: 'name' put: (self serverNameIn: aWorkSession);
		at: 'url' put: (self urlIn: aWorkSession);
		at: 'headers' put: #();
		yourself
]

{ #category : 'entries' }
GtLSessionImageMcpServer >> claudeEntryIn: aWorkSession [
	^ self class claudeEntryAt: (self urlIn: aWorkSession)
]

{ #category : 'entries' }
GtLSessionImageMcpServer >> codexEntryIn: aWorkSession [
	^ OrderedDictionary new
		at: 'url' put: (self urlIn: aWorkSession);
		yourself
]

{ #category : 'accessing' }
GtLSessionImageMcpServer >> hasNamePerPort [
	^ (service options at: 'serverName' ifAbsent: [ 'gtoolkit' ])
		includesSubstring: '<port>'
]

{ #category : 'testing' }
GtLSessionImageMcpServer >> isEnabledIn: aSpec [
	^ (aSpec disabledMcpServices includes: serviceName) not
]

{ #category : 'testing' }
GtLSessionImageMcpServer >> isServedByTheSessionImage [
	^ true
]

{ #category : 'accessing' }
GtLSessionImageMcpServer >> key [
	^ serviceName
]

{ #category : 'accessing' }
GtLSessionImageMcpServer >> kindLabel [
	^ 'image'
]

{ #category : 'accessing' }
GtLSessionImageMcpServer >> name [
	"The name the agent sees; before Create allocates the port, a name with the port in it is the service's name."

	^ service port
		ifNil: [ ((service options at: 'serverName' ifAbsent: [ 'gtoolkit' ])
				includesSubstring: '<port>')
				ifTrue: [ serviceName ]
				ifFalse: [ service serverNameFor: nil ] ]
		ifNotNil: [ :aPort | service serverNameFor: aPort ]
]

{ #category : 'accessing' }
GtLSessionImageMcpServer >> serverNameIn: aWorkSession [
	^ (self serviceIn: aWorkSession)
		ifNil: [ self name ]
		ifNotNil: [ :aService | aService spec serverNameFor: aService port ]
]

{ #category : 'accessing' }
GtLSessionImageMcpServer >> service [
	^ service
]

{ #category : 'accessing' }
GtLSessionImageMcpServer >> serviceIn: aWorkSession [
	^ aWorkSession ifNotNil: [ aWorkSession mcpServiceNamed: serviceName ]
]

{ #category : 'accessing' }
GtLSessionImageMcpServer >> serviceName [
	^ serviceName
]

{ #category : 'initialization' }
GtLSessionImageMcpServer >> setService: aServiceSpec [
	service := aServiceSpec.
	serviceName := aServiceSpec name
]

{ #category : 'accessing' }
GtLSessionImageMcpServer >> urlIn: aWorkSession [
	^ (self serviceIn: aWorkSession)
		ifNil: [ service port ifNotNil: [ :aPort | service urlFor: aPort ] ]
		ifNotNil: [ :aService | aService url ]
]

{ #category : 'accessing' }
GtLSessionImageMcpServer >> whereText [
	^ service port
		ifNil: [ 'session image, port allocated at Create' ]
		ifNotNil: [ :aPort | 'session image, port ' , aPort printString ]
]
