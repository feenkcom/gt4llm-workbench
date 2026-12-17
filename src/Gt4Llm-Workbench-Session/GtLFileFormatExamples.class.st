"
I am the examples of the persisted formats of the files a session image reads and writes too: a GtLFileFormat brings an older dictionary to its current version step by step without touching what was parsed, a newer durable file is read-only and a newer status file is read leniently.
I need only the session package and memory file systems.
"
Class {
	#name : 'GtLFileFormatExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Session-Examples',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'Examples'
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
GtLFileFormatExamples >> baselineOfANewerFormatIsLeftOutWithAProblem [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.10 an Epicea baseline is a record of format 1: one of a newer format is left out of the baselines, as an unreadable one is, and both are named as problems'>
	| aSessionDirectory theBaselines |
	aSessionDirectory := FileSystem memory root / 'sessions' / 's1'.
	(GtLEpiceaBaseline
		vmSessionId: 'vm-1'
		head: 'store@1'
		at: (DateAndTime fromString: '2026-12-09T10:00:00+01:00'))
		writeIn: aSessionDirectory.
	self
		assert: ((GtLAtomicFile
				on: (GtLEpiceaBaseline directoryIn: aSessionDirectory) / 'vm-1.json')
				readJson at: 'formatVersion')
		equals: 1.
	(GtLAtomicFile
		on: (GtLEpiceaBaseline directoryIn: aSessionDirectory) / 'vm-2.json')
		writeJson: (OrderedDictionary new
				at: 'formatVersion' put: 2;
				at: 'vmSessionId' put: 'vm-2';
				at: 'heads' put: #('store@7');
				yourself).
	(GtLEpiceaBaseline directoryIn: aSessionDirectory) / 'vm-3.json'
		writeStreamDo: [ :aStream | aStream nextPutAll: '{"vmSessionId": ' ].
	theBaselines := GtLEpiceaBaseline allIn: aSessionDirectory.
	self
		assert: (theBaselines collect: [ :each | each vmSessionId ]) asArray
		equals: #('vm-1').
	self
		assert: (GtLEpiceaBaseline problemsIn: aSessionDirectory) asSortedCollection asArray
		equals: #('vm-2.json is left out: baseline format 2 is newer than 1: read-only' 'vm-3.json is left out: unreadable').
	^ theBaselines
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
GtLFileFormatExamples >> sentChangesKeepAKeyOfANewerWorkbenchAndANewerFormatRefusesToRecord [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.10 changes/sent.json has its format version: a key a newer workbench added at the top stays when a file is recorded; a sent.json of a newer format is read, and writers refuse to record or forget with the reason'>
	| aSessionDirectory aSent aRecord aFile anError |
	aSessionDirectory := FileSystem memory root / 'sessions' / 's1'.
	aSent := GtLSentChanges in: aSessionDirectory.
	aFile := GtLEpiceaChangesFile on: aSessionDirectory / 'changes' / 'send-1.ombu'.
	aSent
		record: aFile
		changes: 3
		at: (DateAndTime fromString: '2026-12-09T10:00:00+01:00').
	aRecord := (GtLAtomicFile on: aSent recordFile) readJson.
	self assert: (aRecord at: 'formatVersion') equals: 1.
	aRecord at: 'carriedBy' put: 'a newer workbench'.
	(GtLAtomicFile on: aSent recordFile) writeJson: aRecord.
	aSent
		record: (GtLEpiceaChangesFile
				on: aSessionDirectory / 'changes' / 'unsaved-1.ombu')
		changes: 1
		at: (DateAndTime fromString: '2026-12-09T11:00:00+01:00').
	aRecord := (GtLAtomicFile on: aSent recordFile) readJson.
	self assert: (aRecord at: 'carriedBy') equals: 'a newer workbench'.
	self assert: (aRecord at: 'files') size equals: 2.
	self rewrite: aSent recordFile asFormat: 2.
	self assert: aSent entries size equals: 2.
	self
		assert: aSent readProblem
		equals: 'sent.json format 2 is newer than 1: read-only: changes are not carried or kept'.
	anError := [ aSent forget: aFile.
		nil ] on: Error do: [ :each | each ].
	self assert: anError messageText equals: aSent readProblem.
	self
		assert: ((GtLAtomicFile on: aSent recordFile) readJson at: 'files') size
		equals: 2.
	^ aSent
]

{ #category : 'examples' }
GtLFileFormatExamples >> statusOfANewerSessionPackageIsReadLeniently [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.10 startup-status.json names the protocol of the session package that wrote it and the session.json format its code reads; a status of a newer protocol is read, with a problem that says so'>
	| aStatus aWritten aNewer |
	aStatus := GtLImageStatus new
			state: #ready;
			yourself.
	aWritten := aStatus asDictionary.
	self
		assert: (aWritten at: 'protocolVersion')
		equals: GtLImageStatus protocolVersion.
	self
		assert: (aWritten at: 'descriptorFormat')
		equals: GtLWorkSessionDescriptor currentFormatVersion.
	self
		assert: ((GtLImageStatus fromDictionary: aWritten)
				readsDescriptorFormat: GtLWorkSessionDescriptor currentFormatVersion).
	self assert: (GtLImageStatus fromDictionary: aWritten) problems isEmpty.
	aNewer := GtLImageStatus
			fromDictionary: (aWritten copy
					at: 'protocolVersion' put: GtLImageStatus protocolVersion + 1;
					at: 'lateKey' put: 'kept';
					yourself).
	self assert: aNewer state equals: #ready.
	self assert: (aNewer problems first includesSubstring: 'newer session package').
	self assert: (aNewer asDictionary at: 'lateKey') equals: 'kept'.
	self
		assert: ((GtLImageStatus
				fromDictionary: (aWritten copy
						removeKey: 'descriptorFormat';
						yourself))
				readsDescriptorFormat: GtLWorkSessionDescriptor currentFormatVersion) not.
	^ aNewer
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
