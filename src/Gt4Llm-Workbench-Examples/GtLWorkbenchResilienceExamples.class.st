"
I test how the workbench copes with an agent image that misbehaves: it stops answering, crashes, quits by itself or ends before it is ready.

A fake image writes its pulse, status and crash report files as a real one does, because these files are the contract between the two images. Two examples use this machine for real: a detached process and a PharoLink server of this image on 127.0.0.1. They cover:
- an image that does not respond is Not responding with the reason, busy (with what keeps it busy) or silent (for how long), and a fresh pulse keeps it Running ({{gtMethod:GtLWorkbenchResilienceExamples>>#busyImageIsUnresponsiveWithWhatKeepsItBusy}})
- Stop quits an image that does not respond without asking it, and a Stop whose save timed out quits without saving the next time ({{gtMethod:GtLWorkbenchResilienceExamples>>#stopOfAnUnresponsiveImageQuitsWithoutAskingIt}})
- a cancel during the save reads cancelled and leaves the image saving
- the interrupt of an image that does not respond shows the suspended process, which Resume lets run again ({{gtMethod:GtLWorkbenchResilienceExamples>>#interruptOfAnUnresponsiveImageShowsTheSuspendedProcess}})
- a crash says why on its row and in the journal and lets go of its channel, and an image that quits by itself is no crash ({{gtMethod:GtLWorkbenchResilienceExamples>>#crashedImageSaysWhyOnItsRowAndInTheJournal}})
- a start that ends before ready says what the image reported ({{gtMethod:GtLWorkbenchResilienceExamples>>#startThatEndsBeforeReadySaysWhatTheImageReported}})
- a probe stopped by its timeout is terminated once, and a stopped monitor leaves no work session lock held
- a port held by a process that never accepts is a Conflict at every probe
- a detached process inherits no descriptor of the workbench image, and the control channel connects to 127.0.0.1 only

{{gtExample:GtLWorkbenchResilienceExamples>>#crashedImageSaysWhyOnItsRowAndInTheJournal|codeExpanded=false|previewExpanded=true|previewHeight=200}}

{{gtExample:GtLWorkbenchResilienceExamples>>#startThatEndsBeforeReadySaysWhatTheImageReported|codeExpanded=false|previewExpanded=true|previewHeight=200}}
"
Class {
	#name : 'GtLWorkbenchResilienceExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Status',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Status'
}

{ #category : 'examples' }
GtLWorkbenchResilienceExamples >> aProbeStoppedByItsTimeoutIsNotTerminatedAgainWhenTheMonitorStops [
	"The probe timeout terminates a probe that holds its work session's lock, and the probe's unwinding waits (the close of its channel). A second check of the timeout (a refresh, say) and the stop of the monitor meanwhile do not terminate the probe again, which would cut the unwinding short: the probe holds the lock until its close ended, then frees it, and its timeout is noted once."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-7 agent-workbench/rule-11 a probe stopped by its timeout is terminated once, also when the monitor stops while it unwinds in its work session''s lock'>
	| aWorkSession aMonitor aChannel aScheduler aProbe aTick |
	aWorkSession := self workSessionWhoseProbeIsHeldInItsLock.
	aMonitor := aWorkSession workbench monitor.
	aChannel := aWorkSession imageController controlChannel.
	aScheduler := aWorkSession system scheduler.
	aProbe := aScheduler processes last.
	aTick := (aScheduler
			newProcessFor: [ aMonitor stopProbesOlderThan: 0 seconds ]
			named: 'GtL example monitor tick')
			priority: Processor activePriority;
			yourself.
	aTick resume.
	self assert: (aChannel closeUnwinding waitTimeoutMilliseconds: 3000) not.
	aMonitor stopProbesOlderThan: 0 seconds.
	self assert: aProbe isTerminated not.
	self assert: (self stopsWithinThreeSeconds: aMonitor).
	self assert: aProbe isTerminating.
	self assert: aProbe isTerminated not.
	self assert: (self isLocked: aWorkSession).
	aChannel releaseTheClose.
	self
		assert: (GtLConditionPoller new
				waitUntil: [ aProbe isTerminated and: [ aTick isTerminated ] ]
				timeout: 3 seconds).
	self assert: aChannel isClosedAfterRelease.
	self assert: (self isLocked: aWorkSession) not.
	self assert: aMonitor hasProbesInFlight not.
	self
		assert: (aMonitor errors count: [ :each | each value endsWith: 'timed out' ])
		equals: 1.
	self assert: aScheduler errorRecorder errors isEmpty.
	^ aWorkSession
]

{ #category : 'examples - channel' }
GtLWorkbenchResilienceExamples >> aRemoteCallThatHangsTimesOut [
	"A call to an image that does not answer ends after the channel's timeout as a timed-out result: the call is interrupted where it waits, and the channel stays usable."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.9 a remote call that hangs does not keep the workbench image longer than the channel''s timeout: it answers a timed-out result'>
	| aWorkSession aChannel aProcess aResult aDuration |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aChannel := aWorkSession imageController controlChannel.
	aProcess := aWorkSession system host processes processes
			detect: [ :each | each identity isSameProcessAs: aWorkSession imageController identity ].
	aProcess beHanging.
	aDuration := Time millisecondsToRun: [ aResult := aChannel evaluate: '3 + 4' ].
	self assert: aResult isTimedOut.
	self assert: aDuration < 5000.
	self assert: (aChannel evaluations includes: '3 + 4') not.
	self assert: aChannel isConnected.
	^ aResult
]

{ #category : 'examples' }
GtLWorkbenchResilienceExamples >> aSecondInterruptReadsItsOwnReportNotTheEarlierOne [
	"A second interrupt in the same VM session removes the report of the first before it asks, so its wait reads the watchdog's new report, not the earlier one."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.1.2 interrupt of an unresponsive image shows the suspended process'>
	| aWorkSession aSecondProcess aWatchdog anOperation |
	aWorkSession := self interruptOfAnUnresponsiveImageShowsTheSuspendedProcess.
	self assert: (aWorkSession status allows: #interruptImage).
	aSecondProcess := self busyLoopProcess
			at: 'name' put: 'agent second loop';
			yourself.
	aWatchdog := self
			watchdogAnsweringTheInterruptOf: aWorkSession
			reporting: aSecondProcess.
	anOperation := [ aWorkSession interruptImage ]
			ensure: [ GtLProcessTerminator terminate: aWatchdog ].
	self assert: anOperation isDone description: [ anOperation summary ].
	self
		assert: aWorkSession interruptedProcess summaryText
		equals: 'suspended agent second loop at priority 70'.
	self
		assert: anOperation steps last message
		equals: 'suspended agent second loop at priority 70'.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchResilienceExamples >> aStoppedMonitorLeavesNoWorkSessionLockHeld [
	"The monitor stops while a probe holds its work session's lock. The stop terminates the probe outside its probe mutex, which the probe's unwinding takes, so the stop ends instead of waiting for an unwinding that waits for it; the probe unwinds to its end, and neither the work session's lock nor the monitor's is held."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-7 agent-workbench/rule-11 a stopped monitor leaves no lock held: a probe in its work session''s lock is terminated once, outside the monitor''s lock, and unwinds to its end'>
	| aWorkSession aMonitor aChannel aScheduler aProbe |
	aWorkSession := self workSessionWhoseProbeIsHeldInItsLock.
	aMonitor := aWorkSession workbench monitor.
	aChannel := aWorkSession imageController controlChannel.
	aScheduler := aWorkSession system scheduler.
	aProbe := aScheduler processes last.
	aChannel releaseTheClose.
	self assert: (self stopsWithinThreeSeconds: aMonitor).
	self assert: aProbe isTerminated.
	self assert: aChannel isClosedAfterRelease.
	self assert: (self isLocked: aWorkSession) not.
	self assert: aMonitor hasProbesInFlight not.
	self assert: aScheduler errorRecorder errors isEmpty.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchResilienceExamples >> busyImageIsNeverConnectedToWhileItDoesNotRespond [
	"A busy image cannot close the connections it accepts: each probe would use up its external semaphores until it quits ('Not enough space for external objects'), turning a stuck image into a crashed one."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.1.5 busy image is never connected to while it does not respond'>
	| aWorkSession aMonitor aProbe thePorts |
	aWorkSession := self busyImageIsUnresponsiveWithWhatKeepsItBusy.
	aMonitor := aWorkSession workbench monitor.
	aProbe := aWorkSession system portProbe.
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
	| aWorkSession aProcessService aStop |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aProcessService := aWorkSession system host processes.
	aProcessService imageBehavior: #savesSlowly.
	aStop := (aWorkSession menuItems detect: [ :each | each kind key = #stopImage ])
			plan.
	aProcessService
		answer: [ :aSource | 
			aStop cancel.
			true ]
		toEvaluationsIncluding: 'snapshot: true andQuit: true'.
	aWorkSession submit: aStop.
	self assert: aStop isCancelled.
	self
		assert: aStop reason
		equals: 'cancelled while the image saves: it is not killed, and it quits when its save ends'.
	self assert: (aWorkSession imageController identity isAliveIn: aProcessService).
	^ aStop
]

{ #category : 'examples' }
GtLWorkbenchResilienceExamples >> controlChannelEvaluatesThroughTheLoopbackControlServer [
	"The control channel connects to 127.0.0.1, where the agent image's PharoLink server listens: here a server of this image stands for it."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-4.2 the workbench''s control channel connects to the PharoLink server of the agent image on 127.0.0.1, the only interface it listens on'>
	| aServer aChannel aResult |
	aServer := GtLLoopbackPharoLinkServer new
			listenPort: 0;
			yourself.
	[ aServer start.
	aChannel := GtLPharoLinkControlChannel new
			port: aServer listenPort;
			yourself.
	[ aChannel connect.
	aResult := aChannel evaluate: '3 + 4' ] ensure: [ aChannel close ] ]
		ensure: [ aServer stop ].
	self assert: aResult isSuccess.
	self assert: aResult value equals: 7.
	^ aResult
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
	aWorkSession system host processes crash: aWorkSession imageController identity.
	aWorkSession workbench monitor probeAll.
	self assert: aWorkSession latestProbe crash notNil.
	self assert: aWorkSession imageController controlChannel isNil.
	self assert: aChannel isConnected not.
	^ aWorkSession latestProbe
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
	aWorkSession system host processes crash: aWorkSession imageController identity.
	aWorkSession workbench monitor probeAll.
	aWorkSession workbench monitor probeAll.
	aReason := 'the image ended while no operation stopped it: Error: Not enough space for external objects, set a larger size at startup! (PharoDebug.log)'.
	self
		assert: aWorkSession status state
		equals: GtLWorkSessionState imageDownAgentAlive.
	self
		assert: aWorkSession status reason
		equals: aReason , '; the agent run is alive'.
	theCrashLines := aWorkSession journal lines
			select: [ :each | (each at: 'event') = 'crash' ].
	self assert: theCrashLines size equals: 1.
	self assert: ((theCrashLines first at: 'data') at: 'summary') equals: aReason.
	^ aWorkSession latestProbe crash
]

{ #category : 'examples' }
GtLWorkbenchResilienceExamples >> detachedProcessInheritsNoDescriptorOfTheWorkbenchImage [
	"A detached process, as an agent image is started, gets only stdin, stdout and stderr: none of the workbench image's sockets and files. The process here is ls of its own /dev/fd, which itself opens one or two descriptors to list them; it runs for real."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-11 an agent image inherits none of the workbench image''s open descriptors'>
	| aLog aCommand theDescriptors |
	Smalltalk os isWindows ifTrue: [ ^ nil ].
	aLog := FileReference newTempFilePrefix: 'gtl-descriptors-' suffix: '.txt'.
	aCommand := (GtLCommand executable: '/bin/ls' arguments: #('/dev/fd'))
			logFile: aLog;
			yourself.
	[ GtLHost current processes spawnDetached: aCommand.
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
	self assert: aWorkSession latestProbe pulse notNil.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchResilienceExamples >> imageThatQuitsByItselfIsNotACrash [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.1.3 an image that quits by itself (its window''s Quit, or the agent''s snapshot:andQuit:) wrote quitting into its status file: its row says it quit by itself, and the journal gets a quitByItself line, not a crash'>
	| aWorkSession aStatus theEvents |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aStatus := GtLStartupStatus readFromDirectory: aWorkSession directory.
	aStatus
		beQuitting;
		writeToDirectory: aWorkSession directory.
	aWorkSession system host processes crash: aWorkSession imageController identity.
	aWorkSession workbench monitor probeAll.
	aWorkSession workbench monitor probeAll.
	self
		assert: aWorkSession status reason
		equals: 'the image quit by itself; the agent run is alive'.
	theEvents := aWorkSession journal lines collect: [ :each | each at: 'event' ].
	self assert: (theEvents includes: 'crash') not.
	self
		assert: (theEvents select: [ :each | each = 'quitByItself' ]) size
		equals: 1.
	^ aWorkSession latestProbe crash
]

{ #category : 'examples - interrupt' }
GtLWorkbenchResilienceExamples >> interruptOfAnUnresponsiveImageShowsTheSuspendedProcess [
	"Stop and Kill lose the image's in-memory state; an interrupt keeps it and makes the image answer again. The wait uses real time here: the watchdog answers from its own process, as the image's does."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.1.2 interrupt of an unresponsive image shows the suspended process'>
	| aWorkSession aWatchdog anOperation |
	aWorkSession := self busyImageIsUnresponsiveWithWhatKeepsItBusy.
	self assert: (aWorkSession status allows: #interruptImage).
	aWorkSession system poller: GtLConditionPoller new.
	aWatchdog := self watchdogAnsweringTheInterruptOf: aWorkSession.
	anOperation := [ aWorkSession interruptImage ]
			ensure: [ GtLProcessTerminator terminate: aWatchdog ].
	self assert: anOperation isDone.
	self
		assert: aWorkSession interruptedProcess summaryText
		equals: 'suspended agent busy loop at priority 70'.
	self
		assert: aWorkSession interruptedProcess frames
		equals: (self busyLoopProcess at: 'frames').
	^ aWorkSession
]

{ #category : 'fixtures' }
GtLWorkbenchResilienceExamples >> isLocked: aWorkSession [
	"Whether another process holds the work session's lock, as the monitor's skip of a busy work session sees it."

	^ aWorkSession critical: [ false ] ifLocked: [ true ]
]

{ #category : 'examples - ports' }
GtLWorkbenchResilienceExamples >> portHeldByAProcessThatNeverAcceptsIsAConflictAtEveryProbe [
	"A listener whose backlog is full refuses a connect as a free port does, so a connect probe made the row flap between Conflict and Stopped."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.1.6 port held by a process that never accepts is a conflict at every probe'>
	| aWorkSession theStates |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aWorkSession system host processes holdPortWithoutAccepting: 8300.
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
	aNow := aWorkSession system now.
	aWrittenAt := aNow - aSilence.
	^ GtLImagePulse
		vmSessionId: (GtLStartupStatus readFromDirectory: aWorkSession directory)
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
				writtenAt: aWorkSession system now - 1 hour
				levels: OrderedDictionary new)
		for: aWorkSession.
	aWorkSession workbench monitor probe: aWorkSession.
	self assert: aWorkSession status state equals: GtLWorkSessionState running.
	self assert: aWorkSession latestProbe pulse isNil.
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
	aWorkSession system host processes shortOutputs at: 'stat=,%cpu=' put: aPsLine.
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
	aWorkSession system host processes imageBehavior: #exitsAtOnce.
	aStart := aWorkSession submitOperation: #startImage.
	self assert: aStart isFailed.
	self
		assert: aStart reason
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
	aWorkSession system host processes imageBehavior: #restoresABlockedEvaluation.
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
	anAction := aWorkSession menuItems detect: [ :each | each kind key = #stopImage ].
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
	"An image that stops answering only on its channel (a deadlock in PharoLink) still looks Running: the first Stop promises a save and fails; the second must not promise it again."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.1.2 stop whose save timed out quits without saving the next time'>
	| aWorkSession aFirstStop aSecondStop |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	(aWorkSession system host processes processes
		detect: [ :each | each identity isSameProcessAs: aWorkSession imageController identity ])
		beHanging.
	aFirstStop := (aWorkSession menuItems
			detect: [ :each | each kind key = #stopImage ]) plan.
	self assert: aFirstStop steps first label equals: 'Save and quit image'.
	self assert: (aWorkSession submit: aFirstStop) isFailed.
	aSecondStop := (aWorkSession menuItems
			detect: [ :each | each kind key = #stopImage ]) plan.
	self
		assert: (aSecondStop steps first label beginsWith: 'Quit image (cannot save: ').
	self assert: (aWorkSession submit: aSecondStop) isDone.
	^ aSecondStop
]

{ #category : 'fixtures' }
GtLWorkbenchResilienceExamples >> stopsWithinThreeSeconds: aMonitor [
	"Stops aMonitor in a process of its own, whose errors the scheduler records, and answers whether the stop ended within 3 s. A stop that did not is ended through the guard, so the example goes on."

	| aStopper anEnded |
	anEnded := Semaphore new.
	aStopper := (aMonitor system scheduler
			newProcessFor: [ aMonitor stop.
				anEnded signal ]
			named: 'GtL example monitor stop')
			priority: Processor activePriority;
			yourself.
	aStopper resume.
	(anEnded waitTimeoutMilliseconds: 3000) ifFalse: [ ^ true ].
	GtLProcessTerminator terminate: aStopper.
	^ false
]

{ #category : 'examples - restored processes' }
GtLWorkbenchResilienceExamples >> suspendedRestoredProcessesAreHeldForResumeOrTerminate [
	"The request that its snapshot brought back keeps running until the user suspends it from the Lifecycle menu; it is then held: Resume lets it run again, Terminate ends it. With nothing left running, the action says why it is refused."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.1.10 suspended restored processes are held for resume or terminate'>
	<gtLRequirement: 'agent-workbench/request-15.8 the Processes view enables Resume and Terminate only while a process is held'>
	| aWorkSession anAction anOperation |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aWorkSession system host processes imageBehavior: #restoresABlockedEvaluation.
	self assert: aWorkSession startImage isDone.
	aWorkSession workbench monitor probe: aWorkSession.
	anAction := aWorkSession lifecycleMenuItems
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
		assert: (anOperation plan steps collect: [ :each | each action class jsonType ]) asArray
		equals: #('image.evaluate' 'session.readStartupStatus').
	self
		assert: (anOperation steps first outputs at: 'value')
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
	self assert: aWorkSession resumeHeldProcesses isDone.
	self
		assert: ((aWorkSession restoredProcessesIn: 'running')
				collect: [ :each | each at: 'name' ]) asArray
		equals: #('agent request').
	self assert: aWorkSession hasHeldProcesses not.
	self assert: aWorkSession suspendRestoredProcesses isDone.
	self assert: aWorkSession terminateHeldProcesses isDone.
	self
		assert: (aWorkSession processRows collect: [ :each | each key ]) asArray
		equals: #('restored, terminated').
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchResilienceExamples >> theInterruptedProcessIsResumedThroughTheWatchdog [
	"A process the watchdog interrupted is held for the user once the image answers again: Resume is an operation of the work session, one image.evaluate step that asks the image's watchdog to resume it, then the startup status is read again; once the image holds nothing, Resume is refused."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.1.10 agent-workbench/request-15.8 Resume and Terminate of the held processes are operations of the work session: an image.evaluate step on the image''s startup, then the startup status is read again'>
	| aWorkSession aReport anOperation aRefused |
	aWorkSession := self interruptOfAnUnresponsiveImageShowsTheSuspendedProcess.
	aReport := aWorkSession directory / GtLInterruptedProcess fileName.
	self assert: aReport exists.
	self assert: aWorkSession hasHeldProcesses.
	self
		write: (self
				pulseOf: aWorkSession
				writtenAgo: 1 second
				levelsAgo: 1 second)
		for: aWorkSession.
	aWorkSession workbench monitor probe: aWorkSession.
	self assert: aWorkSession imageController controlChannel isVerified.
	aWorkSession system host processes
		answer: [ :aSource | 
			aReport ensureDelete.
			'resumed agent busy loop' ]
		toEvaluationsIncluding: 'watchdog resumeInterrupted'.
	anOperation := aWorkSession resumeHeldProcesses.
	self assert: anOperation isDone description: [ anOperation summary ].
	self
		assert: (anOperation plan steps collect: [ :each | each label ]) asArray
		equals: #('Resume the interrupted process' 'Read the startup status again').
	self
		assert: (anOperation steps first outputs at: 'value')
		equals: 'resumed agent busy loop'.
	self assert: aWorkSession hasHeldProcesses not.
	aRefused := aWorkSession resumeHeldProcesses.
	self assert: aRefused isRefused.
	^ anOperation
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
	^ self
		watchdogAnsweringTheInterruptOf: aWorkSession
		reporting: self busyLoopProcess
]

{ #category : 'private' }
GtLWorkbenchResilienceExamples >> watchdogAnsweringTheInterruptOf: aWorkSession reporting: aProcessDescription [
	"As the image's watchdog does: it reads the request of its VM session and reports the busy process it suspended."

	| aRequestFile |
	aRequestFile := aWorkSession directory
			/ GtLImageWatchdog interruptRequestFileName.
	^ [ [ self waitForFile: aRequestFile.
	aRequestFile exists
		ifTrue: [ | anId |
			anId := (GtLCanonicalJson readFile: aRequestFile) at: 'vmSessionId'.
			aRequestFile ensureDelete.
			(GtLInterruptedProcess
				description: aProcessDescription
				at: DateAndTime now
				vmSessionId: anId) writeToDirectory: aWorkSession directory ] ]
		on: Error
		do: [ :anError | anError return: nil ] ]
		forkAt: Processor activePriority + 1
		named: 'GtL example watchdog'
]

{ #category : 'fixtures' }
GtLWorkbenchResilienceExamples >> workSessionWhoseProbeIsHeldInItsLock [
	"A probe of a work session whose image was started again outside adopts the new image under the work session's lock, and the close of the old channel holds the probe there (GtLHoldingControlChannel). The probe runs in its own process, whose errors are recorded (GtLErrorRecordingScheduler)."

	| aWorkSession aProcessService aChannel |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aProcessService := aWorkSession system host processes.
	aProcessService crash: aWorkSession imageController identity.
	aProcessService spawnDetached: aWorkSession imageController imageCommand.
	aChannel := GtLHoldingControlChannel new
			setProcesses: aProcessService;
			yourself.
	aWorkSession imageController replaceChannelWith: aChannel.
	aWorkSession system scheduler: GtLErrorRecordingScheduler new.
	aWorkSession workbench monitor probeInBackground: aWorkSession.
	self assert: (aChannel closeEntered waitTimeoutMilliseconds: 3000) not.
	self assert: (self isLocked: aWorkSession).
	^ aWorkSession
]

{ #category : 'helpers' }
GtLWorkbenchResilienceExamples >> write: aPulse for: aWorkSession [
	"As the image's watchdog does: pulse.json in the session folder."

	aPulse writeToDirectory: aWorkSession directory.
	^ aPulse
]
