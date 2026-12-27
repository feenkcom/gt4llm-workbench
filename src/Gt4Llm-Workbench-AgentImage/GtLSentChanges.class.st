"
I am changes/sent.json, the list of the Epicea changes files that the workbench image keeps for a work session.

The workbench image writes a work session's own work into a changes file ({{gtClass:GtLEpiceaChangesFile}}) when the work would otherwise be lost: when the image quits without saving or is killed, and when Refresh or Update replaces the image. It then records the file in me with {{gtMethod:GtLSentChanges>>#record:changes:at:}}, after the file has its final name. At every start the agent image replays the files I list, in my order ({{gtMethod:GtLSentChanges>>#files}}), with the startup step {{gtClass:GtLApplySentChangesAction}}; a file I do not list (a partial write, an unknown file) is never replayed. The agent image only reads me.

Reading is tolerant: an absent or unreadable sent.json names no file. Writing is not: when sent.json cannot be read, or has a newer format, {{gtMethod:GtLSentChanges>>#readProblem}} says why, and recording or forgetting a file fails with that reason, so that no listed file is dropped by a rewrite. Keys a newer workbench added are kept when I write.
"
Class {
	#name : 'GtLSentChanges',
	#superclass : 'Object',
	#instVars : [
		'directory'
	],
	#category : 'Gt4Llm-Workbench-AgentImage-OwnWork',
	#package : 'Gt4Llm-Workbench-AgentImage',
	#tag : 'OwnWork'
}

{ #category : 'instance creation' }
GtLSentChanges class >> in: aSessionDirectory [
	^ self new setDirectory: aSessionDirectory / 'changes'
]

{ #category : 'accessing' }
GtLSentChanges class >> jsonFormat [
	<gtLJsonFormat: #durable>
	^ GtLFileFormat
		named: 'sent.json'
		version: 1
		migrations: #()
]

{ #category : 'accessing' }
GtLSentChanges >> entries [
	"Read tolerantly: an absent or unreadable record names nothing."

	| aDictionary |
	self recordFile exists ifFalse: [ ^ #() ].
	aDictionary := [ (GtLAtomicFile on: self recordFile) readJson ]
			on: Error
			do: [ :anError | ^ #() ].
	^ ((aDictionary at: 'files' ifAbsent: [ #() ])
		select: [ :each | each isDictionary and: [ (each at: 'name' ifAbsent: [ nil ]) isString ] ])
		asArray
]

{ #category : 'accessing' }
GtLSentChanges >> files [
	"The files to replay, in the order they were sent."

	^ (self entries
		collect: [ :each | GtLEpiceaChangesFile on: directory / (each at: 'name') ])
		select: [ :each | each file exists ]
]

{ #category : 'writing' }
GtLSentChanges >> forget: aChangesFile [
	| theEntries |
	(self includes: aChangesFile file basename) ifFalse: [ ^ self ].
	theEntries := self writableEntries
			reject: [ :each | (each at: 'name') = aChangesFile file basename ].
	self writeEntries: theEntries
]

{ #category : 'gt-extensions' }
GtLSentChanges >> gtFilesFor: aView [
	<gtView>
	self readProblem
		ifNotNil: [ :aProblem | 
			^ aView textEditor
				title: 'Sent files';
				priority: 10;
				question: 'Which files were sent to this session, and is each still there to be replayed at every start?';
				text: [ aProblem asString ] ].
	^ aView columnedList
		title: 'Sent files';
		priority: 10;
		question: 'Which files were sent to this session, and is each still there to be replayed at every start?';
		items: [ self entries ];
		column: 'File' text: [ :each | each at: 'name' ];
		column: 'Changes' text: [ :each | each at: 'changes' ifAbsent: [ '' ] ] width: 70;
		column: 'Sent at' text: [ :each | each at: 'sentAt' ifAbsent: [ '' ] ];
		column: 'Present'
			text: [ :each | (directory / (each at: 'name')) exists ifTrue: [ 'yes' ] ifFalse: [ 'missing' ] ]
			width: 70
]

{ #category : 'testing' }
GtLSentChanges >> includes: aBasename [
	^ self entries anySatisfy: [ :each | (each at: 'name') = aBasename ]
]

{ #category : 'accessing' }
GtLSentChanges >> jsonFile [
	^ GtLJsonFile on: self recordFile format: self class jsonFormat
]

{ #category : 'printing' }
GtLSentChanges >> printOn: aStream [
	aStream
		nextPutAll: 'Sent changes: ';
		nextPutAll: (', ' join: (self entries collect: [ :each | each at: 'name' ]))
]

{ #category : 'accessing' }
GtLSentChanges >> readProblem [
	"Why sent.json cannot be read or written, or nil. Readers read it tolerantly; a writer refuses to write over it, since the files it names would never be replayed again, or since a newer workbench wrote it."

	| aReading |
	self recordFile exists ifFalse: [ ^ nil ].
	aReading := [ self jsonFile read ]
			on: Error
			do: [ :anError | 
				^ 'sent.json is unreadable (' , anError messageText asString
					, '): repair it before changes are carried or kept' ].
	(aReading dictionary includesKey: 'files')
		ifFalse: [ ^ 'sent.json is unreadable (no files): repair it before changes are carried or kept' ].
	^ aReading readOnlyProblem
		ifNotNil: [ :aProblem | aProblem , ': changes are not carried or kept' ]
]

{ #category : 'actions' }
GtLSentChanges >> record: aChangesFile changes: aCount at: aDateAndTime [
	"Written by the workbench image once the file has its name: from now on every start replays it."

	| theEntries |
	theEntries := (self writableEntries
			reject: [ :each | (each at: 'name') = aChangesFile file basename ])
			asOrderedCollection.
	theEntries
		add: (OrderedDictionary new
				at: 'name' put: aChangesFile file basename;
				at: 'changes' put: aCount;
				at: 'sentAt' put: aDateAndTime printString;
				yourself).
	self writeEntries: theEntries
]

{ #category : 'accessing' }
GtLSentChanges >> recordFile [
	^ directory / 'sent.json'
]

{ #category : 'initialization' }
GtLSentChanges >> setDirectory: aDirectory [
	directory := aDirectory
]

{ #category : 'private' }
GtLSentChanges >> writableEntries [
	self readProblem ifNotNil: [ :aProblem | self error: aProblem ].
	^ self entries
]

{ #category : 'writing' }
GtLSentChanges >> writeEntries: theEntries [
	"The keys of the record that this writer does not know stay (GtLJsonFile)."

	| aFile |
	aFile := self jsonFile.
	aFile exists ifTrue: [ aFile read ].
	aFile
		write: (OrderedDictionary new
				at: 'files' put: theEntries asArray;
				yourself)
]
