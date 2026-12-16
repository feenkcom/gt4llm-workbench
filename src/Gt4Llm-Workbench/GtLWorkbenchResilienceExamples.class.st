"
I am the examples of how the workbench copes with a session image that misbehaves: one that stops answering after it was ready (busy, blocked or silent), a Stop of such an image, a crash, and a start that ends before ready. A fake image writes its pulse, status and crash report files as a real one does, because the files are the contract between the two images.
"
Class {
	#name : 'GtLWorkbenchResilienceExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
}

{ #category : 'examples' }
GtLWorkbenchResilienceExamples >> busyImageIsNeverConnectedToWhileItDoesNotRespond [
	"A busy image cannot close the connections it accepts: each probe would use up its external semaphores until it quits ('Not enough space for external objects'), turning a stuck image into a crashed one."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.1.5 busy image is never connected to while it does not respond'>
	| aWorkSession aMonitor aProbe thePorts |
	aWorkSession := self busyImageIsUnresponsiveWithWhatKeepsItBusy.
	aMonitor := aWorkSession workbench monitor.
	aProbe := aWorkSession environment portProbe.
	thePorts := aWorkSession services collect: [ :each | each port ].
	aProbe connections removeAll.
	3
		timesRepeat: [ aMonitor
				probe: aWorkSession;
				probePortRange ].
	self
		assert: (aProbe connections select: [ :each | thePorts includes: each ]) isEmpty.
	self
		assert: (thePorts allSatisfy: [ :each | aMonitor lastListeningPorts includes: each ]).
	self assert: aWorkSession status state equals: GtLWorkSessionState unresponsive.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchResilienceExamples >> busyImageIsUnresponsiveWithWhatKeepsItBusy [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.1.1 busy image is unresponsive with what keeps it busy'>
	| aWorkSession |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	self
		write: ((self
				pulseOf: aWorkSession
				writtenAgo: 1 second
				levelsAgo: 75 seconds) busyProcess: self busyLoopProcess)
		for: aWorkSession.
	aWorkSession workbench monitor probe: aWorkSession.
	self assert: aWorkSession status state equals: GtLWorkSessionState unresponsive.
	self
		assert: aWorkSession status reason
		equals: 'not responding for 76 s: its processes at priority 40 and below have not run; busy: agent busy loop at priority 70'.
	self assert: aWorkSession imageController controlChannel isVerified.
	^ aWorkSession
]

{ #category : 'helpers' }
GtLWorkbenchResilienceExamples >> busyLoopProcess [
	^ OrderedDictionary new
		at: 'name' put: 'agent busy loop';
		at: 'priority' put: 70;
		at: 'frames' put: #('[] in UndefinedObject>>DoIt' 'BlockClosure>>whileTrue');
		yourself
]

{ #category : 'examples' }
GtLWorkbenchResilienceExamples >> cancelDuringTheSaveReadsCancelledAndLeavesTheImageSaving [
	"The user cancels Stop while the image saves: the operation reads cancelled and says that the image goes on saving; it is not killed while it may write its image file."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-7 a cancel during the save reads cancelled'>
	| aWorkSession aRunner aStop |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aRunner := aWorkSession environment processRunner.
	aRunner imageBehavior: #savesSlowly.
	aStop := (aWorkSession actions detect: [ :each | each kind key = #stopImage ])
			plan.
	aRunner
		answer: [ :aSource | 
			aStop cancel.
			true ]
		toEvaluationsIncluding: 'snapshot: true andQuit: true'.
	aWorkSession submit: aStop.
	self assert: aStop isCancelled.
	self
		assert: aStop result
		equals: 'cancelled while the image saves: it is not killed, and it quits when its save ends'.
	self assert: (aWorkSession imageIdentity isAliveIn: aRunner).
	^ aStop
]

{ #category : 'examples - crash' }
GtLWorkbenchResilienceExamples >> crashReportReadFromInsideAUtf8SequenceGivesItsFirstLine [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.1.3 the crash reason is the first line of the last PharoDebug.log entry, also when the last 64 KB start inside a UTF-8 sequence and when the entry holds a byte that is not UTF-8'>
	| aFile |
	aFile := FileSystem memory root / 'PharoDebug.log'.
	aFile
		binaryWriteStreamDo: [ :aStream | 
			aStream
				nextPutAll: 'x' asByteArray;
				nextPutAll: (String new: 40000 withAll: $é) utf8Encoded;
				nextPutAll: #[10];
				nextPutAll: 'THERE_BE_DRAGONS_HERE' asByteArray;
				nextPutAll: #[10];
				nextPutAll: 'Error: boom ' asByteArray;
				nextPutAll: #[255 10] ].
	self
		assert: (aFile
				binaryReadStreamDo: [ :aStream | 
					aStream position: aFile size - 65536.
					aStream next ])
		equals: 16rA9.
	self assert: (GtLImageCrash firstLineOf: aFile) equals: 'Error: boom ÿ'.
	^ aFile
]

{ #category : 'examples' }
GtLWorkbenchResilienceExamples >> crashedImageLetsGoOfItsChannel [
	"The channel of an image that crashed reaches nothing; it is closed when the crash is noted, not at the next start."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.1.3 crashed image lets go of its channel'>
	| aWorkSession aChannel |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aChannel := aWorkSession imageController controlChannel.
	self assert: aChannel isConnected.
	aWorkSession environment processRunner crash: aWorkSession imageIdentity.
	aWorkSession workbench monitor probeAll.
	self assert: aWorkSession facts crash notNil.
	self assert: aWorkSession imageController controlChannel isNil.
	self assert: aChannel isConnected not.
	^ aWorkSession facts
]

{ #category : 'examples' }
GtLWorkbenchResilienceExamples >> crashedImageSaysWhyOnItsRowAndInTheJournal [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.1.3 crashed image says why on its row and in the journal'>
	| aWorkSession aReason theCrashLines |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkSession directory / 'PharoDebug.log'
		writeStreamDo: [ :aStream | 
			aStream
				nextPutAll: 'THERE_BE_DRAGONS_HERE';
				lf;
				nextPutAll: 'Error: Not enough space for external objects, set a larger size at startup!';
				lf ].
	aWorkSession environment processRunner crash: aWorkSession imageIdentity.
	aWorkSession workbench monitor probeAll.
	aWorkSession workbench monitor probeAll.
	aReason := 'the image ended while no operation stopped it: Error: Not enough space for external objects, set a larger size at startup! (PharoDebug.log)'.
	self
		assert: aWorkSession status state
		equals: GtLWorkSessionState imageDownAgentAlive.
	self
		assert: aWorkSession status reason
		equals: aReason , '; the agent run is alive'.
	theCrashLines := aWorkSession journal readLines
			select: [ :each | (each at: 'event') = 'crash' ].
	self assert: theCrashLines size equals: 1.
	self assert: (theCrashLines first at: 'summary') equals: aReason.
	^ aWorkSession facts crash
]

{ #category : 'examples' }
GtLWorkbenchResilienceExamples >> detachedProcessInheritsNoDescriptorOfTheManager [
	"A detached process, as a session image is started, gets only stdin, stdout and stderr: none of the manager's sockets and files (B16). The process here is ls of its own /dev/fd, which itself opens one or two descriptors to list them; it runs for real."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-11 a session image inherits none of the manager''s open descriptors'>
	| aLog aCommand theDescriptors |
	aLog := FileReference newTempFilePrefix: 'gtl-descriptors-' suffix: '.txt'.
	aCommand := (GtLCommand executable: '/bin/ls' arguments: #('/dev/fd'))
			logFile: aLog;
			yourself.
	[ GtLProcessRunner new spawnDetached: aCommand.
	40
		timesRepeat: [ (aLog exists and: [ aLog contents lines size > 2 ])
				ifFalse: [ (Delay forMilliseconds: 50) wait ] ].
	theDescriptors := (aLog contents lines collect: [ :each | each asNumber ])
			asSortedCollection asArray ] ensure: [ aLog ensureDelete ].
	self assert: (theDescriptors first: 3) equals: #(0 1 2).
	self assert: theDescriptors size <= 5.
	^ theDescriptors
]

{ #category : 'examples' }
GtLWorkbenchResilienceExamples >> freshPulseKeepsTheImageRunning [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.1.1 fresh pulse keeps the image running'>
	| aWorkSession |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	self
		write: (self
				pulseOf: aWorkSession
				writtenAgo: 1 second
				levelsAgo: 1 second)
		for: aWorkSession.
	aWorkSession workbench monitor probe: aWorkSession.
	self assert: aWorkSession status state equals: GtLWorkSessionState running.
	self assert: aWorkSession facts pulse notNil.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchResilienceExamples >> imageThatQuitsByItselfIsNotACrash [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.1.3 an image that quits by itself (its window''s Quit, or the agent''s snapshot:andQuit:) wrote quitting into its status file: its row says it quit by itself, and the journal gets a quitByItself line, not a crash'>
	| aWorkSession aStatus theEvents |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aStatus := GtLImageStatus readFromDirectory: aWorkSession directory.
	aStatus
		beQuitting;
		writeToDirectory: aWorkSession directory.
	aWorkSession environment processRunner crash: aWorkSession imageIdentity.
	aWorkSession workbench monitor probeAll.
	aWorkSession workbench monitor probeAll.
	self
		assert: aWorkSession status reason
		equals: 'the image quit by itself; the agent run is alive'.
	theEvents := aWorkSession journal readLines
			collect: [ :each | each at: 'event' ].
	self assert: (theEvents includes: 'crash') not.
	self
		assert: (theEvents select: [ :each | each = 'quitByItself' ]) size
		equals: 1.
	^ aWorkSession facts crash
]

{ #category : 'examples - interrupt' }
GtLWorkbenchResilienceExamples >> interruptOfAnUnresponsiveImageShowsTheSuspendedProcess [
	"Stop and Kill lose the image's in-memory state; an interrupt keeps it and makes the image answer again. The wait uses real time here: the watchdog answers from its own process, as the image's does."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.1.2 interrupt of an unresponsive image shows the suspended process'>
	| aWorkSession aWatchdog anOperation |
	aWorkSession := self busyImageIsUnresponsiveWithWhatKeepsItBusy.
	self assert: (aWorkSession status allows: #interruptImage).
	aWorkSession environment waiter: GtLWaiter new.
	aWatchdog := self watchdogAnsweringTheInterruptOf: aWorkSession.
	anOperation := [ aWorkSession interruptImage ] ensure: [ aWatchdog terminate ].
	self assert: anOperation isDone.
	self
		assert: aWorkSession interruptedProcess summaryText
		equals: 'suspended agent busy loop at priority 70'.
	self
		assert: aWorkSession interruptedProcess frames
		equals: (self busyLoopProcess at: 'frames').
	^ aWorkSession
]

{ #category : 'examples - ports' }
GtLWorkbenchResilienceExamples >> portHeldByAProcessThatNeverAcceptsIsAConflictAtEveryProbe [
	"A listener whose backlog is full refuses a connect as a free port does, so a connect probe made the row flap between Conflict and Stopped."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.1.6 port held by a process that never accepts is a conflict at every probe'>
	| aWorkSession theStates |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aWorkSession environment processRunner holdPortWithoutAccepting: 8300.
	theStates := (1 to: 3)
			collect: [ :each | (aWorkSession workbench monitor probe: aWorkSession) state ].
	self assert: theStates asSet asArray equals: {GtLWorkSessionState conflict}.
	self assert: aWorkSession reallocatePorts isDone.
	self
		assert: ((aWorkSession services collect: [ :each | each port ]) includes: 8300) not.
	^ aWorkSession
]

{ #category : 'helpers' }
GtLWorkbenchResilienceExamples >> pulseOf: aWorkSession writtenAgo: aSilence levelsAgo: anAge [
	| aNow aWrittenAt |
	aNow := aWorkSession environment now.
	aWrittenAt := aNow - aSilence.
	^ GtLImagePulse
		vmSessionId: (GtLImageStatus readFromDirectory: aWorkSession directory)
				vmSessionId
		writtenAt: aWrittenAt
		levels: (OrderedDictionary new
				at: 24 put: aWrittenAt - anAge;
				at: 40 put: aWrittenAt - anAge;
				yourself)
]

{ #category : 'examples' }
GtLWorkbenchResilienceExamples >> pulseOfAnEarlierVmSessionSaysNothing [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.1.1 pulse of an earlier VM session says nothing'>
	| aWorkSession |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	self
		write: (GtLImagePulse
				vmSessionId: 'vm-of-the-saved-image'
				writtenAt: aWorkSession environment now - 1 hour
				levels: OrderedDictionary new)
		for: aWorkSession.
	aWorkSession workbench monitor probe: aWorkSession.
	self assert: aWorkSession status state equals: GtLWorkSessionState running.
	self assert: aWorkSession facts pulse isNil.
	^ aWorkSession
]

{ #category : 'examples - os state' }
GtLWorkbenchResilienceExamples >> silentImageBusyAtTheTimersPriorityShowsItsCpu [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.1.1 silent image busy at the timers priority shows its CPU'>
	| aWorkSession |
	aWorkSession := self silentWorkSessionWhoseOsStateIs: 'R    99.7'.
	self
		assert: aWorkSession status reason
		equals: 'no pulse for 3 min: the VM is busy at the timer''s priority or above (R, 100 %)'.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchResilienceExamples >> silentImageIsUnresponsiveWithHowLongItIsSilent [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.1.1 silent image is unresponsive with how long it is silent'>
	| aWorkSession |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	self
		write: (self
				pulseOf: aWorkSession
				writtenAgo: 3 minutes
				levelsAgo: 0 seconds)
		for: aWorkSession.
	aWorkSession workbench monitor probe: aWorkSession.
	self assert: aWorkSession status state equals: GtLWorkSessionState unresponsive.
	self
		assert: aWorkSession status reason
		equals: 'no pulse for 3 min: the VM runs no Smalltalk (stopped, blocked in a call, or busy at the timer''s priority)'.
	^ aWorkSession
]

{ #category : 'examples - os state' }
GtLWorkbenchResilienceExamples >> silentImageThatTheOsShowsStoppedSaysSo [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.1.1 silent image that the OS shows stopped says so'>
	| aWorkSession |
	aWorkSession := self silentWorkSessionWhoseOsStateIs: 'T     0.0'.
	self assert: aWorkSession status state equals: GtLWorkSessionState unresponsive.
	self
		assert: aWorkSession status reason
		equals: 'no pulse for 3 min: the VM is stopped (T, 0 %)'.
	^ aWorkSession
]

{ #category : 'examples - os state' }
GtLWorkbenchResilienceExamples >> silentImageThatWaitsWithoutCpuIsBlockedInACall [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.1.1 silent image that waits without CPU is blocked in a call'>
	| aWorkSession |
	aWorkSession := self silentWorkSessionWhoseOsStateIs: 'S     0.1'.
	self
		assert: aWorkSession status reason
		equals: 'no pulse for 3 min: the VM is blocked in a call (S, 0 %)'.
	^ aWorkSession
]

{ #category : 'private' }
GtLWorkbenchResilienceExamples >> silentWorkSessionWhoseOsStateIs: aPsLine [
	"The image's pulse stopped 3 minutes ago; ps shows the process with aPsLine (stat and %cpu)."

	| aWorkSession |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkSession environment processRunner shortOutputs
		at: 'stat=,%cpu='
		put: aPsLine.
	self
		write: (self
				pulseOf: aWorkSession
				writtenAgo: 3 minutes
				levelsAgo: 0 seconds)
		for: aWorkSession.
	aWorkSession workbench monitor probe: aWorkSession.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchResilienceExamples >> startThatEndsBeforeReadySaysWhatTheImageReported [
	"The image appends to PharoDebug.log: the reason is its last entry, here a service port another process holds."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.1.3 start that ends before ready says what the image reported'>
	| aWorkSession aStart |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aWorkSession directory / 'PharoDebug.log'
		writeStreamDo: [ :aStream | 
			aStream
				nextPutAll: 'THERE_BE_DRAGONS_HERE';
				lf;
				nextPutAll: 'Error: an earlier failure';
				lf;
				nextPutAll: 'THERE_BE_DRAGONS_HERE';
				lf;
				nextPutAll: 'SocketError: Address already in use';
				lf ].
	aWorkSession environment processRunner imageBehavior: #exitsAtOnce.
	aStart := aWorkSession submitOperation: #startImage.
	self assert: aStart isFailed.
	self
		assert: aStart failure messageText
		equals: 'the image process ended before it reported ready: SocketError: Address already in use (PharoDebug.log)'.
	^ aStart
]

{ #category : 'examples - restored processes' }
GtLWorkbenchResilienceExamples >> startedImageShowsTheEvaluationItsSnapshotBroughtBack [
	"A request that waited forever when the image was saved comes back at every start (S9)."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.1.10 started image shows the evaluation its snapshot brought back'>
	| aWorkSession |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aWorkSession environment processRunner
		imageBehavior: #restoresABlockedEvaluation.
	self assert: aWorkSession startImage isDone.
	aWorkSession workbench monitor probe: aWorkSession.
	self
		assert: (aWorkSession restoredProcesses collect: [ :each | each at: 'name' ]) asArray
		equals: #('agent request').
	self
		assert: (aWorkSession processRows
				anySatisfy: [ :each | each value = 'agent request at priority 40, in Semaphore>>wait' ]).
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchResilienceExamples >> stopOfAnUnresponsiveImageQuitsWithoutAskingIt [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.1.2 stop of an unresponsive image quits without asking it'>
	| aWorkSession aChannel anAction aPlan theEvaluations |
	aWorkSession := self busyImageIsUnresponsiveWithWhatKeepsItBusy.
	aChannel := aWorkSession imageController controlChannel.
	theEvaluations := aChannel evaluations size.
	anAction := aWorkSession actions detect: [ :each | each kind key = #stopImage ].
	self assert: anAction isAllowed.
	self assert: (aWorkSession status allows: #killImage).
	aPlan := anAction plan.
	self
		assert: (aPlan steps collect: [ :each | each label ]) asArray
		equals: #('Quit image (cannot save: the image does not respond)' 'Wait until the image process ended' 'Keep the unsaved work').
	self assert: (aWorkSession submit: aPlan) isDone.
	self assert: (aPlan steps first message includesSubstring: 'sent TERM').
	self assert: aChannel evaluations size equals: theEvaluations.
	self
		assert: aWorkSession status state
		equals: GtLWorkSessionState imageDownAgentAlive.
	^ aPlan
]

{ #category : 'examples' }
GtLWorkbenchResilienceExamples >> stopWhoseSaveTimedOutQuitsWithoutSavingTheNextTime [
	"An image that stops answering only on its channel (a deadlock in PharoLink, or an older session package without a pulse) still looks Running: the first Stop promises a save and fails; the second must not promise it again."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.1.2 stop whose save timed out quits without saving the next time'>
	| aWorkSession aFirstStop aSecondStop |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	(aWorkSession environment processRunner processes
		detect: [ :each | each identity isSameAs: aWorkSession imageIdentity ])
		beHanging.
	aFirstStop := (aWorkSession actions
			detect: [ :each | each kind key = #stopImage ]) plan.
	self assert: aFirstStop steps first label equals: 'Save and quit image'.
	self assert: (aWorkSession submit: aFirstStop) isFailed.
	aSecondStop := (aWorkSession actions
			detect: [ :each | each kind key = #stopImage ]) plan.
	self
		assert: (aSecondStop steps first label beginsWith: 'Quit image (cannot save: ').
	self assert: (aWorkSession submit: aSecondStop) isDone.
	^ aSecondStop
]

{ #category : 'examples - restored processes' }
GtLWorkbenchResilienceExamples >> suspendedRestoredProcessesAreHeldForResumeOrTerminate [
	"The request that its snapshot brought back keeps running until the user suspends it from the Lifecycle menu; it is then held: Resume lets it run again, Terminate ends it. With nothing left running, the action says why it is refused."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.1.10 suspended restored processes are held for resume or terminate'>
	<gtLRequirement: 'agent-workbench/request-15.8 the Processes view enables Resume and Terminate only while a process is held'>
	| aWorkSession anAction anOperation |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aWorkSession environment processRunner
		imageBehavior: #restoresABlockedEvaluation.
	self assert: aWorkSession startImage isDone.
	aWorkSession workbench monitor probe: aWorkSession.
	anAction := aWorkSession lifecycleActions
			detect: [ :each | each key = #suspendRestoredProcesses ].
	self assert: anAction refusalReason isNil.
	self assert: aWorkSession hasHeldProcesses not.
	self
		assert: (aWorkSession
				newHeldProcessesButton: 'Resume'
				tooltip: ''
				action: [  ]) isEnabled not.
	anOperation := aWorkSession suspendRestoredProcesses.
	self assert: anOperation isDone description: [ anOperation summary ].
	self
		assert: anOperation steps first message
		equals: 'suspended 1: agent request'.
	self
		assert: (aWorkSession processRows collect: [ :each | each key ]) asArray
		equals: #('restored, suspended').
	self assert: aWorkSession hasHeldProcesses.
	self
		assert: (aWorkSession
				newHeldProcessesButton: 'Resume'
				tooltip: ''
				action: [  ]) isEnabled.
	self
		assert: anAction refusalReason
		equals: 'its snapshot brought back no process that is still running'.
	aWorkSession resumeHeldProcesses.
	self
		assert: ((aWorkSession restoredProcessesIn: 'running')
				collect: [ :each | each at: 'name' ]) asArray
		equals: #('agent request').
	self assert: aWorkSession hasHeldProcesses not.
	self assert: aWorkSession suspendRestoredProcesses isDone.
	aWorkSession terminateHeldProcesses.
	self
		assert: (aWorkSession processRows collect: [ :each | each key ]) asArray
		equals: #('restored, terminated').
	^ aWorkSession
]

{ #category : 'private' }
GtLWorkbenchResilienceExamples >> waitForFile: aFile [
	| aDeadline |
	aDeadline := DateAndTime now + 5 seconds.
	[ aFile exists or: [ DateAndTime now > aDeadline ] ]
		whileFalse: [ (Delay forMilliseconds: 10) wait ]
]

{ #category : 'private' }
GtLWorkbenchResilienceExamples >> watchdogAnsweringTheInterruptOf: aWorkSession [
	"As the image's watchdog does: it reads the request of its VM session and reports the busy process it suspended."

	| aRequestFile |
	aRequestFile := aWorkSession directory
			/ GtLImageWatchdog interruptRequestFileName.
	^ [ [ self waitForFile: aRequestFile.
	aRequestFile exists
		ifTrue: [ | anId |
			anId := (GtLAtomicFile on: aRequestFile) readJson at: 'vmSessionId'.
			aRequestFile ensureDelete.
			(GtLInterruptedProcess
				description: self busyLoopProcess
				at: DateAndTime now
				vmSessionId: anId) writeToDirectory: aWorkSession directory ] ]
		on: Error
		do: [ :anError | anError return: nil ] ]
		forkAt: Processor activePriority + 1
		named: 'GtL example watchdog'
]

{ #category : 'helpers' }
GtLWorkbenchResilienceExamples >> write: aPulse for: aWorkSession [
	"As the image's watchdog does: pulse.json in the session folder."

	aPulse writeToDirectory: aWorkSession directory.
	^ aPulse
]
