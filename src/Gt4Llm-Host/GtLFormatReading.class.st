"
I am the result of reading one file through its format: the version found on disk and the file's dictionary.

I tell the file's owner what it may do: a newer file ({{gtMethod:GtLFormatReading>>#isNewer}}), one written by a newer or an unreleased workbench, is my one problem and must not be written over ({{gtMethod:GtLFormatReading>>#readOnlyProblem}}).

{{gtClass:GtLFileFormat}} makes me; {{gtClass:GtLJsonFile}} keeps the last one.
"
Class {
	#name : 'GtLFormatReading',
	#superclass : 'Object',
	#instVars : [
		'format',
		'fileVersion',
		'dictionary'
	],
	#category : 'Gt4Llm-Host-Formats',
	#package : 'Gt4Llm-Host',
	#tag : 'Formats'
}

{ #category : 'instance creation' }
GtLFormatReading class >> format: aFileFormat fileVersion: anInteger dictionary: aDictionary [
	^ self new
		setFormat: aFileFormat
		fileVersion: anInteger
		dictionary: aDictionary
]

{ #category : 'accessing' }
GtLFormatReading >> dictionary [
	"The file's dictionary as parsed."

	^ dictionary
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
		question: 'What does the file say?';
		aptitude: BrGlamorousCodeEditorAptitude;
		text: [ GtLCanonicalJson textOf: dictionary ]
]

{ #category : 'gt-extensions' }
GtLFormatReading >> gtReadingFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Reading';
		priority: 10;
		question: 'Which format version was the file in, which version does this code read, and may the file be written over?';
		items: [ {'Format' -> format name.
				'File version' -> fileVersion printString.
				'This code reads' -> format version printString.
				'Written over'
					-> (self readOnlyProblem
							ifNil: [ 'yes' ]
							ifNotNil: [ :aProblem | 'no: ' , aProblem ])} ];
		column: 'Fact'
			text: [ :each | each key ]
			width: 140;
		column: 'Value' text: [ :each | each value ]
]

{ #category : 'testing' }
GtLFormatReading >> isNewer [
	^ fileVersion > format version
]

{ #category : 'testing' }
GtLFormatReading >> isReadOnly [
	"A newer file must not be written over: its writer may have meant something this code does not know."

	^ self isNewer
]

{ #category : 'accessing' }
GtLFormatReading >> newerProblem [
	^ format name , ' format ' , fileVersion printString
		, ' was written by a newer or an unreleased workbench (this one reads format '
		, format version printString , '): read-only'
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
	self isNewer ifFalse: [ ^ #() ].
	^ {self newerProblem}
]

{ #category : 'accessing' }
GtLFormatReading >> readOnlyProblem [
	"Why the file must not be written over, or nil: a durable file of a newer format."

	^ self isReadOnly ifTrue: [ self newerProblem ] ifFalse: [ nil ]
]

{ #category : 'initialization' }
GtLFormatReading >> setFormat: aFileFormat fileVersion: anInteger dictionary: aDictionary [
	format := aFileFormat.
	fileVersion := anInteger.
	dictionary := aDictionary
]

{ #category : 'accessing' }
GtLFormatReading >> summary [
	^ String
		streamContents: [ :aStream | 
			aStream
				nextPutAll: 'format ';
				print: fileVersion.
			self problems
				do: [ :each | 
					aStream
						nextPutAll: ', ';
						nextPutAll: each ] ]
]
