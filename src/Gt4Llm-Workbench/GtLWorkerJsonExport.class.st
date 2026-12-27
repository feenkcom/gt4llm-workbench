"
I am the default worker export: I write one file `agent-<port>.json` per ready worker into my directory.

Each file has the worker's work session id and, for each of its services, the name, port and MCP server name ({{gtMethod:GtLWorkerJsonExport>>#exportOf:}}), in the format {{gtMethod:GtLWorkerJsonExport class>>#jsonFormat}}. Only the controlling agent reads these files; no code of the workbench does. The orchestrator makes me when it is given no export, on the folder workers of the workbench's exports ({{gtMethod:GtLWorkerOrchestrator>>#export}}).
"
Class {
	#name : 'GtLWorkerJsonExport',
	#superclass : 'GtLWorkerExport',
	#instVars : [
		'directory'
	],
	#category : 'Gt4Llm-Workbench-WorkbenchTools',
	#package : 'Gt4Llm-Workbench',
	#tag : 'WorkbenchTools'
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
