"
I am one Beacon log file being written: one JSON line, in GT's format, per signal my filter accepts.

{{gtMethod:GtLBeaconLogFile>>#start}} opens the file to append and starts my file logger ({{gtClass:GtLBeaconFileLogger}}) for every {{gtClass:GtLBeaconSignal}}. A file that cannot be opened signals its error to the caller and leaves me stopped, so that a later start tries again. I hold my logger strongly, since Beacon holds its loggers weakly and would lose an unreferenced one without a word. {{gtMethod:GtLBeaconLogFile>>#stop}} closes the file, also one that can no longer be closed.

Nothing here deletes a log file: a start appends to it, and old files are removed by hand. {{gtMethod:GtLBeaconEmitter>>#writeTo:}} makes me with the emitter's filter.
"
Class {
	#name : 'GtLBeaconLogFile',
	#superclass : 'Object',
	#instVars : [
		'file',
		'filter',
		'logger'
	],
	#category : 'Gt4Llm-Operations-Beacon-Log',
	#package : 'Gt4Llm-Operations-Beacon',
	#tag : 'Log'
}

{ #category : 'instance creation' }
GtLBeaconLogFile class >> file: aFileReference [
	^ self file: aFileReference accepting: nil
]

{ #category : 'instance creation' }
GtLBeaconLogFile class >> file: aFileReference accepting: aBlockOrNil [
	^ self new setFile: aFileReference filter: aBlockOrNil
]

{ #category : 'accessing' }
GtLBeaconLogFile >> file [
	^ file
]

{ #category : 'testing' }
GtLBeaconLogFile >> isRunning [
	^ logger notNil
]

{ #category : 'printing' }
GtLBeaconLogFile >> printOn: aStream [
	aStream
		nextPutAll: 'Beacon log ';
		nextPutAll: file basename;
		nextPutAll: (self isRunning ifTrue: [ ' (writing)' ] ifFalse: [ ' (stopped)' ])
]

{ #category : 'initialization' }
GtLBeaconLogFile >> setFile: aFileReference filter: aBlockOrNil [
	file := aFileReference.
	filter := aBlockOrNil
]

{ #category : 'running' }
GtLBeaconLogFile >> start [
	"The logger becomes mine only once it runs: a file that cannot be opened leaves me stopped, so that the next application of the setting tries again."

	| aLogger |
	self isRunning ifTrue: [ ^ self ].
	file parent ensureCreateDirectory.
	aLogger := GtLBeaconFileLogger new
			filename: file;
			serializer: GtBeaconJsonSignalSerializer new;
			filter: filter;
			yourself.
	[ aLogger append.
	aLogger startFor: GtLBeaconSignal ]
		on: Error
		do: [ :anError | 
			[ aLogger stop.
			aLogger close ] on: Error do: [ :aCloseError | aCloseError return: nil ].
			anError pass ].
	logger := aLogger
]

{ #category : 'running' }
GtLBeaconLogFile >> stop [
	"Flushes and closes the file; a file that cannot be closed any more (its folder is gone) stops all the same."

	| aLogger |
	aLogger := logger ifNil: [ ^ self ].
	logger := nil.
	[ aLogger stop.
	aLogger close ] on: Error do: [ :anError | anError return: nil ]
]
