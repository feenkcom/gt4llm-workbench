"
I download with curl as a long process (Zinc cannot download GitHub release assets: ZnLineTooLong), to a temporary name renamed when complete.
"
Class {
	#name : 'GtLDownloader',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Image',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Image'
}

{ #category : 'constants' }
GtLDownloader class >> downloadTimeout [
	^ 30 minutes
]

{ #category : 'downloading' }
GtLDownloader >> download: aUrl to: aFile step: aStep [
	| aPart anExitCode |
	aPart := aFile parent / (aFile basename , '.part').
	aPart ensureDelete.
	aFile parent ensureCreateDirectory.
	anExitCode := aStep
			runLong: (GtLCommand
					executable: '/usr/bin/curl'
					arguments: {'-L'.
							'--fail'.
							'-s'.
							'-o'.
							aPart fullName.
							aUrl})
			exitCodeFile: aFile parent / (aFile basename , '.exit')
			timeout: self class downloadTimeout
			progress: [ aPart exists
					ifTrue: [ aStep
							progress: aPart size
							of: nil
							unit: #bytes ] ].
	(aFile parent / (aFile basename , '.exit')) ensureDelete.
	anExitCode = 0
		ifFalse: [ aPart ensureDelete.
			self
				error: 'curl failed with exit code ' , anExitCode printString , ' for ' , aUrl ].
	File rename: aPart fullName to: aFile fullName.
	^ aFile
]
