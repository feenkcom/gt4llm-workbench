"
I am the files service of Linux.

Where a distribution may lack a tool I take a fallback, and without one I say what to install: bsdtar unpacks a release, else unzip (both keep the Unix modes a release zip stores), and curl downloads, else wget. cp --reflink=auto clones where the file system can and copies where it cannot and du --apparent-size measures a folder. The rest is {{gtClass:GtLPosixFiles}}.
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
		executable: (self host programNamed: 'du' usually: '/usr/bin/du')
		arguments: {'-s'.
				'-k'.
				'--apparent-size'.
				self nativePathOf: aDirectory}
]

{ #category : 'commands' }
GtLLinuxFiles >> cloneCommandOfEntries: theFiles into: aFolder [
	^ GtLCommand
		executable: (self host programNamed: 'cp' usually: '/bin/cp')
		arguments: {'--reflink=auto'.
				'-R'} , (theFiles collect: [ :each | self nativePathOf: each ]) asArray
				, {self nativePathOf: aFolder}
]

{ #category : 'commands' }
GtLLinuxFiles >> downloadCommandOf: aUrl to: aFile [
	"curl or wget, by the one rule (wgetWhereCurlIsMissingFor:)."

	^ (self wgetWhereCurlIsMissingFor: 'Downloading')
		ifNil: [ super downloadCommandOf: aUrl to: aFile ]
		ifNotNil: [ :aWget | 
			GtLCommand
				executable: aWget
				arguments: {'-q'.
						'-O'.
						self nativePathOf: aFile.
						aUrl} ]
]

{ #category : 'commands' }
GtLLinuxFiles >> redirectCommandOf: aUrl [
	"curl or wget, by the one rule (wgetWhereCurlIsMissingFor:); wget prints the response's headers, Location among them, and follows no redirect."

	^ (self wgetWhereCurlIsMissingFor: 'Looking up a redirect')
		ifNil: [ super redirectCommandOf: aUrl ]
		ifNotNil: [ :aWget | 
			GtLCommand
				executable: aWget
				arguments: {'--spider'.
						'--server-response'.
						'--max-redirect=0'.
						'--tries=1'.
						'--timeout=5'.
						aUrl} ]
]

{ #category : 'reading' }
GtLLinuxFiles >> redirectOf: aResult [
	"The result of the program the one rule takes: wget ends with an error exit code when it follows no redirect, so its Location header decides."

	| aLine |
	(self wgetWhereCurlIsMissingFor: 'Looking up a redirect')
		ifNil: [ ^ super redirectOf: aResult ].
	aLine := aResult errorOutput lines , aResult output lines
			detect: [ :each | each trimBoth asLowercase beginsWith: 'location:' ]
			ifNone: [ nil ].
	aLine
		ifNotNil: [ ^ (aLine trimBoth allButFirst: 'location:' size) trimBoth substrings first ].
	aResult isSuccess
		ifFalse: [ ^ self
				error: 'wget ended with exit code ' , aResult exitCode printString , ': '
						, (aResult errorOutput lines
								ifEmpty: [ '' ]
								ifNotEmpty: [ :theLines | theLines last trimBoth ]) ].
	^ ''
]

{ #category : 'commands' }
GtLLinuxFiles >> unpackCommandOf: anArchive into: aFolder [
	"bsdtar where it is installed (not by default on Debian and Ubuntu), else unzip; without either, an error that says what to install."

	| aBsdtar anUnzip |
	aBsdtar := self host programNamed: 'bsdtar' usually: '/usr/bin/bsdtar'.
	(self hasTool: aBsdtar)
		ifFalse: [ anUnzip := self host programNamed: 'unzip' usually: '/usr/bin/unzip'.
			(self hasTool: anUnzip)
				ifFalse: [ ^ self
						error: 'Unpacking an archive on Linux needs bsdtar or unzip: install one of them (the package libarchive-tools or unzip)' ].
			^ GtLCommand
				executable: anUnzip
				arguments: {'-q'.
						'-o'.
						self nativePathOf: anArchive.
						'-d'.
						self nativePathOf: aFolder} ].
	^ GtLCommand
		executable: aBsdtar
		arguments: {'-xf'.
				self nativePathOf: anArchive.
				'-C'.
				self nativePathOf: aFolder}
]

{ #category : 'commands' }
GtLLinuxFiles >> wgetWhereCurlIsMissingFor: aPurpose [
	"The one rule of which program fetches from the network on Linux, for the downloads and the look-up of the latest GT release: nil where curl is installed (not on every minimal Debian or Ubuntu), else wget; without either, an error that says what to install."

	| aWget |
	(self hasTool: (self host programNamed: 'curl' usually: '/usr/bin/curl'))
		ifTrue: [ ^ nil ].
	aWget := self host programNamed: 'wget' usually: '/usr/bin/wget'.
	(self hasTool: aWget)
		ifFalse: [ ^ self
				error: aPurpose
						, ' on Linux needs curl or wget: install one of them (the package curl or wget)' ].
	^ aWget
]
