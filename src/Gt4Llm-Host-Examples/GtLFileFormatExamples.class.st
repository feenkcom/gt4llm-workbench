"
I test the persisted formats of files: how a file of each version is read, and what is done with a newer one.

They cover:
- reading: a file without its version key is version 1, and one of an older version than its format is refused ({{gtMethod:GtLFileFormatExamples>>#aFileWithoutAVersionIsVersionOneAndAnOlderOneIsNotRead}})
- a newer durable file is read as it is and is read-only, with a problem that says a newer or an unreleased workbench wrote it ({{gtMethod:GtLFileFormatExamples>>#newerDurableFileIsReadOnly}})
- writing: a {{gtClass:GtLJsonFile}} writes its format, version first, keeps the top-level keys its writer does not write, and never writes over a newer file ({{gtMethod:GtLFileFormatExamples>>#aJsonFileWritesItsFormatAndNeverWritesOverANewerFile}})

They need only the host package and memory file systems, and read {{gtMethod:GtLFileFormatExamples>>#exampleFormat}}, a durable format at version 1.

{{gtExample:GtLFileFormatExamples>>#aJsonFileWritesItsFormatAndNeverWritesOverANewerFile|codeExpanded=false|previewExpanded=true|previewHeight=200}}
"
Class {
	#name : 'GtLFileFormatExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Host-Examples-Formats',
	#package : 'Gt4Llm-Host-Examples',
	#tag : 'Formats'
}

{ #category : 'examples' }
GtLFileFormatExamples >> aFileWithoutAVersionIsVersionOneAndAnOlderOneIsNotRead [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.10 a file without its version key reads as version 1; a version below the format''s is refused, never read as the current one'>
	| aReading anError |
	aReading := self exampleFormat
			read: (OrderedDictionary new
					at: 'color' put: 'blue';
					yourself).
	self assert: aReading fileVersion equals: 1.
	self assert: aReading isNewer not.
	self assert: aReading problems isEmpty.
	anError := [ self exampleFormat
			read: (OrderedDictionary new
					at: 'formatVersion' put: 0;
					yourself).
		nil ] on: Error do: [ :each | each ].
	self
		assert: anError messageText
		equals: 'example.json format 0 is older than 1: it is not read'.
	^ aReading
]

{ #category : 'examples' }
GtLFileFormatExamples >> aJsonFileWritesItsFormatAndNeverWritesOverANewerFile [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.10 a durable JSON file is read through its format and written in it, its keys sorted: the version, the writer''s keys and the top-level keys of the file that the writer does not write; a file of a newer format is never written over'>
	| aRoot aFile aJsonFile aWritten aNewer |
	aRoot := FileSystem memory root.
	aFile := aRoot / 'example.json'.
	GtLCanonicalJson
		write: (OrderedDictionary new
				at: 'color' put: 'blue';
				at: 'clientKey' put: 'kept';
				yourself)
		toFile: aFile.
	aJsonFile := GtLJsonFile on: aFile format: self exampleFormat.
	self assert: aJsonFile read fileVersion equals: 1.
	aJsonFile
		write: (OrderedDictionary new
				at: 'color' put: 'red';
				yourself).
	aWritten := GtLCanonicalJson readFile: aFile.
	self
		assert: aWritten keys asArray
		equals: #('clientKey' 'color' 'formatVersion').
	self assert: (aWritten at: 'formatVersion') equals: 1.
	self assert: (aWritten at: 'clientKey') equals: 'kept'.
	self assert: aRoot children size equals: 1.
	aNewer := aWritten copy
			at: 'formatVersion' put: 2;
			yourself.
	GtLCanonicalJson write: aNewer toFile: aFile.
	aJsonFile read.
	self
		assert: aJsonFile readProblem
		equals: 'example.json format 2 was written by a newer or an unreleased workbench (this one reads format 1): read-only'.
	self
		assert: ([ aJsonFile write: OrderedDictionary new.
			nil ] on: Error do: [ :anError | anError messageText ])
		equals: 'example.json is not written over: ' , aJsonFile readProblem.
	self assert: (GtLCanonicalJson readFile: aFile) equals: aNewer.
	^ aJsonFile
]

{ #category : 'fixtures' }
GtLFileFormatExamples >> exampleFormat [
	"A durable format at version 1, as every format of the workbench is."

	^ (GtLFileFormat named: 'example.json' version: 1)
		kind: #durable;
		yourself
]

{ #category : 'examples' }
GtLFileFormatExamples >> newerDurableFileIsReadOnly [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.10 a file of a newer format is read as it is: a durable file becomes read-only with a problem that says a newer or an unreleased workbench wrote it, and names both versions'>
	| aNewer aDurable |
	aNewer := OrderedDictionary new
			at: 'formatVersion' put: 3;
			at: 'colour' put: 'blue';
			yourself.
	aDurable := self exampleFormat read: aNewer.
	self assert: aDurable isNewer.
	self assert: aDurable isReadOnly.
	self assert: aDurable dictionary == aNewer.
	self
		assert: aDurable problems
		equals: #('example.json format 3 was written by a newer or an unreleased workbench (this one reads format 1): read-only').
	^ aDurable
]

{ #category : 'fixtures' }
GtLFileFormatExamples >> rewrite: aFile asFormat: anInteger [
	"As a newer workbench leaves aFile: its keys under the format version anInteger."

	| aDictionary |
	aDictionary := GtLCanonicalJson readFile: aFile.
	aDictionary at: 'formatVersion' put: anInteger.
	GtLCanonicalJson write: aDictionary toFile: aFile.
	^ aDictionary
]
