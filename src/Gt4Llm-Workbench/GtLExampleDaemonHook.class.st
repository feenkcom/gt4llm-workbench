"
I am a client-shaped manager hook for examples: before every start the manager starts a client's daemon on the port the workbench reserved for it, writes the port the daemon bound into the work session's services and passes it to the image as --daemonPort=; after a self-update I give the restarted image that port again. My starter block stands for the client's daemon start (it gets the reserved port and answers the bound one) and is not persisted. A client does the same with a subclass of GtLManagerHook added to a spec's manager hooks.
"
Class {
	#name : 'GtLExampleDaemonHook',
	#superclass : 'GtLManagerHook',
	#instVars : [
		'starter'
	],
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
}

{ #category : 'persistence' }
GtLExampleDaemonHook class >> jsonType [
	^ 'example.daemon'
]

{ #category : 'instance creation' }
GtLExampleDaemonHook class >> starter: aBlock [
	^ self new setStarter: aBlock
]

{ #category : 'steps' }
GtLExampleDaemonHook >> addBeforeEveryStartStepsTo: anOperation for: aWorkSession [
	(anOperation
		addStep: 'Start the daemon'
		do: [ :aStep | 
			| aService aReserved aBound |
			aService := aWorkSession
					ensureService: (GtLServiceSpec new
							name: self serviceName;
							kind: #other;
							yourself).
			aReserved := aService spec port.
			aBound := (starter ifNil: [ [ :aPort | aPort ] ]) value: aReserved.
			aWorkSession adoptBoundPorts: (Dictionary with: aService name -> aBound).
			aWorkSession writeDescriptor.
			aStep
				message: 'daemon bound port ' , aBound printString , ' (reserved '
						, aReserved printString , ')' ])
		intent: 'the manager starts the daemon on a port of the workbench''s range for other services, before the image; the port it bound is written to the work session''s services and passed to the image as --daemonPort='
]

{ #category : 'steps' }
GtLExampleDaemonHook >> addResumeAfterSelfUpdateStepsTo: anOperation for: aWorkSession [
	(anOperation
		addStep: 'Give the restarted image the daemon port'
		do: [ :aStep | 
			| aPort aResult |
			aPort := (aWorkSession services
					detect: [ :each | each name = self serviceName ]
					ifNone: [ self error: 'the work session has no daemon service' ]) boundPort.
			aPort ifNil: [ self error: 'the daemon has no bound port' ].
			aResult := aWorkSession controlChannel
					evaluate: 'Smalltalk globals at: #DaemonPort put: ' , aPort printString.
			aResult isSuccess
				ifFalse: [ self
						error: 'the restarted image did not take the daemon port: ' , aResult errorText ].
			aStep message: 'the restarted image uses daemon port ' , aPort printString ])
		intent: 'the manager-started daemon keeps running across the self-update; the restarted image gets its port again'
]

{ #category : 'steps' }
GtLExampleDaemonHook >> imageArgumentsFor: aWorkSession [
	^ (aWorkSession services
		detect: [ :each | each name = self serviceName ]
		ifNone: [ nil ])
		ifNil: [ #() ]
		ifNotNil: [ :aService | 
			aService boundPort
				ifNil: [ #() ]
				ifNotNil: [ :aPort | {'--daemonPort=' , aPort printString} ] ]
]

{ #category : 'accessing' }
GtLExampleDaemonHook >> serviceName [
	^ 'daemon'
]

{ #category : 'initialization' }
GtLExampleDaemonHook >> setStarter: aBlock [
	starter := aBlock
]
