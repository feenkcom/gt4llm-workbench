"
I am the files service of macOS, and the base of Linux's where it does not differ.

My commands use the macOS tools: ditto unpacks a release keeping the modes of its files, cp -c clones a tree on APFS without copying its blocks and copies where it cannot, curl downloads and fails on an HTTP error, ln -s links and chmod makes a file executable. du measures a folder and df tells the free space, both run as reading tools. {{gtClass:GtLLinuxFiles}} changes the tools that differ on Linux.
"
Class {
	#name : 'GtLPosixFiles',
	#superclass : 'GtLFileService',
	#category : 'Gt4Llm-Host-Files',
	#package : 'Gt4Llm-Host',
	#tag : 'Files'
}

{ #category : 'commands' }
GtLPosixFiles >> apparentSizeCommandOf: aDirectory [
	"The command that prints the kilobytes of the files under aDirectory, not of the blocks they use (a clone shares its blocks)."

	^ GtLCommand
		executable: '/usr/bin/du'
		arguments: {'-s'.
				'-k'.
				'-A'.
				self nativePathOf: aDirectory}
]

{ #category : 'reading' }
GtLPosixFiles >> bytesIn: aFile [
	"A folder's apparent size through du, a reading tool that reads a tree of a hundred thousand files in a second or two while the image goes on (query:timeout:), in kilobytes, so a folder counts up to a kilobyte per file more; a file, a link or a missing path, or a folder du cannot read within a minute, is read in the image."

	| aCommand aResult theWords |
	(aFile isSymlink not and: [ aFile isDirectory ])
		ifFalse: [ ^ super bytesIn: aFile ].
	aCommand := self apparentSizeCommandOf: aFile.
	(self hasTool: aCommand executable) ifFalse: [ ^ super bytesIn: aFile ].
	aResult := self host processes query: aCommand timeout: 1 minute.
	theWords := aResult ifNil: [ #() ] ifNotNil: [ aResult output substrings ].
	^ (theWords notEmpty and: [ theWords first isAllDigits ])
		ifTrue: [ theWords first asNumber * 1024 ]
		ifFalse: [ super bytesIn: aFile ]
]

{ #category : 'commands' }
GtLPosixFiles >> cloneCommandOfEntries: theFiles into: aFolder [
	^ GtLCommand
		executable: '/bin/cp'
		arguments: {'-c'.
				'-R'} , (theFiles collect: [ :each | self nativePathOf: each ]) asArray
				, {self nativePathOf: aFolder}
]

{ #category : 'commands' }
GtLPosixFiles >> diskUsageCommandOf: aDirectory [
	^ GtLCommand
		executable: '/usr/bin/du'
		arguments: {'-sk'.
				(self nativePathOf: aDirectory)}
]

{ #category : 'commands' }
GtLPosixFiles >> downloadCommandOf: aUrl to: aFile [
	"curl follows redirects and fails on an HTTP error, silently."

	^ GtLCommand
		executable: '/usr/bin/curl'
		arguments: {'-L'.
				'--fail'.
				'-s'.
				'-o'.
				(self nativePathOf: aFile).
				aUrl}
]

{ #category : 'reading' }
GtLPosixFiles >> freeBytesAt: aDirectory [
	| anExistingDirectory aResult |
	anExistingDirectory := aDirectory.
	[ anExistingDirectory exists ]
		whileFalse: [ anExistingDirectory := anExistingDirectory parent ].
	aResult := self host processes
			query: (GtLCommand
					executable: '/bin/df'
					arguments: {'-k'.
							(self nativePathOf: anExistingDirectory)}).
	^ (aResult output lines last substrings at: 4) asNumber * 1024
]

{ #category : 'testing' }
GtLPosixFiles >> hasTool: aPath [
	"Whether the system has the program at aPath: a fallback is chosen when a distribution does not install it."

	^ self host hasProgram: aPath
]

{ #category : 'commands' }
GtLPosixFiles >> linkCommandOf: aLink to: aTarget [
	"A symbolic link."

	^ GtLCommand
		executable: '/bin/ln'
		arguments: {'-s'.
				(self nativePathOf: aTarget).
				(self nativePathOf: aLink)}
]

{ #category : 'commands' }
GtLPosixFiles >> makeExecutableCommandOf: aFile [
	^ GtLCommand
		executable: '/bin/chmod'
		arguments: {'+x'.
				(self nativePathOf: aFile)}
]

{ #category : 'commands' }
GtLPosixFiles >> unpackCommandOf: anArchive into: aFolder [
	^ GtLCommand
		executable: '/usr/bin/ditto'
		arguments: {'-x'.
				'-k'.
				(self nativePathOf: anArchive).
				(self nativePathOf: aFolder)}
]
