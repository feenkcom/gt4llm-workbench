Extension { #name : 'DiskStore' }

{ #category : '*Gt4Llm-Workbench-Session' }
DiskStore >> gtlCreate: aFile exclusivelyFrom: aTemporary [
	"link(2) fails when the target exists: of two writers exactly one creates the file."

	| isCreated |
	isCreated := (self gtlLink: aTemporary fullName to: aFile fullName) = 0.
	File deleteFile: aTemporary fullName.
	^ isCreated
]

{ #category : '*Gt4Llm-Workbench-Session' }
DiskStore >> gtlLink: anExistingPath to: aNewPath [
	^ self
		ffiCall: #(int link #(String anExistingPath #, String aNewPath))
		library: LibC
]

{ #category : '*Gt4Llm-Workbench-Session' }
DiskStore >> gtlReplace: aFile with: aTemporary [
	"rename(2) replaces the target atomically."

	File rename: aTemporary fullName to: aFile fullName
]
