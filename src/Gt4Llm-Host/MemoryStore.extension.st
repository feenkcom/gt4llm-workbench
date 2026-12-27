Extension { #name : 'MemoryStore' }

{ #category : '*Gt4Llm-Host' }
MemoryStore >> gtlAppend: theBytes to: aFile [
	"The move to the end and the write are one step: appends of this image to memory files run one at a time (GtLAtomicFile class>>#memoryAppendMutex). A missing file is created; its folder is not."

	GtLAtomicFile memoryAppendMutex
		critical: [ aFile
				binaryWriteStreamDo: [ :aStream | 
					aStream
						setToEnd;
						nextPutAll: theBytes ] ]
]

{ #category : '*Gt4Llm-Host' }
MemoryStore >> gtlCopyPermissionsFrom: aSourcePath to: aTargetPath [
	"A memory file has no modes."

	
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
MemoryStore >> gtlIsRegularFile: aPath [
	^ self isFile: aPath
]

{ #category : '*Gt4Llm-Host' }
MemoryStore >> gtlIsSameFile: aPath as: anotherPath [
	"A memory file system has no links and one spelling of a path."

	^ aPath = anotherPath
]

{ #category : '*Gt4Llm-Host' }
MemoryStore >> gtlMakeExecutable: aPath [
	"A memory file has no modes: it is always executable."

	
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
