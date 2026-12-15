"
I make sure that a shared artefact of the workbench (a download, the ACP adapter install) is made once, also when several images want it at the same time: one owner does the work under a GtLOwnedLock that names it (lease holder, VM session, VM pid and start time, a token of its own), and the others wait for the lock to go and check again. A lock is stale when its owner is gone, so a dead owner never blocks the next one: an owner of this VM session whose token is not in flight here, an owner of another VM whose process is not alive, or an owner without a pid that is not the lease holder.
"
Class {
	#name : 'GtLSingleFlight',
	#superclass : 'Object',
	#instVars : [
		'lock',
		'workbench',
		'subject',
		'owner',
		'staleAction'
	],
	#classInstVars : [
		'runningTokens',
		'tokensMutex'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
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
GtLSingleFlight class >> lock: anOwnedLock in: aWorkbench subject: aString [
	^ self new
		setLock: anOwnedLock
		workbench: aWorkbench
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
		ifTrue: [ anIdentity := workbench environment processRunner identityOf: aPid.
			anIdentity ifNil: [ ^ true ].
			^ (theOwner at: 'startTime' ifAbsent: [ nil ])
				ifNil: [ false ]
				ifNotNil: [ :aStartTime | aStartTime ~= anIdentity startTime ] ].
	^ (workbench lease currentHolder ifNil: [ ^ true ])
		in: [ :aHolder | 
			(aHolder at: 'holderId' ifAbsent: [ nil ])
				~= (theOwner at: 'holderId' ifAbsent: [ nil ]) ]
]

{ #category : 'accessing' }
GtLSingleFlight >> lock [
	^ lock
]

{ #category : 'accessing' }
GtLSingleFlight >> onStale: aBlock [
	"aBlock cleans up after a stale owner (its contents) before the lock is taken over."

	staleAction := aBlock
]

{ #category : 'accessing' }
GtLSingleFlight >> owner [
	^ owner
]

{ #category : 'running' }
GtLSingleFlight >> run: aBlock unless: aDoneBlock step: aStep timeout: aDuration [
	"Answers true when this flight did the work, false when aDoneBlock says it is done (by another owner, possibly after a wait)."

	[ aDoneBlock value ifTrue: [ ^ false ].
	(lock
		acquireWith: owner
		ifStale: [ :theOwner | 
			(self isStale: theOwner)
				and: [ staleAction ifNotNil: [ staleAction value: theOwner ].
					true ] ])
		ifTrue: [ self class
				running: (owner at: 'token')
				during: [ aBlock ensure: [ lock deleteIf: [ :theOwner | theOwner = owner ] ] ].
			^ true ].
	aStep message: 'another ' , subject , ' is running'.
	(lock waitUntilReleasedWith: aStep timeout: aDuration)
		ifFalse: [ self
				error: 'the other ' , subject , ' did not finish; lock ' , lock file fullName ] ]
		repeat
]

{ #category : 'initialization' }
GtLSingleFlight >> setLock: anOwnedLock workbench: aWorkbench subject: aString [
	| aPid |
	lock := anOwnedLock.
	workbench := aWorkbench.
	subject := aString.
	aPid := aWorkbench environment platform currentProcessId.
	owner := OrderedDictionary new
			at: 'holderId' put: aWorkbench lease holderId;
			at: 'vmSessionId' put: self class currentVmSessionId;
			at: 'pid' put: aPid;
			at: 'startTime'
				put: ((aWorkbench environment processRunner identityOf: aPid)
						ifNotNil: [ :anIdentity | anIdentity startTime ]);
			at: 'token' put: UUID new asString36;
			at: 'subject' put: aString;
			yourself
]
