"
I am the result of reading one file through its format.

I hold the version found on disk, the dictionary in the current format (for a newer file, the file's own) and the steps that brought it there ({{gtMethod:GtLFormatReading>>#appliedMigrations}}), which my Steps view lists. I tell the file's owner what it may do:
- a migrated file ({{gtMethod:GtLFormatReading>>#isMigrated}}) is written back by its owner in the current format
- a newer file that does not say it is compatible with this format ({{gtMethod:GtLFormatReading>>#isIncompatibleNewer}}) is my one problem and must not be written over ({{gtMethod:GtLFormatReading>>#readOnlyProblem}})
- a compatible newer file is read and written with its newer keys kept

{{gtClass:GtLFileFormat}} makes me; {{gtClass:GtLJsonFile}} keeps the last one.
"
Class {
	#name : 'GtLFormatReading',
	#superclass : 'Object',
	#instVars : [
		'format',
		'fileVersion',
		'dictionary',
		'appliedMigrations'
	],
	#category : 'Gt4Llm-Host-Formats',
	#package : 'Gt4Llm-Host',
	#tag : 'Formats'
}

{ #category : 'instance creation' }
GtLFormatReading class >> format: aFileFormat fileVersion: anInteger dictionary: aDictionary migrations: theMigrations [
	^ self new
		setFormat: aFileFormat
		fileVersion: anInteger
		dictionary: aDictionary
		migrations: theMigrations
]

{ #category : 'accessing' }
GtLFormatReading >> appliedMigrations [
	^ appliedMigrations
]

{ #category : 'accessing' }
GtLFormatReading >> compatibilityNote [
	"What a compatible newer file means for its readers, or nil."

	self isCompatibleNewer ifFalse: [ ^ nil ].
	^ format name , ' format ' , fileVersion printString , ' is newer than '
		, format version printString , ' but compatible with format '
		, self fileCompatibleVersion printString
		, ': read and written, its newer keys kept'
]

{ #category : 'accessing' }
GtLFormatReading >> dictionary [
	"The file's dictionary in the current format; for a newer file, the file's own."

	^ dictionary
]

{ #category : 'accessing' }
GtLFormatReading >> fileCompatibleVersion [
	"The oldest format the file says it is compatible with: its own format unless its writer said an older one."

	| aVersion |
	aVersion := dictionary at: format compatibleVersionKey ifAbsent: [ nil ].
	^ aVersion isInteger ifTrue: [ aVersion ] ifFalse: [ fileVersion ]
]

{ #category : 'accessing' }
GtLFormatReading >> fileVersion [
	^ fileVersion
]

{ #category : 'accessing' }
GtLFormatReading >> format [
	^ format
]

{ #category : 'gt-extensions' }
GtLFormatReading >> gtJsonFor: aView [
	<gtView>
	^ aView textEditor
		title: 'JSON';
		priority: 20;
		question: 'What does the file say in the current format?';
		aptitude: BrGlamorousCodeEditorAptitude;
		text: [ GtLAtomicFile jsonStringOf: dictionary ]
]

{ #category : 'gt-extensions' }
GtLFormatReading >> gtStepsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Steps';
		priority: 10;
		question: 'Which format was on disk, and which steps brought it to the current one?';
		items: [ appliedMigrations ];
		column: 'From'
			text: [ :each | each fromVersion printString ]
			width: 50;
		column: 'To'
			text: [ :each | each toVersion printString ]
			width: 50;
		column: 'What changed' text: [ :each | each description ]
]

{ #category : 'testing' }
GtLFormatReading >> isCompatibleNewer [
	"A newer file whose writer says that readers of this format may read and write it: its newer keys are additive and kept."

	^ self isNewer and: [ self fileCompatibleVersion <= format version ]
]

{ #category : 'testing' }
GtLFormatReading >> isIncompatibleNewer [
	"A newer file whose writer did not say that readers of this format may write it: the one case of a problem, and of a durable file that is not written over."

	^ self isNewer and: [ self isCompatibleNewer not ]
]

{ #category : 'testing' }
GtLFormatReading >> isMigrated [
	"Steps changed what the file holds: its owner writes it back in the current format."

	^ appliedMigrations notEmpty
]

{ #category : 'testing' }
GtLFormatReading >> isNewer [
	^ fileVersion > format version
]

{ #category : 'testing' }
GtLFormatReading >> isReadOnly [
	^ self isIncompatibleNewer
]

{ #category : 'accessing' }
GtLFormatReading >> newerProblem [
	^ format name , ' format ' , fileVersion printString , ' is newer than '
		, format version printString , ': read-only'
]

{ #category : 'printing' }
GtLFormatReading >> printOn: aStream [
	aStream
		nextPutAll: format name;
		nextPutAll: ' read: ';
		nextPutAll: self summary
]

{ #category : 'accessing' }
GtLFormatReading >> problems [
	self isIncompatibleNewer ifFalse: [ ^ #() ].
	^ {self newerProblem}
]

{ #category : 'accessing' }
GtLFormatReading >> readOnlyProblem [
	"Why the file must not be written over, or nil: a durable file of a newer format that is not compatible."

	^ self isReadOnly ifTrue: [ self newerProblem ] ifFalse: [ nil ]
]

{ #category : 'initialization' }
GtLFormatReading >> setFormat: aFileFormat fileVersion: anInteger dictionary: aDictionary migrations: theMigrations [
	format := aFileFormat.
	fileVersion := anInteger.
	dictionary := aDictionary.
	appliedMigrations := theMigrations asArray
]

{ #category : 'accessing' }
GtLFormatReading >> summary [
	^ String
		streamContents: [ :aStream | 
			aStream
				nextPutAll: 'format ';
				print: fileVersion.
			self isMigrated
				ifTrue: [ aStream nextPutAll: ', migrated by: '.
					appliedMigrations
						do: [ :each | 
							aStream
								nextPutAll: format name;
								space;
								print: each ]
						separatedBy: [ aStream nextPutAll: '; ' ] ].
			self compatibilityNote
				ifNotNil: [ :aNote | 
					aStream
						nextPutAll: ', ';
						nextPutAll: aNote ].
			self problems
				do: [ :each | 
					aStream
						nextPutAll: ', ';
						nextPutAll: each ] ]
]
