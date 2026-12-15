"
I am a named point in the manager image's Epicea log (an OmReference: global name of the store + local name of the entry), saved by the user in checkpoints.json. The changes after me are what Send at start and Sync transfer; without a checkpoint all changes go.
"
Class {
	#name : 'GtLCheckpoint',
	#superclass : 'Object',
	#traits : 'TGtLKeepsUnknownKeys',
	#classTraits : 'TGtLKeepsUnknownKeys classTrait',
	#instVars : [
		'name',
		'time',
		'globalName',
		'localName'
	],
	#category : 'Gt4Llm-Workbench-Transfer',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Transfer'
}

{ #category : 'instance creation' }
GtLCheckpoint class >> fromDictionary: aDictionary [
	^ (self new
		setName: (aDictionary at: 'name')
		time: (DateAndTime fromString: (aDictionary at: 'time'))
		globalName: (aDictionary at: 'globalName')
		localName: (aDictionary at: 'localName'))
		keepUnknownKeysOf: aDictionary;
		yourself
]

{ #category : 'instance creation' }
GtLCheckpoint class >> named: aName at: aDateAndTime reference: anOmReference [
	^ self new
		setName: aName
		time: aDateAndTime
		globalName: anOmReference globalName
		localName: anOmReference localName
]

{ #category : 'converting' }
GtLCheckpoint >> asDictionary [
	^ self withUnknownKeys: self writtenDictionary
]

{ #category : 'testing' }
GtLCheckpoint >> isAvailableIn: anEpiceaLogAccess [
	^ anEpiceaLogAccess includesReference: self reference
]

{ #category : 'accessing' }
GtLCheckpoint >> name [
	^ name
]

{ #category : 'printing' }
GtLCheckpoint >> printOn: aStream [
	aStream
		nextPutAll: name;
		nextPutAll: ' (';
		nextPutAll: globalName;
		nextPut: $:;
		nextPutAll: localName;
		nextPut: $)
]

{ #category : 'accessing' }
GtLCheckpoint >> reference [
	^ OmReference globalName: globalName localName: localName
]

{ #category : 'initialization' }
GtLCheckpoint >> setName: aName time: aDateAndTime globalName: aGlobalName localName: aLocalName [
	name := aName.
	time := aDateAndTime.
	globalName := aGlobalName.
	localName := aLocalName
]

{ #category : 'accessing' }
GtLCheckpoint >> time [
	^ time
]

{ #category : 'converting' }
GtLCheckpoint >> writtenDictionary [
	^ OrderedDictionary new
		at: 'name' put: name;
		at: 'time' put: time printString;
		at: 'globalName' put: globalName;
		at: 'localName' put: localName;
		yourself
]
