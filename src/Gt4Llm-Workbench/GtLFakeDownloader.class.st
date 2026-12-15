"
I pretend to download: I write a small file and remember the url. For checksum examples I can answer a matching or a wrong checksum, and I record whether the zip already had its final name while it was verified.
"
Class {
	#name : 'GtLFakeDownloader',
	#superclass : 'GtLDownloader',
	#instVars : [
		'urls',
		'checksumBehavior',
		'visibleWhileVerified'
	],
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
}

{ #category : 'accessing' }
GtLFakeDownloader >> checksumBehavior [
	^ checksumBehavior ifNil: [ #published ]
]

{ #category : 'accessing' }
GtLFakeDownloader >> checksumBehavior: aSymbol [
	"#published, #wrong or #cancelled"

	checksumBehavior := aSymbol
]

{ #category : 'downloading' }
GtLFakeDownloader >> download: aUrl to: aFile step: aStep [
	"A checksum url answers the checksum of the zip downloaded before (its temp file <zip>.part-<token> while it is verified), as the release page does; or a wrong one, or the cancel that a running curl turns into."

	| aZip |
	self urls add: aUrl.
	aFile parent ensureCreateDirectory.
	aFile ensureDelete.
	(aUrl endsWith: '.sha256')
		ifTrue: [ aZip := aFile parent / (aFile basename allButLast: 7).
			self visibleWhileVerified add: aZip exists.
			self checksumBehavior = #cancelled
				ifTrue: [ GtLOperationCancelled signal: 'cancelled while downloading ' , aUrl ].
			aZip := aZip parent children
					detect: [ :each | each basename beginsWith: aZip basename , '.part' ]
					ifNone: [ aZip ].
			aFile
				writeStreamDo: [ :aStream | 
					aStream
						nextPutAll: (self checksumBehavior = #wrong
								ifTrue: [ 'deadbeef' ]
								ifFalse: [ (SHA256 hashMessage: aZip binaryReadStream upToEnd) hex ]);
						nextPutAll: '  ';
						nextPutAll: (aFile basename allButLast: 7) ] ]
		ifFalse: [ aFile
				writeStreamDo: [ :aStream | aStream nextPutAll: 'fake zip of ' , aUrl ] ].
	aStep
		progress: aFile size
		of: aFile size
		unit: #bytes.
	^ aFile
]

{ #category : 'accessing' }
GtLFakeDownloader >> urls [
	^ urls ifNil: [ urls := OrderedCollection new ]
]

{ #category : 'accessing' }
GtLFakeDownloader >> visibleWhileVerified [
	"For each checksum download: whether the zip already had its final name."

	^ visibleWhileVerified ifNil: [ visibleWhileVerified := OrderedCollection new ]
]
