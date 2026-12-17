"
I am the examples of a work session's lifecycle with fakes: Stop saves the image, Kill never does and says what is lost, Refresh and Update carry the work session's own work into the new image, Stop without saving keeps it for the next start, and a live identity always has a way out.
"
Class {
	#name : 'GtLWorkbenchLifecycleExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
}

{ #category : 'examples' }
GtLWorkbenchLifecycleExamples >> aFailureInTheImageIsAFailedResultNotADebugger [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-9 agent-workbench/rule-20 an evaluation that fails in the session image answers a failed result with the image''s message; it never reaches the default action of PharoLink''s remote error, which opens a debugger in the manager'>
	| aWorkSession aResult |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkSession environment processRunner
		answer: [ :aSource | self failInTheImageWith: 'Undeclared variable' ]
		toEvaluationsIncluding: 'Undeclared'.
	aResult := aWorkSession controlChannel evaluate: 'Undeclared foo'.
	self assert: aResult isSuccess not.
	self assert: aResult errorText equals: 'the image failed: Undeclared variable'.
	^ aResult
]

{ #category : 'examples - operations' }
GtLWorkbenchLifecycleExamples >> aStalePlanIsRefusedAndTheImageKeepsRunning [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-6 a plan shown before another operation ran is stale: confirming it is refused with the reason, as is confirming a plan that already ran, and the image started since keeps running'>
	| aWorkSession anAction aPlan aStalePlan aStale anAgain |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkSession stopAgent.
	anAction := GtLWorkSessionAction
			kind: (aWorkSession workbench registry kindAt: #stopImage)
			workSession: aWorkSession.
	aPlan := anAction plan.
	self assert: (anAction confirm: aPlan) == aPlan.
	self assert: aPlan isDone description: [ aPlan summary ].
	self assert: aWorkSession startImage isDone.
	aStalePlan := anAction plan.
	self assert: aWorkSession stopImage isDone.
	self assert: aWorkSession startImage isDone.
	anAgain := anAction confirm: aPlan.
	self assert: (anAgain refusalReason beginsWith: 'already submitted').
	aStale := anAction confirm: aStalePlan.
	self assert: aStale == aStalePlan.
	self assert: aStale isRefused.
	self assert: (aStale refusalReason beginsWith: 'the plan is stale').
	self assert: aWorkSession queue current isNil.
	self
		assert: (aWorkSession environment processRunner processesOfKind: #image) size
		equals: 1.
	^ aStale
]

{ #category : 'examples' }
GtLWorkbenchLifecycleExamples >> agentFolderShowsWhatTheWorkbenchChanged [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.7 the agent folder answers what changed in it: the files the workbench wrote or merged, whether each is still as it wrote it, who wrote it, and the backups it keeps'>
	| aWorkSession anAgentFolder theRows |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	anAgentFolder := aWorkSession agentFolder.
	theRows := anAgentFolder changeRows.
	self
		assert: (theRows detect: [ :each | each first = 'CLAUDE.md' ]) allButFirst asArray
		equals: #('wrote it' 'as the workbench wrote it' 'the manager').
	self
		assert: (theRows detect: [ :each | each first = '.claude/settings.json' ]) allButFirst
				asArray
		equals: #('merged its entries' 'present' 'the manager').
	anAgentFolder directory / 'CLAUDE.md'
		writeStreamDo: [ :aStream | 
			aStream
				setToEnd;
				nextPutAll: 'my note' ].
	self
		assert: (anAgentFolder stateOfOwnedFile: 'CLAUDE.md')
		equals: 'changed since the workbench wrote it'.
	^ anAgentFolder
]

{ #category : 'examples' }
GtLWorkbenchLifecycleExamples >> agentSecretsStayOutOfTheSessionFolderAndTheTrace [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-6.4 the Terminal wrapper reads the values of the agent''s variables from a 0600 file outside the session folder and deletes it; the session folder, the journal and the trace hold names only, never values'>
	| aWorkbench aSecret aRequest anOperation aWorkSession theFiles anEnvironmentFile aWrapper theTrace |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aSecret := 'rga-secret-4711'.
	aWorkbench environment inheritedEnvironment
		at: 'GTL_EXAMPLE_TOKEN'
		put: aSecret.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	aRequest inheritAgentEnvironmentVariable: 'GTL_EXAMPLE_TOKEN'.
	anOperation := aWorkbench create: aRequest.
	self assert: anOperation isDone description: [ anOperation summary ].
	aWorkSession := anOperation workSession.
	self
		assert: (aWorkSession resolvedAgentEnvironment at: 'GTL_EXAMPLE_TOKEN')
		equals: aSecret.
	theFiles := aWorkSession directory allChildren select: [ :each | each isFile ].
	self assert: (theFiles anySatisfy: [ :each | each basename = 'journal.jsonl' ]).
	self
		assert: (theFiles noneSatisfy: [ :each | each contents includesSubstring: aSecret ]).
	anEnvironmentFile := aWorkbench privateDirectory files
			detect: [ :each | each extension = 'env' ].
	self
		assert: (anEnvironmentFile fullName beginsWith: aWorkSession directory fullName) not.
	self
		assert: (anEnvironmentFile contents includesSubstring: 'export GTL_EXAMPLE_TOKEN=').
	aWrapper := theFiles detect: [ :each | each extension = 'sh' ].
	self
		assert: (aWrapper contents
				includesSubstring: 'rm -f ' , (GtLCommand shellQuoted: anEnvironmentFile fullName)).
	theTrace := anOperation steps
			flatCollect: [ :each | each record entries collect: [ :anEntry | anEntry asDictionary printString ] ].
	self assert: theTrace notEmpty.
	self
		assert: (theTrace noneSatisfy: [ :each | each includesSubstring: aSecret ]).
	^ anEnvironmentFile
]

{ #category : 'examples - operations' }
GtLWorkbenchLifecycleExamples >> anOperationIsSubmittedOnlyOnce [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-9 an operation runs at most once: submitting an ended operation again answers a refused record of its own; the first stays done in memory and in the journal, the queue is free, and the session can still be stopped'>
	| aWorkSession aStop anAgain theLines |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aStop := aWorkSession stopAgent.
	self assert: aStop isDone description: [ aStop summary ].
	anAgain := aWorkSession submit: aStop.
	self assert: anAgain ~~ aStop.
	self assert: anAgain isRefused.
	self assert: (anAgain refusalReason beginsWith: 'already submitted').
	self assert: aStop isDone description: [ aStop summary ].
	theLines := aWorkSession journal readLines
			select: [ :each | (each at: 'operation' ifAbsent: [ nil ]) = aStop id ].
	self
		assert: (theLines noneSatisfy: [ :each | (each at: 'event') = 'operationRefused' ]).
	self
		assert: (aWorkSession journal operations detect: [ :each | each id = aStop id ]) isDone.
	self assert: aWorkSession queue current isNil.
	self assert: aWorkSession stopImage isDone.
	^ anAgain
]

{ #category : 'examples - layout' }
GtLWorkbenchLifecycleExamples >> clientLayoutKeepsSessionsInAFolderOfItsOwn [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-2.1 a client layout puts the work sessions in <installation>/client_sessions/run_* without core edits; a workbench on the same root finds them again'>
	| aWorkbench aWorkSession anotherWorkbench |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkbench layout sessionsFolderName: 'client_sessions'.
	(aWorkbench profileNamed: 'Fake installation + Claude in Terminal')
		namingPolicy: (GtLTimestampNamingPolicy new prefix: 'run_').
	aWorkSession := (aWorkbench
			create: (GtLWorkbenchExamples new requestIn: aWorkbench)) workSession.
	self
		assert: aWorkSession directory parent
		equals: aWorkbench layout root / 'client_sessions'.
	self assert: (aWorkSession name beginsWith: 'run_').
	self
		assert: (aWorkSession directory / GtLWorkSessionDescriptor fileName) exists.
	self assert: (aWorkbench layout root / 'sessions') exists not.
	anotherWorkbench := GtLWorkbench
			root: aWorkbench layout root
			environment: aWorkbench environment.
	anotherWorkbench layout sessionsFolderName: 'client_sessions'.
	self
		assert: (anotherWorkbench catalog scan collect: [ :each | each name ]) asArray
		equals: {aWorkSession name}.
	^ aWorkbench
]

{ #category : 'examples - bootstrap' }
GtLWorkbenchLifecycleExamples >> clientStepPackageIsBootstrapped [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-4.2 the bootstrap packages are derived from the image-side strategies: a client startup step from another package reaches a fresh session image (its package is persisted and exported)'>
	| aWorkSession aSpec aReadBack |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aSpec := aWorkSession spec.
	aSpec startupSteps
		add: (GtLExampleClientStartupStep
				label: 'Turn off outside connections'
				source: '[ :aRun | aRun keep: true as: ''sandboxed'' ]').
	self assert: (aSpec bootstrapPackages includes: 'Gt4Llm-Workbench').
	self assert: (aSpec bootstrapPackages includes: 'Gt4Llm-Workbench-Session').
	aWorkSession writeDescriptor.
	aReadBack := (GtLWorkSessionDescriptor
			readFromDirectory: aWorkSession directory) spec.
	self assert: (aReadBack bootstrapPackages includes: 'Gt4Llm-Workbench').
	self
		assert: (aReadBack startupSteps last isKindOf: GtLExampleClientStartupStep).
	^ aReadBack
]

{ #category : 'examples' }
GtLWorkbenchLifecycleExamples >> continueFromStoppedStartsTheImageThenContinuesTheConversation [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-9 Start and continue on a Stopped row is one relaunch: it starts the image, then continues the last conversation on the new image''s MCP service; resumed without a prompt, the agent waits for one'>
	| aWorkSession aConversation aKind theLabels anOperation |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aConversation := aWorkSession currentConversation.
	aKind := aWorkSession workbench registry kindAt: #continueFromStopped.
	self assert: (aKind refusalReasonIn: aWorkSession status) isNil.
	theLabels := ((self planOf: #continueFromStopped in: aWorkSession) steps
			collect: [ :each | each label ]) asArray.
	self
		assert: (theLabels indexOf: 'Start image') < (theLabels indexOf: 'Prepare launch').
	anOperation := aWorkSession submitOperation: #continueFromStopped.
	self assert: anOperation isDone description: [ anOperation summary ].
	self assert: aWorkSession status state equals: GtLWorkSessionState running.
	self assert: aWorkSession currentRun prompt isEmpty.
	self assert: aWorkSession status agentState equals: #waitingForYou.
	self assert: aWorkSession conversations size equals: 1.
	self assert: aWorkSession currentConversation == aConversation.
	self assert: aConversation runs size equals: 2.
	self
		assert: ((aWorkSession fileNamed: 'launch-' , aWorkSession currentRun launchId , '.sh')
				contents includesSubstring: '--resume ').
	^ aWorkSession
]

{ #category : 'examples - create' }
GtLWorkbenchLifecycleExamples >> createCancelledAfterItsFolderIsAVisibleRow [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-12.1 a Create cancelled right after "Create session folder" leaves a visible row with its session.json, never an invisible folder; a restarted manager shows it and allows Delete'>
	| aRequest aWorkbench anOperation aWorkSession aNext |
	aRequest := GtLWorkbenchExamples new request.
	aWorkbench := aRequest workbench.
	anOperation := aRequest preview.
	aWorkSession := anOperation workSession.
	aWorkSession announcer
		when: GtLWorkSessionChanged
		do: [ :anAnnouncement | 
			(anOperation currentStep notNil
				and: [ anOperation currentStep label = 'Create session folder' ])
				ifTrue: [ anOperation cancel ] ]
		for: self.
	[ aWorkbench create: aRequest previewed: anOperation ]
		ensure: [ aWorkSession announcer unsubscribe: self ].
	self assert: anOperation isCancelled description: [ anOperation summary ].
	self assert: (anOperation summary includesSubstring: 'Write descriptor') not.
	self assert: (aWorkSession directory / 'session.json') exists.
	aWorkbench refresh.
	self
		assert: (aWorkbench workSessions collect: [ :each | each name ]) asArray
		equals: {aWorkSession name}.
	aNext := GtLWorkbench
			root: aWorkbench layout root
			environment: aWorkbench environment.
	aNext refresh.
	self
		assert: (aNext workSessions collect: [ :each | each name ]) asArray
		equals: {aWorkSession name}.
	self assert: (aNext workSessions first status allows: #delete).
	^ aNext
]

{ #category : 'examples - stop' }
GtLWorkbenchLifecycleExamples >> createCancelledBeforeItsFolderLeavesNoRow [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-12.1 a Create cancelled before its folder step wrote nothing, so it leaves no row whose every action would fail'>
	| aRequest aWorkbench anOperation aScheduler |
	aRequest := GtLWorkbenchExamples new request.
	aWorkbench := aRequest workbench.
	aWorkbench environment scheduler: (aScheduler := GtLSteppedScheduler new).
	anOperation := aWorkbench create: aRequest previewed: aRequest preview.
	anOperation cancel.
	[ aScheduler pending isEmpty ] whileFalse: [ aScheduler runNext ].
	aWorkbench monitor probeAll.
	self assert: anOperation isCancelled description: [ anOperation summary ].
	self assert: aWorkbench workSessions isEmpty.
	^ anOperation
]

{ #category : 'examples' }
GtLWorkbenchLifecycleExamples >> createOfAnInstallationWithoutVmStopsBeforeAnyProcess [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-16 Create checks that the installation is complete before it starts a process, and the fake runner fails to start a missing VM as exec(2) does; the work session is Incomplete with no live process and can be deleted'>
	| aRequest aWorkbench anOperation aWorkSession aRunner aStatus |
	aRequest := GtLWorkbenchExamples new
			existingInstallationRequestAsksForBothFolders.
	aWorkbench := aRequest workbench.
	aRunner := aWorkbench environment processRunner.
	anOperation := aWorkbench create: aRequest.
	self assert: anOperation isFailed.
	self assert: anOperation failedStep label equals: 'Record the installation'.
	self assert: (anOperation failure messageText includesSubstring: 'has no VM').
	self assert: (aRunner processesOfKind: #image) isEmpty.
	self assert: (aRunner processesOfKind: #agent) isEmpty.
	aWorkSession := anOperation workSession.
	aStatus := aWorkbench monitor probe: aWorkSession.
	self assert: aStatus state equals: GtLWorkSessionState incomplete.
	self assert: (aStatus allowedOperations includes: #delete).
	^ anOperation
]

{ #category : 'examples - create' }
GtLWorkbenchLifecycleExamples >> createStopsWaitingWhenTheImageProcessDied [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-17 Create stops waiting for the image as soon as its process ended, long before the start timeout, and says that it ended'>
	| aRequest aCreate aWait |
	aRequest := GtLWorkbenchExamples new request.
	aRequest workbench environment processRunner imageBehavior: #exitsAtOnce.
	aRequest workbench settings imageStartTimeout: 20 seconds.
	aCreate := aRequest workbench create: aRequest.
	self assert: aCreate isFailed.
	self assert: aCreate failedStep label equals: 'Wait until the image is ready'.
	self
		assert: (aCreate failure messageText
				includesSubstring: 'the image process ended before it reported ready').
	aWait := aCreate failedStep record entries
			detect: [ :each | each printString includesSubstring: 'the image status to report ready or failed' ].
	self assert: (aWait printString includesSubstring: 'timedOut') not.
	self assert: (aWait printString includesSubstring: 'polled once').
	^ aCreate
]

{ #category : 'examples - operations' }
GtLWorkbenchLifecycleExamples >> createSubmittedTwiceMakesOneSession [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-14.2 the same previewed Create submitted twice makes one work session: the second answer is a refused record, the Create stays done, the row is not busy and no image place stays reserved'>
	| aRequest aWorkbench aCreate anAgain aWorkSession |
	aRequest := GtLWorkbenchExamples new request.
	aWorkbench := aRequest workbench.
	aCreate := aRequest preview.
	aWorkbench create: aRequest previewed: aCreate.
	self assert: aCreate isDone description: [ aCreate summary ].
	anAgain := aWorkbench create: aRequest previewed: aCreate.
	self assert: anAgain ~~ aCreate.
	self assert: anAgain isRefused.
	self assert: aCreate isDone description: [ aCreate summary ].
	aWorkSession := aCreate workSession.
	self assert: aWorkbench workSessions size equals: 1.
	self assert: aWorkSession queue current isNil.
	self assert: aWorkbench capacity admitted isEmpty.
	self assert: aWorkSession stopAgent isDone.
	^ anAgain
]

{ #category : 'examples' }
GtLWorkbenchLifecycleExamples >> createdDateIsTheViewersLocalDate [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-14.1 the Created date of a work session is the day in the viewer''s zone: a session created by a manager in another zone shows the local day of that instant in its row and the workbench Table'>
	| aWorkSession aLocal aFile aJson aSecond aRead |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aLocal := DateAndTime
			year: 2026
			month: 12
			day: 3
			hour: 1
			minute: 0
			second: 0.
	aFile := aWorkSession directory / GtLWorkSessionDescriptor fileName.
	aJson := NeoJSONReader fromString: aFile contents.
	aJson at: 'created' put: (aLocal offset: aLocal offset - 5 hours) printString.
	aFile
		ensureDelete;
		writeStreamDo: [ :aStream | aStream nextPutAll: (NeoJSONWriter toString: aJson) ].
	aSecond := GtLWorkbench
			root: aWorkSession workbench layout root
			environment: aWorkSession workbench environment.
	aSecond refresh.
	aRead := aSecond workSessionNamed: aWorkSession name.
	self assert: aRead created asDate yyyymmdd equals: '2026-12-02'.
	self assert: aRead createdDate yyyymmdd equals: '2026-12-03'.
	self
		assert: ((GtLWorkSessionRowElement new workSession: aRead) detailsText
				includesSubstring: '2026-12-03').
	self
		assert: (GtLWorkbenchExamples new tableCell: 'Created' of: aRead)
		equals: '3 December 2026'.
	^ aRead
]

{ #category : 'examples - hooks' }
GtLWorkbenchLifecycleExamples >> daemonHookPassesTheBoundPortOfAManagerStartedServiceToTheImage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-4.1 a manager hook starts a manager-started service (a client''s daemon) before the image on a port of the workbench''s range, writes the port it bound back to the work session''s services and passes it to the image as --daemonPort='>
	| aWorkSession aStart theLabels aService anImageCommand aDescriptor |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	self assert: aWorkSession stopAgent isDone.
	self assert: aWorkSession stopImage isDone.
	aWorkSession spec
		managerHooks: {GtLExampleDaemonHook starter: [ :aPort | aPort + 1 ]}.
	aStart := aWorkSession startImage.
	self assert: aStart isDone description: [ aStart summary ].
	theLabels := (aStart steps collect: [ :each | each label ]) asArray.
	self
		assert: (theLabels indexOf: 'Start the daemon')
		equals: (theLabels indexOf: 'Reserve ports') + 1.
	self
		assert: (theLabels indexOf: 'Start the daemon') < (theLabels indexOf: 'Start image').
	aService := aWorkSession services detect: [ :each | each name = 'daemon' ].
	self assert: aService boundPort notNil.
	self assert: aService spec port equals: aService boundPort.
	self
		assert: (aStart steps detect: [ :each | each label = 'Start the daemon' ]) message
		equals: 'daemon bound port ' , aService boundPort printString , ' (reserved '
				, (aService boundPort - 1) printString , ')'.
	anImageCommand := aWorkSession workbench environment processRunner commands
			last.
	self
		assert: (anImageCommand arguments
				includes: '--daemonPort=' , aService boundPort printString)
		description: [ anImageCommand printString ].
	aDescriptor := (aWorkSession directory / 'session.json') contents.
	self assert: (aDescriptor includesSubstring: '"daemon"').
	self assert: (aDescriptor includesSubstring: aService boundPort printString).
	^ aStart
]

{ #category : 'examples' }
GtLWorkbenchLifecycleExamples >> debugOnAStartupFailedRowOpensTheFailedStepWithItsStack [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-9 a Startup failed row offers Debug; it opens the failed step with its message and the stack the image copied (traced as a step), and changes nothing in the image'>
	| aWorkSession aStatus aKind anElement aSpawned anOperation |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aStatus := GtLImageStatus readFromDirectory: aWorkSession directory.
	aStatus
		step: 'Start MCP server (mcp)'
			state: #failed
			fatal: true
			message: 'port 8300 is taken';
		step: 'Start MCP server (mcp)'
			stack: #('GtLStartMcpServerStep>>runIn:' 'GtLStartupRun>>runStep:');
		state: #failed.
	aStatus writeToDirectory: aWorkSession directory.
	aWorkSession workbench monitor probe: aWorkSession.
	self
		assert: aWorkSession status state
		equals: GtLWorkSessionState startupFailed.
	aKind := aWorkSession workbench registry kindAt: #debugStartup.
	self assert: (aKind refusalReasonIn: aWorkSession status) isNil.
	self assert: aKind isToolbarAction.
	anElement := BlElement new.
	anElement
		when: GtPhlowObjectToSpawn
		do: [ :anEvent | aSpawned := anEvent object ].
	anOperation := aKind performOn: aWorkSession from: anElement.
	self assert: anOperation isDone description: [ anOperation summary ].
	self assert: aSpawned label equals: 'Start MCP server (mcp)'.
	self assert: aSpawned message equals: 'port 8300 is taken'.
	self
		assert: aSpawned stack
		equals: #('GtLStartMcpServerStep>>runIn:' 'GtLStartupRun>>runStep:').
	self
		assert: anOperation steps first message
		equals: 'Start MCP server (mcp): port 8300 is taken (2 frames copied)'.
	self
		assert: aWorkSession status state
		equals: GtLWorkSessionState startupFailed.
	^ aSpawned
]

{ #category : 'examples - stop' }
GtLWorkbenchLifecycleExamples >> everyStopRunsTheManagerHooksBeforeItQuitsTheImage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.7 every way to stop a session image runs the manager hooks'' before-stop steps right before it quits the image: Stop image and Stop without saving start with a client hook''s snapshot step, and Shut down runs it after stopping the agent'>
	| aWorkSession thePlans |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkSession spec
		managerHooks: {GtLExampleSnapshotHook new
					snapshotName: 'nightly';
					yourself}.
	thePlans := #(#stopImage #stopImageWithoutSaving #shutdown)
			collect: [ :aKey | aKey -> (self planOf: aKey in: aWorkSession) ].
	thePlans
		do: [ :aPlan | 
			| theLabels anIndex |
			theLabels := (aPlan value steps collect: [ :each | each label ]) asArray.
			anIndex := theLabels indexOf: 'Take the snapshot nightly'.
			self
				assert: anIndex > 0
				description: [ aPlan key , ' has no hook step: ' , theLabels printString ].
			self
				assert: (aPlan value steps at: anIndex + 1) isCommitPoint
				description: [ aPlan key , ' does not quit right after the hook step: '
						, theLabels printString ] ].
	self
		assert: ((thePlans first: 2) collect: [ :each | each value steps first label ]) asArray
		equals: #('Take the snapshot nightly' 'Take the snapshot nightly').
	self
		assert: ((thePlans last value steps collect: [ :each | each label ]) first: 3) asArray
		equals: #('Stop agent' 'Find the image process' 'Take the snapshot nightly').
	^ thePlans
]

{ #category : 'examples - support' }
GtLWorkbenchLifecycleExamples >> failInTheImageWith: aString [
	"Plays the session image's side of a failed evaluation as PharoLink does: a PharoLinkRemoteError signalled in the caller's process."

	^ PharoLinkRemoteError new
		errorMessage: aString;
		signal
]

{ #category : 'examples' }
GtLWorkbenchLifecycleExamples >> failedStartupStepRecordsItsStack [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-4.1 agent-workbench/client-9 when a startup step of the session image fails, its startup-status.json records the step''s message and the stack the image copied, so the manager can show where it failed'>
	| aSessionExamples aDirectory aDescriptor aStatus aStep theStack |
	aSessionExamples := GtLWorkbenchSessionExamples new.
	aDirectory := (aSessionExamples sessionsDirectory / 'failing-stack')
			ensureCreateDirectory.
	aDescriptor := aSessionExamples descriptor.
	aDescriptor spec startupSteps
		add: (GtLBlockStartupStep
				label: 'Load client code'
				source: '[ :aRun | aRun error: ''client package missing'' ]')
		beforeIndex: 2.
	(GtLAtomicFile on: aDirectory / GtLWorkSessionDescriptor fileName)
		writeJson: aDescriptor asDictionary.
	(aSessionExamples startupRunOn: aDirectory environment: GtLFakeSessionImageEnvironment new)
		runOnce.
	aStatus := GtLImageStatus readFromDirectory: aDirectory.
	self assert: aStatus isFailed.
	aStep := aStatus steps
			detect: [ :each | (each at: 'label') = 'Load client code' ].
	self assert: (aStep at: 'message') equals: 'client package missing'.
	theStack := aStep at: 'stack' ifAbsent: [ #() ].
	self assert: theStack notEmpty.
	self
		assert: (theStack anySatisfy: [ :each | each includesSubstring: 'GtLBlockStartupStep' ]).
	self
		assert: ((aStatus steps
				detect: [ :each | (each at: 'label') = 'Start MCP server (mcp)' ])
				includesKey: 'stack') not.
	^ aStatus
]

{ #category : 'examples' }
GtLWorkbenchLifecycleExamples >> failedSwapRollsBackTheCarriedWork [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-10.4 when Update carries the session''s own work but the swap fails, the old image stays and already has that work, so the carried file and its sent record are removed: the old image does not replay its own work at its next start'>
	| aWorkSession aTrash anUpdate |
	aWorkSession := GtLWorkbenchLifecycleExamples new
			stoppedWorkSessionWithOwnChanges.
	aTrash := aWorkSession workbench layout trashDirectory.
	aTrash ensureDeleteAll.
	aTrash
		writeStreamDo: [ :aStream | aStream nextPutAll: 'a file where the trash folder should be' ].
	anUpdate := aWorkSession updateImage.
	self assert: anUpdate isFailed.
	self assert: anUpdate failedStep label equals: 'Swap in the new image'.
	self
		assert: (anUpdate steps detect: [ :each | each label = 'Carry the session''s own work' ])
				isDone.
	self
		assert: aWorkSession installation directory
		equals: aWorkSession directory / 'image'.
	self
		assert: ((GtLSentChanges in: aWorkSession directory) includes: 'carried-1.ombu') not.
	self assert: (aWorkSession directory / 'changes' / 'carried-1.ombu') exists not.
	self assert: aWorkSession status state equals: GtLWorkSessionState stopped.
	^ anUpdate
]

{ #category : 'examples' }
GtLWorkbenchLifecycleExamples >> fakeRunnerDoesNotStartAMissingVm [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-16 the fake process runner fails to start a VM that does not exist, as the operating system does'>
	| aRunner aFileSystem anError |
	aFileSystem := FileSystem memory.
	aRunner := GtLFakeProcessRunner new
			fileSystem: aFileSystem;
			yourself.
	anError := [ aRunner
			spawnDetached: (GtLCommand new
					executable: '/images/gt/GlamorousToolkit.app/Contents/MacOS/GlamorousToolkit-cli';
					yourself).
		nil ] on: Error do: [ :anException | anException ].
	self assert: anError notNil.
	self
		assert: (anError messageText includesSubstring: 'No such file or directory').
	self assert: (aRunner processesOfKind: #image) isEmpty.
	^ anError
]

{ #category : 'examples - stop' }
GtLWorkbenchLifecycleExamples >> killKeepsTheWorkItCanReadForTheNextStart [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-13 agent-workbench/client-10.1 Kill keeps the session''s own work it can read, as a quit without saving does: the plan says only changes Epicea had not written yet are lost, loses nothing it can read, and the next start replays the work'>
	| aWorkSession anOmbuDirectory aLog aPlan aKill aRun |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	anOmbuDirectory := (aWorkSession installation directory / 'pharo-local'
			/ 'ombu-sessions') ensureCreateDirectory.
	aLog := GtLFakeEpiceaLogAccess new.
	aLog add: (EpMethodAddition method: GtLChangesApplyReport >> #summary).
	aLog add: (EpMethodAddition method: GtLSentChanges >> #files).
	(GtLEpiceaChangesFile on: anOmbuDirectory / 'Pharo-vm3.ombu')
		write: aLog log entries.
	(GtLEpiceaBaseline
		vmSessionId: 'vm-3'
		head: 'Pharo-vm3:''1'''
		at: aWorkSession now) writeIn: aWorkSession directory.
	aPlan := (aWorkSession actions detect: [ :each | each key = #killImage ]) plan.
	self
		assert: (aPlan steps collect: [ :each | each label ]) asArray
		equals: #('Kill image' 'Wait until the image process ended' 'Keep the unsaved work').
	self assert: (aPlan steps noneSatisfy: [ :each | each losesWork ]).
	self
		assert: (aPlan steps first intent
				includesSubstring: 'only changes Epicea had not written yet are lost').
	aKill := aWorkSession queue submit: aPlan.
	self assert: aPlan isDone description: [ aPlan summary ].
	self assert: (aWorkSession directory / 'changes' / 'unsaved-1.ombu') exists.
	aRun := GtLOwnWorkReplaySessionExamples new
			startupRunOn: aWorkSession directory
			held: GtLHeldChanges new
			vmSession: 'vm-4'.
	self
		assert: (aRun imageEnvironment epiceaLogAccess applied
				anySatisfy: [ :each | each class = EpMethodAddition and: [ each methodAdded selector = #files ] ]).
	^ aPlan
]

{ #category : 'examples' }
GtLWorkbenchLifecycleExamples >> killNeverSavesAndItsPlanSaysWhatIsLost [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-10.1 agent-workbench/rule-13 Kill image is offered while the image runs, never saves it, and its plan says that it keeps the own work Epicea wrote and loses only what Epicea had not written yet'>
	| aWorkSession aChannel aPlan aKill |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aChannel := aWorkSession controlChannel.
	self assert: (aWorkSession status allowedOperations includes: #killImage).
	aPlan := self planOf: #killImage in: aWorkSession.
	self
		assert: (aPlan steps first planText
				includesSubstring: 'the image is never saved: its own work that Epicea wrote').
	aKill := aWorkSession submitOperation: #killImage.
	self assert: aKill isDone description: [ aKill summary ].
	self
		assert: (aChannel evaluations
				noneSatisfy: [ :each | each includesSubstring: 'snapshot:' ]).
	self
		assert: (aWorkSession environment processRunner processesOfKind: #image) isEmpty.
	^ aPlan
]

{ #category : 'examples' }
GtLWorkbenchLifecycleExamples >> killedUnresponsiveImage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-10 state table: Unresponsive allows Kill (confirmed identity); after it the work session is Stopped'>
	| aWorkSession aRunner |
	aWorkSession := GtLWorkbenchExamples new unresponsiveImage.
	aRunner := aWorkSession environment processRunner.
	self assert: aWorkSession killImage isDone.
	self assert: (aRunner processesOfKind: #image) isEmpty.
	self assert: aWorkSession status state equals: GtLWorkSessionState stopped.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchLifecycleExamples >> liveImageOfAnIncompleteInstallationOffersStopAndKill [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-9 a live image identity comes before Incomplete in the state table, so a running image whose installation lost its VM offers Stop image and Kill image; once it is stopped, Incomplete offers Retry and Delete'>
	| aWorkSession aStatus |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkSession installation vmExecutable delete.
	aStatus := aWorkSession workbench monitor probe: aWorkSession.
	self assert: aStatus state equals: GtLWorkSessionState running.
	self assert: (aStatus allowedOperations includesAll: #(#stopImage #killImage)).
	self assert: aWorkSession stopAgent isDone.
	self assert: (aWorkSession submitOperation: #killImage) isDone.
	aStatus := aWorkSession workbench monitor probe: aWorkSession.
	self assert: aStatus state equals: GtLWorkSessionState incomplete.
	self assert: (aStatus allowedOperations includesAll: #(#retry #delete)).
	^ aStatus
]

{ #category : 'examples - secrets' }
GtLWorkbenchLifecycleExamples >> managerAgentWrapperHoldsNoValueAndUsesTheAgentHome [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-6.4 agent-workbench/client-13.1 the manager agent''s wrapper holds variable names only, like a session agent''s; the values, with HOME set to the agent home and not the manager image''s, are in a 0600 file outside the agent folder that the wrapper reads and deletes'>
	| aWorkbench aSecret aFolder aWrapper anEnvironmentFile |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aSecret := 'manager-secret-4711'.
	aWorkbench environment inheritedEnvironment
		at: 'GTL_EXAMPLE_TOKEN'
		put: aSecret.
	aWorkbench managerAgent profile template agentEnvironment
		inherit: 'GTL_EXAMPLE_TOKEN'.
	aFolder := aWorkbench layout root fileSystem / 'home' / 'gt' / 'Claude-manager'.
	aWorkbench managerAgentFolder: aFolder.
	aWorkbench managerService server: GtLExampleMcpServer new.
	aWorkbench managerService startOnPort: 8349.
	aWorkbench managerAgent open.
	aWrapper := aFolder / 'launch-manager.sh'.
	self assert: (aWrapper contents includesSubstring: aSecret) not.
	anEnvironmentFile := aWorkbench privateDirectory / 'manager-agent.env'.
	self assert: (anEnvironmentFile fullName beginsWith: aFolder fullName) not.
	self
		assert: (anEnvironmentFile contents includesSubstring: 'export GTL_EXAMPLE_TOKEN=').
	self
		assert: (anEnvironmentFile contents
				includesSubstring: 'export HOME=' , (GtLCommand shellQuoted: aWorkbench agentHome fullName)).
	self
		assert: (aWrapper contents
				includesSubstring: 'rm -f ' , (GtLCommand shellQuoted: anEnvironmentFile fullName)).
	^ anEnvironmentFile
]

{ #category : 'examples - secrets' }
GtLWorkbenchLifecycleExamples >> managerAgentWrapperUsesTheAgentKindsCommandLine [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-6.4 the manager agent''s wrapper is built like a session agent''s and execs the command line of its profile''s agent kind; its profile is the first one flagged for the manager agent, whatever the class of its agent kind'>
	| aWorkbench aFolder aSpec aProfile aWrapper anExecLine |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aFolder := aWorkbench layout root fileSystem / 'home' / 'gt' / 'Claude-manager'.
	aWorkbench managerAgentFolder: aFolder.
	aWorkbench managerService server: GtLExampleMcpServer new.
	aWorkbench managerService startOnPort: 8349.
	aSpec := GtLWorkbenchExamples new fakeProfile template.
	aSpec agentKind: GtLExampleManagerAgentKind new.
	aProfile := aWorkbench
			addProfile: (GtLWorkbenchProfile
					name: 'Fake installation + example manager agent'
					description: 'For examples'
					template: aSpec).
	self assert: aProfile isForManagerAgent.
	self assert: aWorkbench managerAgent profile == aProfile.
	aWorkbench managerAgent openWithPrompt: 'Reply with READY.'.
	aWrapper := (aFolder / 'launch-manager.sh') contents.
	anExecLine := aWrapper lines last.
	self
		assert: anExecLine
		equals: 'exec '
				, (aSpec agentKind
						freshCommandLineWithMcpConfiguration: aFolder / '.mcp.json'
						prompt: aFolder / 'prompt-manager.md'
						shell: GtLPosixShell new).
	self assert: (aWrapper includesSubstring: '--permission-mode') not.
	self
		assert: (aWrapper lines first: 3) last
		equals: 'unset '
				, (' '
						join: (aWorkbench managerAgent wrapperScriptOf: aSpec withPrompt: true) unsetVariables).
	self assert: GtLWorkbenchExamples new fakeProfile isForManagerAgent.
	self assert: GtLWorkbenchProfile imageOnly isForManagerAgent not.
	^ aWorkbench managerAgent wrapperScriptOf: aSpec withPrompt: true
]

{ #category : 'examples' }
GtLWorkbenchLifecycleExamples >> olderCopyShowsOlderThanTheManager [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-3.7 agent-workbench/client-14.1 each work session compares its installation''s GT release with the manager image''s: an older copy shows older than the manager in its row; same, newer and unknown are told apart'>
	| aWorkSession aManager aComparison aRow |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aManager := aWorkSession directory fileSystem / 'manager-image'.
	self writeRelease: 'v1.1.725' in: aManager.
	aWorkSession environment managerDirectory: aManager.
	self writeRelease: 'v1.1.721' in: aWorkSession installation directory.
	aComparison := aWorkSession versionComparison.
	self assert: aComparison relation equals: #older.
	self
		assert: aComparison printString
		equals: 'older than the manager (v1.1.721, manager v1.1.725)'.
	aRow := GtLWorkSessionRowElement new workSession: aWorkSession.
	self assert: (aRow detailsText includesSubstring: 'older than the manager').
	self
		assert: (GtLVersionComparison session: 'v1.1.725' manager: 'v1.1.725') label
		equals: 'same as the manager'.
	self
		assert: (GtLVersionComparison session: 'v1.2.0' manager: 'v1.1.725') relation
		equals: #newer.
	self
		assert: (GtLVersionComparison session: nil manager: 'v1.1.725') label
		equals: 'version unknown'.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchLifecycleExamples >> openFolderOfADescriptorProblemRowShowsTheFolder [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-9 a descriptor problem row offers Open folder; it shows the session folder (traced as a step) and changes nothing in it'>
	| aRow aKind anElement aSpawned anOperation |
	aRow := GtLWorkbenchExamples new brokenDescriptorIsAProblemRow.
	aKind := aRow workbench registry kindAt: #openFolder.
	self assert: (aKind refusalReasonIn: aRow status) isNil.
	self assert: aKind isToolbarAction.
	anElement := BlElement new.
	anElement
		when: GtPhlowObjectToSpawn
		do: [ :anEvent | aSpawned := anEvent object ].
	anOperation := aKind performOn: aRow from: anElement.
	self assert: anOperation isDone description: [ anOperation summary ].
	self assert: aSpawned equals: aRow directory.
	self
		assert: anOperation steps first message
		equals: 'shown: ' , aRow directory fullName.
	self assert: aRow status state equals: GtLWorkSessionState descriptorProblem.
	^ anOperation
]

{ #category : 'examples' }
GtLWorkbenchLifecycleExamples >> planOf: aKey in: aWorkSession [
	^ GtLWorkbenchPlanExamples new planOf: aKey in: aWorkSession
]

{ #category : 'examples - stop' }
GtLWorkbenchLifecycleExamples >> quitWithoutSavingKeepsTheWorkForTheNextStart [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-13 agent-workbench/client-10.1 Stop without saving keeps the session''s own work too: a method added since the latest start is written to a changes file recorded in changes/sent.json, the plan loses nothing and asks nothing, and the next start replays the method'>
	| aWorkSession anOmbuDirectory aLog aPlan aStop aRun |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	anOmbuDirectory := (aWorkSession installation directory / 'pharo-local'
			/ 'ombu-sessions') ensureCreateDirectory.
	aLog := GtLFakeEpiceaLogAccess new.
	aLog add: (EpMethodAddition method: GtLChangesApplyReport >> #summary).
	aLog add: (EpMethodAddition method: GtLSentChanges >> #files).
	(GtLEpiceaChangesFile on: anOmbuDirectory / 'Pharo-vm3.ombu')
		write: aLog log entries.
	(GtLEpiceaBaseline
		vmSessionId: 'vm-3'
		head: 'Pharo-vm3:''1'''
		at: aWorkSession now) writeIn: aWorkSession directory.
	aPlan := (aWorkSession actions
			detect: [ :each | each key = #stopImageWithoutSaving ]) plan.
	self assert: aPlan needsConfirmation not.
	self
		assert: (aPlan steps collect: [ :each | each label ]) asArray
		equals: #('Quit image' 'Wait until the image process ended' 'Keep the unsaved work').
	self
		assert: (aPlan steps last intent
				includesSubstring: '1 own change since its latest start').
	aStop := aWorkSession stopImageWithoutSaving.
	self assert: aStop isDone description: [ aStop summary ].
	self assert: (aWorkSession directory / 'changes' / 'unsaved-1.ombu') exists.
	self
		assert: ((GtLSentChanges in: aWorkSession directory) includes: 'unsaved-1.ombu').
	aRun := GtLOwnWorkReplaySessionExamples new
			startupRunOn: aWorkSession directory
			held: GtLHeldChanges new
			vmSession: 'vm-4'.
	self
		assert: (aRun imageEnvironment epiceaLogAccess applied
				anySatisfy: [ :each | each class = EpMethodAddition and: [ each methodAdded selector = #files ] ]).
	^ aStop
]

{ #category : 'examples - stop' }
GtLWorkbenchLifecycleExamples >> quitWithoutSavingLosesOnlyWorkItCannotRead [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-13 agent-workbench/client-10.1 agent-workbench/rule-22 when the session''s own work cannot be read, Stop without saving says that it loses the unsaved work and asks first'>
	| aWorkSession aStores aPlan |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	(GtLEpiceaBaseline
		vmSessionId: 'vm-3'
		head: 'Pharo-vm3:''1'''
		at: aWorkSession now) writeIn: aWorkSession directory.
	aStores := aWorkSession installation directory / 'pharo-local'
			/ 'ombu-sessions'.
	aStores parent ensureCreateDirectory.
	aStores ensureDeleteAll.
	aStores
		writeStreamDo: [ :aStream | aStream nextPutAll: 'a file where the Epicea stores should be' ].
	aPlan := (aWorkSession actions
			detect: [ :each | each key = #stopImageWithoutSaving ]) plan.
	self assert: aPlan needsConfirmation.
	self
		assert: ((aPlan steps detect: [ :each | each losesWork ]) planText
				includesSubstring: 'its unsaved work is lost').
	^ aPlan
]

{ #category : 'examples' }
GtLWorkbenchLifecycleExamples >> reMarkingAnOlderImageShowsTheProblemOnTheRowUntilItRestarts [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-8.3 agent-workbench/client-11.1 agent-workbench/rule-9 a running image whose session package has no world marking (older than the manager) answers the re-marking after a rename with a failure, once per change; the row shows it, the image stays Running, and a restarted image is marked again'>
	| aWorkSession aRunner aMonitor theCalls |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aRunner := aWorkSession environment processRunner.
	aMonitor := aWorkSession workbench monitor.
	aMonitor probe: aWorkSession.
	aRunner
		answer: [ :aSource | 
			self
				failInTheImageWith: 'no GtLWorldMarking: the session package is older than the manager' ]
		toEvaluationsIncluding: 'GtLWorldMarking'.
	aWorkSession controlChannel evaluations removeAll.
	aWorkSession rename: 'Parser fix'.
	aMonitor probe: aWorkSession.
	aMonitor probe: aWorkSession.
	theCalls := aWorkSession controlChannel evaluations
			select: [ :each | each includesSubstring: 'GtLWorldMarking' ].
	self assert: theCalls size equals: 1.
	self
		assert: (theCalls first includesSubstring: 'Smalltalk at: #GtLWorldMarking ifAbsent:').
	self assert: aWorkSession status state equals: GtLWorkSessionState running.
	self
		assert: (aWorkSession status label
				includesSubstring: 'worlds not marked: the image failed: no GtLWorldMarking').
	aRunner evaluationResults removeKey: 'GtLWorldMarking'.
	self assert: aWorkSession stopImage isDone.
	self assert: aWorkSession startImage isDone.
	aMonitor probe: aWorkSession.
	aMonitor probe: aWorkSession.
	self assert: aWorkSession rowProblems isEmpty.
	self
		assert: (aWorkSession status label includesSubstring: 'worlds not marked') not.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchLifecycleExamples >> reallocatedPortsAfterConflict [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-4.5 state table: a port held by another process is a Conflict; Reallocate ports resolves it'>
	| aWorkSession aRunner |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aRunner := aWorkSession environment processRunner.
	aRunner holdPortByForeignProcess: 8300.
	aWorkSession workbench monitor probeAll.
	self assert: aWorkSession status state equals: GtLWorkSessionState conflict.
	self assert: (aWorkSession status allows: #reallocatePorts).
	self assert: aWorkSession reallocatePorts isDone.
	self
		assert: (aWorkSession services collect: [ :each | each port ]) asArray
		equals: #(8301 9300).
	self assert: aWorkSession status state equals: GtLWorkSessionState stopped.
	self
		assert: (aWorkSession descriptor spec serviceNamed: 'mcp') port
		equals: 8301.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchLifecycleExamples >> releaseSessionWithoutYamlComparesItsRecordedRelease [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-3.7 agent-workbench/client-14.1 a session made from a release zip, which has no gtoolkit.yaml, compares the release it recorded at provisioning with the manager''s (found in the live check)'>
	| aWorkSession aManager |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aManager := aWorkSession directory fileSystem / 'manager-image'.
	self writeRelease: 'v1.1.721' in: aManager.
	aWorkSession environment managerDirectory: aManager.
	aWorkSession installation version: 'v1.1.721'.
	self assert: (aWorkSession installation directory / 'gtoolkit.yaml') exists not.
	self assert: aWorkSession versionComparison relation equals: #same.
	self
		assert: aWorkSession versionComparison printString
		equals: 'same as the manager (v1.1.721, manager v1.1.721)'.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchLifecycleExamples >> renameReMarksTheWorldsOnce [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-8.2 agent-workbench/client-8.3 when the title of a work session changes (the user''s rename in the manager), the monitor re-marks the session image''s worlds through the control channel, with one call per change'>
	| aWorkSession aChannel aMonitor theCalls |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aChannel := aWorkSession controlChannel.
	aMonitor := aWorkSession workbench monitor.
	aMonitor probe: aWorkSession.
	aChannel evaluations removeAll.
	aWorkSession rename: 'Parser fix'.
	aMonitor probe: aWorkSession.
	aMonitor probe: aWorkSession.
	theCalls := aChannel evaluations
			select: [ :each | each includesSubstring: 'GtLWorldMarking' ].
	self assert: theCalls size equals: 1.
	self
		assert: (theCalls first
				includesSubstring: 'title: ''Parser fix'' tint: (Color fromHexString: ').
	self
		assert: (GtLWorkSessionDescriptor readFromDirectory: aWorkSession directory) title
		equals: 'Parser fix'.
	^ theCalls
]

{ #category : 'examples' }
GtLWorkbenchLifecycleExamples >> resourcesAndPortsNameWorkSessionsByTheirTitle [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.8 the Resources and Ports views name each work session by its title, with its folder beside it'>
	| aWorkSession aWorkbench aResources aPorts aClaim |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkbench := aWorkSession workbench.
	aResources := aWorkbench gtResourcesFor: GtPhlowEmptyView new.
	self
		assert: ((aResources columns first: 3) collect: [ :each | each title ]) asArray
		equals: #('Work session' 'Folder' 'Image').
	self
		assert: (aResources columns first formatComputation cull: aWorkSession) asString
		equals: aWorkSession title.
	aPorts := aWorkbench portAllocator gtPortsFor: GtPhlowEmptyView new.
	self
		assert: ((aPorts columns collect: [ :each | each title ]) asArray copyFrom: 3 to: 4)
		equals: #('Work session' 'Folder').
	aClaim := aWorkbench portAllocator claims
			detect: [ :each | each workSessionName = aWorkSession name ].
	self
		assert: ((aPorts columns at: 3) formatComputation cull: aClaim) asString
		equals: aWorkSession title.
	self
		assert: (aWorkbench portAllocator titleOfWorkSessionNamed: 'session-gone')
		equals: 'session-gone'.
	self assert: aWorkSession title ~= aWorkSession name.
	^ aResources
]

{ #category : 'examples - hooks' }
GtLWorkbenchLifecycleExamples >> resumeAfterASelfUpdateRunsTheManagerHooksOnTheRestartedImage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-10.5 agent-workbench/client-4.3 after the session image updated itself and the manager adopted the restarted image, Resume after a self-update runs the manager hooks'' resume steps on it: a client-shaped daemon hook gives it the port of the manager-started daemon again'>
	| aWorkSession aRunner aResume aPort theEvaluations |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	self assert: aWorkSession stopAgent isDone.
	self assert: aWorkSession stopImage isDone.
	aWorkSession spec managerHooks: {GtLExampleDaemonHook new}.
	self assert: aWorkSession startImage isDone.
	self
		assert: ((aWorkSession workbench registry kindAt: #resumeAfterSelfUpdate)
				refusalReasonIn: aWorkSession status) notNil.
	aPort := (aWorkSession services detect: [ :each | each name = 'daemon' ])
			boundPort.
	aRunner := aWorkSession environment processRunner.
	aRunner crash: aWorkSession imageIdentity.
	aRunner spawnDetached: aWorkSession imageCommand.
	aWorkSession workbench monitor probeAll.
	self assert: aWorkSession status state equals: GtLWorkSessionState adopted.
	aResume := aWorkSession submitOperation: #resumeAfterSelfUpdate.
	self assert: aResume isDone description: [ aResume summary ].
	self
		assert: (aResume steps collect: [ :each | each label ]) asArray
		equals: #('Check the restarted image' 'Give the restarted image the daemon port').
	theEvaluations := aWorkSession controlChannel evaluations.
	self
		assert: (theEvaluations
				anySatisfy: [ :each | each includesSubstring: '#DaemonPort put: ' , aPort printString ]).
	self
		assert: aResume steps last message
		equals: 'the restarted image uses daemon port ' , aPort printString.
	^ aResume
]

{ #category : 'examples' }
GtLWorkbenchLifecycleExamples >> retriedIncompleteWorkSession [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-3.8 an incomplete work session (create cancelled) is retried up to a ready image'>
	| aWorkSession aRetry |
	aWorkSession := GtLWorkbenchExamples new cancelStopsTheChildProcess workSession.
	aWorkSession environment scheduler: GtLSynchronousScheduler new.
	aWorkSession environment processRunner longBehavior: #succeeds.
	aWorkSession workbench monitor probeAll.
	self assert: aWorkSession status state equals: GtLWorkSessionState incomplete.
	self
		assert: (aWorkSession toolbarActions collect: [ :each | each key ])
		equals: #(#retry #changeCodeSync #delete #deleteWithAgentFolder).
	aRetry := aWorkSession retry.
	self assert: aRetry isDone description: [ aRetry summary ].
	self assert: aWorkSession status state equals: GtLWorkSessionState running.
	self assert: aWorkSession status agentState equals: #none.
	^ aRetry
]

{ #category : 'examples' }
GtLWorkbenchLifecycleExamples >> saveTimeoutIsASettingOfItsOwn [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-10.1 agent-workbench/rule-13 how long Stop waits for an image that saves itself is a setting of its own (saveTimeoutSeconds), persisted with the others; without it the save waits as long as an image start'>
	| aDictionary aSettings aWritten |
	aDictionary := Dictionary new
			at: 'imageStartTimeoutSeconds' put: 60;
			at: 'saveTimeoutSeconds' put: 300;
			yourself.
	aSettings := GtLWorkbenchSettings new
			readFromDictionary: aDictionary;
			yourself.
	self assert: aSettings saveTimeout equals: 300 seconds.
	self assert: aSettings imageStartTimeout equals: 60 seconds.
	aWritten := aSettings asDictionary.
	self assert: (aWritten at: 'saveTimeoutSeconds') equals: 300.
	self
		assert: (aWritten associations count: [ :each | each key = 'saveTimeoutSeconds' ])
		equals: 1.
	self
		assert: GtLWorkbenchSettings new saveTimeout
		equals: GtLWorkbenchSettings new imageStartTimeout.
	^ aSettings
]

{ #category : 'examples - strategies' }
GtLWorkbenchLifecycleExamples >> servicesAreStartedByTheImageOnly [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-4.1 agent-workbench/request-9.10 a service of the spec is started by the session image; a manager-started service is a manager hook: a service spec has no starter'>
	| aDictionary aService |
	aDictionary := (GtLServiceSpec mcp
			port: 8300;
			yourself) asSpecDictionary.
	self assert: (aDictionary includesKey: 'starter') not.
	aService := GtLServiceSpec fromSpecDictionary: aDictionary.
	self assert: aService isMcp.
	self assert: aService port equals: 8300.
	self assert: aService asSpecDictionary equals: aDictionary.
	^ aService
]

{ #category : 'examples' }
GtLWorkbenchLifecycleExamples >> sessionImageRunsInItsWorkSessionFolder [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-2.3 the session image runs with its work session''s folder, which holds its copy, as its working directory, so that relative paths resolve to the copy and never to the main installation'>
	| aWorkSession aRunner |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aRunner := aWorkSession environment processRunner.
	self
		assert: (aRunner
				workingDirectoryOf: aWorkSession imageController imageProcess identity pid)
		equals: aWorkSession directory fullName.
	self
		assert: (aWorkSession installation directory isContainedBy: aWorkSession directory).
	^ aWorkSession
]

{ #category : 'examples - stop' }
GtLWorkbenchLifecycleExamples >> shutdownOfACrashedImageSaysTheImageIsNotRunning [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-7.1 Shut down of a crashed image (image down, agent alive) says that the image process is not running, not that it cannot save because it never reported ready'>
	| aWorkSession aPlan |
	aWorkSession := GtLWorkbenchExamples new crashedImageWithLiveAgent.
	aPlan := (aWorkSession actions detect: [ :each | each key = #shutdown ]) plan.
	self
		assert: ((aPlan steps detect: [ :each | each label beginsWith: 'Quit image' ]) label)
		equals: 'Quit image (not running: nothing to quit)'.
	^ aPlan
]

{ #category : 'examples - stop' }
GtLWorkbenchLifecycleExamples >> shutdownStopsTheAgentWithTheStepOfStopAgent [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-7.1 Shut down stops a live agent with the step of Stop agent, so both say the same; an agent that is not alive is decided, not a failure'>
	| aShutdown aStop aStepOf |
	aStepOf := [ :anOperation | anOperation steps detect: [ :each | each label = 'Stop agent' ] ].
	aShutdown := GtLWorkbenchExamples new createdWorkSession submitOperation: #shutdown.
	aStop := GtLWorkbenchExamples new createdWorkSession stopAgent.
	self assert: aShutdown isDone description: [ aShutdown summary ].
	self assert: aStop isDone description: [ aStop summary ].
	self assert: (aStepOf value: aShutdown) message equals: (aStepOf value: aStop) message.
	self assert: ((aStepOf value: aShutdown) message beginsWith: '#') not.
	aShutdown := GtLWorkbenchExamples new stoppedWorkSession in: [ :aWorkSession | 
			(GtLImageStopStepBuilder workSession: aWorkSession)
				in: [ :anImageStop | aWorkSession newOperation: #shutdown building: [ :anOperation | anImageStop addShutdownStepsTo: anOperation ] ] ].
	aShutdown buildSteps.
	self assert: (aStepOf value: aShutdown) intent equals: 'stops the live agent run, if there is one'.
	^ aShutdown
]

{ #category : 'examples' }
GtLWorkbenchLifecycleExamples >> startHandsTheImageOverOnlyAtItsVerifiedControlChannel [
	"A Start whose image reports ready but serves no control channel fails before its commit point, so it stops the image it spawned. A Start that connects hands the image over and leaves it running."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 one commit-point definition; Start image hands over at Connect control channel'>
	| aWorkSession aRunner aFailed aStart |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aRunner := aWorkSession environment processRunner.
	aRunner imageBehavior: #servesNoControlChannel.
	aFailed := aWorkSession submitOperation: #startImage.
	self assert: aFailed isFailed.
	self assert: aFailed failedStep label equals: 'Connect control channel'.
	self assert: aFailed handedOver isEmpty.
	self
		assert: ((aRunner processesOfKind: #image)
				noneSatisfy: [ :each | each identity isAliveIn: aRunner ]).
	aRunner imageBehavior: nil.
	aStart := aWorkSession submitOperation: #startImage.
	self assert: aStart isDone.
	self assert: aStart handedOver size equals: 1.
	self assert: (aStart handedOver first isAliveIn: aRunner).
	^ aStart
]

{ #category : 'examples' }
GtLWorkbenchLifecycleExamples >> startWithAGtWindowMakesAHeadlessSessionInteractive [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.8 a headless image cannot show a window later: its Open a GT window says to stop it and use Start with a GT window, which, in the states of Start image (a Claude in Terminal may stay alive), checks that no image of the installation runs before it changes anything, then starts the image with a GT VM and one marked world and keeps them in the descriptor'>
	| aRequest anOperation aWorkSession aRunner aStart aByHand |
	aRequest := GtLWorkbenchExamples new request.
	aRequest useWindowChoice: #headless.
	anOperation := aRequest workbench create: aRequest.
	self assert: anOperation isDone description: [ anOperation summary ].
	aWorkSession := anOperation workSession.
	aRunner := aWorkSession environment processRunner.
	self
		assert: ((aRunner processesOfKind: #image) first command arguments
				includes: '--interactive') not.
	self
		assert: (aWorkSession status refusalReasonFor: #openWorld)
		equals: 'the image was started headless: it cannot show a world; stop it and use Start with a GT window'.
	self
		assert: (aWorkSession status refusalReasonFor: #closeWorlds)
		equals: 'the image was started headless: it cannot show a world'.
	self assert: aWorkSession stopImage isDone.
	self
		assert: aWorkSession status state
		equals: GtLWorkSessionState imageDownAgentAlive.
	self assert: (aWorkSession status refusalReasonFor: #startWithWindow) isNil.
	aRunner imageBehavior: #startupPending.
	aByHand := aRunner spawnDetached: aWorkSession imageCommand.
	aRunner imageBehavior: #ready.
	aStart := aWorkSession startWithAGtWindow.
	self assert: aStart isFailed.
	self
		assert: aStart failedStep label
		equals: 'Check that no image of the installation runs'.
	self assert: aWorkSession spec vmMode equals: #headless.
	self assert: aWorkSession descriptorOnDisk spec vmMode equals: #headless.
	aRunner signal: 'TERM' pid: aByHand pid.
	aStart := aWorkSession startWithAGtWindow.
	self assert: aStart isDone description: [ aStart summary ].
	self
		assert: ((aStart steps first: 2) collect: [ :each | each label ]) asArray
		equals: #('Check that no image of the installation runs' 'Choose a GT window').
	self
		assert: ((aRunner processesOfKind: #image) last command arguments
				includes: '--interactive').
	self assert: aWorkSession spec vmMode equals: #interactive.
	self assert: aWorkSession spec initialWorlds equals: #oneMarkedWorld.
	self
		assert: (aWorkSession descriptorOnDisk spec
				in: [ :aSpec | aSpec vmMode -> aSpec initialWorlds ])
		equals: #interactive -> #oneMarkedWorld.
	self assert: (aWorkSession status refusalReasonFor: #openWorld) isNil.
	self assert: aWorkSession stopImage isDone.
	self
		assert: (aWorkSession status refusalReasonFor: #startWithWindow)
		equals: 'the image starts with a GT VM already: use Start image, then Open a GT window'.
	^ aWorkSession
]

{ #category : 'examples - stop' }
GtLWorkbenchLifecycleExamples >> stopOfAStartupFailedImageQuitsWithoutSaving [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-10.1 an image whose startup failed is not saved at Stop: the plan quits it without saving and says so, and the image does not save'>
	| aWorkSession aStatus aChannel aPlan aStop |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	self assert: aWorkSession stopAgent isDone.
	aStatus := GtLImageStatus readFromDirectory: aWorkSession directory.
	aStatus
		step: 'Start MCP server (mcp)'
			state: #failed
			fatal: true
			message: 'port 8300 is taken';
		state: #failed.
	aStatus writeToDirectory: aWorkSession directory.
	aWorkSession workbench monitor probe: aWorkSession.
	self
		assert: aWorkSession status state
		equals: GtLWorkSessionState startupFailed.
	aChannel := aWorkSession controlChannel.
	aPlan := self planOf: #stopImage in: aWorkSession.
	self
		assert: aPlan steps first label
		equals: 'Quit image (cannot save: its startup failed)'.
	aStop := aWorkSession stopImage.
	self assert: aStop isDone description: [ aStop summary ].
	self
		assert: (aChannel evaluations
				noneSatisfy: [ :each | each includesSubstring: 'snapshot: true' ]).
	^ aPlan
]

{ #category : 'examples' }
GtLWorkbenchLifecycleExamples >> stopSavesTheImageThroughTheControlChannel [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-10.1 agent-workbench/rule-13 Stop image saves the image through the control channel when it can, as a traced step that waits until the image is gone, so the session''s own work is in the image at its next start'>
	| aWorkSession aChannel aPlan aStop theTrace |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aChannel := aWorkSession controlChannel.
	self assert: aWorkSession stopAgent isDone.
	aPlan := self planOf: #stopImage in: aWorkSession.
	self
		assert: (aPlan steps collect: [ :each | each label ]) asArray
		equals: #('Save and quit image' 'Wait until the image process ended').
	aStop := aWorkSession stopImage.
	self assert: aStop isDone description: [ aStop summary ].
	self
		assert: (aChannel evaluations
				anySatisfy: [ :each | each includesSubstring: 'snapshot: true andQuit: true' ]).
	self
		assert: (aChannel evaluations
				noneSatisfy: [ :each | each includesSubstring: 'snapshot: false' ]).
	theTrace := aStop steps first record entries
			collect: [ :each | each description ].
	self
		assert: (theTrace
				anySatisfy: [ :each | each includesSubstring: 'the image to save itself and quit' ]).
	self
		assert: (theTrace
				anySatisfy: [ :each | each includesSubstring: 'saved itself and quit' ]).
	self assert: aWorkSession status state equals: GtLWorkSessionState stopped.
	self assert: aWorkSession startImage isDone.
	^ aStop
]

{ #category : 'examples' }
GtLWorkbenchLifecycleExamples >> stopStepsAreBuiltByTheImageStopStepBuilderNotByTheWorkSession [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-10.1 the steps of Stop image, Kill image and Shut down are built by one step builder, GtLImageStopStepBuilder, and those of Start image, Retry, and Start and continue by GtLImageStartStepBuilder; the registry kinds ask them, and the work session keeps its state, its facts and the controllers the steps use'>
	| aWorkSession aStop theLabels |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aStop := GtLImageStopStepBuilder workSession: aWorkSession.
	self assert: aStop stopsBySaving.
	theLabels := [ :aKey | 
		((GtLWorkSessionAction
			kind: (aWorkSession workbench registry kindAt: aKey)
			workSession: aWorkSession) plan steps collect: [ :each | each label ])
			asArray ].
	self
		assert: (theLabels value: #shutdown)
		equals: #('Stop agent' 'Find the image process' 'Save and quit image' 'Wait until the image process ended').
	self
		assert: (theLabels value: #stopImage)
		equals: #('Save and quit image' 'Wait until the image process ended').
	self
		assert: (theLabels value: #killImage)
		equals: #('Kill image' 'Wait until the image process ended' 'Keep the unsaved work').
	self
		assert: (#(#addStopImageStepsTo: #addKillImageStepsTo: #addShutdownStepsTo: #imageSaveRefusal #quitLabel #addStartImageStepsTo: #addInstallationStepsTo: #addRetryStepsTo:)
				noneSatisfy: [ :each | GtLWorkSession canUnderstand: each ]).
	^ aStop
]

{ #category : 'examples - stop' }
GtLWorkbenchLifecycleExamples >> stopWithoutAVerifiedChannelSaysItCannotSave [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-10.1 agent-workbench/rule-13 a Stop image plan is built from the facts it acts on: a channel lost after the plan promised a save fails the save step and leaves the image running; without a verified channel the plan says before it runs that the image cannot save and that its unsaved work is kept for its next start'>
	| aWorkSession anAction aSavePlan aFailed aQuitPlan aQuit |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	self assert: aWorkSession stopAgent isDone.
	anAction := GtLWorkSessionAction
			kind: (aWorkSession workbench registry kindAt: #stopImage)
			workSession: aWorkSession.
	aSavePlan := anAction plan.
	self assert: aSavePlan steps first label equals: 'Save and quit image'.
	aWorkSession controlChannel close.
	aFailed := anAction confirm: aSavePlan.
	self assert: aFailed isFailed description: [ aFailed summary ].
	self
		assert: (aFailed failure messageText includesSubstring: 'cannot save itself now').
	self
		assert: (aWorkSession environment processRunner processesOfKind: #image) size
		equals: 1.
	aWorkSession controlChannel close.
	aQuitPlan := anAction plan.
	self
		assert: aQuitPlan steps first label
		equals: 'Quit image (cannot save: no verified control channel)'.
	self
		assert: (aQuitPlan steps first planText includesSubstring: 'is kept for its next start').
	aQuit := anAction confirm: aQuitPlan.
	self assert: aQuit isDone description: [ aQuit summary ].
	self
		assert: (aWorkSession environment processRunner processesOfKind: #image) isEmpty.
	^ aQuitPlan
]

{ #category : 'examples - stop' }
GtLWorkbenchLifecycleExamples >> stopWithoutSavingCountsTheKeptChanges [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-13 agent-workbench/client-10.1 the plan of Stop without saving counts the session''s own changes since its latest start, from its Epicea stores, and keeps them for its next start, and says that the rest of what changed in the image since its latest save is lost; Kill counts the same changes and keeps them too'>
	| aWorkSession aStop aKill |
	aWorkSession := GtLWorkbenchLifecycleExamples new
			stoppedWorkSessionWithOwnChanges.
	aStop := self planOf: #stopImageWithoutSaving in: aWorkSession.
	self
		assert: (aStop steps detect: [ :each | each isCommitPoint ]) label
		equals: 'Quit image (not running: nothing to quit)'.
	self
		assert: ((aStop steps detect: [ :each | each isCommitPoint ]) planText
				includesSubstring: 'what changed in it since its latest save is lost, except its own code changes: its unsaved work (1 own change since its latest start) is kept for its next start').
	self assert: aStop losesWork not.
	aKill := self planOf: #killImage in: aWorkSession.
	self
		assert: (aKill steps first planText
				includesSubstring: 'its own work that Epicea wrote (1 own change since its latest start) is kept for its next start').
	^ aStop
]

{ #category : 'examples - stop' }
GtLWorkbenchLifecycleExamples >> stopWithoutSavingIsALifecycleActionWithItsPlan [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-13 agent-workbench/request-4.7 stopping without saving is a choice of each stop, not a setting of the session: Lifecycle › Image offers Stop without saving after Stop image, shows its plan first, and quits through the control channel without saving'>
	| aWorkSession aChannel aStop |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	self
		assert: ((GtLWorkSessionAction menuGroups detect: [ :each | each key = #Image ]) value
				copyFrom: 3
				to: 4)
		equals: #(#stopImage #stopImageWithoutSaving).
	self
		assert: (aWorkSession actions detect: [ :each | each key = #stopImageWithoutSaving ])
				menuBehaviour
		equals: #showsItsPlan.
	self
		assert: (aWorkSession workbench registry kindAt: #stopImageWithoutSaving)
				isToolbarAction not.
	aChannel := aWorkSession controlChannel.
	self assert: aWorkSession stopAgent isDone.
	aStop := aWorkSession stopImageWithoutSaving.
	self assert: aStop isDone description: [ aStop summary ].
	self
		assert: (aChannel evaluations
				noneSatisfy: [ :each | each includesSubstring: 'snapshot: true' ]).
	self
		assert: (aChannel evaluations
				anySatisfy: [ :each | each includesSubstring: 'snapshot: false andQuit: true' ]).
	self assert: aWorkSession status state equals: GtLWorkSessionState stopped.
	^ aStop
]

{ #category : 'fixtures' }
GtLWorkbenchLifecycleExamples >> stoppedWorkSessionWithOwnChanges [
	"A stopped work session whose installation holds Epicea changes of two VM sessions with their baselines, and the report of a replay whose logged changes are not the session's own."

	| aWorkSession anOmbuDirectory aFirst aSecond aReport |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	anOmbuDirectory := (aWorkSession installation directory / 'pharo-local'
			/ 'ombu-sessions') ensureCreateDirectory.
	aFirst := GtLFakeEpiceaLogAccess new.
	aFirst add: (EpMethodAddition method: GtLEpiceaBaseline >> #vmSessionId).
	aFirst add: (EpMethodAddition method: GtLChangesApplyReport >> #summary).
	aFirst add: (EpMethodAddition method: GtLSentChanges >> #files).
	aFirst add: (EpClassRemoval class: GtLFakeSessionImageEnvironment).
	(GtLEpiceaChangesFile on: anOmbuDirectory / 'Pharo-vm1.ombu')
		write: aFirst log entries.
	aSecond := GtLFakeEpiceaLogAccess new.
	aSecond add: (EpMethodAddition method: GtLEpiceaBaseline >> #vmSessionId).
	aSecond
		add: (EpBehaviorNameChange
				oldName: #GtLOldApplyReport
				newName: #GtLChangesApplyReport
				class: GtLChangesApplyReport).
	(GtLEpiceaChangesFile on: anOmbuDirectory / 'Pharo-vm2.ombu')
		write: aSecond log entries.
	(GtLEpiceaBaseline
		vmSessionId: 'vm-1'
		head: 'Pharo-vm1:''1'''
		at: aWorkSession now) writeIn: aWorkSession directory.
	(GtLEpiceaBaseline
		vmSessionId: 'vm-2'
		head: 'Pharo-vm2:''1'''
		at: aWorkSession now + 1 hour) writeIn: aWorkSession directory.
	aReport := GtLChangesApplyReport new
			fileName: 'unsaved-1.ombu';
			vmSessionId: 'vm-1';
			appliedAt: aWorkSession now;
			loggedAfter: 'Pharo-vm1:''2''' upTo: 'Pharo-vm1:''3''';
			yourself.
	(aWorkSession directory / 'changes' / 'reports' / 'vm-1') ensureCreateDirectory.
	(GtLAtomicFile
		on: aWorkSession directory / 'changes' / 'reports' / 'vm-1'
				/ 'unsaved-1.report.json') writeJson: aReport asDictionary.
	^ aWorkSession
]

{ #category : 'examples - catalog' }
GtLWorkbenchLifecycleExamples >> twoTimestampNamedCreatesInTheSameSecondBothSucceed [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-2.1 every naming policy gives a new name on each retry; two Creates of a client that names sessions run_<unix seconds> in the same second both succeed, with distinct names'>
	| aWorkbench aFirst aSecond |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	(aWorkbench profileNamed: 'Fake installation + Claude in Terminal')
		namingPolicy: (GtLTimestampNamingPolicy new prefix: 'run_').
	aFirst := aWorkbench create: (GtLWorkbenchExamples new requestIn: aWorkbench).
	aSecond := aWorkbench create: (GtLWorkbenchExamples new requestIn: aWorkbench).
	self assert: aFirst isDone description: [ aFirst summary ].
	self assert: aSecond isDone description: [ aSecond summary ].
	self assert: aSecond workSession name equals: aFirst workSession name , '-2'.
	aWorkbench refresh.
	self assert: aWorkbench workSessions size equals: 2.
	^ aWorkbench
]

{ #category : 'examples' }
GtLWorkbenchLifecycleExamples >> updateCarriesTheSessionsOwnWorkIntoTheNewImage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-10.4 Update replaces the image; its plan carries the session''s own changes since its first start into the new image as a sent file that every start replays'>
	| aWorkSession aPlan aCarry anUpdate aSent |
	aWorkSession := GtLWorkbenchLifecycleExamples new
			stoppedWorkSessionWithOwnChanges.
	self
		assert: (aWorkSession spec startupSteps noneSatisfy: [ :each | each appliesSentChanges ]).
	aPlan := self planOf: #updateImage in: aWorkSession.
	aCarry := aPlan steps
			detect: [ :each | each label = 'Carry the session''s own work' ].
	self
		assert: (aCarry planText includesSubstring: '3 own changes since its first start').
	self
		assert: (aPlan steps indexOf: aCarry)
				< (aPlan steps
						indexOf: (aPlan steps detect: [ :each | each label = 'Swap in the new image' ])).
	anUpdate := aWorkSession updateImage.
	self assert: anUpdate isDone description: [ anUpdate summary ].
	aSent := GtLSentChanges in: aWorkSession directory.
	self assert: (aSent includes: 'carried-1.ombu').
	self
		assert: (GtLEpiceaChangesFile on: aWorkSession directory / 'changes' / 'carried-1.ombu')
				entries size
		equals: 3.
	self
		assert: (GtLWorkSessionDescriptor readFromDirectory: aWorkSession directory) spec
				startupSteps first appliesSentChanges.
	^ anUpdate
]

{ #category : 'examples - update' }
GtLWorkbenchLifecycleExamples >> updateFailsWhenTheOwnWorkCannotBeRead [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-10.4 when the session''s own work cannot be read, the Update plan says so, the carry step fails and the old image is not replaced'>
	| aWorkSession aStores aPlan aCarry anUpdate |
	aWorkSession := GtLWorkbenchLifecycleExamples new
			stoppedWorkSessionWithOwnChanges.
	aStores := aWorkSession installation directory / 'pharo-local'
			/ 'ombu-sessions'.
	aStores ensureDeleteAll.
	aStores
		writeStreamDo: [ :aStream | aStream nextPutAll: 'a file where the Epicea stores should be' ].
	aPlan := self planOf: #updateImage in: aWorkSession.
	aCarry := aPlan steps
			detect: [ :each | each label = 'Carry the session''s own work' ].
	self assert: (aCarry planText includesSubstring: 'not readable now').
	anUpdate := aWorkSession updateImage.
	self assert: anUpdate isFailed.
	self assert: anUpdate failedStep label equals: 'Carry the session''s own work'.
	self
		assert: (anUpdate steps detect: [ :each | each label = 'Swap in the new image' ]) isDone
				not.
	self
		assert: aWorkSession installation directory
		equals: aWorkSession directory / 'image'.
	self assert: (aWorkSession directory / 'image.new') exists not.
	self assert: aStores isFile.
	^ anUpdate
]

{ #category : 'examples - update' }
GtLWorkbenchLifecycleExamples >> updateRefusesToWriteOverAnUnreadableSentRecord [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-10.4 an unreadable sent.json is never written over: the carry of an Update fails with the reason, the record keeps its bytes, and the row shows the problem'>
	| aWorkSession aRecord theBytes anUpdate |
	aWorkSession := self stoppedWorkSessionWithOwnChanges.
	aRecord := aWorkSession directory / 'changes' / 'sent.json'.
	aRecord ensureDelete
		writeStreamDo: [ :aStream | 
			aStream
				nextPutAll: '{"formatVersion":1,"files":[{"name":"carried-1.ombu"},{"name":"unsaved-1.om' ].
	theBytes := aRecord contents.
	anUpdate := aWorkSession updateImage.
	self assert: anUpdate isFailed.
	self assert: anUpdate failedStep label equals: 'Carry the session''s own work'.
	self
		assert: (anUpdate failure messageText includesSubstring: 'sent.json is unreadable').
	self assert: aRecord contents equals: theBytes.
	self assert: (aWorkSession directory / 'changes' / 'carried-1.ombu') exists not.
	aWorkSession workbench monitor probe: aWorkSession.
	self
		assert: aWorkSession status state
		equals: GtLWorkSessionState descriptorProblem.
	self
		assert: (aWorkSession facts descriptorProblems
				anySatisfy: [ :each | each includesSubstring: 'sent.json is unreadable' ]).
	^ anUpdate
]

{ #category : 'examples - update' }
GtLWorkbenchLifecycleExamples >> updateWhoseNewImageFailsToStartKeepsTheCarriedWork [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-10.4 when the new image of an Update fails to start after the swap, the carried work and its sent record stay: the new image replays them at its next start'>
	| aWorkSession anUpdate |
	aWorkSession := GtLWorkbenchLifecycleExamples new
			stoppedWorkSessionWithOwnChanges.
	aWorkSession environment processRunner imageBehavior: #exitsAtOnce.
	anUpdate := aWorkSession updateImage.
	self assert: anUpdate isFailed.
	self assert: anUpdate failedStep label equals: 'Wait until the image is ready'.
	self
		assert: (anUpdate steps detect: [ :each | each label = 'Swap in the new image' ]) isDone.
	self
		assert: ((GtLSentChanges in: aWorkSession directory) includes: 'carried-1.ombu').
	self assert: (aWorkSession directory / 'changes' / 'carried-1.ombu') exists.
	^ anUpdate
]

{ #category : 'examples - views' }
GtLWorkbenchLifecycleExamples >> workbenchTableShowsTheContextAndTokensOfTheCurrentConversation [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-3.7 (found by the live check): the Table''s Context and Output tokens come from the current conversation''s activity snapshot, a dictionary the descriptor keeps; a work session without a conversation shows a dash for them; both read compact, as the cards show them'>
	| aWorkSession aWorkbench aConversation |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aWorkbench := aWorkSession workbench.
	self
		assert: (GtLWorkbenchExamples new tableCell: 'Context' of: aWorkSession)
		equals: '—'.
	self
		assert: (GtLWorkbenchExamples new tableCell: 'Output tokens' of: aWorkSession)
		equals: '—'.
	aConversation := GtLAgentConversation
			fromDictionary: (Dictionary new
					at: 'conversationId' put: 'c-table';
					at: 'identityMode' put: 'preAssigned';
					at: 'activity'
						put: (Dictionary new
								at: 'contextSize' put: 22072;
								at: 'outputTokens' put: 14490;
								yourself);
					at: 'runs'
						put: {Dictionary new
									at: 'launchId' put: 'l-table';
									at: 'launchMode' put: 'terminal';
									at: 'prompt' put: 'Reply with the word READY and nothing else.';
									at: 'startedAt' put: '2026-12-03T16:55:44+01:00';
									at: 'outcome' put: 'started';
									yourself};
					yourself)
			in: aWorkbench layout.
	aWorkSession agent setWorkSession: aWorkSession conversations: {aConversation}.
	self assert: aWorkSession currentConversation == aConversation.
	self
		assert: (GtLWorkbenchExamples new tableCell: 'Context' of: aWorkSession)
		equals: '22.1k tokens'.
	self
		assert: (GtLWorkbenchExamples new tableCell: 'Output tokens' of: aWorkSession)
		equals: '14.5k'.
	^ aWorkbench gtWorkSessionsFor: GtPhlowEmptyView new
]

{ #category : 'examples' }
GtLWorkbenchLifecycleExamples >> workbenchTableShowsWhichSessionsAreOlderThanTheManager [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-3.7 agent-workbench/request-4.4 the workbench Table answers which sessions are older than the manager, with the columns the user asked for: state, now, context, output tokens, version, ports and created; the Table shows the glance status as a badge column next to the state'>
	| aWorkSession aView |
	aWorkSession := self olderCopyShowsOlderThanTheManager.
	self
		assert: aWorkSession versionComparison tableText
		equals: 'v1.1.721 · older than the manager'.
	self
		assert: (GtLVersionComparison session: 'v1.1.725' manager: 'v1.1.725') tableText
		equals: 'v1.1.725'.
	aView := aWorkSession workbench gtWorkSessionsFor: GtPhlowEmptyView new.
	self
		assert: ((aView columns collect: [ :each | each title asString ])
				reject: [ :each | each isEmpty ]) asArray
		equals: #('Title' 'Status' 'Image' 'Now' 'Context' 'Output tokens' 'Version' 'Ports' 'Created').
	^ aView
]

{ #category : 'examples' }
GtLWorkbenchLifecycleExamples >> worldsOpenOneMarkedWorldAndCloseAll [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-4.4 agent-workbench/client-9 Running: a running image started with a GT window offers Open a GT window (exactly one, marked with the session''s title and colour) and Close all worlds, through the control channel, as traced commit points; a headless image refuses both'>
	| aWorkSession aRunner theCalls anOpen aClose aHeadless |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aRunner := aWorkSession environment processRunner.
	aRunner
		answer: [ :aSource | 'opened 1 marked world' ]
		toEvaluationsIncluding: 'openOneWorld'.
	aRunner
		answer: [ :aSource | 'closed 1 world(s)' ]
		toEvaluationsIncluding: 'closeAll'.
	anOpen := aWorkSession submitOperation: #openWorld.
	self assert: anOpen isDone description: [ anOpen summary ].
	self assert: anOpen steps size equals: 1.
	self assert: anOpen steps first isCommitPoint.
	self assert: anOpen steps first message equals: 'opened 1 marked world'.
	aClose := aWorkSession submitOperation: #closeWorlds.
	self assert: aClose isDone description: [ aClose summary ].
	self assert: aClose steps first message equals: 'closed 1 world(s)'.
	theCalls := aWorkSession controlChannel evaluations
			select: [ :each | 
				(each includesSubstring: 'openOneWorld')
					or: [ each includesSubstring: 'closeAll' ] ].
	self assert: theCalls size equals: 2.
	self
		assert: (theCalls
				allSatisfy: [ :each | 
					each
						includesSubstring: 'title: ''Fix the debugger'' tint: (Color fromHexString: ''E8F0FE'')' ]).
	self assert: aWorkSession status state equals: GtLWorkSessionState running.
	aHeadless := GtLWorkbenchExamples new createdWorkSession.
	aHeadless spec vmMode: #headless.
	self
		assert: ((aHeadless workbench registry kindAt: #openWorld)
				refusalReasonIn: aHeadless status)
		equals: 'the image was started headless: it cannot show a world; stop it and use Start with a GT window'.
	self
		assert: ((aHeadless workbench registry kindAt: #closeWorlds)
				refusalReasonIn: aHeadless status)
		equals: 'the image was started headless: it cannot show a world'.
	^ anOpen
]

{ #category : 'examples' }
GtLWorkbenchLifecycleExamples >> writeRelease: aRelease in: aDirectory [
	| theNumbers |
	theNumbers := (aRelease copyWithout: $v) substrings: '.'.
	aDirectory ensureCreateDirectory.
	(aDirectory / 'gtoolkit.yaml')
		ensureDelete;
		writeStreamDo: [ :aStream | 
			aStream
				nextPutAll: 'image_version:';
				lf;
				nextPutAll: '  major: ' , theNumbers first;
				lf;
				nextPutAll: '  minor: ' , theNumbers second;
				lf;
				nextPutAll: '  patch: ' , theNumbers third;
				lf ]
]
