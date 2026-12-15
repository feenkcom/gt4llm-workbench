"
I am a service binder for examples: I record the servers a startup run would start and fail to bind on chosen ports, without opening sockets or windows.
"
Class {
	#name : 'GtLFakeServiceBinder',
	#superclass : 'GtLServiceBinder',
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
GtLFakeServiceBinder class >> failingOn: aCollectionOfPorts [
	^ self new failingPorts: aCollectionOfPorts
]

{ #category : 'epicea' }
GtLFakeServiceBinder >> epiceaLogAccess [
	^ epiceaLogAccess ifNil: [ epiceaLogAccess := GtLFakeEpiceaLogAccess new ]
]

{ #category : 'epicea' }
GtLFakeServiceBinder >> epiceaLogAccess: anEpiceaLogAccess [
	epiceaLogAccess := anEpiceaLogAccess
]

{ #category : 'accessing' }
GtLFakeServiceBinder >> failingPorts [
	^ failingPorts ifNil: [ #() ]
]

{ #category : 'accessing' }
GtLFakeServiceBinder >> failingPorts: aCollection [
	failingPorts := aCollection
]

{ #category : 'starting' }
GtLFakeServiceBinder >> guardSocketsFor: aStartupRun [
	aStartupRun log: 'external semaphore table left as it is (fake)'
]

{ #category : 'accessing' }
GtLFakeServiceBinder >> heldChanges [
	^ heldChanges ifNil: [ heldChanges := GtLHeldChanges new ]
]

{ #category : 'accessing' }
GtLFakeServiceBinder >> heldChanges: aHeldChanges [
	heldChanges := aHeldChanges
]

{ #category : 'worlds' }
GtLFakeServiceBinder >> markWorldsFor: aStartupRun [
	aStartupRun log: 'worlds: ' , aStartupRun spec initialWorlds , ' (fake)'
]

{ #category : 'restored processes' }
GtLFakeServiceBinder >> restoredProcesses: aCollectionOfDescriptions [
	restoredProcesses := aCollectionOfDescriptions
]

{ #category : 'startup' }
GtLFakeServiceBinder >> restoredProcessesFor: aStartupRun [
	^ restoredProcesses ifNil: [ #() ]
]

{ #category : 'servers' }
GtLFakeServiceBinder >> start: aKind on: aPort for: aStartupRun [
	(self failingPorts includes: aPort)
		ifTrue: [ self error: 'address already in use' ].
	self startedServers add: aKind , ':' , aPort printString.
	^ aStartupRun keep: aPort as: aKind , ':' , aPort printString
]

{ #category : 'servers' }
GtLFakeServiceBinder >> startMcpServerOn: aPort for: aStartupRun [
	^ self
		start: 'mcp'
		on: aPort
		for: aStartupRun
]

{ #category : 'servers' }
GtLFakeServiceBinder >> startPharoLinkOn: aPort for: aStartupRun [
	^ self
		start: 'pharoLink'
		on: aPort
		for: aStartupRun
]

{ #category : 'accessing' }
GtLFakeServiceBinder >> startedServers [
	^ startedServers ifNil: [ startedServers := OrderedCollection new ]
]

{ #category : 'servers' }
GtLFakeServiceBinder >> stopInheritedServersFor: aStartupRun [
	aStartupRun log: 'no inherited servers (fake)'
]
