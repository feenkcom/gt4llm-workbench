"
I am one durable JSON file, read and written through its format so that it keeps working across format versions.

{{gtMethod:GtLJsonFile>>#read}} parses the file into a {{gtClass:GtLFormatReading}} in the current format. {{gtMethod:GtLJsonFile>>#write:}} writes a dictionary atomically ({{gtClass:GtLAtomicFile}}): the version first, then its keys, then the top-level keys of the file as read that the writer does not write ({{gtClass:GtLPersistedKeys}}), so a key of a newer program or of another consumer survives.

I never write over a file read in a newer format that is not compatible with mine (write: signals instead), and a compatible newer file keeps its version. Before I first write over a file of an older format I copy it once to my backup file, when one is given ({{gtMethod:GtLJsonFile>>#backupFile:}}).
"
Class {
	#name : 'GtLJsonFile',
	#superclass : 'Object',
	#instVars : [
		'file',
		'format',
		'reading',
		'backupFile'
	],
	#category : 'Gt4Llm-Host-Formats',
	#package : 'Gt4Llm-Host',
	#tag : 'Formats'
}

{ #category : 'instance creation' }
GtLJsonFile class >> on: aFileReference format: aFileFormat [
	^ self new setFile: aFileReference format: aFileFormat
]

{ #category : 'private' }
GtLJsonFile >> backUpOlderFileThan: aVersion [
	"The file as read is copied once before it is first written in a newer format than its own."

	(backupFile notNil
		and: [ reading notNil
				and: [ reading fileVersion < aVersion
						and: [ file exists and: [ backupFile exists not ] ] ] ])
		ifFalse: [ ^ self ].
	backupFile parent ensureCreateDirectory.
	file copyTo: backupFile
]

{ #category : 'accessing' }
GtLJsonFile >> backupFile: aFileReference [
	"Where the file of an older format is copied once, before it is first written in the current format; nil keeps no copy."

	backupFile := aFileReference
]

{ #category : 'private' }
GtLJsonFile >> currentFormatOf: aDictionary [
	| aWritten aVersion aCompatible |
	aVersion := self writtenVersion.
	aCompatible := self writtenCompatibleVersion.
	aWritten := OrderedDictionary new.
	aWritten at: format versionKey put: aVersion.
	aCompatible < aVersion
		ifTrue: [ aWritten at: format compatibleVersionKey put: aCompatible ].
	aDictionary
		keysAndValuesDo: [ :aKey :aValue | 
			({format versionKey.
				format compatibleVersionKey} includes: aKey)
				ifFalse: [ aWritten at: aKey put: aValue ] ].
	reading
		ifNotNil: [ GtLPersistedKeys
				add: (GtLPersistedKeys unknownIn: reading dictionary besides: aWritten)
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
		question: 'Which file is this, in which format was it read, and where does an older one go before it is written in the current format?';
		items: [ {'File' -> file.
				'Format' -> format.
				'Read' -> (reading ifNil: [ 'not read yet' ]).
				'Backup of an older format' -> (backupFile ifNil: [ 'none' ])} ];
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

	^ reading := format read: (GtLAtomicFile on: file) readJson in: file parent
]

{ #category : 'accessing' }
GtLJsonFile >> readProblem [
	"Why the file must not be written over, or nil: it was read in a newer format."

	^ reading ifNotNil: [ :aReading | aReading readOnlyProblem ]
]

{ #category : 'accessing' }
GtLJsonFile >> reading [
	"How the file was last read or written: its version on disk, its dictionary in the current format and the steps that brought it there; nil before."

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
	"Writes aDictionary in the current format: the version first, then its keys, then the top-level keys of the file as read that it does not write. A file read as read-only is never written over; one of an older format is first copied to its backup, once; a compatible newer one keeps its version."

	| aWritten |
	self readProblem
		ifNotNil: [ :aProblem | ^ self error: file basename , ' is not written over: ' , aProblem ].
	aWritten := self currentFormatOf: aDictionary.
	self backUpOlderFileThan: (aWritten at: format versionKey).
	(GtLAtomicFile on: file) writeJson: aWritten.
	reading := GtLFormatReading
			format: format
			fileVersion: (aWritten at: format versionKey)
			dictionary: aWritten
			migrations: #().
	^ file
]

{ #category : 'private' }
GtLJsonFile >> writtenCompatibleVersion [
	^ (reading notNil and: [ reading isCompatibleNewer ])
		ifTrue: [ reading fileCompatibleVersion ]
		ifFalse: [ format compatibleVersion ]
]

{ #category : 'private' }
GtLJsonFile >> writtenVersion [
	"A compatible newer file keeps its format: its writer's additive keys stay its own."

	^ (reading notNil and: [ reading isCompatibleNewer ])
		ifTrue: [ reading fileVersion ]
		ifFalse: [ format version ]
]
