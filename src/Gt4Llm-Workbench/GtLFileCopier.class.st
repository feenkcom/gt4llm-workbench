"
I copy the copied entries of a copy plan: as an APFS clone (cp -c, through the process runner) where the file system can, else in the image in chunks with byte progress, yielding and checking cancel between chunks.
"
Class {
	#name : 'GtLFileCopier',
	#superclass : 'Object',
	#instVars : [
		'chunkSize',
		'chunkedBytes',
		'specialFiles'
	],
	#category : 'Gt4Llm-Workbench-Image',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Image'
}

{ #category : 'copying' }
GtLFileCopier >> bytesIn: aFileOrDirectory [
	aFileOrDirectory isSymlink ifTrue: [ ^ 0 ].
	aFileOrDirectory isDirectory ifFalse: [ ^ aFileOrDirectory size ].
	^ aFileOrDirectory children
		inject: 0
		into: [ :aSum :each | aSum + (self bytesIn: each) ]
]

{ #category : 'copying' }
GtLFileCopier >> checkCancelOf: aStep [
	aStep operation isCancelRequested
		ifTrue: [ GtLOperationCancelled signal: 'cancelled while copying' ]
]

{ #category : 'accessing' }
GtLFileCopier >> chunkSize: anInteger [
	chunkSize := anInteger
]

{ #category : 'copying' }
GtLFileCopier >> clone: aSource to: aTarget for: aWorkSession timeout: aDuration step: aStep [
	"cp -c clones with clonefile(2): instant on APFS, an error on a volume that cannot clone."

	^ (aStep
		runLong: (GtLCommand
				executable: '/bin/cp'
				arguments: {'-c'.
						'-R'.
						aSource fullName.
						aTarget fullName})
		exitCodeFile: aWorkSession directory / 'logs' / 'copy.exit'
		timeout: aDuration
		progress: [  ]) = 0
]

{ #category : 'copying' }
GtLFileCopier >> copy: anEntry to: aTarget for: aWorkSession timeout: aDuration step: aStep [
	aTarget parent ensureCreateDirectory.
	(self
		clone: anEntry source
		to: aTarget
		for: aWorkSession
		timeout: aDuration
		step: aStep) ifTrue: [ ^ #cloned ].
	GtLSafeDeletion new deleteTree: aTarget.
	self
		copyInChunks: anEntry source
		to: aTarget
		step: aStep.
	^ #chunked
]

{ #category : 'copying' }
GtLFileCopier >> copyEntries: theEntries to: aTargetDirectory for: aWorkSession timeout: aDuration step: aStep [
	| theWays |
	theWays := theEntries
			withIndexCollect: [ :each :anIndex | 
				| aWay |
				aWay := self
						copy: each
						to: (each targetIn: aTargetDirectory)
						for: aWorkSession
						timeout: aDuration
						step: aStep.
				aStep
					progress: anIndex
					of: theEntries size
					unit: #entries.
				aWay ].
	aStep
		message: (theWays select: [ :each | each = #cloned ]) size printString
				, ' cloned (APFS), '
				, (theWays select: [ :each | each = #chunked ]) size printString
				, ' copied in chunks'
				, (chunkedBytes > 0
						ifTrue: [ ' (' , chunkedBytes printString , ' bytes)' ]
						ifFalse: [ '' ])
				, (specialFiles
						ifEmpty: [ '' ]
						ifNotEmpty: [ '; not copied, not a file, directory or link: '
								, (', ' join: (specialFiles collect: [ :each | each fullName ])) ]).
	^ theWays
]

{ #category : 'copying' }
GtLFileCopier >> copyFile: aSource to: aTarget step: aStep chunksDo: aBlock [
	(aSource fileSystem store gtlIsRegularFile: aSource path)
		ifFalse: [ ^ specialFiles add: aSource ].
	aSource
		binaryReadStreamDo: [ :anInput | 
			aTarget
				binaryWriteStreamDo: [ :anOutput | 
					[ anInput atEnd ]
						whileFalse: [ | aChunk |
							aChunk := anInput next: chunkSize.
							anOutput nextPutAll: aChunk.
							aBlock value: aChunk size.
							self checkCancelOf: aStep.
							Processor yield ] ] ].
	aTarget fileSystem store gtlCopyPermissionsFrom: aSource path to: aTarget path
]

{ #category : 'copying' }
GtLFileCopier >> copyInChunks: aSource to: aTarget step: aStep [
	| aTotal aDone |
	aTotal := self bytesIn: aSource.
	aDone := 0.
	aStep message: 'copying ' , aSource basename , ' in chunks (no APFS clone)'.
	self
		copyTree: aSource
		to: aTarget
		step: aStep
		chunksDo: [ :aSize | 
			aDone := aDone + aSize.
			chunkedBytes := chunkedBytes + aSize.
			aStep
				progress: aDone
				of: aTotal
				unit: #bytes ]
]

{ #category : 'copying' }
GtLFileCopier >> copyTree: aSource to: aTarget step: aStep chunksDo: aBlock [
	"A link is copied as a link, as cp -R does: following it would copy what it points at, or fail on a dangling one."

	aSource isSymlink
		ifTrue: [ ^ aSource fileSystem store gtlCopyLink: aSource path to: aTarget path ].
	aSource isDirectory
		ifFalse: [ ^ self
				copyFile: aSource
				to: aTarget
				step: aStep
				chunksDo: aBlock ].
	aTarget ensureCreateDirectory.
	aSource children
		do: [ :each | 
			self
				copyTree: each
				to: aTarget / each basename
				step: aStep
				chunksDo: aBlock ]
]

{ #category : 'initialization' }
GtLFileCopier >> initialize [
	super initialize.
	chunkSize := 1024 * 1024.
	chunkedBytes := 0.
	specialFiles := OrderedCollection new
]

{ #category : 'accessing' }
GtLFileCopier >> specialFiles [
	^ specialFiles
]
