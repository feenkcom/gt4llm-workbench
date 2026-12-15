"
I start the services of a session image whose code is already in the image: GlamorousToolkit-cli <image> gtWorkSession --descriptor=<session.json>.
"
Class {
	#name : 'GtLWorkSessionCommandLineHandler',
	#superclass : 'CommandLineHandler',
	#category : 'Gt4Llm-Workbench-Session-Image',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'Image'
}

{ #category : 'accessing' }
GtLWorkSessionCommandLineHandler class >> commandName [
	^ 'gtWorkSession'
]

{ #category : 'accessing' }
GtLWorkSessionCommandLineHandler class >> description [
	^ 'Start the services of a work session image from its descriptor: gtWorkSession --descriptor=<session.json> [--<service>Port=<port>]'
]

{ #category : 'activation' }
GtLWorkSessionCommandLineHandler >> activate [
	| aFile |
	aFile := (self optionAt: 'descriptor') asFileReference.
	[ GtLStartupRun runFromDescriptorFile: aFile portOverrides: self portOverrides ]
		on: Error
		do: [ :anError | 
			(aFile parent / 'logs' / 'bootstrap-error.log') ensureCreateFile
				writeStreamDo: [ :aStream | 
					aStream
						setToEnd;
						nextPutAll: anError printString;
						lf ] ]
]

{ #category : 'accessing' }
GtLWorkSessionCommandLineHandler >> portOverrides [
	| aDictionary |
	aDictionary := Dictionary new.
	self arguments
		do: [ :each | 
			((each beginsWith: '--') and: [ each includesSubstring: 'Port=' ])
				ifTrue: [ aDictionary
						at: ((each copyFrom: 3 to: each size) copyUpTo: $P)
						put: (each copyAfter: $=) asNumber ] ].
	^ aDictionary
]
