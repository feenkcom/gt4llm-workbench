"
I test the atomic writes and the owned locks of the host on the real disk, in temporary folders that each example deletes.

They need the disk because what they check is what its system calls do: a rename over a file, an exclusive create, a file the system refuses to change. They cover:
- replacing a file with {{gtClass:GtLAtomicFile}}: it works in a folder whose name is not ASCII, a replace the system refuses signals and keeps what the file held, and a write cut before its rename deletes its temporary file ({{gtMethod:GtLAtomicFileExamples>>#aWriteCutBeforeItsRenameLeavesNoTemporaryFile}})
- appending to a file that another image moves away between the check and the open: the file is made again with the new bytes only ({{gtMethod:GtLAtomicFileExamples>>#anAppendCreatesAFileMovedAwayBeforeItsOpen}}, with {{gtClass:GtLExampleVanishingFile}})
- owned locks ({{gtClass:GtLOwnedLock}}): a renewal the system refuses answers false, the owner's release keeps a lock a waiter made meanwhile ({{gtMethod:GtLAtomicFileExamples>>#anOwnersReleaseKeepsALockAWaiterMadeMeanwhile}}), and a lock gone during its release is released

Every example leaves no temporary file behind. Together they show that a write either lands whole or fails with an error: a file is never lost or half-written without the caller knowing.
"
Class {
	#name : 'GtLAtomicFileExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Host-Examples-Files',
	#package : 'Gt4Llm-Host-Examples',
	#tag : 'Files'
}

{ #category : 'examples' }
GtLAtomicFileExamples >> aLockGoneDuringItsReleaseIsReleased [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-27 a lock that goes away while its owner releases it is released without an error (on the real disk)'>
	| aFolder aLock theMine |
	aFolder := self newFolderNamed: 'gtl-lock-gone'.
	aLock := GtLOwnedLock on: aFolder / 'x.lock'.
	theMine := OrderedDictionary new
			at: 'owner' put: 'mine';
			yourself.
	[ self assert: (aLock createWith: theMine).
	self
		assert: (aLock
				deleteIf: [ :theContents | 
					aLock file ensureDelete.
					theContents = theMine ]).
	self assert: aLock exists not.
	self assert: aFolder children isEmpty ] ensure: [ aFolder ensureDeleteAll ].
	^ aLock
]

{ #category : 'examples' }
GtLAtomicFileExamples >> aRenewalTheSystemRefusesAnswersFalse [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-27 the holder''s renewal of its lock answers false when the system refused to write it (the lock file is locked): a holder never believes in a renewal that did not happen (on the real disk)'>
	| aFolder aLock theContents aRenewed |
	aFolder := self newFolderNamed: 'gtl-atomic-renewal'.
	aLock := GtLOwnedLock on: aFolder / 'lease.lock'.
	self
		assert: (aLock
				createWith: (OrderedDictionary new
						at: 'holder' put: 'h1';
						yourself)).
	self
		assert: (aLock
				renew: aLock contents
				with: (OrderedDictionary new
						at: 'holder' put: 'h1';
						at: 'renewal' put: 1;
						yourself)).
	theContents := aLock contents.
	[ self lock: aLock file.
	aRenewed := aLock
			renew: theContents
			with: (OrderedDictionary new
					at: 'holder' put: 'h1';
					at: 'renewed' put: true;
					yourself).
	self assert: aRenewed not.
	self assert: (self temporaryFilesIn: aFolder) isEmpty ]
		ensure: [ self unlock: aLock file.
			aFolder ensureDeleteAll ].
	^ aLock
]

{ #category : 'examples' }
GtLAtomicFileExamples >> aReplaceInAFolderWhoseNameIsNotAsciiWritesTheFile [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-27 an atomic write reaches its file whatever characters the path of its folder holds (accented, non-Latin): the replace and the exclusive create both write it, and no temporary file is left (on the real disk)'>
	| aFolder aFile anExclusive theRead |
	aFolder := self newFolderNamed: 'gtl-atomic-café-日本'.
	[ aFile := aFolder / 'settings.json'.
	(GtLAtomicFile on: aFile)
		writeJson: (OrderedDictionary new
				at: 'a' put: 1;
				yourself).
	(GtLAtomicFile on: aFile)
		writeJson: (OrderedDictionary new
				at: 'a' put: 2;
				yourself).
	anExclusive := aFolder / 'lock.json'.
	self
		assert: ((GtLAtomicFile on: anExclusive)
				writeJsonExclusively: (OrderedDictionary new
						at: 'b' put: 3;
						yourself)).
	theRead := (GtLAtomicFile on: aFile) readJson.
	self assert: (theRead at: 'a') equals: 2.
	self assert: ((GtLAtomicFile on: anExclusive) readJson at: 'b') equals: 3.
	self assert: (self temporaryFilesIn: aFolder) isEmpty ]
		ensure: [ aFolder ensureDeleteAll ].
	^ theRead
]

{ #category : 'examples' }
GtLAtomicFileExamples >> aReplaceTheSystemRefusesSignalsAndKeepsTheFile [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-27 an atomic write that the system refuses (the file is locked, or a folder is at its path) signals, keeps what the file held and leaves no temporary file: a lost write is never silent (on the real disk)'>
	| aFolder aFile aFailure |
	aFolder := self newFolderNamed: 'gtl-atomic-refused'.
	aFile := aFolder / 'session.json'.
	(GtLAtomicFile on: aFile)
		writeJson: (OrderedDictionary new
				at: 'a' put: 0;
				yourself).
	[ self lock: aFile.
	aFailure := [ (GtLAtomicFile on: aFile)
			writeJson: (OrderedDictionary new
					at: 'a' put: 1;
					yourself).
		nil ] on: Error do: [ :anError | anError return: anError messageText ].
	self assert: aFailure notNil.
	self assert: (aFailure includesSubstring: 'refused').
	self assert: (self temporaryFilesIn: aFolder) isEmpty.
	(self isLocked: aFile)
		ifTrue: [ self assert: ((GtLAtomicFile on: aFile) readJson at: 'a') equals: 0 ] ]
		ensure: [ self unlock: aFile.
			aFolder ensureDeleteAll ].
	^ aFailure
]

{ #category : 'examples' }
GtLAtomicFileExamples >> aWriteCutBeforeItsRenameLeavesNoTemporaryFile [
	"A write cut while it writes its temporary file (a terminate, a full volume; here a value that cannot be written) deletes that file and leaves the target as it was: nothing sweeps temporary files later."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-27 an atomic write cut before its rename (a terminate of its process, a full volume) deletes its temporary file and keeps what the file held (on the real disk)'>
	| aFolder aFile aFailure |
	aFolder := self newFolderNamed: 'gtl-atomic-cut'.
	aFile := aFolder / 'session.json'.
	[ (GtLAtomicFile on: aFile) write: 'before'.
	aFailure := [ (GtLAtomicFile on: aFile) write: 42.
		nil ] on: Error do: [ :anError | anError return: anError ].
	self assert: aFailure notNil.
	self assert: (self temporaryFilesIn: aFolder) isEmpty.
	self assert: aFile contents equals: 'before' ]
		ensure: [ aFolder ensureDeleteAll ].
	^ aFailure
]

{ #category : 'examples' }
GtLAtomicFileExamples >> anAppendCreatesAFileMovedAwayBeforeItsOpen [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-27 an append reaches its file when another image moves the file away between the check and the open (a rotation sets it aside): the file is created again and the bytes are its only contents (on the real disk)'>
	| aFolder aFile aMoving |
	aFolder := self newFolderNamed: 'gtl-atomic-moved-é'.
	[ aFile := aFolder / 'journal.jsonl'.
	aFile writeStreamDo: [ :aStream | aStream nextPutAll: 'old' ].
	aMoving := GtLExampleVanishingFile
			on: aFile
			movedAwayAtCall: 1
			of: #exists.
	(GtLAtomicFile on: aMoving) append: 'new' utf8Encoded.
	self assert: aMoving movedFile contents equals: 'old'.
	self assert: aFile contents equals: 'new' ] ensure: [ aFolder ensureDeleteAll ].
	^ aMoving
]

{ #category : 'examples' }
GtLAtomicFileExamples >> anOwnersReleaseKeepsALockAWaiterMadeMeanwhile [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-27 the owner''s release of its lock never removes a lock another owner made meanwhile: the lock is renamed to a name of its own, checked there, and put back when it is not the owner''s (on the real disk)'>
	| aFolder aLock theMine theWaiters aReleased |
	aFolder := self newFolderNamed: 'gtl-lock-release'.
	aLock := GtLOwnedLock on: aFolder / 'x.lock'.
	theMine := OrderedDictionary new
			at: 'owner' put: 'mine';
			yourself.
	theWaiters := OrderedDictionary new
			at: 'owner' put: 'a waiter';
			yourself.
	[ self assert: (aLock createWith: theMine).
	aReleased := aLock
			deleteIf: [ :theContents | 
				theContents = theMine
					ifTrue: [ (GtLAtomicFile on: aLock file) writeJson: theWaiters ].
				theContents = theMine ].
	self assert: aReleased not.
	self assert: aLock contents equals: theWaiters.
	self assert: aFolder children size equals: 1 ]
		ensure: [ aFolder ensureDeleteAll ].
	^ aLock
]

{ #category : 'private' }
GtLAtomicFileExamples >> chflags [
	^ '/usr/bin/chflags'
]

{ #category : 'private' }
GtLAtomicFileExamples >> isLockable: aFile [
	^ Smalltalk os isMacOS and: [ self chflags asFileReference exists ]
]

{ #category : 'private' }
GtLAtomicFileExamples >> isLocked: aFile [
	^ (self isLockable: aFile) and: [ aFile isFile ]
]

{ #category : 'private' }
GtLAtomicFileExamples >> lock: aFile [
	"The file locked against changes (chflags uchg) where the system has it; elsewhere a folder takes its place, which a rename of a file never replaces."

	(self isLockable: aFile)
		ifTrue: [ ^ GtLHost current processes
				basicRun: (GtLCommand
						executable: self chflags
						arguments: {'uchg'.
								aFile fullName}) ].
	aFile ensureDelete.
	(aFile / 'held') ensureCreateFile
]

{ #category : 'private' }
GtLAtomicFileExamples >> newFolderNamed: aString [
	^ (FileLocator temp / (aString , '-' , UUID new asString36)) asFileReference
		ensureCreateDirectory
]

{ #category : 'private' }
GtLAtomicFileExamples >> temporaryFilesIn: aFolder [
	^ aFolder children select: [ :each | each basename endsWith: '.tmp' ]
]

{ #category : 'private' }
GtLAtomicFileExamples >> unlock: aFile [
	(self isLockable: aFile)
		ifTrue: [ GtLHost current processes
				basicRun: (GtLCommand
						executable: self chflags
						arguments: {'nouchg'.
								aFile fullName}) ]
]
