Extension { #name : 'MemoryStore' }

{ #category : '*Gt4Llm-Host' }
MemoryStore >> gtlAppend: theBytes to: aFile [
	"The move to the end and the write are one step: appends of this image to memory files run one at a time (GtLAtomicFile class>>#memoryAppendMutex). A missing file is created; its folder is not. Answers true, as a disk store answers when the file is still at its path: only this image renames a memory file, and the examples of a rename during an append use a disk."

	GtLAtomicFile memoryAppendMutex
		critical: [ aFile
				binaryWriteStreamDo: [ :aStream | 
					aStream
						setToEnd;
						nextPutAll: theBytes ] ].
	^ true
]

{ #category : '*Gt4Llm-Host' }
MemoryStore >> gtlCreate: aFile exclusivelyFrom: aTemporary [
	"One process owns a memory file system: the check and the rename cannot interleave."

	aFile exists
		ifTrue: [ aTemporary ensureDelete.
			^ false ].
	aTemporary renameTo: aFile basename.
	^ true
]

{ #category : '*Gt4Llm-Host' }
MemoryStore >> gtlCreateDirectoryExclusively: aDirectory [
	"One process owns a memory file system: the check and the create cannot interleave."

	aDirectory exists ifTrue: [ ^ false ].
	aDirectory createDirectory.
	^ true
]

{ #category : '*Gt4Llm-Host' }
MemoryStore >> gtlEnsurePrivateDirectory: aPath [
	"A memory file system has no accounts."

	self ensureCreateDirectory: aPath
]

{ #category : '*Gt4Llm-Host' }
MemoryStore >> gtlIsSameFile: aPath as: anotherPath [
	"A memory file system has no links and one spelling of a path."

	^ aPath = anotherPath
]

{ #category : '*Gt4Llm-Host' }
MemoryStore >> gtlMakeOwnerOnly: aPath [
	"A memory file has no modes."

	
]

{ #category : '*Gt4Llm-Host' }
MemoryStore >> gtlRealPathOf: aPath [
	"A memory file system has no links."

	^ aPath
]

{ #category : '*Gt4Llm-Host' }
MemoryStore >> gtlReplace: aFile with: aTemporary [
	"One process owns a memory file system: delete, then rename, is the replace."

	aFile ensureDelete.
	aTemporary renameTo: aFile basename
]
