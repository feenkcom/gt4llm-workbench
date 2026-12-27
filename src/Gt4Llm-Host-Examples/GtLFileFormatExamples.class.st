"
I test the persisted formats of files: how an older file is brought to the current format, and what is done with a newer one.

They cover:
- migration: a {{gtClass:GtLFileFormat}} runs its steps in order from the file's version and never changes the parsed dictionary ({{gtMethod:GtLFileFormatExamples>>#stepsRunInOrderFromTheFileVersion}})
- a missing step: a file the format has no step from is refused, never answered half migrated ({{gtMethod:GtLFileFormatExamples>>#aMissingStepIsAnErrorNotAHalfMigratedFile}})
- a newer durable file is read as it is and is read-only, with a problem that names both versions
- writing: a {{gtClass:GtLJsonFile}} writes the current format, version first, backs up an older file once before it writes over it, and never writes over a newer file ({{gtMethod:GtLFileFormatExamples>>#aJsonFileWritesTheCurrentFormatAndBacksUpAnOlderFileOnce}})
- unknown keys: a JSON file keeps the top-level keys its writer does not write

They need only the host package and memory file systems. Most read {{gtMethod:GtLFileFormatExamples>>#threeVersionFormat}}, a format whose key was renamed and then moved into a group.

{{gtExample:GtLFileFormatExamples>>#stepsRunInOrderFromTheFileVersion|codeExpanded=false|previewExpanded=true|previewHeight=200}}

{{gtExample:GtLFileFormatExamples>>#aJsonFileWritesTheCurrentFormatAndBacksUpAnOlderFileOnce|codeExpanded=false|previewExpanded=true|previewHeight=200}}
"
Class {
	#name : 'GtLFileFormatExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Host-Examples-Formats',
	#package : 'Gt4Llm-Host-Examples',
	#tag : 'Formats'
}

{ #category : 'examples' }
GtLFileFormatExamples >> aJsonFileWritesTheCurrentFormatAndBacksUpAnOlderFileOnce [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.10 a durable JSON file is read through its format and written in the current one: the version first, then the writer''s keys, then the top-level keys of the file that the writer does not write; before an older file is first written in the current format it is copied to its backup, once; a file of a newer format is never written over'>
	| aRoot aFile aJsonFile aBackup aWritten aNewer |
	aRoot := FileSystem memory root.
	aFile := aRoot / 'example.json'.
	aBackup := aRoot / 'backups' / 'format-migration-1' / 'example.json'.
	(GtLAtomicFile on: aFile)
		writeJson: (OrderedDictionary new
				at: 'color' put: 'blue';
				at: 'clientKey' put: 'kept';
				yourself).
	aJsonFile := (GtLJsonFile on: aFile format: self threeVersionFormat)
			backupFile: aBackup;
			yourself.
	self assert: aJsonFile read isMigrated.
	aJsonFile
		write: (OrderedDictionary new
				at: 'appearance' put: (aJsonFile reading dictionary at: 'appearance');
				yourself).
	aWritten := (GtLAtomicFile on: aFile) readJson.
	self
		assert: aWritten keys asArray
		equals: #('formatVersion' 'appearance' 'clientKey').
	self assert: (aWritten at: 'formatVersion') equals: 3.
	self assert: ((GtLAtomicFile on: aBackup) readJson at: 'color') equals: 'blue'.
	aJsonFile
		write: (OrderedDictionary new
				at: 'appearance' put: 'changed';
				yourself).
	self
		assert: ((GtLAtomicFile on: aBackup) readJson includesKey: 'formatVersion') not.
	self assert: aBackup parent children size equals: 1.
	aNewer := aWritten copy
			at: 'formatVersion' put: 4;
			yourself.
	(GtLAtomicFile on: aFile) writeJson: aNewer.
	aJsonFile read.
	self
		assert: aJsonFile readProblem
		equals: 'example.json format 4 is newer than 3: read-only'.
	self
		assert: ([ aJsonFile write: OrderedDictionary new.
			nil ] on: Error do: [ :anError | anError messageText ])
		equals: 'example.json is not written over: example.json format 4 is newer than 3: read-only'.
	self assert: (GtLAtomicFile on: aFile) readJson equals: aNewer.
	^ aJsonFile
]

{ #category : 'examples' }
GtLFileFormatExamples >> aMissingStepIsAnErrorNotAHalfMigratedFile [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.10 a format that has no step from the file''s version refuses to read it, rather than answering a dictionary between two formats'>
	| aFormat anError |
	aFormat := GtLFileFormat
			named: 'gap.json'
			version: 3
			migrations: {GtLBlockFormatMigration
						from: 2
						description: 'nothing'
						do: [ :aDictionary :aContext | aDictionary ]}.
	anError := [ aFormat read: Dictionary new.
		nil ] on: Error do: [ :each | each ].
	self
		assert: anError messageText
		equals: 'gap.json has no migration from format 1'.
	^ anError
]

{ #category : 'examples' }
GtLFileFormatExamples >> aStepNeverChangesTheParsedDictionary [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.10 the steps work on a copy: the dictionary that was parsed stays as it is on disk, so a writer can still merge against it'>
	| aParsed aCopy aReading |
	aParsed := OrderedDictionary new
			at: 'color' put: 'blue';
			at: 'nested'
				put: (OrderedDictionary new
						at: 'a' put: 1;
						yourself);
			yourself.
	aCopy := GtLAtomicFile jsonFromString: (GtLAtomicFile jsonStringOf: aParsed).
	aReading := self threeVersionFormat read: aParsed.
	self assert: aReading isMigrated.
	self assert: aParsed equals: aCopy.
	self assert: (aReading dictionary at: 'nested') ~~ (aParsed at: 'nested').
	^ aReading
]

{ #category : 'examples' }
GtLFileFormatExamples >> newerDurableFileIsReadOnly [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.10 a file of a newer format is read as it is, never migrated: a durable file becomes read-only with a problem naming both versions'>
	| aNewer aDurable |
	aNewer := OrderedDictionary new
			at: 'formatVersion' put: 4;
			at: 'colour' put: 'blue';
			yourself.
	aDurable := self threeVersionFormat read: aNewer.
	self assert: aDurable isNewer.
	self assert: aDurable isReadOnly.
	self assert: aDurable dictionary == aNewer.
	self
		assert: aDurable problems
		equals: #('example.json format 4 is newer than 3: read-only').
	^ aDurable
]

{ #category : 'fixtures' }
GtLFileFormatExamples >> rewrite: aFile asFormat: anInteger [
	"As a newer workbench leaves aFile: its keys under the format version anInteger."

	| aDictionary |
	aDictionary := (GtLAtomicFile on: aFile) readJson.
	aDictionary at: 'formatVersion' put: anInteger.
	(GtLAtomicFile on: aFile) writeJson: aDictionary.
	^ aDictionary
]

{ #category : 'examples' }
GtLFileFormatExamples >> stepsRunInOrderFromTheFileVersion [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.10 a file of an older format is brought to the current one by its steps, one version at a time from the version on disk (absent is 1); the reading names the steps; a file of the current format runs none'>
	| aFormat aReading |
	aFormat := self threeVersionFormat.
	aReading := aFormat
			read: (OrderedDictionary new
					at: 'color' put: 'blue';
					at: 'name' put: 'kept';
					yourself).
	self assert: aReading fileVersion equals: 1.
	self assert: aReading isMigrated.
	self
		assert: (aReading appliedMigrations collect: [ :each | each fromVersion ]) asArray
		equals: #(1 2).
	self
		assert: aReading dictionary
		equals: (OrderedDictionary new
				at: 'name' put: 'kept';
				at: 'formatVersion' put: 3;
				at: 'appearance'
					put: (OrderedDictionary new
							at: 'colour' put: 'blue';
							yourself);
				yourself).
	self
		assert: ((aFormat
				read: (OrderedDictionary new
						at: 'formatVersion' put: 2;
						at: 'colour' put: 'red';
						yourself)) appliedMigrations collect: [ :each | each fromVersion ])
				asArray
		equals: #(2).
	self assert: (aFormat read: aReading dictionary) appliedMigrations isEmpty.
	self assert: aReading problems isEmpty.
	^ aReading
]

{ #category : 'private' }
GtLFileFormatExamples >> threeVersionFormat [
	"A format whose key was renamed (1 → 2) and then moved into a group (2 → 3)."

	^ GtLFileFormat
		named: 'example.json'
		version: 3
		migrations: {GtLBlockFormatMigration
					from: 2
					description: 'the colour moves into the appearance'
					do: [ :aDictionary :aContext | 
						aDictionary
							at: 'appearance'
								put: (OrderedDictionary new
										at: 'colour' put: (aDictionary at: 'colour');
										yourself);
							removeKey: 'colour'.
						aDictionary ].
				GtLBlockFormatMigration
					from: 1
					description: 'color is spelled colour'
					do: [ :aDictionary :aContext | 
						aDictionary
							at: 'colour' put: (aDictionary at: 'color');
							removeKey: 'color'.
						aDictionary ]}
]
