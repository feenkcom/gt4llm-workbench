"
I am the examples of a workbench's activation and its lease: the startup scan and the monitor, one manager per root, a stale lease taken over and a lost one that stops admitting, and what quitting the manager does to its work sessions. A session image activates no workbench.
"
Class {
	#name : 'GtLWorkbenchActivationExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
}

{ #category : 'examples' }
GtLWorkbenchActivationExamples >> aHomeCardOfAnEarlierVersionKeepsWorkingAfterACodeLoad [
	"A world saved with the home keeps its card across a code load: the card of the earlier version has the slots the load added empty and is still subscribed with the selectors of that version. A change of the work sessions still updates it; a work session change, whose selector the elements no longer use, makes it stop following the workbench instead of failing, and it still listens to the activations, so the next start rebinds it. A row of the earlier version updates too."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.16 a failing subscriber never makes the monitor apply a hook record again'>
	| aWorkSession aWorkbench anActivations aCard aRow |
	aWorkSession := GtLWorkbenchExamples new workSessionWithConversation.
	aWorkbench := aWorkSession workbench.
	anActivations := Announcer new.
	aCard := GtLWorkbenchHomeCardElement new
			listenToActivationsOf: anActivations;
			workbench: aWorkbench.
	aWorkbench announcer unsubscribe: aCard.
	aWorkbench announcer weak
		when: GtLWorkbenchSessionsChanged
			send: #onSessionsChanged:
			to: aCard;
		when: GtLWorkSessionChanged
			send: #onWorkSessionChanged:
			to: aCard.
	aCard instVarNamed: #pendingMutex put: nil.
	aRow := GtLWorkSessionRowElement new workSession: aWorkSession.
	aRow instVarNamed: #pendingMutex put: nil.
	aWorkbench announcer
		announce: (GtLWorkbenchSessionsChanged new workbench: aWorkbench).
	self assert: aCard hasPendingUpdate.
	aWorkSession announceAspect: #status.
	self assert: aRow hasPendingUpdate.
	self
		assert: (aWorkbench announcer subscriptions subscriptions
				noneSatisfy: [ :each | each subscriber == aCard ]).
	self
		assert: (anActivations subscriptions subscriptions
				anySatisfy: [ :each | each subscriber == aCard ]).
	^ aCard
]

{ #category : 'examples' }
GtLWorkbenchActivationExamples >> aHomeCardOutsideAWorldRebindsAtOnce [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-11.1 agent-workbench/rule-13 a home card that no world shows, kept by a saved image, rebinds to the activated workbench at once, so it never shows the workbench of an earlier start when it is shown again'>
	| aSavedWorkbench anActivatedWorkbench anAnnouncer aCard |
	aSavedWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	anActivatedWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	anAnnouncer := Announcer new.
	aCard := GtLWorkbenchHomeCardElement new
			listenToActivationsOf: anAnnouncer;
			workbench: aSavedWorkbench.
	self assert: aCard isAttachedToSceneGraph not.
	anAnnouncer announce: (GtLWorkbenchActivated workbench: anActivatedWorkbench).
	self assert: aCard workbench == anActivatedWorkbench.
	self assert: (aCard query // #newSession) all size equals: 1.
	^ aCard
]

{ #category : 'examples' }
GtLWorkbenchActivationExamples >> existingInstallationKnowsItIsASessionImage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-11.3 agent-workbench/client-1.5 the manager starts a session image with a marker naming its descriptor; an image of an existing installation outside the session folder does not manage sessions'>
	| aWorkSession aCommand aPath anExisting anActivation |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aCommand := aWorkSession imageCommand.
	aPath := aCommand environment at: GtLWorkSessionDescriptor markerVariable.
	self
		assert: aPath
		equals: (aWorkSession directory / GtLWorkSessionDescriptor fileName) fullName.
	anExisting := (aWorkSession workbench layout root parent / 'images'
			/ 'gt-dev042') ensureCreateDirectory.
	anActivation := GtLWorkbenchActivation
			workbench: aWorkSession workbench
			imageDirectory: anExisting.
	anActivation
		environmentVariables: (Dictionary new
				at: GtLWorkSessionDescriptor markerVariable put: aPath;
				yourself).
	self assert: anActivation shouldManageSessions not.
	anActivation environmentVariables: Dictionary new.
	self assert: anActivation shouldManageSessions.
	^ anActivation
]

{ #category : 'examples - lease' }
GtLWorkbenchActivationExamples >> lostLeaseStopsAdmitting [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-3 a manager that lost its lease (another manager took it while this one slept) refuses operations at once, before its next probe; it stops writing at once too: writes read the lease, not the state of the last probe'>
	| aWorkSession aWorkbench aStart |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aWorkbench := aWorkSession workbench.
	self assert: aWorkbench lease acquire.
	(GtLAtomicFile on: aWorkbench layout leaseFile)
		writeJson: (OrderedDictionary new
				at: 'holderId' put: 'another-manager';
				at: 'imageDirectory' put: '/elsewhere';
				at: 'heartbeat' put: aWorkbench environment now printString;
				yourself).
	self assert: aWorkbench lease state equals: #held.
	self assert: aWorkbench mayWrite not.
	aStart := aWorkSession startImage.
	self assert: aStart isRefused.
	self
		assert: (aStart summary includesSubstring: 'another GT image manages these sessions').
	self assert: aWorkbench isReadOnly.
	self assert: aWorkbench lease state equals: #heldByAnother.
	^ aStart
]

{ #category : 'examples - activation' }
GtLWorkbenchActivationExamples >> managerStartUpScansAndStartsTheMonitor [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-11.1 on startup the manager rebuilds the list from the descriptors and reconnects in the background'>
	| aWorkSession anActivation aWorkbench |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkbench := GtLWorkbench
			root: aWorkSession workbench layout root
			environment: aWorkSession environment.
	anActivation := GtLWorkbenchActivation
			workbench: aWorkbench
			imageDirectory: aWorkbench layout root parent / 'manager-image'.
	[ self assert: anActivation startUp.
	self assert: aWorkbench monitor isRunning.
	self
		assert: (aWorkbench workSessions collect: [ :each | each name ]) asArray
		equals: {aWorkSession name}.
	self
		assert: ((GtLWaiter new
				pollInterval: 20 milliSeconds;
				yourself)
				waitUntil: [ (aWorkbench workSessionNamed: aWorkSession name) status state
						= GtLWorkSessionState running ]
				timeout: 3 seconds) ] ensure: [ aWorkbench monitor stop ].
	self
		assert: (aWorkbench workSessionNamed: aWorkSession name) controlChannel isVerified.
	^ anActivation
]

{ #category : 'examples - activation' }
GtLWorkbenchActivationExamples >> quitLeavesWorkSessionsRunning [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-11.2 default shutdown policy: leave work sessions running (adopted at the next start)'>
	| aWorkSession anActivation |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	anActivation := GtLWorkbenchActivation
			workbench: aWorkSession workbench
			imageDirectory: aWorkSession workbench layout root parent / 'manager-image'.
	self assert: anActivation shutDown isEmpty.
	self assert: aWorkSession status state equals: GtLWorkSessionState running.
	self
		assert: (aWorkSession environment processRunner processesOfKind: #image) size
		equals: 1.
	^ anActivation
]

{ #category : 'examples - activation' }
GtLWorkbenchActivationExamples >> quitReleasesTheLease [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-3 agent-workbench/client-11.2 quitting releases the lease, so the next manager acquires it at once'>
	| aWorkbench anActivation |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	self assert: aWorkbench lease acquire.
	self assert: aWorkbench layout leaseFile exists.
	anActivation := GtLWorkbenchActivation
			workbench: aWorkbench
			imageDirectory: aWorkbench layout root parent / 'manager-image'.
	self assert: anActivation shutDown isEmpty.
	self assert: aWorkbench layout leaseFile exists not.
	self
		assert: (GtLWorkbench root: aWorkbench layout root environment: aWorkbench environment)
				lease acquire.
	^ anActivation
]

{ #category : 'examples - activation' }
GtLWorkbenchActivationExamples >> quitWithOneShotOverrideStopsWorkSessions [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-11.2 the one-shot "stop all at next quit" stops agents and images, answers what is left (nothing), then is used up'>
	| aWorkSession anActivation aWorkbench theLeft |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkbench := aWorkSession workbench.
	aWorkbench settings stopAllAtNextQuit: true.
	anActivation := GtLWorkbenchActivation
			workbench: aWorkbench
			imageDirectory: aWorkbench layout root parent / 'manager-image'.
	theLeft := anActivation shutDown.
	self assert: theLeft isEmpty.
	self
		assert: (aWorkSession environment processRunner processesOfKind: #image) isEmpty.
	self
		assert: (aWorkSession environment processRunner processesOfKind: #agent) isEmpty.
	self assert: aWorkSession status state equals: GtLWorkSessionState stopped.
	self assert: aWorkbench settings stopAllAtNextQuit not.
	self
		assert: ((GtLAtomicFile on: aWorkbench layout settingsFile) readJson
				at: 'stopAllAtNextQuit') not.
	^ theLeft
]

{ #category : 'examples - gates' }
GtLWorkbenchActivationExamples >> readOnlyManagerNeverReTitlesTheHolderImage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-3 only the lease holder changes things; a read-only manager neither renames a work session nor re-marks the worlds of the holder''s image'>
	| aSecond aScanned aChannel anAnswer |
	aSecond := GtLWorkbenchExamples new secondManagerOnTheSameRootIsReadOnly.
	aScanned := aSecond workSessions first.
	aSecond monitor probe: aScanned.
	aChannel := aScanned controlChannel.
	self assert: (aChannel notNil and: [ aChannel isVerified ]).
	anAnswer := aScanned rename: 'Renamed by the reader'.
	aSecond monitor probe: aScanned.
	self assert: anAnswer equals: aSecond lease readOnlyReason.
	self assert: aScanned title equals: 'Fix the debugger'.
	self
		assert: (aChannel evaluations
				noneSatisfy: [ :each | each includesSubstring: 'GtLWorldMarking' ]).
	^ aScanned
]

{ #category : 'work sessions' }
GtLWorkbenchActivationExamples >> restartedManagerAdoptsRunningImage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-13 the list is built from the descriptor files; a running image is adopted after a manager restart; started by is persisted: an image this workbench started reads Running after a manager restart, not Running (adopted)'>
	| aWorkSession aSecondWorkbench aScanned |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aSecondWorkbench := GtLWorkbench
			root: aWorkSession workbench layout root
			environment: aWorkSession environment.
	aSecondWorkbench refresh.
	aScanned := aSecondWorkbench workSessionNamed: aWorkSession name.
	self assert: aScanned title equals: 'Fix the debugger'.
	self assert: aScanned spec jsonString equals: aWorkSession spec jsonString.
	self assert: (aScanned imageIdentity isSameAs: aWorkSession imageIdentity).
	self assert: aScanned imageProcess isStartedOutside not.
	self assert: aScanned status state equals: GtLWorkSessionState running.
	self assert: aScanned status agentState equals: #working.
	self assert: aScanned controlChannel isVerified.
	^ aScanned
]

{ #category : 'examples - gates' }
GtLWorkbenchActivationExamples >> secondManagerOnAHeldRootRefusesToActivate [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-3 one manager per root; a second manager on a root whose lease a live manager holds refuses to activate, with the reason: it scans nothing and starts no monitor, and the holder keeps writing'>
	| aWorkSession aFirst aSecond isMonitoring |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aFirst := aWorkSession workbench.
	self assert: aFirst lease acquire.
	aSecond := GtLWorkbench
			root: aFirst layout root
			environment: (aFirst environment copy
					vmSessionId: 'vm-second';
					yourself).
	aSecond activate.
	isMonitoring := aSecond monitor isRunning.
	aSecond monitor stop.
	self assert: isMonitoring not.
	self assert: aSecond workSessions isEmpty.
	self
		assert: (aSecond monitor errors
				anySatisfy: [ :each | 
					each asString
						includesSubstring: 'not activated: another GT image manages these sessions' ]).
	self assert: aFirst mayWrite.
	^ aSecond
]

{ #category : 'examples - activation' }
GtLWorkbenchActivationExamples >> sessionImageDoesNotManageSessions [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-11.3 a session or worker image does not manage sessions unless its spec says so'>
	| aWorkSession anActivation |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	anActivation := GtLWorkbenchActivation
			workbench: (GtLWorkbench
					root: aWorkSession workbench layout root
					environment: aWorkSession environment)
			imageDirectory: aWorkSession installation directory.
	self assert: anActivation shouldManageSessions not.
	self assert: anActivation startUp not.
	self assert: anActivation workbench monitor isRunning not.
	self assert: anActivation workbench workSessions isEmpty.
	^ anActivation
]

{ #category : 'examples - activation' }
GtLWorkbenchActivationExamples >> staleLeaseIsTakenOver [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-3 a lease whose heartbeat is stale is taken over; the old holder is read-only from its next renewal'>
	| aFirst aSecond |
	aFirst := GtLWorkbenchExamples new memoryWorkbench.
	self assert: aFirst lease acquire.
	aSecond := GtLWorkbench
			root: aFirst layout root
			environment: aFirst environment.
	self assert: aSecond lease acquire not.
	aFirst environment clock advance: aFirst lease staleAfter + 1 second.
	self assert: aSecond lease acquire.
	self assert: aSecond isReadOnly not.
	aFirst lease renew.
	self assert: aFirst isReadOnly.
	^ aSecond lease
]

{ #category : 'examples' }
GtLWorkbenchActivationExamples >> startUpErrorIsNotedInTheMonitorErrors [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-9.1 agent-workbench/rule-5 an error of the startup activation never stops the image and is never swallowed: it is noted in the monitor''s errors'>
	| aFileSystem aWorkbench anActivation |
	aFileSystem := FileSystem memory.
	aFileSystem / 'workbench'
		writeStreamDo: [ :aStream | aStream nextPutAll: 'a file, not a folder' ].
	aWorkbench := GtLWorkbench
			root: aFileSystem / 'workbench'
			environment: (GtLWorkbenchExamples new fakeEnvironmentWithHome: (aFileSystem / 'home') ensureCreateDirectory).
	anActivation := GtLWorkbenchActivation
			workbench: aWorkbench
			imageDirectory: aFileSystem / 'manager-image'.
	anActivation environmentVariables: Dictionary new.
	[ self assert: anActivation startUpNotingErrors not ]
		ensure: [ aWorkbench monitor stop ].
	self
		assert: (aWorkbench monitor errors
				anySatisfy: [ :each | each value beginsWith: 'startup: ' ]).
	^ aWorkbench monitor errors
]
