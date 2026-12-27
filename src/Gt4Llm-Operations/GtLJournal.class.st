"
I am a target's journal: one JSON line per event of each operation, the record that a restart reads back.

After a restart or a change of the lease holder, I tell what ran, what was interrupted and what is left to undo. An operation appends its own events ({{gtMethod:GtLJournal>>#append:}}): I am a required record, not an observer, and an operation is admitted only when its started line is written. Every line is a record of my line format ({{gtMethod:GtLJournal class>>#lineFormat}}). A consumer writes lines of no operation too ({{gtMethod:GtLJournal>>#appendOther:time:data:}}) and declares their events ({{gtMethod:GtLJournal>>#otherEvents:}}).

Writing:
- a line that cannot be written signals {{gtClass:GtLJournalUnavailable}}, never an error of the run; I write only while my write policy allows it ({{gtMethod:GtLJournal>>#writePolicy:}}: the lease holder writes), never after my target was deleted, never while I am closed for a move, and I never create my folder;
- each line is one append at the end of the file, after a line feed when the last line was torn, so a torn line stays alone and the next one reads;
- past 1 MiB I rotate ({{gtMethod:GtLJournal>>#rotateIfNeeded}}), only under a rotation lock, so two images never rotate at once; the next generation keeps the epochs of the targets and the lines of every operation whose group is still open (not ended, or with undo pending, with its repairs), so a rotation never drops what a restart needs.

Reading ({{gtMethod:GtLJournal>>#read}}, a {{gtClass:GtLJournalReading}}) is tolerant: bytes that are not UTF-8, a line that is not JSON, of another shape, of a newer format or of an unknown event, a repeated line, and an operation that cannot be read back are problems of the read ({{gtMethod:GtLJournal>>#problems}}), never errors, and the lines after them are kept. {{gtMethod:GtLJournal>>#operations}} answers the operations read back.
"
Class {
	#name : 'GtLJournal',
	#superclass : 'Object',
	#instVars : [
		'file',
		'writePolicy',
		'state',
		'mutex',
		'rotateBytes',
		'liveness',
		'operationReader',
		'writeProblems',
		'otherEvents'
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
	^ #(#started #refused #stepChecked #compensationRecorded #stepStarted #progress #stepEnded #committed #cancelRequested #compensationStarted #compensated #ended)
]

{ #category : 'formats' }
GtLJournal class >> lineFormat [
	"One line of a journal (journal.jsonl, its generation journal.1.jsonl and a rotation's journal.rotating.jsonl and journal.1.jsonl.new): canonical JSON with operation, seq, event, time, step and data. A line has a top-level version only above version 1. A reader skips a line it cannot read as a problem."

	<gtLJsonFormat: #record>
	^ GtLFileFormat
		named: 'journal.jsonl (one line)'
		version: 1
		migrations: #()
]

{ #category : 'constants' }
GtLJournal class >> otherEvents [
	"The lines of no operation every journal reads: the lease and the head of a generation. A client adds its own (otherEvents:)."

	^ #(#leaseTaken #epochsCarried)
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

{ #category : 'constants' }
GtLJournal class >> rotationLockStaleAge [
	"Far longer than any rotation: a rotation lock older than this was left by an image that quit while it rotated."

	^ 10 minutes
]

{ #category : 'private' }
GtLJournal >> acquireRotationLock: aLock as: anOwner [
	"Whether this rotation holds my rotation lock now: created exclusively, or taken over from a rotation whose image quit (isStaleRotationLock:). A lock that cannot be made is not held, and the line goes to the current file. The lock is my own file, not a change of the step that writes the line, so no step record notes it."

	^ [ GtLCurrentStepRecord
			value: nil
			during: [ aLock acquireWith: anOwner ifStale: [ :theContents | self isStaleRotationLock: theContents ] ] ]
		on: Error
		do: [ :anError | anError return: false ]
]

{ #category : 'writing' }
GtLJournal >> append: aDictionary [
	^ self append: aDictionary beforeWrite: nil
]

{ #category : 'writing' }
GtLJournal >> append: aDictionary beforeWrite: aBlock [
	"aBlock is valued once every check passed and the rotation ran, right before the bytes reach the file: a started line is never rolled back once bytes may have reached it (the runner's curtail rule). The write policy only reads (the lease): it never notes the lease, so nothing here takes the runner's mutex (one lock order: runner mutex, then journal mutex, never the reverse). A line I cannot write is also kept as a write problem of this image (writeProblems)."

	^ [ self basicAppend: aDictionary beforeWrite: aBlock ]
		on: GtLJournalUnavailable
		do: [ :anError | 
			self noteWriteProblem: (aDictionary at: 'event' ifAbsent: [ '?' ]) asString , ' of ' , ((aDictionary at: 'operation' ifAbsent: [ nil ]) ifNil: [ 'no operation' ]) asString , ': ' , anError messageText.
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
	[ theBytes := (GtLJson write: aDictionary) utf8Encoded.
	self rotateIfNeeded.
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

{ #category : 'reading' }
GtLJournal >> bytesOf: aFile noting: theUnreadable [
	"nil for a file that does not exist, #vanished for one removed or renamed while it was read, its bytes otherwise; a file that cannot be read (a folder at its path too) is noted."

	aFile exists ifFalse: [ ^ nil ].
	^ [ self bytesOfFile: aFile ]
		on: Error
		do: [ :anError | 
			aFile exists
				ifTrue: [ theUnreadable add: aFile basename , ' cannot be read: ' , anError messageText.
					anError return: nil ]
				ifFalse: [ anError return: #vanished ] ]
]

{ #category : 'private' }
GtLJournal >> bytesOfFile: aFile [
	"The bytes of one of my files. A folder at its path is refused before it is read: on a real disk a read stream on a folder never reaches its end."

	aFile isDirectory ifTrue: [ ^ self error: 'it is a folder, not a file' ].
	^ aFile binaryReadStreamDo: [ :aStream | aStream upToEnd ]
]

{ #category : 'reading' }
GtLJournal >> carriedEpochOf: aTargetId [
	"The epoch of aTargetId that a rotation kept in an epochsCarried line (0 if none). Read on its own, under my mutex, so it changes nothing that my last read answers."

	| theLines |
	theLines := OrderedCollection new.
	(self fileContentsNoting: OrderedCollection new)
		do: [ :theBytes | theBytes ifNotNil: [ ((theBytes splitOn: 10) reject: [ :each | each isEmpty ]) do: [ :each | theLines add: each -> ([ GtLJson read: each utf8Decoded ] on: Error do: [ :anError | anError return: nil ]) ] ] ].
	^ theLines
		inject: 0
		into: [ :aMax :each | 
			| aLine theEpochs |
			aLine := each value.
			theEpochs := (aLine isDictionary and: [ (aLine at: 'event' ifAbsent: [ nil ]) = 'epochsCarried' ])
					ifTrue: [ ((aLine at: 'data' ifAbsent: [ nil ]) ifNil: [ nil ] ifNotNil: [ :aData | aData isDictionary ifTrue: [ aData at: 'epochs' ifAbsent: [ nil ] ] ]) ].
			(theEpochs isDictionary and: [ (theEpochs at: aTargetId ifAbsent: [ nil ]) isInteger ])
				ifTrue: [ aMax max: (theEpochs at: aTargetId) ]
				ifFalse: [ aMax ] ]
]

{ #category : 'writing' }
GtLJournal >> close [
	"Before the target's folder is moved (Delete, Swap): Windows does not move folders with open files, and no line may land in the old place."

	state := #closed
]

{ #category : 'reading' }
GtLJournal >> decode: aLineBytes at: anIndex problems: theProblems [
	| aText aValue |
	aText := [ aLineBytes utf8Decoded ]
			on: Error
			do: [ :anError | 
				theProblems add: 'line ' , anIndex printString , ' is not valid UTF-8 (a torn line?)'.
				^ nil ].
	aValue := [ GtLJson read: aText ]
			on: Error
			do: [ :anError | 
				theProblems add: 'line ' , anIndex printString , ' is not JSON (a torn line?)'.
				^ nil ].
	aValue isDictionary ifTrue: [ ^ aValue ].
	theProblems add: 'line ' , anIndex printString , ' is not a JSON object'.
	^ nil
]

{ #category : 'rotating' }
GtLJournal >> decodedLinesOf: aFile [
	aFile exists ifFalse: [ ^ #() ].
	^ self decodedLinesOfBytes: (self bytesOfFile: aFile)
]

{ #category : 'rotating' }
GtLJournal >> decodedLinesOfBytes: theBytes [
	^ ((theBytes splitOn: 10) reject: [ :each | each isEmpty ])
		collect: [ :each | each -> ([ GtLJson read: each utf8Decoded ] on: Error do: [ :anError | anError return: nil ]) ]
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

{ #category : 'private' }
GtLJournal >> epochsIn: aFile and: theRecentBytes [
	"Per target id, the highest epoch of these lines and of an earlier epochsCarried line: written at the head of every new generation, so a restore never reads an epoch below one the lines carried, whatever the rotation drops (a generation of refusals carries none)."

	| theLines theTargets theEpochs aNote |
	theLines := ((self decodedLinesOf: aFile) , (self decodedLinesOfBytes: theRecentBytes) collect: [ :each | each value ]) select: [ :each | each isDictionary ].
	theTargets := Dictionary new.
	theEpochs := OrderedDictionary new.
	aNote := [ :aTargetId :anEpoch | (aTargetId isString and: [ anEpoch isInteger ]) ifTrue: [ theEpochs at: aTargetId put: ((theEpochs at: aTargetId ifAbsent: [ 0 ]) max: anEpoch) ] ].
	theLines
		do: [ :each | 
			| aData |
			aData := each at: 'data' ifAbsent: [ nil ].
			(each at: 'operation' ifAbsent: [ nil ]) isString ifFalse: [ aData := nil ].
			(aData isDictionary and: [ (aData at: 'plan' ifAbsent: [ nil ]) isDictionary ])
				ifTrue: [ theTargets at: (each at: 'operation' ifAbsent: [ nil ]) put: ((aData at: 'plan') at: 'target' ifAbsent: [ nil ]) ] ].
	theLines
		do: [ :each | 
			| aData |
			aData := each at: 'data' ifAbsent: [ nil ].
			aData isDictionary
				ifTrue: [ (each at: 'event' ifAbsent: [ nil ]) = 'epochsCarried'
						ifTrue: [ (aData at: 'epochs' ifAbsent: [ nil ]) isDictionary ifTrue: [ (aData at: 'epochs') keysAndValuesDo: aNote ] ]
						ifFalse: [ aNote value: (theTargets at: (each at: 'operation' ifAbsent: [ nil ]) ifAbsent: [ nil ]) value: (aData at: 'epoch' ifAbsent: [ nil ]) ] ] ].
	^ theEpochs
]

{ #category : 'reading' }
GtLJournal >> eventOf: aDictionary noting: theProblems [
	^ [ GtLOperationEvent fromDictionary: aDictionary ]
		on: Error
		do: [ :anError | 
			theProblems add: 'a line of ' , (aDictionary at: 'operation') printString , ' is not an event: ' , anError messageText.
			anError return: nil ]
]

{ #category : 'reading' }
GtLJournal >> events [
	^ self read events
]

{ #category : 'reading' }
GtLJournal >> eventsFrom: theLines noting: theProblems others: theOthers [
	^ theLines
		inject: OrderedCollection new
		into: [ :theEvents :each | 
			| aKind |
			aKind := self kindOfLine: each noting: theProblems.
			aKind = #other ifTrue: [ theOthers add: each ].
			aKind = #event
				ifTrue: [ (self eventOf: each noting: theProblems) ifNotNil: [ :anEvent | theEvents add: anEvent ] ].
			theEvents ]
]

{ #category : 'accessing' }
GtLJournal >> file [
	^ file
]

{ #category : 'reading' }
GtLJournal >> fileContentsNoting: theUnreadable [
	"The bytes of the rotated generation, of the file a rotation set aside and of the current file, in that order (nil for a missing one), read under my mutex. They are read the other way round: a line moves only from the current file to the set-aside one and on to the generation (a rotation by another image), so a line moved between two reads is in what is read next and none is missed (a line read twice is read once). A torn last line of a new generation read in place of the generation is left out silently: its rotation was cut while writing it, and the set-aside file still holds that line. A file that vanishes while it is read was renamed or removed by a rotation: the generation is chosen again (files), at most three times."

	^ mutex
		critical: [ | aCurrent aRotating aRotated aTries |
			aCurrent := self bytesOf: file noting: theUnreadable.
			aRotating := self bytesOf: self rotatingFile noting: theUnreadable.
			aTries := 0.
			[ aTries := aTries + 1.
			aRotated := self rotatedFile exists
					ifTrue: [ self bytesOf: self rotatedFile noting: theUnreadable ]
					ifFalse: [ self withoutTornTail: (self bytesOf: self newRotatedFile noting: theUnreadable) ].
			aRotated = #vanished and: [ aTries < 3 ] ] whileTrue.
			{aRotated. aRotating. aCurrent} collect: [ :each | each = #vanished ifTrue: [ nil ] ifFalse: [ each ] ] ]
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
	"The rotated generation, the file a rotation set aside, and the current file. A rotation that stopped after it removed the old generation and before it renamed the new one leaves only the new one: it is read in its place."

	| aRotated |
	aRotated := self rotatedFile exists
			ifTrue: [ self rotatedFile ]
			ifFalse: [ self newRotatedFile ].
	^ {aRotated. self rotatingFile. file} select: [ :each | each exists ]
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

{ #category : 'private' }
GtLJournal >> holdsRotationLock: aLock as: anOwner [
	"Asked before a rotation removes or writes a file that another rotation may own."

	^ [ aLock contents = anOwner ]
		on: Error
		do: [ :anError | anError return: false ]
]

{ #category : 'testing' }
GtLJournal >> isClosed [
	^ state = #closed
]

{ #category : 'reading' }
GtLJournal >> isEventShape: aDictionary [
	"An operation's line: its operation a string, seq an integer from 1, event and time strings, step null or an integer, data absent or an object. The time is parsed when the event is made (eventOf:noting:)."

	| anOperation aSeq aStep |
	anOperation := aDictionary at: 'operation' ifAbsent: [ nil ].
	(anOperation isString and: [ anOperation notEmpty ]) ifFalse: [ ^ false ].
	aSeq := aDictionary at: 'seq' ifAbsent: [ nil ].
	(aSeq isInteger and: [ aSeq >= 1 ]) ifFalse: [ ^ false ].
	(aDictionary at: 'event' ifAbsent: [ nil ]) isString ifFalse: [ ^ false ].
	(aDictionary at: 'time' ifAbsent: [ nil ]) isString ifFalse: [ ^ false ].
	aStep := aDictionary at: 'step' ifAbsent: [ nil ].
	(aStep isNil or: [ aStep isInteger ]) ifFalse: [ ^ false ].
	^ (aDictionary includesKey: 'data') not or: [ (aDictionary at: 'data') isDictionary ]
]

{ #category : 'private' }
GtLJournal >> isStaleRotationLock: theContents [
	"A rotation takes far less than rotationLockStaleAge: a lock older than that, or one that names no time, was left by a rotation whose image quit while it rotated. A lock further in the future than that was made under a clock that was wrong or set back since (a folder shared between machines): it is stale too, so it never blocks rotation until the clock catches up."

	| aSince |
	aSince := [ DateAndTime fromString: (theContents at: 'since') ]
			on: Error
			do: [ :anError | anError return: nil ].
	^ aSince isNil or: [ (DateAndTime now - aSince) abs > self class rotationLockStaleAge ]
]

{ #category : 'testing' }
GtLJournal >> isTargetDeleted [
	"My target was deleted at the commit point of its Delete (targetDeleted): I write no line any more."

	^ state = #deleted
]

{ #category : 'reading' }
GtLJournal >> kindOfLine: aDictionary noting: theProblems [
	"#event, #other (a line of no operation, otherEvents) or nil for a problem: a line of a newer format (an integer version above my lineFormat's), of a version that is not an integer, of another shape (isEventShape:) or of an unknown event."

	| anOperation anEvent |
	(aDictionary at: 'version' ifAbsent: [ nil ])
		ifNotNil: [ :aVersion | 
			aVersion isInteger
				ifFalse: [ theProblems
						add: 'a line whose version is not an integer (' , aVersion printString
								, ') is left out'.
					^ nil ].
			aVersion <= self class lineFormat version
				ifFalse: [ theProblems
						add: 'a line of a newer format (version ' , aVersion printString , ') is left out'.
					^ nil ] ].
	anOperation := aDictionary at: 'operation' ifAbsent: [ nil ].
	anEvent := aDictionary at: 'event' ifAbsent: [ nil ].
	anOperation
		ifNil: [ (anEvent isString and: [ self otherEvents includes: anEvent asSymbol ])
				ifFalse: [ theProblems
						add: 'a line without an operation has an unknown event ' , anEvent printString.
					^ nil ].
			((aDictionary includesKey: 'data')
				and: [ (aDictionary at: 'data') isDictionary not ])
				ifTrue: [ theProblems add: 'a ' , anEvent , ' line has data that is not an object'.
					^ nil ].
			^ #other ].
	(self isEventShape: aDictionary)
		ifFalse: [ theProblems add: 'a line of ' , anOperation printString , ' is not an event'.
			^ nil ].
	(self class knownEvents includes: anEvent asSymbol)
		ifFalse: [ theProblems
				add: 'an unknown event ' , anEvent printString , ' of ' , anOperation printString.
			^ nil ].
	^ #event
]

{ #category : 'reading' }
GtLJournal >> lines [
	"The JSON objects of my files, each line decoded on its own (read answers them with the problems of that read)."

	^ self linesNoting: OrderedCollection new unreadable: OrderedCollection new
]

{ #category : 'reading' }
GtLJournal >> linesNoting: theProblems unreadable: theUnreadable [
	"The bytes are read under my mutex, so a rotation of this image never runs in the middle of a read (fileContentsNoting: for another image's). A file that cannot be read is a problem (added to theUnreadable and theProblems), never an error of the reader; a line read twice (a rotation interrupted after its copy) is read once."

	| theLines anIndex theContents theSeen |
	theLines := OrderedCollection new.
	theSeen := Set new.
	anIndex := 0.
	theContents := self fileContentsNoting: theUnreadable.
	theContents
		do: [ :theBytes | 
			theBytes
				ifNotNil: [ (theBytes splitOn: 10)
						do: [ :aLineBytes | 
							anIndex := anIndex + 1.
							(aLineBytes isEmpty or: [ theSeen includes: aLineBytes ])
								ifFalse: [ theSeen add: aLineBytes.
									(self decode: aLineBytes at: anIndex problems: theProblems) ifNotNil: [ :aValue | theLines add: aValue ] ] ] ] ].
	theProblems addAll: theUnreadable.
	^ theLines
]

{ #category : 'private' }
GtLJournal >> linesToCarryFrom: aFile recent: theRecentBytes [
	"The lines, as bytes, of aFile that the next generation keeps. Invariant: an operation is dropped only together with its group (it and its repairs), and only when the group is closed: every member ended, none has a line in the recent lines (they are kept whole), and nothing is pending. Pending is the one rule of the read-back operation, pendingCompensations: its own pending undo and its repairs', less what Undo steps ran, empty once it ended done or is repaired; a repair whose operation is not in these lines keeps its own. The operations are read from aFile and the recent lines together, as a reader groups them (a refused attempt of an id is an operation of its own). The lines of an operation that cannot be read back are kept whole."

	| theOld theRecent theEvents theUnread theOperations theRecentIds theRawIdOf theRootOf theGroups theOpen theRootByRawId theRawIds |
	aFile exists ifFalse: [ ^ #() ].
	theOld := self decodedLinesOf: aFile.
	theRecent := self decodedLinesOfBytes: theRecentBytes.
	theEvents := self eventsFrom: ((theOld , theRecent) collect: [ :each | each value ] thenSelect: [ :each | each isDictionary ]) noting: OrderedCollection new others: OrderedCollection new.
	theOperations := self operationsFrom: theEvents noting: OrderedCollection new.
	theRecentIds := ((theRecent collect: [ :each | each value ]) select: [ :each | each isDictionary ])
			collect: [ :each | each at: 'operation' ifAbsent: [ nil ] ] as: Set.
	theRawIdOf := [ :anOperation | anOperation events first operationId ].
	theRawIds := theOperations collect: [ :each | theRawIdOf value: each ] as: Set.
	theUnread := (theEvents collect: [ :each | each operationId ] as: Set) reject: [ :each | theRawIds includes: each ].
	theRootOf := [ :anOperation | 
		(anOperation plan notNil and: [ anOperation plan repairs notNil and: [ theRawIds includes: anOperation plan repairs ] ])
			ifTrue: [ anOperation plan repairs ]
			ifFalse: [ theRawIdOf value: anOperation ] ].
	theGroups := Dictionary new.
	theOperations do: [ :each | (theGroups at: (theRootOf value: each) ifAbsentPut: [ OrderedCollection new ]) add: each ].
	theOpen := Set new.
	theGroups
		keysAndValuesDo: [ :aRootId :theMembers | 
			| theRoots theRepairs |
			theRoots := theMembers select: [ :each | (theRawIdOf value: each) = aRootId ].
			theRepairs := theMembers reject: [ :each | theRoots includes: each ].
			((theMembers anySatisfy: [ :each | each isEnded not or: [ theRecentIds includes: (theRawIdOf value: each) ] ])
				or: [ theRoots
						anySatisfy: [ :aRoot | 
							(aRoot isRepair
								ifTrue: [ aRoot ownPendingCompensations ]
								ifFalse: [ aRoot pendingCompensationsWithRepairs: theRepairs ]) notEmpty ] ])
				ifTrue: [ theOpen add: aRootId ] ].
	theRootByRawId := Dictionary new.
	theOperations do: [ :each | theRootByRawId at: (theRawIdOf value: each) put: (theRootOf value: each) ].
	^ (theOld
		select: [ :each | 
			each value isDictionary
				and: [ (each value at: 'operation' ifAbsent: [ nil ])
						ifNil: [ false ]
						ifNotNil: [ :anId | (theUnread includes: anId) or: [ theOpen includes: (theRootByRawId at: anId ifAbsent: [ anId ]) ] ] ] ])
		collect: [ :each | each key ]
]

{ #category : 'accessing' }
GtLJournal >> liveness: aBlock [
	"aBlock answers the state of an operation without an end from its id and the image record of its started line (stateOfUnended:image:)."

	liveness := aBlock
]

{ #category : 'accessing' }
GtLJournal >> newRotatedFile [
	^ file parent / (self rotatedFile basename , '.new')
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
	"aBlock answers the operation read back from its events and id: a client reads its own kind of operation (the workbench's)."

	operationReader := aBlock
]

{ #category : 'reading' }
GtLJournal >> operations [
	"Every operation read back, in the order of its first line."

	^ self read operations
]

{ #category : 'reading' }
GtLJournal >> operationsCausedBy: anId [
	^ self operations select: [ :each | each causeId = anId ]
]

{ #category : 'reading' }
GtLJournal >> operationsFrom: theEvents noting: theProblems [
	"The operations of theEvents, grouped as a reader groups them (also by the rotation), without a journal: their state, pending undo and repairs come from these events only."

	| theGroups theLast theOrder theOperations |
	theGroups := Dictionary new.
	theLast := Dictionary new.
	theOrder := OrderedCollection new.
	theEvents
		do: [ :each | 
			| aKey aGroup |
			aKey := each operationId.
			(each sequence = 1
				and: [ (theGroups includesKey: aKey)
						and: [ (theGroups at: (theLast at: aKey ifAbsent: [ aKey ])) in: [ :theOld | theOld size = 1 and: [ theOld first name = #refused ] ] ] ])
				ifTrue: [ | aRefusedKey |
					"A refused plan may be submitted again under its id: the refusal is an attempt of its own, never a split."
					aRefusedKey := aKey , ' (refused)'.
					[ theGroups includesKey: aRefusedKey ] whileTrue: [ aRefusedKey := aRefusedKey , '+' ].
					theGroups at: aRefusedKey put: (theGroups removeKey: (theLast at: aKey ifAbsent: [ aKey ])).
					theOrder replaceAll: (theLast at: aKey ifAbsent: [ aKey ]) with: aRefusedKey.
					theLast removeKey: aKey ifAbsent: [ nil ] ].
			(each sequence = 1 and: [ theGroups includesKey: aKey ])
				ifTrue: [ theProblems add: 'the id ' , aKey , ' was used again: its second operation is read apart'.
					[ theGroups includesKey: aKey ] whileTrue: [ aKey := aKey , '+' ].
					theLast at: each operationId put: aKey ].
			aKey := theLast at: each operationId ifAbsent: [ aKey ].
			aGroup := theGroups at: aKey ifAbsent: [ nil ].
			(aGroup notNil and: [ each sequence <= aGroup last sequence ])
				ifTrue: [ theProblems add: 'line ' , each sequence printString , ' of ' , aKey , ' is repeated or out of order: skipped' ]
				ifFalse: [ aGroup ifNil: [ theOrder add: aKey ].
					(theGroups at: aKey ifAbsentPut: [ OrderedCollection new ]) add: each ] ].
	theOperations := theOrder
			collect: [ :aKey | 
				| theEvents |
				theEvents := theGroups at: aKey.
				(theEvents anySatisfy: [ :e | e name = #started or: [ e name = #refused ] ])
					ifFalse: [ theProblems add: 'the operation ' , aKey , ' has events but no started line: its plan is unknown' ].
				(self readBack: theEvents id: aKey noting: theProblems)
					ifNotNil: [ :anOperation | 
						anOperation readProblem ifNotNil: [ :aProblem | theProblems add: aProblem ].
						anOperation ] ].
	^ theOperations reject: [ :each | each isNil ]
]

{ #category : 'accessing' }
GtLJournal >> otherEvents [
	"The events of my lines of no operation: the core's (class side) and the ones my client added."

	^ otherEvents ifNil: [ self class otherEvents ]
]

{ #category : 'accessing' }
GtLJournal >> otherEvents: theEventNames [
	"The events of the lines of no operation my client writes (a work session's state lines), besides the core's."

	otherEvents := (self class otherEvents , theEventNames asArray) asSet asArray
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
			theLines addAll: ((self bytesOfFile: aFile) splitOn: 10).
			theLines ]
]

{ #category : 'reading' }
GtLJournal >> read [
	"One read of my files: its lines, events, operations and problems belong to the answer (GtLJournalReading), so two readers at once never see each other's problems."

	| theProblems theUnreadable theLines theOthers theEvents theOperations |
	theProblems := OrderedCollection new.
	theUnreadable := OrderedCollection new.
	theLines := self linesNoting: theProblems unreadable: theUnreadable.
	theOthers := OrderedCollection new.
	theEvents := self eventsFrom: theLines noting: theProblems others: theOthers.
	theOperations := self operationsFrom: theEvents noting: theProblems.
	theOperations do: [ :each | each journal: self ].
	^ GtLJournalReading new
		setLines: theLines
		events: theEvents
		operations: theOperations
		problems: theProblems
		unreadableFiles: theUnreadable
		otherLines: theOthers
]

{ #category : 'reading' }
GtLJournal >> readBack: theEvents id: anId [
	^ operationReader
		ifNil: [ GtLOperation readBack: theEvents id: anId ]
		ifNotNil: [ operationReader value: theEvents value: anId ]
]

{ #category : 'reading' }
GtLJournal >> readBack: theEvents id: anId noting: theProblems [
	"An operation that cannot be read back from its events (a line whose data has values of another type) is a problem and is left out; a rotation keeps its lines (linesToCarryFrom:recent:). Its state, its steps' states and undo states and its pending undo are read here, so no later reader meets the error; a repair left out so is not one, and the operation it repairs reads its pending undo without it."

	^ [ (self readBack: theEvents id: anId)
		in: [ :anOperation | 
			anOperation state.
			anOperation stepRuns
				do: [ :each | 
					each eventState.
					each compensationStates ].
			anOperation pendingCompensations.
			anOperation ] ]
		on: Error
		do: [ :anError | 
			theProblems
				add: 'the operation ' , anId , ' cannot be read back: ' , anError messageText.
			anError return: nil ]
]

{ #category : 'reading' }
GtLJournal >> readProblems [
	"The problems of reading my files now."

	^ self read problems
]

{ #category : 'writing' }
GtLJournal >> refusalToWrite [
	state = #deleted
		ifTrue: [ ^ 'its target was deleted: the journal is never written again' ].
	state = #closed
		ifTrue: [ ^ 'the journal is closed while its folder is moved' ].
	file parent exists
		ifFalse: [ ^ 'its folder ' , file parent basename , ' does not exist, and a journal never creates it' ].
	^ nil
]

{ #category : 'private' }
GtLJournal >> releaseRotationLock: aLock as: anOwner [
	"In the ensure: of a rotation, so never an error. A lock that another rotation took over meanwhile is its own, and stays."

	[ aLock deleteIf: [ :theContents | theContents = anOwner ] ]
		on: Error
		do: [ :anError | anError return: false ]
]

{ #category : 'writing' }
GtLJournal >> reopen [
	state := #open
]

{ #category : 'writing' }
GtLJournal >> rotateBytes: anInteger [
	rotateBytes := anInteger
]

{ #category : 'private' }
GtLJournal >> rotateHolding: aLock as: anOwner [
	"Under my rotation lock. Invariant: a rotation never removes a file another image may still append to. The current file is first set aside by a rename (rotatingFile), so a later line, of this image or of one that holds the lease now, lands in a fresh current file. The next generation is a line with each target's highest epoch (epochsCarried, at the time of the last line set aside), the open groups of the rotated one (all of it when it cannot be read), and the set-aside file whole; it is written aside, renamed over the rotated one, and the set-aside file is removed last, unless it grew meanwhile (then the next rotation carries it again). A reader reads all three, so a cut anywhere loses no line, and a repeated line is read once. A rotation cut after it removed the old generation leaves the new one in its place, as a reader reads it: the next rotation first renames it over the missing generation. A rotation whose lock was taken over meanwhile (it stopped so long that it counted as left) renames, writes and removes nothing more: it checks that it still holds the lock before each of them, and the other rotation owns the files."

	| isHeld theRotated aRotating aNew theRecent theCarried theEpochs |
	isHeld := [ self holdsRotationLock: aLock as: anOwner ].
	theRotated := self rotatedFile.
	aRotating := self rotatingFile.
	aNew := self newRotatedFile.
	isHeld value ifFalse: [ ^ self ].
	aRotating exists ifFalse: [ file copy renameTo: aRotating basename ].
	isHeld value ifFalse: [ ^ self ].
	(theRotated exists not and: [ aNew exists ]) ifTrue: [ aNew copy renameTo: theRotated basename ].
	theRecent := self bytesOfFile: aRotating.
	theCarried := [ self linesToCarryFrom: theRotated recent: theRecent ]
			on: Error
			do: [ :anError | anError return: ((self decodedLinesOf: theRotated) collect: [ :each | each key ]) ].
	theEpochs := self epochsIn: theRotated and: theRecent.
	isHeld value ifFalse: [ ^ self ].
	aNew ensureDelete.
	aNew
		binaryWriteStreamDo: [ :aStream | 
			aStream
				nextPutAll: (GtLJson write: (self class otherLine: #epochsCarried time: (self timeOfTheLastLineIn: theRecent) data: (OrderedDictionary new at: 'epochs' put: theEpochs; yourself))) utf8Encoded;
				nextPutAll: #[10].
			theCarried do: [ :each | aStream nextPutAll: each; nextPutAll: #[10] ].
			aStream nextPutAll: theRecent.
			(theRecent isEmpty or: [ theRecent last = 10 ]) ifFalse: [ aStream nextPutAll: #[10] ] ].
	isHeld value ifFalse: [ ^ self ].
	theRotated ensureDelete.
	isHeld value ifFalse: [ ^ self ].
	aNew copy renameTo: theRotated basename.
	self rotationReplacedTheGeneration.
	isHeld value ifFalse: [ ^ self ].
	(aRotating exists and: [ aRotating size = theRecent size ]) ifTrue: [ aRotating ensureDelete ]
]

{ #category : 'private' }
GtLJournal >> rotateIfNeeded [
	"In my mutex. A rotation runs only while it holds my rotation lock (rotationLockFile), created exclusively: another image may be inside a rotation of these files that it began under its lease (it froze, the lease moved, and it goes on), and two rotations at once remove each other's generation. While another rotation holds the lock, the line goes to the current file and a later line rotates; a lock older than rotationLockStaleAge was left by a rotation whose image quit, and is taken over. The lock is never made without my folder (GtLOwnedLock class>>#inItsFolder:): I never create my folder."

	| aLock anOwner |
	(self rotatingFile exists or: [ self fileSize >= rotateBytes ])
		ifFalse: [ ^ self ].
	aLock := GtLOwnedLock inItsFolder: self rotationLockFile.
	anOwner := OrderedDictionary new
			at: 'rotation' put: UUID new asString;
			at: 'since' put: DateAndTime now printString;
			yourself.
	(self acquireRotationLock: aLock as: anOwner) ifFalse: [ ^ self ].
	[ self rotateHolding: aLock as: anOwner ]
		ensure: [ self releaseRotationLock: aLock as: anOwner ]
]

{ #category : 'accessing' }
GtLJournal >> rotatedFile [
	^ file parent / (file basenameWithoutExtension , '.1.' , file extension)
]

{ #category : 'accessing' }
GtLJournal >> rotatingFile [
	"Where a rotation sets the current file aside, by a rename, before it builds the next generation."

	^ file parent / (file basenameWithoutExtension , '.rotating.' , file extension)
]

{ #category : 'accessing' }
GtLJournal >> rotationLockFile [
	"Held while a rotation runs (rotateIfNeeded), so that two images never rotate my files at once."

	^ file parent / (file basenameWithoutExtension , '.rotation.lock')
]

{ #category : 'private' }
GtLJournal >> rotationReplacedTheGeneration [
	"Sent by a rotation once the next generation is in place, before the set-aside file is removed. Nothing to do here."
]

{ #category : 'initialization' }
GtLJournal >> setFile: aFileReference [
	file := aFileReference.
	state := #open.
	writePolicy := [ nil ].
	liveness := [ :anOperationId :anImageRecord | #interrupted ].
	rotateBytes := 1024 * 1024.
	writeProblems := OrderedCollection new.
	mutex := Mutex new
]

{ #category : 'reading' }
GtLJournal >> stateOfUnended: anOperationId image: anImageRecord [
	"The state of an operation I hold without an end: #running (it runs in this image), #runningElsewhere, #interrupted, or #livenessUnknown when it cannot be told (the lease is not known, or the liveness failed): never guessed."

	^ [ liveness value: anOperationId value: anImageRecord ] on: Error do: [ :anError | anError return: #livenessUnknown ]
]

{ #category : 'writing' }
GtLJournal >> targetDeleted [
	state := #deleted
]

{ #category : 'private' }
GtLJournal >> timeOfTheLastLineIn: theBytes [
	"The time of the newest line a rotation set aside, for the epochsCarried line that leads the next generation; now when none has one."

	(self decodedLinesOfBytes: theBytes)
		reverseDo: [ :each | 
			(each value isDictionary and: [ (each value at: 'time' ifAbsent: [ nil ]) isString ])
				ifTrue: [ ^ each value at: 'time' ] ].
	^ DateAndTime now printString
]

{ #category : 'reading' }
GtLJournal >> unreadableFiles [
	"The files a read now cannot read: a restore refuses until they read."

	^ self read unreadableFiles
]

{ #category : 'private' }
GtLJournal >> withoutTornTail: theBytesOrNil [
	(theBytesOrNil isNil or: [ theBytesOrNil = #vanished or: [ theBytesOrNil isEmpty or: [ theBytesOrNil last = 10 ] ] ])
		ifTrue: [ ^ theBytesOrNil ].
	^ theBytesOrNil copyFrom: 1 to: (theBytesOrNil lastIndexOf: 10)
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
