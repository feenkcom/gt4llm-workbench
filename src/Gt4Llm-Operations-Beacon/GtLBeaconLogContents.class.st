"
I am the unread contents of a Beacon log file in a tree of log files: the one child of the file's row.

A tree asks a row for its children to know whether it can be expanded, so the row of a file ({{gtClass:GtLBeaconLogReader}}) answers me, unread, and the file is read only when that row is expanded and I am shown. My children are the grouped events of the file ({{gtMethod:GtLBeaconLogContents>>#logChildren}}), and my text the number of signals and of lines not read.
"
Class {
	#name : 'GtLBeaconLogContents',
	#superclass : 'Object',
	#instVars : [
		'reader'
	],
	#category : 'Gt4Llm-Operations-Beacon-Log',
	#package : 'Gt4Llm-Operations-Beacon',
	#tag : 'Log'
}

{ #category : 'instance creation' }
GtLBeaconLogContents class >> reader: aReader [
	^ self new setReader: aReader
]

{ #category : 'accessing' }
GtLBeaconLogContents >> logChildren [
	^ reader grouper rootEntries
]

{ #category : 'accessing' }
GtLBeaconLogContents >> logDurationText [
	^ ''
]

{ #category : 'accessing' }
GtLBeaconLogContents >> logKeyText [
	^ ''
]

{ #category : 'accessing' }
GtLBeaconLogContents >> logSignalText [
	^ 'signals'
]

{ #category : 'accessing' }
GtLBeaconLogContents >> logTimeText [
	^ ''
]

{ #category : 'accessing' }
GtLBeaconLogContents >> logWhatText [
	^ reader signals size printString , ' signals'
		, (reader problems isEmpty
				ifTrue: [ '' ]
				ifFalse: [ ', ' , reader problems size printString , ' lines not read' ])
]

{ #category : 'printing' }
GtLBeaconLogContents >> printOn: aStream [
	aStream nextPutAll: 'signals of '.
	reader file basename printOn: aStream
]

{ #category : 'accessing' }
GtLBeaconLogContents >> reader [
	^ reader
]

{ #category : 'initialization' }
GtLBeaconLogContents >> setReader: aReader [
	reader := aReader
]
