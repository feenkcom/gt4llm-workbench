Extension { #name : 'MemoryStore' }

{ #category : '*Gt4Llm-Workbench-Session' }
MemoryStore >> gtlCreate: aFile exclusivelyFrom: aTemporary [
	"One process owns a memory file system: the check and the rename cannot interleave."

	aFile exists
		ifTrue: [ aTemporary ensureDelete.
			^ false ].
	aTemporary renameTo: aFile basename.
	^ true
]

{ #category : '*Gt4Llm-Workbench-Session' }
MemoryStore >> gtlReplace: aFile with: aTemporary [
	"One process owns a memory file system: delete, then rename, is the replace."

	aFile ensureDelete.
	aTemporary renameTo: aFile basename
]
