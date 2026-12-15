Extension { #name : 'MemoryStore' }

{ #category : '*Gt4Llm-Workbench' }
MemoryStore >> gtlCopyPermissionsFrom: aSourcePath to: aTargetPath [
	"A memory file has no modes."

	
]

{ #category : '*Gt4Llm-Workbench' }
MemoryStore >> gtlCreateDirectoryExclusively: aDirectory [
	"One process owns a memory file system: the check and the create cannot interleave."

	aDirectory exists ifTrue: [ ^ false ].
	aDirectory createDirectory.
	^ true
]

{ #category : '*Gt4Llm-Workbench' }
MemoryStore >> gtlIsRegularFile: aPath [
	^ self isFile: aPath
]

{ #category : '*Gt4Llm-Workbench' }
MemoryStore >> gtlMakeExecutable: aPath [
	"A memory file has no modes: it is always executable."

	
]

{ #category : '*Gt4Llm-Workbench' }
MemoryStore >> gtlMakeOwnerOnly: aPath [
	"A memory file has no modes."

	
]

{ #category : '*Gt4Llm-Workbench' }
MemoryStore >> gtlRealPathOf: aPath [
	"A memory file system has no links."

	^ aPath
]
