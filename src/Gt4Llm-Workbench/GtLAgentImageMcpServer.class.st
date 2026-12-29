"
I am the MCP server of the agent image itself, through which the agent uses the GT tools of the image.

There is one of me per MCP service of the spec ({{gtClass:GtLWorkSessionSpec}}, {{gtMethod:GtLMcpServerConfiguration class>>#imageServersOf:}}). I am made from the service and never stored, so a service added at runtime is a server too. My name and URL come from the service and its port: until Create allocates the port, a server whose name template contains `<port>` shows as the service's name ({{gtMethod:GtLAgentImageMcpServer>>#name}}). A run gets the service its launch chose, and a service the spec disables reaches no agent.
"
Class {
	#name : 'GtLAgentImageMcpServer',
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
GtLAgentImageMcpServer class >> claudeEntryAt: aUrl [
	"The entry of Claude Code's MCP configuration for a server of the agent image at aUrl."

	^ OrderedDictionary new
		at: 'type' put: 'http';
		at: 'url' put: aUrl;
		yourself
]

{ #category : 'persistence' }
GtLAgentImageMcpServer class >> jsonType [
	^ 'agentImage'
]

{ #category : 'instance creation' }
GtLAgentImageMcpServer class >> service: aServiceSpec [
	^ self new setService: aServiceSpec
]

{ #category : 'entries' }
GtLAgentImageMcpServer >> acpEntryIn: aWorkSession [
	^ OrderedDictionary new
		at: 'type' put: 'http';
		at: 'name' put: (self serverNameIn: aWorkSession);
		at: 'url' put: (self urlIn: aWorkSession);
		at: 'headers' put: #();
		yourself
]

{ #category : 'entries' }
GtLAgentImageMcpServer >> claudeEntryIn: aWorkSession [
	^ self class claudeEntryAt: (self urlIn: aWorkSession)
]

{ #category : 'entries' }
GtLAgentImageMcpServer >> codexEntryIn: aWorkSession [
	"Without the url before Create allocates the port: TOML has no null."

	| anEntry |
	anEntry := OrderedDictionary new.
	(self urlIn: aWorkSession) ifNotNil: [ :aUrl | anEntry at: 'url' put: aUrl ].
	^ anEntry
]

{ #category : 'accessing' }
GtLAgentImageMcpServer >> hasNamePerPort [
	^ (service options at: 'serverName' ifAbsent: [ 'gtoolkit' ])
		includesSubstring: '<port>'
]

{ #category : 'testing' }
GtLAgentImageMcpServer >> isEnabledIn: aSpec [
	^ (aSpec disabledMcpServices includes: serviceName) not
]

{ #category : 'testing' }
GtLAgentImageMcpServer >> isServedByTheAgentImage [
	^ true
]

{ #category : 'accessing' }
GtLAgentImageMcpServer >> key [
	^ serviceName
]

{ #category : 'accessing' }
GtLAgentImageMcpServer >> kindLabel [
	^ 'image'
]

{ #category : 'accessing' }
GtLAgentImageMcpServer >> name [
	"The name the agent sees; before Create allocates the port, a name with the port in it is the service's name."

	^ service port
		ifNil: [ ((service options at: 'serverName' ifAbsent: [ 'gtoolkit' ])
				includesSubstring: '<port>')
				ifTrue: [ serviceName ]
				ifFalse: [ service serverNameFor: nil ] ]
		ifNotNil: [ :aPort | service serverNameFor: aPort ]
]

{ #category : 'accessing' }
GtLAgentImageMcpServer >> serverNameIn: aWorkSession [
	^ (self serviceIn: aWorkSession)
		ifNil: [ self name ]
		ifNotNil: [ :aService | aService spec serverNameFor: aService port ]
]

{ #category : 'accessing' }
GtLAgentImageMcpServer >> service [
	^ service
]

{ #category : 'accessing' }
GtLAgentImageMcpServer >> serviceIn: aWorkSession [
	^ aWorkSession ifNotNil: [ aWorkSession mcpServiceNamed: serviceName ]
]

{ #category : 'accessing' }
GtLAgentImageMcpServer >> serviceName [
	^ serviceName
]

{ #category : 'initialization' }
GtLAgentImageMcpServer >> setService: aServiceSpec [
	service := aServiceSpec.
	serviceName := aServiceSpec name
]

{ #category : 'accessing' }
GtLAgentImageMcpServer >> urlIn: aWorkSession [
	^ (self serviceIn: aWorkSession)
		ifNil: [ service port ifNotNil: [ :aPort | service urlFor: aPort ] ]
		ifNotNil: [ :aService | aService url ]
]

{ #category : 'accessing' }
GtLAgentImageMcpServer >> whereText [
	^ service port
		ifNil: [ 'agent image, port allocated at Create' ]
		ifNotNil: [ :aPort | 'agent image, port ' , aPort printString ]
]
