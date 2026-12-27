"
I make a shared artefact, such as a download, once, also when several runners or images want it at the same time.

One owner does the work under a lock file ({{gtClass:GtLOwnedLock}}) that names it: its VM session, the VM's pid and start time, a token of its own, and what a consumer notes ({{gtMethod:GtLSingleFlight>>#noteOwner:as:}}). The others wait until the lock goes, then check again whether the work is done ({{gtMethod:GtLSingleFlight>>#run:unless:step:timeout:}}). The wait is a wait of their step, so a cancel ends it, and it judges the lock again about once a second, so an owner that went away during the wait is taken over.

A lock is stale when its owner is gone, so a dead owner never blocks the next one. The owner is gone when:
- it is of this VM session and its token is not in flight here (another runner of this image included); a token is in flight before its owner tries the lock, so no flight of this image takes over a lock just taken;
- it is of another VM and its process is not alive;
- it is of another VM without a pid and the consumer judges it gone ({{gtMethod:GtLSingleFlight>>#judgeOwnersWithoutProcessBy:}}); without a judge such an owner is never taken over. {{gtClass:GtLDownloadAction}} downloads through me.
"
Class {
	#name : 'GtLSingleFlight',
	#superclass : 'Object',
	#instVars : [
		'lock',
		'host',
		'subject',
		'owner',
		'ownerWithoutProcessJudge'
	],
	#classInstVars : [
		'runningTokens',
		'tokensMutex'
	],
	#category : 'Gt4Llm-Operations-Images-Installations',
	#package : 'Gt4Llm-Operations-Images',
	#tag : 'Installations'
}

{ #category : 'accessing' }
GtLSingleFlight class >> currentVmSessionId [
	^ Smalltalk session id asString
]

{ #category : 'testing' }
GtLSingleFlight class >> isRunning: aToken [
	"Whether a flight of this VM session with aToken is in progress: the lock of an owner of this image is live exactly then."

	^ self tokensMutex
		critical: [ runningTokens notNil and: [ runningTokens includes: aToken ] ]
]

{ #category : 'instance creation' }
GtLSingleFlight class >> lock: anOwnedLock host: aHost subject: aString [
	^ self new
		setLock: anOwnedLock
		host: aHost
		subject: aString
]

{ #category : 'running' }
GtLSingleFlight class >> running: aToken during: aBlock [
	self tokensMutex
		critical: [ (runningTokens ifNil: [ runningTokens := Set new ]) add: aToken ].
	^ aBlock
		ensure: [ self tokensMutex critical: [ runningTokens remove: aToken ifAbsent: [ nil ] ] ]
]

{ #category : 'private' }
GtLSingleFlight class >> tokensMutex [
	^ tokensMutex ifNil: [ tokensMutex := Mutex new ]
]

{ #category : 'testing' }
GtLSingleFlight >> isStale: theOwner [
	| aPid anIdentity |
	(theOwner at: 'vmSessionId' ifAbsent: [ nil ]) = self class currentVmSessionId
		ifTrue: [ ^ (self class isRunning: (theOwner at: 'token' ifAbsent: [ nil ])) not ].
	aPid := theOwner at: 'pid' ifAbsent: [ nil ].
	aPid isInteger
		ifTrue: [ anIdentity := host processes identityOf: aPid.
			anIdentity ifNil: [ ^ true ].
			^ (theOwner at: 'startTime' ifAbsent: [ nil ])
				ifNil: [ false ]
				ifNotNil: [ :aStartTime | aStartTime ~= anIdentity startTime ] ].
	^ ownerWithoutProcessJudge
		ifNil: [ false ]
		ifNotNil: [ :aBlock | aBlock value: theOwner ]
]

{ #category : 'accessing' }
GtLSingleFlight >> judgeOwnersWithoutProcessBy: aBlock [
	"aBlock answers whether the lock of an owner of another VM without a pid is stale; without it such a lock is never taken over."

	ownerWithoutProcessJudge := aBlock
]

{ #category : 'accessing' }
GtLSingleFlight >> lock [
	^ lock
]

{ #category : 'accessing' }
GtLSingleFlight >> noteOwner: aKey as: aValue [
	"What a client tells of the owner, written into the lock with it (the workbench's lease holder)."

	owner at: aKey put: aValue
]

{ #category : 'accessing' }
GtLSingleFlight >> owner [
	^ owner
]

{ #category : 'running' }
GtLSingleFlight >> run: aBlock unless: aDoneBlock step: aStep timeout: aDuration [
	"Answers true when this flight did the work, false when aDoneBlock says it is done (by another owner, possibly after a wait). My token is in flight before I try the lock, so no other flight of this image judges my new lock stale. A waiter tries again once the lock went away or its owner is stale."

	| aToken aDidTheWork |
	aToken := owner at: 'token'.
	[ aDoneBlock value ifTrue: [ ^ false ].
	aDidTheWork := self class
			running: aToken
			during: [ (lock acquireWith: owner ifStale: [ :theOwner | self isStale: theOwner ])
					and: [ aBlock ensure: [ lock deleteIf: [ :theOwner | theOwner = owner ] ].
						true ] ].
	aDidTheWork ifTrue: [ ^ true ].
	aStep message: 'another ' , subject , ' is running'.
	(lock
		waitUntilReleasedOrStale: [ :theOwner | self isStale: theOwner ]
		with: aStep
		timeout: aDuration)
		ifFalse: [ self
				error: 'the other ' , subject , ' did not finish; lock ' , lock file fullName ] ]
		repeat
]

{ #category : 'initialization' }
GtLSingleFlight >> setLock: anOwnedLock host: aHost subject: aString [
	| aPid |
	lock := anOwnedLock.
	host := aHost.
	subject := aString.
	aPid := aHost processes currentProcessId.
	owner := OrderedDictionary new
			at: 'vmSessionId' put: self class currentVmSessionId;
			at: 'pid' put: aPid;
			at: 'startTime'
				put: ((aHost processes identityOf: aPid)
						ifNotNil: [ :anIdentity | anIdentity startTime ]);
			at: 'token' put: UUID new asString36;
			at: 'subject' put: aString;
			yourself
]
