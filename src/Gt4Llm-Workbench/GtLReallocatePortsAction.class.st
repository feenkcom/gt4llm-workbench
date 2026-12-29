"
I am the step of Reallocate ports: I give new free ports to the services of a work session that cannot keep theirs.

A service moves when a process holds its port or another live work session reserved it ({{gtMethod:GtLPortAllocator>>#reallocateServicesOf:for:}}); I write the ports to the descriptor.

My parameter from holds the ports of the services at planning time: my check is impossible when they changed since, so the plan must be shown again. My undo is the same action with those ports as to, which sets exactly them back; with to, my check is satisfied when the services have those ports already, and I have no undo. My host intent is #probePorts. {{gtClass:GtLReallocatePortsPlanner}} adds me.
"
Class {
	#name : 'GtLReallocatePortsAction',
	#superclass : 'GtLWorkSessionAction',
	#category : 'Gt4Llm-Workbench-Image',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Image'
}

{ #category : 'instance creation' }
GtLReallocatePortsAction class >> from: thePorts [
	^ self
		with: (Dictionary new
				at: 'from' put: thePorts;
				yourself)
]

{ #category : 'declaring' }
GtLReallocatePortsAction class >> hostIntent [
	^ #probePorts
]

{ #category : 'declaring' }
GtLReallocatePortsAction class >> jsonType [
	^ 'session.reallocatePorts'
]

{ #category : 'declaring' }
GtLReallocatePortsAction class >> parameters [
	^ {(GtLActionParameter named: #from kind: #json) default: nil.
		(GtLActionParameter named: #to kind: #json) default: nil}
]

{ #category : 'instance creation' }
GtLReallocatePortsAction class >> to: thePorts [
	^ self
		with: (Dictionary new
				at: 'to' put: thePorts;
				yourself)
]

{ #category : 'running' }
GtLReallocatePortsAction >> checkIn: aContext [
	| thePorts |
	thePorts := (self workSessionIn: aContext) servicePorts.
	(self at: #to)
		ifNotNil: [ :theTarget | 
			^ thePorts = theTarget asDictionary
				ifTrue: [ GtLCheckResult satisfied: 'the services have these ports already' ]
				ifFalse: [ GtLCheckResult needed: 'the services have other ports now' ] ].
	thePorts = (self at: #from) asDictionary
		ifTrue: [ ^ GtLCheckResult needed: 'the services have the ports of the plan' ].
	^ GtLCheckResult
		impossible: 'the ports changed since the plan was made: show it again'
]

{ #category : 'accessing' }
GtLReallocatePortsAction >> intent [
	^ (self at: #to)
		ifNil: [ 'takes new free ports for the services and writes them to the descriptor' ]
		ifNotNil: [ 'gives the services the ports they had before and writes them to the descriptor' ]
]

{ #category : 'accessing' }
GtLReallocatePortsAction >> label [
	^ (self at: #to)
		ifNil: [ 'Reallocate ports' ]
		ifNotNil: [ 'Put the ports back' ]
]

{ #category : 'running' }
GtLReallocatePortsAction >> performIn: aContext [
	| aWorkSession |
	aWorkSession := self workSessionIn: aContext.
	(self at: #to)
		ifNil: [ aWorkSession reallocateServicePorts ]
		ifNotNil: [ :thePorts | aWorkSession setServicePorts: thePorts ].
	aContext message: aWorkSession portsText
]

{ #category : 'running' }
GtLReallocatePortsAction >> undoActionIn: aContext [
	"A reallocation is undone by setting the ports it started from again; setting given ports (to:) is itself such an undo, and has none."

	(self at: #to) ifNotNil: [ ^ nil ].
	^ self class to: (self at: #from)
]
