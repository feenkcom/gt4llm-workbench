Extension { #name : 'DiskStore' }

{ #category : '*Gt4Llm-Workbench' }
DiskStore >> gtlCopyLink: aSourcePath to: aTargetPath [
	(self
		gtlSymlink: (self gtlLinkTargetOf: aSourcePath)
		at: (self stringFromPath: aTargetPath)) = 0
		ifFalse: [ self error: 'could not copy the link ' , (self stringFromPath: aSourcePath) ]
]

{ #category : '*Gt4Llm-Workbench' }
DiskStore >> gtlCopyPermissionsFrom: aSourcePath to: aTargetPath [
	self
		file: aTargetPath
		posixPermissions: (self permissions: aSourcePath) posixPermission
]

{ #category : '*Gt4Llm-Workbench' }
DiskStore >> gtlCreateDirectoryExclusively: aDirectory [
	"mkdir(2) fails when the directory exists: two processes never both create it."

	^ (self gtlMkdir: aDirectory fullName) = 0
]

{ #category : '*Gt4Llm-Workbench' }
DiskStore >> gtlIsRegularFile: aPath [
	^ File modeIsRegular: (File modeOf: (self stringFromPath: aPath))
]

{ #category : '*Gt4Llm-Workbench' }
DiskStore >> gtlLinkTargetOf: aPath [
	| aBuffer aSize |
	aBuffer := ByteArray new: 4096.
	aSize := self
			gtlReadLink: (self stringFromPath: aPath)
			into: aBuffer
			size: aBuffer size.
	aSize < 0
		ifTrue: [ ^ self error: 'could not read the link ' , (self stringFromPath: aPath) ].
	^ (aBuffer first: aSize) utf8Decoded
]

{ #category : '*Gt4Llm-Workbench' }
DiskStore >> gtlMakeExecutable: aPath [
	self file: aPath posixPermissions: 8r755
]

{ #category : '*Gt4Llm-Workbench' }
DiskStore >> gtlMakeOwnerOnly: aPath [
	self
		file: aPath
		posixPermissions: ((self isDirectory: aPath) ifTrue: [ 8r700 ] ifFalse: [ 8r600 ])
]

{ #category : '*Gt4Llm-Workbench' }
DiskStore >> gtlMkdir: aPathString [
	^ self ffiCall: #(int mkdir #(String aPathString #, int 8r755)) library: LibC
]

{ #category : '*Gt4Llm-Workbench' }
DiskStore >> gtlReadLink: aPathString into: aBuffer size: aSize [
	^ self
		ffiCall: #(long readlink #(String aPathString #, ByteArray aBuffer #, size_t aSize))
		library: LibC
]

{ #category : '*Gt4Llm-Workbench' }
DiskStore >> gtlRealPath: aPathString into: aBuffer [
	^ self
		ffiCall: #(void #* realpath #(String aPathString #, ByteArray aBuffer))
		library: LibC
]

{ #category : '*Gt4Llm-Workbench' }
DiskStore >> gtlRealPathOf: aPath [
	"The path with every link resolved, or the path itself when it does not exist."

	| aBuffer |
	aBuffer := ByteArray new: 1024.
	(self gtlRealPath: (self stringFromPath: aPath) into: aBuffer) isNull
		ifTrue: [ ^ aPath ].
	^ self pathFromString: (aBuffer copyUpTo: 0) utf8Decoded
]

{ #category : '*Gt4Llm-Workbench' }
DiskStore >> gtlSymlink: aTargetString at: aLinkString [
	^ self
		ffiCall: #(int symlink #(String aTargetString #, String aLinkString))
		library: LibC
]
