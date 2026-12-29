"
I give the ids of plans and operations, unique across restarts. Each id is a lease tenure and a counter: {{gtMethod:GtLOperationIds>>#tenure}} is a role, the VM session, an optional instance part and t with the number of the tenure, and {{gtMethod:GtLOperationIds>>#next}} answers the tenure, a dash and the next count.

A counter alone would repeat after a restart and merge a new operation into an old one of the journal; the VM session id is new at every start of the image, saved or not. A client that can make its environment again within one VM session, on the same journals, gives a random instance part ({{gtMethod:GtLOperationIds class>>#newInstance}}): otherwise its ids would repeat ids already journaled and its plans would be refused as already submitted.

A lease tenure is one VM session holding the lease without interruption. It begins when the image starts (a new VM session starts at t1) and each time the image comes to hold the lease again: {{gtMethod:GtLOperationIds>>#beginNextTenure}}, from {{gtMethod:GtLOperationEnvironment>>#noteLease:}} when the noted holder is this image again after another, and from {{gtMethod:GtLOperationEnvironment>>#noteLeaseTaken:}} when the image takes the lease other than by renewing its own lock (the workbench's lease tells it). The runner admits only a plan of the current tenure ({{gtMethod:GtLOperationIds>>#isOfMyTenure:}}, which compares the tenure part of the plan's id, {{gtMethod:GtLOperationIds class>>#tenureOf:}}): a plan made before the image restarted, or before another image held the lease, may have been shown before that image changed what it reads.
"
Class {
	#name : 'GtLOperationIds',
	#superclass : 'Object',
	#instVars : [
		'role',
		'vmSession',
		'instance',
		'counter',
		'mutex',
		'tenureNumber'
	],
	#category : 'Gt4Llm-Operations-Running',
	#package : 'Gt4Llm-Operations',
	#tag : 'Running'
}

{ #category : 'instance creation' }
GtLOperationIds class >> newInstance [
	"A random instance part, short enough to read in an id."

	^ UUID new asString36 first: 8
]

{ #category : 'instance creation' }
GtLOperationIds class >> role: aRole vmSession: aString [
	^ self
		role: aRole
		vmSession: aString
		instance: nil
]

{ #category : 'instance creation' }
GtLOperationIds class >> role: aRole vmSession: aString instance: anInstanceOrNil [
	^ self new
		setRole: aRole
		vmSession: aString
		instance: anInstanceOrNil
]

{ #category : 'accessing' }
GtLOperationIds class >> tenureOf: anId [
	"The tenure part of an id: all of it before its last dash. Every id is a tenure, a dash and a last part without a dash (GtLOperationIds>>#next)."

	^ anId copyUpToLast: $-
]

{ #category : 'tenure' }
GtLOperationIds >> beginNextTenure [
	"The image holds the lease again: my ids from now on are of the next tenure, and a plan of an earlier one is stale."

	mutex critical: [ tenureNumber := tenureNumber + 1 ]
]

{ #category : 'instance creation' }
GtLOperationIds >> forVmSession: aVmSession [
	"The ids of the next VM session of my image: the same role and instance part, the counter from 1 again."

	^ self class
		role: role
		vmSession: aVmSession
		instance: instance
]

{ #category : 'accessing' }
GtLOperationIds >> instance [
	^ instance
]

{ #category : 'testing' }
GtLOperationIds >> isOfMyTenure: aPlanId [
	"Whether aPlanId was made in my current tenure (tenureOf:)."

	^ aPlanId isString and: [ (self class tenureOf: aPlanId) = self tenure ]
]

{ #category : 'accessing' }
GtLOperationIds >> next [
	^ mutex
		critical: [ counter := counter + 1.
			self tenure , '-' , counter printString ]
]

{ #category : 'accessing' }
GtLOperationIds >> role [
	^ role
]

{ #category : 'initialization' }
GtLOperationIds >> setRole: aRole vmSession: aString instance: anInstanceOrNil [
	role := aRole.
	vmSession := aString.
	instance := anInstanceOrNil.
	counter := 0.
	tenureNumber := 1.
	mutex := Mutex new
]

{ #category : 'tenure' }
GtLOperationIds >> tenure [
	"The lease tenure my ids are made in, their first part: one VM session holding the lease without interruption. A new VM session starts at t1 (forVmSession:), and the next tenure begins each time the image holds the lease again (beginNextTenure)."

	^ String
		streamContents: [ :aStream | 
			aStream
				nextPutAll: role;
				nextPut: $-;
				nextPutAll: vmSession.
			instance
				ifNotNil: [ aStream
						nextPut: $-;
						nextPutAll: instance ].
			aStream
				nextPutAll: '-t';
				print: tenureNumber ]
]

{ #category : 'accessing' }
GtLOperationIds >> vmSession [
	^ vmSession
]
