"
I am the lease of a root as it was last read: which VM session holds it, and whether its holder renews it.

The lease says which image may run operations and write journals under a root. A client reads it and notes me in the environment ({{gtMethod:GtLOperationEnvironment>>#noteLease:}}); everything else reads me, never the operating system, so the runner and views read me inside their mutex without blocking. I name the holder's VM session and, when the reader knows it, its holder id (two holders in one VM session differ by it), and whether the renewal is stale, or that the lease is not known yet ({{gtMethod:GtLLeaseReading class>>#unknown}}). An operation started in another VM session counts as running only while that VM session holds a lease that is not stale ({{gtMethod:GtLOperationTarget>>#stateOfUnended:image:}}).
"
Class {
	#name : 'GtLLeaseReading',
	#superclass : 'Object',
	#instVars : [
		'holderVmSession',
		'holderId',
		'isStale',
		'isKnown'
	],
	#category : 'Gt4Llm-Operations-Running',
	#package : 'Gt4Llm-Operations',
	#tag : 'Running'
}

{ #category : 'instance creation' }
GtLLeaseReading class >> holder: aVmSession id: aHolderIdOrNil stale: aBoolean [
	^ self new
		setHolder: aVmSession
		id: aHolderIdOrNil
		stale: aBoolean
		known: true
]

{ #category : 'instance creation' }
GtLLeaseReading class >> holder: aVmSession stale: aBoolean [
	^ self
		holder: aVmSession
		id: nil
		stale: aBoolean
]

{ #category : 'instance creation' }
GtLLeaseReading class >> unknown [
	^ self new
		setHolder: nil
		id: nil
		stale: false
		known: false
]

{ #category : 'accessing' }
GtLLeaseReading >> holderId [
	"The holder id the lease names, or nil when the reader does not know it (the core's environments have none)."

	^ holderId
]

{ #category : 'printing' }
GtLLeaseReading >> holderText [
	^ holderVmSession ifNil: [ 'no image' ]
]

{ #category : 'accessing' }
GtLLeaseReading >> holderVmSession [
	^ holderVmSession
]

{ #category : 'testing' }
GtLLeaseReading >> isHeldBy: aVmSession [
	^ isKnown and: [ isStale not and: [ holderVmSession notNil and: [ holderVmSession = aVmSession ] ] ]
]

{ #category : 'testing' }
GtLLeaseReading >> isKnown [
	^ isKnown
]

{ #category : 'testing' }
GtLLeaseReading >> isStale [
	^ isStale
]

{ #category : 'printing' }
GtLLeaseReading >> printOn: aStream [
	isKnown ifFalse: [ ^ aStream nextPutAll: 'lease not known yet' ].
	aStream
		nextPutAll: 'lease held by ';
		nextPutAll: (holderVmSession ifNil: [ 'nobody' ]).
	isStale ifTrue: [ aStream nextPutAll: ' (stale)' ]
]

{ #category : 'initialization' }
GtLLeaseReading >> setHolder: aVmSession id: aHolderIdOrNil stale: aBoolean known: isKnownBoolean [
	holderVmSession := aVmSession.
	holderId := aHolderIdOrNil.
	isStale := aBoolean.
	isKnown := isKnownBoolean
]
