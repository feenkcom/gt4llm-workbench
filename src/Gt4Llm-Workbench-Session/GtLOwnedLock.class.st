"
I am a lock file with my owner inside: workbench.lock, manager.lock and the lock of a shared download. I am created exclusively (link(2) on disk), never by a read-compare-write. I am stale when my owner is gone (the caller says what gone means), and a stale lock is replaced by rename only after a second read shows the same contents; a waiter waits for me to go away, then checks again what I protected.
"
Class {
	#name : 'GtLOwnedLock',
	#superclass : 'Object',
	#instVars : [
		'file'
	],
	#category : 'Gt4Llm-Workbench-Session-Model',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'Model'
}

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
	^ (GtLAtomicFile on: file) writeJsonExclusively: aDictionary
]

{ #category : 'locking' }
GtLOwnedLock >> deleteIf: aBlock [
	"Only the owner removes its lock: aBlock answers whether the contents name the caller."

	(self contents ifNil: [ ^ false ])
		in: [ :theContents | (aBlock value: theContents) ifFalse: [ ^ false ] ].
	file ensureDelete.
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

	file exists ifTrue: [ ^ aTakenFile ensureDelete ].
	file fileSystem rename: aTakenFile to: file
]

{ #category : 'locking' }
GtLOwnedLock >> renew: theExpectedContents with: aDictionary [
	"The holder's own renewal: the new contents are renamed over the lock, so the file never goes missing and no newcomer can create it meanwhile. A lock that no longer holds what the holder read is left as it is."

	(self contentsOf: file) = theExpectedContents ifFalse: [ ^ false ].
	(GtLAtomicFile on: file) writeJson: aDictionary.
	^ true
]

{ #category : 'locking' }
GtLOwnedLock >> replace: theExpectedContents with: aDictionary [
	"Two managers may judge the same stale lock at once. Only the one whose rename of the lock to a unique name succeeds goes on; the file it took must still hold what it judged, else it is put back. Then the new lock is created exclusively."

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
GtLOwnedLock >> waitUntilReleasedWith: aWaiter timeout: aDuration [
	"Answers whether the lock went away; the waiter then checks again what the lock protected."

	^ aWaiter waitUntil: [ file exists not ] timeout: aDuration
]
