"
I am the workbench tools server: the MCP server of this image that serves the workbench tools to the workbench agent.

I hold a {{gtClass:GtLMcpServer}} with every workbench tool ({{gtMethod:GtLWorkbench>>#addWorkbenchToolsTo:}}), listening on the loopback interface only, since these tools control the work sessions. {{gtMethod:GtLWorkbenchToolsService>>#startOnPort:}}, the workbench's action Serve workbench tools, activates the workbench through its gate, starts the server, keeps the port in the settings and points the workbench agent's folder at it ({{gtMethod:GtLWorkbenchAgent>>#prepareFolderForMcpPort:}}). While the settings have a port, the next activation starts me again ({{gtMethod:GtLWorkbenchToolsService>>#restore}}); {{gtMethod:GtLWorkbenchToolsService>>#stop}} forgets the port, {{gtMethod:GtLWorkbenchToolsService>>#stopKeepingThePort}}, sent when the workbench is disabled, keeps it.

My Tools view lists what the workbench agent gets; my Agent folder view says where its folder is, what Serve kept of the user's files and which skills the folder holds.
"
Class {
	#name : 'GtLWorkbenchToolsService',
	#superclass : 'Object',
	#instVars : [
		'workbench',
		'server'
	],
	#category : 'Gt4Llm-Workbench-WorkbenchTools',
	#package : 'Gt4Llm-Workbench',
	#tag : 'WorkbenchTools'
}

{ #category : 'instance creation' }
GtLWorkbenchToolsService class >> workbench: aWorkbench [
	^ self new setWorkbench: aWorkbench
]

{ #category : 'gt-extensions' }
GtLWorkbenchToolsService >> gtAgentFolderFor: aView [
	<gtView>
	| aDirectory aFolder |
	aDirectory := workbench workbenchAgentFolder.
	(aDirectory isNil or: [ aDirectory exists not ]) ifTrue: [ ^ aView empty ].
	^ aView columnedList
		title: 'Agent folder';
		priority: 20;
		question: 'Where is the workbench agent''s folder, did Serve keep the user''s CLAUDE.md and edits, and which skills does it hold?';
		items: [ aFolder := GtLAgentFolder directory: aDirectory.
			{'Folder' -> aDirectory fullName.
				'Instructions' -> (workbench workbenchAgent instructionsNoteOf: aFolder).
				'Skills' -> (workbench workbenchAgent skillsNoteOf: aFolder)} ];
		column: 'Fact'
			text: [ :each | each key ]
			width: 120;
		column: 'Value' text: [ :each | each value ]
]

{ #category : 'gt-extensions' }
GtLWorkbenchToolsService >> gtToolsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Tools';
		priority: 10;
		question: 'Which tools does the workbench image''s agent get from this MCP server, and what does each do?';
		items: [ server tools asArray ];
		column: 'Tool'
			text: [ :each | each name ]
			width: 200;
		column: 'Description' text: [ :each | each description ]
]

{ #category : 'testing' }
GtLWorkbenchToolsService >> isRunning [
	^ server isRunning
]

{ #category : 'accessing' }
GtLWorkbenchToolsService >> port [
	^ server port
]

{ #category : 'printing' }
GtLWorkbenchToolsService >> printOn: aStream [
	aStream nextPutAll: 'Workbench tools MCP server '.
	self isRunning
		ifTrue: [ aStream nextPutAll: self url ]
		ifFalse: [ aStream nextPutAll: '(stopped)' ]
]

{ #category : 'accessing' }
GtLWorkbenchToolsService >> proposedPort [
	^ workbench settings workbenchToolsPortOrDefault
]

{ #category : 'actions' }
GtLWorkbenchToolsService >> restore [
	"At activation: the service runs again on the port of the settings, unless it runs already."

	| aPort |
	aPort := workbench settings workbenchToolsPort ifNil: [ ^ self ].
	server isRunning ifTrue: [ ^ self ].
	server port: aPort.
	server start.
	workbench workbenchAgent prepareFolderForMcpPort: aPort
]

{ #category : 'accessing' }
GtLWorkbenchToolsService >> server [
	^ server
]

{ #category : 'initialization' }
GtLWorkbenchToolsService >> setWorkbench: aWorkbench [
	"The server listens on the loopback interface only, as the agent images' MCP servers do (GtLGuardedHttpServer class>>#loopbackAddress): it controls the work sessions."

	workbench := aWorkbench.
	server := GtLMcpServer new
			bindingAddress: GtLGuardedHttpServer loopbackAddress;
			yourself.
	workbench addWorkbenchToolsTo: server
]

{ #category : 'actions' }
GtLWorkbenchToolsService >> startOnPort: aPort [
	"Serves the workbench tools on aPort and points the workbench agent folder at it. The service is an entry point: it activates its workbench through the gate (lease, trash sweep, scan, monitor), which refuses the image's own workbench while it is not enabled, and records its port in the settings, so the next activation restores it. Again on a running server: stopped first."

	| aGate |
	aGate := GtLWorkbenchActivation entryGateOf: workbench.
	aGate activatedWorkbench
		ifNil: [ ^ self error: aGate notActivatedReason , '; no workbench tools are served' ].
	server stop.
	server port: aPort.
	server start.
	workbench settings workbenchToolsPort: aPort.
	workbench saveSettings.
	^ workbench workbenchAgent prepareFolderForMcpPort: aPort
]

{ #category : 'actions' }
GtLWorkbenchToolsService >> stop [
	"Stopped by the user: not restored at the next activation."

	server stop.
	workbench settings workbenchToolsPort: nil.
	workbench saveSettings
]

{ #category : 'actions' }
GtLWorkbenchToolsService >> stopKeepingThePort [
	"The workbench is disabled: the next activation restores me on the port of the settings."

	server stop
]

{ #category : 'accessing' }
GtLWorkbenchToolsService >> url [
	^ GtLHost loopbackUrlOfPort: self port
]
