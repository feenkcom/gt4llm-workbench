"
I am one shared download in the workbench's downloads/ folder, keyed by its versioned file name, downloaded once with curl and then never changed. One owner downloads under a GtLSingleFlight on <name>.lock while the others wait and check again. The owner downloads to its own <name>.part-<token>, verifies it against the published .sha256 (a missing checksum is a warning, a cancel stays a cancel) and only then renames it: whoever sees the name sees a verified file.
"
Class {
	#name : 'GtLCachedDownload',
	#superclass : 'Object',
	#instVars : [
		'url',
		'file'
	],
	#category : 'Gt4Llm-Workbench-Image',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Image'
}

{ #category : 'instance creation' }
GtLCachedDownload class >> url: aUrl file: aFile [
	^ self new setUrl: aUrl file: aFile
]

{ #category : 'private' }
GtLCachedDownload >> downloadFor: aWorkSession owner: anOwner step: aStep [
	| aPart |
	aPart := self partFileOf: anOwner.
	aWorkSession environment downloader
		download: url
		to: aPart
		step: aStep.
	self
		verify: aPart
		for: aWorkSession
		step: aStep.
	aPart fileSystem rename: aPart to: file.
	aStep
		progress: file size
		of: file size
		unit: #bytes
]

{ #category : 'downloading' }
GtLCachedDownload >> ensureFor: aWorkSession step: aStep [
	"Each owner writes its own temp file; the file appears under its name only once verified."

	| aFlight |
	aFlight := (GtLSingleFlight
			lock: self lock
			in: aWorkSession workbench
			subject: 'download of ' , file basename)
			onStale: [ :theOwner | 
				(theOwner at: 'token' ifAbsent: [ nil ]) isString
					ifTrue: [ (self partFileOf: theOwner) ensureDelete ] ];
			yourself.
	(aFlight
		run: [ [ self
				downloadFor: aWorkSession
				owner: aFlight owner
				step: aStep ] ensure: [ (self partFileOf: aFlight owner) ensureDelete ] ]
		unless: [ file exists ]
		step: aStep
		timeout: GtLDownloader downloadTimeout) ifFalse: [ aStep message: 'cached ' , file fullName ]
]

{ #category : 'accessing' }
GtLCachedDownload >> file [
	^ file
]

{ #category : 'accessing' }
GtLCachedDownload >> lock [
	^ GtLOwnedLock on: file parent / (file basename , '.lock')
]

{ #category : 'private' }
GtLCachedDownload >> partFileOf: anOwner [
	"One temp file per owner: two owners never write the same file."

	^ file parent / (file basename , '.part-' , (anOwner at: 'token'))
]

{ #category : 'printing' }
GtLCachedDownload >> printOn: aStream [
	aStream
		nextPutAll: file basename;
		nextPutAll: ' from ';
		nextPutAll: url
]

{ #category : 'initialization' }
GtLCachedDownload >> setUrl: aUrl file: aFile [
	url := aUrl.
	file := aFile
]

{ #category : 'accessing' }
GtLCachedDownload >> url [
	^ url
]

{ #category : 'downloading' }
GtLCachedDownload >> verify: aPart for: aWorkSession step: aStep [
	"A missing published checksum is a warning; a cancel is never one (GtLOperationCancelled is an Error)."

	| aChecksumFile anExpected anActual |
	aChecksumFile := file parent / (file basename , '.sha256').
	[ aWorkSession environment downloader
		download: url , '.sha256'
		to: aChecksumFile
		step: aStep ]
		on: Error - GtLOperationCancelled
		do: [ :anError | ^ aStep message: 'warning: no published checksum (' , anError messageText , ')' ].
	anExpected := (aChecksumFile contents substrings: ' ') first trimBoth.
	anActual := aWorkSession environment processRunner sha256Of: aPart.
	anExpected = anActual
		ifFalse: [ aPart ensureDelete.
			self error: 'checksum mismatch for ' , file basename ].
	aStep message: 'sha256 ' , (anActual first: 12) , ' verified'
]
