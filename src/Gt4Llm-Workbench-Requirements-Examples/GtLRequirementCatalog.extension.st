Extension { #name : 'GtLRequirementCatalog' }

{ #category : '*Gt4Llm-Workbench-Requirements-Examples' }
GtLRequirementCatalog class >> namespace: aNamespace fromString: aString [
	"A catalog read from STON text, for examples: it covers no package and has no repository; its data file is a memory file with the text, so a reload reads the same text."

	| aFile |
	aFile := FileSystem memory / 'requirements.ston'.
	aFile writeStreamDo: [ :aStream | aStream nextPutAll: aString ].
	^ (self new
		setNamespace: aNamespace
		title: aNamespace
		packageNames: #()
		dataPath: nil)
		dataFile: aFile;
		load;
		yourself
]
