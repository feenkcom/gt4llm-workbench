"
I write files so that a reader, in this image or in another one, never sees a half-written file: through a temporary name renamed over the target (rename(2)), or created exclusively. I also read and write JSON keeping the order of its keys (OrderedDictionary).
"
Class {
	#name : 'GtLAtomicFile',
	#superclass : 'Object',
	#instVars : [
		'file'
	],
	#category : 'Gt4Llm-Workbench-Session-Model',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'Model'
}

{ #category : 'json' }
GtLAtomicFile class >> digestOf: aString [
	^ (SHA256 hashMessage: aString utf8Encoded) hex first: 16
]

{ #category : 'json' }
GtLAtomicFile class >> jsonFromString: aString [
	^ (NeoJSONReader on: aString readStream)
		mapClass: OrderedDictionary;
		next
]

{ #category : 'json' }
GtLAtomicFile class >> jsonStringOf: anObject [
	^ String
		streamContents: [ :aStream | 
			(NeoJSONWriter on: aStream)
				prettyPrint: true;
				nextPut: anObject ]
]

{ #category : 'instance creation' }
GtLAtomicFile class >> on: aFileReference [
	^ self new setFile: aFileReference
]

{ #category : 'accessing' }
GtLAtomicFile >> file [
	^ file
]

{ #category : 'reading' }
GtLAtomicFile >> readJson [
	^ self class
		jsonFromString: (file readStreamDo: [ :aStream | aStream upToEnd ])
]

{ #category : 'writing' }
GtLAtomicFile >> replaceWith: aTemporary [
	file fileSystem store gtlReplace: file with: aTemporary.
	GtLCurrentStepRecord value
		ifNotNil: [ :aRecord | aRecord changedFile: file by: #written ]
]

{ #category : 'initialization' }
GtLAtomicFile >> setFile: aFileReference [
	file := aFileReference
]

{ #category : 'writing' }
GtLAtomicFile >> write: aString [
	| aTemporary |
	file parent ensureCreateDirectory.
	aTemporary := file parent
			/ ('.' , file basename , '.' , UUID new asString36 , '.tmp').
	aTemporary writeStreamDo: [ :aStream | aStream nextPutAll: aString ].
	self replaceWith: aTemporary.
	^ file
]

{ #category : 'writing' }
GtLAtomicFile >> writeExclusively: aString [
	"Answers false when the file exists: it is never overwritten."

	| aTemporary aCreated |
	file parent ensureCreateDirectory.
	aTemporary := file parent
			/ ('.' , file basename , '.' , UUID new asString36 , '.tmp').
	aTemporary writeStreamDo: [ :aStream | aStream nextPutAll: aString ].
	aCreated := file fileSystem store gtlCreate: file exclusivelyFrom: aTemporary.
	aCreated
		ifTrue: [ GtLCurrentStepRecord value
				ifNotNil: [ :aRecord | aRecord changedFile: file by: #created ] ].
	^ aCreated
]

{ #category : 'writing' }
GtLAtomicFile >> writeJson: anObject [
	^ self write: (self class jsonStringOf: anObject)
]

{ #category : 'writing' }
GtLAtomicFile >> writeJsonExclusively: anObject [
	^ self writeExclusively: (self class jsonStringOf: anObject)
]
