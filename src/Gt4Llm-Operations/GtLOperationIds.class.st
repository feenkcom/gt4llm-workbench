"
I give the ids of plans and operations, unique across restarts: a role, the VM session, an optional instance part and a counter.

A counter alone would repeat after a restart and merge a new operation into an old one of the journal; the VM session id is new at every start of the image, saved or not. A consumer that can make its environment again within one VM session, on the same journals, gives a random instance part ({{gtMethod:GtLOperationIds class>>#newInstance}}): otherwise its ids would repeat ids already journaled and its plans would be refused as already submitted. {{gtMethod:GtLOperationIds>>#next}} answers the next id.
"
Class {
	#name : 'GtLOperationIds',
	#superclass : 'Object',
	#instVars : [
		'role',
		'vmSession',
		'instance',
		'counter',
		'mutex'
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

{ #category : 'accessing' }
GtLOperationIds >> next [
	^ mutex
		critical: [ counter := counter + 1.
			String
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
						nextPut: $-;
						print: counter ] ]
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
	mutex := Mutex new
]

{ #category : 'accessing' }
GtLOperationIds >> vmSession [
	^ vmSession
]
