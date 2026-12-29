"
I am the action of a {{gtClass:GtLExampleDaemonHook}} before every start: I start the client's daemon and persist the port it bound.

My {{gtMethod:GtLExampleStartDaemonAction>>#performIn:}} starts the daemon with the starter block of the spec's daemon hook ({{gtMethod:GtLExampleStartDaemonAction>>#starterIn:}}) on the port the workbench reserved for its service, writes the bound port into the work session's services and writes the descriptor, so the image gets it as `--daemonPort=` and a later Resume after a self-update reads it as a fact. As a {{gtClass:GtLAction}} I am shown, journaled and persisted like any step of a plan.
"
Class {
	#name : 'GtLExampleStartDaemonAction',
	#superclass : 'GtLAction',
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'declaring' }
GtLExampleStartDaemonAction class >> jsonType [
	^ 'example.startDaemon'
]

{ #category : 'declaring' }
GtLExampleStartDaemonAction class >> parameters [
	^ {GtLActionParameter named: #service kind: #string}
]

{ #category : 'instance creation' }
GtLExampleStartDaemonAction class >> service: aName [
	^ self
		with: (Dictionary new
				at: 'service' put: aName;
				yourself)
]

{ #category : 'accessing' }
GtLExampleStartDaemonAction >> intent [
	^ 'the workbench image starts the daemon on a port of the workbench''s range for other services, before the image; the port it bound is persisted in the work session''s services and passed to the image as --daemonPort='
]

{ #category : 'accessing' }
GtLExampleStartDaemonAction >> label [
	^ 'Start the daemon'
]

{ #category : 'running' }
GtLExampleStartDaemonAction >> performIn: aContext [
	| aWorkSession aService aReserved aBound |
	aWorkSession := self workSessionIn: aContext.
	aService := aWorkSession
			ensureService: (GtLServiceSpec new
					name: (self at: #service);
					kind: #other;
					yourself).
	aReserved := aService spec port.
	aBound := (self starterIn: aWorkSession) value: aReserved.
	aWorkSession adoptBoundPorts: (Dictionary with: aService name -> aBound).
	aWorkSession writeDescriptor.
	aContext
		message: 'daemon bound port ' , aBound printString , ' (reserved '
				, aReserved printString , ')'
]

{ #category : 'running' }
GtLExampleStartDaemonAction >> starterIn: aWorkSession [
	"The starter of the spec's daemon hook of my service: it is not persisted, so the hook my plan was made from has none."

	^ (aWorkSession spec lifecycleHooks
		detect: [ :each | 
			(each isKindOf: GtLExampleDaemonHook)
				and: [ each serviceName = (self at: #service) ] ]
		ifNone: [ GtLExampleDaemonHook new ]) starter
]
