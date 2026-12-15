"
I am the record of the Epicea code a work session was sent (changes/sent.json): the ombu files in the order they were sent. At every start the session image replays, in my order, each file I list that it does not already hold (GtLHeldChanges), so an image that was killed or quit without saving replays all of them; a file I do not list (a partial write, an unknown file) is never replayed. The manager writes me after the ombu file got its name; the image only reads me.
"
Class {
	#name : 'GtLSentChanges',
	#superclass : 'Object',
	#instVars : [
		'directory'
	],
	#category : 'Gt4Llm-Workbench-Session-Transfer',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'Transfer'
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

{ #category : 'accessing' }
GtLSentChanges >> nextSyncFile [
	"Numbered from the record, not from the files that exist: a partial file of a failed sync is overwritten."

	^ GtLEpiceaChangesFile
		on: directory
				/ ('sync-'
						, ((self entries count: [ :each | (each at: 'name') beginsWith: 'sync-' ]) + 1)
								printString , '.ombu')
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
					, '): repair it before changes are sent or carried' ].
	(aReading dictionary includesKey: 'files')
		ifFalse: [ ^ 'sent.json is unreadable (no files): repair it before changes are sent or carried' ].
	^ aReading readOnlyProblem
		ifNotNil: [ :aProblem | aProblem , ': changes are not sent or carried' ]
]

{ #category : 'actions' }
GtLSentChanges >> record: aChangesFile changes: aCount at: aDateAndTime [
	"Written by the manager once the file has its name: from now on every start replays it."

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
