"
I am a lock file that names its owner inside, such as the lock of a lease or of a shared download.

I am created exclusively ({{gtMethod:GtLLockFile>>#acquireWith:ifStale:}}), never by a read, a compare and a write. My caller says when the owner I name is gone; a stale lock is taken by a rename to a unique name and replaced only when the taken file still holds what was judged, so of two images that judge it at once only one takes it.

Only the owner removes me ({{gtMethod:GtLLockFile>>#deleteIf:}}) and renews me ({{gtMethod:GtLLockFile>>#renew:with:}}, written over by a rename, so I never go missing meanwhile). Someone else who wants me waits until I am gone or stale ({{gtMethod:GtLLockFile>>#waitUntilReleasedOrStale:with:timeout:}}), then tries again and checks what I protect. {{gtMethod:GtLLockFile class>>#inItsFolder:}} gives a lock that is never made without its folder.
"
Class {
	#name : 'GtLLockFile',
	#superclass : 'Object',
	#instVars : [
		'file',
		'createsItsFolder'
	],
	#category : 'Gt4Llm-Host-Files',
	#package : 'Gt4Llm-Host',
	#tag : 'Files'
}

{ #category : 'instance creation' }
GtLLockFile class >> inItsFolder: aFile [
	"A lock that is never made without its folder: a lock of a folder that went away (a journal's rotation lock after a Delete) is not made, and the folder is not made again."

	^ (self on: aFile) beInItsFolder
]

{ #category : 'instance creation' }
GtLLockFile class >> on: aFile [
	^ self new setFile: aFile
]

{ #category : 'locking' }
GtLLockFile >> acquireWith: aDictionary ifStale: aBlock [
	"Answers whether this call holds the lock: created exclusively, or a stale lock (aBlock answers true for its contents) replaced after a check."

	| theContents |
	(self createWith: aDictionary) ifTrue: [ ^ true ].
	theContents := self contents.
	theContents ifNil: [ ^ self createWith: aDictionary ].
	(aBlock value: theContents) ifFalse: [ ^ false ].
	^ self replace: theContents with: aDictionary
]

{ #category : 'initialization' }
GtLLockFile >> beInItsFolder [
	createsItsFolder := false
]

{ #category : 'reading' }
GtLLockFile >> contents [
	"nil when there is no lock; an unreadable lock (a writer died half way) answers an empty dictionary: it names no owner."

	file exists ifFalse: [ ^ nil ].
	^ [ GtLCanonicalJson readFile: file ]
		on: Error
		do: [ :anError | anError return: OrderedDictionary new ]
]

{ #category : 'private' }
GtLLockFile >> contentsOf: aFile [
	^ [ GtLCanonicalJson readFile: aFile ]
		on: Error
		do: [ :anError | anError return: OrderedDictionary new ]
]

{ #category : 'locking' }
GtLLockFile >> createWith: aDictionary [
	| aText |
	aText := GtLCanonicalJson textOf: aDictionary.
	createsItsFolder == false
		ifTrue: [ ^ (GtLAtomicFile on: file) writeExclusivelyInItsFolder: aText ].
	^ (GtLAtomicFile on: file) writeExclusively: aText
]

{ #category : 'locking' }
GtLLockFile >> deleteIf: aBlock [
	"Only the owner removes its lock: aBlock answers whether the contents name the caller. The lock is first renamed to a name of its own, which no one else makes, and deleted there: a poller may create the lock again at once, and that new lock is never taken for the old one (the system's delete checks that the name is gone). A lock that is no longer the caller's after the rename is put back. A lock that went away meanwhile is not an error."

	| aReleased |
	(self contents ifNil: [ ^ false ])
		in: [ :theContents | (aBlock value: theContents) ifFalse: [ ^ false ] ].
	aReleased := file parent / (file basename , '.released-' , UUID new asString).
	[ file fileSystem rename: file to: aReleased ]
		on: FileDoesNotExistException
		do: [ :anError | ^ true ].
	(aBlock value: (self contentsOf: aReleased))
		ifFalse: [ self putBack: aReleased.
			^ false ].
	aReleased ensureDelete.
	^ true
]

{ #category : 'testing' }
GtLLockFile >> exists [
	^ file exists
]

{ #category : 'accessing' }
GtLLockFile >> file [
	^ file
]

{ #category : 'private' }
GtLLockFile >> putBack: aTakenFile [
	"A lock created meanwhile wins: the taken file gets the lock's name back only when no lock has it, in one step of the system (a link, which fails on a name that exists: gtlCreate:exclusivelyFrom:), and its taken name is removed either way. A check that the name is free, then a rename, would replace a lock created between the two."

	file fileSystem store gtlCreate: file exclusivelyFrom: aTakenFile
]

{ #category : 'locking' }
GtLLockFile >> renew: theExpectedContents with: aDictionary [
	"The holder's own renewal: the new contents are renamed over the lock, so the file never goes missing and no newcomer creates it meanwhile; a lock that no longer holds what the holder read is left as it is. Answers whether the lock was written. The read and the rename are two steps: a rival that takes a stale lock over between them (replace:with:) has its new lock written over and believes it holds the lock until it reads the file again (GtLWorkbenchLease>>#renewMine: says why that is bounded for the lease)."

	(self contentsOf: file) = theExpectedContents ifFalse: [ ^ false ].
	^ [ GtLCanonicalJson write: aDictionary toFile: file.
	true ] on: Error do: [ :anError | anError return: false ]
]

{ #category : 'locking' }
GtLLockFile >> replace: theExpectedContents with: aDictionary [
	"Two workbench images may judge the same stale lock at once. Only the one whose rename of the lock to a unique name succeeds goes on; the file it took must still hold what it judged, else it is put back. Then the new lock is created exclusively."

	| aTaken |
	aTaken := file parent / (file basename , '.taken-' , UUID new asString).
	[ file fileSystem rename: file to: aTaken ]
		on: FileDoesNotExistException
		do: [ :anError | ^ false ].
	(self contentsOf: aTaken) = theExpectedContents
		ifFalse: [ self putBack: aTaken.
			^ false ].
	aTaken ensureDelete.
	^ self createWith: aDictionary
]

{ #category : 'initialization' }
GtLLockFile >> setFile: aFile [
	file := aFile
]

{ #category : 'waiting' }
GtLLockFile >> waitUntilReleasedOrStale: aBlock with: aPoller timeout: aDuration [
	"Answers whether the lock went away or names an owner that is gone (aBlock answers that for its contents, asked about once a second); the poller then tries to acquire it again, which replaces a stale lock, and checks again what it protected."

	| aNextJudgement |
	aNextJudgement := Time millisecondClockValue + 1000.
	^ aPoller
		waitUntil: [ file exists not
				or: [ Time millisecondClockValue >= aNextJudgement
						and: [ aNextJudgement := Time millisecondClockValue + 1000.
							self contents
								ifNil: [ true ]
								ifNotNil: [ :theContents | aBlock value: theContents ] ] ] ]
		timeout: aDuration
]
