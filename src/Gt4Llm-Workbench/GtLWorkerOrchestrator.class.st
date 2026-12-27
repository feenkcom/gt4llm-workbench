"
I am a worker orchestrator: I launch a number of workers from one profile and tell a controlling agent about the ready ones.

A worker is usually an image without an agent, from a worker profile, that the controlling agent uses through the worker's MCP server.

A script makes me with {{gtMethod:GtLWorkerOrchestrator class>>#workbench:profile:count:}}, then:
- {{gtMethod:GtLWorkerOrchestrator>>#launch}} submits one Create per worker; each is checked against the workbench's capacity (maxRunningImages) when it is submitted, so the ones over it are refused, not queued.
- {{gtMethod:GtLWorkerOrchestrator>>#waitUntilReady}} waits, at most the image start timeout, until every Create ended. {{gtMethod:GtLWorkerOrchestrator>>#readyWorkers}} are the running ones, {{gtMethod:GtLWorkerOrchestrator>>#leftOutWorkers}} the refused or failed ones, each with why in its summary: no worker is dropped silently.
- {{gtMethod:GtLWorkerOrchestrator>>#writeExport}} tells the controlling agent about the ready workers through my export ({{gtClass:GtLWorkerExport}}): `agent-<port>.json` files by default, or the export given with export:. An export the controlling agent could not use refuses the launch, before any image starts, and the export.

My Workers view shows each worker's outcome and MCP port; my Export view shows the export with its problems and notes.
"
Class {
	#name : 'GtLWorkerOrchestrator',
	#superclass : 'Object',
	#instVars : [
		'workbench',
		'profile',
		'count',
		'operations',
		'export'
	],
	#category : 'Gt4Llm-Workbench-WorkbenchTools',
	#package : 'Gt4Llm-Workbench',
	#tag : 'WorkbenchTools'
}

{ #category : 'instance creation' }
GtLWorkerOrchestrator class >> workbench: aWorkbench profile: aProfile count: anInteger [
	^ self new
		setWorkbench: aWorkbench
		profile: aProfile
		count: anInteger
]

{ #category : 'accessing' }
GtLWorkerOrchestrator >> export [
	"How writeExport tells the controlling agent about the ready workers (GtLWorkerExport): agent-<port>.json files under the workbench's exports unless another is given."

	^ export
		ifNil: [ export := GtLWorkerJsonExport
					directory: workbench layout exportsDirectory / 'workers' ]
]

{ #category : 'accessing' }
GtLWorkerOrchestrator >> export: aWorkerExport [
	export := aWorkerExport
]

{ #category : 'accessing' }
GtLWorkerOrchestrator >> exportRows [
	"The export, then each of its problems and notes."

	^ {'Export' -> self export printString}
		, (self export problems collect: [ :each | 'Problem' -> each ])
		, (self export notes collect: [ :each | 'Note' -> each ])
]

{ #category : 'gt-extensions' }
GtLWorkerOrchestrator >> gtExportFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Export';
		priority: 15;
		question: 'How does the controlling agent learn about the ready workers, can it use that, and what did the last export keep as it was?';
		items: [ self exportRows ];
		column: 'Fact'
			text: [ :each | each key ]
			width: 80;
		column: 'Value' text: [ :each | each value ]
]

{ #category : 'gt-extensions' }
GtLWorkerOrchestrator >> gtWorkersFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Workers';
		priority: 10;
		question: 'Which workers did I launch, which are ready, and on which MCP port?';
		items: [ operations ];
		column: 'Worker'
			text: [ :each | each workSession title ]
			width: 100;
		column: 'Outcome' text: [ :each | each summary ];
		column: 'MCP'
			text: [ :each | each isDone ifTrue: [ each workSession mcpService port ] ifFalse: [ '' ] ]
			width: 60;
		send: [ :each | each workSession ]
]

{ #category : 'actions' }
GtLWorkerOrchestrator >> launch [
	"Each create is validated against the capacity (maxRunningImages) when it is submitted: the ones over it are refused, not queued. An export the controlling agent could not use refuses before any image starts."

	self refuseAnExportWithProblems.
	operations := (1 to: count)
			collect: [ :anIndex | 
				workbench
					create: ((GtLWorkSessionRequest workbench: workbench profile: profile)
							title: 'Worker ' , anIndex printString;
							yourself) ].
	^ operations
]

{ #category : 'accessing' }
GtLWorkerOrchestrator >> leftOutWorkers [
	"The creates that were refused (over the capacity, say) or failed, with why in their summaries: launch never drops a worker silently."

	^ operations select: [ :each | each isEnded and: [ each isDone not ] ]
]

{ #category : 'accessing' }
GtLWorkerOrchestrator >> operations [
	^ operations
]

{ #category : 'printing' }
GtLWorkerOrchestrator >> printOn: aStream [
	aStream
		nextPutAll: 'Orchestrator of ';
		print: count;
		nextPutAll: ' workers, ';
		print: self readyWorkers size;
		nextPutAll: ' ready'.
	self leftOutWorkers
		ifNotEmpty: [ :theLeftOut | 
			aStream
				nextPutAll: ', ';
				print: theLeftOut size;
				nextPutAll: ' left out' ]
]

{ #category : 'accessing' }
GtLWorkerOrchestrator >> readyWorkers [
	^ (operations
		select: [ :each | each isDone and: [ each workSession status state isRunning ] ])
		collect: [ :each | each workSession ]
]

{ #category : 'private' }
GtLWorkerOrchestrator >> refuseAnExportWithProblems [
	self export problems
		ifNotEmpty: [ :theProblems | self error: 'the worker export cannot be used: ' , ('; ' join: theProblems) ]
]

{ #category : 'initialization' }
GtLWorkerOrchestrator >> setWorkbench: aWorkbench profile: aProfile count: anInteger [
	workbench := aWorkbench.
	profile := aProfile.
	count := anInteger.
	operations := #()
]

{ #category : 'actions' }
GtLWorkerOrchestrator >> waitUntilReady [
	^ workbench environment waiter
		waitUntil: [ operations allSatisfy: [ :each | each isEnded ] ]
		timeout: workbench settings imageStartTimeout
]

{ #category : 'actions' }
GtLWorkerOrchestrator >> writeExport [
	"Tells the controlling agent about the ready workers through my export; answers the files written."

	self refuseAnExportWithProblems.
	^ self export writeWorkers: self readyWorkers
]
