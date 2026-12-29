"
I am the workbench MCP tools server: the MCP server of this image that serves the workbench MCP tools to the workbench agent.

I hold a {{gtClass:GtLMcpServer}} with every workbench MCP tool ({{gtMethod:GtLWorkbench>>#addWorkbenchMcpToolsTo:}}), listening on the loopback interface only, since these tools control the work sessions. {{gtMethod:GtLWorkbenchMcpToolsService>>#startOnPort:}}, the workbench's action Serve workbench MCP tools, activates the workbench through its gate, keeps the port in the settings and starts the server on it. A port its setting refuses (from 1 to 65535), a port another process holds and a settings.json that cannot be written are refused before a running server stops; a server that does not listen on the new port is refused too, and the former port serves again. Each refusal says whether the tools are still served; only a server that listens points the workbench agent's folder at its port ({{gtMethod:GtLWorkbenchAgent>>#prepareFolderForMcpPort:}}). While the settings have a port, the next activation starts me again ({{gtMethod:GtLWorkbenchMcpToolsService>>#restore}}); {{gtMethod:GtLWorkbenchMcpToolsService>>#stop}} forgets the port, {{gtMethod:GtLWorkbenchMcpToolsService>>#stopKeepingThePort}}, sent when the workbench is disabled, keeps it.

My Tools view lists what the workbench agent gets; my Agent folder view says where its folder is, what Serve kept of the user's files and which skills the folder holds.
"
Class {
	#name : 'GtLWorkbenchMcpToolsService',
	#superclass : 'Object',
	#instVars : [
		'workbench',
		'server'
	],
	#category : 'Gt4Llm-Workbench-McpTools',
	#package : 'Gt4Llm-Workbench',
	#tag : 'McpTools'
}

{ #category : 'instance creation' }
GtLWorkbenchMcpToolsService class >> workbench: aWorkbench [
	^ self new setWorkbench: aWorkbench
]

{ #category : 'gt-extensions' }
GtLWorkbenchMcpToolsService >> gtAgentFolderFor: aView [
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
GtLWorkbenchMcpToolsService >> gtToolsFor: aView [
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

{ #category : 'private' }
GtLWorkbenchMcpToolsService >> isHeldByAnother: aPort [
	"Whether a process other than my running server holds aPort: the server binds it in a process of its own, where a port in use is no error its starter sees."

	(server isRunning and: [ server port = aPort ]) ifTrue: [ ^ false ].
	^ workbench system portProbe isHeld: aPort
]

{ #category : 'testing' }
GtLWorkbenchMcpToolsService >> isRunning [
	^ server isRunning
]

{ #category : 'accessing' }
GtLWorkbenchMcpToolsService >> port [
	^ server port
]

{ #category : 'printing' }
GtLWorkbenchMcpToolsService >> printOn: aStream [
	aStream nextPutAll: 'Workbench MCP tools MCP server '.
	self isRunning
		ifTrue: [ aStream nextPutAll: self url ]
		ifFalse: [ aStream nextPutAll: '(stopped)' ]
]

{ #category : 'accessing' }
GtLWorkbenchMcpToolsService >> proposedPort [
	^ workbench settings workbenchMcpToolsPortOrDefault
]

{ #category : 'private' }
GtLWorkbenchMcpToolsService >> refusalBecause: aReason [
	"Why Serve did nothing, and what still serves: a refused Serve leaves a running server as it was."

	^ aReason
		, (server isRunning
				ifTrue: [ '; the workbench MCP tools keep serving on port ' , server port printString ]
				ifFalse: [ '; no workbench MCP tools are served' ])
]

{ #category : 'private' }
GtLWorkbenchMcpToolsService >> restartOn: aFormerPortOrNil after: wasRunning [
	"A start that did not listen gives the settings their port back, and the server that ran before runs on it again. A restart that fails too leaves no server running, which the refusal says (refusalBecause:)."

	workbench
		writeSettings: {#workbenchMcpToolsPort -> aFormerPortOrNil} asDictionary.
	(wasRunning and: [ aFormerPortOrNil notNil ]) ifFalse: [ ^ self ].
	server port: aFormerPortOrNil.
	[ server start ] on: Error do: [ :anError | anError return: nil ]
]

{ #category : 'actions' }
GtLWorkbenchMcpToolsService >> restore [
	"At activation: the service runs again on the port of the settings, unless it runs already."

	| aPort |
	aPort := workbench settings workbenchMcpToolsPort ifNil: [ ^ self ].
	server isRunning ifTrue: [ ^ self ].
	server port: aPort.
	server start.
	workbench workbenchAgent prepareFolderForMcpPort: aPort
]

{ #category : 'accessing' }
GtLWorkbenchMcpToolsService >> server [
	^ server
]

{ #category : 'initialization' }
GtLWorkbenchMcpToolsService >> setWorkbench: aWorkbench [
	"The server listens on the loopback interface only, as the agent images' MCP servers do (GtLGuardedHttpServer class>>#loopbackAddress): it controls the work sessions."

	workbench := aWorkbench.
	server := GtLMcpServer new
			bindingAddress: GtLGuardedHttpServer loopbackAddress;
			yourself.
	workbench addWorkbenchMcpToolsTo: server
]

{ #category : 'actions' }
GtLWorkbenchMcpToolsService >> startOnPort: aPort [
	"Serves the workbench MCP tools on aPort and points the workbench agent folder at it. The service is an entry point: it activates its workbench through the gate (lease, trash sweep, scan, monitor), which refuses the image's own workbench while it is not enabled, and records its port in the settings, so the next activation restores it. Every refusal comes before a running server stops: the gate's, a port its setting refuses, a port another process holds and a settings.json that cannot be written (refusalBecause:). Again on a running server: stopped first. The server binds its port in a process of its own, so a start that does not end with the server listening is a refusal too: the settings get the port they had back, and a server that ran before runs again on it (restartOn:after:)."

	| aGate aFormerPort wasRunning aFailure |
	aGate := GtLWorkbenchActivation entryGateOf: workbench.
	aGate activatedWorkbench
		ifNil: [ ^ self error: (self refusalBecause: aGate notActivatedReason) ].
	(workbench problemOfSettings: {#workbenchMcpToolsPort -> aPort} asDictionary)
		ifNotNil: [ :aReason | ^ self error: (self refusalBecause: aReason) ].
	(self isHeldByAnother: aPort)
		ifTrue: [ ^ self
				error: (self
						refusalBecause: 'port ' , aPort printString , ' is in use by another process') ].
	aFormerPort := workbench settings workbenchMcpToolsPort.
	(workbench writeSettings: {#workbenchMcpToolsPort -> aPort} asDictionary)
		ifNotNil: [ :aReason | ^ self error: (self refusalBecause: aReason) ].
	wasRunning := server isRunning.
	server stop.
	server port: aPort.
	aFailure := [ server start.
		nil ] on: Error do: [ :anError | anError return: ': ' , anError description ].
	server isRunning
		ifFalse: [ self restartOn: aFormerPort after: wasRunning.
			^ self
				error: (self
						refusalBecause: 'the workbench MCP tools could not listen on port ' , aPort printString
								, (aFailure ifNil: [ '' ])) ].
	^ workbench workbenchAgent prepareFolderForMcpPort: aPort
]

{ #category : 'actions' }
GtLWorkbenchMcpToolsService >> stop [
	"Stopped by the user: not restored at the next activation. Answers why the port stays in settings.json (the file cannot be written), or nil."

	server stop.
	^ workbench writeSettings: {#workbenchMcpToolsPort -> nil} asDictionary
]

{ #category : 'actions' }
GtLWorkbenchMcpToolsService >> stopKeepingThePort [
	"The workbench is disabled: the next activation restores me on the port of the settings."

	server stop
]

{ #category : 'accessing' }
GtLWorkbenchMcpToolsService >> url [
	^ GtLHost loopbackUrlOfPort: self port
]
