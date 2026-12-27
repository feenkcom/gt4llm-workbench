"
I am the format of one kind of persisted JSON file or record: its name, its version and the steps that bring an older file to that version.

A reader reads a parsed file through me ({{gtMethod:GtLFileFormat>>#read:in:}}) into a {{gtClass:GtLFormatReading}}. The steps, one {{gtClass:GtLFormatMigration}} per version, run on a copy of the parsed dictionary, so the model only ever reads the current shape and never builds objects from an older one; I build no model objects myself. A file without its version key is version 1.

A class declares its format on its class side, in a method marked `<gtLJsonFormat: aKind>`; {{gtMethod:GtLFileFormat class>>#declaredFormats}} lists them all. The kind says what a reader does with a file of a newer version ({{gtMethod:GtLFileFormat>>#newerFilePolicy}}): #durable, a file several writers change over time, is read and not written over unless it says it is compatible; #record, written once, is left out with a problem; #lenient is read leniently, with a problem. A version that only adds keys can say so ({{gtMethod:GtLFileFormat>>#compatibleVersion:}}), so the readers of older versions may still write its files back.

How to change a file's shape is the comment of {{gtMethod:GtLFileFormat class>>#named:version:migrations:}}. A durable file is read and written through {{gtClass:GtLJsonFile}}.
"
Class {
	#name : 'GtLFileFormat',
	#superclass : 'Object',
	#instVars : [
		'name',
		'version',
		'migrations',
		'versionKey',
		'kind',
		'compatibleVersion',
		'olderFileReason'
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
	"Every format a class declares on its class side with <gtLJsonFormat: aKind> (#durable, #record or #lenient), by file name: the list the Formats view of the workbench shows and a migration tool walks."

	^ (((Pragma allNamed: #gtLJsonFormat:) reject: [ :each | each methodClass isObsolete ])
		collect: [ :each | self declaredBy: each methodClass instanceSide selector: each methodSelector ])
		asArray sorted: [ :a :b | a name <= b name ]
]

{ #category : 'instance creation' }
GtLFileFormat class >> named: aName version: anInteger migrations: aCollection [
	"To change a file's shape: write a GtLFormatMigration from the current version, add it to the owner's format and raise the version by one; the model then reads only the new shape. Raise the version only when a reader of the old version that keeps unknown keys would misread the new file or leave it inconsistent; a new key with a default is additive and needs no step. A newer version whose changes older readers may still write over sets compatibleVersion: to the oldest such version."

	^ self new
		setName: aName
		version: anInteger
		migrations: aCollection
]

{ #category : 'accessing' }
GtLFileFormat >> compatibleVersion [
	"The oldest format whose readers read and write my files safely: their keys keep their shape, so such a reader that keeps unknown keys may write a file of mine back. My own version unless a format raised it with additive keys only."

	^ compatibleVersion ifNil: [ version ]
]

{ #category : 'accessing' }
GtLFileFormat >> compatibleVersion: anInteger [
	compatibleVersion := anInteger
]

{ #category : 'accessing' }
GtLFileFormat >> compatibleVersionKey [
	"The key under which a file says the oldest format compatible with it; a file without it is compatible with its own format only."

	^ 'compatibleFormat'
]

{ #category : 'gt-extensions' }
GtLFileFormat >> gtMigrationsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Migrations';
		priority: 10;
		question: 'How does an older file of this kind become the current one?';
		items: [ migrations asArray ];
		column: 'From'
			text: [ :each | each fromVersion printString ]
			width: 50;
		column: 'To'
			text: [ :each | each toVersion printString ]
			width: 50;
		column: 'What changes' text: [ :each | each description ]
]

{ #category : 'accessing' }
GtLFileFormat >> kind [
	"#durable (several writers over time: migrated, read-only when newer), #record (written once, never rewritten), #lenient (read leniently when newer, with a problem) or nil when the format was not declared."

	^ kind
]

{ #category : 'accessing' }
GtLFileFormat >> kind: aSymbol [
	kind := aSymbol
]

{ #category : 'accessing' }
GtLFileFormat >> migrations [
	^ migrations
]

{ #category : 'reading' }
GtLFileFormat >> migrationsFrom: aVersion [
	^ (aVersion to: version - 1)
		collect: [ :aFrom | 
			migrations
				detect: [ :each | each fromVersion = aFrom ]
				ifNone: [ self
						error: (olderFileReason
								ifNil: [ name , ' has no migration from format ' , aFrom printString ]
								ifNotNil: [ :aReason | name , ' of format ' , aFrom printString , ' ' , aReason ]) ] ]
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
	^ 'read, not written over unless it says it is compatible'
]

{ #category : 'accessing' }
GtLFileFormat >> olderFilePolicy [
	"What a reader of this code does with a file of an older format."

	^ self stepsDescription
		ifEmpty: [ 'read as written' ]
		ifNotEmpty: [ :aDescription | 'migrated: ' , aDescription ]
]

{ #category : 'accessing' }
GtLFileFormat >> olderFileReason: aString [
	"Why a file older than my oldest migration is not read, and what to do instead; said in place of the missing migration."

	olderFileReason := aString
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
	^ self read: aDictionary in: nil
]

{ #category : 'reading' }
GtLFileFormat >> read: aDictionary in: aContext [
	"The parsed dictionary is copied once before the steps: it stays the base the merge of the writer needs."

	| aVersion theSteps aMigrated |
	aVersion := self versionOf: aDictionary.
	theSteps := aVersion >= version
			ifTrue: [ #() ]
			ifFalse: [ self migrationsFrom: aVersion ].
	theSteps
		ifEmpty: [ ^ GtLFormatReading
				format: self
				fileVersion: aVersion
				dictionary: aDictionary
				migrations: #() ].
	aMigrated := GtLAtomicFile
			jsonFromString: (GtLAtomicFile jsonStringOf: aDictionary).
	theSteps
		do: [ :each | 
			aMigrated := each migrate: aMigrated in: aContext.
			aMigrated at: versionKey put: each toVersion ].
	^ GtLFormatReading
		format: self
		fileVersion: aVersion
		dictionary: aMigrated
		migrations: theSteps
]

{ #category : 'reading' }
GtLFileFormat >> readFile: aFile [
	^ self read: (GtLAtomicFile on: aFile) readJson in: aFile parent
]

{ #category : 'initialization' }
GtLFileFormat >> setName: aName version: anInteger migrations: aCollection [
	name := aName.
	version := anInteger.
	migrations := aCollection asArray.
	versionKey := 'formatVersion'
]

{ #category : 'accessing' }
GtLFileFormat >> stepsDescription [
	^ ', '
		join: (migrations
				collect: [ :each | each fromVersion printString , ' → ' , each toVersion printString ])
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
