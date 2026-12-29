"
I am the step that downloads a URL into a file and checks its sha256, or reuses a file that has it already.

The sha256 is given (sha256) or published beside the URL (checksumUrl, in sha256sum's format, kept as `<file>.sha256` once fetched whole). With neither, or when the checksum cannot be fetched and none was kept, the file is downloaded unverified and my step says so ({{gtMethod:GtLWorkbenchDownloadExamples>>#aChecksumThatIsNotPublishedIsAWarning}}). The download is a long command of my step ({{gtMethod:GtLFileService>>#downloadCommandOf:to:}}) into a part file named after my operation. That file gets the file's name only once the command succeeded and, when a sha256 is known, matched it, so the file is never partial. A file that is there with another sha256 is deleted first. The command is the files service's: curl, or wget on a Linux without curl ({{gtMethod:GtLLinuxFiles>>#downloadCommandOf:to:}}, {{gtMethod:GtLInstallReleaseRepairExamples>>#aLinuxHostWithoutCurlDownloadsWithWget}}). A download does not go through Zn: DEC-85 says what one through Zn needs, and the Linux certificate check it waits for.

One download of a file runs at a time across the runners and images that share its folder, by a make-once on `<file>.lock` ({{gtClass:GtLMakeOnce}}). An operation that waited and finds the file done downloads nothing. The next owner of the lock stops the command that an owner who is gone left running, and deletes what it left ({{gtMethod:GtLDownloadAction>>#deletePartsLeftOf:in:}}). I have no undo of my own, since a download is a cache: a command cut while it runs is stopped by the undo of the owned process ({{gtMethod:GtLOperation>>#own:from:leaving:}}).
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

	^ {GtLActionParameter named: #url kind: #string.
		GtLActionParameter named: #sha256 kind: #string.
		GtLActionParameter named: #checksumUrl kind: #string.
		GtLActionParameter named: #file kind: #location}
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
GtLDownloadAction >> checkIn: aContext [
	| aFile anExpected |
	aFile := aContext fileAt: (self at: #file).
	(aContext host exists: aFile)
		ifFalse: [ ^ GtLCheckResult needed: 'not downloaded yet' ].
	(aContext host isFile: aFile)
		ifFalse: [ ^ GtLCheckResult needed: 'a folder is where the downloaded file goes' ].
	anExpected := (self expectedSha256Of: aFile in: aContext)
			ifNil: [ ^ GtLCheckResult satisfied: 'downloaded already; no checksum was published' ].
	^ (aContext host sha256Of: aFile) = anExpected
		ifTrue: [ GtLCheckResult satisfied: 'downloaded and verified already' ]
		ifFalse: [ GtLCheckResult needed: 'the file does not have the expected sha256' ]
]

{ #category : 'running' }
GtLDownloadAction >> checksumFileOf: aFile [
	^ aFile parent / (aFile basename , '.sha256')
]

{ #category : 'running' }
GtLDownloadAction >> checksumPartOf: aFile in: aContext [
	^ GtLLocation
		root: (self at: #file) root
		path: (self at: #file) path , '.sha256.part-' , aContext operation id
]

{ #category : 'running' }
GtLDownloadAction >> commandRecordedIn: aProcessFile in: aContext [
	"The identity (pid and start time) a process file holds, or nil when it cannot be read or names no pid."

	| aRecord |
	aRecord := [ aContext host readJson: aProcessFile ]
			on: Error
			do: [ :anError | anError return: nil ].
	(aRecord isDictionary and: [ (aRecord at: 'pid' ifAbsent: [ nil ]) isInteger ])
		ifFalse: [ ^ nil ].
	^ GtLProcessIdentity fromDictionary: aRecord
]

{ #category : 'running' }
GtLDownloadAction >> deletePartsLeftOf: aFile in: aContext [
	"Under the lock of the file, the part, exit, process and checksum files beside it are of an owner that is gone: the command its process file names is stopped first, by identity (stopCommandsRecordedIn:of:in:), then what the owners left is deleted."

	| theLeft |
	theLeft := self leftoversOf: aFile in: aContext.
	theLeft ifEmpty: [ ^ self ].
	self
		stopCommandsRecordedIn: theLeft
		of: aFile
		in: aContext.
	(self leftoversOf: aFile in: aContext)
		do: [ :aName | aContext host deleteTree: aFile parent / aName ]
]

{ #category : 'running' }
GtLDownloadAction >> download: aFile in: aContext [
	"Under the lock of the file. A file that is there failed its check (another sha256): it is deleted first, so it never passes as downloaded once its download failed. The checksum comes first, so the download is verified before it gets its name. Its size is shown while it runs, and whole once it ended. The part, exit and process files of a download that did not get its name go when the operation ends (a cancel, a failure), or with the undo that stops its command (a cut)."

	| aPart anExpected |
	self deletePartsLeftOf: aFile in: aContext.
	(aContext host exists: aFile) ifTrue: [ aContext host deleteTree: aFile ].
	anExpected := self fetchSha256Of: aFile in: aContext.
	aPart := self partFileOf: aFile in: aContext.
	aContext
		addEndAction: [ :anOperation | 
			(aContext host exists: (aContext fileAt: aPart))
				ifTrue: [ aContext host deleteTree: (aContext fileAt: aPart) ] ].
	aContext
		runLongOrFail: (aContext host files
				downloadCommandOf: (self at: #url)
				to: (aContext fileAt: aPart))
		exitCodeFile: (self exitFileOf: aFile in: aContext)
		processFile: (self processFileOf: aFile in: aContext)
		leaving: {aPart}
		timeout: self class downloadTimeout
		progress: [ aContext
				progress: (aContext host bytesIn: (aContext fileAt: aPart))
				of: nil
				unit: #bytes ]
		failure: 'the download of ' , (self at: #url) , ' failed'.
	aContext
		progress: (aContext host bytesIn: (aContext fileAt: aPart))
		of: (aContext host bytesIn: (aContext fileAt: aPart))
		unit: #bytes.
	(anExpected notNil
		and: [ (aContext host sha256Of: (aContext fileAt: aPart)) ~= anExpected ])
		ifTrue: [ aContext host deleteTree: (aContext fileAt: aPart).
			^ aContext failWith: 'the download does not have the expected sha256' ].
	aContext host
		deleteTree: aFile;
		rename: (aContext fileAt: aPart) to: aFile.
	aContext
		decided: (anExpected
				ifNil: [ 'not verified: no checksum was published' ]
				ifNotNil: [ 'verified ' , anExpected ])
]

{ #category : 'running' }
GtLDownloadAction >> exitFileOf: aFile in: aContext [
	"The location of the exit file of my commands: beside the file, named after my operation."

	^ GtLLocation
		root: (self at: #file) root
		path: (self at: #file) path , '.exit-' , aContext operation id
]

{ #category : 'running' }
GtLDownloadAction >> expectedSha256Of: aFile in: aContext [
	"My sha256, else the published checksum kept beside the file, else nil."

	| aChecksumFile |
	(self at: #sha256) ifNotNil: [ :aSha | ^ aSha ].
	(self at: #checksumUrl) ifNil: [ ^ nil ].
	aChecksumFile := self checksumFileOf: aFile.
	(aContext host exists: aChecksumFile) ifFalse: [ ^ nil ].
	^ self sha256In: aChecksumFile in: aContext
]

{ #category : 'running' }
GtLDownloadAction >> fetchSha256Of: aFile in: aContext [
	"My sha256; else the checksum published at my checksumUrl, written over the one kept beside the file (<file>.sha256) only once it was fetched whole. A checksum that cannot be fetched is a warning: the one kept from before is used, else the download is not verified (nil). Its part, exit and process files go when my operation ends, after a cancel too, or with the undo that stops its command. A cancel stays a cancel."

	| aPart anExitFile anExitCode |
	(self at: #sha256) ifNotNil: [ :aSha | ^ aSha ].
	(self at: #checksumUrl) ifNil: [ ^ nil ].
	aPart := self checksumPartOf: aFile in: aContext.
	anExitFile := self exitFileOf: aFile in: aContext.
	aContext host deleteTree: (aContext fileAt: anExitFile).
	aContext
		addEndAction: [ :anOperation | 
			aContext host
				deleteTree: (aContext fileAt: aPart);
				deleteTree: (aContext fileAt: anExitFile) ].
	[ anExitCode := aContext
			runLong: (aContext host files
					downloadCommandOf: (self at: #checksumUrl)
					to: (aContext fileAt: aPart))
			exitCodeFile: anExitFile
			processFile: (self processFileOf: aFile in: aContext)
			leaving: {aPart}
			timeout: self class checksumTimeout
			progress: [  ] ]
		ensure: [ aContext host deleteTree: (aContext fileAt: anExitFile) ].
	anExitCode = 0
		ifFalse: [ aContext host deleteTree: (aContext fileAt: aPart).
			aContext
				message: 'warning: no published checksum (the download of ' , (self at: #checksumUrl)
						, ' failed with exit code ' , anExitCode printString , ')'
						, ((aContext host exists: (self checksumFileOf: aFile))
								ifTrue: [ '; the one kept from before is used' ]
								ifFalse: [ '' ]).
			^ self expectedSha256Of: aFile in: aContext ].
	aContext host
		write: (aContext host contentsOf: (aContext fileAt: aPart))
		to: (self checksumFileOf: aFile).
	aContext host deleteTree: (aContext fileAt: aPart).
	^ self sha256In: (self checksumFileOf: aFile) in: aContext
]

{ #category : 'accessing' }
GtLDownloadAction >> intent [
	^ 'downloads the file and checks its sha256, or reuses the download'
]

{ #category : 'running' }
GtLDownloadAction >> isDownloaded: aFile in: aContext [
	"The file is there, a regular file, with the sha256 it must have; without one known (no checksum was published), its name says it is whole: it gets it only once complete."

	(aContext host isFile: aFile) ifFalse: [ ^ false ].
	^ (self expectedSha256Of: aFile in: aContext)
		ifNil: [ true ]
		ifNotNil: [ :aSha | (aContext host sha256Of: aFile) = aSha ]
]

{ #category : 'accessing' }
GtLDownloadAction >> label [
	^ 'Download ' , (self at: #file) basename
]

{ #category : 'running' }
GtLDownloadAction >> leftoversOf: aFile in: aContext [
	"The names of the part, exit, process and checksum part files of operations beside aFile (operationIdOfLeftover:of:)."

	^ (aContext host childNamesOf: aFile parent)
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
GtLDownloadAction >> partFileOf: aFile in: aContext [
	"The location of the part file my download writes: beside the file, named after my operation."

	^ GtLLocation
		root: (self at: #file) root
		path: (self at: #file) path , '.part-' , aContext operation id
]

{ #category : 'running' }
GtLDownloadAction >> performIn: aContext [
	"One download of a file at a time, across the runners and the images that share its folder: a make-once on <file>.lock (GtLMakeOnce), whose wait a cancel ends. An operation that waited finds the file downloaded and downloads nothing."

	| aFile |
	aFile := aContext fileAt: (self at: #file).
	aContext host ensureFolder: aFile parent.
	((GtLMakeOnce
		lock: (GtLLockFile on: aFile parent / (aFile basename , '.lock'))
		host: aContext host
		subject: 'download of ' , aFile basename)
		run: [ self download: aFile in: aContext ]
		unless: [ self isDownloaded: aFile in: aContext ]
		step: aContext
		timeout: self class downloadTimeout)
		ifFalse: [ aContext decided: 'downloaded and verified by another operation meanwhile' ]
]

{ #category : 'running' }
GtLDownloadAction >> processFileOf: aFile in: aContext [
	"The location of the process file of my commands: beside the file, named after my operation. It names the command that runs now by its pid and start time (GtLStepContext>>#runLong:exitCodeFile:processFile:leaving:timeout:progress:)."

	^ GtLLocation
		root: (self at: #file) root
		path: (self at: #file) path , '.process-' , aContext operation id
]

{ #category : 'running' }
GtLDownloadAction >> sha256In: aChecksumFile in: aContext [
	"The first word of a published checksum file (sha256sum's format: <sha256>  <name>), read through my step's host."

	^ ((aContext host contentsOf: aChecksumFile) ifNil: [ '' ]) substrings
		ifEmpty: [ nil ]
		ifNotEmpty: [ :theWords | theWords first asLowercase ]
]

{ #category : 'running' }
GtLDownloadAction >> stopCommandsRecordedIn: theNames of: aFile in: aContext [
	"The process file among theNames of each owner that is gone names the command it ran by pid and start time (processFileOf:in:): that process and its tree are stopped (GtLStopProcessTreeAction>>#stopTreeIn:), only while the pid is still that process. Nothing else is signalled: not a process whose arguments name one of these files, and not the command of an owner whose process file is missing or cannot be read."

	theNames
		do: [ :aName | 
			(aName beginsWith: aFile basename , '.process-')
				ifTrue: [ (self commandRecordedIn: aFile parent / aName in: aContext)
						ifNotNil: [ :anIdentity | 
							aContext
								decided: 'the command of operation ' , (self operationIdOfLeftover: aName of: aFile)
										, ', which is gone (' , anIdentity printString , '): '
										, ((GtLStopProcessTreeAction process: anIdentity) stopTreeIn: aContext) ] ] ]
]
