"
I am the files service of Linux.

Where a distribution may lack a tool I take a fallback, and without one I say what to install: bsdtar unpacks a release, else unzip (both keep the Unix modes a release zip stores), and curl downloads, else wget. cp --reflink=auto clones where the file system can and copies where it cannot, du --apparent-size measures a folder, and sha256sum hashes a download, else the image does. The rest is {{gtClass:GtLPosixFiles}}.
"
Class {
	#name : 'GtLLinuxFiles',
	#superclass : 'GtLPosixFiles',
	#category : 'Gt4Llm-Host-Files',
	#package : 'Gt4Llm-Host',
	#tag : 'Files'
}

{ #category : 'commands' }
GtLLinuxFiles >> apparentSizeCommandOf: aDirectory [
	^ GtLCommand
		executable: '/usr/bin/du'
		arguments: {'-s'.
				'-k'.
				'--apparent-size'.
				self nativePathOf: aDirectory}
]

{ #category : 'commands' }
GtLLinuxFiles >> cloneCommandOf: aSource to: aTarget [
	^ GtLCommand
		executable: '/bin/cp'
		arguments: {'--reflink=auto'.
				'-R'.
				(self nativePathOf: aSource).
				(self nativePathOf: aTarget)}
]

{ #category : 'commands' }
GtLLinuxFiles >> cloneCommandOfEntries: theFiles into: aFolder [
	^ GtLCommand
		executable: '/bin/cp'
		arguments: {'--reflink=auto'.
				'-R'} , (theFiles collect: [ :each | self nativePathOf: each ]) asArray
				, {self nativePathOf: aFolder}
]

{ #category : 'commands' }
GtLLinuxFiles >> downloadCommandOf: aUrl to: aFile [
	"curl where it is installed (not on every minimal Debian or Ubuntu), else wget; without either, an error that says what to install."

	(self hasTool: '/usr/bin/curl')
		ifTrue: [ ^ super downloadCommandOf: aUrl to: aFile ].
	(self hasTool: '/usr/bin/wget')
		ifFalse: [ ^ self
				error: 'Downloading on Linux needs curl or wget: install one of them (the package curl or wget)' ].
	^ GtLCommand
		executable: '/usr/bin/wget'
		arguments: {'-q'.
				'-O'.
				self nativePathOf: aFile.
				aUrl}
]

{ #category : 'commands' }
GtLLinuxFiles >> sha256CommandOf: aFile [
	^ GtLCommand
		executable: '/usr/bin/sha256sum'
		arguments: {(self nativePathOf: aFile)}
]

{ #category : 'commands' }
GtLLinuxFiles >> unpackCommandOf: anArchive into: aFolder [
	"bsdtar where it is installed (not by default on Debian and Ubuntu), else unzip; without either, an error that says what to install."

	(self hasTool: '/usr/bin/bsdtar')
		ifFalse: [ (self hasTool: '/usr/bin/unzip')
				ifFalse: [ ^ self error: 'Unpacking an archive on Linux needs bsdtar or unzip: install one of them (the package libarchive-tools or unzip)' ].
			^ GtLCommand
				executable: '/usr/bin/unzip'
				arguments: {'-q'.
						'-o'.
						(self nativePathOf: anArchive).
						'-d'.
						(self nativePathOf: aFolder)} ].
	^ GtLCommand
		executable: '/usr/bin/bsdtar'
		arguments: {'-xf'.
				(self nativePathOf: anArchive).
				'-C'.
				(self nativePathOf: aFolder)}
]
