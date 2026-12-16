"
I am the manager's own MCP server: a GtLMcpServer of this image that serves only the workbench's manager tools, on a port of the workbench. I configure the manager agent folder (instructions + .mcp.json) for my port, so the manager's agent controls the work sessions through me.
"
Class {
	#name : 'GtLManagerService',
	#superclass : 'Object',
	#instVars : [
		'workbench',
		'server'
	],
	#category : 'Gt4Llm-Workbench-Manager',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Manager'
}

{ #category : 'instance creation' }
GtLManagerService class >> workbench: aWorkbench [
	^ self new setWorkbench: aWorkbench
]

{ #category : 'gt-extensions' }
GtLManagerService >> gtAgentFolderFor: aView [
	<gtView>
	| aDirectory aFolder |
	aDirectory := workbench managerAgentFolder.
	(aDirectory isNil or: [ aDirectory exists not ]) ifTrue: [ ^ aView empty ].
	^ aView columnedList
		title: 'Agent folder';
		priority: 20;
		question: 'Where is the manager agent''s folder, did Serve keep the user''s CLAUDE.md and edits, and which skills does it hold?';
		items: [ aFolder := GtLAgentFolder directory: aDirectory.
			{'Folder' -> aDirectory fullName.
				'Instructions' -> (workbench managerAgent instructionsNoteOf: aFolder).
				'Skills' -> (workbench managerAgent skillsNoteOf: aFolder)} ];
		column: 'Fact'
			text: [ :each | each key ]
			width: 120;
		column: 'Value' text: [ :each | each value ]
]

{ #category : 'gt-extensions' }
GtLManagerService >> gtToolsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Tools';
		priority: 10;
		question: 'Which tools does the manager''s agent get from this MCP server, and what does each do?';
		items: [ server tools asArray ];
		column: 'Tool'
			text: [ :each | each name ]
			width: 200;
		column: 'Description' text: [ :each | each description ]
]

{ #category : 'testing' }
GtLManagerService >> isRunning [
	^ server isRunning
]

{ #category : 'accessing' }
GtLManagerService >> port [
	^ server port
]

{ #category : 'printing' }
GtLManagerService >> printOn: aStream [
	aStream nextPutAll: 'Manager MCP server '.
	self isRunning
		ifTrue: [ aStream nextPutAll: self url ]
		ifFalse: [ aStream nextPutAll: '(stopped)' ]
]

{ #category : 'accessing' }
GtLManagerService >> proposedPort [
	^ workbench settings managerToolsPort
]

{ #category : 'actions' }
GtLManagerService >> restore [
	"At activation: the service runs again on the port of the settings, unless it runs already."

	| aPort |
	aPort := workbench settings managerMcpPort ifNil: [ ^ self ].
	server isRunning ifTrue: [ ^ self ].
	server port: aPort.
	server start.
	workbench managerAgent prepareFolderForMcpPort: aPort
]

{ #category : 'accessing' }
GtLManagerService >> server [
	^ server
]

{ #category : 'accessing' }
GtLManagerService >> server: aMcpServer [
	"A seam for examples, which must not open a port."

	server := aMcpServer.
	workbench addManagerToolsTo: server
]

{ #category : 'initialization' }
GtLManagerService >> setWorkbench: aWorkbench [
	workbench := aWorkbench.
	server := GtLMcpServer new.
	workbench addManagerToolsTo: server
]

{ #category : 'actions' }
GtLManagerService >> startOnPort: aPort [
	"Serves the manager tools on aPort and points the manager agent folder at it. The service is an entry point: it activates its workbench through the gate (lease, trash sweep, scan, monitor), which refuses the image's own workbench while it is not enabled, and records its port in the settings, so the next activation restores it. Again on a running server: stopped first."

	| aGate |
	aGate := GtLWorkbenchActivation entryGateOf: workbench.
	aGate activatedWorkbench
		ifNil: [ ^ self error: aGate notActivatedReason , '; no manager tools are served' ].
	server stop.
	server port: aPort.
	server start.
	workbench settings managerMcpPort: aPort.
	workbench saveSettings.
	^ workbench managerAgent prepareFolderForMcpPort: aPort
]

{ #category : 'actions' }
GtLManagerService >> stop [
	"Stopped by the user: not restored at the next activation."

	server stop.
	workbench settings managerMcpPort: nil.
	workbench saveSettings
]

{ #category : 'actions' }
GtLManagerService >> stopKeepingThePort [
	"The workbench is disabled: the next activation restores me on the port of the settings."

	server stop
]

{ #category : 'accessing' }
GtLManagerService >> url [
	^ 'http://localhost:' , self port printString , '/'
]
