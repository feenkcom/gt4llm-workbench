"
I am the rotation of a journal: past a size ({{gtMethod:GtLJournalRotation>>#rotateBytes}}, 1 MiB) I move its old lines into the next generation and keep what a restart still needs.

I know the journal's files: the current one, the one a rotation sets aside ({{gtMethod:GtLJournalRotation>>#rotatingFile}}), the rotated generation ({{gtMethod:GtLJournalRotation>>#rotatedFile}}) and the generation being written ({{gtMethod:GtLJournalRotation>>#newRotatedFile}}). A read takes their bytes from me in an order that loses no line even while another image rotates ({{gtMethod:GtLJournalRotation>>#contentsNoting:}}). A writer whose open file a rotation set aside and removed before its write appends its line again to the current file ({{gtMethod:GtLAtomicFile>>#append:}}), so a rotation loses no line of another writer either; a reader reads a repeated line once.

A rotation runs in the journal's mutex, before a line is written, and only while it holds my rotation lock ({{gtMethod:GtLJournalRotation>>#rotateIfNeeded}}), so two images never rotate at once. The next generation keeps every operation whose group is still open (not ended, or with undo pending) with its repairs ({{gtMethod:GtLJournalRotation>>#linesToCarryFrom:recent:}}), so a rotation never drops what a restart needs.
"
Class {
	#name : 'GtLJournalRotation',
	#superclass : 'Object',
	#instVars : [
		'journal',
		'rotateBytes'
	],
	#category : 'Gt4Llm-Operations-Journal',
	#package : 'Gt4Llm-Operations',
	#tag : 'Journal'
}

{ #category : 'instance creation' }
GtLJournalRotation class >> journal: aJournal [
	^ self new setJournal: aJournal
]

{ #category : 'constants' }
GtLJournalRotation class >> rotationLockStaleAge [
	"Far longer than any rotation: a rotation lock older than this was left by an image that quit while it rotated."

	^ 10 minutes
]

{ #category : 'private' }
GtLJournalRotation >> acquireRotationLock: aLock as: anOwner [
	"Whether this rotation holds my rotation lock now: created exclusively, or taken over when stale (isStaleRotationLock:). A lock that cannot be made is not held, and the line goes to the current journal file."

	^ [ GtLCurrentStepTrace
		value: nil
		during: [ aLock
				acquireWith: anOwner
				ifStale: [ :theContents | self isStaleRotationLock: theContents ] ] ]
		on: Error
		do: [ :anError | anError return: false ]
]

{ #category : 'reading' }
GtLJournalRotation >> bytesOf: aFile noting: theUnreadable [
	"nil for a journal file that does not exist, #vanished for one removed or renamed while it was read, its bytes otherwise; a journal file that cannot be read (a folder at its path too) is noted."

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
GtLJournalRotation >> bytesOfFile: aFile [
	"The bytes of one of my files. A folder at its path is refused before it is read: on a real disk a read stream on a folder never reaches its end."

	aFile isDirectory ifTrue: [ ^ self error: 'it is a folder, not a file' ].
	^ aFile binaryReadStreamDo: [ :aStream | aStream upToEnd ]
]

{ #category : 'reading' }
GtLJournalRotation >> contentsNoting: theUnreadable [
	"The bytes of the rotated generation, of the file a rotation set aside and of the current file, in that order (nil for a missing one). The journal asks in its mutex, so a rotation of its image never runs in between. They are read the other way round: a line moves only from the current file to the set-aside one and on to the generation (a rotation by another image), so a line moved between two reads is in what is read next and none is missed (a line read twice is read once). A torn last line of a new generation read in place of the generation is left out silently: its rotation was cut while writing it, and the set-aside file still holds that line. A file that vanishes while it is read was renamed or removed by a rotation: the generation is chosen again (files), at most three times."

	| aCurrent aRotating aRotated aTries |
	aCurrent := self bytesOf: journal file noting: theUnreadable.
	aRotating := self bytesOf: self rotatingFile noting: theUnreadable.
	aTries := 0.
	[ aTries := aTries + 1.
	aRotated := self rotatedFile exists
			ifTrue: [ self bytesOf: self rotatedFile noting: theUnreadable ]
			ifFalse: [ self
					withoutTornTail: (self bytesOf: self newRotatedFile noting: theUnreadable) ].
	aRotated = #vanished and: [ aTries < 3 ] ] whileTrue.
	^ {aRotated.
		aRotating.
		aCurrent}
		collect: [ :each | each = #vanished ifTrue: [ nil ] ifFalse: [ each ] ]
]

{ #category : 'rotating' }
GtLJournalRotation >> decodedLinesOf: aFile [
	aFile exists ifFalse: [ ^ #() ].
	^ journal reader decodedLinesOfBytes: (self bytesOfFile: aFile)
]

{ #category : 'accessing' }
GtLJournalRotation >> files [
	"The rotated generation, the journal file a rotation set aside, and the current journal file. A rotation that stopped after it removed the old generation and before it renamed the new one leaves only the new one: it is read in its place."

	| aRotated |
	aRotated := self rotatedFile exists
			ifTrue: [ self rotatedFile ]
			ifFalse: [ self newRotatedFile ].
	^ {aRotated.
		self rotatingFile.
		journal file} select: [ :each | each exists ]
]

{ #category : 'views' }
GtLJournalRotation >> gtFilesFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Files';
		question: 'Which files hold the journal now, how large are they, and is a rotation running or left half done?';
		priority: 10;
		items: [ {'current' -> journal file.
				'set aside by a rotation' -> self rotatingFile.
				'rotated generation' -> self rotatedFile.
				'generation being written' -> self newRotatedFile.
				'rotation lock' -> self rotationLockFile} ];
		column: 'File'
			text: [ :each | each key ]
			width: 180;
		column: 'Name' text: [ :each | each value basename ];
		column: 'Bytes'
			text: [ :each | each value exists ifTrue: [ each value size printString ] ifFalse: [ 'none' ] ]
			width: 80;
		send: [ :each | each value ]
]

{ #category : 'private' }
GtLJournalRotation >> holdsRotationLock: aLock as: anOwner [
	"Asked before a rotation removes or writes a journal file that another rotation may own."

	^ [ (GtLCanonicalJson lineOf: aLock contents)
		= (GtLCanonicalJson lineOf: anOwner) ]
		on: Error
		do: [ :anError | anError return: false ]
]

{ #category : 'private' }
GtLJournalRotation >> isStaleRotationLock: theContents [
	"A lock older than rotationLockStaleAge, or one that names no time, was left by a rotation whose image quit; so is one dated further in the future than that, made under a wrong clock."

	| aSince |
	aSince := [ DateAndTime fromString: (theContents at: 'since') ]
			on: Error
			do: [ :anError | anError return: nil ].
	^ aSince isNil
		or: [ (DateAndTime now - aSince) abs > self class rotationLockStaleAge ]
]

{ #category : 'accessing' }
GtLJournalRotation >> journal [
	^ journal
]

{ #category : 'rotating' }
GtLJournalRotation >> linesToCarryFrom: aFile recent: theRecentBytes [
	"The lines, as bytes, of aFile that the next generation keeps. Invariant: an operation is dropped only together with its group (it and its repairs), and only when the group is closed: every member ended, none has a line in the recent lines (they are kept whole), and nothing is pending. Pending is the one rule of the read-back operation, GtLPendingUndo>>#actions: its own pending undo and its repairs', less what Undo steps ran, empty once it ended done or is repaired; a repair whose operation is not in these lines keeps its own. The operations are read from aFile and the recent lines together, as a reader groups them (a refused attempt of an id is an operation of its own). The lines of an operation that cannot be read back are kept whole."

	| theOld theRecent theEvents theUnread theOperations theRecentIds theRawIdOf theRootOf theGroups theOpen theRootByRawId theRawIds |
	aFile exists ifFalse: [ ^ #() ].
	theOld := self decodedLinesOf: aFile.
	theRecent := journal reader decodedLinesOfBytes: theRecentBytes.
	theEvents := journal reader
			eventsFrom: (theOld , theRecent
					collect: [ :each | each value ]
					thenSelect: [ :each | each isDictionary ])
			noting: OrderedCollection new
			others: OrderedCollection new.
	theOperations := journal reader
			operationsFrom: theEvents
			noting: OrderedCollection new.
	theRecentIds := ((theRecent collect: [ :each | each value ])
			select: [ :each | each isDictionary ])
			collect: [ :each | each at: 'operation' ifAbsent: [ nil ] ]
			as: Set.
	theRawIdOf := [ :anOperation | anOperation events first operationId ].
	theRawIds := theOperations collect: [ :each | theRawIdOf value: each ] as: Set.
	theUnread := (theEvents collect: [ :each | each operationId ] as: Set)
			reject: [ :each | theRawIds includes: each ].
	theRootOf := [ :anOperation | 
		(anOperation plan notNil
			and: [ anOperation plan repairs notNil
					and: [ theRawIds includes: anOperation plan repairs ] ])
			ifTrue: [ anOperation plan repairs ]
			ifFalse: [ theRawIdOf value: anOperation ] ].
	theGroups := Dictionary new.
	theOperations
		do: [ :each | 
			(theGroups at: (theRootOf value: each) ifAbsentPut: [ OrderedCollection new ])
				add: each ].
	theOpen := Set new.
	theGroups
		keysAndValuesDo: [ :aRootId :theMembers | 
			| theRoots theRepairs |
			theRoots := theMembers select: [ :each | (theRawIdOf value: each) = aRootId ].
			theRepairs := theMembers reject: [ :each | theRoots includes: each ].
			((theMembers
				anySatisfy: [ :each | each isEnded not or: [ theRecentIds includes: (theRawIdOf value: each) ] ])
				or: [ theRoots
						anySatisfy: [ :aRoot | 
							(aRoot isRepair
								ifTrue: [ aRoot pendingUndo ownActions ]
								ifFalse: [ aRoot pendingUndo actionsWithRepairs: theRepairs ]) notEmpty ] ])
				ifTrue: [ theOpen add: aRootId ] ].
	theRootByRawId := Dictionary new.
	theOperations
		do: [ :each | theRootByRawId at: (theRawIdOf value: each) put: (theRootOf value: each) ].
	^ (theOld
		select: [ :each | 
			each value isDictionary
				and: [ (each value at: 'operation' ifAbsent: [ nil ])
						ifNil: [ false ]
						ifNotNil: [ :anId | 
							(theUnread includes: anId)
								or: [ theOpen includes: (theRootByRawId at: anId ifAbsent: [ anId ]) ] ] ] ])
		collect: [ :each | each key ]
]

{ #category : 'accessing' }
GtLJournalRotation >> newRotatedFile [
	^ journal file parent / (self rotatedFile basename , '.new')
]

{ #category : 'private' }
GtLJournalRotation >> releaseRotationLock: aLock as: anOwner [
	"In the ensure: of a rotation, so never an error. A lock that another rotation took over meanwhile is its own, and stays."

	[ aLock
		deleteIf: [ :theContents | (GtLCanonicalJson lineOf: theContents) = (GtLCanonicalJson lineOf: anOwner) ] ]
		on: Error
		do: [ :anError | anError return: false ]
]

{ #category : 'accessing' }
GtLJournalRotation >> rotateBytes [
	"The size of the current file past which the next line rotates first."

	^ rotateBytes
]

{ #category : 'accessing' }
GtLJournalRotation >> rotateBytes: anInteger [
	rotateBytes := anInteger
]

{ #category : 'rotating' }
GtLJournalRotation >> rotateHolding: aLock as: anOwner [
	"Under my rotation lock. Invariant: a rotation loses no line of another writer. The current journal file is first set aside by a rename (rotatingFile), so a later line, of this image or of one that holds the lease now, lands in a fresh current journal file. The next generation is the open groups of the rotated one (all of it when it cannot be read), and the set-aside journal file whole; it is written aside, renamed over the rotated one, and the set-aside journal file is removed last, unless it grew meanwhile (then the next rotation carries it again); a writer that opened it before the rename and writes after the removal finds it no longer at the path and appends its line again (GtLAtomicFile>>#append:). A reader reads all three, so a cut anywhere loses no line, and a repeated line is read once. A rotation cut after it removed the old generation leaves the new one in its place, as a reader reads it: the next rotation first renames it over the missing generation. A rotation whose lock was taken over meanwhile (it stopped so long that it counted as left) renames, writes and removes nothing more: it checks that it still holds the lock before each of them, and the other rotation owns the files."

	| isHeld theRotated aRotating aNew theRecent theCarried |
	isHeld := [ self holdsRotationLock: aLock as: anOwner ].
	theRotated := self rotatedFile.
	aRotating := self rotatingFile.
	aNew := self newRotatedFile.
	isHeld value ifFalse: [ ^ self ].
	aRotating exists ifFalse: [ journal file copy renameTo: aRotating basename ].
	isHeld value ifFalse: [ ^ self ].
	(theRotated exists not and: [ aNew exists ])
		ifTrue: [ aNew copy renameTo: theRotated basename ].
	theRecent := self bytesOfFile: aRotating.
	theCarried := [ self linesToCarryFrom: theRotated recent: theRecent ]
			on: Error
			do: [ :anError | 
				anError
					return: ((self decodedLinesOf: theRotated) collect: [ :each | each key ]) ].
	isHeld value ifFalse: [ ^ self ].
	aNew ensureDelete.
	aNew
		binaryWriteStreamDo: [ :aStream | 
			theCarried
				do: [ :each | 
					aStream
						nextPutAll: each;
						nextPutAll: #[10] ].
			aStream nextPutAll: theRecent.
			(theRecent isEmpty or: [ theRecent last = 10 ])
				ifFalse: [ aStream nextPutAll: #[10] ] ].
	isHeld value ifFalse: [ ^ self ].
	theRotated ensureDelete.
	isHeld value ifFalse: [ ^ self ].
	aNew copy renameTo: theRotated basename.
	self rotationReplacedTheGeneration.
	isHeld value ifFalse: [ ^ self ].
	(aRotating exists and: [ aRotating size = theRecent size ])
		ifTrue: [ aRotating ensureDelete ]
]

{ #category : 'rotating' }
GtLJournalRotation >> rotateIfNeeded [
	"In the journal's mutex. A rotation runs only while it holds my rotation lock, created exclusively, since two rotations at once remove each other's generation; while another holds it the line goes to the current journal file. A stale lock (isStaleRotationLock:) is taken over, and the lock is never made without the journal's folder."

	| aLock anOwner |
	(self rotatingFile exists or: [ journal fileSize >= rotateBytes ])
		ifFalse: [ ^ self ].
	aLock := GtLLockFile inItsFolder: self rotationLockFile.
	anOwner := OrderedDictionary new
			at: 'rotation' put: UUID new asString;
			at: 'since' put: DateAndTime now printString;
			yourself.
	(self acquireRotationLock: aLock as: anOwner) ifFalse: [ ^ self ].
	[ self rotateHolding: aLock as: anOwner ]
		ensure: [ self releaseRotationLock: aLock as: anOwner ]
]

{ #category : 'accessing' }
GtLJournalRotation >> rotatedFile [
	^ journal file parent
		/ (journal file basenameWithoutExtension , '.1.' , journal file extension)
]

{ #category : 'accessing' }
GtLJournalRotation >> rotatingFile [
	"Where a rotation sets the current journal file aside, by a rename, before it builds the next generation."

	^ journal file parent
		/ (journal file basenameWithoutExtension , '.rotating.' , journal file extension)
]

{ #category : 'accessing' }
GtLJournalRotation >> rotationLockFile [
	"Held while a rotation runs (rotateIfNeeded), so that two images never rotate my files at once."

	^ journal file parent
		/ (journal file basenameWithoutExtension , '.rotation.lock')
]

{ #category : 'private' }
GtLJournalRotation >> rotationReplacedTheGeneration [
	"Sent by a rotation once the next generation is in place, before the set-aside journal file is removed. Nothing to do here; an example's rotation holds there."

	
]

{ #category : 'initialization' }
GtLJournalRotation >> setJournal: aJournal [
	journal := aJournal.
	rotateBytes := 1024 * 1024
]

{ #category : 'private' }
GtLJournalRotation >> withoutTornTail: theBytesOrNil [
	(theBytesOrNil isNil
		or: [ theBytesOrNil = #vanished
				or: [ theBytesOrNil isEmpty or: [ theBytesOrNil last = 10 ] ] ])
		ifTrue: [ ^ theBytesOrNil ].
	^ theBytesOrNil copyFrom: 1 to: (theBytesOrNil lastIndexOf: 10)
]
