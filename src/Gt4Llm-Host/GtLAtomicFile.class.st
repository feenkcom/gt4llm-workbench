"
I write a file so that a reader, in this image or in another one, never sees it half written.

{{gtMethod:GtLAtomicFile>>#write:}} writes a temporary file in the same folder and renames it over the target in one step of the system; a write cut before the rename deletes its temporary file. {{gtMethod:GtLAtomicFile>>#writeExclusively:}} creates the file only when it does not exist, so of two writers exactly one creates it, and answers false otherwise. {{gtMethod:GtLAtomicFile>>#append:}} adds bytes at the end in one write, so the lines of two writers never land inside each other. These steps are the file store's extensions: the system calls on disk, and the same guarantees within the image in a memory file system.

I also read and write JSON that keeps the order of its keys ({{gtMethod:GtLAtomicFile class>>#jsonFromString:}}, {{gtMethod:GtLAtomicFile>>#writeJson:}}), and note each replace and exclusive create in the record of the step that runs ({{gtClass:GtLCurrentStepRecord}}).
"
Class {
	#name : 'GtLAtomicFile',
	#superclass : 'Object',
	#instVars : [
		'file'
	],
	#classVars : [
		'MemoryAppendMutex'
	],
	#category : 'Gt4Llm-Host-Files',
	#package : 'Gt4Llm-Host',
	#tag : 'Files'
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

{ #category : 'appending' }
GtLAtomicFile class >> memoryAppendMutex [
	"Appends of this image to memory files run one at a time: a memory file system has no system call that moves to the end and writes in one step."

	^ MemoryAppendMutex ifNil: [ MemoryAppendMutex := Mutex new ]
]

{ #category : 'instance creation' }
GtLAtomicFile class >> on: aFileReference [
	^ self new setFile: aFileReference
]

{ #category : 'writing' }
GtLAtomicFile >> append: theBytes [
	"theBytes at the end of the file in one write of the system (the store's gtlAppend:to:), so the lines of two writers, of two images too, never land at one offset or inside each other. The file is created when it does not exist; its folder never is."

	file fileSystem store gtlAppend: theBytes to: file
]

{ #category : 'private' }
GtLAtomicFile >> deleteTemporary: aTemporary [
	"Never signals: it runs while a cut write unwinds."

	[ aTemporary ensureDelete ] on: Error do: [ :anError | anError return: nil ]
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
	"A write cut before the rename (a terminate, a full volume) deletes its temporary file: only a crash of the VM itself can leave one."

	| aTemporary |
	file parent ensureCreateDirectory.
	aTemporary := file parent
			/ ('.' , file basename , '.' , UUID new asString36 , '.tmp').
	[ aTemporary writeStreamDo: [ :aStream | aStream nextPutAll: aString ].
	self replaceWith: aTemporary ]
		ifCurtailed: [ self deleteTemporary: aTemporary ].
	^ file
]

{ #category : 'writing' }
GtLAtomicFile >> writeExclusively: aString [
	"Answers false when the file exists: it is never overwritten. Its folder is made first when it does not exist."

	file parent ensureCreateDirectory.
	^ self writeExclusivelyInItsFolder: aString
]

{ #category : 'writing' }
GtLAtomicFile >> writeExclusivelyInItsFolder: aString [
	"Answers false when the file exists: it is never overwritten. Fails when its folder does not exist, which it never makes. A write cut before the create deletes its temporary file, as write: does."

	| aTemporary aCreated |
	aTemporary := file parent
			/ ('.' , file basename , '.' , UUID new asString36 , '.tmp').
	[ aTemporary writeStreamDo: [ :aStream | aStream nextPutAll: aString ].
	aCreated := file fileSystem store gtlCreate: file exclusivelyFrom: aTemporary ]
		ifCurtailed: [ self deleteTemporary: aTemporary ].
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

{ #category : 'writing' }
GtLAtomicFile >> writeJsonExclusivelyInItsFolder: anObject [
	^ self writeExclusivelyInItsFolder: (self class jsonStringOf: anObject)
]
