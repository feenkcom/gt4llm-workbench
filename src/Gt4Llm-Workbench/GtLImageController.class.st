"
I own the image of one work session: the VM I spawned or adopted, its record in the descriptor, its confirmation through the status file and its control channel. I answer two questions apart, so that a destroying action never reaches another work session's VM: ""may I spawn on this installation?"" (any live claim on it, asked only in an operation's fresh precondition) and ""which VM is mine?"" (my record, my status file, a lock naming my folder), the only one that destroying actions use. I spawn with the identity recorded at once and workbench.lock created exclusively, wait for ready, quit, kill only a confirmed identity, and adopt a VM started outside.
"
Class {
	#name : 'GtLImageController',
	#superclass : 'Object',
	#instVars : [
		'workSession',
		'imageProcess',
		'controlChannel',
		'worldMarking',
		'worldMarkingProblem',
		'lastCrash'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'constants' }
GtLImageController class >> quitDelayMilliseconds [
	"The session image quits this long after it answered the quit request, so the answer reaches the manager before the VM ends."

	^ 300
]

{ #category : 'accessing' }
GtLImageController class >> saveAndQuitSource [
	^ '[ [ [ (Delay forMilliseconds: ' , self quitDelayMilliseconds printString , ') wait. Smalltalk snapshot: true andQuit: true ] on: Error do: [ :anError | anError messageText traceCr ] ] forkAt: Processor userBackgroundPriority. true ] value'
]

{ #category : 'instance creation' }
GtLImageController class >> workSession: aWorkSession [
	^ self new setWorkSession: aWorkSession
]

{ #category : 'lifecycle' }
GtLImageController >> adoptFrom: anImageStatus [
	"A VM of this installation that this work session did not spawn (an outside restart, or a start while no manager ran). The channel to the previous VM session is closed."

	controlChannel ifNotNil: [ controlChannel close ].
	controlChannel := nil.
	imageProcess := GtLImageProcess fromStatus: anImageStatus startedBy: #outside.
	workSession adoptBoundPorts: anImageStatus boundPorts
]

{ #category : 'starting' }
GtLImageController >> checkNoLiveImage [
	"Rules 6 and 8: a spawn never runs on cached facts."

	self installationLiveClaims
		ifNotEmpty: [ :theClaims | 
			self
				error: 'an image process of this installation is alive: '
						, theClaims first value printString , ' (from ' , theClaims first key
						, ')' ]
]

{ #category : 'channel' }
GtLImageController >> connectChannel: aStep [
	| aService aChannel |
	aService := self controlService
			ifNil: [ ^ aStep message: 'no control service in the spec' ].
	1
		to: 3
		do: [ :anAttempt | 
			aStep
				message: 'attempt ' , anAttempt printString , ' on port ' , aService port printString.
			aChannel := self openChannel.
			aChannel isVerified
				ifTrue: [ self replaceChannelWith: aChannel.
					^ aStep message: 'verified ' , aChannel identityText ].
			aChannel state = #wrongImage
				ifTrue: [ self
						error: 'the image on port ' , aService port printString , ' is not this work session: '
								, aChannel identityText ].
			aStep waitUntil: [ false ] timeout: self settings channelTimeout / 10 ].
	self
		error: 'no control channel on port ' , aService port printString , ': '
				, (aChannel lastError ifNil: [ aChannel state ])
]

{ #category : 'accessing' }
GtLImageController >> controlChannel [
	^ controlChannel
]

{ #category : 'channel' }
GtLImageController >> controlService [
	^ workSession services
		detect: [ :each | each name = workSession controlChannelKind serviceName ]
		ifNone: [ nil ]
]

{ #category : 'private' }
GtLImageController >> endedBeforeReadyText [
	"The crash report the image wrote during its start, if any, says why."

	| theReports |
	theReports := imageProcess
			ifNil: [ #() ]
			ifNotNil: [ GtLImageCrash reportsIn: workSession since: imageProcess startedAt ].
	^ 'the image process ended before it reported ready'
		, (theReports
				ifEmpty: [ ' (see logs/image.log)' ]
				ifNotEmpty: [ ': ' , theReports first value , ' (' , theReports first key , ')' ])
]

{ #category : 'channel' }
GtLImageController >> ensureChannel [
	"Called only by the monitor, for an image process that is alive. Answers the verified channel or nil; a failed attempt stays the current channel, so the facts see its time-out."

	| aChannel |
	(controlChannel notNil
		and: [ controlChannel isVerified
				and: [ controlChannel isSameVmSessionAs: self identity ] ])
		ifTrue: [ ^ controlChannel ].
	self controlService ifNil: [ ^ nil ].
	aChannel := self openChannel.
	self replaceChannelWith: aChannel.
	^ aChannel isVerified ifTrue: [ aChannel ] ifFalse: [ nil ]
]

{ #category : 'worlds' }
GtLImageController >> evaluateWorlds: aSelector in: aStep [
	| aTint aResult |
	(controlChannel notNil and: [ controlChannel isVerified ])
		ifFalse: [ ^ self error: 'no verified control channel to the image' ].
	aTint := workSession appearance tint.
	aResult := controlChannel
			evaluate: (self
					worldMarkingSource: aSelector
					title: workSession title
					tint: aTint).
	aResult isSuccess
		ifFalse: [ ^ self error: 'the image did not answer: ' , aResult printString ].
	worldMarking := workSession title -> aTint asHexString.
	worldMarkingProblem := nil.
	aStep message: aResult value asString
]

{ #category : 'status' }
GtLImageController >> failedStepIn: anImageStatus [
	^ anImageStatus steps
		detect: [ :each | (each at: 'state') = 'failed' and: [ each at: 'fatal' ifAbsent: [ true ] ] ]
		ifFound: [ :each | (each at: 'label') , ': ' , ((each at: 'message') ifNil: [ '' ]) ]
		ifNone: [ 'unknown step' ]
]

{ #category : 'stopping' }
GtLImageController >> findLiveImage: aStep [
	"A shutdown on fresh state: my VM is the one to stop, even when this work session lost track of it (a crash of the manager during a start, an outside restart). A VM of another work session on a shared installation is never mine."

	| theClaims anIdentity |
	theClaims := self myLiveClaims.
	theClaims
		ifEmpty: [ ^ aStep message: 'no image process of this work session is alive' ].
	anIdentity := theClaims first value.
	(self identity notNil and: [ self identity isSameAs: anIdentity ])
		ifFalse: [ imageProcess := GtLImageProcess
					starting: anIdentity
					startedBy: #outside
					at: workSession now ].
	aStep message: anIdentity printString , ' (from ' , theClaims first key , ')'
]

{ #category : 'lifecycle' }
GtLImageController >> forgetDeadProcess [
	"After an operation stopped the children it owned: a VM it spawned and stopped is no longer this work session's image process."

	(imageProcess notNil and: [ (self identity isAliveIn: self processRunner) not ])
		ifTrue: [ self imageEnded ]
]

{ #category : 'gt-extensions' }
GtLImageController >> gtImageFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Image';
		priority: 10;
		question: 'Which image process and control channel does this controller hold, and what would a quit without saving leave unsaved?';
		items: [ {'Process' -> self imageProcess.
				'Control channel' -> self controlChannel.
				'Unsaved changes'
					-> ([ self unsavedChangesText ]
							on: Error
							do: [ :anError | 'cannot be read now: ' , anError messageText asString ])} ];
		column: 'Item' text: [ :each | each key ] width: 140;
		column: 'Value' text: [ :each | each value ifNil: [ 'none' ] ifNotNil: [ :aValue | aValue asString ] ];
		send: [ :each | each value ]
]

{ #category : 'crash' }
GtLImageController >> hasQuitByItself [
	"The session package writes the state quitting at its own shut-down; an older one writes nothing, so its quit reads as a crash."

	^ self readImageStatus
		ifNil: [ false ]
		ifNotNil: [ :aStatus | aStatus isQuitting and: [ aStatus isOf: self identity ] ]
]

{ #category : 'accessing' }
GtLImageController >> identity [
	^ imageProcess ifNotNil: [ imageProcess identity ]
]

{ #category : 'command' }
GtLImageController >> imageCommand [
	| anInstallation aCommand |
	anInstallation := workSession installation.
	aCommand := GtLCommand
			executable: anInstallation vmExecutable fullName
			arguments: (workSession spec vmMode = #interactive
					ifTrue: [ #('--interactive') ]
					ifFalse: [ #() ])
					, {anInstallation imageFile fullName.
							'st'.
							(workSession fileNamed: 'startup.st') fullName}
					, (workSession spec managerHooks
							flatCollect: [ :each | each imageArgumentsFor: workSession ]) asArray.
	aCommand
		workingDirectory: workSession directory;
		logFile: workSession directory / 'logs' / 'image.log'.
	aCommand environment
		at: GtLWorkSessionDescriptor markerVariable
		put: (workSession fileNamed: GtLWorkSessionDescriptor fileName) fullName.
	^ aCommand
]

{ #category : 'lifecycle' }
GtLImageController >> imageEnded [
	controlChannel ifNotNil: [ controlChannel close ].
	controlChannel := nil.
	imageProcess := nil.
	lastCrash := nil.
	workSession imageEnded
]

{ #category : 'accessing' }
GtLImageController >> imageProcess [
	^ imageProcess
]

{ #category : 'accessing' }
GtLImageController >> imageProcess: anImageProcess [
	imageProcess := anImageProcess
]

{ #category : 'precondition' }
GtLImageController >> installationLiveClaims [
	"May I spawn on this installation: my live VM, or any live claim of the installation: a lock of any work session, a VM the OS shows running its .image. Asked only in an operation's fresh precondition."

	| theClaims |
	theClaims := self myLiveClaims.
	workSession installation
		ifNotNil: [ :anInstallation | 
			(anInstallation liveClaimsWith: self processRunner)
				do: [ :aClaim | 
					(theClaims anySatisfy: [ :each | each value isSameAs: aClaim value ])
						ifFalse: [ theClaims add: aClaim ] ] ].
	^ theClaims
]

{ #category : 'accessing' }
GtLImageController >> installationLock [
	^ workSession installation
		ifNotNil: [ :anInstallation | anInstallation installationLock ]
]

{ #category : 'lifecycle' }
GtLImageController >> is: aReportedIdentity theProcessOf: anIdentity [
	aReportedIdentity ifNil: [ ^ false ].
	aReportedIdentity startTime ifNil: [ ^ aReportedIdentity pid = anIdentity pid ].
	^ aReportedIdentity isSameAs: anIdentity
]

{ #category : 'lifecycle' }
GtLImageController >> kill: aStep [
	"Only a confirmed identity (pid and start time) gets KILL."

	(self identity notNil and: [ self identity isAliveIn: self processRunner ])
		ifFalse: [ self error: 'the image identity is not confirmed alive' ].
	self processRunner signal: 'KILL' treeOf: self identity.
	aStep message: 'sent KILL to ' , self identity printString
]

{ #category : 'accessing' }
GtLImageController >> lastCrash [
	"How my last image process ended while no operation stopped it, until the next start or stop."

	^ lastCrash
]

{ #category : 'lifecycle' }
GtLImageController >> lockInstallationFor: anIdentity [
	"workbench.lock is the manager's file, created exclusively once the VM exists: of two spawns on one installation, the one that does not get the lock fails, and its operation stops the VM it spawned."

	self installationLock ifNil: [ ^ self ].
	(self installationLock
		acquireFor: anIdentity
		sessionDirectory: workSession directory
		ifStale: [ :anOwner | anOwner isNil or: [ (anOwner isAliveIn: self processRunner) not ] ])
		ifFalse: [ self
				error: 'the installation lock names a live image: '
						, self installationLock identity printString ]
]

{ #category : 'worlds' }
GtLImageController >> markWorldsAs: aTitle tint: aColor [
	"Through the control channel; the image keeps the marking for the worlds it opens later."

	^ controlChannel
		evaluate: (self
				worldMarkingSource: #markAll
				title: aTitle
				tint: aColor)
]

{ #category : 'testing' }
GtLImageController >> mayAskTheImage [
	"A verified channel stays verified while the image stops answering: then its pulse says so, and a request would only wait for its timeout."

	^ controlChannel notNil
		and: [ controlChannel isVerified
				and: [ workSession facts isNil or: [ workSession facts isNotResponding not ] ] ]
]

{ #category : 'precondition' }
GtLImageController >> myClaims [
	"Which VM is mine: the one I recorded, the one my status file names (it is in my folder, unless the folder is a copy whose status file is another folder's), or the one the installation's lock names for my folder."

	| theClaims |
	theClaims := OrderedCollection new.
	self identity
		ifNotNil: [ :anIdentity | theClaims add: 'this work session' -> anIdentity ].
	workSession descriptorNamesAnotherFolder
		ifFalse: [ self readImageStatus
				ifNotNil: [ :aStatus | 
					aStatus identity
						ifNotNil: [ :anIdentity | theClaims add: 'the status file' -> anIdentity ] ] ].
	self installationLock
		ifNotNil: [ :aLock | 
			((aLock namesSessionDirectory: workSession directory)
				and: [ aLock identity notNil ])
				ifTrue: [ theClaims add: 'the installation lock' -> aLock identity ] ].
	^ theClaims
]

{ #category : 'precondition' }
GtLImageController >> myLiveClaims [
	"The only query destroying actions use: shutdown, stop, kill, the delete guards, stop all."

	^ self myClaims select: [ :each | each value isAliveIn: self processRunner ]
]

{ #category : 'accessing' }
GtLImageController >> noteCrashAt: aTime [
	"Once per image process: the monitor asks each probe. An image whose status says it was quitting quit by itself; any other end is a crash. The channel of an ended image reaches nothing: it is closed, so that its socket is not kept until the next start."

	(lastCrash notNil and: [ lastCrash isOf: self identity ]) ifTrue: [ ^ nil ].
	lastCrash := self hasQuitByItself
			ifTrue: [ GtLImageQuit of: self identity at: aTime ]
			ifFalse: [ GtLImageCrash
					of: self identity
					startedAt: imageProcess startedAt
					in: workSession
					at: aTime ].
	self replaceChannelWith: nil.
	^ lastCrash
]

{ #category : 'channel' }
GtLImageController >> openChannel [
	"A new channel to the control service, verified against this work session when it connected; a failed one is closed."

	| aChannel |
	aChannel := workSession environment channelConnector
			connectTo: self controlService port
			kind: workSession controlChannelKind
			timeout: self settings channelTimeout.
	(aChannel isConnected and: [ aChannel verifyIdentityFor: workSession ])
		ifFalse: [ aChannel close ].
	^ aChannel
]

{ #category : 'printing' }
GtLImageController >> printOn: aStream [
	aStream
		nextPutAll: 'Image controller: ';
		print: imageProcess
]

{ #category : 'accessing' }
GtLImageController >> processRunner [
	^ workSession environment processRunner
]

{ #category : 'lifecycle' }
GtLImageController >> quit: aStep [
	self mayAskTheImage
		ifTrue: [ | aResult |
			aResult := controlChannel
					evaluate: '[ [ (Delay forMilliseconds: ' , self class quitDelayMilliseconds printString
							, ') wait. Smalltalk snapshot: false andQuit: true ] forkAt: Processor userBackgroundPriority. true ] value'.
			aResult isSuccess
				ifTrue: [ ^ aStep message: 'quit through the control channel' ] ].
	self identity ifNil: [ ^ aStep message: 'no image process known' ].
	(self identity isAliveIn: self processRunner)
		ifFalse: [ ^ aStep
				message: self identity printString , ' is no longer alive: nothing to stop' ].
	self processRunner signal: 'TERM' treeOf: self identity.
	aStep message: 'sent TERM to ' , self identity printString
]

{ #category : 'status' }
GtLImageController >> readImageStatus [
	workSession directory ifNil: [ ^ nil ].
	^ [ GtLImageStatus readFromDirectory: workSession directory ]
		on: Error
		do: [ :anError | nil ]
]

{ #category : 'persistence' }
GtLImageController >> record [
	"The one image record of the work session: what the descriptor persists."

	^ imageProcess ifNotNil: [ imageProcess asDictionary ]
]

{ #category : 'worlds' }
GtLImageController >> remarkWorldsIfChanged [
	"After a probe: a new title or colour of the work session (a rename by the user or the agent) reaches the image's worlds, once per change. A failure is kept as a row problem."

	| aTint aMarking aResult |
	(controlChannel notNil and: [ controlChannel isVerified ]) ifFalse: [ ^ nil ].
	aTint := workSession appearance tint.
	aMarking := workSession title -> aTint asHexString.
	worldMarking = aMarking ifTrue: [ ^ nil ].
	worldMarking := aMarking.
	aResult := self markWorldsAs: aMarking key tint: aTint.
	worldMarkingProblem := aResult isSuccess
			ifTrue: [ nil ]
			ifFalse: [ 'worlds not marked: ' , aResult errorText ].
	^ aResult
]

{ #category : 'channel' }
GtLImageController >> replaceChannelWith: aChannel [
	"A new channel may reach a new VM: its worlds are marked again, and the problem of the last marking is forgotten."

	controlChannel == aChannel ifTrue: [ ^ self ].
	controlChannel ifNotNil: [ controlChannel close ].
	controlChannel := aChannel.
	worldMarking := nil.
	worldMarkingProblem := nil
]

{ #category : 'private' }
GtLImageController >> reportedStatusOf: anIdentity in: aStep [
	"The image status file when it names this process and reports ready or failed, else nil."

	| aStatus |
	aStatus := self readImageStatus.
	(aStatus notNil and: [ self is: aStatus identity theProcessOf: anIdentity ])
		ifFalse: [ ^ nil ].
	aStep mirrorImageSteps: aStatus steps.
	^ (aStatus isReady or: [ aStatus isFailed ])
		ifTrue: [ aStatus ]
		ifFalse: [ nil ]
]

{ #category : 'lifecycle' }
GtLImageController >> restoreFrom: aDictionary [
	"The VM recorded by the manager that wrote the descriptor; the monitor confirms it from the status file."

	imageProcess := GtLImageProcess fromDictionary: aDictionary
]

{ #category : 'operations' }
GtLImageController >> saveAndQuit: aStep [
	"An image that saves is never killed: a killed save leaves a broken image file. The plan promised a save, so a lost channel fails the step instead of quitting without saving. A channel whose save request timed out is dropped: the next plan does not promise a save until the monitor verifies a channel again."

	| anIdentity aResult |
	(controlChannel notNil and: [ controlChannel isVerified ])
		ifFalse: [ ^ self
				error: 'the image cannot save itself now: its control channel is not verified; Stop again to quit without saving, or Kill' ].
	anIdentity := self identity.
	aResult := controlChannel evaluate: self class saveAndQuitSource.
	aResult isTimedOut
		ifTrue: [ self replaceChannelWith: nil.
			^ self
				error: 'the image did not answer the save request in '
						, self settings channelTimeout printString
						, '; Stop again to quit without saving, or Kill' ].
	aResult isSuccess
		ifFalse: [ ^ self error: 'the image did not start its save: ' , aResult printString ].
	(anIdentity isNil or: [ self waitForTheSaveOf: anIdentity in: aStep ])
		ifFalse: [ ^ self
				error: 'the image still runs ' , self settings saveTimeout printString
						, ' after it began to save; it is not killed while it may write its image file' ].
	aStep decided: 'the image saved itself and quit'
]

{ #category : 'initialization' }
GtLImageController >> setWorkSession: aWorkSession [
	workSession := aWorkSession
]

{ #category : 'accessing' }
GtLImageController >> settings [
	^ workSession workbench settings
]

{ #category : 'lifecycle' }
GtLImageController >> spawn: aStep [
	"The check and the spawn are one critical section: per work session (shared with the monitor) and per workbench (two work sessions may register one installation). The identity is recorded at once, in the descriptor and in the installation lock: the work session is Starting, never Stopped, while its VM lives."

	workSession
		critical: [ workSession workbench
				spawnCritical: [ | anIdentity |
					self checkNoLiveImage.
					anIdentity := aStep addChild: (aStep spawn: self imageCommand).
					imageProcess := GtLImageProcess
							starting: anIdentity
							startedBy: #manager
							at: workSession now.
					self lockInstallationFor: anIdentity.
					workSession writeDescriptor.
					aStep message: anIdentity printString ] ]
]

{ #category : 'accessing' }
GtLImageController >> unsavedChangesText [
	"The session's Epicea stores count the session's own changes since the image's latest start: a kill loses them, a quit without saving keeps them in a file its next start replays."

	^ [ | aCount |
	aCount := (GtLWorkSessionEpiceaStores of: workSession) entriesSinceLastStart
			size.
	aCount printString , ' own change'
		, (aCount = 1 ifTrue: [ '' ] ifFalse: [ 's' ]) , ' since its latest start' ]
		on: Error
		do: [ :anError | 
			'its own changes since its latest start (not counted: '
				, anError messageText asString , ')' ]
]

{ #category : 'lifecycle' }
GtLImageController >> waitForExit: aStep [
	"The installation lock goes once the exit is confirmed."

	| anIdentity |
	anIdentity := self identity.
	anIdentity
		ifNotNil: [ (aStep
				waitFor: 'the image process ' , anIdentity printString , ' to end'
				until: [ (anIdentity isAliveIn: self processRunner) not ]
				timeout: self settings stopTimeout)
				ifFalse: [ aStep
						decided: 'still alive after ' , self settings stopTimeout printString , ': '
								, (self processRunner
										terminate: anIdentity
										waiter: workSession environment waiter
										timeout: self settings terminateTimeout) printString ].
			(anIdentity isAliveIn: self processRunner)
				ifFalse: [ self installationLock ifNotNil: [ :aLock | aLock releaseFor: anIdentity ] ] ].
	self imageEnded
]

{ #category : 'lifecycle' }
GtLImageController >> waitForReady: aStep [
	"A status file counts only when it names this process: by pid and start time, so a pid the OS gave again to a new process does not make an earlier status ready. The bootstrap writes a failure before the workbench code is loaded without the start time; it is matched by the pid. The wait ends at once when the image process ends."

	| anIdentity aStatus |
	anIdentity := self identity
			ifNil: [ self error: 'no image process was spawned' ].
	aStep
		waitFor: 'the image status to report ready or failed'
		until: [ aStatus := self reportedStatusOf: anIdentity in: aStep.
			aStatus notNil or: [ (anIdentity isAliveIn: self processRunner) not ] ]
		timeout: self settings imageStartTimeout.
	aStatus ifNil: [ aStatus := self reportedStatusOf: anIdentity in: aStep ].
	aStatus
		ifNil: [ self
				error: ((anIdentity isAliveIn: self processRunner)
						ifTrue: [ 'the image did not report ready within '
								, self settings imageStartTimeout printString ]
						ifFalse: [ self endedBeforeReadyText ]) ].
	imageProcess beReportedBy: aStatus.
	aStep record
		changedFile: workSession directory / 'logs' / 'startup.jsonl'
		by: #imageTrace.
	aStatus isFailed
		ifTrue: [ self error: 'startup failed: ' , (self failedStepIn: aStatus) ].
	workSession adoptBoundPorts: aStatus boundPorts.
	workSession writeDescriptor.
	aStep
		message: 'ready on '
				, (', '
						join: (aStatus boundPorts associations
								collect: [ :each | each key asString , ' ' , each value printString ]))
]

{ #category : 'stopping' }
GtLImageController >> waitForTheSaveOf: anIdentity in: aStep [
	"A cancel ends the wait, never the save: the image goes on and quits when its save ends."

	^ [ aStep
		waitFor: 'the image to save itself and quit'
		until: [ (anIdentity isAliveIn: self processRunner) not ]
		timeout: self settings saveTimeout ]
		on: GtLOperationCancelled
		do: [ :aCancel | 
			GtLOperationCancelled
				signal: 'cancelled while the image saves: it is not killed, and it quits when its save ends' ]
]

{ #category : 'accessing' }
GtLImageController >> workSession [
	^ workSession
]

{ #category : 'worlds' }
GtLImageController >> worldMarkingProblem [
	^ worldMarkingProblem
]

{ #category : 'worlds' }
GtLImageController >> worldMarkingSource: aSelector title: aTitle tint: aColor [
	"A session image whose package is older than the manager has no GtLWorldMarking: the source looks it up, so that such an image answers why instead of a compile error."

	^ '| aMarking |
aMarking := (Smalltalk at: #GtLWorldMarking ifAbsent: [ self error: ''no GtLWorldMarking: the session package is older than the manager'' ]) current.
aMarking title: ' , aTitle printString , ' tint: (Color fromHexString: '
		, aColor asHexString printString
		, ').
aMarking ' , aSelector
]
