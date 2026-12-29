"
I am the format of one kind of persisted JSON file or record: its name and its version.

A reader reads a parsed file through me ({{gtMethod:GtLFileFormat>>#read:}}) into a {{gtClass:GtLFormatReading}}; I build no model objects myself. A file without its version key is version 1, and one of an older version than mine is not read. Every format starts at version 1: how a version changes after the first release is the comment of {{gtMethod:GtLFileFormat class>>#named:version:}}.

A class declares its format on its class side, in a method marked `<gtLJsonFormat: aKind>`; {{gtMethod:GtLFileFormat class>>#declaredFormats}} lists them all. The kind says what a reader does with a file of a newer version ({{gtMethod:GtLFileFormat>>#newerFilePolicy}}): #durable, a file several writers change over time, is read and not written over; #record, written once, is left out with a problem; #lenient is read leniently, with a problem. A durable file is read and written through {{gtClass:GtLJsonFile}}; a record or lenient file is written through me ({{gtMethod:GtLFileFormat>>#write:toFile:}}), with my version, as {{gtClass:GtLCanonicalJson}} writes JSON.
"
Class {
	#name : 'GtLFileFormat',
	#superclass : 'Object',
	#instVars : [
		'name',
		'version',
		'versionKey',
		'kind'
	],
	#category : 'Gt4Llm-Host-Formats',
	#package : 'Gt4Llm-Host',
	#tag : 'Formats'
}

{ #category : 'accessing' }
GtLFileFormat class >> declaredBy: aClass selector: aSelector [
	"The format aClass declares on its class side with <gtLJsonFormat: aKind> in the method aSelector, with that kind."

	^ (aClass perform: aSelector)
		kind: (aClass class >> aSelector pragmaAt: #gtLJsonFormat:) arguments first;
		yourself
]

{ #category : 'accessing' }
GtLFileFormat class >> declaredFormats [
	"Every format a class declares on its class side with <gtLJsonFormat: aKind> (#durable, #record or #lenient), by file name: the list the Formats view of the workbench shows."

	^ (((Pragma allNamed: #gtLJsonFormat:)
		reject: [ :each | each methodClass isObsolete ])
		collect: [ :each | self declaredBy: each methodClass instanceSide selector: each methodSelector ])
		asArray sorted: [ :a :b | a name <= b name ]
]

{ #category : 'instance creation' }
GtLFileFormat class >> named: aName version: anInteger [
	"To change a file's shape after the first release: raise the version by one and add a way to read the older version in that change's own commit; until then every format is version 1. Raise the version only when a reader of the old version that keeps unknown keys would misread the new file or leave it inconsistent; a new key with a default is additive and needs no new version."

	^ self new setName: aName version: anInteger
]

{ #category : 'views' }
GtLFileFormat >> gtFormatFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Format';
		priority: 5;
		question: 'Which persisted file or record is this format, at which version, under which key, and what does this code do with a newer one?';
		items: [ {'Name' -> name.
				'Version' -> version printString.
				'Version key' -> self versionKey.
				'Kind' -> (kind ifNil: [ 'not declared' ]).
				'A newer one is' -> self newerFilePolicy} ];
		column: 'Fact'
			text: [ :each | each key ]
			width: 140;
		column: 'Value'
			text: [ :each | each value ifNil: [ '' ] ifNotNil: [ :aValue | aValue asString ] ]
]

{ #category : 'accessing' }
GtLFileFormat >> kind [
	"#durable (several writers over time: read-only when newer), #record (written once, never rewritten), #lenient (read leniently when newer, with a problem) or nil when the format was not declared."

	^ kind
]

{ #category : 'accessing' }
GtLFileFormat >> kind: aSymbol [
	kind := aSymbol
]

{ #category : 'accessing' }
GtLFileFormat >> name [
	^ name
]

{ #category : 'accessing' }
GtLFileFormat >> newerFilePolicy [
	"What a reader of this code does with a file of a newer format, by the kind the format was declared with."

	kind = #lenient ifTrue: [ ^ 'read leniently, with a problem' ].
	kind = #record ifTrue: [ ^ 'left out by its readers, with a problem' ].
	^ 'read, not written over'
]

{ #category : 'printing' }
GtLFileFormat >> printOn: aStream [
	aStream
		nextPutAll: name;
		nextPutAll: ' format ';
		print: version
]

{ #category : 'reading' }
GtLFileFormat >> read: aDictionary [
	"A file of an older version than mine is not read: every format is at its first version, and a change that raises a version says in the same change how the older one reads."

	| aVersion |
	aVersion := self versionOf: aDictionary.
	aVersion < version
		ifTrue: [ ^ self
				error: name , ' format ' , aVersion printString , ' is older than '
						, version printString , ': it is not read' ].
	^ GtLFormatReading
		format: self
		fileVersion: aVersion
		dictionary: aDictionary
]

{ #category : 'reading' }
GtLFileFormat >> readFile: aFile [
	^ self read: (GtLCanonicalJson readFile: aFile)
]

{ #category : 'initialization' }
GtLFileFormat >> setName: aName version: anInteger [
	name := aName.
	version := anInteger.
	versionKey := 'formatVersion'
]

{ #category : 'accessing' }
GtLFileFormat >> version [
	^ version
]

{ #category : 'accessing' }
GtLFileFormat >> versionKey [
	^ versionKey
]

{ #category : 'accessing' }
GtLFileFormat >> versionKey: aString [
	versionKey := aString
]

{ #category : 'reading' }
GtLFileFormat >> versionOf: aDictionary [
	| aVersion |
	aVersion := aDictionary at: versionKey ifAbsent: [ 1 ].
	aVersion isInteger
		ifFalse: [ ^ self
				error: name , ': ' , versionKey , ' is not an integer: ' , aVersion printString ].
	^ aVersion
]

{ #category : 'writing' }
GtLFileFormat >> versioned: aDictionary [
	"aDictionary as a file of mine is written: with my version under my version key."

	^ aDictionary copy
		at: versionKey put: version;
		yourself
]

{ #category : 'writing' }
GtLFileFormat >> write: aDictionary toFile: aFile [
	"A record or lenient file of mine: with my version, canonically and atomically (GtLCanonicalJson). A durable file is written through GtLJsonFile, which never writes over a newer one. Answers aFile."

	^ GtLCanonicalJson write: (self versioned: aDictionary) toFile: aFile
]
