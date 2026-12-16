"
I am a session image environment for examples: I record the servers a startup run would start and fail to bind on chosen ports, without opening sockets or windows, and I give the run the Epicea log, the held changes and the restored processes an example sets.
"
Class {
	#name : 'GtLFakeSessionImageEnvironment',
	#superclass : 'GtLSessionImageEnvironment',
	#instVars : [
		'failingPorts',
		'startedServers',
		'epiceaLogAccess',
		'heldChanges',
		'restoredProcesses'
	],
	#category : 'Gt4Llm-Workbench-Session-Examples',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'Examples'
}

{ #category : 'instance creation' }
GtLFakeSessionImageEnvironment class >> failingOn: aCollectionOfPorts [
	^ self new failingPorts: aCollectionOfPorts
]

{ #category : 'epicea' }
GtLFakeSessionImageEnvironment >> epiceaLogAccess [
	^ epiceaLogAccess ifNil: [ epiceaLogAccess := GtLFakeEpiceaLogAccess new ]
]

{ #category : 'epicea' }
GtLFakeSessionImageEnvironment >> epiceaLogAccess: anEpiceaLogAccess [
	epiceaLogAccess := anEpiceaLogAccess
]

{ #category : 'accessing' }
GtLFakeSessionImageEnvironment >> failingPorts [
	^ failingPorts ifNil: [ #() ]
]

{ #category : 'accessing' }
GtLFakeSessionImageEnvironment >> failingPorts: aCollection [
	failingPorts := aCollection
]

{ #category : 'starting' }
GtLFakeSessionImageEnvironment >> guardSocketsFor: aStartupRun [
	aStartupRun log: 'external semaphore table left as it is (fake)'
]

{ #category : 'accessing' }
GtLFakeSessionImageEnvironment >> heldChanges [
	^ heldChanges ifNil: [ heldChanges := GtLHeldChanges new ]
]

{ #category : 'accessing' }
GtLFakeSessionImageEnvironment >> heldChanges: aHeldChanges [
	heldChanges := aHeldChanges
]

{ #category : 'worlds' }
GtLFakeSessionImageEnvironment >> markWorldsFor: aStartupRun [
	aStartupRun log: 'worlds: ' , aStartupRun spec initialWorlds , ' (fake)'
]

{ #category : 'restored processes' }
GtLFakeSessionImageEnvironment >> restoredProcesses: aCollectionOfDescriptions [
	restoredProcesses := aCollectionOfDescriptions
]

{ #category : 'startup' }
GtLFakeSessionImageEnvironment >> restoredProcessesFor: aStartupRun [
	^ restoredProcesses ifNil: [ #() ]
]

{ #category : 'servers' }
GtLFakeSessionImageEnvironment >> start: aKind on: aPort for: aStartupRun [
	(self failingPorts includes: aPort)
		ifTrue: [ self error: 'address already in use' ].
	self startedServers add: aKind , ':' , aPort printString.
	^ aStartupRun keep: aPort as: aKind , ':' , aPort printString
]

{ #category : 'servers' }
GtLFakeSessionImageEnvironment >> startMcpServerOn: aPort for: aStartupRun [
	^ self
		start: 'mcp'
		on: aPort
		for: aStartupRun
]

{ #category : 'servers' }
GtLFakeSessionImageEnvironment >> startPharoLinkOn: aPort for: aStartupRun [
	^ self
		start: 'pharoLink'
		on: aPort
		for: aStartupRun
]

{ #category : 'accessing' }
GtLFakeSessionImageEnvironment >> startedServers [
	^ startedServers ifNil: [ startedServers := OrderedCollection new ]
]

{ #category : 'servers' }
GtLFakeSessionImageEnvironment >> stopInheritedServersFor: aStartupRun [
	aStartupRun log: 'no inherited servers (fake)'
]
