"
I make a shared artefact, such as a download, once, also when several runners or images want it at the same time; the others wait.

One owner does the work under a lock file ({{gtClass:GtLLockFile}}) that names it ({{gtMethod:GtLMakeOnce>>#owner}}): the process identity of its image (pid, start time and VM session, {{gtClass:GtLProcessIdentity}}), a token of its own and the subject. The others wait until the lock goes, then check again whether the work is done ({{gtMethod:GtLMakeOnce>>#run:unless:step:timeout:}}). The wait is a wait of their step, so a cancel ends it, and it judges the lock again about once a second, so an owner that went away during the wait is taken over. Only the owner removes its lock, the one with its token ({{gtMethod:GtLMakeOnce>>#isMine:}}).

A lock is stale when its owner is gone ({{gtMethod:GtLMakeOnce>>#isStale:}}), so a dead owner never blocks the next one:
- an owner of this VM session is gone when its token is not in flight here (another runner of this image included); a token is in flight before its owner tries the lock, so no flight of this image takes over a lock just taken;
- an owner of another VM is gone when its process is not alive ({{gtMethod:GtLProcessIdentity>>#isAliveIn:}});
- a lock that names no process is never taken over: the wait ends with its timeout.
{{gtClass:GtLDownloadAction}} downloads through me, and the workbench installs an ACP adapter through me ({{gtMethod:GtLAcpAdapter>>#provisionIn:step:}}).
"
Class {
	#name : 'GtLMakeOnce',
	#superclass : 'Object',
	#instVars : [
		'lock',
		'host',
		'subject',
		'owner'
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
GtLMakeOnce class >> currentVmSessionId [
	^ Smalltalk session id asString
]

{ #category : 'testing' }
GtLMakeOnce class >> isRunning: aToken [
	"Whether a flight of this VM session with aToken is in progress: the lock of an owner of this image is live exactly then."

	^ self tokensMutex
		critical: [ runningTokens notNil and: [ runningTokens includes: aToken ] ]
]

{ #category : 'instance creation' }
GtLMakeOnce class >> lock: anOwnedLock host: aHost subject: aString [
	^ self new
		setLock: anOwnedLock
		host: aHost
		subject: aString
]

{ #category : 'running' }
GtLMakeOnce class >> running: aToken during: aBlock [
	self tokensMutex
		critical: [ (runningTokens ifNil: [ runningTokens := Set new ]) add: aToken ].
	^ aBlock
		ensure: [ self tokensMutex critical: [ runningTokens remove: aToken ifAbsent: [ nil ] ] ]
]

{ #category : 'private' }
GtLMakeOnce class >> tokensMutex [
	^ tokensMutex ifNil: [ tokensMutex := Mutex new ]
]

{ #category : 'testing' }
GtLMakeOnce >> isMine: theOwner [
	"Whether a lock names me: my token."

	^ (theOwner at: 'token' ifAbsent: [ nil ]) = (owner at: 'token')
]

{ #category : 'testing' }
GtLMakeOnce >> isStale: theOwner [
	"Whether the owner a lock names is gone: of this VM session, when its token is not in flight here; of another VM, when its process is not alive (GtLProcessIdentity>>#isAliveIn:); without a start time (the owner could not read it), only when no process has its pid. A lock that names no process is never taken over."

	| anIdentity |
	(theOwner at: 'vmSessionId' ifAbsent: [ nil ]) = self class currentVmSessionId
		ifTrue: [ ^ (self class isRunning: (theOwner at: 'token' ifAbsent: [ nil ])) not ].
	anIdentity := GtLProcessIdentity fromDictionary: theOwner.
	anIdentity pid isInteger ifFalse: [ ^ false ].
	anIdentity startTime
		ifNil: [ ^ (host processes identityOf: anIdentity pid) isNil ].
	^ (anIdentity isAliveIn: host processes) not
]

{ #category : 'accessing' }
GtLMakeOnce >> lock [
	^ lock
]

{ #category : 'accessing' }
GtLMakeOnce >> owner [
	^ owner
]

{ #category : 'running' }
GtLMakeOnce >> run: aBlock unless: aDoneBlock step: aContext timeout: aDuration [
	"Answers true when this flight did the work, false when aDoneBlock says it is done (by another owner, possibly after a wait). My token is in flight before I try the lock, so no other flight of this image judges my new lock stale. A poller tries again once the lock went away or its owner is stale."

	| aToken aDidTheWork |
	aToken := owner at: 'token'.
	[ aDoneBlock value ifTrue: [ ^ false ].
	aDidTheWork := self class
			running: aToken
			during: [ (lock acquireWith: owner ifStale: [ :theOwner | self isStale: theOwner ])
					and: [ aBlock ensure: [ lock deleteIf: [ :theOwner | self isMine: theOwner ] ].
						true ] ].
	aDidTheWork ifTrue: [ ^ true ].
	aContext message: 'another ' , subject , ' is running'.
	(lock
		waitUntilReleasedOrStale: [ :theOwner | self isStale: theOwner ]
		with: aContext
		timeout: aDuration)
		ifFalse: [ self
				error: 'the other ' , subject , ' did not finish; lock ' , lock file fullName ] ]
		repeat
]

{ #category : 'initialization' }
GtLMakeOnce >> setLock: anOwnedLock host: aHost subject: aString [
	lock := anOwnedLock.
	host := aHost.
	subject := aString.
	owner := aHost processes ownIdentity asDictionary
			at: 'token' put: UUID new asString36;
			at: 'subject' put: aString;
			yourself
]
