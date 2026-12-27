"
I am the step that downloads a URL into a file and verifies its sha256, or reuses a file that has it already.

The sha256 is given (sha256), or published beside the URL (checksumUrl, in the format of sha256sum). A published checksum is fetched whole into a part file and only then kept as `<file>.sha256`, so a cut fetch never writes over the one kept; a checksum that cannot be fetched is a warning, and the one kept from before, else none, is used. A file whose sha256 differs is deleted before it is downloaded again.

The download runs as a long command of my step, the files service's download command ({{gtMethod:GtLFileService>>#downloadCommandOf:to:}}), into `<file>.part-<operation id>`, which is renamed to the file only once its sha256 is right, so the file is always whole. While it runs, its progress counts the bytes of the part file, and a process file names the command by pid and start time. The part, exit and process files go when my operation ends without the rename, or when the step's undo stops the command after a cut: that undo is the stop of the owned command ({{gtMethod:GtLOperation>>#own:from:}}), not mine.

One download of a file runs at a time across the runners and the images that share its folder, by a single flight on `<file>.lock` ({{gtClass:GtLSingleFlight}}): an operation that waited finds the file downloaded and downloads nothing. The next owner of the lock stops the command a gone owner left running, only the process its process file names, and deletes what gone owners left ({{gtMethod:GtLDownloadAction>>#deletePartsLeftOf:in:}}). I have no undo of my own: a download is a cache.
"
Class {
	#name : 'GtLDownloadAction',
	#superclass : 'GtLAction',
	#category : 'Gt4Llm-Operations-Images-Installations',
	#package : 'Gt4Llm-Operations-Images',
	#tag : 'Installations'
}

{ #category : 'accessing' }
GtLDownloadAction class >> checksumTimeout [
	^ 5 minutes
]

{ #category : 'accessing' }
GtLDownloadAction class >> downloadTimeout [
	^ 30 minutes
]

{ #category : 'declaring' }
GtLDownloadAction class >> hostIntent [
	^ #downloadFile
]

{ #category : 'declaring' }
GtLDownloadAction class >> jsonType [
	^ 'installation.download'
]

{ #category : 'declaring' }
GtLDownloadAction class >> parameters [
	"sha256: the sha256 the file must have; or checksumUrl: where its checksum is published (the first word of that file), fetched first; with neither, or a checksum that is not published, the file is not verified."

	^ {GtLParameter named: #url kind: #string.
		GtLParameter named: #sha256 kind: #string.
		GtLParameter named: #checksumUrl kind: #string.
		GtLParameter named: #file kind: #location}
]

{ #category : 'instance creation' }
GtLDownloadAction class >> url: aUrl checksumUrl: aChecksumUrl file: aLocation [
	^ self
		with: {#url -> aUrl.
				#checksumUrl -> aChecksumUrl.
				#file -> aLocation} asDictionary
]

{ #category : 'instance creation' }
GtLDownloadAction class >> url: aUrl sha256: aString file: aLocation [
	^ self with: {#url -> aUrl. #sha256 -> aString. #file -> aLocation} asDictionary
]

{ #category : 'running' }
GtLDownloadAction >> checkIn: aStep [
	| aFile anExpected |
	aFile := aStep fileAt: (self at: #file).
	(aStep host exists: aFile) ifFalse: [ ^ GtLCheck needed: 'not downloaded yet' ].
	anExpected := (self expectedSha256Of: aFile in: aStep)
			ifNil: [ ^ GtLCheck satisfied: 'downloaded already; no checksum was published' ].
	^ (aStep host sha256Of: aFile) = anExpected
		ifTrue: [ GtLCheck satisfied: 'downloaded and verified already' ]
		ifFalse: [ GtLCheck needed: 'the file does not have the expected sha256' ]
]

{ #category : 'running' }
GtLDownloadAction >> checksumFileOf: aFile [
	^ aFile parent / (aFile basename , '.sha256')
]

{ #category : 'running' }
GtLDownloadAction >> checksumPartOf: aFile in: aStep [
	^ GtLLocation
		root: (self at: #file) root
		path: (self at: #file) path , '.sha256.part-' , aStep operation id
]

{ #category : 'running' }
GtLDownloadAction >> commandRecordedIn: aProcessFile in: aStep [
	"The identity (pid and start time) a process file holds, or nil when it cannot be read or names no pid."

	| aRecord |
	aRecord := [ aStep host readJson: aProcessFile ]
			on: Error
			do: [ :anError | anError return: nil ].
	(aRecord isDictionary and: [ (aRecord at: 'pid' ifAbsent: [ nil ]) isInteger ])
		ifFalse: [ ^ nil ].
	^ GtLProcessIdentity fromDictionary: aRecord
]

{ #category : 'running' }
GtLDownloadAction >> deletePartsLeftOf: aFile in: aStep [
	"Under the lock of the file, every part, exit, process or checksum part file beside it is of an owner that is gone (a crash, a cut). A command such an owner left running, as the curl of an image that died, would write on: the process its process file names is stopped first, by pid and start time (stopCommandsRecordedIn:of:in:), and what the owners left is listed again once it ended, so the exit file its shell writes as its command is stopped goes too."

	| theLeft |
	theLeft := self leftoversOf: aFile in: aStep.
	theLeft ifEmpty: [ ^ self ].
	self
		stopCommandsRecordedIn: theLeft
		of: aFile
		in: aStep.
	(self leftoversOf: aFile in: aStep)
		do: [ :aName | aStep host deleteTree: aFile parent / aName ]
]

{ #category : 'running' }
GtLDownloadAction >> download: aFile in: aStep [
	"Under the lock of the file. A file that is there failed its check (another sha256): it is deleted first, so it never passes as downloaded once its download failed. The checksum comes first, so the download is verified before it gets its name. Its size is shown while it runs, and whole once it ended. The part, exit and process files of a download that did not get its name go when the operation ends (a cancel, a failure), or with the undo that stops its command (a cut)."

	| aPart anExpected |
	self deletePartsLeftOf: aFile in: aStep.
	(aStep host exists: aFile) ifTrue: [ aStep host deleteTree: aFile ].
	anExpected := self fetchSha256Of: aFile in: aStep.
	aPart := self partFileOf: aFile in: aStep.
	aStep
		addEndAction: [ :anOperation | 
			(aStep host exists: (aStep fileAt: aPart))
				ifTrue: [ aStep host deleteTree: (aStep fileAt: aPart) ] ].
	aStep
		runLongOrFail: (aStep host files
				downloadCommandOf: (self at: #url)
				to: (aStep fileAt: aPart))
		exitCodeFile: (self exitFileOf: aFile in: aStep)
		processFile: (self processFileOf: aFile in: aStep)
		leaving: {aPart}
		timeout: self class downloadTimeout
		progress: [ aStep
				progress: (aStep host bytesIn: (aStep fileAt: aPart))
				of: nil
				unit: #bytes ]
		failure: 'the download of ' , (self at: #url) , ' failed'.
	aStep
		progress: (aStep host bytesIn: (aStep fileAt: aPart))
		of: (aStep host bytesIn: (aStep fileAt: aPart))
		unit: #bytes.
	(anExpected notNil
		and: [ (aStep host sha256Of: (aStep fileAt: aPart)) ~= anExpected ])
		ifTrue: [ aStep host deleteTree: (aStep fileAt: aPart).
			^ aStep failWith: 'the download does not have the expected sha256' ].
	aStep host
		deleteTree: aFile;
		rename: (aStep fileAt: aPart) to: aFile.
	aStep
		decided: (anExpected
				ifNil: [ 'not verified: no checksum was published' ]
				ifNotNil: [ 'verified ' , anExpected ])
]

{ #category : 'running' }
GtLDownloadAction >> exitFileOf: aFile in: aStep [
	"The location of the exit file of my commands: beside the file, named after my operation."

	^ GtLLocation
		root: (self at: #file) root
		path: (self at: #file) path , '.exit-' , aStep operation id
]

{ #category : 'running' }
GtLDownloadAction >> expectedSha256Of: aFile in: aStep [
	"My sha256, else the published checksum kept beside the file, else nil."

	| aChecksumFile |
	(self at: #sha256) ifNotNil: [ :aSha | ^ aSha ].
	(self at: #checksumUrl) ifNil: [ ^ nil ].
	aChecksumFile := self checksumFileOf: aFile.
	(aStep host exists: aChecksumFile) ifFalse: [ ^ nil ].
	^ self sha256In: aChecksumFile in: aStep
]

{ #category : 'running' }
GtLDownloadAction >> fetchSha256Of: aFile in: aStep [
	"My sha256; else the checksum published at my checksumUrl, written over the one kept beside the file (<file>.sha256) only once it was fetched whole. A checksum that cannot be fetched is a warning: the one kept from before is used, else the download is not verified (nil). Its part, exit and process files go when my operation ends, after a cancel too, or with the undo that stops its command. A cancel stays a cancel."

	| aPart anExitFile anExitCode |
	(self at: #sha256) ifNotNil: [ :aSha | ^ aSha ].
	(self at: #checksumUrl) ifNil: [ ^ nil ].
	aPart := self checksumPartOf: aFile in: aStep.
	anExitFile := self exitFileOf: aFile in: aStep.
	aStep host deleteTree: (aStep fileAt: anExitFile).
	aStep
		addEndAction: [ :anOperation | 
			aStep host
				deleteTree: (aStep fileAt: aPart);
				deleteTree: (aStep fileAt: anExitFile) ].
	[ anExitCode := aStep
			runLong: (aStep host files
					downloadCommandOf: (self at: #checksumUrl)
					to: (aStep fileAt: aPart))
			exitCodeFile: anExitFile
			processFile: (self processFileOf: aFile in: aStep)
			leaving: {aPart}
			timeout: self class checksumTimeout
			progress: [  ] ]
		ensure: [ aStep host deleteTree: (aStep fileAt: anExitFile) ].
	anExitCode = 0
		ifFalse: [ aStep host deleteTree: (aStep fileAt: aPart).
			aStep
				message: 'warning: no published checksum (the download of ' , (self at: #checksumUrl)
						, ' failed with exit code ' , anExitCode printString , ')'
						, ((aStep host exists: (self checksumFileOf: aFile))
								ifTrue: [ '; the one kept from before is used' ]
								ifFalse: [ '' ]).
			^ self expectedSha256Of: aFile in: aStep ].
	aStep host
		write: (aStep host contentsOf: (aStep fileAt: aPart))
		to: (self checksumFileOf: aFile).
	aStep host deleteTree: (aStep fileAt: aPart).
	^ self sha256In: (self checksumFileOf: aFile) in: aStep
]

{ #category : 'accessing' }
GtLDownloadAction >> intent [
	^ 'downloads the file and checks its sha256, or reuses the download'
]

{ #category : 'running' }
GtLDownloadAction >> isDownloaded: aFile in: aStep [
	"The file is there with the sha256 it must have; without one known (no checksum was published), its name says it is whole: it gets it only once complete."

	(aStep host exists: aFile) ifFalse: [ ^ false ].
	^ (self expectedSha256Of: aFile in: aStep)
		ifNil: [ true ]
		ifNotNil: [ :aSha | (aStep host sha256Of: aFile) = aSha ]
]

{ #category : 'accessing' }
GtLDownloadAction >> label [
	^ 'Download ' , (self at: #file) basename
]

{ #category : 'running' }
GtLDownloadAction >> leftoversOf: aFile in: aStep [
	"The names of the part, exit, process and checksum part files of operations beside aFile (operationIdOfLeftover:of:)."

	^ (aStep host childNamesOf: aFile parent)
		select: [ :aName | (self operationIdOfLeftover: aName of: aFile) notNil ]
]

{ #category : 'running' }
GtLDownloadAction >> operationIdOfLeftover: aName of: aFile [
	"The id of the operation whose part, exit, process or checksum part file aName is, beside aFile; nil for any other name."

	{aFile basename , '.part-'.
		aFile basename , '.exit-'.
		aFile basename , '.process-'.
		aFile basename , '.sha256.part-'}
		do: [ :aPrefix | (aName beginsWith: aPrefix) ifTrue: [ ^ aName allButFirst: aPrefix size ] ].
	^ nil
]

{ #category : 'running' }
GtLDownloadAction >> partFileOf: aFile in: aStep [
	"The location of the part file my download writes: beside the file, named after my operation."

	^ GtLLocation
		root: (self at: #file) root
		path: (self at: #file) path , '.part-' , aStep operation id
]

{ #category : 'running' }
GtLDownloadAction >> performIn: aStep [
	"One download of a file at a time, across the runners and the images that share its folder: a single flight on <file>.lock (GtLSingleFlight), whose wait a cancel ends. An operation that waited finds the file downloaded and downloads nothing."

	| aFile |
	aFile := aStep fileAt: (self at: #file).
	aStep host ensureFolder: aFile parent.
	((GtLSingleFlight
		lock: (GtLOwnedLock on: aFile parent / (aFile basename , '.lock'))
		host: aStep host
		subject: 'download of ' , aFile basename)
		run: [ self download: aFile in: aStep ]
		unless: [ self isDownloaded: aFile in: aStep ]
		step: aStep
		timeout: self class downloadTimeout)
		ifFalse: [ aStep decided: 'downloaded and verified by another operation meanwhile' ]
]

{ #category : 'running' }
GtLDownloadAction >> processFileOf: aFile in: aStep [
	"The location of the process file of my commands: beside the file, named after my operation. It names the command that runs now by its pid and start time (GtLOperationStep>>#runLong:exitCodeFile:processFile:leaving:timeout:progress:)."

	^ GtLLocation
		root: (self at: #file) root
		path: (self at: #file) path , '.process-' , aStep operation id
]

{ #category : 'running' }
GtLDownloadAction >> sha256In: aChecksumFile in: aStep [
	"The first word of a published checksum file (sha256sum's format: <sha256>  <name>), read through my step's host."

	^ ((aStep host contentsOf: aChecksumFile) ifNil: [ '' ]) substrings
		ifEmpty: [ nil ]
		ifNotEmpty: [ :theWords | theWords first asLowercase ]
]

{ #category : 'running' }
GtLDownloadAction >> stopCommandsRecordedIn: theNames of: aFile in: aStep [
	"The process file among theNames of each owner that is gone names the command it ran by pid and start time (processFileOf:in:): that process and its tree are stopped (GtLStopProcessTreeAction>>#stopTreeIn:), only while the pid is still that process. Nothing else is signalled: not a process whose arguments name one of these files, and not the command of an owner whose process file is missing or cannot be read."

	theNames
		do: [ :aName | 
			(aName beginsWith: aFile basename , '.process-')
				ifTrue: [ (self commandRecordedIn: aFile parent / aName in: aStep)
						ifNotNil: [ :anIdentity | 
							aStep
								decided: 'the command of operation ' , (self operationIdOfLeftover: aName of: aFile)
										, ', which is gone (' , anIdentity printString , '): '
										, ((GtLStopProcessTreeAction process: anIdentity) stopTreeIn: aStep) ] ] ]
]
