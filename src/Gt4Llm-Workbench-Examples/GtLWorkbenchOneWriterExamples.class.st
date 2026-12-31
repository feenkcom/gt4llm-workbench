"
I test that one workbench image at a time, the holder of the root's lease ({{gtClass:GtLWorkbenchLease}}), writes under a root.

I also test that a write of `session.json` never drops what another writer persisted.

The examples cover:
- the holder renews the lease in its own process, also while the monitor does not tick ({{gtMethod:GtLWorkbenchOneWriterExamples>>#leaseIsRenewedInItsOwnProcessWhileTheMonitorDoesNotTick}})
- a renewal never removes the lock, so a newcomer cannot take it meanwhile, and a renewal the system refuses keeps the lease and is noted ({{gtMethod:GtLWorkbenchOneWriterExamples>>#aRenewalTheSystemRefusesKeepsTheLeaseAndIsNoted}})
- taking the lease writes one leaseTaken line, which names the stale holder it took over, and two workbench images that take over one stale lock at once leave one holder ({{gtMethod:GtLWorkbenchOneWriterExamples>>#takingOverAStaleLeaseNamesItsPreviousHolder}})
- a copy of a workbench image starts inactive and never renews the original's lease, and a stale workbench object of the same VM session does not hold it ({{gtMethod:GtLWorkbenchOneWriterExamples>>#copiedWorkbenchImageIsInactiveAndNeverRenewsTheLease}})
- every entry point activates through one gate
- a read-only workbench image writes no session file, and a write the lease refuses stops its operation at once, abandoned with the reason ({{gtMethod:GtLWorkbenchOneWriterExamples>>#aWriteTheLeaseRefusesStopsTheOperation}})
- a stale row's write of `session.json` merges per key ({{gtClass:GtLPersistedMerge}}), so it keeps the run end, the run keys and the conversations another writer persisted ({{gtMethod:GtLWorkbenchOneWriterExamples>>#staleRowWriteKeepsTheRunEndAnotherWriterPersisted}})
- the agent image confirms its identity in its status file only

{{gtExample:GtLWorkbenchOneWriterExamples>>#aWriteTheLeaseRefusesStopsTheOperation|codeExpanded=false|previewExpanded=true|previewHeight=200}}
"
Class {
	#name : 'GtLWorkbenchOneWriterExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Model',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Model'
}

{ #category : 'examples' }
GtLWorkbenchOneWriterExamples >> aHolderRenewingItsLockNeverLetsANewcomerCreateIt [
	"A workbench image that starts while the holder renews its lock finds the lock in place: the renewal never removes the file, so the newcomer cannot create it and the holder keeps it."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-3 the holder''s renewal keeps the lock in place; only a takeover renames it away'>
	| aFile aMine aRenewed aHolder aNewcomer theAnswers |
	aFile := FileSystem memory root / 'lease.lock'.
	aMine := OrderedDictionary new
			at: 'holderId' put: 'holder';
			at: 'heartbeat' put: 'first';
			yourself.
	aRenewed := aMine copy
			at: 'heartbeat' put: 'second';
			yourself.
	(GtLLockFile on: aFile) createWith: aMine.
	theAnswers := Dictionary new.
	aNewcomer := [ theAnswers
			at: 'newcomer'
			put: ((GtLLockFile on: aFile)
					createWith: (OrderedDictionary new
							at: 'holderId' put: 'newcomer';
							yourself)) ].
	aHolder := (GtLRacingLockFile on: aFile)
			rival: aNewcomer;
			yourself.
	theAnswers at: 'holder' put: (aHolder renew: aMine with: aRenewed).
	self assert: (theAnswers at: 'newcomer') not.
	self assert: (theAnswers at: 'holder').
	self assert: (GtLLockFile on: aFile) contents equals: aRenewed.
	^ theAnswers
]

{ #category : 'lease tenure' }
GtLWorkbenchOneWriterExamples >> aLockAnotherImageReleasedIsTakenInANewTenure [
	"vm2 took the lease while this image's renewal stalled, and quit: lease.lock is gone. The next renewal creates it again without the monitor ever noting vm2, so it takes the lease in a new tenure, and a Rename shown before vm2 ran is stale."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.3 a plan made before another image held the lease is stale once this image holds it again, however the workbench took it again'>
	| aRename |
	aRename := self
			renameShownBefore: [ :aWorkbench | 
				self writeTheLockOfAnotherImageIn: aWorkbench.
				aWorkbench layout leaseFile delete.
				aWorkbench lease renew ].
	self assertIsStale: aRename.
	^ aRename
]

{ #category : 'lease tenure' }
GtLWorkbenchOneWriterExamples >> aLockThatVanishedWhileHeldIsNotedEachTime [
	"lease.lock is removed twice while this image holds the lease, by a person or a tool. Each renewal creates it again, which takes the lease in a new tenure, and each time the monitor's errors say so: that is why a Rename shown before is stale."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.3 a lease.lock that vanished while this image held the lease is taken again in a new tenure, and the monitor errors note each time'>
	| theTenures theNotes aRename |
	theTenures := OrderedCollection new.
	aRename := self
			renameShownBefore: [ :aWorkbench | 
				theTenures add: aWorkbench operationEnvironment ids tenure.
				2
					timesRepeat: [ aWorkbench layout leaseFile delete.
						aWorkbench lease renew.
						self assert: aWorkbench lease state equals: #held.
						theTenures add: aWorkbench operationEnvironment ids tenure ].
				theNotes := aWorkbench monitor errors
						select: [ :each | each value = GtLWorkbenchLease vanishedLockText ] ].
	self assert: theTenures asSet size equals: 3.
	self assert: theNotes size equals: 2.
	self
		assert: GtLWorkbenchLease vanishedLockText
		equals: 'lease.lock vanished while this image held the lease; taken again'.
	self assertIsStale: aRename.
	^ aRename
]

{ #category : 'lease tenure' }
GtLWorkbenchOneWriterExamples >> aReactivationTakesTheLeaseInANewTenure [
	"The workbench is deactivated and activated again: meanwhile vm2 held the lease. Whether vm2 released it (the activation creates the lock) or left it stale (the activation takes it over), the activation takes the lease in a new tenure, and a Rename shown before is stale."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.3 a plan made before another image held the lease is stale once this image holds it again, however the workbench took it again'>
	| aReleased aStale |
	aReleased := self
			renameShownBefore: [ :aWorkbench | 
				aWorkbench deactivateBecause: 'an example'.
				self writeTheLockOfAnotherImageIn: aWorkbench.
				aWorkbench layout leaseFile delete.
				aWorkbench liftDeactivation.
				self assert: aWorkbench lease acquire ].
	self assertIsStale: aReleased.
	aStale := self
			renameShownBefore: [ :aWorkbench | 
				aWorkbench deactivateBecause: 'an example'.
				self writeTheLockOfAnotherImageIn: aWorkbench.
				aWorkbench system clock advance: aWorkbench lease staleAfter + 1 second.
				aWorkbench liftDeactivation.
				self assert: aWorkbench lease acquire ].
	self assertIsStale: aStale.
	^ aStale
]

{ #category : 'lease tenure' }
GtLWorkbenchOneWriterExamples >> aRenewalOfItsOwnLockKeepsTheTenure [
	"The renewal renames this image's own lock over lease.lock once per monitor period, and the monitor notes this image again in each cycle: the tenure goes on, and a Rename shown before them is done."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.3 a plan made while this image held the lease without interruption is not stale by its tenure'>
	| aTenure aRename |
	aRename := self
			renameShownBefore: [ :aWorkbench | 
				aTenure := aWorkbench operationEnvironment ids tenure.
				aWorkbench lease renew.
				aWorkbench noteLease.
				aWorkbench lease renew.
				aWorkbench noteLease.
				self assert: aWorkbench operationEnvironment ids tenure equals: aTenure ].
	self assert: aRename isDone description: [ aRename summary ].
	self assert: aRename workSession title equals: 'Shown before'.
	^ aRename
]

{ #category : 'examples' }
GtLWorkbenchOneWriterExamples >> aRenewalTheSystemRefusesKeepsTheLeaseAndIsNoted [
	"The holder's renewal that the system refused to write (here lease.lock is locked against changes) keeps the lease: the file still names this image, so the image stays the one writer, notes the failure in the monitor's errors, and renews again at the next period. Only a lock that names another holder makes this image read-only. On the real disk, where the system can lock a file."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-3 a renewal of the lease that the system refused keeps the lease and is noted; only another holder in lease.lock makes the workbench image read-only'>
	| aFiles aFolder aWorkbench aLease |
	aFiles := GtLAtomicFileExamples new.
	aFolder := aFiles newFolderNamed: 'gtl-lease-renewal'.
	aWorkbench := GtLWorkbench
			root: aFolder / 'workbench'
			system: (GtLWorkbenchExamples new fakeEnvironmentWithHome: FileSystem memory / 'home').
	aLease := aWorkbench lease.
	[ self assert: aLease acquire.
	(aFiles isLockable: aLease file)
		ifTrue: [ aFiles lock: aLease file.
			self assert: aLease acquire.
			self assert: aLease state equals: #held.
			self assert: aWorkbench isReadOnly not.
			self
				assert: (aWorkbench monitor errors
						anySatisfy: [ :each | each printString includesSubstring: 'lease.lock could not be written' ]) ] ]
		ensure: [ aFiles unlock: aLease file.
			aLease release.
			aFolder ensureDeleteAll ].
	^ aLease
]

{ #category : 'lease tenure' }
GtLWorkbenchOneWriterExamples >> aStaleLockTakenOverAfterTheAdmissionSawAnotherHolder [
	"An admission reads lease.lock and finds vm2 there, so this image is a reader; vm2 goes stale and the renewal takes the lock over (noteLeaseTakenFrom: with vm2). The monitor never noted vm2, and the tenure is a new one all the same."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.3 a plan made before another image held the lease is stale once this image holds it again, however the workbench took it again'>
	| aRename |
	aRename := self
			renameShownBefore: [ :aWorkbench | 
				self writeTheLockOfAnotherImageIn: aWorkbench.
				self assert: aWorkbench lease refusalReasonAtAdmission notNil.
				self assert: aWorkbench lease state equals: #heldByAnother.
				aWorkbench system clock advance: aWorkbench lease staleAfter + 1 second.
				aWorkbench lease renew ].
	self assertIsStale: aRename.
	^ aRename
]

{ #category : 'lease tenure' }
GtLWorkbenchOneWriterExamples >> aStaleLockTakenOverByTheRenewalBeginsANewTenure [
	"vm2 took the lease while this image's renewal stalled, then its heartbeat went stale (a sleeping laptop). This image's renewal takes the lock over before the monitor noted vm2: a new tenure, so the Rename shown before vm2 ran is refused, although no operation of vm2 raised the target's epoch."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.3 a plan made before another image held the lease is stale once this image holds it again, however the workbench took it again'>
	| aRename |
	aRename := self
			renameShownBefore: [ :aWorkbench | 
				self writeTheLockOfAnotherImageIn: aWorkbench.
				aWorkbench system clock advance: aWorkbench lease staleAfter + 1 second.
				aWorkbench lease renew ].
	self assertIsStale: aRename.
	^ aRename
]

{ #category : 'examples' }
GtLWorkbenchOneWriterExamples >> aStaleWorkbenchObjectOfTheSameVmSessionDoesNotHoldTheLease [
	"The lease holder is the holder id as well as the VM session: once the monitor of the first object reads the lease the second object took over, the first one's operations no longer hold it, though both run in one VM session, and only the second one's do."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-3 a workbench object whose lease another object of the same VM session took over does not hold the lease: operations run only in the holder'>
	| theWorkbenches aFirst aSecond |
	theWorkbenches := self secondWorkbenchObjectThatTookTheStaleLeaseOver.
	aFirst := theWorkbenches first.
	aSecond := theWorkbenches second.
	aFirst noteLease.
	aSecond noteLease.
	self assert: aFirst operationEnvironment holdsLease not.
	self assert: aSecond operationEnvironment holdsLease.
	self assert: aFirst operationEnvironment lease holderId equals: aSecond lease holderId.
	^ theWorkbenches
]

{ #category : 'examples' }
GtLWorkbenchOneWriterExamples >> aWriteTheLeaseRefusesStopsTheOperation [
	"Another workbench image took the lease while the step ran: its write of session.json is refused, and so is the line of its end: the operation stops at once, without undo, abandoned with why, instead of passing while nothing was persisted."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-3 a write that the lease refuses stops the operation, abandoned with the reason'>
	| aWorkSession anOperation |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	anOperation := GtLExampleStepsPlanner
			submit: #stopAgent
			in: aWorkSession
			steps: [ :theOperation | 
				theOperation
					addStep: 'Write session.json'
					do: [ :aStep | 
						aWorkSession workbench lease beHeldByAnother.
						aWorkSession writeDescriptor ] ].
	self assert: anOperation state equals: #abandoned.
	self
		assert: (anOperation summary
				includesSubstring: 'another GT image manages these work sessions')
		description: [ anOperation summary ].
	^ anOperation
]

{ #category : 'examples' }
GtLWorkbenchOneWriterExamples >> aWriteWithoutTheLeaseFailsAStepAndIsSkippedOutsideOne [
	"Only the lease holder writes session.json. Outside an operation's step, as from the monitor or a view, a write without the lease is skipped and answers the descriptor last read; inside a step it fails the step (GtLWorkSession>>#failStepWithoutTheLease), whose effect is not persisted. The file stays as it is either way."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.15 only the lease holder writes session.json: a refused write fails the operation step that asked for it, and outside a step it is skipped'>
	| aSecond aWorkSession aContents aBase aMessage |
	aSecond := GtLWorkbenchExamples new secondWorkbenchImageOnTheSameRootIsReadOnly.
	aWorkSession := aSecond workSessions first.
	aContents := (aWorkSession fileNamed: 'session.json') contents.
	aBase := aWorkSession descriptorFile descriptor.
	self assert: aWorkSession writeDescriptor == aBase.
	self
		assert: (aWorkSession fileNamed: 'session.json') contents
		equals: aContents.
	aMessage := [ GtLStepTrace new during: [ aWorkSession writeDescriptor ].
		nil ] on: Error do: [ :anError | anError messageText ].
	self
		assert: (aMessage notNil
				and: [ aMessage includesSubstring: 'session.json was not written' ])
		description: [ aMessage printString ].
	self
		assert: (aWorkSession fileNamed: 'session.json') contents
		equals: aContents.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchOneWriterExamples >> agentImageStartupConfirmsItsIdentityInItsStatusFileOnly [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-3 agent-workbench/rule-10 workbench.lock is the workbench image''s file; the agent image confirms its identity and VM session id in its status file only'>
	| anAgentImageExamples aDirectory aRun aStatus |
	anAgentImageExamples := GtLAgentImagePackageExamples new.
	aDirectory := anAgentImageExamples descriptorDirectory.
	(aDirectory / 'image') ensureCreateDirectory.
	aRun := anAgentImageExamples agentImageStartupOn: aDirectory environment: GtLFakeAgentImageEnvironment new.
	aRun runOnce.
	self assert: (aDirectory / 'image' / GtLImageInstallation lockFileName) exists not.
	self assert: (aDirectory / GtLImageInstallation lockFileName) exists not.
	aStatus := GtLStartupStatus readFromDirectory: aDirectory.
	self
		assert: (aStatus identity
				isSameProcessAs: (GtLProcessIdentity pid: 4242 startTime: 'Wed Dec  2 03:30:00 2026')).
	self assert: aStatus identity vmSessionId equals: 'vm-session-1'.
	^ aStatus
]

{ #category : 'lease tenure' }
GtLWorkbenchOneWriterExamples >> assertIsStale: aRename [
	self assert: aRename isRefused.
	self
		assert: aRename reason
		equals: 'the plan is stale: since it was made, this image restarted or took the lease again (another image may have held it meanwhile); show the plan again'.
	self assert: aRename workSession title ~= 'Shown before'
]

{ #category : 'private' }
GtLWorkbenchOneWriterExamples >> contentsOfFilesUnder: aDirectory [
	^ (aDirectory allFiles collect: [ :each | each fullName -> each contents ])
		asDictionary
]

{ #category : 'examples' }
GtLWorkbenchOneWriterExamples >> copiedWorkbenchImageIsInactiveAndNeverRenewsTheLease [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-3 agent-workbench/request-1.12 a copy of a workbench image runs the same objects in another VM session; it never renews the original''s lease and starts read-only'>
	| aWorkSession aWorkbench theFilesBefore aHolderId anActivation |
	aWorkSession := self workSessions createdWorkSession.
	aWorkbench := aWorkSession workbench.
	aWorkbench system vmSessionId: 'vm-of-the-original'.
	self assert: aWorkbench lease acquire.
	aHolderId := aWorkbench lease holderId.
	aWorkbench system vmSessionId: 'vm-of-the-copy'.
	theFilesBefore := self contentsOfFilesUnder: aWorkbench layout root.
	aWorkbench lease renew.
	self assert: aWorkbench lease state equals: #heldByAnother.
	self assert: aWorkbench isReadOnly.
	aWorkbench monitor tick.
	anActivation := GtLWorkbenchActivation
			workbench: aWorkbench
			imageDirectory: aWorkbench layout root parent / 'copied-workbench-image'.
	anActivation
		resetForImageDirectory: aWorkbench layout root parent / 'copied-workbench-image'
		environmentVariables: Dictionary new.
	[ self assert: anActivation startUp ] ensure: [ aWorkbench monitor stop ].
	self assert: aWorkbench lease holderId ~= aHolderId.
	self assert: aWorkbench isReadOnly.
	self assert: aWorkSession stopAgent isRefused.
	self
		assert: (self contentsOfFilesUnder: aWorkbench layout root)
		equals: theFilesBefore.
	^ aWorkbench lease
]

{ #category : 'examples' }
GtLWorkbenchOneWriterExamples >> everyEntryPointActivatesThroughTheGate [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-11.1 agent-workbench/client-11.3 the entry points activate a workbench through one gate (GtLWorkbenchActivation>>activatedWorkbench): a workbench image gets the lease and the monitor, an agent image activates nothing; the workbench MCP tools service port is a setting that is read back'>
	| aWorkSession aWorkbench anAgentImage aWorkbenchImage aReadBack |
	aWorkSession := self workSessions createdWorkSession.
	anAgentImage := GtLWorkbenchActivation
			workbench: (GtLWorkbench
					root: aWorkSession workbench layout root
					system: aWorkSession system)
			imageDirectory: aWorkSession installation directory.
	self assert: anAgentImage activatedWorkbench isNil.
	self assert: anAgentImage workbench monitor isRunning not.
	self assert: anAgentImage workbench lease state equals: #notAcquired.
	aWorkbench := GtLWorkbench
			root: aWorkSession workbench layout root
			system: aWorkSession system.
	aWorkbenchImage := GtLWorkbenchActivation
			workbench: aWorkbench
			imageDirectory: aWorkbench layout root parent / 'workbench-image'.
	[ self assert: aWorkbenchImage activatedWorkbench == aWorkbench.
	self assert: aWorkbench monitor isRunning.
	self assert: aWorkbench lease state equals: #held ]
		ensure: [ aWorkbench monitor stop ].
	aWorkbench settings at: #workbenchMcpToolsPort put: 8490.
	aWorkbench saveSettings.
	aReadBack := GtLWorkbench
			root: aWorkbench layout root
			system: aWorkbench system.
	self assert: aReadBack settings workbenchMcpToolsPort equals: 8490.
	aWorkbench lease release.
	^ aReadBack settings
]

{ #category : 'examples' }
GtLWorkbenchOneWriterExamples >> leaseIsRenewedInItsOwnProcessWhileTheMonitorDoesNotTick [
	"The renewal does not wait for the monitor: with no tick at all, a lease whose heartbeat went old is renewed within a period, by a process above the monitor's priority."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-3 the lease is renewed in its own process, not in the monitor''s tick'>
	| aWorkbench aLease anOld aPriority |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkbench settings at: #monitorPeriod put: 50 milliSeconds.
	aLease := aWorkbench lease.
	self assert: aLease acquire.
	anOld := aLease lock contents copy
			at: 'heartbeat' put: '2000-01-01T00:00:00+00:00';
			yourself.
	GtLCanonicalJson write: anOld toFile: aLease file.
	[ aLease startRenewing.
	aPriority := aLease renewal priority.
	40
		timesRepeat: [ (aLease lock contents at: 'heartbeat') = (anOld at: 'heartbeat')
				ifTrue: [ (Delay forMilliseconds: 25) wait ] ] ]
		ensure: [ aLease stopRenewing ].
	self assert: aWorkbench monitor isRunning not.
	self assert: aPriority > aWorkbench settings backgroundPriority.
	self
		assert: (aLease lock contents at: 'heartbeat')
		equals: (aLease holderContents at: 'heartbeat').
	self assert: aLease isRenewing not.
	^ aLease
]

{ #category : 'examples' }
GtLWorkbenchOneWriterExamples >> loginsWriteNoScriptWhereTheWorkbenchImageMayNotWrite [
	"The Claude and the Codex login write their script under the root, so they ask the write gate first: while another workbench image holds the lease, open signals the read-only refusal and writes nothing, and the Actions menu's login of the workbench agent is disabled with that reason."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-3 only the workbench image that may write under the root writes the login scripts there; elsewhere the login is refused with the read-only reason and the menu item is disabled'>
	| aWorkbench aLogin anAction aCodexRequest aCodexLogin theActions |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkbench terminalApplication: GtLExampleTerminalApplication new.
	aWorkbench changeSettingAt: #claudeSetupTypes to: 'none, bedrock'.
	aWorkbench layout root ensureCreateDirectory.
	self writeTheLockOfAnotherImageIn: aWorkbench.
	self assert: aWorkbench mayWrite not.
	aLogin := aWorkbench workbenchAgent claudeLogin.
	self assert: aLogin refusal equals: aWorkbench readOnlyRefusal.
	self
		assert: ([ aLogin open.
			nil ] on: Error do: [ :anError | anError messageText ])
		equals: aWorkbench readOnlyRefusal.
	self assert: aLogin directory exists not.
	theActions := GtLWorkbenchActionsExamples new.
	anAction := theActions
			menu: (theActions menuOf: aWorkbench from: GtLWorkbenchActionTarget)
			at: #'workbench-log-in-workbench-agent'.
	self assert: (theActions isDisabled: anAction).
	self
		assert: (theActions previewOf: anAction)
		equals: (aWorkbench menuReasonOf: aWorkbench readOnlyRefusal).
	aCodexRequest := GtLWorkbenchCodexExamples new codexRequest.
	aCodexRequest workbench layout root ensureCreateDirectory.
	self writeTheLockOfAnotherImageIn: aCodexRequest workbench.
	aCodexLogin := aCodexRequest agentKind setup
			loginFor: aCodexRequest spec
			in: aCodexRequest workbench.
	self
		assert: aCodexLogin refusal
		equals: aCodexRequest workbench readOnlyRefusal.
	self
		assert: ([ aCodexLogin open.
			nil ] on: Error do: [ :anError | anError messageText ])
		equals: aCodexRequest workbench readOnlyRefusal.
	self assert: aCodexLogin directory exists not.
	self assert: aWorkbench system host processes commands isEmpty.
	^ aLogin
]

{ #category : 'examples' }
GtLWorkbenchOneWriterExamples >> readOnlyWorkbenchImageNeverWritesASessionFile [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-3 a workbench that does not hold the lease writes nothing under the root, its monitor included'>
	| aWorkSession aHolder aReader theFilesBefore |
	aWorkSession := self workSessions createdWorkSession.
	aHolder := aWorkSession workbench.
	self assert: aHolder lease acquire.
	aReader := GtLWorkbench root: aHolder layout root system: aHolder system.
	self assert: aReader lease acquire not.
	aReader catalog scan.
	self assert: aWorkSession stopAgent isDone.
	self
		assert: (aWorkSession launch: (GtLAgentLaunch newConversationWith: 'And now the tests'))
				isDone.
	self workSessions
		writeHookRecord: 'Stop'
		of: aWorkSession
		data: (Dictionary new
				at: 'hook_event_name' put: 'Stop';
				yourself).
	aReader system clock advance: aReader monitor resourcePeriod + 1 second.
	self assert: aHolder lease acquire.
	theFilesBefore := self contentsOfFilesUnder: aHolder layout root.
	aReader monitor probeAll.
	aReader monitor tick.
	aReader refresh.
	aReader saveSettings.
	self
		assert: (self contentsOfFilesUnder: aHolder layout root)
		equals: theFilesBefore.
	self assert: aReader isReadOnly.
	self assert: aWorkSession agent conversations size equals: 2.
	^ aReader
]

{ #category : 'lease tenure' }
GtLWorkbenchOneWriterExamples >> renameShownBefore: aBlock [
	"A stopped work session whose workbench took the lease shows a Rename; aBlock moves the lease as the workbench sees it, and the Rename shown before is submitted. Answers the Rename."

	| aWorkSession aWorkbench aShown |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aWorkbench := aWorkSession workbench.
	self assert: aWorkbench lease acquire.
	aShown := aWorkSession newOperation: #rename with: 'Shown before'.
	aBlock value: aWorkbench.
	aWorkSession submit: aShown.
	aShown isEndSettled
		ifFalse: [ aShown waitWithin: aWorkbench settings stopAllTimeout ].
	^ aShown
]

{ #category : 'fixtures' }
GtLWorkbenchOneWriterExamples >> secondWorkbenchObjectThatTookTheStaleLeaseOver [
	"Two workbench objects of one VM session on one root: the first held the lease, its renewal stalled until the lease went stale, and a second object on the same root took it over. The first still believes it holds the lease."

	| aRequest aFirst aSecond aCreate |
	aRequest := GtLWorkbenchExamples new request.
	aFirst := aRequest workbench.
	self assert: aFirst lease acquire.
	aCreate := aFirst create: aRequest.
	self assert: aCreate isDone description: [ aCreate summary ].
	aFirst system clock advance: aFirst lease staleAfter + 1 second.
	aSecond := GtLWorkbench root: aFirst layout root system: aFirst system copy.
	aSecond catalog scan.
	self assert: aSecond lease acquire.
	self assert: aSecond operationVmSession equals: aFirst operationVmSession.
	self assert: aFirst lease state equals: #held.
	^ {aFirst.
		aSecond}
]

{ #category : 'examples' }
GtLWorkbenchOneWriterExamples >> staleRowWriteKeepsEveryRunKeyAnotherWriterChanged [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-3 a run merges every key of its dictionary (not a list kept by hand): a stale row''s write keeps the run identity and the prompt another writer changed'>
	| aWorkSession aSecond aStaleRow aRun theRunOnDisk |
	aWorkSession := self workSessions createdWorkSession.
	aSecond := GtLWorkbench
			root: aWorkSession workbench layout root
			system: aWorkSession system.
	aSecond catalog scan.
	aStaleRow := aSecond workSessionNamed: aWorkSession name.
	aRun := aWorkSession agent currentRun.
	aRun identity: nil.
	aRun prompt: 'the prompt another writer recorded'.
	aWorkSession writeDescriptor.
	aStaleRow writeDescriptor.
	theRunOnDisk := ((GtLWorkSessionDescriptor
			readFromDirectory: aWorkSession directory) conversations first at: 'runs')
			last.
	self assert: (theRunOnDisk at: 'identity') isNil.
	self
		assert: (theRunOnDisk at: 'prompt')
		equals: 'the prompt another writer recorded'.
	self assert: aStaleRow agent currentRun identity isNil.
	^ theRunOnDisk
]

{ #category : 'examples' }
GtLWorkbenchOneWriterExamples >> staleRowWriteKeepsTheAppearanceAnotherWriterChanged [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-3 the descriptor merges every key of its dictionary: a stale row''s write keeps a key no hand list named (the appearance) that another writer changed'>
	| aWorkSession aSecond aStaleRow theOnDisk |
	aWorkSession := self workSessions createdWorkSession.
	aSecond := GtLWorkbench
			root: aWorkSession workbench layout root
			system: aWorkSession system.
	aSecond catalog scan.
	aStaleRow := aSecond workSessionNamed: aWorkSession name.
	aWorkSession appearance agentColorName: 'the other writer''s agent colour'.
	aWorkSession writeDescriptor.
	aStaleRow writeDescriptor.
	theOnDisk := (GtLWorkSessionDescriptor
			readFromDirectory: aWorkSession directory) appearance.
	self
		assert: theOnDisk agentColorName
		equals: 'the other writer''s agent colour'.
	self
		assert: aStaleRow appearance agentColorName
		equals: 'the other writer''s agent colour'.
	^ theOnDisk
]

{ #category : 'examples' }
GtLWorkbenchOneWriterExamples >> staleRowWriteKeepsTheConversationAfterAClear [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.12 a new conversation in the same run is a new conversation: a stale row''s write keeps both, though they share the run'>
	| aWorkSession aSecond aStaleRow aFile theOnDisk |
	aWorkSession := GtLWorkSessionViewsExamples new workSessionWithThreeTurns.
	aSecond := GtLWorkbench
			root: aWorkSession workbench layout root
			system: aWorkSession system.
	aSecond catalog scan.
	aStaleRow := aSecond workSessionNamed: aWorkSession name.
	aFile := GtLConversationTranscriptExamples new
			append: (GtLConversationTranscriptExamples new linesOfTurn: 1 at: aWorkSession now)
			to: aWorkSession agentHome / 'cleared.jsonl'.
	GtLWorkbenchExamples new
		writeHookRecord: 'sessionstart'
		of: aWorkSession
		data: (Dictionary new
				at: 'session_id' put: 'conversation-after-clear';
				at: 'transcript_path' put: aFile fullName;
				at: 'source' put: 'clear';
				yourself).
	aWorkSession workbench monitor tick.
	aWorkSession writeDescriptor.
	aStaleRow writeDescriptor.
	theOnDisk := (GtLWorkSessionDescriptor
			readFromDirectory: aWorkSession directory) conversations.
	self
		assert: (theOnDisk collect: [ :each | each at: 'conversationId' ]) asArray
		equals: {aWorkSession agent conversations first conversationId.
				'conversation-after-clear'}.
	self assert: aStaleRow agent conversations size equals: 2.
	self
		assert: aStaleRow agent currentConversation conversationId
		equals: 'conversation-after-clear'.
	^ theOnDisk
]

{ #category : 'examples' }
GtLWorkbenchOneWriterExamples >> staleRowWriteKeepsTheConversationIdAnotherWriterCaptured [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-3 a conversation merges every key of its dictionary with disk wins unless I changed it: a stale row''s write keeps the conversation id and transcript another writer captured, and the stale row takes them over'>
	| aWorkSession aSecond aStaleRow aConversation aStaleConversation theOnDisk |
	aWorkSession := self workSessions createdWorkSession.
	aSecond := GtLWorkbench
			root: aWorkSession workbench layout root
			system: aWorkSession system.
	aSecond catalog scan.
	aStaleRow := aSecond workSessionNamed: aWorkSession name.
	aConversation := aWorkSession agent currentConversation.
	aConversation
		conversationId: 'acp-remote-session-2';
		transcriptFile: aWorkSession directory / 'captured.jsonl'.
	aWorkSession writeDescriptor.
	aStaleConversation := aStaleRow agent currentConversation.
	self assert: aStaleConversation conversationId ~= 'acp-remote-session-2'.
	aStaleRow writeDescriptor.
	theOnDisk := (GtLWorkSessionDescriptor
			readFromDirectory: aWorkSession directory) conversations.
	self assert: theOnDisk size equals: 1.
	self
		assert: (theOnDisk first at: 'conversationId')
		equals: 'acp-remote-session-2'.
	self
		assert: (theOnDisk first at: 'transcript')
		equals: (aWorkSession directory / 'captured.jsonl') fullName.
	self assert: aStaleConversation conversationId equals: 'acp-remote-session-2'.
	^ theOnDisk
]

{ #category : 'examples' }
GtLWorkbenchOneWriterExamples >> staleRowWriteKeepsTheRunEndAnotherWriterPersisted [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-3 agent-workbench/rule-12 the read-modify-write of session.json is disk wins unless I changed it, per key: a stale row''s write does not undo a run''s end, and the stale row takes the end over'>
	| aWorkSession aFirst aSecond aStaleRow aRunOnDisk theRuns aStaleRun |
	aWorkSession := self workSessions createdWorkSession.
	aFirst := aWorkSession workbench.
	aSecond := GtLWorkbench root: aFirst layout root system: aFirst system.
	aSecond catalog scan.
	aStaleRow := aSecond workSessionNamed: aWorkSession name.
	self assert: aWorkSession stopAgent isDone.
	aRunOnDisk := ((GtLWorkSessionDescriptor
			readFromDirectory: aWorkSession directory) conversations first at: 'runs')
			last.
	self assert: (aRunOnDisk at: 'endedAt') notNil.
	aStaleRun := aStaleRow agent conversations first runs last.
	self assert: aStaleRun endedAt isNil.
	aStaleRow writeDescriptor.
	theRuns := (GtLWorkSessionDescriptor readFromDirectory: aWorkSession directory)
			conversations first at: 'runs'.
	self assert: (theRuns last at: 'endedAt') equals: (aRunOnDisk at: 'endedAt').
	self
		assert: (theRuns last at: 'endReason')
		equals: (aRunOnDisk at: 'endReason').
	self assert: aStaleRun endedAt notNil.
	self assert: aStaleRun endReason equals: (aRunOnDisk at: 'endReason').
	^ theRuns
]

{ #category : 'examples' }
GtLWorkbenchOneWriterExamples >> takingOverAStaleLeaseNamesItsPreviousHolder [
	"A lease whose holder stopped renewing it is taken over: the leaseTaken line names the holder and the VM session it was taken from."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-3 taking the lease is not an operation; the root journal gets one leaseTaken line once the lease is held'>
	| aWorkbench theLines aData |
	aWorkbench := GtLWorkbenchExamples new createdWorkSession workbench.
	aWorkbench layout leaseFile
		ensureDelete;
		writeStreamDo: [ :aStream | 
			aStream
				nextPutAll: (GtLCanonicalJson
						lineOf: (OrderedDictionary new
								at: 'holderId' put: 'an-earlier-holder';
								at: 'vmSessionId' put: 'vm-earlier';
								at: 'heartbeat' put: '2000-01-01T00:00:00+00:00';
								yourself)) ].
	[ self assert: aWorkbench lease acquire.
	theLines := aWorkbench journal lines
			select: [ :each | (each at: 'event') = 'leaseTaken' ] ]
		ensure: [ aWorkbench lease release ].
	self assert: theLines size equals: 1.
	aData := theLines first at: 'data'.
	self assert: (aData at: 'previousHolderId') equals: 'an-earlier-holder'.
	self assert: (aData at: 'previousVmSession') equals: 'vm-earlier'.
	self assert: (aData at: 'holderId') equals: aWorkbench lease holderId.
	^ theLines first
]

{ #category : 'examples' }
GtLWorkbenchOneWriterExamples >> takingTheLeaseLeavesOneLeaseTakenLine [
	"Taking the lease is not an operation: once this image holds it, the workbench target's journal gets one leaseTaken line, with the holder and the VM session, and a renewal writes none."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-3 taking the lease is not an operation; the root journal gets one leaseTaken line once the lease is held'>
	| aWorkbench anEnablement theLines |
	aWorkbench := GtLWorkbenchExamples new createdWorkSession workbench.
	self
		assert: (aWorkbench journal lines
				noneSatisfy: [ :each | (each at: 'event') = 'leaseTaken' ]).
	anEnablement := GtLWorkbenchEnablementExamples new
			enablementOf: aWorkbench
			homes: #().
	[ anEnablement enable.
	aWorkbench monitor tick.
	theLines := aWorkbench journal lines
			select: [ :each | (each at: 'event') = 'leaseTaken' ] ]
		ensure: [ aWorkbench monitor stop.
			aWorkbench lease release ].
	self assert: theLines size equals: 1.
	self assert: (theLines first at: 'operation') isNil.
	self
		assert: ((theLines first at: 'data') at: 'vmSession')
		equals: aWorkbench system vmSessionId.
	self assert: ((theLines first at: 'data') at: 'holderId') notNil.
	^ theLines first
]

{ #category : 'examples' }
GtLWorkbenchOneWriterExamples >> twoWorkbenchImagesTakingOverAStaleLockAtOnceLeaveOneHolder [
	"Both workbench images judge the same lock stale. The rival takes it over right after the first one read it during its own takeover: still only one of them holds it, and the file names that one."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-3 takeover by rename to a unique name: two workbench images that take over one stale lock at once never both hold it'>
	| aFile aStale aFirst aRival theAnswers |
	aFile := FileSystem memory root / 'workbench.lock'.
	aStale := OrderedDictionary new
			at: 'holderId' put: 'a workbench image that died';
			yourself.
	(GtLLockFile on: aFile) createWith: aStale.
	theAnswers := Dictionary new.
	aRival := GtLLockFile on: aFile.
	aFirst := (GtLRacingLockFile on: aFile)
			rival: [ theAnswers
					at: 'rival'
					put: (aRival
							acquireWith: (OrderedDictionary new
									at: 'holderId' put: 'rival';
									yourself)
							ifStale: [ :theContents | true ]) ];
			yourself.
	theAnswers
		at: 'first'
		put: (aFirst
				acquireWith: (OrderedDictionary new
						at: 'holderId' put: 'first';
						yourself)
				ifStale: [ :theContents | (theContents at: 'holderId') = 'a workbench image that died' ]).
	self
		assert: ((theAnswers associations select: [ :each | each value ])
				collect: [ :each | each key ])
		equals: {aRival contents at: 'holderId'}.
	self
		assert: (aFile parent children collect: [ :each | each basename ]) asArray
		equals: #('workbench.lock').
	^ theAnswers
]

{ #category : 'examples' }
GtLWorkbenchOneWriterExamples >> twoWorkbenchObjectsOnOneRootDoNotLoseAConversation [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-3 agent-workbench/rule-12 a descriptor write is a read-modify-write; a stale object never drops a conversation another object persisted'>
	| aWorkSession aFirst aSecond aStaleRow theConversations |
	aWorkSession := self workSessions createdWorkSession.
	aFirst := aWorkSession workbench.
	aSecond := GtLWorkbench root: aFirst layout root system: aFirst system.
	aSecond catalog scan.
	aStaleRow := aSecond workSessionNamed: aWorkSession name.
	self assert: aWorkSession stopAgent isDone.
	self
		assert: (aWorkSession launch: (GtLAgentLaunch newConversationWith: 'And now the tests'))
				isDone.
	self assert: aStaleRow agent conversations size equals: 1.
	aStaleRow writeDescriptor.
	theConversations := (GtLWorkSessionDescriptor
			readFromDirectory: aWorkSession directory) conversations.
	self assert: theConversations size equals: 2.
	self
		assert: (theConversations collect: [ :each | (each at: 'runs') size ]) asArray
		equals: #(1 1).
	self assert: aStaleRow agent conversations size equals: 2.
	^ aStaleRow
]

{ #category : 'accessing' }
GtLWorkbenchOneWriterExamples >> workSessions [
	^ GtLWorkbenchExamples new
]

{ #category : 'lease tenure' }
GtLWorkbenchOneWriterExamples >> writeTheLockOfAnotherImageIn: aWorkbench [
	"Another workbench image, vm2, took the lease: lease.lock names it, renewed now."

	GtLCanonicalJson
		write: (OrderedDictionary new
				at: 'holderId' put: 'vm2-holder';
				at: 'vmSessionId' put: 'vm2';
				at: 'heartbeat' put: aWorkbench system now printString;
				yourself)
		toFile: aWorkbench layout leaseFile
]
