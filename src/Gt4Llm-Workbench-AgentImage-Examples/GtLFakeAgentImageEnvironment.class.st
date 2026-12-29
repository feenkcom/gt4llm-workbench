"
I am an agent image environment for examples: a startup with me opens no socket and no window and leaves the image as it is.

I stand for {{gtClass:GtLAgentImageEnvironment}}, the part of the image a startup touches:
- servers: {{gtMethod:GtLFakeAgentImageEnvironment>>#startMcpServerOn:for:}} and {{gtMethod:GtLFakeAgentImageEnvironment>>#startPharoLinkOn:for:}} only record the server ({{gtMethod:GtLFakeAgentImageEnvironment>>#startedServers}}) and keep its port in the run; on a port of {{gtMethod:GtLFakeAgentImageEnvironment class>>#failingOn:}} they fail as a taken port does, so an example can test the port fallback
- worlds, inherited servers and the socket table: logged, nothing done
- what the run reads of the image: an Epicea log in memory ({{gtClass:GtLFakeEpiceaLogAccess}} by default), held changes of my own, the restored processes and the Beacon emitter class an example gives (none by default, as in an image without Beacon)

{{gtClass:GtLAgentImagePackageExamples}} and {{gtClass:GtLAgentImageStartupExamples}} run their startups with me, and so do {{gtClass:GtLOwnWorkReplaySessionExamples}}, {{gtClass:GtLCodePolicyExamples}} and {{gtClass:GtLImageContractExamples}}; in Gt4Llm-Workbench-Examples, the fake processes that start agent images and the examples of the agent folder and of the agent configuration use me too. A change of what I record changes what they assert.
"
Class {
	#name : 'GtLFakeAgentImageEnvironment',
	#superclass : 'GtLAgentImageEnvironment',
	#instVars : [
		'failingPorts',
		'startedServers',
		'epiceaLogAccess',
		'heldChanges',
		'restoredProcesses',
		'beaconEmitterClass'
	],
	#category : 'Gt4Llm-Workbench-AgentImage-Examples-Support',
	#package : 'Gt4Llm-Workbench-AgentImage-Examples',
	#tag : 'Support'
}

{ #category : 'instance creation' }
GtLFakeAgentImageEnvironment class >> failingOn: aCollectionOfPorts [
	^ self new failingPorts: aCollectionOfPorts
]

{ #category : 'beacon' }
GtLFakeAgentImageEnvironment >> beaconEmitterClass [
	"None, as an image without Beacon, unless an example gives one (beaconEmitterClass:)."

	^ beaconEmitterClass
]

{ #category : 'beacon' }
GtLFakeAgentImageEnvironment >> beaconEmitterClass: aClassOrNil [
	beaconEmitterClass := aClassOrNil
]

{ #category : 'epicea' }
GtLFakeAgentImageEnvironment >> epiceaLogAccess [
	^ epiceaLogAccess ifNil: [ epiceaLogAccess := GtLFakeEpiceaLogAccess new ]
]

{ #category : 'epicea' }
GtLFakeAgentImageEnvironment >> epiceaLogAccess: anEpiceaLogAccess [
	epiceaLogAccess := anEpiceaLogAccess
]

{ #category : 'accessing' }
GtLFakeAgentImageEnvironment >> failingPorts [
	^ failingPorts ifNil: [ #() ]
]

{ #category : 'accessing' }
GtLFakeAgentImageEnvironment >> failingPorts: aCollection [
	failingPorts := aCollection
]

{ #category : 'starting' }
GtLFakeAgentImageEnvironment >> guardSocketsFor: anAgentImageStartup [
	anAgentImageStartup log: 'external semaphore table left as it is (fake)'
]

{ #category : 'accessing' }
GtLFakeAgentImageEnvironment >> heldChanges [
	^ heldChanges ifNil: [ heldChanges := GtLHeldChanges new ]
]

{ #category : 'accessing' }
GtLFakeAgentImageEnvironment >> heldChanges: aHeldChanges [
	heldChanges := aHeldChanges
]

{ #category : 'worlds' }
GtLFakeAgentImageEnvironment >> markWorldsFor: anAgentImageStartup [
	anAgentImageStartup log: 'worlds: ' , anAgentImageStartup spec initialWorlds , ' (fake)'
]

{ #category : 'restored processes' }
GtLFakeAgentImageEnvironment >> restoredProcesses: aCollectionOfDescriptions [
	restoredProcesses := aCollectionOfDescriptions
]

{ #category : 'startup' }
GtLFakeAgentImageEnvironment >> restoredProcessesFor: anAgentImageStartup [
	^ restoredProcesses ifNil: [ #() ]
]

{ #category : 'servers' }
GtLFakeAgentImageEnvironment >> start: aKind on: aPort for: anAgentImageStartup [
	(self failingPorts includes: aPort)
		ifTrue: [ self error: 'address already in use' ].
	self startedServers add: aKind , ':' , aPort printString.
	^ anAgentImageStartup keep: aPort as: aKind , ':' , aPort printString
]

{ #category : 'servers' }
GtLFakeAgentImageEnvironment >> startMcpServerOn: aPort for: anAgentImageStartup [
	^ self
		start: 'mcp'
		on: aPort
		for: anAgentImageStartup
]

{ #category : 'servers' }
GtLFakeAgentImageEnvironment >> startPharoLinkOn: aPort for: anAgentImageStartup [
	^ self
		start: 'pharoLink'
		on: aPort
		for: anAgentImageStartup
]

{ #category : 'accessing' }
GtLFakeAgentImageEnvironment >> startedServers [
	^ startedServers ifNil: [ startedServers := OrderedCollection new ]
]

{ #category : 'servers' }
GtLFakeAgentImageEnvironment >> stopInheritedServersFor: anAgentImageStartup [
	anAgentImageStartup log: 'no inherited servers (fake)'
]
