"
I write agent-<port>.json per ready worker into my directory: its work session id, and per service its name, port and MCP server name. I am the orchestrator's default export.
"
Class {
	#name : 'GtLWorkerJsonExport',
	#superclass : 'GtLWorkerExport',
	#instVars : [
		'directory'
	],
	#category : 'Gt4Llm-Workbench-Manager',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Manager'
}

{ #category : 'instance creation' }
GtLWorkerJsonExport class >> directory: aDirectory [
	^ self new setDirectory: aDirectory
]

{ #category : 'accessing' }
GtLWorkerJsonExport class >> jsonFormat [
	"The file per ready worker that the controlling agent reads; no code of the workbench reads it."

	<gtLJsonFormat: #record>
	^ GtLFileFormat
		named: 'agent-<port>.json'
		version: 1
		migrations: #()
]

{ #category : 'accessing' }
GtLWorkerJsonExport >> directory [
	^ directory
]

{ #category : 'exporting' }
GtLWorkerJsonExport >> exportOf: aWorkSession [
	^ OrderedDictionary new
		at: 'formatVersion' put: self class jsonFormat version;
		at: 'workSessionId' put: aWorkSession id;
		at: 'services'
			put: (aWorkSession services
					collect: [ :each | 
						OrderedDictionary new
							at: 'name' put: each name;
							at: 'port' put: each port;
							at: 'serverName' put: (each spec serverNameFor: each port);
							yourself ]) asArray;
		yourself
]

{ #category : 'printing' }
GtLWorkerJsonExport >> printOn: aStream [
	aStream
		nextPutAll: 'agent-<port>.json files in ';
		nextPutAll: (directory ifNil: [ '?' ] ifNotNil: [ :aDirectory | aDirectory fullName ])
]

{ #category : 'initialization' }
GtLWorkerJsonExport >> setDirectory: aDirectory [
	directory := aDirectory
]

{ #category : 'exporting' }
GtLWorkerJsonExport >> writeWorkers: theWorkSessions [
	directory ensureCreateDirectory.
	^ theWorkSessions
		collect: [ :each | 
			(GtLAtomicFile
				on: directory / ('agent-' , each mcpService port printString , '.json'))
				writeJson: (self exportOf: each);
				file ]
]
