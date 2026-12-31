"
I am the files service of a host: what the system tells about files, and the commands that change whole trees of files.

I answer real and native paths ({{gtMethod:GtLFileService>>#realPathOf:}}, {{gtMethod:GtLFileService>>#nativePathOf:}}), whether two paths name one file, the target of a link, the sha256 of a file, computed in the image ({{gtMethod:GtLFileService>>#sha256Of:}}), the bytes of a tree ({{gtMethod:GtLFileService>>#bytesIn:}}) and the free space of a volume. The changes of trees are commands, values ({{gtClass:GtLCommand}}) that a step runs through the host's processes service, so a plan can show them before they run: unpack an archive ({{gtMethod:GtLFileService>>#unpackCommandOf:into:}}), clone entries into a folder ({{gtMethod:GtLFileService>>#cloneCommandOfEntries:into:}}), download a file, make a link, make a file executable, measure a folder.

Here paths, checksums and sizes are read in the image, and the free space and every command refuse with the host's reason, as on a system that has not built them; {{gtClass:GtLPosixFiles}} and {{gtClass:GtLLinuxFiles}} use the system's tools. Changes of a single file are no commands: {{gtClass:GtLAtomicFile}}, {{gtClass:GtLLockFile}} and {{gtClass:GtLSafeDeletion}} make them through the file store's own extensions (rename, exclusive create, append), and a host's simple changes use them ({{gtMethod:GtLHost>>#write:to:}}).
"
Class {
	#name : 'GtLFileService',
	#superclass : 'GtLHostService',
	#category : 'Gt4Llm-Host-Files',
	#package : 'Gt4Llm-Host',
	#tag : 'Files'
}

{ #category : 'accessing' }
GtLFileService class >> sha256ChunkSize [
	^ 1024 * 1024
]

{ #category : 'reading' }
GtLFileService >> bytesIn: aFile [
	"The bytes of the files of a file or of a folder tree, read in the image: where the system has no tool for it (slower than one for a large tree). A link counts nothing and is never followed, a missing file counts nothing."

	aFile isSymlink ifTrue: [ ^ 0 ].
	aFile isDirectory
		ifTrue: [ ^ aFile children inject: 0 into: [ :aSum :each | aSum + (self bytesIn: each) ] ].
	^ aFile isFile ifTrue: [ aFile size ] ifFalse: [ 0 ]
]

{ #category : 'commands' }
GtLFileService >> cloneCommandOfEntries: theFiles into: aFolder [
	"The command that clones each of theFiles (files or trees) into the existing aFolder, under its own name, without copying blocks where the file system can; it fails where it cannot."

	^ self refused: #cloneTree
]

{ #category : 'commands' }
GtLFileService >> diskUsageCommandOf: aDirectory [
	"The command that prints the kilobytes under aDirectory."

	^ self refused: #runCommand
]

{ #category : 'commands' }
GtLFileService >> downloadCommandOf: aUrl to: aFile [
	"The command that downloads aUrl into aFile, failing on an HTTP error."

	^ self refused: #downloadFile
]

{ #category : 'reading' }
GtLFileService >> freeBytesAt: aDirectory [
	"The free bytes of the volume of aDirectory, or of its nearest existing parent."

	^ self refused: #runCommand
]

{ #category : 'reading' }
GtLFileService >> is: aFile theSameFileAs: anotherFile [
	"Whether both name one file or folder of the disk, whatever the spelling of their paths (links, Unicode normalization)."

	^ aFile fileSystem store gtlIsSameFile: aFile path as: anotherFile path
]

{ #category : 'commands' }
GtLFileService >> linkCommandOf: aLink to: aTarget [
	"The command that makes aLink a link to aTarget, of the kind a user without administrator rights can make."

	^ self refused: #linkFile
]

{ #category : 'paths' }
GtLFileService >> linkTargetOf: aLink [
	"The file a symbolic link names, relative names resolved from the link's folder."

	^ aLink parent resolve: (aLink fileSystem store gtlLinkTargetOf: aLink path)
]

{ #category : 'commands' }
GtLFileService >> makeExecutableCommandOf: aFile [
	^ self refused: #runCommand
]

{ #category : 'paths' }
GtLFileService >> nativePathOf: aFile [
	"The path as the system writes it into a script, a command or an agent file: the full name of the system's own file reference."

	^ aFile fullName
]

{ #category : 'reading' }
GtLFileService >> realPathOf: aFile [
	"The real target, all links resolved; the path itself when it cannot be resolved."

	^ aFile fileSystem referenceTo: (aFile fileSystem store gtlRealPathOf: aFile path)
]

{ #category : 'commands' }
GtLFileService >> redirectCommandOf: aUrl [
	"The command that prints where aUrl redirects to, without following it (redirectOf:)."

	^ self refused: #downloadFile
]

{ #category : 'reading' }
GtLFileService >> redirectOf: aResult [
	"Where the redirect command's result aResult says its URL redirects to, empty when it does not; an error that says why when the command failed."

	^ self refused: #downloadFile
]

{ #category : 'reading' }
GtLFileService >> sha256Of: aFile [
	"The SHA-256 of the file as hex, computed in the image by GT's OpenSSL binding (LcEvpSHA256), 1 MB at a time: the same on every system, with no tool to install. Refused for anything but a regular file (a folder's reads answer no bytes and never reach its end); a read that answers no bytes ends the file."

	| aDigest aBuffer |
	aFile isFile
		ifFalse: [ ^ self error: aFile fullName , ' is not a regular file: it has no sha256' ].
	aDigest := LcEvpSHA256 new.
	aDigest digestInit.
	aBuffer := ByteArray new: self class sha256ChunkSize.
	aFile
		binaryReadStreamDo: [ :aStream | 
			| aCount |
			aCount := nil.
			[ aCount = 0 or: [ aStream atEnd ] ]
				whileFalse: [ aCount := aStream
							readInto: aBuffer
							startingAt: 1
							count: aBuffer size.
					aCount > 0
						ifTrue: [ aDigest
								digestUpdate: (aCount = aBuffer size
										ifTrue: [ aBuffer ]
										ifFalse: [ aBuffer copyFrom: 1 to: aCount ]) ] ] ].
	^ aDigest digestFinal hex
]

{ #category : 'commands' }
GtLFileService >> unpackCommandOf: anArchive into: aFolder [
	"The command that unpacks a zip archive into aFolder, keeping the modes of its files."

	^ self refused: #unpackArchive
]
