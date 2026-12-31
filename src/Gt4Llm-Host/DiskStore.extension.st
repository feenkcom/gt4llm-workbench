Extension { #name : 'DiskStore' }

{ #category : '*Gt4Llm-Host' }
DiskStore >> gtlAppend: theBytes to: aFile [
	"open(2) with O_APPEND, then one write(2) of all the bytes: the system moves to the end and writes in one step, so two writers never write at one offset. A short write goes on with the rest, again at the end. The file is opened inside the protected block and closed once it is open, so no error or terminate leaves its descriptor open (gtlOpenToAppend:). Answers whether the bytes are in the file at the path of aFile once they are written: false when another writer renamed or removed the opened file meanwhile (a journal rotation sets the current file aside), so the caller can append them again (GtLAtomicFile>>#append:)."

	| aDescriptor aRest aFailure isAtThePath |
	[ aDescriptor := self gtlOpenToAppend: aFile.
	aDescriptor < 0
		ifTrue: [ aFailure := 'could not open ' , aFile fullName , ' to append to it' ]
		ifFalse: [ aRest := theBytes asByteArray ].
	[ aFailure notNil or: [ aRest isEmpty ] ]
		whileFalse: [ | aWritten |
			aWritten := self
					gtlWrite: aDescriptor
					bytes: aRest
					size: aRest size.
			aWritten > 0
				ifTrue: [ aRest := aRest allButFirst: aWritten ]
				ifFalse: [ aFailure := 'could not append to ' , aFile fullName ] ].
	aFailure
		ifNil: [ isAtThePath := self gtlIsDescriptor: aDescriptor theFileAt: aFile ] ]
		ensure: [ (aDescriptor notNil and: [ aDescriptor >= 0 ])
				ifTrue: [ self gtlClose: aDescriptor ] ].
	aFailure ifNotNil: [ self error: aFailure ].
	^ isAtThePath
]

{ #category : '*Gt4Llm-Host' }
DiskStore >> gtlAppendFlags [
	"O_WRONLY | O_APPEND, whose values differ between macOS and Linux. The host refuses Windows."

	OSPlatform current isMacOS ifTrue: [ ^ 16r0001 | 16r0008 ].
	OSPlatform current isUnix ifTrue: [ ^ 8r1 | 8r2000 ].
	^ self
		error: 'an append in one write of the system is known only on macOS and Linux'
]

{ #category : '*Gt4Llm-Host' }
DiskStore >> gtlClose: aDescriptor [
	^ self ffiCall: #(int close #(int aDescriptor)) library: LibC
]

{ #category : '*Gt4Llm-Host' }
DiskStore >> gtlCreate: aFile exclusivelyFrom: aTemporary [
	"link(2) fails when the target exists: of two writers exactly one creates the file."

	| isCreated |
	isCreated := (self gtlLink: aTemporary fullName to: aFile fullName) = 0.
	File deleteFile: aTemporary fullName.
	^ isCreated
]

{ #category : '*Gt4Llm-Host' }
DiskStore >> gtlCreateDirectoryExclusively: aDirectory [
	"mkdir(2) fails when the directory exists: two processes never both create it."

	^ (self gtlMkdir: aDirectory fullName) = 0
]

{ #category : '*Gt4Llm-Host' }
DiskStore >> gtlCreateEmptyFileExclusively: aFile [
	"An empty temporary file in the folder of aFile, then link(2) to its name: a file another writer created meanwhile is left as it is. The folder is never made: in a missing one the temporary file cannot be created. Answers whether it created aFile."

	| aTemporary |
	aTemporary := aFile parent
			/ ('.' , aFile basename , '.' , UUID new asString36 , '.tmp').
	aTemporary writeStream close.
	^ self gtlCreate: aFile exclusivelyFrom: aTemporary
]

{ #category : '*Gt4Llm-Host' }
DiskStore >> gtlEnsurePrivateDirectory: aPath [
	"aPath as a folder for files with secret values, that no other account can read or change: made when missing, closed to others (0700), and every folder of its real path owned by this account or by root (gtlIsOwner:trustedBy:unmapped:mayBelongToRoot: tells, also in a sandbox that hides root) and writable by no other account, unless it is sticky (as /tmp, where only an entry's owner may rename or remove it). Signals otherwise, for example when another account made a folder of that name in a shared temporary folder first: then nothing is written there."

	| aUserId anUnmappedId theFoldersOfRoot |
	self ensureCreateDirectory: aPath.
	self gtlMakeOwnerOnly: aPath.
	aUserId := self gtlUserId.
	anUnmappedId := self gtlUnmappedUserId.
	theFoldersOfRoot := self gtlFoldersThatMayBelongToRoot.
	(self gtlRealPathOf: aPath) withParents reverse
		do: [ :each | 
			| aMode |
			aMode := File modeOf: (self stringFromPath: each).
			(self
				gtlIsOwner: (self uidOf: each)
				trustedBy: aUserId
				unmapped: anUnmappedId
				mayBelongToRoot: (theFoldersOfRoot includes: each))
				ifFalse: [ ^ self
						error: (self stringFromPath: each)
								, ' belongs to another account: no secret is written below it' ].
			((aMode bitAnd: 8r022) ~= 0 and: [ (aMode bitAnd: 8r1000) = 0 ])
				ifTrue: [ ^ self
						error: (self stringFromPath: each)
								, ' may be changed by other accounts: no secret is written below it' ] ]
]

{ #category : '*Gt4Llm-Host' }
DiskStore >> gtlFoldersThatMayBelongToRoot [
	"The system's temporary folder, under which the private folders are (GtLWorkbenchSystem>>#privateDirectory), and the folders above it, by their real paths: in a sandbox that hides root these are the folders that read with the uid of the unmapped accounts because root owns them."

	^ (self gtlRealPathOf: FileLocator temp asFileReference path) withParents
]

{ #category : '*Gt4Llm-Host' }
DiskStore >> gtlIsDescriptor: aDescriptor theFileAt: aFile [
	"Whether the open file of aDescriptor is the file at the path of aFile now: the same inode. The open file is read through /dev/fd (macOS and Linux), which reads it also once it was renamed or removed; there its device reads otherwise on macOS, its inode does not. While the descriptor is open its inode belongs to no other file. False when no file is at the path; true when /dev/fd cannot be read, since nothing tells otherwise."

	| anOpenInode |
	anOpenInode := [ File
			fileAttribute: '/dev/fd/' , aDescriptor printString
			number: 3 ] on: Error do: [ :anError | anError return: nil ].
	anOpenInode ifNil: [ ^ true ].
	^ [ (File fileAttribute: aFile fullName number: 3) = anOpenInode ]
		on: Error
		do: [ :anError | anError return: false ]
]

{ #category : '*Gt4Llm-Host' }
DiskStore >> gtlIsOwner: anOwner trustedBy: aUserId unmapped: anUnmappedIdOrNil mayBelongToRoot: aBoolean [
	"Whether a folder of anOwner may stand above a file with secret values of aUserId: it belongs to that account or to root. In a user namespace root reads as anUnmappedIdOrNil, and so does every other account without a number there: such an owner is trusted only for a folder that root's may be, aBoolean (gtlFoldersThatMayBelongToRoot), so a folder another account made, in /tmp or in its home, is refused."

	(anOwner = aUserId or: [ anOwner = 0 ]) ifTrue: [ ^ true ].
	^ aBoolean
		and: [ anUnmappedIdOrNil notNil and: [ anOwner = anUnmappedIdOrNil ] ]
]

{ #category : '*Gt4Llm-Host' }
DiskStore >> gtlIsSameFile: aPath as: anotherPath [
	"The same device and inode: one file, whatever the spelling of the two paths. False when either does not exist."

	| aString anotherString |
	aString := self stringFromPath: aPath.
	anotherString := self stringFromPath: anotherPath.
	^ [ (File fileAttribute: aString number: 3)
		= (File fileAttribute: anotherString number: 3)
		and: [ (File fileAttribute: aString number: 4)
				= (File fileAttribute: anotherString number: 4) ] ]
		on: Error
		do: [ :anError | anError return: false ]
]

{ #category : '*Gt4Llm-Host' }
DiskStore >> gtlLink: anExistingPath to: aNewPath [
	^ self
		ffiCall: #(int link #(String anExistingPath #, String aNewPath))
		library: LibC
]

{ #category : '*Gt4Llm-Host' }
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

{ #category : '*Gt4Llm-Host' }
DiskStore >> gtlMakeOwnerOnly: aPath [
	self
		file: aPath
		posixPermissions: ((self isDirectory: aPath) ifTrue: [ 8r700 ] ifFalse: [ 8r600 ])
]

{ #category : '*Gt4Llm-Host' }
DiskStore >> gtlMkdir: aPathString [
	^ self ffiCall: #(int mkdir #(String aPathString #, int 8r755)) library: LibC
]

{ #category : '*Gt4Llm-Host' }
DiskStore >> gtlOpen: aPathString flags: anInteger [
	^ self
		ffiCall: #(int open #(String aPathString #, int anInteger))
		library: LibC
]

{ #category : '*Gt4Llm-Host' }
DiskStore >> gtlOpenToAppend: aFile [
	"The descriptor of aFile opened to append, negative when it cannot be opened. A missing file is created first, exclusively and in its folder only (gtlCreateEmptyFileExclusively:), so a file another writer created meanwhile keeps its lines; O_CREAT is not used, since the mode it takes is a variadic argument of open(2). A file that goes missing between the check and the open (another image's rotation moved it away) is created and opened once more."

	| aDescriptor |
	aFile exists ifFalse: [ self gtlCreateEmptyFileExclusively: aFile ].
	aDescriptor := self gtlOpen: aFile fullName flags: self gtlAppendFlags.
	(aDescriptor < 0 and: [ aFile exists not ])
		ifTrue: [ self gtlCreateEmptyFileExclusively: aFile.
			aDescriptor := self gtlOpen: aFile fullName flags: self gtlAppendFlags ].
	^ aDescriptor
]

{ #category : '*Gt4Llm-Host' }
DiskStore >> gtlReadLink: aPathString into: aBuffer size: aSize [
	^ self
		ffiCall: #(long readlink #(String aPathString #, ByteArray aBuffer #, size_t aSize))
		library: LibC
]

{ #category : '*Gt4Llm-Host' }
DiskStore >> gtlRealPath: aPathString into: aBuffer [
	^ self
		ffiCall: #(void #* realpath #(String aPathString #, ByteArray aBuffer))
		library: LibC
]

{ #category : '*Gt4Llm-Host' }
DiskStore >> gtlRealPathOf: aPath [
	"The path with every link resolved, or the path itself when it does not exist. The buffer holds PATH_MAX bytes of Linux (4096; macOS has 1024)."

	| aBuffer |
	aBuffer := ByteArray new: 4096.
	(self gtlRealPath: (self stringFromPath: aPath) into: aBuffer) isNull
		ifTrue: [ ^ aPath ].
	^ self pathFromString: (aBuffer copyUpTo: 0) utf8Decoded
]

{ #category : '*Gt4Llm-Host' }
DiskStore >> gtlReplace: aFile with: aTemporary [
	"rename(2) replaces the target atomically. Both paths are encoded as the file plugin reads them (UTF-8), as rename:to: does. The primitive answers nil when the system refuses: the temporary file is then removed and the replace signals, and the target keeps what it held."

	(File
		rename: (File encodePathString: aTemporary fullName)
		to: (File encodePathString: aFile fullName))
		ifNil: [ [ File deleteFile: aTemporary fullName ]
				on: Error
				do: [ :anError | anError return: nil ].
			self error: 'the system refused to replace ' , aFile fullName ]
]

{ #category : '*Gt4Llm-Host' }
DiskStore >> gtlUnmappedUserId [
	"The uid the system shows for an account that has no number in the user namespace of this process, root among them (Linux sandboxes such as bubblewrap, and rootless containers), or nil when every account has its own. Nil too where /proc does not tell, as on macOS. The files of /proc read as empty by their size, so a fixed number of bytes is asked for."

	| aReader |
	aReader := [ :aPathString | 
		aPathString asFileReference
			binaryReadStreamDo: [ :aStream | (aStream next: 4096) asByteArray utf8Decoded ] ].
	^ [ self
		gtlUnmappedUserIdOf: (aReader value: '/proc/self/uid_map')
		overflow: (aReader value: '/proc/sys/kernel/overflowuid') trimBoth asInteger ]
		on: Error
		do: [ :anError | anError return: nil ]
]

{ #category : '*Gt4Llm-Host' }
DiskStore >> gtlUnmappedUserIdOf: aUidMapString overflow: anInteger [
	"The uid that stands for every account without a number in the user namespace of aUidMapString (the text of /proc/self/uid_map), or nil when the map gives every account its own number, as outside a sandbox."

	| theNumbers |
	theNumbers := (aUidMapString
			substrings: String space , String tab , String cr , String lf) asArray.
	^ (theNumbers isEmpty or: [ theNumbers = #('0' '0' '4294967295') ])
		ifTrue: [ nil ]
		ifFalse: [ anInteger ]
]

{ #category : '*Gt4Llm-Host' }
DiskStore >> gtlUserId [
	^ self ffiCall: #(uint32 getuid #()) library: LibC
]

{ #category : '*Gt4Llm-Host' }
DiskStore >> gtlWrite: aDescriptor bytes: aByteArray size: aSize [
	^ self
		ffiCall: #(long write #(int aDescriptor #, ByteArray aByteArray #, size_t aSize))
		library: LibC
]
