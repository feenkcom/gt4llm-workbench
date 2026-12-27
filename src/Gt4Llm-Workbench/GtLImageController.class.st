"
I control the agent image of one work session for its operations: I start, ask, save, quit and kill it.

I am the image endpoint of the work session's target ({{gtMethod:GtLImageTarget>>#imageEndpoint}}): the image actions of its plans ({{gtClass:GtLImageAction}}) start, wait for, ask, save, quit and kill the image through me. My superclass {{gtClass:GtLProcessImageEndpoint}} does what any image that is a process of the host needs (spawn, installation lock, kill of a confirmed identity, wait for the exit); I add what a work session needs: the image record in `session.json`, the image's status file, the control channel ({{gtClass:GtLControlChannel}}), the adoption of a VM started outside the workbench, and the crash or quit the monitor notices ({{gtMethod:GtLImageController>>#noteCrashAt:after:}}).

Rules that keep one work session from harming another:
- Two questions are answered apart. ""May an image start on this installation?"" ({{gtMethod:GtLImageController>>#liveImageClaims}}) counts any live claim on it and is asked only in an operation's check on fresh state (read when the step runs, not the monitor's facts; see {{gtClass:GtLWorkSession}}). ""Which VM is mine?"" ({{gtMethod:GtLImageController>>#myLiveClaims}}) counts only my record, my status file and an installation lock that names my folder; stop, kill, delete and Stop all use only this one, so they never reach another work session's VM.
- A start names its operation in `session.json` before it spawns ({{gtMethod:GtLImageController>>#start:}}); its wait takes only a status that names that operation as its cause and this process ({{gtMethod:GtLImageController>>#waitUntilReady:causedBy:}}), never a status of an earlier start.
- An image that saves is never killed ({{gtMethod:GtLImageController>>#saveAndQuit:}}); a quit goes through the control channel first, then TERM.
- {{gtMethod:GtLImageController>>#evaluate:in:}} answers only plain values (nil, booleans, integers, finite floats, strings, and arrays and dictionaries of them), so no remote object is kept; the image playground ({{gtClass:GtLImagePlayground}}) is the way to inspect remote objects.
"
Class {
	#name : 'GtLImageController',
	#superclass : 'GtLProcessImageEndpoint',
	#instVars : [
		'workSession',
		'imageProcess',
		'controlChannel',
		'worldMarking',
		'worldMarkingProblem',
		'lastCrash',
		'startOperation'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'constants' }
GtLImageController class >> collectGarbageBeforeSaveSource [
	"The statement with which every source that has an agent image save itself begins its save (saveAndQuitSource): the image collects its garbage before it saves, so the finalizers of what is already garbage run in this session, whose handles they hold. Otherwise the snapshot's own collection finds that garbage after the finalization process stopped, and the next start runs those finalizers with stale handles: the Bloc surface of a world closed at startup is destroyed in a VM that has no surface yet, and the VM crashes before the image reports ready."

	^ 'Smalltalk garbageCollect. '
]

{ #category : 'channel' }
GtLImageController class >> plainValueSourceOf: aSourceString [
	"What the image evaluates for image.evaluate: aSourceString in a block, whose value the image writes as a JSON string, {""value"": it} when it is plain (nil, a boolean, an integer, a finite float, a string, an Array or a Dictionary with string keys, of plain values, at most 64 levels deep), else {""notPlain"": the class name of its first part that is not}. A cyclic value is too deep; a value the JSON writer refuses is not plain either. A string comes back by value over any channel, so the image keeps no remote object for it."

	^ '[ | aValue aNotPlain aFound |
aValue := [ ' , aSourceString
		, '
] value.
aNotPlain := nil.
aNotPlain := [ :each :aDepth |
	(each isNil or: [ each == true or: [ each == false or: [ each isString or: [ each isInteger or: [ each isFloat and: [ each isFinite ] ] ] ] ] ])
		ifTrue: [ nil ]
		ifFalse: [ aDepth > 64
			ifTrue: [ each ]
			ifFalse: [ each class == Array
				ifTrue: [ each inject: nil into: [ :aPart :anItem | aPart ifNil: [ aNotPlain value: anItem value: aDepth + 1 ] ] ]
				ifFalse: [ (each class == Dictionary and: [ each keys allSatisfy: [ :aKey | aKey isString ] ])
					ifTrue: [ each values inject: nil into: [ :aPart :anItem | aPart ifNil: [ aNotPlain value: anItem value: aDepth + 1 ] ] ]
					ifFalse: [ each ] ] ] ] ].
aFound := aNotPlain value: aValue value: 1.
[ STONJSON toString: (aFound
	ifNil: [ Dictionary new at: ''value'' put: aValue; yourself ]
	ifNotNil: [ Dictionary new at: ''notPlain'' put: aFound class name asString; yourself ]) ]
	on: Error
	do: [ :anError | anError return: (STONJSON toString: (Dictionary new at: ''notPlain'' put: aValue class name asString; yourself)) ] ] value'
]

{ #category : 'constants' }
GtLImageController class >> quitDelayMilliseconds [
	"The agent image quits this long after it answered the quit request, so the answer reaches the workbench image before the VM ends."

	^ 300
]

{ #category : 'accessing' }
GtLImageController class >> saveAndQuitSource [
	"The image saves and quits in a fork after a short delay, so its answer reaches the workbench image first; it collects its garbage before it saves (collectGarbageBeforeSaveSource)."

	^ '[ [ [ ' , self collectGarbageBeforeSaveSource , '(Delay forMilliseconds: '
		, self quitDelayMilliseconds printString
		, ') wait. Smalltalk snapshot: true andQuit: true ] on: Error do: [ :anError | anError messageText traceCr ] ] forkAt: Processor userBackgroundPriority. true ] value'
]

{ #category : 'evaluating' }
GtLImageController class >> sourceRefusalOf: aSourceString [
	"Why image.evaluate does not send aSourceString, or nil: it must parse as statements, and a return (^) would leave the wrapper's block without an answer."

	| aNode |
	aNode := [ RBParser parseExpression: aSourceString ]
			on: Error
			do: [ :anError | ^ 'the source does not parse: ' , anError messageText asString ].
	(aNode allChildren anySatisfy: [ :each | each isReturn ])
		ifTrue: [ ^ 'the source returns (^) from its block: image.evaluate answers the value of its last statement' ].
	^ nil
]

{ #category : 'instance creation' }
GtLImageController class >> workSession: aWorkSession [
	^ self new setWorkSession: aWorkSession
]

{ #category : 'lifecycle' }
GtLImageController >> adoptFrom: anImageStatus [
	"A VM of this installation that this work session did not spawn (an outside restart, or a start while no workbench image ran). The channel to the previous VM session is closed."

	controlChannel ifNotNil: [ controlChannel close ].
	controlChannel := nil.
	imageProcess := GtLImageProcess fromStatus: anImageStatus startedBy: #outside.
	workSession adoptBoundPorts: anImageStatus boundPorts
]

{ #category : 'testing' }
GtLImageController >> canEvaluate [
	^ self mayAskTheImage
]

{ #category : 'checking' }
GtLImageController >> checkRestarted: aStep [
	(controlChannel notNil and: [ controlChannel isVerified ])
		ifFalse: [ ^ self error: 'no verified control channel to the restarted image' ].
	aStep message: 'adopted ' , self identity printString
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

{ #category : 'startup progress' }
GtLImageController >> currentStartupStepIn: anImageStatus [
	^ anImageStatus steps
		detect: [ :each | (each at: 'state' ifAbsent: [ nil ]) ~= 'done' ]
		ifNone: [ anImageStatus steps last ]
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

{ #category : 'channel' }
GtLImageController >> evaluate: aSourceString in: aStep [
	"The plain value my image answers for aSourceString: the image writes it as JSON (plainValueSourceOf:) and I read it back, so it is a value over any channel and the image keeps no remote object for it. A value that is not plain fails, naming its class. A source that does not parse, or that returns from its block (^), fails at once, before the image is asked."

	| aResult anAnswer |
	self mayAskTheImage
		ifFalse: [ ^ self error: 'no verified control channel to the image' ].
	(self class sourceRefusalOf: aSourceString)
		ifNotNil: [ :aReason | ^ self error: aReason ].
	aResult := controlChannel
			evaluate: (self class plainValueSourceOf: aSourceString).
	aResult isSuccess
		ifFalse: [ ^ self error: 'the image did not answer: ' , aResult errorText ].
	anAnswer := aResult value isString
			ifTrue: [ [ STONJSON fromString: aResult value ]
					on: Error
					do: [ :anError | anError return: nil ] ]
			ifFalse: [ nil ].
	(anAnswer isDictionary
		and: [ (anAnswer includesKey: 'value') or: [ anAnswer includesKey: 'notPlain' ] ])
		ifFalse: [ ^ self
				error: 'the image answered no plain value: ' , aResult value printString ].
	(anAnswer includesKey: 'notPlain')
		ifTrue: [ ^ self
				error: 'the image answered an instance of ' , (anAnswer at: 'notPlain') asString
						, ', which is not a plain value (nil, a boolean, an integer, a finite float, a string, an Array or a Dictionary with string keys, at most 64 levels deep)' ].
	^ anAnswer at: 'value'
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
	"A shutdown on fresh state: my VM is the one to stop, even when this work session lost track of it (a crash of the workbench image during a start, an outside restart). A VM of another work session on a shared installation is never mine. A VM other than the one I held gets a channel of its own, verified for it: the one I held reached the VM that ended."

	| theClaims anIdentity |
	theClaims := self myLiveClaims.
	theClaims
		ifEmpty: [ ^ aStep message: 'no image process of this work session is alive' ].
	anIdentity := theClaims first value.
	(self identity notNil and: [ self identity isSameProcessAs: anIdentity ])
		ifFalse: [ imageProcess := GtLImageProcess
					starting: anIdentity
					startedBy: #outside
					at: workSession now.
			self replaceChannelWith: (self controlService ifNotNil: [ self openChannel ]) ].
	aStep message: anIdentity printString , ' (from ' , theClaims first key , ')'
]

{ #category : 'lifecycle' }
GtLImageController >> forgetDeadProcess [
	"After an operation stopped the processes it owned: a VM it spawned and stopped is no longer this work session's image process."

	(imageProcess notNil and: [ (self identity isAliveIn: self processes) not ])
		ifTrue: [ self imageEnded ]
]

{ #category : 'lifecycle' }
GtLImageController >> forgetImageProcess [
	self imageEnded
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
	"The agent-image package writes the state quitting at its own shut-down; an older one writes nothing, so its quit reads as a crash."

	^ self readImageStatus
		ifNil: [ false ]
		ifNotNil: [ :aStatus | aStatus isQuitting and: [ aStatus isOf: self identity ] ]
]

{ #category : 'accessing' }
GtLImageController >> host [
	"The host of the workbench's environment."

	^ workSession environment host
]

{ #category : 'accessing' }
GtLImageController >> identity [
	^ imageProcess ifNotNil: [ imageProcess identity ]
]

{ #category : 'command' }
GtLImageController >> imageCommand [
	| anInstallation aHost aCommand |
	anInstallation := workSession installation.
	aHost := self host.
	aCommand := GtLCommand
			executable: (aHost nativePathOf: (anInstallation vmExecutableOn: aHost))
			arguments: (workSession spec vmMode = #interactive
					ifTrue: [ #('--interactive') ]
					ifFalse: [ #() ])
					, {aHost nativePathOf: anInstallation imageFile.
							'st'.
							aHost nativePathOf: (workSession fileNamed: 'startup.st')}
					, workSession lifecycleHookArguments.
	aCommand
		workingDirectory: workSession directory;
		logFile: workSession directory / 'logs' / 'image.log'.
	aCommand environment
		at: GtLWorkSessionDescriptor markerVariable
		put: (workSession fileNamed: GtLWorkSessionDescriptor fileName) fullName.
	^ aCommand
]

{ #category : 'command' }
GtLImageController >> imageCommandIn: aStep [
	^ self imageCommand
]

{ #category : 'lifecycle' }
GtLImageController >> imageEnded [
	"The worlds of the image that ended are gone: so are their marking and its problem."

	controlChannel ifNotNil: [ controlChannel close ].
	controlChannel := nil.
	imageProcess := nil.
	lastCrash := nil.
	worldMarking := nil.
	worldMarkingProblem := nil.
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

{ #category : 'accessing' }
GtLImageController >> installationKey [
	"The installation folder by its canonical key, so two spellings of one folder claim one key; a work session that has no installation yet claims its own folder."

	^ self host
		canonicalKeyOf: (workSession installation
				ifNil: [ workSession directory ]
				ifNotNil: [ :anInstallation | anInstallation directory ])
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
	^ aReportedIdentity isSameProcessAs: anIdentity
]

{ #category : 'accessing' }
GtLImageController >> lastCrash [
	"How my last image process ended while no operation stopped it, until the next start or stop."

	^ lastCrash
]

{ #category : 'precondition' }
GtLImageController >> liveImageClaims [
	"May I spawn on this installation: my live VM, or any live claim of the installation: a lock of any work session, a VM the OS shows running its .image. Asked only in an operation's fresh precondition."

	| theClaims |
	theClaims := self myLiveClaims.
	workSession installation
		ifNotNil: [ :anInstallation | 
			(anInstallation liveClaimsWith: self processes)
				do: [ :aClaim | 
					(theClaims anySatisfy: [ :each | each value isSameProcessAs: aClaim value ])
						ifFalse: [ theClaims add: aClaim ] ] ].
	^ theClaims
]

{ #category : 'accessing' }
GtLImageController >> lockOwner [
	"The installation lock names my work session's folder, so that ""which VM is mine"" finds it (myClaims)."

	^ workSession directory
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
			((aLock namesOwner: workSession directory)
				and: [ aLock identity notNil ])
				ifTrue: [ theClaims add: 'the installation lock' -> aLock identity ] ].
	^ theClaims
]

{ #category : 'precondition' }
GtLImageController >> myLiveClaims [
	"The only query destroying actions use: shutdown, stop, kill, the delete guards, stop all."

	^ self myClaims select: [ :each | each value isAliveIn: self processes ]
]

{ #category : 'startup progress' }
GtLImageController >> notReadyTextOf: anIdentity causedBy: anOperationId in: aStep [
	"The timeout's text names the startup step the image was at, and the steps it reported join the trace of aStep."

	| aText |
	aText := 'the image did not report ready within '
			, self settings imageStartTimeout printString.
	^ (self statusOf: anIdentity causedBy: anOperationId)
		ifNil: [ aText ]
		ifNotNil: [ :aStatus | 
			aStatus steps
				ifEmpty: [ aText ]
				ifNotEmpty: [ self noteStartupStepsOf: aStatus in: aStep.
					aText , '; its startup was at '
						, (self startupStepText: (self currentStartupStepIn: aStatus)) ] ]
]

{ #category : 'accessing' }
GtLImageController >> noteCrashAt: aTime after: anInterruptedOperationOrNil [
	"Once per image process: the monitor asks each probe. An image whose status says it was quitting quit by itself; any other end is a crash, which names the interrupted operation that may have caused it. The channel of an ended image reaches nothing: it is closed, so that its socket is not kept until the next start."

	(lastCrash notNil and: [ lastCrash isOf: self identity ]) ifTrue: [ ^ nil ].
	lastCrash := self hasQuitByItself
			ifTrue: [ GtLImageQuit of: self identity at: aTime ]
			ifFalse: [ (GtLImageCrash
					of: self identity
					startedAt: imageProcess startedAt
					in: workSession
					at: aTime)
					interruptedLabel: (anInterruptedOperationOrNil ifNotNil: [ :anOperation | anOperation label ]);
					yourself ].
	self replaceChannelWith: nil.
	^ lastCrash
]

{ #category : 'lifecycle' }
GtLImageController >> noteSpawned: anIdentity [
	imageProcess := GtLImageProcess
			starting: anIdentity
			startedBy: #workbenchImage
			at: workSession now
]

{ #category : 'startup progress' }
GtLImageController >> noteStartupStepsOf: anImageStatus in: aStep [
	"One note per step of the agent image's startup in the trace of aStep, which the step's journal line keeps: 'agent image: <label> <state>', and its message."

	anImageStatus steps do: [ :each | aStep note: (self startupStepText: each) ]
]

{ #category : 'worlds' }
GtLImageController >> noteWorldsMarkedAs: aMarking [
	"The image's worlds carry aMarking, the title and the colour as hex, after an operation marked them."

	worldMarking := aMarking.
	worldMarkingProblem := nil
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

{ #category : 'lifecycle' }
GtLImageController >> quit: aStep [
	"Through the control channel when the image answers, else TERM (GtLProcessImageEndpoint>>#quit:)."

	self mayAskTheImage
		ifTrue: [ | aResult |
			aResult := controlChannel
					evaluate: '[ [ (Delay forMilliseconds: ' , self class quitDelayMilliseconds printString
							, ') wait. Smalltalk snapshot: false andQuit: true ] forkAt: Processor userBackgroundPriority. true ] value'.
			aResult isSuccess
				ifTrue: [ ^ aStep message: 'quit through the control channel' ] ].
	^ super quit: aStep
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
	"After a probe: a new title or colour of the work session (a rename by the user or the agent) reaches the image's worlds, once per change. A failure is kept as a row problem while the channel it went through is still the image's: a marking that ends after the image ended, or after another VM took over, is no problem of the image there is now."

	| aChannel aTint aMarking aResult |
	aChannel := controlChannel.
	(aChannel notNil and: [ aChannel isVerified ]) ifFalse: [ ^ nil ].
	aTint := workSession appearance tint.
	aMarking := workSession title -> aTint asHexString.
	worldMarking = aMarking ifTrue: [ ^ nil ].
	worldMarking := aMarking.
	aResult := self markWorldsAs: aMarking key tint: aTint.
	controlChannel == aChannel
		ifTrue: [ worldMarkingProblem := aResult isSuccess
					ifTrue: [ nil ]
					ifFalse: [ 'worlds not marked: ' , aResult errorText ] ].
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

{ #category : 'startup progress' }
GtLImageController >> reportedStatusOf: anIdentity causedBy: anOperationId in: aStep [
	"The image status file when this Start caused it, it names this process and it reports ready or failed, else nil. Then the steps of the agent image's startup, as the status reports them, join the trace of aStep. While the status still says starting, the message and the progress of aStep show its current startup step."

	| aStatus |
	aStatus := (self statusOf: anIdentity causedBy: anOperationId) ifNil: [ ^ nil ].
	(aStatus isReady or: [ aStatus isFailed ])
		ifFalse: [ self showStartupProgressOf: aStatus in: aStep.
			^ nil ].
	self noteStartupStepsOf: aStatus in: aStep.
	^ aStatus
]

{ #category : 'interrupting' }
GtLImageController >> requestInterrupt: aStep [
	"Through a file the watchdog reads from the timer's priority, where a busy process cannot keep it from running, while a channel request would wait behind that process. A report of an earlier request goes first."

	aStep host deleteTree: workSession directory / GtLInterruptedProcess fileName.
	GtLImageWatchdog
		requestInterruptIn: workSession directory
		vmSessionId: self identity vmSessionId
]

{ #category : 'lifecycle' }
GtLImageController >> restoreFrom: aDictionary [
	"The VM recorded by the workbench image that wrote the descriptor; the monitor confirms it from the status file."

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

{ #category : 'startup progress' }
GtLImageController >> showStartupProgressOf: anImageStatus in: aStep [
	"The current startup step is the first one not done yet. A message is a note of the step's trace too, so it is set only when the image moved on."

	| theSteps aText |
	theSteps := anImageStatus steps.
	theSteps ifEmpty: [ ^ self ].
	aText := self startupStepText: (self currentStartupStepIn: anImageStatus).
	aStep message = aText ifFalse: [ aStep message: aText ].
	aStep
		progress: (theSteps
				count: [ :each | (each at: 'state' ifAbsent: [ nil ]) = 'done' ])
		of: theSteps size
		unit: 'startup steps'
]

{ #category : 'lifecycle' }
GtLImageController >> start: aStep [
	"The check and the spawn are one critical section per work session (shared with the monitor), inside the image start's claim of the installation (GtLImageStartAction). The descriptor names this Start before the spawn (startOperation), so the agent image writes it as the cause of its status. The identity is recorded at once, in the descriptor and in the installation lock, and is what the start owns: the work session is Starting, never Stopped, while its VM lives."

	workSession
		critical: [ | anIdentity |
			workSession workbench checkImageStartAllowed.
			self checkNoLiveImage.
			startOperation := aStep operation id.
			workSession writeDescriptor.
			anIdentity := self spawnIn: aStep.
			workSession writeDescriptor.
			aStep message: anIdentity printString ]
]

{ #category : 'accessing' }
GtLImageController >> startOperation [
	"The workbench operation that started my image last, as the descriptor names it (startOperation): the agent image writes it into its status as the cause, which the Start that waits matches."

	^ startOperation
]

{ #category : 'accessing' }
GtLImageController >> startOperation: anOperationIdOrNil [
	startOperation := anOperationIdOrNil
]

{ #category : 'startup progress' }
GtLImageController >> startupStepText: aStartupStep [
	^ 'agent image: ' , (aStartupStep at: 'label') asString , ' '
		, (aStartupStep at: 'state' ifAbsent: [ 'pending' ]) asString
		, ((aStartupStep at: 'message' ifAbsent: [ nil ])
				ifNil: [ '' ]
				ifNotNil: [ :aMessage | ': ' , aMessage asString ])
]

{ #category : 'private' }
GtLImageController >> statusOf: anIdentity causedBy: anOperationId [
	"The image status file when this Start caused it and it names this process, else nil."

	| aStatus |
	aStatus := self readImageStatus.
	(aStatus notNil
		and: [ aStatus cause = anOperationId
				and: [ self is: aStatus identity theProcessOf: anIdentity ] ])
		ifFalse: [ ^ nil ].
	^ aStatus
]

{ #category : 'lifecycle' }
GtLImageController >> stopTimeoutIn: aStep [
	^ self settings stopTimeout
]

{ #category : 'lifecycle' }
GtLImageController >> terminateTimeoutIn: aStep [
	^ self settings terminateTimeout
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

{ #category : 'interrupting' }
GtLImageController >> waitForInterruptReport: aStep [
	| aReport |
	aStep
		waitFor: 'the watchdog''s interrupt report'
		until: [ (aReport := workSession interruptedProcess) notNil ]
		timeout: self settings unresponsiveAfter.
	aReport
		ifNil: [ ^ self
				error: 'the watchdog did not answer: nothing runs at its priority (the VM is stopped, blocked in a call, or busy at the timer''s priority); Stop or Kill it' ].
	aStep message: aReport summaryText
]

{ #category : 'stopping' }
GtLImageController >> waitForTheSaveOf: anIdentity in: aStep [
	"A cancel ends the wait, never the save: the image goes on and quits when its save ends."

	^ [ aStep
		waitFor: 'the image to save itself and quit'
		until: [ (anIdentity isAliveIn: self processes) not ]
		timeout: self settings saveTimeout ]
		on: GtLOperationCancelled
		do: [ :aCancel | 
			GtLOperationCancelled
				signal: 'cancelled while the image saves: it is not killed, and it quits when its save ends' ]
]

{ #category : 'lifecycle' }
GtLImageController >> waitUntilReady: aStep causedBy: anOperationId [
	"A status file counts only when its cause is this Start (the agent image writes the descriptor's startOperation into every status it writes, its startup script's failure handler too), and when it names this process: by pid and start time, so a pid the OS gave again to a new process does not make an earlier status ready; the failure handler writes no start time and is matched by the pid. A status of an earlier start or VM session is never taken. The outputs are the bound ports and, when the status names it, the agent image's startup operation that wrote it. The wait ends at once when the image process ends."

	| anIdentity aStatus |
	anIdentity := self identity
			ifNil: [ self error: 'no image process was spawned' ].
	aStep
		waitFor: 'the image status to report ready or failed'
		until: [ aStatus := self
					reportedStatusOf: anIdentity
					causedBy: anOperationId
					in: aStep.
			aStatus notNil or: [ (anIdentity isAliveIn: self processes) not ] ]
		timeout: self settings imageStartTimeout.
	aStatus
		ifNil: [ aStatus := self
					reportedStatusOf: anIdentity
					causedBy: anOperationId
					in: aStep ].
	aStatus
		ifNil: [ self
				error: ((anIdentity isAliveIn: self processes)
						ifTrue: [ self
								notReadyTextOf: anIdentity
								causedBy: anOperationId
								in: aStep ]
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
		output: 'boundPorts'
		put: (Dictionary newFrom: aStatus boundPorts associations).
	aStatus operation
		ifNotNil: [ :anId | aStep output: 'agentOperation' put: anId ].
	aStep
		message: 'ready on '
				, (', '
						join: (aStatus boundPorts associations
								collect: [ :each | each key asString , ' ' , each value printString ]))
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
	"An agent image whose package is older than the workbench image has no GtLWorldMarking: the source looks it up, so that such an image answers why instead of a compile error."

	^ '| aMarking |
aMarking := (Smalltalk at: #GtLWorldMarking ifAbsent: [ self error: ''no GtLWorldMarking: the agent-image package is older than the workbench image'' ]) current.
aMarking title: ' , aTitle printString , ' tint: (Color fromHexString: '
		, aColor asHexString printString
		, ').
aMarking ' , aSelector
]
