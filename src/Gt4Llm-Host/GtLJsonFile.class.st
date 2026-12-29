"
I am one durable JSON file, read and written through its format.

{{gtMethod:GtLJsonFile>>#read}} parses the file into a {{gtClass:GtLFormatReading}}. {{gtMethod:GtLJsonFile>>#write:}} writes a dictionary atomically and canonically ({{gtClass:GtLCanonicalJson}}): its keys, the version, and the top-level keys of the file as read that the writer does not write ({{gtClass:GtLUnknownKeys}}), so a key of a newer program or of another client survives.

I never write over a file read in a newer format (write: signals instead).
"
Class {
	#name : 'GtLJsonFile',
	#superclass : 'Object',
	#instVars : [
		'file',
		'format',
		'reading'
	],
	#category : 'Gt4Llm-Host-Formats',
	#package : 'Gt4Llm-Host',
	#tag : 'Formats'
}

{ #category : 'instance creation' }
GtLJsonFile class >> on: aFileReference format: aFileFormat [
	^ self new setFile: aFileReference format: aFileFormat
]

{ #category : 'writing' }
GtLJsonFile >> contentsToWrite: aDictionary [
	"What write: writes for aDictionary, for a writer that writes the file itself (through a host, GtLTrashEntry>>#writeMarker:): its keys, my version, and the top-level keys of the file as read (reading) that it does not write. A file read as read-only (a newer one) is never written over: this signals instead."

	| aWritten |
	self readProblem
		ifNotNil: [ :aProblem | ^ self error: file basename , ' is not written over: ' , aProblem ].
	aWritten := OrderedDictionary new.
	aWritten at: format versionKey put: format version.
	aDictionary
		keysAndValuesDo: [ :aKey :aValue | aKey = format versionKey ifFalse: [ aWritten at: aKey put: aValue ] ].
	reading
		ifNotNil: [ GtLUnknownKeys
				add: (GtLUnknownKeys unknownIn: reading dictionary besides: aWritten)
				to: aWritten ].
	^ aWritten
]

{ #category : 'testing' }
GtLJsonFile >> exists [
	^ file exists
]

{ #category : 'accessing' }
GtLJsonFile >> file [
	^ file
]

{ #category : 'accessing' }
GtLJsonFile >> format [
	^ format
]

{ #category : 'gt-extensions' }
GtLJsonFile >> gtReadingFor: aView [
	<gtView>
	^ aView columnedList
		title: 'File';
		priority: 10;
		question: 'Which file is this, and in which format was it read?';
		items: [ {'File' -> file.
				'Format' -> format.
				'Read' -> (reading ifNil: [ 'not read yet' ])} ];
		column: 'Fact'
			text: [ :each | each key ]
			width: 180;
		column: 'Value'
			text: [ :each | each value isString ifTrue: [ each value ] ifFalse: [ each value printString ] ];
		send: [ :each | each value ]
]

{ #category : 'printing' }
GtLJsonFile >> printOn: aStream [
	aStream
		nextPutAll: file basename;
		nextPutAll: ' (';
		print: format;
		nextPut: $)
]

{ #category : 'reading' }
GtLJsonFile >> read [
	"The file through its format; a file that does not parse raises."

	^ reading := format read: (GtLCanonicalJson readFile: file)
]

{ #category : 'accessing' }
GtLJsonFile >> readProblem [
	"Why the file must not be written over, or nil: it was read in a newer format."

	^ reading ifNotNil: [ :aReading | aReading readOnlyProblem ]
]

{ #category : 'accessing' }
GtLJsonFile >> reading [
	"How the file was last read or written: its version on disk and its dictionary; nil before."

	^ reading
]

{ #category : 'accessing' }
GtLJsonFile >> reading: aFormatReading [
	"The file as its owner read it already, so that a write needs no second read."

	reading := aFormatReading
]

{ #category : 'initialization' }
GtLJsonFile >> setFile: aFileReference format: aFileFormat [
	file := aFileReference.
	format := aFileFormat
]

{ #category : 'writing' }
GtLJsonFile >> write: aDictionary [
	"Writes aDictionary in my format, as contentsToWrite: says, atomically. A file read as read-only (a newer one) is never written over."

	| aWritten |
	aWritten := self contentsToWrite: aDictionary.
	GtLCanonicalJson write: aWritten toFile: file.
	reading := GtLFormatReading
			format: format
			fileVersion: format version
			dictionary: aWritten.
	^ file
]
