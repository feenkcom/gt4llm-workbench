"
I am a target's journal: one JSON line per event of each operation, the record that a restart reads back to tell what ran, what was interrupted and what is left to undo.

An operation appends its own events ({{gtMethod:GtLJournal>>#append:}}). I am a required record, not a subscriber, so an operation is admitted only when its started line is written. Every line is a record of my line format ({{gtMethod:GtLJournal class>>#lineFormat}}); a client also writes lines of no operation ({{gtMethod:GtLJournal>>#appendOther:time:data:}}) and declares their events ({{gtMethod:GtLJournal>>#otherEvents:}}).

A line that cannot be written signals {{gtClass:GtLJournalUnavailable}}, never another error. I write only while my write policy allows it ({{gtMethod:GtLJournal>>#writePolicy:}}: the lease holder), never after my target was deleted, and I never create my folder. Each line is one append at the end of the file, after a line feed when the last line was torn, so a torn line stays alone.

Callers use only me: my rotation ({{gtClass:GtLJournalRotation}}) keeps the file small, and my parser ({{gtClass:GtLJournalParser}}) reads it tolerantly, so what it cannot understand is a problem of the read, never an error. {{gtMethod:GtLJournal>>#read}} answers one read ({{gtClass:GtLJournalReading}}), {{gtMethod:GtLJournal>>#operations}} the operations read back.
"
Class {
	#name : 'GtLJournal',
	#superclass : 'Object',
	#instVars : [
		'file',
		'writePolicy',
		'mutex',
		'liveness',
		'writeProblems',
		'isTargetDeleted',
		'reader',
		'rotation'
	],
	#category : 'Gt4Llm-Operations-Journal',
	#package : 'Gt4Llm-Operations',
	#tag : 'Journal'
}

{ #category : 'instance creation' }
GtLJournal class >> file: aFileReference [
	^ self new setFile: aFileReference
]

{ #category : 'constants' }
GtLJournal class >> knownEvents [
	^ #(#started #refused #stepChecked #undoRecorded #stepStarted #stepEnded #committed #cancelRequested #undoStarted #undoEnded #ended)
]

{ #category : 'formats' }
GtLJournal class >> lineFormat [
	"One line of a journal and of its generations: canonical JSON with operation, seq, event, time, step and data, and a top-level version key only above version 1. A reader skips a line it cannot read, as a problem."

	<gtLJsonFormat: #record>
	^ (GtLFileFormat named: 'journal.jsonl (one line)' version: 1)
		versionKey: 'version';
		yourself
]

{ #category : 'constants' }
GtLJournal class >> otherEvents [
	"The lines of no operation every journal reads: the lease. A client adds its own (otherEvents:)."

	^ #(#leaseTaken)
]

{ #category : 'lines' }
GtLJournal class >> otherLine: anEventName time: aTimeOrString data: aDictionary [
	^ OrderedDictionary new
		at: 'data' put: aDictionary;
		at: 'event' put: anEventName asString;
		at: 'operation' put: nil;
		at: 'seq' put: nil;
		at: 'step' put: nil;
		at: 'time' put: (aTimeOrString ifNotNil: [ aTimeOrString isString ifTrue: [ aTimeOrString ] ifFalse: [ aTimeOrString printString ] ]);
		yourself
]

{ #category : 'writing' }
GtLJournal >> append: aDictionary [
	^ self append: aDictionary beforeWrite: nil
]

{ #category : 'writing' }
GtLJournal >> append: aDictionary beforeWrite: aBlock [
	"aBlock is valued right before the bytes reach the file, once every check passed and the rotation ran, so a started line is never rolled back once bytes may have reached it. Invariant: the write policy only reads the lease, so nothing here takes the runner's mutex (the lock order is runner mutex, then journal mutex)."

	^ [ self basicAppend: aDictionary beforeWrite: aBlock ]
		on: GtLJournalUnavailable
		do: [ :anError | 
			self
				noteWriteProblem: (aDictionary at: 'event' ifAbsent: [ '?' ]) asString , ' of '
						, ((aDictionary at: 'operation' ifAbsent: [ nil ]) ifNil: [ 'no operation' ])
								asString , ': ' , anError messageText.
			anError pass ]
]

{ #category : 'writing' }
GtLJournal >> appendOther: anEventName time: aDateAndTime data: aDictionary [
	"A line that is no event of an operation (otherEvents): its operation, seq and step are null. Signals GtLJournalUnavailable as append: does. Answers the line."

	| aLine |
	aLine := self class otherLine: anEventName time: aDateAndTime data: aDictionary.
	self append: aLine.
	^ aLine
]

{ #category : 'writing' }
GtLJournal >> basicAppend: aDictionary beforeWrite: aBlock [
	"The write runs under my mutex; its returns are in basicAppendLocked:beforeWrite:, not inside the critical: block."

	^ mutex critical: [ self basicAppendLocked: aDictionary beforeWrite: aBlock ]
]

{ #category : 'writing' }
GtLJournal >> basicAppendLocked: aDictionary beforeWrite: aBlock [
	| theBytes aRecord aSize |
	self refusalToWrite
		ifNotNil: [ :aReason | ^ GtLJournalUnavailable signal: aReason ].
	self policyRefusal
		ifNotNil: [ :aReason | 
			^ GtLJournalUnavailable new
				beLeaseRefusal;
				signal: aReason ].
	[ theBytes := (GtLCanonicalJson lineOf: aDictionary) utf8Encoded.
	rotation rotateIfNeeded.
	aRecord := (self endsWithLineFeed ifFalse: [ #[10] ] ifTrue: [ #[] ])
			, theBytes , #[10].
	aSize := self fileSize ]
		on: Error
		do: [ :anError | 
			^ GtLJournalUnavailable
				signal: 'the file system refused: ' , anError messageText ].
	aBlock ifNotNil: [ aBlock value ].
	[ self write: aRecord ]
		on: Error
		do: [ :anError | 
			| aFailure |
			aFailure := GtLJournalUnavailable new.
			(self hasGrownFrom: aSize) ifTrue: [ aFailure beWritten ].
			^ aFailure signal: 'the file system refused: ' , anError messageText ]
]

{ #category : 'private' }
GtLJournal >> contentsNoting: theUnreadable [
	"The bytes of my files, read in my mutex, so a rotation of this image never runs in the middle of a read (GtLJournalRotation>>#contentsNoting: for another image's)."

	^ mutex critical: [ rotation contentsNoting: theUnreadable ]
]

{ #category : 'private' }
GtLJournal >> endsWithLineFeed [
	"A missing or empty file ends a line. A file moved away while it is read (another image's rotation) is missing."

	| aSize |
	file isDirectory ifTrue: [ ^ self error: 'it is a folder, not a file' ].
	aSize := self fileSize.
	aSize = 0 ifTrue: [ ^ true ].
	^ [ file
		binaryReadStreamDo: [ :aStream | 
			aStream position: aSize - 1.
			aStream next = 10 ] ]
		on: FileDoesNotExistException
		do: [ :anError | anError return: true ]
]

{ #category : 'reading' }
GtLJournal >> events [
	^ self read events
]

{ #category : 'accessing' }
GtLJournal >> file [
	^ file
]

{ #category : 'private' }
GtLJournal >> fileSize [
	"The size of my current file, 0 while it is missing: another image's rotation may move it away between any two reads, and the next append creates it."

	^ [ file size ]
		on: FileDoesNotExistException
		do: [ :anError | anError return: 0 ]
]

{ #category : 'accessing' }
GtLJournal >> files [
	"The files that hold my lines now, oldest first (GtLJournalRotation>>#files)."

	^ rotation files
]

{ #category : 'views' }
GtLJournal >> gtLinesFor: aView [
	<gtView>
	^ aView list
		title: 'Lines';
		question: 'Which lines does the journal hold, as they were written?';
		priority: 20;
		items: [ self rawLines reject: [ :each | each isEmpty ] ];
		itemText: [ :each | [ each utf8Decoded ] on: Error do: [ '(not UTF-8) ' , each size printString , ' bytes' ] ]
]

{ #category : 'views' }
GtLJournal >> gtOperationsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Operations';
		question: 'Which operations does the journal read back, in which state, and what caused them?';
		priority: 10;
		items: [ self operations ];
		column: 'Id' text: [ :each | each id ];
		column: 'Operation' text: [ :each | each label ];
		column: 'State' text: [ :each | each state ];
		column: 'Cause' text: [ :each | each causeId ifNil: [ '' ] ]
]

{ #category : 'views' }
GtLJournal >> gtProblemsFor: aView [
	<gtView>
	^ aView list
		title: 'Problems';
		question: 'What could a read of the journal not understand (torn or unknown lines, files it could not read), and which lines could this image not write?';
		priority: 15;
		items: [ self problems ]
]

{ #category : 'private' }
GtLJournal >> hasGrownFrom: aSize [
	"Whether bytes of a failed write may have reached my current file. A file moved away meanwhile is not my current file."

	^ [ file exists and: [ file size ~= aSize ] ]
		on: Error
		do: [ :anError | anError return: false ]
]

{ #category : 'reading' }
GtLJournal >> lines [
	"The JSON objects of my files, each line decoded on its own (read answers them with the problems of that read)."

	^ reader
		linesOf: (self contentsNoting: OrderedCollection new)
		noting: OrderedCollection new
]

{ #category : 'accessing' }
GtLJournal >> liveness: aBlock [
	"aBlock answers the state of an operation without an end from its id and the image record of its started line (stateOfUnended:image:)."

	liveness := aBlock
]

{ #category : 'writing' }
GtLJournal >> noteWriteProblem: aString [
	"The last 20, in memory: what this image could not write, beside what a read cannot read (problems)."

	writeProblems ifNil: [ writeProblems := OrderedCollection new ].
	writeProblems add: aString.
	writeProblems size > 20 ifTrue: [ writeProblems removeFirst ]
]

{ #category : 'reading' }
GtLJournal >> operationAt: anId [
	^ self operations detect: [ :each | each id = anId ] ifNone: [ nil ]
]

{ #category : 'accessing' }
GtLJournal >> operationReader: aBlock [
	reader operationReader: aBlock
]

{ #category : 'reading' }
GtLJournal >> operations [
	"Every operation read back, in the order of its first line."

	^ self read operations
]

{ #category : 'accessing' }
GtLJournal >> otherEvents: theEventNames [
	reader otherEvents: theEventNames
]

{ #category : 'reading' }
GtLJournal >> otherLines [
	"Lines without an operation, read now: leaseTaken, observed, baseline, crash."

	^ self read otherLines
]

{ #category : 'writing' }
GtLJournal >> policyRefusal [
	"The write policy is the lease: a refusal means another image holds it."

	^ [ writePolicy value ] on: Error do: [ :anError | anError return: 'the write policy failed: ' , anError messageText ]
]

{ #category : 'printing' }
GtLJournal >> printOn: aStream [
	aStream nextPutAll: 'journal '.
	file
		ifNotNil: [ aStream nextPutAll: file parent basename , '/' , file basename ]
]

{ #category : 'reading' }
GtLJournal >> problems [
	"The problems of reading my files now, then the lines this image could not write."

	^ self read problems , self writeProblems
]

{ #category : 'reading' }
GtLJournal >> rawLines [
	^ self files
		inject: OrderedCollection new
		into: [ :theLines :aFile | 
			theLines addAll: ((rotation bytesOfFile: aFile) splitOn: 10).
			theLines ]
]

{ #category : 'reading' }
GtLJournal >> read [
	"One read of my files: my rotation gives their bytes, in my mutex, and my reader reads them (GtLJournalReading). The operations read back know me as their journal."

	| theUnreadable aReading |
	theUnreadable := OrderedCollection new.
	aReading := reader
			readingOf: (self contentsNoting: theUnreadable)
			unreadable: theUnreadable.
	aReading operations do: [ :each | each journal: self ].
	^ aReading
]

{ #category : 'reading' }
GtLJournal >> readProblems [
	"The problems of reading my files now."

	^ self read problems
]

{ #category : 'accessing' }
GtLJournal >> reader [
	"What turns the bytes of my files into lines, events and operations."

	^ reader
]

{ #category : 'writing' }
GtLJournal >> refusalToWrite [
	isTargetDeleted
		ifTrue: [ ^ 'its target was deleted: the journal is never written again' ].
	file parent exists
		ifFalse: [ ^ 'its folder ' , file parent basename
				, ' does not exist, and a journal never creates it' ].
	^ nil
]

{ #category : 'accessing' }
GtLJournal >> rotation [
	"What keeps my files small and knows them: the current one and the rotated generations."

	^ rotation
]

{ #category : 'initialization' }
GtLJournal >> setFile: aFileReference [
	file := aFileReference.
	isTargetDeleted := false.
	writePolicy := [ nil ].
	liveness := [ :anOperationId :anImageRecord | #interrupted ].
	writeProblems := OrderedCollection new.
	mutex := Mutex new.
	reader := GtLJournalParser new.
	rotation := GtLJournalRotation journal: self
]

{ #category : 'reading' }
GtLJournal >> stateOfUnended: anOperationId image: anImageRecord [
	"The state of an operation I hold without an end: #running (it runs in this image), #runningElsewhere, #interrupted, or #livenessUnknown when it cannot be told (the lease is not known, or the liveness failed): never guessed."

	^ [ liveness value: anOperationId value: anImageRecord ] on: Error do: [ :anError | anError return: #livenessUnknown ]
]

{ #category : 'writing' }
GtLJournal >> targetDeleted [
	isTargetDeleted := true
]

{ #category : 'reading' }
GtLJournal >> unreadableFiles [
	"The files a read now cannot read: a restore refuses until they read."

	^ self read unreadableFiles
]

{ #category : 'writing' }
GtLJournal >> write: theBytes [
	"One append at the end of the file at the system level (GtLAtomicFile>>#append:): two journal objects on one file, of two images too, never write a line at one offset."

	(GtLAtomicFile on: file) append: theBytes
]

{ #category : 'accessing' }
GtLJournal >> writePolicy: aBlock [
	"aBlock answers nil when this image may write, or why not (another image holds the lease)."

	writePolicy := aBlock
]

{ #category : 'writing' }
GtLJournal >> writeProblems [
	^ (writeProblems ifNil: [ #() ]) asArray
]
