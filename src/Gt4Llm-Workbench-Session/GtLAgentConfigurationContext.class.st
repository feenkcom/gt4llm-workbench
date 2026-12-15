"
I am what a writer of the agent configuration may know in the session image: the work session's descriptor and folder, its agent folder, the ports its services bound in this VM session (also after a bind fallback), their MCP server names and URLs, the hook registry of the workbench, the title and appearance. Writers ask me and never read session.json themselves.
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
		'platform'
	],
	#category : 'Gt4Llm-Workbench-Session-Agent',
	#package : 'Gt4Llm-Workbench-Session',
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
GtLAgentConfigurationContext class >> run: aStartupRun [
	"The ports are those the run bound so far: a writer step runs after the services it names."

	^ (self
		descriptor: aStartupRun descriptor
		sessionDirectory: aStartupRun sessionDirectory
		boundPorts: aStartupRun status boundPorts copy
		vmSessionId: aStartupRun vmSessionId)
		platform: aStartupRun platform;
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
	"The configuration parts a writer renders: as the manager gave them (an instructions page read again at the last Start or Refresh), else the spec's."

	^ configurationParts
		ifNil: [ descriptor resolvedConfigurationParts ifNil: [ self spec configurationParts ] ]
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
	"Where the workbench's hooks write their records for the manager, as the manager wrote it into the descriptor; nil when it named none."

	^ descriptor hookRegistry
		ifNotNil: [ :aPath | sessionDirectory fileSystem referenceTo: aPath ]
]

{ #category : 'mcp' }
GtLAgentConfigurationContext >> mcpServerNameOf: aServiceName [
	"The name the agent sees, with the bound port: the one the manager gives a run of the service too."

	^ (self serviceNamed: aServiceName)
		serverNameFor: (self boundPortOf: aServiceName)
]

{ #category : 'mcp' }
GtLAgentConfigurationContext >> mcpServiceNames [
	"The MCP service of the image that a launch gives the agents unless it chooses another one (GtLWorkSessionSpec>>agentMcpServiceName, the manager's rule too)."

	^ self spec agentMcpServiceName ifNil: [ #() ] ifNotNil: [ :aName | {aName} ]
]

{ #category : 'mcp' }
GtLAgentConfigurationContext >> mcpUrlOf: aServiceName [
	^ (self serviceNamed: aServiceName) urlFor: (self boundPortOf: aServiceName)
]

{ #category : 'accessing' }
GtLAgentConfigurationContext >> platform [
	"The platform the configuration is written on: the manager's, or the session image's (GtLStartupRun>>platform)."

	^ platform ifNil: [ platform := GtLPlatform current ]
]

{ #category : 'accessing' }
GtLAgentConfigurationContext >> platform: aPlatform [
	platform := aPlatform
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
