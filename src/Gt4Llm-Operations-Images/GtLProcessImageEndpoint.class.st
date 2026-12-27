"
I am an image endpoint whose image is a process of my host.

I hold the rules that every image process shares, so that a subclass says only where its image runs from and how it keeps the process:
- a start checks on fresh state that no live process claims the installation ({{gtMethod:GtLProcessImageEndpoint>>#liveImageClaims}}), spawns the image command owned by the step, notes its identity at once and takes the installation lock for it ({{gtMethod:GtLProcessImageEndpoint>>#spawnIn:}}); of two spawns on one installation, the one that does not get the lock fails, and a process that is gone right after its spawn fails the start and gives the lock back, when there is one
- a kill sends KILL only to a confirmed identity, a pid with its start time ({{gtMethod:GtLProcessImageEndpoint>>#kill:}}), and a quit sends TERM to the process tree
- the wait for the exit terminates the tree when the process outlives the stop timeout, releases the lock once the exit is confirmed, and forgets the process ({{gtMethod:GtLProcessImageEndpoint>>#waitForExit:}})

A subclass answers the host, the image command (imageCommandIn:), the installation lock if it keeps one ({{gtClass:GtLInstallationLock}}) and the owner folder the lock names (lockOwner), and notes and forgets the process (noteSpawned:, forgetImageProcess). The channel, the evaluation, the interrupt and the save of {{gtClass:GtLImageEndpoint}} are its own too.
"
Class {
	#name : 'GtLProcessImageEndpoint',
	#superclass : 'GtLImageEndpoint',
	#category : 'Gt4Llm-Operations-Images-Images',
	#package : 'Gt4Llm-Operations-Images',
	#tag : 'Images'
}

{ #category : 'starting' }
GtLProcessImageEndpoint >> checkNoLiveImage [
	"Rules 6 and 8: a spawn never runs on cached facts."

	self liveImageClaims
		ifNotEmpty: [ :theClaims | 
			self
				error: 'an image process of this installation is alive: '
						, theClaims first value printString , ' (from ' , theClaims first key
						, ')' ]
]

{ #category : 'starting' }
GtLProcessImageEndpoint >> checkNoLiveImage: aStep [
	self checkNoLiveImage.
	aStep message: 'no live image process'
]

{ #category : 'stopping' }
GtLProcessImageEndpoint >> forgetImageProcess [
	"Forgets the image process once its exit is confirmed (waitForExit:)."

	^ self subclassResponsibility
]

{ #category : 'accessing' }
GtLProcessImageEndpoint >> host [
	"The host my image process runs on."

	^ self subclassResponsibility
]

{ #category : 'starting' }
GtLProcessImageEndpoint >> imageCommandIn: aStep [
	"The command (GtLCommand) that runs my image."

	^ self subclassResponsibility
]

{ #category : 'accessing' }
GtLProcessImageEndpoint >> installationLock [
	"The lock of my installation (GtLInstallationLock) a start takes for its process, or nil when I keep none."

	^ nil
]

{ #category : 'testing' }
GtLProcessImageEndpoint >> isImageAlive [
	^ self identity notNil and: [ self identity isAliveIn: self processes ]
]

{ #category : 'stopping' }
GtLProcessImageEndpoint >> kill: aStep [
	"Only a confirmed identity (pid and start time) gets KILL."

	self isImageAlive
		ifFalse: [ self error: 'the image identity is not confirmed alive' ].
	self processes signal: 'KILL' treeOf: self identity.
	aStep message: 'sent KILL to ' , self identity printString
]

{ #category : 'starting' }
GtLProcessImageEndpoint >> liveImageClaims [
	"May I spawn on my installation: each live process that claims it, as a source -> identity; here the one my installation lock names. Asked only on fresh state, before a start."

	| theClaims |
	theClaims := OrderedCollection new.
	self installationLock
		ifNotNil: [ :aLock | 
			aLock identity
				ifNotNil: [ :anIdentity | 
					(anIdentity isAliveIn: self processes)
						ifTrue: [ theClaims add: 'the installation lock' -> anIdentity ] ] ].
	^ theClaims
]

{ #category : 'starting' }
GtLProcessImageEndpoint >> lockInstallationFor: anIdentity [
	"The installation lock is created exclusively once the VM exists: of two spawns on one installation, the one that does not get the lock fails, and its operation stops the VM it spawned."

	self installationLock ifNil: [ ^ self ].
	(self installationLock
		acquireFor: anIdentity
		owner: self lockOwner
		ifStale: [ :anOwner | anOwner isNil or: [ (anOwner isAliveIn: self processes) not ] ])
		ifFalse: [ self
				error: 'the installation lock names a live image: '
						, self installationLock identity printString ]
]

{ #category : 'accessing' }
GtLProcessImageEndpoint >> lockOwner [
	"The folder my installation lock names as its owner (GtLInstallationLock>>#namesOwner:)."

	^ self subclassResponsibility
]

{ #category : 'starting' }
GtLProcessImageEndpoint >> noteSpawned: anIdentity [
	"Records the identity of the image process just spawned: it is mine from then on (identity)."

	^ self subclassResponsibility
]

{ #category : 'accessing' }
GtLProcessImageEndpoint >> processes [
	"The processes service of my host (GtLProcessService)."

	^ self host processes
]

{ #category : 'stopping' }
GtLProcessImageEndpoint >> quit: aStep [
	"TERM to a confirmed identity; nothing to do when no process is known or it is no longer alive."

	self identity ifNil: [ ^ aStep message: 'no image process known' ].
	(self identity isAliveIn: self processes)
		ifFalse: [ ^ aStep
				message: self identity printString , ' is no longer alive: nothing to stop' ].
	self processes signal: 'TERM' treeOf: self identity.
	aStep message: 'sent TERM to ' , self identity printString
]

{ #category : 'starting' }
GtLProcessImageEndpoint >> spawnIn: aStep [
	"Spawns my image command, owned by aStep, notes its identity at once and takes my installation lock for it; answers the identity."

	| anIdentity |
	anIdentity := aStep
			own: (aStep spawn: (self imageCommandIn: aStep)) asProcessIdentity.
	self noteSpawned: anIdentity.
	self lockInstallationFor: anIdentity.
	^ anIdentity
]

{ #category : 'starting' }
GtLProcessImageEndpoint >> start: aStep [
	"A process that is gone right after its spawn (a VM that could not run) fails the start, and its lock, when I keep one, goes with it."

	| anIdentity |
	self checkNoLiveImage.
	anIdentity := self spawnIn: aStep.
	(anIdentity isAliveIn: self processes)
		ifFalse: [ self installationLock ifNotNil: [ :aLock | aLock releaseFor: anIdentity ].
			^ aStep
				failWith: 'the image process ' , anIdentity printString , ' ended right after its start: '
						, (aStep host
								nativePathOf: (self imageCommandIn: aStep) executable asFileReference)
						, ' did not run' ].
	aStep message: anIdentity printString
]

{ #category : 'stopping' }
GtLProcessImageEndpoint >> stopTimeoutIn: aStep [
	"How long the wait for the exit waits after TERM before it terminates the process tree."

	^ 30 seconds
]

{ #category : 'stopping' }
GtLProcessImageEndpoint >> terminateTimeoutIn: aStep [
	^ aStep environment terminateTimeout
]

{ #category : 'stopping' }
GtLProcessImageEndpoint >> waitForExit: aStep [
	"Waits until my process ended; still alive after my stop timeout, its tree is terminated. The installation lock goes once the exit is confirmed."

	| anIdentity |
	anIdentity := self identity.
	anIdentity
		ifNotNil: [ (aStep
				waitFor: 'the image process ' , anIdentity printString , ' to end'
				until: [ (anIdentity isAliveIn: self processes) not ]
				timeout: (self stopTimeoutIn: aStep))
				ifFalse: [ aStep
						decided: 'still alive after ' , (self stopTimeoutIn: aStep) printString , ': '
								, (self processes
										terminate: anIdentity
										waiter: (self waiterIn: aStep)
										timeout: (self terminateTimeoutIn: aStep)) printString ].
			(anIdentity isAliveIn: self processes)
				ifFalse: [ self installationLock ifNotNil: [ :aLock | aLock releaseFor: anIdentity ] ] ].
	self forgetImageProcess
]

{ #category : 'stopping' }
GtLProcessImageEndpoint >> waiterIn: aStep [
	^ aStep environment waiter
]
