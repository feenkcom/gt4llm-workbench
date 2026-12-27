"
I am the files service of a host: what the system tells about files, and the commands that change whole trees of files.

I answer real and native paths ({{gtMethod:GtLFileService>>#realPathOf:}}, {{gtMethod:GtLFileService>>#nativePathOf:}}), whether two paths name one file, the target of a link, a checksum ({{gtMethod:GtLFileService>>#sha256Of:}}), the bytes of a tree ({{gtMethod:GtLFileService>>#bytesIn:}}) and the free space of a volume. The changes of trees are commands, values ({{gtClass:GtLCommand}}) that a step runs through the host's processes service, so a plan can show them before they run: unpack an archive ({{gtMethod:GtLFileService>>#unpackCommandOf:into:}}), clone a tree ({{gtMethod:GtLFileService>>#cloneCommandOf:to:}}), download a file, make a link, make a file executable, measure a folder.

Here paths, checksums and sizes are read in the image, and the free space and every command refuse with the host's reason, as on a system that has not built them; {{gtClass:GtLPosixFiles}} and {{gtClass:GtLLinuxFiles}} use the system's tools. Changes of a single file are no commands: {{gtClass:GtLAtomicFile}}, {{gtClass:GtLOwnedLock}} and {{gtClass:GtLSafeDeletion}} make them through the file store's own extensions (rename, exclusive create, append), and a host's simple changes use them ({{gtMethod:GtLHost>>#write:to:}}).
"
Class {
	#name : 'GtLFileService',
	#superclass : 'GtLHostService',
	#category : 'Gt4Llm-Host-Files',
	#package : 'Gt4Llm-Host',
	#tag : 'Files'
}

{ #category : 'reading' }
GtLFileService >> bytesIn: aFile [
	"The bytes of the files of a file or of a folder tree, read in the image: where the system has no tool for it (slower than one for a large tree). A link counts nothing and is never followed, a missing file counts nothing."

	aFile isSymlink ifTrue: [ ^ 0 ].
	aFile isDirectory
		ifTrue: [ ^ aFile children inject: 0 into: [ :aSum :each | aSum + (self bytesIn: each) ] ].
	^ aFile isFile ifTrue: [ aFile size ] ifFalse: [ 0 ]
]

{ #category : 'commands' }
GtLFileService >> cloneCommandOf: aSource to: aTarget [
	"The command that clones a tree without copying its blocks where the file system can; it fails where it cannot, and the copy then copies."

	^ self refused: #cloneTree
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

{ #category : 'reading' }
GtLFileService >> sha256Of: aFile [
	"The SHA-256 of the file, as hex, read in the image in blocks and closed after: where the system has no tool for it (slower than a tool for a release zip)."

	^ aFile binaryReadStreamDo: [ :aStream | (SHA256 new hashStream: aStream) hex ]
]

{ #category : 'commands' }
GtLFileService >> unpackCommandOf: anArchive into: aFolder [
	"The command that unpacks a zip archive into aFolder, keeping the modes of its files."

	^ self refused: #unpackArchive
]
