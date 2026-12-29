"
I am the live object that starts, talks to and stops one image that runs as a process of my host, for the image actions of a plan.

The image actions ({{gtClass:GtLImageAction}}) are data in a plan; each finds me through its step's target ({{gtMethod:GtLImageOperationTarget>>#imageController}}). I keep the rules that every image process shares:
- a start checks on fresh state that no live process claims the installation ({{gtMethod:GtLImageController>>#liveImageClaims}}), spawns the image command owned by the step and takes the installation lock for it ({{gtMethod:GtLImageController>>#spawnIn:}}). Of two spawns on one installation, the one that does not get the lock fails, and a process that is gone right after its spawn fails the start and gives the lock back ({{gtMethod:GtLImageController>>#start:}});
- KILL goes only to a confirmed identity, a pid with its start time ({{gtMethod:GtLImageController>>#kill:}}), and a quit sends TERM to the process tree ({{gtMethod:GtLImageController>>#quit:}});
- the wait for the exit terminates the tree when the process outlives the stop timeout, releases the lock once the exit is confirmed, and forgets the process ({{gtMethod:GtLImageController>>#waitForExit:}}); an image that saves never reaches the terminate, since a save and quit ({{gtMethod:GtLImageController>>#saveAndQuit:}}) ends only once the process ended, or fails its step.

A subclass says where its image runs from and how it keeps the process (host, imageCommandIn:, identity, installationKey, installationLock, lockOwner, noteSpawned:, forgetImageProcess). It implements the other methods (the channel, evaluation, interrupt, save, finding the image and the readiness wait) only for the actions its plans use. The workbench's subclass is {{gtClass:GtLWorkSessionImageController}}; the examples' is {{gtClass:GtLExampleLauncherImageController}}.
"
Class {
	#name : 'GtLImageController',
	#superclass : 'Object',
	#category : 'Gt4Llm-Operations-Images-Images',
	#package : 'Gt4Llm-Operations-Images',
	#tag : 'Images'
}

{ #category : 'testing' }
GtLImageController >> canEvaluate [
	"Whether my image answers through a verified control channel now."

	^ self subclassResponsibility
]

{ #category : 'starting' }
GtLImageController >> checkNoLiveImage [
	"Rules 6 and 8: a spawn never runs on cached facts."

	self liveImageClaims
		ifNotEmpty: [ :theClaims | 
			self
				error: 'an image process of this installation is alive: '
						, theClaims first value printString , ' (from ' , theClaims first key
						, ')' ]
]

{ #category : 'starting' }
GtLImageController >> checkNoLiveImage: aContext [
	self checkNoLiveImage.
	aContext message: 'no live image process'
]

{ #category : 'checking' }
GtLImageController >> checkRestarted: aContext [
	"Fails unless I adopted the image that restarted itself and its control channel is verified; changes nothing."

	^ self subclassResponsibility
]

{ #category : 'channel' }
GtLImageController >> connectChannel: aContext [
	^ self subclassResponsibility
]

{ #category : 'channel' }
GtLImageController >> evaluate: aSourceString in: aContext [
	"The plain value my image answers for aSourceString (nil, a boolean, a number, a string, an array or a dictionary with string keys); fails with the image's error, and when the value is not plain, naming its class."

	^ self subclassResponsibility
]

{ #category : 'stopping' }
GtLImageController >> findLiveImage: aContext [
	^ self subclassResponsibility
]

{ #category : 'stopping' }
GtLImageController >> forgetImageProcess [
	"Forgets the image process once its exit is confirmed (waitForExit:)."

	^ self subclassResponsibility
]

{ #category : 'accessing' }
GtLImageController >> host [
	"The host my image process runs on."

	^ self subclassResponsibility
]

{ #category : 'accessing' }
GtLImageController >> identity [
	"The process identity (GtLProcessIdentity: pid and start time) of the image I hold, or nil."

	^ self subclassResponsibility
]

{ #category : 'starting' }
GtLImageController >> imageCommandIn: aContext [
	"The command (GtLCommand) that runs my image."

	^ self subclassResponsibility
]

{ #category : 'accessing' }
GtLImageController >> installationKey [
	"The resource key an image start claims (GtLOperationRunner>>#critical:during:): the canonical key of the installation my image runs from."

	^ self subclassResponsibility
]

{ #category : 'accessing' }
GtLImageController >> installationLock [
	"The lock of my installation (GtLInstallationLock) a start takes for its process, or nil when I keep none."

	^ nil
]

{ #category : 'testing' }
GtLImageController >> isImageAlive [
	^ self identity notNil and: [ self identity isAliveIn: self processes ]
]

{ #category : 'stopping' }
GtLImageController >> kill: aContext [
	"Only a confirmed identity (pid and start time) gets KILL."

	self isImageAlive
		ifFalse: [ self error: 'the image identity is not confirmed alive' ].
	self processes signal: 'KILL' treeOf: self identity.
	aContext message: 'sent KILL to ' , self identity printString
]

{ #category : 'starting' }
GtLImageController >> liveImageClaims [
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
GtLImageController >> lockInstallationFor: anIdentity [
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
GtLImageController >> lockOwner [
	"The folder my installation lock names as its owner (GtLInstallationLock>>#namesOwner:)."

	^ self subclassResponsibility
]

{ #category : 'starting' }
GtLImageController >> noteSpawned: anIdentity [
	"Records the identity of the image process just spawned: it is mine from then on (identity)."

	^ self subclassResponsibility
]

{ #category : 'stopping' }
GtLImageController >> pollerIn: aContext [
	^ aContext environment poller
]

{ #category : 'accessing' }
GtLImageController >> processes [
	"The processes service of my host (GtLProcessService)."

	^ self host processes
]

{ #category : 'stopping' }
GtLImageController >> quit: aContext [
	"TERM to a confirmed identity; nothing to do when no process is known or it is no longer alive."

	self identity ifNil: [ ^ aContext message: 'no image process known' ].
	(self identity isAliveIn: self processes)
		ifFalse: [ ^ aContext
				message: self identity printString , ' is no longer alive: nothing to stop' ].
	self processes signal: 'TERM' treeOf: self identity.
	aContext message: 'sent TERM to ' , self identity printString
]

{ #category : 'interrupting' }
GtLImageController >> requestInterrupt: aContext [
	"Asks my image's watchdog to suspend the process that keeps the image from answering, by a way a busy process cannot block."

	^ self subclassResponsibility
]

{ #category : 'stopping' }
GtLImageController >> saveAndQuit: aContext [
	^ self subclassResponsibility
]

{ #category : 'starting' }
GtLImageController >> spawnIn: aContext [
	"Spawns my image command, owned by aContext, notes its identity at once and takes my installation lock for it; answers the identity."

	| anIdentity |
	anIdentity := aContext
			own: (aContext spawn: (self imageCommandIn: aContext)) asProcessIdentity.
	self noteSpawned: anIdentity.
	self lockInstallationFor: anIdentity.
	^ anIdentity
]

{ #category : 'starting' }
GtLImageController >> start: aContext [
	"A process that is gone right after its spawn (a VM that could not run) fails the start, and its lock, when I keep one, goes with it."

	| anIdentity |
	self checkNoLiveImage.
	anIdentity := self spawnIn: aContext.
	(anIdentity isAliveIn: self processes)
		ifFalse: [ self installationLock ifNotNil: [ :aLock | aLock releaseFor: anIdentity ].
			^ aContext
				failWith: 'the image process ' , anIdentity printString , ' ended right after its start: '
						, (aContext host
								nativePathOf: (self imageCommandIn: aContext) executable asFileReference)
						, ' did not run' ].
	aContext message: anIdentity printString
]

{ #category : 'stopping' }
GtLImageController >> stopTimeoutIn: aContext [
	"How long the wait for the exit waits after TERM before it terminates the process tree."

	^ 30 seconds
]

{ #category : 'stopping' }
GtLImageController >> terminateTimeoutIn: aContext [
	^ aContext environment terminateTimeout
]

{ #category : 'stopping' }
GtLImageController >> waitForExit: aContext [
	"Waits until my process ended; still alive after my stop timeout, its tree is terminated. The installation lock goes once the exit is confirmed. A saving image never reaches the terminate: a save and quit (saveAndQuit:) ends only once the process ended, or fails its step, so the wait after it finds the process gone."

	| anIdentity |
	anIdentity := self identity.
	anIdentity
		ifNotNil: [ (aContext
				waitFor: 'the image process ' , anIdentity printString , ' to end'
				until: [ (anIdentity isAliveIn: self processes) not ]
				timeout: (self stopTimeoutIn: aContext))
				ifFalse: [ aContext
						decided: 'still alive after ' , (self stopTimeoutIn: aContext) printString , ': '
								, (self processes
										terminate: anIdentity
										poller: (self pollerIn: aContext)
										timeout: (self terminateTimeoutIn: aContext)) printString ].
			(anIdentity isAliveIn: self processes)
				ifFalse: [ self installationLock ifNotNil: [ :aLock | aLock releaseFor: anIdentity ] ] ].
	self forgetImageProcess
]

{ #category : 'interrupting' }
GtLImageController >> waitForInterruptReport: aContext [
	"Waits until my image's watchdog reports the process it suspended, of my image's VM session; fails when it does not answer in time. The report's summary is aContext's message."

	^ self subclassResponsibility
]

{ #category : 'starting' }
GtLImageController >> waitUntilReady: aContext causedBy: anOperationId [
	"Waits for the status my image writes for the Start anOperationId (its cause), and fails at once when that status failed. Puts the output boundPorts of aContext."

	^ self subclassResponsibility
]
