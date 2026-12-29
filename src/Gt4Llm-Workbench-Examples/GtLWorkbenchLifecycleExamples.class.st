"
I test the lifecycle of a work session end to end on fakes: Create, Start, the stops, Shut down and Update, and the rows and views on the way.

They run on a memory workbench with fake processes ({{gtClass:GtLFakeWorkbenchProcesses}}), whose image start runs the agent image's startup in this image; no real image, agent or terminal starts. They cover:
- Start hands the image over only at its verified control channel, Start with a GT window makes a headless session interactive, and Start and continue continues the conversation ({{gtMethod:GtLWorkbenchLifecycleExamples>>#startHandsTheImageOverOnlyAtItsVerifiedControlChannel}})
- Stop image saves through the verified control channel and runs the lifecycle hooks before the quit ({{gtMethod:GtLWorkbenchLifecycleExamples>>#stopSavesTheImageThroughTheControlChannel}})
- Kill never saves, and Kill and Stop without saving keep the work they can read for the next start and say what they lose ({{gtMethod:GtLWorkbenchLifecycleExamples>>#killNeverSavesAndItsPlanSaysWhatIsLost}})
- Shut down stops the agent with the step of Stop agent, and says when the image is not running ({{gtMethod:GtLWorkbenchLifecycleExamples>>#shutdownStopsTheAgentWithTheStepOfStopAgent}})
- Update carries the session's own work into the new image, never twice, and a failed swap removes the carried work again ({{gtMethod:GtLWorkbenchLifecycleExamples>>#updateCarriesTheSessionsOwnWorkIntoTheNewImage}})
- a Create cancelled before its folder leaves no row, one cancelled after it leaves a row that Retry completes ({{gtMethod:GtLWorkbenchLifecycleExamples>>#retryRepairsTheCreateItCompletes}})
- a plan shown before another operation ran is stale and refused ({{gtMethod:GtLWorkbenchLifecycleExamples>>#aStalePlanIsRefusedAndTheImageKeepsRunning}})
- the state table offers a way out: an unresponsive image can be killed, a port conflict reallocated and a live image of an incomplete installation stopped ({{gtMethod:GtLWorkbenchLifecycleExamples>>#reallocatedPortsAfterConflict}})
- a running image with a GT window opens one marked world or closes all, a headless one refuses, and a rename marks the worlds again ({{gtMethod:GtLWorkbenchLifecycleExamples>>#worldsOpenOneMarkedWorldAndCloseAll}})
- the agent image runs in its session folder, has the bootstrap packages it needs and reads `session.json` without the baseline ({{gtMethod:GtLWorkbenchLifecycleExamples>>#agentImageExportHoldsEveryPackageItNeeds}})
- secrets stay out of the session folder and the trace ({{gtMethod:GtLWorkbenchLifecycleExamples>>#agentSecretsStayOutOfTheSessionFolderAndTheTrace}})
- the workbench's table shows the context of each current conversation and which work sessions are older than the workbench image, and the workbench agent's wrapper holds no value and runs the agent kind's command line ({{gtMethod:GtLWorkbenchLifecycleExamples>>#workbenchTableShowsWhichSessionsAreOlderThanTheWorkbenchImage}}, {{gtMethod:GtLWorkbenchLifecycleExamples>>#workbenchAgentWrapperUsesTheAgentKindsCommandLine}})
- a guard over the workbench packages checks that every class has a comment and that no comment tells the history of the work that made it, such as its plan ids ({{gtMethod:GtLWorkbenchLifecycleExamples>>#everyClassOfTheWorkbenchPackagesSaysWhatItIs}})

Delete is in {{gtClass:GtLWorkbenchDeleteExamples}}.

[the `gtExample` preview line(s) at the end stay as they are]
"
Class {
	#name : 'GtLWorkbenchLifecycleExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Operations',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Operations'
}

{ #category : 'examples' }
GtLWorkbenchLifecycleExamples >> aFailedWorldMarkingEndsWithTheImage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-8.3 agent-workbench/client-4.4 a re-marking that failed is a row problem of the running image only: a Stop ends it, and a marking that fails after the image ended leaves none'>
	| aWorkSession aProcessService aMonitor |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aProcessService := aWorkSession system host processes.
	aMonitor := aWorkSession workbench monitor.
	aMonitor probe: aWorkSession.
	aProcessService
		answer: [ :aSource | self failInTheImageWith: 'timed out' ]
		toEvaluationsIncluding: 'GtLWorldMarking'.
	aWorkSession rename: 'Parser fix'.
	aMonitor probe: aWorkSession.
	self assert: (aWorkSession status label includesSubstring: 'worlds not marked').
	self assert: aWorkSession stopImage isDone.
	aMonitor probe: aWorkSession.
	self
		assert: (aWorkSession status label includesSubstring: 'worlds not marked') not.
	self assert: aWorkSession startImage isDone.
	aMonitor probe: aWorkSession.
	aProcessService
		answer: [ :aSource | 
			aWorkSession imageController imageEnded.
			self failInTheImageWith: 'timed out' ]
		toEvaluationsIncluding: 'GtLWorldMarking'.
	aWorkSession rename: 'Parser fix 2'.
	aMonitor probe: aWorkSession.
	self assert: aWorkSession imageController worldMarkingProblem isNil.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchLifecycleExamples >> aFailureInTheImageIsAFailedResultNotADebugger [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-9 agent-workbench/rule-20 an evaluation that fails in the agent image answers a failed result with the image''s message, which says failed once; it never reaches the default action of PharoLink''s remote error, which opens a debugger in the workbench image'>
	| aWorkSession aResult |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkSession system host processes
		answer: [ :aSource | self failInTheImageWith: 'Undeclared variable' ]
		toEvaluationsIncluding: 'Undeclared'.
	aResult := aWorkSession imageController controlChannel
			evaluate: 'Undeclared foo'.
	self assert: aResult isSuccess not.
	self
		assert: aResult errorText
		equals: 'failed in the image: Undeclared variable'.
	self
		assert: aResult printString
		equals: 'failed in the image: Undeclared variable'.
	^ aResult
]

{ #category : 'kill' }
GtLWorkbenchLifecycleExamples >> aKillRunsOnlyWithTheConfirmationOfThePlanShown [
	"Kill is destructive, so the runner admits it only with the digest of the plan the person confirmed: a script or an MCP tool passes none and a digest of another plan does not match, so both are refused by the confirmation rule; the plan shown and confirmed runs, and its journal line says that the plan is destructive."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-22 a destructive kind runs only with the confirmation of the plan shown: without one, or with the digest of another plan, it is refused and says why'>
	| aWorkSession aWithout aWrong aShown aKill aLine |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWithout := aWorkSession submitOperation: #killImage.
	self assert: aWithout isRefused.
	self assert: aWithout refusingRuleName equals: 'confirmation'.
	self
		assert: aWithout refusalReason
		equals: 'Kill image needs a confirmation: it is destructive'.
	aShown := self planOf: #killImage in: aWorkSession.
	aWrong := aWorkSession submissions
			submit: aShown
			confirmed: (self planOf: #stopImage in: aWorkSession) plan digest.
	self assert: aWrong isRefused.
	self assert: aWrong refusingRuleName equals: 'confirmation'.
	self assert: aWorkSession status state = GtLWorkSessionState running.
	aShown := self planOf: #killImage in: aWorkSession.
	aKill := aWorkSession submissions submit: aShown confirmed: aShown plan digest.
	self assert: aKill isDone description: [ aKill summary ].
	aLine := aWorkSession workbench journalLines
			detect: [ :each | 
				(each value at: 'event') = 'started'
					and: [ (((each value at: 'data') at: 'plan') at: 'kind') = 'killImage' ] ].
	self assert: (((aLine value at: 'data') at: 'plan') at: 'destructive').
	^ aKill
]

{ #category : 'examples - operations' }
GtLWorkbenchLifecycleExamples >> aStalePlanIsRefusedAndTheImageKeepsRunning [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-6 a plan shown before another operation ran is stale: confirming it is refused with the reason, as is confirming a plan that already ran, and the image started since keeps running'>
	| aWorkSession anAction aPlan aStalePlan aStale anAgain |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkSession stopAgent.
	anAction := GtLWorkSessionMenuItem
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
	self assert: aWorkSession submissions current isNil.
	self
		assert: (aWorkSession system host processes processesOfKind: #image) size
		equals: 1.
	^ aStale
]

{ #category : 'examples' }
GtLWorkbenchLifecycleExamples >> aWorldsOperationEndsAFailedWorldMarking [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-8.3 agent-workbench/client-4.4 after a re-marking failed, Open a GT window and Close all worlds mark the worlds with the session''s title and colour: the row problem ends, and the monitor does not mark them again for that title and colour'>
	| aWorkSession aProcessService aMonitor anOpen aClose |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aProcessService := aWorkSession system host processes.
	aMonitor := aWorkSession workbench monitor.
	aMonitor probe: aWorkSession.
	aProcessService
		answer: [ :aSource | self failInTheImageWith: 'no GtLWorldMarking yet' ]
		toEvaluationsIncluding: 'GtLWorldMarking'.
	aWorkSession rename: 'Parser fix'.
	aMonitor probe: aWorkSession.
	self assert: (aWorkSession status label includesSubstring: 'worlds not marked').
	aProcessService evaluationResults removeKey: 'GtLWorldMarking'.
	aProcessService
		answer: [ :aSource | 'opened 1 marked world' ]
		toEvaluationsIncluding: 'openOneWorld'.
	anOpen := aWorkSession submitOperation: #openAGtWindow.
	self assert: anOpen isDone description: [ anOpen summary ].
	self assert: anOpen steps first message equals: 'opened 1 marked world'.
	self
		assert: (aWorkSession status label includesSubstring: 'worlds not marked') not.
	aWorkSession imageController controlChannel evaluations removeAll.
	aMonitor probe: aWorkSession.
	self
		assert: (aWorkSession imageController controlChannel evaluations
				noneSatisfy: [ :each | each includesSubstring: 'GtLWorldMarking' ]).
	aProcessService
		answer: [ :aSource | self failInTheImageWith: 'no GtLWorldMarking yet' ]
		toEvaluationsIncluding: 'GtLWorldMarking'.
	aWorkSession rename: 'Parser fix 2'.
	aMonitor probe: aWorkSession.
	self assert: (aWorkSession status label includesSubstring: 'worlds not marked').
	aProcessService evaluationResults removeKey: 'GtLWorldMarking'.
	aProcessService
		answer: [ :aSource | 'closed 1 world(s)' ]
		toEvaluationsIncluding: 'closeAll'.
	aClose := aWorkSession submitOperation: #closeWorlds.
	self assert: aClose isDone description: [ aClose summary ].
	self
		assert: (aWorkSession status label includesSubstring: 'worlds not marked') not.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchLifecycleExamples >> agentFolderShowsWhatTheWorkbenchChanged [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.7 the agent folder answers what changed in it: the files the workbench wrote or merged (here the agent image, at its start), whether each is still as it wrote it, who wrote it, and the backups it keeps'>
	| aWorkSession anAgentFolder theRows |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	anAgentFolder := aWorkSession agentFolder.
	theRows := anAgentFolder changeRows.
	self
		assert: (theRows detect: [ :each | each first = 'CLAUDE.md' ]) allButFirst asArray
		equals: {'wrote it'.
				'as the agent image wrote it'.
				'the agent image (' , aWorkSession name , ', workbench)'}.
	self
		assert: (theRows detect: [ :each | each first = '.claude/settings.json' ]) allButFirst
				asArray
		equals: {'merged its entries'.
				'present'.
				'the agent image (' , aWorkSession name , ', workbench)'}.
	anAgentFolder directory / 'CLAUDE.md'
		writeStreamDo: [ :aStream | 
			aStream
				setToEnd;
				nextPutAll: 'my note' ].
	self
		assert: (anAgentFolder stateOfOwnedFile: 'CLAUDE.md')
		equals: 'changed since the agent image wrote it'.
	^ anAgentFolder
]

{ #category : 'examples - bootstrap' }
GtLWorkbenchLifecycleExamples >> agentImageExportHoldsEveryPackageItNeeds [
	"The Tonel export a fresh agent image loads for a spec without client strategies: the agent-image packages of the baseline, and nothing their methods need is left in another workbench package."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-27 the export a fresh agent image loads holds every workbench package its packages need: Host, Operations, Operations-Beacon and the agent-image package, and no class they name or selector they send is only in another workbench package'>
	| theNames aSaved anExport theExported theGaps |
	theNames := GtLWorkSessionSpec new bootstrapPackages asArray.
	self
		assert: theNames
		equals: #('Gt4Llm-Host' 'Gt4Llm-Operations' 'Gt4Llm-Operations-Beacon' 'Gt4Llm-Workbench-AgentImage').
	aSaved := GtLPackageExporter classVarNamed: #Exports.
	anExport := [ GtLPackageExporter new exportOf: theNames ]
			ensure: [ GtLPackageExporter classVarNamed: #Exports put: aSaved ].
	theExported := (anExport first keys
			collect: [ :each | (each substrings: '/') first ]) asSet.
	self assert: theExported equals: theNames asSet.
	theGaps := GtLAgentImagePackageExamples new
			gapsOf: theNames
			toward: (GtLWorkbenchPackages packageNames
					reject: [ :each | theExported includes: each ]).
	self
		assert: theGaps isEmpty
		description: [ 'the export lacks what its packages need: ' , (', ' join: theGaps) ].
	^ anExport
]

{ #category : 'examples' }
GtLWorkbenchLifecycleExamples >> agentImageRunsInItsWorkSessionFolder [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-2.3 the agent image runs with its work session''s folder, which holds its copy, as its working directory, so that relative paths resolve to the copy and never to the main installation'>
	| aWorkSession aProcessService |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aProcessService := aWorkSession system host processes.
	self
		assert: (aProcessService
				workingDirectoryOf: aWorkSession imageController imageProcess identity pid)
		equals: aWorkSession directory fullName.
	self
		assert: (aWorkSession installation directory isContainedBy: aWorkSession directory).
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchLifecycleExamples >> agentSecretsStayOutOfTheSessionFolderAndTheTrace [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-6.4 the Terminal wrapper reads the values of the agent''s variables from a 0600 file outside the session folder and deletes it; the session folder, the journal and the trace hold names only, never values'>
	| aWorkbench aSecret aRequest anOperation aWorkSession theFiles anEnvironmentFile aWrapper theTrace |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aSecret := 'rga-secret-4711'.
	aWorkbench system inheritedEnvironment at: 'GTL_EXAMPLE_TOKEN' put: aSecret.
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
			flatCollect: [ :each | each stepTrace entries collect: [ :anEntry | anEntry asDictionary printString ] ].
	self assert: theTrace notEmpty.
	self
		assert: (theTrace noneSatisfy: [ :each | each includesSubstring: aSecret ]).
	^ anEnvironmentFile
]

{ #category : 'examples' }
GtLWorkbenchLifecycleExamples >> anOperationIsSubmittedOnlyOnce [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-9 an operation runs at most once: submitting an ended operation again answers a refused record of its own; the first stays done in memory and in the journal, the submissions are free, and the session can still be stopped'>
	| aWorkSession aStop anAgain theLines |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aStop := aWorkSession stopAgent.
	self assert: aStop isDone description: [ aStop summary ].
	anAgain := aWorkSession submit: aStop.
	self assert: anAgain ~~ aStop.
	self assert: anAgain isRefused.
	self assert: (anAgain refusalReason beginsWith: 'already submitted').
	self assert: aStop isDone description: [ aStop summary ].
	theLines := aWorkSession journal lines
			select: [ :each | (each at: 'operation' ifAbsent: [ nil ]) = aStop id ].
	self
		assert: (theLines noneSatisfy: [ :each | (each at: 'event') = 'refused' ]).
	self
		assert: (aWorkSession operations detect: [ :each | each id = aStop id ]) isDone.
	self assert: aWorkSession submissions current isNil.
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
			system: aWorkbench system.
	anotherWorkbench layout sessionsFolderName: 'client_sessions'.
	self
		assert: (anotherWorkbench catalog scan collect: [ :each | each name ]) asArray
		equals: {aWorkSession name}.
	^ aWorkbench
]

{ #category : 'examples - bootstrap' }
GtLWorkbenchLifecycleExamples >> clientStepPackageIsBootstrapped [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-4.2 the bootstrap packages are derived from the image-side strategies: a client startup step from another package reaches a fresh agent image (its package is derived again from the spec read back, after the agent-image packages of the baseline, and exported; Operations-Images and Gt4Llm-Workbench are never among them)'>
	| aWorkSession aSpec aReadBack |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aSpec := aWorkSession spec.
	aSpec startupSteps
		add: (GtLExampleClientStartupAction
				label: 'Turn off outside connections'
				source: '[ :aRun | aRun keep: true as: ''sandboxed'' ]').
	self
		assert: (aSpec bootstrapPackages includes: 'Gt4Llm-Workbench-ExampleClient').
	self assert: (aSpec bootstrapPackages includes: 'Gt4Llm-Workbench') not.
	self
		assert: (aSpec bootstrapPackages first: GtLWorkbenchPackages agentImagePackageNames size)
				asArray
		equals: GtLWorkbenchPackages agentImagePackageNames.
	self assert: (aSpec bootstrapPackages includes: 'Gt4Llm-Operations-Images') not.
	aWorkSession writeDescriptor.
	aReadBack := (GtLWorkSessionDescriptor
			readFromDirectory: aWorkSession directory) spec.
	self
		assert: (aReadBack bootstrapPackages includes: 'Gt4Llm-Workbench-ExampleClient').
	self assert: (aReadBack bootstrapPackages includes: 'Gt4Llm-Workbench') not.
	self
		assert: (aReadBack startupSteps last isKindOf: GtLExampleClientStartupAction).
	^ aReadBack
]

{ #category : 'examples - create' }
GtLWorkbenchLifecycleExamples >> createCancelledAfterItsFolderIsAVisibleRow [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-12.1 a Create cancelled right after "Create session folder" leaves a visible row with its session.json, never an invisible folder; a restarted workbench image shows it and allows Delete'>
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
	self
		assert: (anOperation steps detect: [ :each | each label = 'Create session folder' ])
				state
		equals: #done.
	self assert: (aWorkSession directory / 'session.json') exists.
	aWorkbench refresh.
	self
		assert: (aWorkbench workSessions collect: [ :each | each name ]) asArray
		equals: {aWorkSession name}.
	aNext := GtLWorkbench root: aWorkbench layout root system: aWorkbench system.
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
	<gtLRequirement: 'agent-workbench/client-12.1 a Create cancelled before its folder step wrote nothing, so it leaves no row whose every action would fail, and no target in the operation environment'>
	| aRequest aWorkbench anOperation aScheduler theTargetsBefore |
	aRequest := GtLWorkbenchExamples new request.
	aWorkbench := aRequest workbench.
	aWorkbench system scheduler: (aScheduler := GtLSteppedScheduler new).
	theTargetsBefore := aWorkbench operationEnvironment targets size.
	anOperation := aWorkbench create: aRequest previewed: aRequest preview.
	anOperation cancel.
	[ aScheduler pending isEmpty ] whileFalse: [ aScheduler runNext ].
	aWorkbench monitor probeAll.
	self assert: anOperation isCancelled description: [ anOperation summary ].
	self assert: aWorkbench workSessions isEmpty.
	self
		assert: aWorkbench operationEnvironment targets size
		equals: theTargetsBefore.
	^ anOperation
]

{ #category : 'examples' }
GtLWorkbenchLifecycleExamples >> createOfAnInstallationWithoutVmStopsBeforeAnyProcess [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-16 Create checks that the installation is complete before it starts a process, and the fake processes service fails to start a missing VM as exec(2) does; the work session is Incomplete with no live process and can be deleted'>
	| aRequest aWorkbench anOperation aWorkSession aProcessService aStatus |
	aRequest := GtLWorkbenchExamples new
			existingInstallationRequestAsksForBothFolders.
	aWorkbench := aRequest workbench.
	aProcessService := aWorkbench system host processes.
	anOperation := aWorkbench create: aRequest.
	self assert: anOperation isFailed.
	self assert: anOperation failedStep label equals: 'Record the installation'.
	self assert: (anOperation reason includesSubstring: 'has no VM').
	self assert: (aProcessService processesOfKind: #image) isEmpty.
	self assert: (aProcessService processesOfKind: #agent) isEmpty.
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
	aRequest workbench system host processes imageBehavior: #exitsAtOnce.
	aRequest workbench settings at: #imageStartTimeout put: 20 seconds.
	aCreate := aRequest workbench create: aRequest.
	self assert: aCreate isFailed.
	self assert: aCreate failedStep label equals: 'Wait until the image is ready'.
	self
		assert: (aCreate reason
				includesSubstring: 'the image process ended before it reported ready').
	aWait := aCreate failedStep stepTrace entries
			detect: [ :each | 
				each printString
					includesSubstring: 'the startup status to report ready or failed' ].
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
	self assert: aWorkSession submissions current isNil.
	self assert: aWorkbench imageRunningLimit admitted isEmpty.
	self assert: aWorkSession stopAgent isDone.
	^ anAgain
]

{ #category : 'examples' }
GtLWorkbenchLifecycleExamples >> createdDateIsTheViewersLocalDate [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-14.1 the Created date of a work session is the day in the viewer''s zone: a session created by a workbench image in another zone shows the local day of that instant in its row and the workbench Table'>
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
			system: aWorkSession workbench system.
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
GtLWorkbenchLifecycleExamples >> daemonHookPassesTheBoundPortOfAWorkbenchImageStartedServiceToTheImage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-4.1 a lifecycle hook starts a workbench-image-started service (a client''s daemon) before the image on a port of the workbench''s range, writes the port it bound back to the work session''s services and passes it to the image as --daemonPort='>
	| aWorkSession aStart theLabels aService anImageCommand aDescriptor |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	self assert: aWorkSession stopAgent isDone.
	self assert: aWorkSession stopImage isDone.
	aWorkSession spec
		lifecycleHooks: {GtLExampleDaemonHook starter: [ :aPort | aPort + 1 ]}.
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
	anImageCommand := aWorkSession workbench system host processes commands last.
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
	aStatus := GtLStartupStatus readFromDirectory: aWorkSession directory.
	aStatus
		step: 'Start MCP server (mcp)'
			state: #failed
			fatal: true
			message: 'port 8300 is taken';
		step: 'Start MCP server (mcp)'
			stack: #('GtLStartMcpServerAction>>runIn:' 'GtLAgentImageStartup>>runStep:');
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
		equals: #('GtLStartMcpServerAction>>runIn:' 'GtLAgentImageStartup>>runStep:').
	self
		assert: anOperation steps first message
		equals: 'Start MCP server (mcp): port 8300 is taken (2 frames copied)'.
	self
		assert: aWorkSession status state
		equals: GtLWorkSessionState startupFailed.
	^ aSpawned
]

{ #category : 'examples - bootstrap' }
GtLWorkbenchLifecycleExamples >> everyClassOfTheWorkbenchPackagesSaysWhatItIs [
	"Every class of the workbench packages has a class comment, and no comment names a review or an increment of the work that made it."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-26 every class of the workbench packages has a comment, and no comment names a review or an increment of the work'>
	| theClasses aReference theUncommented theReferring |
	theClasses := GtLWorkbenchPackages loadedPackages
			flatCollect: [ :each | each definedClasses ].
	aReference := '((^|[^A-Za-z])review|rv-[a-z0-9]|settled [0-9]|(^|[^A-Za-z0-9])[USFRJ][0-9]+([^A-Za-z0-9]|$))'
			asRegex.
	theUncommented := (theClasses
			reject: [ :each | each hasComment and: [ each comment trimBoth notEmpty ] ])
			collect: [ :each | each name ].
	theReferring := (theClasses
			select: [ :each | each hasComment and: [ aReference search: each comment ] ])
			collect: [ :each | each name ].
	self
		assert: theUncommented isEmpty
		description: [ 'without a comment: ' , (', ' join: theUncommented) ].
	self
		assert: theReferring isEmpty
		description: [ 'naming a review or an increment: ' , (', ' join: theReferring) ].
	^ theClasses
]

{ #category : 'examples - stop' }
GtLWorkbenchLifecycleExamples >> everyStopRunsTheLifecycleHooksBeforeItQuitsTheImage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.7 every way to stop an agent image runs the lifecycle hooks'' before-stop steps right before it quits the image: Stop image and Stop without saving start with a client hook''s snapshot step, and Shut down runs it after stopping the agent'>
	| aWorkSession thePlans |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkSession spec
		lifecycleHooks: {GtLExampleSnapshotHook new
					snapshotName: 'nightly';
					yourself}.
	thePlans := #(#stopImage #stopWithoutSaving #shutdown)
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
	"Plays the agent image's side of a failed evaluation as PharoLink does: a PharoLinkRemoteError signalled in the caller's process."

	^ PharoLinkRemoteError new
		errorMessage: aString;
		signal
]

{ #category : 'examples' }
GtLWorkbenchLifecycleExamples >> failedStartupStepRecordsItsStack [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-4.1 agent-workbench/client-9 when a startup step of the agent image fails, its startup-status.json records the step''s message and the stack the image copied, so the workbench image can show where it failed'>
	| aSessionExamples aDirectory aDescriptor aStatus aStep theStack |
	aSessionExamples := GtLAgentImagePackageExamples new.
	aDirectory := (aSessionExamples sessionsDirectory / 'failing-stack')
			ensureCreateDirectory.
	aDescriptor := aSessionExamples descriptor.
	aDescriptor spec startupSteps
		add: (GtLBlockStartupAction
				label: 'Load client code'
				source: '[ :aRun | aRun error: ''client package missing'' ]')
		beforeIndex: 2.
	GtLCanonicalJson
		write: aDescriptor asDictionary
		toFile: aDirectory / GtLWorkSessionDescriptor fileName.
	(aSessionExamples
		agentImageStartupOn: aDirectory
		environment: GtLFakeAgentImageEnvironment new) runOnce.
	aStatus := GtLStartupStatus readFromDirectory: aDirectory.
	self assert: aStatus isFailed.
	aStep := aStatus steps
			detect: [ :each | (each at: 'label') = 'Load client code' ].
	self assert: (aStep at: 'message') equals: 'client package missing'.
	theStack := aStep at: 'stack' ifAbsent: [ #() ].
	self assert: theStack notEmpty.
	self
		assert: (theStack
				anySatisfy: [ :each | each includesSubstring: 'GtLBlockStartupAction' ]).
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
		assert: ((GtLSentChanges in: aWorkSession directory)
				includes: (GtLCarriedWork fileNameOf: anUpdate id)) not.
	self
		assert: (aWorkSession directory / 'changes' / (GtLCarriedWork fileNameOf: anUpdate id))
				exists not.
	self assert: aWorkSession status state equals: GtLWorkSessionState stopped.
	^ anUpdate
]

{ #category : 'examples' }
GtLWorkbenchLifecycleExamples >> fakeProcessesDoNotStartAMissingVm [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-16 the fake processes service fails to start a VM that does not exist, as the operating system does'>
	| aProcessService aFileSystem anError |
	aFileSystem := FileSystem memory.
	aProcessService := GtLFakeWorkbenchProcesses new
			fileSystem: aFileSystem;
			yourself.
	anError := [ aProcessService
			spawnDetached: (GtLCommand new
					executable: '/images/gt/GlamorousToolkit.app/Contents/MacOS/GlamorousToolkit-cli';
					yourself).
		nil ] on: Error do: [ :anException | anException ].
	self assert: anError notNil.
	self
		assert: (anError messageText includesSubstring: 'No such file or directory').
	self assert: (aProcessService processesOfKind: #image) isEmpty.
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
	aPlan := (aWorkSession menuItems detect: [ :each | each key = #killImage ])
			plan.
	self
		assert: (aPlan steps collect: [ :each | each label ]) asArray
		equals: #('Kill image' 'Wait until the image process ended' 'Keep the unsaved work').
	self assert: (aPlan steps noneSatisfy: [ :each | each losesWork ]).
	self
		assert: (aPlan steps first intent
				includesSubstring: 'only changes Epicea had not written yet are lost').
	aKill := aWorkSession submissions submit: aPlan confirmed: aPlan plan digest.
	self assert: aPlan isDone description: [ aPlan summary ].
	self assert: (aWorkSession directory / 'changes' / 'unsaved-1.ombu') exists.
	aRun := GtLOwnWorkReplaySessionExamples new
			agentImageStartupOn: aWorkSession directory
			held: GtLHeldChanges new
			vmSession: 'vm-4'.
	self
		assert: (aRun imageEnvironment epiceaLogAccess applied
				anySatisfy: [ :each | each class = EpMethodAddition and: [ each methodAdded selector = #files ] ]).
	^ aPlan
]

{ #category : 'examples' }
GtLWorkbenchLifecycleExamples >> killLosesOnlyWorkItCannotRead [
	"Kill's sibling of quitWithoutSavingLosesOnlyWorkItCannotRead: when the own work cannot be read, the Kill step loses the unsaved work of this work session's image process, and the plan asks first."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-13 agent-workbench/client-10.1 agent-workbench/rule-22 when the session''s own work cannot be read, Kill says that it loses the unsaved work and asks first'>
	| aWorkSession aStores aPlan aKillStep aLoss |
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
	aPlan := (aWorkSession menuItems detect: [ :each | each key = #killImage ])
			plan.
	self assert: aPlan plan needsConfirmation.
	aKillStep := aPlan steps detect: [ :each | each losesWork ].
	self assert: aKillStep label equals: 'Kill image'.
	self assert: (aKillStep planText includesSubstring: 'its unsaved work is lost').
	aLoss := aPlan plan losses first.
	self assert: aLoss targetId equals: aWorkSession operationTarget id.
	self assert: aLoss pid equals: aWorkSession imageController identity pid.
	^ aPlan
]

{ #category : 'examples' }
GtLWorkbenchLifecycleExamples >> killNeverSavesAndItsPlanSaysWhatIsLost [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-10.1 agent-workbench/rule-13 Kill image is offered while the image runs, never saves it, and its plan says that it keeps the own work Epicea wrote and loses only what Epicea had not written yet'>
	| aWorkSession aChannel aPlan aKill |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aChannel := aWorkSession imageController controlChannel.
	self assert: (aWorkSession status allowedOperations includes: #killImage).
	aPlan := self planOf: #killImage in: aWorkSession.
	self
		assert: (aPlan steps first planText
				includesSubstring: 'the image is never saved: its own work that Epicea wrote').
	aKill := aWorkSession submissions submit: aPlan confirmed: aPlan plan digest.
	self assert: aKill isDone description: [ aKill summary ].
	self
		assert: (aChannel evaluations
				noneSatisfy: [ :each | each includesSubstring: 'snapshot:' ]).
	self
		assert: (aWorkSession system host processes processesOfKind: #image) isEmpty.
	^ aPlan
]

{ #category : 'examples' }
GtLWorkbenchLifecycleExamples >> killedUnresponsiveImage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-10 state table: Unresponsive allows Kill (confirmed identity); after it the work session is Stopped'>
	| aWorkSession aProcessService |
	aWorkSession := GtLWorkbenchExamples new unresponsiveImage.
	aProcessService := aWorkSession system host processes.
	self
		assert: (GtLWorkbenchExamples new confirmedRunOf: #killImage in: aWorkSession) isDone.
	self assert: (aProcessService processesOfKind: #image) isEmpty.
	self assert: aWorkSession status state equals: GtLWorkSessionState stopped.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchLifecycleExamples >> liveImageOfAnIncompleteInstallationOffersStopAndKill [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-9 a live image identity comes before Incomplete in the state table, so a running image whose installation lost its VM offers Stop image and Kill image; once it is stopped, Incomplete offers Retry and Delete'>
	| aWorkSession aStatus |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	(aWorkSession installation vmExecutableOn: GtLHost macOS) delete.
	aStatus := aWorkSession workbench monitor probe: aWorkSession.
	self assert: aStatus state equals: GtLWorkSessionState running.
	self assert: (aStatus allowedOperations includesAll: #(#stopImage #killImage)).
	self assert: aWorkSession stopAgent isDone.
	self
		assert: (GtLWorkbenchExamples new confirmedRunOf: #killImage in: aWorkSession) isDone.
	aStatus := aWorkSession workbench monitor probe: aWorkSession.
	self assert: aStatus state equals: GtLWorkSessionState incomplete.
	self assert: (aStatus allowedOperations includesAll: #(#retry #delete)).
	^ aStatus
]

{ #category : 'examples' }
GtLWorkbenchLifecycleExamples >> olderCopyShowsOlderThanTheWorkbenchImage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-3.7 agent-workbench/client-14.1 each work session compares its installation''s GT release with the workbench image''s: an older copy shows older than the workbench image in its row; same, newer and unknown are told apart'>
	| aWorkSession aWorkbenchImage aComparison aRow |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkbenchImage := aWorkSession directory fileSystem / 'workbench-image'.
	self writeRelease: 'v1.1.725' in: aWorkbenchImage.
	aWorkSession system workbenchImageDirectory: aWorkbenchImage.
	self writeRelease: 'v1.1.721' in: aWorkSession installation directory.
	aComparison := aWorkSession versionComparison.
	self assert: aComparison relation equals: #older.
	self
		assert: aComparison printString
		equals: 'older than the workbench image (v1.1.721, workbench image v1.1.725)'.
	aRow := GtLWorkSessionRowElement new workSession: aWorkSession.
	self
		assert: (aRow detailsText includesSubstring: 'older than the workbench image').
	self
		assert: (GtLVersionComparison agentImage: 'v1.1.725' workbenchImage: 'v1.1.725') label
		equals: 'same as the workbench image'.
	self
		assert: (GtLVersionComparison agentImage: 'v1.2.0' workbenchImage: 'v1.1.725') relation
		equals: #newer.
	self
		assert: (GtLVersionComparison agentImage: nil workbenchImage: 'v1.1.725') label
		equals: 'GT version unknown'.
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
GtLWorkbenchLifecycleExamples >> ownWorkOfAnEarlierStartStaysOwnWhenTheNextStartBeginsANewStore [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-10.4 Update replaces the image; its plan carries the session''s own changes since its first start into the new image as a sent file that every start replays'>
	| aWorkSession aStores anUpdate |
	aWorkSession := self stoppedWorkSessionWithANewStorePerStart.
	aStores := GtLWorkSessionEpiceaStores of: aWorkSession.
	self
		assert: (aStores entries collect: [ :each | each content selector ]) asArray
		equals: #(#vmSessionId #head #recordedAt #reference).
	self
		assert: (aStores entriesSinceLastStart collect: [ :each | each content selector ])
				asArray
		equals: #(#reference).
	anUpdate := aWorkSession updateImage.
	self assert: anUpdate isDone description: [ anUpdate summary ].
	self
		assert: (GtLEpiceaChangesFile
				on: aWorkSession directory / 'changes' / (GtLCarriedWork fileNameOf: anUpdate id))
				entries size
		equals: 4.
	^ anUpdate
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
	aPlan := (aWorkSession menuItems
			detect: [ :each | each key = #stopWithoutSaving ]) plan.
	self assert: aPlan plan needsConfirmation not.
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
			agentImageStartupOn: aWorkSession directory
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
	aPlan := (aWorkSession menuItems
			detect: [ :each | each key = #stopWithoutSaving ]) plan.
	self assert: aPlan plan needsConfirmation.
	self
		assert: ((aPlan steps detect: [ :each | each losesWork ]) planText
				includesSubstring: 'its unsaved work is lost').
	^ aPlan
]

{ #category : 'examples' }
GtLWorkbenchLifecycleExamples >> reMarkingAnOlderImageShowsTheProblemOnTheRowUntilItRestarts [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-8.3 agent-workbench/client-11.1 agent-workbench/rule-9 a running image whose agent-image package has no world marking (older than the workbench image) answers the re-marking after a rename with a failure, once per change; the row shows it, the image stays Running, and a restarted image is marked again'>
	| aWorkSession aProcessService aMonitor theCalls |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aProcessService := aWorkSession system host processes.
	aMonitor := aWorkSession workbench monitor.
	aMonitor probe: aWorkSession.
	aProcessService
		answer: [ :aSource | 
			self
				failInTheImageWith: 'no GtLWorldMarking: the agent-image package is older than the workbench image' ]
		toEvaluationsIncluding: 'GtLWorldMarking'.
	aWorkSession imageController controlChannel evaluations removeAll.
	aWorkSession rename: 'Parser fix'.
	aMonitor probe: aWorkSession.
	aMonitor probe: aWorkSession.
	theCalls := aWorkSession imageController controlChannel evaluations
			select: [ :each | each includesSubstring: 'GtLWorldMarking' ].
	self assert: theCalls size equals: 1.
	self
		assert: (theCalls first includesSubstring: 'Smalltalk at: #GtLWorldMarking ifAbsent:').
	self assert: aWorkSession status state equals: GtLWorkSessionState running.
	self
		assert: (aWorkSession status label
				includesSubstring: 'worlds not marked: failed in the image: no GtLWorldMarking').
	aProcessService evaluationResults removeKey: 'GtLWorldMarking'.
	self assert: aWorkSession stopImage isDone.
	self assert: aWorkSession startImage isDone.
	aMonitor probe: aWorkSession.
	aMonitor probe: aWorkSession.
	self assert: aWorkSession problems notes isEmpty.
	self
		assert: (aWorkSession status label includesSubstring: 'worlds not marked') not.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchLifecycleExamples >> reallocatedPortsAfterConflict [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-4.5 state table: a port held by another process is a Conflict; Reallocate ports resolves it'>
	| aWorkSession aProcessService |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aProcessService := aWorkSession system host processes.
	aProcessService holdPortByForeignProcess: 8300.
	aWorkSession workbench monitor probeAll.
	self assert: aWorkSession status state equals: GtLWorkSessionState conflict.
	self assert: (aWorkSession status allows: #reallocatePorts).
	self assert: aWorkSession reallocatePorts isDone.
	self
		assert: (aWorkSession services collect: [ :each | each port ]) asArray
		equals: #(8301 9300).
	self assert: aWorkSession status state equals: GtLWorkSessionState stopped.
	self
		assert: (aWorkSession descriptorFile descriptor spec serviceNamed: 'mcp') port
		equals: 8301.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchLifecycleExamples >> reallocatedPortsAreUndoneBySettingTheOldPortsAgain [
	"The undo of Reallocate ports sets the ports it started from again; that undo has no undo of its own."

	<gtExample>
	<return: #GtLReallocatePortsAction>
	<gtLRequirement: 'agent-workbench/client-4.5 Reallocate ports is undone by setting the ports it started from again'>
	| aWorkSession aReallocation anUndo |
	aWorkSession := self reallocatedPortsAfterConflict.
	aReallocation := (aWorkSession submissions lastOperation plan steps
			detect: [ :each | each action isKindOf: GtLReallocatePortsAction ]) action.
	self assert: ((aReallocation at: #from) at: 'mcp') equals: 8300.
	anUndo := aReallocation undoActionIn: nil.
	self assert: (anUndo isKindOf: GtLReallocatePortsAction).
	self assert: (anUndo at: #to) equals: (aReallocation at: #from).
	self assert: (anUndo undoActionIn: nil) isNil.
	^ anUndo
]

{ #category : 'examples' }
GtLWorkbenchLifecycleExamples >> releaseSessionWithoutYamlComparesItsRecordedRelease [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-3.7 agent-workbench/client-14.1 a session made from a release zip, which has no gtoolkit.yaml, compares the release it recorded at provisioning with the workbench image''s (found in the live check)'>
	| aWorkSession aWorkbenchImage |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkbenchImage := aWorkSession directory fileSystem / 'workbench-image'.
	self writeRelease: 'v1.1.721' in: aWorkbenchImage.
	aWorkSession system workbenchImageDirectory: aWorkbenchImage.
	aWorkSession installation version: 'v1.1.721'.
	self assert: (aWorkSession installation directory / 'gtoolkit.yaml') exists not.
	self assert: aWorkSession versionComparison relation equals: #same.
	self
		assert: aWorkSession versionComparison printString
		equals: 'same as the workbench image (v1.1.721, workbench image v1.1.721)'.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchLifecycleExamples >> renameReMarksTheWorldsOnce [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-8.2 agent-workbench/client-8.3 when the title of a work session changes (the user''s rename in the workbench image), the monitor re-marks the agent image''s worlds through the control channel, with one call per change'>
	| aWorkSession aChannel aMonitor theCalls |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aChannel := aWorkSession imageController controlChannel.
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
GtLWorkbenchLifecycleExamples >> resumeAfterASelfUpdateRunsTheLifecycleHooksOnTheRestartedImage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-10.5 agent-workbench/client-4.3 after the agent image updated itself and the workbench image adopted the restarted image, Resume after a self-update runs the lifecycle hooks'' resume steps on it: a client-shaped daemon hook gives it the port of the workbench-image-started daemon again'>
	| aWorkSession aProcessService aResume aPort theEvaluations |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	self assert: aWorkSession stopAgent isDone.
	self assert: aWorkSession stopImage isDone.
	aWorkSession spec lifecycleHooks: {GtLExampleDaemonHook new}.
	self assert: aWorkSession startImage isDone.
	self
		assert: ((aWorkSession workbench registry kindAt: #resumeAfterSelfUpdate)
				refusalReasonIn: aWorkSession status) notNil.
	aPort := (aWorkSession services detect: [ :each | each name = 'daemon' ])
			boundPort.
	aProcessService := aWorkSession system host processes.
	aProcessService crash: aWorkSession imageController identity.
	aProcessService spawnDetached: aWorkSession imageController imageCommand.
	aWorkSession workbench monitor probeAll.
	self assert: aWorkSession status state equals: GtLWorkSessionState adopted.
	aResume := aWorkSession submitOperation: #resumeAfterSelfUpdate.
	self assert: aResume isDone description: [ aResume summary ].
	self
		assert: (aResume steps collect: [ :each | each label ]) asArray
		equals: #('Check the restarted image' 'Give the restarted image the daemon port').
	theEvaluations := aWorkSession imageController controlChannel evaluations.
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
	"The cancelled Create ran on the background scheduler: its end is told after the probe it asked for, and that probe runs in a background process. Both are waited for before the scheduler becomes synchronous, so no late probe of the Create writes its facts over those of the Retry."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-3.8 an incomplete work session (create cancelled) is retried up to a ready image'>
	| aCreate aWorkSession aRetry aFixtures |
	aCreate := GtLWorkbenchExamples new cancelStopsTheChildProcess.
	aWorkSession := aCreate workSession.
	aFixtures := GtLOperationExampleFixtures new.
	aFixtures waitForTheEndOf: aCreate.
	aFixtures
		waitUntil: [ (aWorkSession workbench monitor isProbing: aWorkSession) not ].
	aWorkSession system scheduler: GtLInlineScheduler new.
	aWorkSession system host processes longBehavior: #succeeds.
	aWorkSession workbench monitor probeAll.
	self assert: aWorkSession status state equals: GtLWorkSessionState incomplete.
	self
		assert: (aWorkSession toolbarMenuItems collect: [ :each | each key ])
		equals: #(#retry #changeCodePolicy #delete #deleteWithAgentFolder).
	aRetry := aWorkSession retry.
	self assert: aRetry isDone description: [ aRetry summary ].
	self assert: aWorkSession status state equals: GtLWorkSessionState running.
	self assert: aWorkSession status agentState equals: #none.
	^ aRetry
]

{ #category : 'examples' }
GtLWorkbenchLifecycleExamples >> retryRepairsTheCreateItCompletes [
	"The Retry of a cancelled Create is a repair of that Create, planned by the Retry planner (GtLRetryPlanner): it journals where the Create journaled, and once it ended done the Create's own Undo is refused."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.2 Retry repairs the last Create while it can'>
	| aRetry aWorkSession aCreate |
	aRetry := self retriedIncompleteWorkSession.
	aWorkSession := aRetry workSession.
	aCreate := aWorkSession operations detect: [ :each | each kindKey = #create ].
	self assert: aRetry plan repairs equals: aCreate id.
	self assert: aRetry plan journalsInParent equals: aCreate plan journalsInParent.
	self
		assert: (aCreate planUndoOn: aWorkSession operationTarget) refusal
		equals: 'Create was repaired by Retry (' , aRetry id , ')'.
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
	aSettings := GtLWorkbenchSettingsFile new settingsOfDictionary: aDictionary.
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
	<gtLRequirement: 'agent-workbench/client-4.1 agent-workbench/request-9.10 a service of the spec is started by the agent image; a workbench-image-started service is a lifecycle hook: a service spec has no starter'>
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

{ #category : 'examples - bootstrap' }
GtLWorkbenchLifecycleExamples >> sessionJsonIsReadWithoutTheBaseline [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-4.2 session.json is read in an image without the workbench''s baseline, and there the spec keeps its client packages as read, a workbench package among them'>
	| aWorkSession aFile aDictionary aDescriptor aReadBack |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aFile := aWorkSession directory / GtLWorkSessionDescriptor fileName.
	aDictionary := GtLCanonicalJson readFile: aFile.
	((aDictionary at: 'spec') at: 'image')
		at: 'clientPackages'
		put: #('Client-Startup' 'Gt4Llm-Workbench').
	GtLCanonicalJson write: aDictionary toFile: aFile.
	aDescriptor := GtLFakeBaselineLessWorkSessionDescriptor
			readFromDirectory: aWorkSession directory.
	aReadBack := aDescriptor spec.
	self assert: aReadBack image askedWorkbenchPackages not.
	self assert: aDescriptor unknownKeys isEmpty.
	self assert: aReadBack image unknownKeys isEmpty.
	self
		assert: aReadBack image keptClientPackages
		equals: #('Client-Startup' 'Gt4Llm-Workbench').
	^ aReadBack
]

{ #category : 'examples - bootstrap' }
GtLWorkbenchLifecycleExamples >> sessionJsonKeepsOnlyTheClientPackagesTheSpecNames [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-4.2 session.json keeps only the client packages the spec names; the agent-image packages of the baseline and the packages of the image-side strategies are derived again from the spec read back, so a change of the agent-image packages reaches a work session created before it'>
	| aWorkSession aSpec aWritten aReadBack |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aSpec := aWorkSession spec.
	aSpec image clientPackages: #('Client-Startup').
	aSpec startupSteps
		add: (GtLExampleClientStartupAction
				label: 'Turn off outside connections'
				source: '[ :aRun | aRun keep: true as: ''sandboxed'' ]').
	aWorkSession writeDescriptor.
	aWritten := (((GtLCanonicalJson
			readFile: aWorkSession directory / GtLWorkSessionDescriptor fileName)
			at: 'spec') at: 'image') at: 'clientPackages'.
	self assert: aWritten asArray equals: #('Client-Startup').
	aReadBack := (GtLWorkSessionDescriptor
			readFromDirectory: aWorkSession directory) spec.
	self assert: aReadBack image clientPackages asArray equals: #('Client-Startup').
	self
		assert: aReadBack bootstrapPackages asArray
		equals: GtLWorkbenchPackages agentImagePackageNames
				, #('Client-Startup' 'Gt4Llm-Workbench-ExampleClient').
	^ aReadBack
]

{ #category : 'examples - bootstrap' }
GtLWorkbenchLifecycleExamples >> sessionJsonNamingAWorkbenchPackageDoesNotKeepItAsAClientPackage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-4.2 a workbench package is never kept as a client package: a spec read back from a session.json that names one does not bootstrap it for that reason and does not write it again, since the agent image gets the workbench packages it needs from the baseline and from its image-side strategies'>
	| aWorkSession aFile aDictionary aReadBack |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aFile := aWorkSession directory / GtLWorkSessionDescriptor fileName.
	aDictionary := GtLCanonicalJson readFile: aFile.
	((aDictionary at: 'spec') at: 'image')
		at: 'clientPackages'
		put: #('Client-Startup' 'Gt4Llm-Workbench' 'Gt4Llm-Host').
	GtLCanonicalJson write: aDictionary toFile: aFile.
	aReadBack := (GtLWorkSessionDescriptor
			readFromDirectory: aWorkSession directory) spec.
	self assert: aReadBack image keptClientPackages equals: #('Client-Startup').
	self
		assert: aReadBack bootstrapPackages asArray
		equals: GtLWorkbenchPackages agentImagePackageNames , #('Client-Startup').
	self
		assert: ((aReadBack asDictionary at: 'image') at: 'clientPackages')
		equals: #('Client-Startup').
	^ aReadBack
]

{ #category : 'examples - stop' }
GtLWorkbenchLifecycleExamples >> shutdownOfACrashedImageSaysTheImageIsNotRunning [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-7.1 Shut down of a crashed image (image down, agent alive) says that the image process is not running, not that it cannot save because it never reported ready'>
	| aWorkSession aPlan |
	aWorkSession := GtLWorkbenchExamples new crashedImageWithLiveAgent.
	aPlan := (aWorkSession menuItems detect: [ :each | each key = #shutdown ]) plan.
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
	aShutdown := GtLWorkbenchExamples new stoppedWorkSession
			newOperation: #shutdown
			with: nil.
	aShutdown buildSteps.
	self assert: (aStepOf value: aShutdown) intent equals: 'stops the live agent run, if there is one'.
	^ aShutdown
]

{ #category : 'examples' }
GtLWorkbenchLifecycleExamples >> startAndContinueStartsTheImageThenContinuesTheConversation [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-9 Start and continue on a Stopped row is one relaunch: it starts the image, then continues the last conversation on the new image''s MCP service; resumed without a prompt, the agent waits for one'>
	| aWorkSession aConversation aKind theLabels anOperation |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aConversation := aWorkSession agent currentConversation.
	aKind := aWorkSession workbench registry kindAt: #startAndContinue.
	self assert: (aKind refusalReasonIn: aWorkSession status) isNil.
	theLabels := ((self planOf: #startAndContinue in: aWorkSession) steps
			collect: [ :each | each label ]) asArray.
	self
		assert: (theLabels indexOf: 'Start image') < (theLabels indexOf: 'Prepare launch').
	anOperation := aWorkSession submitOperation: #startAndContinue.
	self assert: anOperation isDone description: [ anOperation summary ].
	self assert: aWorkSession status state equals: GtLWorkSessionState running.
	self assert: aWorkSession agent currentRun prompt isEmpty.
	self assert: aWorkSession status agentState equals: #waitingForYou.
	self assert: aWorkSession agent conversations size equals: 1.
	self assert: aWorkSession agent currentConversation == aConversation.
	self assert: aConversation runs size equals: 2.
	self
		assert: ((aWorkSession
				fileNamed: 'launch-' , aWorkSession agent currentRun launchId , '.sh')
				contents includesSubstring: '--resume ').
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchLifecycleExamples >> startHandsTheImageOverOnlyAtItsVerifiedControlChannel [
	"A Start whose image reports ready but serves no control channel fails before its commit point, so it stops the image it spawned. A Start that connects hands the image over and leaves it running."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 one commit-point definition; Start image hands over at Connect control channel'>
	| aWorkSession aProcessService aFailed aStart |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aProcessService := aWorkSession system host processes.
	aProcessService imageBehavior: #servesNoControlChannel.
	aFailed := aWorkSession submitOperation: #startImage.
	self assert: aFailed isFailed.
	self assert: aFailed failedStep label equals: 'Connect control channel'.
	self assert: aFailed ownedProcesses processes isEmpty.
	self
		assert: ((aProcessService processesOfKind: #image)
				noneSatisfy: [ :each | each identity isAliveIn: aProcessService ]).
	aProcessService imageBehavior: nil.
	aStart := aWorkSession submitOperation: #startImage.
	self assert: aStart isDone.
	self assert: aStart ownedProcesses processes isEmpty.
	self
		assert: ((aProcessService processesOfKind: #image)
				select: [ :each | each identity isAliveIn: aProcessService ]) size
		equals: 1.
	^ aStart
]

{ #category : 'examples' }
GtLWorkbenchLifecycleExamples >> startWithAGtWindowMakesAHeadlessSessionInteractive [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.8 a headless image cannot show a window later: its Open a GT window says to stop it and use Start with a GT window, which, in the states of Start image (a Claude in Terminal may stay alive), checks that no image of the installation runs before it changes anything, then starts the image with a GT VM and one marked world and keeps them in the descriptor'>
	| aRequest anOperation aWorkSession aProcessService aStart aByHand |
	aRequest := GtLWorkbenchExamples new request.
	aRequest useWindowChoice: #headless.
	anOperation := aRequest workbench create: aRequest.
	self assert: anOperation isDone description: [ anOperation summary ].
	aWorkSession := anOperation workSession.
	aProcessService := aWorkSession system host processes.
	self
		assert: ((aProcessService processesOfKind: #image) first command arguments
				includes: '--interactive') not.
	self
		assert: (aWorkSession status refusalReasonFor: #openAGtWindow)
		equals: 'the image was started headless: it cannot show a world; stop it and use Start with a GT window'.
	self
		assert: (aWorkSession status refusalReasonFor: #closeWorlds)
		equals: 'the image was started headless: it cannot show a world'.
	self assert: aWorkSession stopImage isDone.
	self
		assert: aWorkSession status state
		equals: GtLWorkSessionState imageDownAgentAlive.
	self assert: (aWorkSession status refusalReasonFor: #startWithAGtWindow) isNil.
	aProcessService imageBehavior: #startupPending.
	aByHand := aProcessService
			spawnDetached: aWorkSession imageController imageCommand.
	aProcessService imageBehavior: #ready.
	aStart := aWorkSession startWithAGtWindow.
	self assert: aStart isFailed.
	self
		assert: aStart failedStep label
		equals: 'Check that no image of the installation runs'.
	self assert: aWorkSession spec vmMode equals: #headless.
	self assert: aWorkSession descriptorFile onDisk spec vmMode equals: #headless.
	aProcessService
		signal: 'TERM'
		identity: (aProcessService identityOf: aByHand pid).
	aStart := aWorkSession startWithAGtWindow.
	self assert: aStart isDone description: [ aStart summary ].
	self
		assert: ((aStart steps first: 2) collect: [ :each | each label ]) asArray
		equals: #('Check that no image of the installation runs' 'Choose a GT window').
	self
		assert: ((aProcessService processesOfKind: #image) last command arguments
				includes: '--interactive').
	self assert: aWorkSession spec vmMode equals: #interactive.
	self assert: aWorkSession spec initialWorlds equals: #oneMarkedWorld.
	self
		assert: (aWorkSession descriptorFile onDisk spec
				in: [ :aSpec | aSpec vmMode -> aSpec initialWorlds ])
		equals: #interactive -> #oneMarkedWorld.
	self assert: (aWorkSession status refusalReasonFor: #openAGtWindow) isNil.
	self assert: aWorkSession stopImage isDone.
	self
		assert: (aWorkSession status refusalReasonFor: #startWithAGtWindow)
		equals: 'the image starts with a GT VM already: use Start image, then Open a GT window'.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchLifecycleExamples >> stopAndStartStepsArePlannedByTheirKindsPlannersNotByTheWorkSession [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-10.1 the steps of Stop image, Kill image and Shut down are planned by the typed planners their kinds name (GtLStopImagePlanner, GtLKillImagePlanner, and GtLShutdownPlanner, which composes the agent''s stop with GtLShutdownImagePlanner), and those of Start image, Retry, and Start and continue by GtLStartImagePlanner, which GtLRetryPlanner and GtLStartAndContinuePlanner compose; the work session keeps its state, its facts and the controllers the steps use'>
	| aWorkSession aRegistry theLabels |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aRegistry := aWorkSession workbench registry.
	theLabels := [ :aKey | 
		((GtLWorkSessionMenuItem
			kind: (aRegistry kindAt: aKey)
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
		assert: (#(#stopImage #killImage #shutdown #startImage #retry #startAndContinue)
				collect: [ :each | (aRegistry kindAt: each) plannerClass ])
		equals: {GtLStopImagePlanner.
				GtLKillImagePlanner.
				GtLShutdownPlanner.
				GtLStartImagePlanner.
				GtLRetryPlanner.
				GtLStartAndContinuePlanner}.
	self
		assert: (#(#addStopImageStepsTo: #addKillImageStepsTo: #addShutdownStepsTo: #imageSaveRefusal #quitLabel #addStartImageStepsTo: #addInstallationStepsTo: #addRetryStepsTo:)
				noneSatisfy: [ :each | GtLWorkSession canUnderstand: each ]).
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchLifecycleExamples >> stopCollectsTheImagesGarbageBeforeItSaves [
	"Stop image has the image collect its garbage before it saves (GtLAgentImageStartup class>>#saveAndQuitSourceAfterMilliseconds:)."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-10.1 Stop image has the image collect its garbage before it saves: the finalizers of what is already garbage (the Bloc surface of a world closed at startup) run in the session whose handles they hold, not at the next start, where they crash the VM of the image or of its copy before it reports ready'>
	| aWorkSession aChannel aStop aSave |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aChannel := aWorkSession imageController controlChannel.
	self assert: aWorkSession stopAgent isDone.
	aStop := aWorkSession stopImage.
	self assert: aStop isDone description: [ aStop summary ].
	aSave := aChannel evaluations
			detect: [ :each | each includesSubstring: 'snapshot: true andQuit: true' ].
	self assert: (aSave includesSubstring: 'Smalltalk garbageCollect.').
	self
		assert: (aSave indexOfSubCollection: 'Smalltalk garbageCollect.')
				< (aSave indexOfSubCollection: 'Smalltalk snapshot: true andQuit: true').
	self assert: (GtLWorkSessionImageController sourceRefusalOf: aSave) isNil.
	^ aStop
]

{ #category : 'examples' }
GtLWorkbenchLifecycleExamples >> stopImageWhileTheAgentRunsSaysThatTheAgentGoesOn [
	"Stop image of a work session whose agent runs loses no work, so it runs at once with no confirmation; its plan, which the Lifecycle menu previews, says that the agent keeps running without its image and its MCP server, and that Shut down stops both. After it the work session is Image down, agent alive."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 agent-workbench/client-10.1 agent-workbench/rule-13 confirmation is decided by the plan: Stop image, Stop without saving and Shut down keep the work both with a save and with a quit without saving, so they run at once; they ask first, as Kill does, only when the unsaved work cannot be kept'>
	| aWorkSession anOperation |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	self assert: aWorkSession status isAgentRunAlive.
	anOperation := aWorkSession stopImage.
	self assert: anOperation isDone.
	self
		assert: (anOperation steps first intent
				includesSubstring: 'the agent run keeps running without its image and its MCP server (Image down, agent alive): Shut down stops both').
	self
		assert: aWorkSession status state
		equals: GtLWorkSessionState imageDownAgentAlive.
	^ anOperation
]

{ #category : 'examples - stop' }
GtLWorkbenchLifecycleExamples >> stopOfAStartupFailedImageQuitsWithoutSaving [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-10.1 an image whose startup failed is not saved at Stop: the plan quits it without saving and says so, and the image does not save'>
	| aWorkSession aStatus aChannel aPlan aStop |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	self assert: aWorkSession stopAgent isDone.
	aStatus := GtLStartupStatus readFromDirectory: aWorkSession directory.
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
	aChannel := aWorkSession imageController controlChannel.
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
	aChannel := aWorkSession imageController controlChannel.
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
	theTrace := aStop steps first stepTrace entries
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

{ #category : 'examples - stop' }
GtLWorkbenchLifecycleExamples >> stopWithoutAVerifiedChannelSaysItCannotSave [
	"A plan that promised a save is stale once the image can no longer save: its basis has the fact saveRefusal, so it is refused before anything runs and the image keeps running; the plan shown again quits without saving."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-10.1 agent-workbench/rule-13 a Stop image plan is built from the facts it acts on: without a verified channel the plan says before it runs that the image cannot save and that its unsaved work is kept for its next start'>
	<gtLRequirement: 'agent-workbench/rule-6 a plan has the facts it was planned from as its basis: a Stop image plan shown before the image could no longer save is stale, and its refusal names the fact'>
	| aWorkSession anAction aSavePlan aStale aQuitPlan aQuit |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	self assert: aWorkSession stopAgent isDone.
	anAction := GtLWorkSessionMenuItem
			kind: (aWorkSession workbench registry kindAt: #stopImage)
			workSession: aWorkSession.
	aSavePlan := anAction plan.
	self assert: aSavePlan steps first label equals: 'Save and quit image'.
	self assert: (aSavePlan plan basis at: 'saveRefusal') isNil.
	aWorkSession imageController controlChannel close.
	aStale := anAction confirm: aSavePlan.
	self assert: aStale isRefused description: [ aStale summary ].
	self
		assert: (aStale summary
				includesSubstring: 'the plan is stale: saveRefusal: was null, is "no verified control channel"').
	self
		assert: (aWorkSession system host processes processesOfKind: #image) size
		equals: 1.
	aQuitPlan := anAction plan.
	self
		assert: aQuitPlan steps first label
		equals: 'Quit image (cannot save: no verified control channel)'.
	self
		assert: (aQuitPlan steps first planText includesSubstring: 'is kept for its next start').
	aQuit := anAction confirm: aQuitPlan.
	self assert: aQuit isDone description: [ aQuit summary ].
	self
		assert: (aWorkSession system host processes processesOfKind: #image) isEmpty.
	^ aQuitPlan
]

{ #category : 'examples - stop' }
GtLWorkbenchLifecycleExamples >> stopWithoutSavingCountsTheKeptChanges [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-13 agent-workbench/client-10.1 the plan of Stop without saving counts the session''s own changes since its latest start, from its Epicea stores, and keeps them for its next start, and says that the rest of what changed in the image since its latest save is lost; Kill counts the same changes and keeps them too'>
	| aWorkSession aStop aKill |
	aWorkSession := GtLWorkbenchLifecycleExamples new
			stoppedWorkSessionWithOwnChanges.
	aStop := self planOf: #stopWithoutSaving in: aWorkSession.
	self
		assert: (aStop steps detect: [ :each | each isCommitPoint ]) label
		equals: 'Quit image (not running: nothing to quit)'.
	self
		assert: ((aStop steps detect: [ :each | each isCommitPoint ]) planText
				includesSubstring: 'what changed in it since its latest save is lost, except its own code changes: its unsaved work (1 own change since its latest start) is kept for its next start').
	self assert: aStop plan losesWork not.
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
		assert: ((GtLWorkSessionMenuItem menuGroups detect: [ :each | each key = #Image ]) value
				copyFrom: 3
				to: 4)
		equals: #(#stopImage #stopWithoutSaving).
	self
		assert: (aWorkSession menuItems detect: [ :each | each key = #stopWithoutSaving ])
				menuBehaviour
		equals: #showsItsPlan.
	self
		assert: (aWorkSession workbench registry kindAt: #stopWithoutSaving) isToolbarAction not.
	aChannel := aWorkSession imageController controlChannel.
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
GtLWorkbenchLifecycleExamples >> stoppedWorkSessionWithANewStorePerStart [
	"A stopped work session as a real image leaves it after two starts: each start began a new Epicea store at its first change, so the baseline of the second start, recorded before that change, names the head of the first start's store."

	| aWorkSession anOmbuDirectory |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	anOmbuDirectory := (aWorkSession installation directory / 'pharo-local'
			/ 'ombu-sessions') ensureCreateDirectory.
	self
		writeStore: 'Pharo-release'
		continuing: nil
		with: {EpMethodAddition method: GtLSentChanges >> #files.
				EpMethodAddition method: GtLChangesApplyReport >> #summary}
		in: anOmbuDirectory.
	self
		writeStore: 'Pharo-vm1'
		continuing: 'Pharo-release:''2'''
		with: {EpMethodAddition method: GtLEpiceaBaseline >> #vmSessionId.
				EpMethodAddition method: GtLEpiceaBaseline >> #head.
				EpMethodAddition method: GtLEpiceaBaseline >> #recordedAt}
		in: anOmbuDirectory.
	self
		writeStore: 'Pharo-vm2'
		continuing: 'Pharo-vm1:''3'''
		with: {EpMethodAddition method: GtLEpiceaBaseline >> #reference}
		in: anOmbuDirectory.
	(GtLEpiceaBaseline
		vmSessionId: 'vm-1'
		head: 'Pharo-release:''2'''
		at: aWorkSession now) writeIn: aWorkSession directory.
	(GtLEpiceaBaseline
		vmSessionId: 'vm-2'
		head: 'Pharo-vm1:''3'''
		at: aWorkSession now + 1 hour) writeIn: aWorkSession directory.
	^ aWorkSession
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
	aFirst add: (EpClassRemoval class: GtLFakeAgentImageEnvironment).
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
	GtLCanonicalJson
		write: aReport asDictionary
		toFile: aWorkSession directory / 'changes' / 'reports' / 'vm-1'
				/ 'unsaved-1.report.json'.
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

{ #category : 'examples - update' }
GtLWorkbenchLifecycleExamples >> updateAfterRefreshDoesNotCarryTheSameWorkTwice [
	"Refresh image keeps the installation's Epicea stores, so the session's own changes it carried into its carried file are still read as own work by the next carry. Update after that Refresh skips the changes a carried file holds already: with nothing new it carries nothing and writes no file of its own, and the new image still replays the Refresh's file."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-10.4 a carry skips the own changes that an earlier carry wrote already: Update after Refresh carries the same changes once'>
	| aWorkSession aRefresh anUpdate aCarry aSent |
	aWorkSession := self stoppedWorkSessionWithOwnChanges.
	aRefresh := aWorkSession refreshImage.
	self assert: aRefresh isDone description: [ aRefresh summary ].
	self
		assert: ((GtLSentChanges in: aWorkSession directory)
				includes: (GtLCarriedWork fileNameOf: aRefresh id)).
	self
		assert: (aWorkSession installation directory / 'pharo-local' / 'ombu-sessions'
				/ 'Pharo-vm1.ombu') exists.
	self
		assert: (GtLCarriedWork workSession: aWorkSession) ownEntries size
		equals: 3.
	anUpdate := aWorkSession updateImage.
	self assert: anUpdate isDone description: [ anUpdate summary ].
	aCarry := anUpdate steps
			detect: [ :each | each label = 'Carry the session''s own work' ].
	self
		assert: (aCarry message includesSubstring: 'carried already')
		description: [ aCarry message ].
	aSent := GtLSentChanges in: aWorkSession directory.
	self assert: (aSent includes: (GtLCarriedWork fileNameOf: aRefresh id)).
	self assert: (aSent includes: (GtLCarriedWork fileNameOf: anUpdate id)) not.
	self
		assert: (aWorkSession directory / 'changes' / (GtLCarriedWork fileNameOf: anUpdate id))
				exists not.
	^ anUpdate
]

{ #category : 'examples' }
GtLWorkbenchLifecycleExamples >> updateCarriesTheSessionsOwnWorkIntoTheNewImage [
	<gtExample>
	<return: #GtLWorkSessionOperation>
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
	self assert: (aSent includes: (GtLCarriedWork fileNameOf: anUpdate id)).
	self
		assert: (GtLEpiceaChangesFile
				on: aWorkSession directory / 'changes' / (GtLCarriedWork fileNameOf: anUpdate id))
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
	self assert: (anUpdate reason includesSubstring: 'sent.json is unreadable').
	self assert: aRecord contents equals: theBytes.
	self
		assert: (aWorkSession directory / 'changes' / (GtLCarriedWork fileNameOf: anUpdate id))
				exists not.
	aWorkSession workbench monitor probe: aWorkSession.
	self
		assert: aWorkSession status state
		equals: GtLWorkSessionState descriptorProblem.
	self
		assert: (aWorkSession latestProbe problems blocking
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
	aWorkSession system host processes imageBehavior: #exitsAtOnce.
	anUpdate := aWorkSession updateImage.
	self assert: anUpdate isFailed.
	self assert: anUpdate failedStep label equals: 'Wait until the image is ready'.
	self
		assert: (anUpdate steps detect: [ :each | each label = 'Swap in the new image' ]) isDone.
	self
		assert: ((GtLSentChanges in: aWorkSession directory)
				includes: (GtLCarriedWork fileNameOf: anUpdate id)).
	self
		assert: (aWorkSession directory / 'changes' / (GtLCarriedWork fileNameOf: anUpdate id))
				exists.
	^ anUpdate
]

{ #category : 'examples - secrets' }
GtLWorkbenchLifecycleExamples >> workbenchAgentWrapperHoldsNoValueAndUsesTheAgentHome [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-6.4 agent-workbench/client-13.1 the workbench agent''s wrapper holds variable names only, like a session agent''s; the values, with HOME set to the agent home and not the workbench image''s, are in a 0600 file outside the agent folder that the wrapper reads and deletes'>
	| aWorkbench aSecret aFolder aWrapper anEnvironmentFile |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aSecret := 'workbench-image-secret-4711'.
	aWorkbench system inheritedEnvironment at: 'GTL_EXAMPLE_TOKEN' put: aSecret.
	aWorkbench workbenchAgent profile template agentEnvironment
		inherit: 'GTL_EXAMPLE_TOKEN'.
	aFolder := aWorkbench layout root fileSystem / 'home' / 'gt'
			/ 'Claude-workbench'.
	aWorkbench changeSettingAt: #workbenchAgentFolder to: aFolder fullName.
	aWorkbench workbenchMcpToolsService server: GtLExampleMcpServer new.
	aWorkbench workbenchMcpToolsService startOnPort: 8349.
	aWorkbench workbenchAgent open.
	aWrapper := aFolder / 'launch-workbench-agent.sh'.
	self assert: (aWrapper contents includesSubstring: aSecret) not.
	anEnvironmentFile := aWorkbench privateDirectory / 'workbench-agent.env'.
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
GtLWorkbenchLifecycleExamples >> workbenchAgentWrapperUsesTheAgentKindsCommandLine [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-6.4 the workbench agent''s wrapper is built like a session agent''s and execs the command line of its profile''s agent kind; its profile is the first one flagged for the workbench agent, whatever the class of its agent kind'>
	| aWorkbench aFolder aSpec aProfile aWrapper anExecLine |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aFolder := aWorkbench layout root fileSystem / 'home' / 'gt'
			/ 'Claude-workbench'.
	aWorkbench changeSettingAt: #workbenchAgentFolder to: aFolder fullName.
	aWorkbench workbenchMcpToolsService server: GtLExampleMcpServer new.
	aWorkbench workbenchMcpToolsService startOnPort: 8349.
	aSpec := GtLWorkbenchExamples new fakeProfile template.
	aSpec agent kind: GtLExampleWorkbenchAgentKind new.
	aProfile := aWorkbench
			addProfile: (GtLWorkbenchProfile
					name: 'Fake installation + example workbench agent'
					description: 'For examples'
					template: aSpec).
	self assert: aProfile isForWorkbenchAgent.
	self assert: aWorkbench workbenchAgent profile == aProfile.
	aWorkbench workbenchAgent openWithPrompt: 'Reply with READY.'.
	aWrapper := (aFolder / 'launch-workbench-agent.sh') contents.
	anExecLine := aWrapper lines last.
	self
		assert: anExecLine
		equals: 'exec '
				, (aSpec agentKind
						freshCommandLineWithMcpConfiguration: aFolder / '.mcp.json'
						prompt: aFolder / 'prompt-workbench-agent.md'
						shell: GtLPosixShell new).
	self assert: (aWrapper includesSubstring: '--permission-mode') not.
	self
		assert: (aWrapper lines first: 3) last
		equals: 'unset '
				, (' '
						join: (aWorkbench workbenchAgent wrapperScriptOf: aSpec withPrompt: true)
								unsetVariables).
	self assert: GtLWorkbenchExamples new fakeProfile isForWorkbenchAgent.
	self assert: GtLWorkbenchProfile imageOnly isForWorkbenchAgent not.
	^ aWorkbench workbenchAgent wrapperScriptOf: aSpec withPrompt: true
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
									at: 'runMode' put: 'terminal';
									at: 'prompt' put: 'Reply with the word READY and nothing else.';
									at: 'startedAt' put: '2026-12-03T16:55:44+01:00';
									at: 'outcome' put: 'started';
									yourself};
					yourself)
			in: aWorkbench layout.
	aWorkSession agent setWorkSession: aWorkSession conversations: {aConversation}.
	self assert: aWorkSession agent currentConversation == aConversation.
	self
		assert: (GtLWorkbenchExamples new tableCell: 'Context' of: aWorkSession)
		equals: '22.1k tokens'.
	self
		assert: (GtLWorkbenchExamples new tableCell: 'Output tokens' of: aWorkSession)
		equals: '14.5k'.
	^ aWorkbench gtWorkSessionsFor: GtPhlowEmptyView new
]

{ #category : 'examples' }
GtLWorkbenchLifecycleExamples >> workbenchTableShowsWhichSessionsAreOlderThanTheWorkbenchImage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-3.7 agent-workbench/request-4.4 the workbench Table answers which sessions are older than the workbench image, with the columns the user asked for: state, now, context, output tokens, version, ports and created; the Table shows the status badge as a badge column next to the state'>
	| aWorkSession aView |
	aWorkSession := self olderCopyShowsOlderThanTheWorkbenchImage.
	self
		assert: aWorkSession versionComparison tableText
		equals: 'v1.1.721 · older than the workbench image'.
	self
		assert: (GtLVersionComparison agentImage: 'v1.1.725' workbenchImage: 'v1.1.725') tableText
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
	| aWorkSession aProcessService theCalls anOpen aClose aHeadless |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aProcessService := aWorkSession system host processes.
	aProcessService
		answer: [ :aSource | 'opened 1 marked world' ]
		toEvaluationsIncluding: 'openOneWorld'.
	aProcessService
		answer: [ :aSource | 'closed 1 world(s)' ]
		toEvaluationsIncluding: 'closeAll'.
	anOpen := aWorkSession submitOperation: #openAGtWindow.
	self assert: anOpen isDone description: [ anOpen summary ].
	self assert: anOpen steps size equals: 1.
	self assert: anOpen steps first isCommitPoint.
	self assert: anOpen steps first message equals: 'opened 1 marked world'.
	aClose := aWorkSession submitOperation: #closeWorlds.
	self assert: aClose isDone description: [ aClose summary ].
	self assert: aClose steps first message equals: 'closed 1 world(s)'.
	theCalls := aWorkSession imageController controlChannel evaluations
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
	aHeadless spec image vmMode: #headless.
	self
		assert: ((aHeadless workbench registry kindAt: #openAGtWindow)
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

{ #category : 'fixtures' }
GtLWorkbenchLifecycleExamples >> writeStore: aName continuing: aHeadString with: theChanges in: anOmbuDirectory [
	"An ombu store as Epicea writes one: an image starts a new store at its first change after a start, and that change's #prior is the head the image had at the start, in the store before."

	| aLog |
	aLog := EpLog
			newWithStore: (OmFileStore named: aName inFile: anOmbuDirectory / (aName , '.ombu')).
	theChanges
		doWithIndex: [ :each :anIndex | 
			aLog
				addEntryWith: each
				tags: [ :theTags | 
					theTags at: #time put: DateAndTime now.
					(anIndex = 1 and: [ aHeadString notNil ])
						ifTrue: [ theTags at: #prior put: (GtLEpiceaLogAccess referenceFromString: aHeadString) ] ] ].
	aLog store flush.
	^ anOmbuDirectory / (aName , '.ombu')
]
