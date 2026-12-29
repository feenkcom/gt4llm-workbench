"
I write a file so that a reader, in this image or in another one, never sees it half written.

{{gtMethod:GtLAtomicFile>>#write:}} writes a temporary file in the same folder and renames it over the target in one step of the system; a write cut before the rename deletes its temporary file. {{gtMethod:GtLAtomicFile>>#writeExclusively:}} creates the file only when it does not exist, so of two writers exactly one creates it, and answers false otherwise. {{gtMethod:GtLAtomicFile>>#append:}} adds bytes at the end in one write, so the lines of two writers never land inside each other, and adds them again to the file now at the path when another writer renamed the file away meanwhile (a journal rotation). Each of these is an extension of the file store: system calls on a disk, and the same guarantees within the image on a memory file system.

I work below the host's gate ({{gtMethod:GtLHost>>#change:do:}}): a read-only host does not refuse me, so code that may only read does not use me directly. I note each replace and exclusive create in the record of the step that runs ({{gtClass:GtLCurrentStepTrace}}).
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
	"theBytes at the end of the file in one write of the system (the store's gtlAppend:to:), so the lines of two writers, of two images too, never land at one offset or inside each other. They are in the file at my path once I return: when another writer renamed the file away while this one wrote (a journal rotation sets the current file aside, then removes it), they are appended again to the file now at the path, at most three times in all. A reader of both files reads them twice, so a reader of lines reads a repeated line once (GtLJournalParser>>#linesOf:noting:). The file is created when it does not exist; its folder never is."

	3
		timesRepeat: [ (file fileSystem store gtlAppend: theBytes to: file) ifTrue: [ ^ self ] ].
	self
		error: 'the file was renamed away during each of three appends to ' , file fullName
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

{ #category : 'writing' }
GtLAtomicFile >> replaceWith: aTemporary [
	file fileSystem store gtlReplace: file with: aTemporary.
	GtLCurrentStepTrace value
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
		ifTrue: [ GtLCurrentStepTrace value
				ifNotNil: [ :aRecord | aRecord changedFile: file by: #created ] ].
	^ aCreated
]
