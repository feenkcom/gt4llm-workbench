"
I read one Beacon log file back, tolerantly, line by line with GT's own JSON reader.

A line that cannot be read, such as a torn last line (the image was killed while writing it, maybe inside a character) or a signal of a class this image does not have, is a problem of that line ({{gtMethod:GtLBeaconLogReader>>#problems}}), and the other lines are still read; {{gtClass:GtBeaconJsonLogReader}} on its own fails the whole file in both cases.

I read the file the first time I am asked ({{gtMethod:GtLBeaconLogReader>>#signals}}) and keep its size and modification time, so {{gtMethod:GtLBeaconLogReader>>#isCurrent}} tells whether the file changed since. My views are the Events, grouped per operation and call by a {{gtClass:GtLEventsGrouper}}, the Signals and the Problems. In a tree of log files my row shows the file's size without reading it: its one child, a {{gtClass:GtLBeaconLogContents}}, reads it when it is expanded.
"
Class {
	#name : 'GtLBeaconLogReader',
	#superclass : 'Object',
	#instVars : [
		'file',
		'signals',
		'problems',
		'stamp',
		'grouper'
	],
	#category : 'Gt4Llm-Operations-Beacon-Log',
	#package : 'Gt4Llm-Operations-Beacon',
	#tag : 'Log'
}

{ #category : 'instance creation' }
GtLBeaconLogReader class >> file: aFileReference [
	^ self new setFile: aFileReference
]

{ #category : 'private' }
GtLBeaconLogReader >> currentStamp [
	^ file exists
		ifTrue: [ {file size.
				file modificationTime} ]
		ifFalse: [ #() ]
]

{ #category : 'private' }
GtLBeaconLogReader >> decode: aLineBytes at: anIndex problems: theProblems [
	"The text of a line, or nil and a problem when it is no UTF-8 (a torn line)."

	^ [ aLineBytes utf8Decoded ]
		on: Error
		do: [ :anError |
			theProblems add: 'line ' , anIndex printString , ' is not valid UTF-8 (a torn line?)'.
			anError return: nil ]
]

{ #category : 'accessing' }
GtLBeaconLogReader >> file [
	^ file
]

{ #category : 'accessing' }
GtLBeaconLogReader >> grouper [
	^ grouper
		ifNil: [ grouper := GtLEventsGrouper new
					processAll: self signals;
					yourself ]
]

{ #category : 'views' }
GtLBeaconLogReader >> gtEventsFor: aView [
	<gtView>
	^ aView forward
		title: 'Events';
		priority: 10;
		object: [ self grouper ];
		view: #gtEventsFor:
]

{ #category : 'views' }
GtLBeaconLogReader >> gtProblemsFor: aView [
	<gtView>
	^ aView list
		title: 'Problems';
		priority: 30;
		items: [ self problems ]
]

{ #category : 'views' }
GtLBeaconLogReader >> gtSignalsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Signals';
		priority: 20;
		items: [ self signals ];
		column: 'Time' text: [ :each | each logTimeText ] width: 100;
		column: 'Signal' text: [ :each | each logSignalText ] width: 160;
		column: 'Key' text: [ :each | each logKeyText ] width: 140;
		column: 'What' text: [ :each | each logWhatText ]
]

{ #category : 'testing' }
GtLBeaconLogReader >> isCurrent [
	"Whether what I read is still what the file holds: unread, or read at its present size and modification time."

	^ stamp isNil or: [ stamp = self currentStamp ]
]

{ #category : 'testing' }
GtLBeaconLogReader >> isRead [
	^ signals notNil
]

{ #category : 'private' }
GtLBeaconLogReader >> linesOfBytes: aByteArray [
	"The lines of aByteArray, split on LF, each without a CR before it."

	| theLines aStart |
	theLines := OrderedCollection new.
	aStart := 1.
	aByteArray
		doWithIndex: [ :aByte :anIndex |
			aByte = 10
				ifTrue: [ theLines add: (self withoutCarriageReturn: (aByteArray copyFrom: aStart to: anIndex - 1)).
					aStart := anIndex + 1 ] ].
	aStart <= aByteArray size
		ifTrue: [ theLines add: (self withoutCarriageReturn: (aByteArray copyFrom: aStart to: aByteArray size)) ].
	^ theLines
]

{ #category : 'log view' }
GtLBeaconLogReader >> logChildren [
	"One unread child, so that showing my row parses nothing (GtLBeaconLogContents)."

	^ {GtLBeaconLogContents reader: self}
]

{ #category : 'log view' }
GtLBeaconLogReader >> logDurationText [
	^ ''
]

{ #category : 'log view' }
GtLBeaconLogReader >> logKeyText [
	^ ''
]

{ #category : 'log view' }
GtLBeaconLogReader >> logSignalText [
	^ file basename
]

{ #category : 'log view' }
GtLBeaconLogReader >> logTimeText [
	^ [ file modificationTime asLocal asTime print24 ] on: Error do: [ :anError | '' ]
]

{ #category : 'log view' }
GtLBeaconLogReader >> logWhatText [
	"The size of my file, read without parsing it."

	^ (file exists ifTrue: [ file size ] ifFalse: [ 0 ]) humanReadableSISizeString
]

{ #category : 'printing' }
GtLBeaconLogReader >> printOn: aStream [
	aStream
		nextPutAll: 'Beacon log reader of ';
		nextPutAll: file basename
]

{ #category : 'accessing' }
GtLBeaconLogReader >> problems [
	signals ifNil: [ self read ].
	^ problems
]

{ #category : 'reading' }
GtLBeaconLogReader >> read [
	"Line by line on the bytes: each line is decoded on its own, so a torn last line, cut inside a character, is a problem of that line only."

	| aReader theSignals theProblems |
	aReader := GtBeaconJsonLogReader new
			strictMode: true;
			yourself.
	theSignals := OrderedCollection new.
	theProblems := OrderedCollection new.
	stamp := self currentStamp.
	file exists
		ifTrue: [ (self linesOfBytes: (file binaryReadStreamDo: [ :aStream | aStream upToEnd ]))
				withIndexDo: [ :aLineBytes :anIndex |
					(self decode: aLineBytes at: anIndex problems: theProblems)
						ifNotNil: [ :aLine |
							aLine trimBoth
								ifNotEmpty: [ [ aReader processLine: aLine into: theSignals ]
										on: Error
										do: [ :anError |
											theProblems
												add: 'line ' , anIndex printString , ': ' , anError messageText asString.
											anError return: nil ] ] ] ] ].
	problems := theProblems.
	grouper := nil.
	signals := theSignals
]

{ #category : 'initialization' }
GtLBeaconLogReader >> setFile: aFileReference [
	file := aFileReference
]

{ #category : 'accessing' }
GtLBeaconLogReader >> signals [
	signals ifNil: [ self read ].
	^ signals
]

{ #category : 'accessing' }
GtLBeaconLogReader >> stamp [
	"The size and modification time of my file when I read it, nil before."

	^ stamp
]

{ #category : 'private' }
GtLBeaconLogReader >> withoutCarriageReturn: aByteArray [
	^ (aByteArray notEmpty and: [ aByteArray last = 13 ])
		ifTrue: [ aByteArray allButLast ]
		ifFalse: [ aByteArray ]
]
