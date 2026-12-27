"
I am a lock file that names its owner inside, such as the lock of a lease or of a shared download.

I am created exclusively ({{gtMethod:GtLOwnedLock>>#acquireWith:ifStale:}}), never by a read, a compare and a write. My caller says when the owner I name is gone; a stale lock is taken by a rename to a unique name and replaced only when the taken file still holds what was judged, so of two images that judge it at once only one takes it.

Only the owner removes me ({{gtMethod:GtLOwnedLock>>#deleteIf:}}) and renews me ({{gtMethod:GtLOwnedLock>>#renew:with:}}, written over by a rename, so I never go missing meanwhile). A waiter waits until I am gone or stale ({{gtMethod:GtLOwnedLock>>#waitUntilReleasedOrStale:with:timeout:}}), then tries again and checks what I protected. {{gtMethod:GtLOwnedLock class>>#inItsFolder:}} gives a lock that is never made without its folder.
"
Class {
	#name : 'GtLOwnedLock',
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
GtLOwnedLock class >> inItsFolder: aFile [
	"A lock that is never made without its folder: a lock of a folder that went away (a journal's rotation lock after a Delete) is not made, and the folder is not made again."

	^ (self on: aFile) beInItsFolder
]

{ #category : 'instance creation' }
GtLOwnedLock class >> on: aFile [
	^ self new setFile: aFile
]

{ #category : 'locking' }
GtLOwnedLock >> acquireWith: aDictionary ifStale: aBlock [
	"Answers whether this call holds the lock: created exclusively, or a stale lock (aBlock answers true for its contents) replaced after a check."

	| theContents |
	(self createWith: aDictionary) ifTrue: [ ^ true ].
	theContents := self contents.
	theContents ifNil: [ ^ self createWith: aDictionary ].
	(aBlock value: theContents) ifFalse: [ ^ false ].
	^ self replace: theContents with: aDictionary
]

{ #category : 'initialization' }
GtLOwnedLock >> beInItsFolder [
	createsItsFolder := false
]

{ #category : 'reading' }
GtLOwnedLock >> contents [
	"nil when there is no lock; an unreadable lock (a writer died half way) answers an empty dictionary: it names no owner."

	file exists ifFalse: [ ^ nil ].
	^ [ (GtLAtomicFile on: file) readJson ]
		on: Error
		do: [ :anError | anError return: OrderedDictionary new ]
]

{ #category : 'private' }
GtLOwnedLock >> contentsOf: aFile [
	^ [ (GtLAtomicFile on: aFile) readJson ]
		on: Error
		do: [ :anError | anError return: OrderedDictionary new ]
]

{ #category : 'locking' }
GtLOwnedLock >> createWith: aDictionary [
	createsItsFolder == false
		ifTrue: [ ^ (GtLAtomicFile on: file) writeJsonExclusivelyInItsFolder: aDictionary ].
	^ (GtLAtomicFile on: file) writeJsonExclusively: aDictionary
]

{ #category : 'locking' }
GtLOwnedLock >> deleteIf: aBlock [
	"Only the owner removes its lock: aBlock answers whether the contents name the caller. The lock is first renamed to a name of its own, which no one else makes, and deleted there: a waiter may create the lock again at once, and that new lock is never taken for the old one (the system's delete checks that the name is gone). A lock that is no longer the caller's after the rename is put back. A lock that went away meanwhile is not an error."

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
GtLOwnedLock >> exists [
	^ file exists
]

{ #category : 'accessing' }
GtLOwnedLock >> file [
	^ file
]

{ #category : 'private' }
GtLOwnedLock >> putBack: aTakenFile [
	"A lock created meanwhile wins: the one taken by mistake is dropped."

	[ file fileSystem rename: aTakenFile to: file ]
		on: FileExists
		do: [ :anError | aTakenFile ensureDelete ]
]

{ #category : 'locking' }
GtLOwnedLock >> renew: theExpectedContents with: aDictionary [
	"The holder's own renewal: the new contents are renamed over the lock, so the file never goes missing and no newcomer can create it meanwhile. A lock that no longer holds what the holder read is left as it is. Answers whether the lock was written: a renewal the system refused is none."

	(self contentsOf: file) = theExpectedContents ifFalse: [ ^ false ].
	^ [ (GtLAtomicFile on: file) writeJson: aDictionary.
	true ] on: Error do: [ :anError | anError return: false ]
]

{ #category : 'locking' }
GtLOwnedLock >> replace: theExpectedContents with: aDictionary [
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
GtLOwnedLock >> setFile: aFile [
	file := aFile
]

{ #category : 'waiting' }
GtLOwnedLock >> waitUntilReleasedOrStale: aBlock with: aWaiter timeout: aDuration [
	"Answers whether the lock went away or names an owner that is gone (aBlock answers that for its contents, asked about once a second); the waiter then tries to acquire it again, which replaces a stale lock, and checks again what it protected."

	| aNextJudgement |
	aNextJudgement := Time millisecondClockValue + 1000.
	^ aWaiter
		waitUntil: [ file exists not
				or: [ Time millisecondClockValue >= aNextJudgement
						and: [ aNextJudgement := Time millisecondClockValue + 1000.
							self contents
								ifNil: [ true ]
								ifNotNil: [ :theContents | aBlock value: theContents ] ] ] ]
		timeout: aDuration
]
