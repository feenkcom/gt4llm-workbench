"
I am what a writer of the agent configuration may know of its work session.

I give a writer ({{gtClass:GtLImageAgentConfigurationWriter}}) the work session's descriptor and session folder, its agent folder ({{gtMethod:GtLAgentConfigurationContext>>#agentFolder}}), the port each service bound in this VM session, also after a bind fallback ({{gtMethod:GtLAgentConfigurationContext>>#boundPortOf:}}), the MCP server names and URLs at those ports ({{gtMethod:GtLAgentConfigurationContext>>#mcpServerNameOf:}}, {{gtMethod:GtLAgentConfigurationContext>>#mcpUrlOf:}}), the folder the workbench's hooks write their records into, the configuration parts, the title and the appearance. Writers ask me and never read session.json themselves.

At a start the agent image makes me from its run ({{gtMethod:GtLAgentConfigurationContext class>>#run:}}) with the ports bound so far, since a writer step runs after the services it names; a service that no step of the run started gives the port its spec names. The workbench image makes me too, without bound ports, when it renders the configuration.
"
Class {
	#name : 'GtLAgentConfigurationContext',
	#superclass : 'Object',
	#instVars : [
		'descriptor',
		'sessionDirectory',
		'boundPorts',
		'vmSessionId',
		'agentFolder',
		'configurationParts',
		'host'
	],
	#category : 'Gt4Llm-Workbench-AgentImage-Agent',
	#package : 'Gt4Llm-Workbench-AgentImage',
	#tag : 'Agent'
}

{ #category : 'instance creation' }
GtLAgentConfigurationContext class >> descriptor: aDescriptor sessionDirectory: aDirectory boundPorts: aDictionary vmSessionId: anId [
	^ self new
		setDescriptor: aDescriptor
		sessionDirectory: aDirectory
		boundPorts: aDictionary
		vmSessionId: anId
]

{ #category : 'instance creation' }
GtLAgentConfigurationContext class >> run: anAgentImageStartup [
	"The ports are those the run bound so far: a writer step runs after the services it names."

	^ (self
		descriptor: anAgentImageStartup descriptor
		sessionDirectory: anAgentImageStartup sessionDirectory
		boundPorts: anAgentImageStartup status boundPorts copy
		vmSessionId: anAgentImageStartup vmSessionId)
		host: anAgentImageStartup host;
		yourself
]

{ #category : 'accessing' }
GtLAgentConfigurationContext >> agentFolder [
	"The work session's agent folder, on the file system of its session folder."

	^ agentFolder
		ifNil: [ agentFolder := GtLAgentFolder
					directory: (sessionDirectory fileSystem
							referenceTo: (self spec agentFolder
									ifNil: [ ^ self error: 'the work session has no agent folder to write' ])) ]
]

{ #category : 'accessing' }
GtLAgentConfigurationContext >> agentFolder: anAgentFolder [
	agentFolder := anAgentFolder
]

{ #category : 'accessing' }
GtLAgentConfigurationContext >> appearance [
	^ descriptor appearance
]

{ #category : 'ports' }
GtLAgentConfigurationContext >> boundPortOf: aServiceName [
	"The port the service bound in this VM session, else the one its spec names (a service no step of this run started)."

	^ boundPorts
		at: aServiceName
		ifAbsent: [ (self serviceNamed: aServiceName) port ]
]

{ #category : 'accessing' }
GtLAgentConfigurationContext >> configurationParts [
	"The configuration parts the workbench image renders: as it read them again (an instructions page read again at every Start and Refresh, GtLAgentConfigurationRenderer), else the spec's."

	^ configurationParts ifNil: [ self spec configurationParts ]
]

{ #category : 'accessing' }
GtLAgentConfigurationContext >> configurationParts: theParts [
	configurationParts := theParts
]

{ #category : 'accessing' }
GtLAgentConfigurationContext >> descriptor [
	^ descriptor
]

{ #category : 'views' }
GtLAgentConfigurationContext >> gtServicesFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Services';
		priority: 10;
		question: 'Which port, MCP server name and URL does each service of the image give a writer, and which MCP service do the agents get?';
		items: [ self spec services asArray ];
		column: 'Service'
			text: [ :each | each name ]
			width: 100;
		column: 'Kind'
			text: [ :each | each kind ]
			width: 70;
		column: 'Port'
			text: [ :each | (self boundPortOf: each name) printString ]
			width: 60;
		column: 'MCP server'
			text: [ :each | each kind = #mcp ifTrue: [ self mcpServerNameOf: each name ] ifFalse: [ '' ] ]
			width: 140;
		column: 'URL'
			text: [ :each | each kind = #mcp ifTrue: [ self mcpUrlOf: each name ] ifFalse: [ '' ] ];
		column: 'For the agents'
			text: [ :each | (self mcpServiceNames includes: each name) ifTrue: [ 'yes' ] ifFalse: [ '' ] ]
			width: 90
]

{ #category : 'hooks' }
GtLAgentConfigurationContext >> hookRegistryDirectory [
	"Where the workbench's hooks write their records for the workbench image, as the workbench image wrote it into the descriptor; nil when it named none."

	^ descriptor hookRegistry
		ifNotNil: [ :aPath | sessionDirectory fileSystem referenceTo: aPath ]
]

{ #category : 'accessing' }
GtLAgentConfigurationContext >> host [
	"The host the configuration is written on: the workbench image's, or the agent image's (GtLAgentImageStartup>>host)."

	^ host ifNil: [ host := GtLHost current ]
]

{ #category : 'accessing' }
GtLAgentConfigurationContext >> host: aHost [
	host := aHost
]

{ #category : 'mcp' }
GtLAgentConfigurationContext >> mcpServerNameOf: aServiceName [
	"The name the agent sees, with the bound port: the one the workbench image gives a run of the service too."

	^ (self serviceNamed: aServiceName)
		serverNameFor: (self boundPortOf: aServiceName)
]

{ #category : 'mcp' }
GtLAgentConfigurationContext >> mcpServiceNames [
	"The MCP service of the image that a launch gives the agents unless it chooses another one (GtLWorkSessionSpec>>agentMcpServiceName, the workbench image's rule too)."

	^ self spec agentMcpServiceName ifNil: [ #() ] ifNotNil: [ :aName | {aName} ]
]

{ #category : 'mcp' }
GtLAgentConfigurationContext >> mcpUrlOf: aServiceName [
	^ (self serviceNamed: aServiceName) urlFor: (self boundPortOf: aServiceName)
]

{ #category : 'printing' }
GtLAgentConfigurationContext >> printOn: aStream [
	aStream
		nextPutAll: 'Agent configuration context of ';
		nextPutAll: descriptor name asString
]

{ #category : 'accessing' }
GtLAgentConfigurationContext >> scratchDirectory [
	"A folder of the session for a writer that renders a whole folder first (GtLRenderedFolderConfigurationWriter)."

	^ sessionDirectory / 'tmp' / 'agent-configuration'
]

{ #category : 'accessing' }
GtLAgentConfigurationContext >> serviceNamed: aName [
	^ (self spec serviceNamed: aName)
		ifNil: [ self error: 'the work session has no service named ' , aName ]
]

{ #category : 'accessing' }
GtLAgentConfigurationContext >> sessionDirectory [
	^ sessionDirectory
]

{ #category : 'initialization' }
GtLAgentConfigurationContext >> setDescriptor: aDescriptor sessionDirectory: aDirectory boundPorts: aDictionary vmSessionId: anId [
	descriptor := aDescriptor.
	sessionDirectory := aDirectory.
	boundPorts := aDictionary.
	vmSessionId := anId
]

{ #category : 'accessing' }
GtLAgentConfigurationContext >> spec [
	^ descriptor spec
]

{ #category : 'accessing' }
GtLAgentConfigurationContext >> title [
	^ descriptor title
]

{ #category : 'accessing' }
GtLAgentConfigurationContext >> vmSessionId [
	^ vmSessionId
]

{ #category : 'accessing' }
GtLAgentConfigurationContext >> workSessionName [
	^ descriptor name
]
