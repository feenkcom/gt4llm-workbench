"
I am an agent image environment for examples: a startup run with me opens no socket and no window and leaves the image as it is.

I stand for {{gtClass:GtLAgentImageEnvironment}}, the part of the image a startup run touches:
- servers: {{gtMethod:GtLFakeAgentImageEnvironment>>#startMcpServerOn:for:}} and {{gtMethod:GtLFakeAgentImageEnvironment>>#startPharoLinkOn:for:}} only record the server ({{gtMethod:GtLFakeAgentImageEnvironment>>#startedServers}}) and keep its port in the run; on a port of {{gtMethod:GtLFakeAgentImageEnvironment class>>#failingOn:}} they fail as a taken port does, so an example can test the port fallback
- worlds, inherited servers and the socket table: logged, nothing done
- what the run reads of the image: an Epicea log in memory ({{gtClass:GtLFakeEpiceaLogAccess}} by default), held changes of my own, the restored processes and the Beacon observer class an example gives (none by default, as in an image without Beacon)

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
		'beaconObserverClass'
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
GtLFakeAgentImageEnvironment >> beaconObserverClass [
	"None, as an image without Beacon, unless an example gives one (beaconObserverClass:)."

	^ beaconObserverClass
]

{ #category : 'beacon' }
GtLFakeAgentImageEnvironment >> beaconObserverClass: aClassOrNil [
	beaconObserverClass := aClassOrNil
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
GtLFakeAgentImageEnvironment >> guardSocketsFor: aStartupRun [
	aStartupRun log: 'external semaphore table left as it is (fake)'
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
GtLFakeAgentImageEnvironment >> markWorldsFor: aStartupRun [
	aStartupRun log: 'worlds: ' , aStartupRun spec initialWorlds , ' (fake)'
]

{ #category : 'restored processes' }
GtLFakeAgentImageEnvironment >> restoredProcesses: aCollectionOfDescriptions [
	restoredProcesses := aCollectionOfDescriptions
]

{ #category : 'startup' }
GtLFakeAgentImageEnvironment >> restoredProcessesFor: aStartupRun [
	^ restoredProcesses ifNil: [ #() ]
]

{ #category : 'servers' }
GtLFakeAgentImageEnvironment >> start: aKind on: aPort for: aStartupRun [
	(self failingPorts includes: aPort)
		ifTrue: [ self error: 'address already in use' ].
	self startedServers add: aKind , ':' , aPort printString.
	^ aStartupRun keep: aPort as: aKind , ':' , aPort printString
]

{ #category : 'servers' }
GtLFakeAgentImageEnvironment >> startMcpServerOn: aPort for: aStartupRun [
	^ self
		start: 'mcp'
		on: aPort
		for: aStartupRun
]

{ #category : 'servers' }
GtLFakeAgentImageEnvironment >> startPharoLinkOn: aPort for: aStartupRun [
	^ self
		start: 'pharoLink'
		on: aPort
		for: aStartupRun
]

{ #category : 'accessing' }
GtLFakeAgentImageEnvironment >> startedServers [
	^ startedServers ifNil: [ startedServers := OrderedCollection new ]
]

{ #category : 'servers' }
GtLFakeAgentImageEnvironment >> stopInheritedServersFor: aStartupRun [
	aStartupRun log: 'no inherited servers (fake)'
]
