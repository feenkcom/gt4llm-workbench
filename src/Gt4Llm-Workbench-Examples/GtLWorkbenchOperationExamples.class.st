"
I test how a work session's operations run: where their steps are planned, what they own, how they share state, and how a failure is shown.

The examples run on a memory workbench with fake processes ({{gtClass:GtLWorkSessionOperation}}, {{gtClass:GtLOperationQueue}}) and cover:
- the steps are planned inside the operation, so a planner that fails fails the operation, never the caller ({{gtMethod:GtLWorkbenchOperationExamples>>#stepsAreBuiltInsideTheOperation}})
- an operation owns what it spawned: a Start that timed out stops its VM ({{gtMethod:GtLWorkbenchOperationExamples>>#timedOutStartLeavesNoImage}})
- an installation runs one image: a start on stale facts or a second work session on the same installation makes no second image ({{gtMethod:GtLWorkbenchOperationExamples>>#twoWorkSessionsOnOneInstallationNeverRunTwoImages}})
- the capacity of running images counts the starts in flight ({{gtMethod:GtLWorkbenchOperationExamples>>#capacityCountsStartsInFlight}})
- shared state is locked, so two port allocations never get the same port ({{gtMethod:GtLWorkbenchOperationExamples>>#parallelAllocationsNeverGetTheSamePort}})
- operations and probes run below the MCP server and the UI ({{gtMethod:GtLWorkbenchOperationExamples>>#backgroundWorkRunsBelowMcpAndUi}})
- the Failure view leads with the failed step and a readable stack, a failing end action is shown on the operation, and the failure context is kept only while the queue keeps the operation ({{gtMethod:GtLWorkbenchOperationExamples>>#failingEndActionIsShownOnTheOperation}})
- a code check over the workbench packages finds that every terminate of a process goes through the guard ({{gtMethod:GtLOperation class>>#terminateProcess:}})
- a code check finds no branch on the kind of file system ({{gtMethod:GtLWorkbenchOperationExamples>>#noBranchOnTheKindOfFileSystem}})

{{gtExample:GtLWorkbenchOperationExamples>>#failureViewShowsTheFailedStepAReadableStackAndADebugThatDebugs|codeExpanded=false|previewExpanded=true|previewHeight=250}}
"
Class {
	#name : 'GtLWorkbenchOperationExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Operations',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Operations'
}

{ #category : 'examples - threading' }
GtLWorkbenchOperationExamples >> backgroundWorkRunsBelowMcpAndUi [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-11 operations and probes run below the MCP server (24) and the UI (40), at the background priority of the settings'>
	| aSettings aProcess |
	aSettings := GtLWorkbenchSettings new.
	self assert: aSettings backgroundPriority < 24.
	aProcess := GtLBackgroundScheduler new
			newProcessFor: [ nil ]
			named: 'GtL probe example'
			priority: aSettings backgroundPriority.
	self assert: aProcess priority equals: aSettings backgroundPriority.
	GtLOperation terminateProcess: aProcess.
	self
		assert: (GtLSynchronousScheduler new
				newProcessFor: [ nil ]
				named: 'inline'
				priority: aSettings backgroundPriority) isNil.
	^ aSettings
]

{ #category : 'examples - locked shared state' }
GtLWorkbenchOperationExamples >> capacityCountsStartsInFlight [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-12 maxRunningImages is counted at admission, with the starts and creates in flight: a second start while the first has not run is refused'>
	| aFirst aSecond aWorkbench aScheduler aStart aRefused |
	aFirst := GtLWorkbenchExamples new stoppedWorkSession.
	aWorkbench := aFirst workbench.
	aSecond := (aWorkbench
			create: ((GtLWorkbenchExamples new requestIn: aWorkbench) title: 'Second one'))
			workSession.
	self assert: aSecond stopAgent isDone.
	self assert: aSecond stopImage isDone.
	aWorkbench settings maxRunningImages: 1.
	aScheduler := GtLSteppedScheduler new.
	aWorkbench environment scheduler: aScheduler.
	aStart := aFirst startImage.
	self assert: aStart isRefused not.
	aRefused := aSecond startImage.
	self assert: aRefused isRefused.
	self assert: (aRefused summary includesSubstring: 'the limit is 1').
	aScheduler runNext.
	self assert: aStart isDone description: [ aStart summary ].
	self assert: aWorkbench capacity admitted isEmpty.
	self assert: aSecond startImage isRefused.
	^ aRefused
]

{ #category : 'fixtures' }
GtLWorkbenchOperationExamples >> directTerminateSites [
	"The sites that send terminate to a process directly: the guard, the proxy that stands for a process in an example of the guard (the guard sends it), the error handlers that end their own process unless it is terminating already, and the selectors the guard looks for."

	^ Dictionary new
		at: 'GtLOperation class>>#terminateProcess:' put: 'the guard';
		at: 'GtLExampleProcessProxy>>#terminate'
			put: 'the process it stands for, sent by the guard';
		at: 'GtLExampleErrorRecorder>>#handleError:'
			put: 'its own process, after it recorded the error';
		at: 'GtLInvariantChecker>>#handleError:'
			put: 'its own process, after it recorded the error';
		at: 'GtLWorkbenchOperationExamples>>#terminateSelectors'
			put: 'the selectors the guard looks for, none sent';
		yourself
]

{ #category : 'examples - threading' }
GtLWorkbenchOperationExamples >> everyTerminateOfAProcessGoesThroughTheGuard [
	"A terminate waits for the unwinding of the process it terminates, and a second terminate of a process that is terminating cuts that unwinding short (its waits end at once) or fails at its bottom, which quits a headless image. So a process is terminated only through the guard, GtLOperation class>>#terminateProcess:, which claims it once, and an operation through GtLOperation>>#terminate, which uses the guard. Every method of the workbench packages that sends a terminate selector (isTerminateOutsideTheGuard:) is a known site, whatever its variables are named: operationTerminateSites terminate an operation, and directTerminateSites are the guard itself and the few that end their own process or stand for one. In a load of every package of packageNames each known site is looked for, so one whose class was renamed or removed is reported; in a load of only some groups, a known site of a class that is not loaded is not."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-7 a process is terminated only through the guard, GtLOperation class>>#terminateProcess:, an operation through GtLOperation>>#terminate; the only other terminates in the workbench packages are the guard''s own and those of a process that ends itself'>
	| isAFullLoad theSites theUnknown theGone |
	isAFullLoad := GtLWorkbenchPackages loadedPackages size
			= GtLWorkbenchPackages packageNames size.
	theSites := self terminateSitesIn: GtLWorkbenchPackages packageNames.
	theUnknown := theSites
			reject: [ :each | 
				(self operationTerminateSites includesKey: each)
					or: [ self directTerminateSites includesKey: each ] ].
	self
		assert: theUnknown isEmpty
		description: [ 'terminate sent outside the guard: ' , (', ' join: theUnknown) ].
	theGone := self operationTerminateSites keys , self directTerminateSites keys
			reject: [ :each | 
				(theSites includes: each)
					or: [ isAFullLoad not and: [ (self isSiteOfALoadedClass: each) not ] ] ].
	self
		assert: theGone isEmpty
		description: [ 'known terminate sites that no longer send terminate: ' , (', ' join: theGone) ].
	^ theSites
]

{ #category : 'examples' }
GtLWorkbenchOperationExamples >> failingEndActionIsShownOnTheOperation [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-13 an end action that fails (the carry rollback, restoring the old installation) is recorded on the operation; its summary, the Operations view and the last outcome say so; the journal reads it back done, as its ended line was written before its end actions, and a later workbench image reads the failure in the last outcome of session.json'>
	| aWorkSession anOperation aRestored |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	anOperation := GtLExampleStepsPlanner
			submit: #refreshConfiguration
			in: aWorkSession
			steps: [ :aPlanner | 
				aPlanner
					addStep: 'Change nothing'
					do: [ :aStep | 
						aStep
							addEndAction: [ :anEnded | self error: 'restoring the old installation failed' ] ] ].
	self assert: anOperation isDone description: [ anOperation summary ].
	self
		assert: (anOperation problems
				anySatisfy: [ :each | each includesSubstring: 'restoring the old installation failed' ]).
	self
		assert: (anOperation summary
				includesSubstring: 'an end action failed: restoring the old installation failed').
	self
		assert: (aWorkSession lastOutcome
				includesSubstring: 'restoring the old installation failed').
	self
		assert: ((aWorkSession operations detect: [ :each | each id = anOperation id ]) summary
				includesSubstring: 'restoring the old installation failed').
	aRestored := anOperation journal read operations
			detect: [ :each | each id = anOperation id ].
	self assert: aRestored isDone.
	self
		assert: (((GtLJson read: (aWorkSession directory / 'session.json') contents)
				at: 'lastOutcome') at: 'summary')
		equals: aWorkSession lastOutcome.
	^ anOperation
]

{ #category : 'examples' }
GtLWorkbenchOperationExamples >> failureContextIsKeptOnlyWhileTheQueueKeepsTheOperation [
	"A failed Start keeps the context of its failure for the debugger while its queue keeps it; once the bounded history forgets it, the context and its stack are let go. Its summary stays."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-3.8 failureContext is kept only while the operation is in a bounded history'>
	| aWorkSession aQueue aStart |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aQueue := aWorkSession queue.
	aWorkSession environment host processes imageBehavior: #exitsAtOnce.
	aStart := aWorkSession submitOperation: #startImage.
	self assert: aStart isFailed.
	self assert: aStart failureContext notNil.
	aQueue historyLimit: 1.
	GtLExampleStepsPlanner
		submit: #stopAgent
		in: aWorkSession
		steps: [ :aPlanner | aPlanner addStep: 'Nothing to do' do: [ :aStep |  ] ].
	self assert: (aQueue history includes: aStart) not.
	self assert: aStart failureContext isNil.
	self
		assert: (aStart summary
				includesSubstring: 'the image process ended before it reported ready').
	^ aStart
]

{ #category : 'examples' }
GtLWorkbenchOperationExamples >> failureViewShowsTheFailedStepAReadableStackAndADebugThatDebugs [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-14.2 the Failure view of a failed operation leads with the failed step and its message, then the error and one readable frame per line (class, selector, line) that opens its method; Debug is offered only with a kept stack, and an operation read back from the journal shows the frames its failed step''s end line kept'>
	| anOperation theRows theFrames aRestored |
	anOperation := GtLWorkbenchExamples new failedLaunch.
	theRows := anOperation failureRows.
	self assert: theRows first first equals: 'Failed step'.
	self
		assert: (theRows first second beginsWith: 'Wait for the agent process: no pid file').
	theFrames := theRows select: [ :each | each third isCompiledMethod ].
	self assert: theFrames notEmpty.
	self
		assert: (theFrames
				allSatisfy: [ :each | 
					(each second includesSubstring: '>>')
						and: [ each second size < 120 and: [ (each second includesSubstring: ' [ :') not ] ] ]).
	self
		assert: (theFrames
				anySatisfy: [ :each | each second beginsWith: 'GtLWorkSessionAgent>>record:of:step: line ' ]).
	self assert: anOperation canDebugFailure.
	self assert: anOperation failureContext sender notNil.
	self
		assert: (anOperation failureContext stack
				anySatisfy: [ :each | each method method selector = #record:of:step: ]).
	aRestored := anOperation journal read operations
			detect: [ :each | each id = anOperation id ].
	self assert: aRestored isFailed.
	self assert: aRestored canDebugFailure not.
	self
		assert: ((aRestored failureRows select: [ :each | each third isCompiledMethod ])
				collect: [ :each | each second ]) asArray
		equals: (theFrames collect: [ :each | each second ]) asArray.
	^ anOperation
]

{ #category : 'fixtures' }
GtLWorkbenchOperationExamples >> isSiteOfALoadedClass: aSite [
	"aSite names a method, as 'GtLOperation class>>#terminateProcess:' does."

	^ Smalltalk globals includesKey: (aSite substrings: ' >') first asSymbol
]

{ #category : 'fixtures' }
GtLWorkbenchOperationExamples >> isTerminateOutsideTheGuard: aNode [
	"A send of a terminate selector of a process, whatever its receiver is named, and a literal of one (perform: #terminate, #terminate value:, do: #terminate): its method is a site, known by its name. Not seen: a selector made at run time ('terminate' asSymbol, perform: aSelector)."

	(aNode isMessage and: [ self terminateSelectors includes: aNode selector ])
		ifTrue: [ ^ true ].
	^ aNode isLiteralNode
		and: [ aNode value isSymbol and: [ self terminateSelectors includes: aNode value ] ]
]

{ #category : 'examples - seams' }
GtLWorkbenchOperationExamples >> noBranchOnTheKindOfFileSystem [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-16 the core has no branch on the kind of file system: no isMemoryFileSystem in the workbench packages outside examples and fakes; the stores answer the exclusive create and the atomic replace'>
	| theSenders aDirectory |
	theSenders := (GtLWorkbenchPackages loadedPackages
			flatCollect: [ :aPackage | 
				(aPackage definedClasses
					reject: [ :each | 
						(each name includesSubstring: 'Examples')
							or: [ each name includesSubstring: 'Fake' ] ])
					flatCollect: [ :each | each methods , each class methods ] ])
			select: [ :each | each sendsSelector: #isMemoryFileSystem ].
	self assert: theSenders isEmpty description: [ theSenders printString ].
	aDirectory := FileSystem memory root / 'once'.
	self assert: (GtLWorkbenchLayout new createExclusively: aDirectory).
	self assert: (GtLWorkbenchLayout new createExclusively: aDirectory) not.
	(GtLAtomicFile on: aDirectory / 'a.json') writeJson: #(1).
	(GtLAtomicFile on: aDirectory / 'a.json') writeJson: #(2).
	self assert: (GtLAtomicFile on: aDirectory / 'a.json') readJson equals: #(2).
	self assert: aDirectory children size equals: 1.
	^ theSenders
]

{ #category : 'examples' }
GtLWorkbenchOperationExamples >> operationHistoryIsBoundedAndAPlanShownBeforeALaterOperationStaysStale [
	"The queue keeps the last operations only; whether a plan is stale is counted over every admitted operation, not over those it still keeps."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-3 the queue history is bounded, with its own count of admitted operations for the stale-plan check'>
	| aWorkSession aQueue anAction aPlan aConfirmed aBefore |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aQueue := aWorkSession queue.
	aQueue historyLimit: 3.
	aBefore := aQueue admittedCount.
	5
		timesRepeat: [ GtLExampleStepsPlanner
				submit: #stopAgent
				in: aWorkSession
				steps: [ :aPlanner | aPlanner addStep: 'Nothing to do' do: [ :aStep |  ] ] ].
	anAction := GtLWorkSessionMenuItem
			kind: (aWorkSession workbench registry kindAt: #stopImage)
			workSession: aWorkSession.
	aPlan := anAction plan.
	GtLExampleStepsPlanner
		submit: #stopAgent
		in: aWorkSession
		steps: [ :aPlanner | aPlanner addStep: 'Nothing to do' do: [ :aStep |  ] ].
	aConfirmed := anAction confirm: aPlan.
	self assert: aQueue history size equals: 3.
	self assert: aQueue admittedCount - aBefore equals: 6.
	self
		assert: ((aConfirmed refusalReason ifNil: [ '' ]) beginsWith: 'the plan is stale')
		description: [ aConfirmed summary ].
	^ aQueue
]

{ #category : 'fixtures' }
GtLWorkbenchOperationExamples >> operationTerminateSites [
	"Sites that terminate an operation: GtLOperation>>#terminate, which uses the guard."

	^ Dictionary new
		at: 'GtLInvariantChecker>>#cancelOrTerminate'
			put: 'an operation of a sequence';
		at: 'GtLInvariantChecker>>#chaos' put: 'an operation of a sequence';
		at: 'GtLInvariantChecker>>#restart'
			put: 'the operations of the image that restarts';
		at: 'GtLInstallReleaseExamples>>#aTerminatedOperationEndsAbandonedReleasesAndKeepsItsUndo'
			put: 'the operation of the example';
		at: 'GtLOperationCancelExamples>>#anOperationIsTerminatedOnceAlsoDuringItsUnwind'
			put: 'the operation of the example, three times';
		at: 'GtLOperationCancelExamples>>#anOperationTerminatedRightAfterALineEndsWithTheNextNumber'
			put: 'the operation of the example';
		at: 'GtLOperationCancelExamples>>#terminatingAnOperationDoesNotWaitForItsEnd'
			put: 'the operation of the example';
		at: 'GtLOperationChildrenExamples>>#aTerminatedParentCancelsItsChild'
			put: 'the parent operation of the example';
		at: 'GtLInstallReleaseExampleFixtures>>#interruptedInstallReadBackAfterARestart'
			put: 'the install that the restart interrupts';
		at: 'GtLInstallReleaseRepairExamples>>#readBackOf:cutWhileItsCommandRuns:'
			put: 'the operation of the example, cut while its command runs';
		at: 'GtLInstallReleaseRepairExamples>>#aDownloadCutWhileItsCommandRunsLeavesTheProcessFileThatNamesIt'
			put: 'the operation of the example, cut while its download runs';
		at: 'GtLOperationRepairExamples>>#aLongCommandThatEndedIsNoUndoAfterACut'
			put: 'the operation of the example, cut in its second step';
		at: 'GtLOperationRepairExamples>>#aLongCommandThatEndedAfterACutIsNoUndo'
			put: 'the operation of the example, cut while its long command runs';
		at: 'GtLOperationRunner>>#stopFromSnapshotBecause:'
			put: 'the operations of the earlier VM session';
		at: 'GtLOperationUndoExamples>>#anUndoAfterARestartNeverSignalsAReusedPid'
			put: 'the install that the restart interrupts';
		at: 'GtLWorkbenchBridgeExamples>>#aTerminatedOperationIsAFailureToTheUser'
			put: 'the operation of the example';
		yourself
]

{ #category : 'examples' }
GtLWorkbenchOperationExamples >> parallelAllocationsNeverGetTheSamePort [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-12 locked shared state: choosing a free port and reserving it is one step; a second allocation that comes while the first one probes waits and gets another port'>
	| aWorkbench anAllocator aProbe theFirst theSecond aFirstDone aSecondDone theProcesses |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	anAllocator := aWorkbench portAllocator.
	aProbe := GtLPausingPortProbe new.
	aWorkbench environment portProbe: aProbe.
	aFirstDone := Semaphore new.
	aSecondDone := Semaphore new.
	theProcesses := OrderedCollection new.
	[ theProcesses
		add: ([ [ theFirst := anAllocator nextFreePortOfKind: #mcp for: 'first' ]
				on: Error
				do: [ :anError | theFirst := anError messageText ].
			aFirstDone signal ] forkNamed: 'GtL example first allocation').
	self assert: (aProbe entered waitTimeoutMilliseconds: 2000) not.
	theProcesses
		add: ([ [ theSecond := anAllocator nextFreePortOfKind: #mcp for: 'second' ]
				on: Error
				do: [ :anError | theSecond := anError messageText ].
			aSecondDone signal ] forkNamed: 'GtL example second allocation').
	(Delay forMilliseconds: 50) wait.
	aProbe release.
	aFirstDone waitTimeoutMilliseconds: 2000.
	aSecondDone waitTimeoutMilliseconds: 2000 ]
		ensure: [ theProcesses do: [ :each | GtLOperation terminateProcess: each ] ].
	self assert: theFirst isInteger.
	self assert: theSecond isInteger.
	self assert: theFirst ~= theSecond.
	self assert: (anAllocator reservations at: theFirst) equals: 'first'.
	self assert: (anAllocator reservations at: theSecond) equals: 'second'.
	^ anAllocator
]

{ #category : 'examples - fresh preconditions' }
GtLWorkbenchOperationExamples >> startOnStaleFactsMakesNoSecondImage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-6 agent-workbench/rule-8 a start checks fresh state: a live VM that claims the installation (status file, workbench.lock) refuses the spawn; there are never two VMs'>
	| aWorkSession aProcessService aStart |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aProcessService := aWorkSession environment host processes.
	aProcessService spawnDetached: aWorkSession imageCommand.
	self assert: (aProcessService processesOfKind: #image) size equals: 1.
	self assert: aWorkSession status state equals: GtLWorkSessionState stopped.
	aStart := aWorkSession startImage.
	self assert: aStart isFailed.
	self
		assert: aStart failedStep label
		equals: 'Check that no image of the installation runs'.
	self assert: (aStart summary includesSubstring: 'is alive').
	self assert: (aProcessService processesOfKind: #image) size equals: 1.
	^ aStart
]

{ #category : 'examples - operations own children' }
GtLWorkbenchOperationExamples >> stepsAreBuiltInsideTheOperation [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-5 the steps are built inside the operation: a planner that raises fails the operation, never the caller (a UI or MCP request)'>
	| aWorkSession anOperation |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	anOperation := GtLExampleStepsPlanner
			submit: #stopAgent
			in: aWorkSession
			steps: [ :aPlanner | self error: 'the spec cannot build this' ].
	self assert: anOperation isFailed.
	self
		assert: (anOperation summary includesSubstring: 'the spec cannot build this').
	self assert: aWorkSession isBusy not.
	^ anOperation
]

{ #category : 'examples' }
GtLWorkbenchOperationExamples >> stoppedRowSaysWhichWorkSessionUsesItsInstallation [
	"Two work sessions share one installation and the first one's image runs: the second row says so, and its Start is refused with that reason before anything runs."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-8 a Stopped reason names the work session whose image uses the installation'>
	| aWorkbench theWorkSessions aStart |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	GtLFakeWorkbenchProcesses
		createInstallationIn: (aWorkbench layout root fileSystem / 'images' / 'shared') ensureCreateDirectory.
	theWorkSessions := #('First on shared' 'Second on shared')
			collect: [ :aTitle | 
				| aRequest anOperation |
				aRequest := (GtLWorkbenchExamples new requestIn: aWorkbench)
						title: aTitle;
						yourself.
				aRequest imageSource: (GtLExistingInstallationImageSource path: '/images/shared').
				anOperation := aWorkbench create: aRequest.
				self assert: anOperation isDone description: [ anOperation summary ].
				self assert: anOperation workSession shutdown isDone.
				anOperation workSession ].
	self assert: theWorkSessions first startImage isDone.
	aWorkbench monitor probeAll.
	self
		assert: theWorkSessions second status printString
		equals: 'Stopped · installation in use by ' , theWorkSessions first name.
	aStart := theWorkSessions second startImage.
	self assert: aStart isRefused.
	self
		assert: aStart refusalReason
		equals: 'the installation is in use by ' , theWorkSessions first name
				, ': stop its image first'.
	^ aStart
]

{ #category : 'fixtures' }
GtLWorkbenchOperationExamples >> terminateSelectors [
	^ #(#terminate #terminateActive #terminateRealActive)
]

{ #category : 'fixtures' }
GtLWorkbenchOperationExamples >> terminateSitesIn: thePackageNames [
	"The methods that send a terminate selector of a process, perform it or use it as a block (isTerminateOutsideTheGuard:), whatever the receiver is named: a site is known by its method, which must be one that may terminate a process (the guard's own, or one of the known sites)."

	| theSites |
	theSites := Set new.
	thePackageNames
		do: [ :aName | 
			(PackageOrganizer default packageNamed: aName ifAbsent: [ nil ])
				ifNotNil: [ :aPackage | 
					aPackage methods
						do: [ :aMethod | 
							(aMethod ast allChildren anySatisfy: [ :each | self isTerminateOutsideTheGuard: each ])
								ifTrue: [ theSites add: aMethod printString ] ] ] ].
	^ theSites asSortedCollection asArray

]

{ #category : 'examples - threading' }
GtLWorkbenchOperationExamples >> theGuardFlagsAProcessNamedLikeAnOperationAndAPerformOfTerminate [
	"The check of everyTerminateOfAProcessGoesThroughTheGuard knows a site by its method, never by the name of a variable: a send of terminate to a variable named as an operation is a site too, and so are a perform of terminate, a terminate symbol used as a block, and the other terminate selectors of a process."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-7 the terminate guard flags every terminate of a process, whatever its receiver is named: a variable named as an operation, a perform of terminate, the terminate symbol as a block, terminateActive and terminateRealActive'>
	| isFlagged |
	isFlagged := [ :aSource | 
		(RBParser parseMethod: aSource) allChildren
			anySatisfy: [ :each | self isTerminateOutsideTheGuard: each ] ].
	self assert: (isFlagged value: 'a anOperation terminate').
	self assert: (isFlagged value: 'a aParentOperation terminate').
	self assert: (isFlagged value: 'a | anOperation | anOperation := aProcess. anOperation terminate').
	self assert: (isFlagged value: 'a #terminate value: aProcess').
	self assert: (isFlagged value: 'a theProcesses do: #terminate').
	self assert: (isFlagged value: 'a Processor terminateActive').
	self assert: (isFlagged value: 'a aProcess terminateRealActive').
	self assert: (isFlagged value: 'a anOperation terminateProcess: aProcess') not.
	self assert: (isFlagged value: 'a anOperation process terminate').
	self assert: (isFlagged value: 'a anOperationProcess terminate').
	self assert: (isFlagged value: 'a operationProcess terminate').
	self assert: (isFlagged value: 'a aParentProcess terminate').
	self assert: (isFlagged value: 'a aProcess perform: #terminate').
	self assert: (isFlagged value: 'a aProcess perform: #suspend') not.
	^ isFlagged
]

{ #category : 'examples - operations own children' }
GtLWorkbenchOperationExamples >> timedOutStartLeavesNoImage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-7 an operation owns what it spawned: a start that timed out stops its VM; the work session is Stopped and the next start makes one VM'>
	| aWorkSession aProcessService aStart aSecond |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aProcessService := aWorkSession environment host processes.
	aProcessService imageBehavior: #neverReady.
	aStart := aWorkSession startImage.
	self assert: aStart isFailed.
	self assert: aStart failedStep label equals: 'Wait until the image is ready'.
	self assert: (aProcessService processesOfKind: #image) isEmpty.
	self assert: aWorkSession imageProcess isNil.
	aWorkSession workbench monitor probeAll.
	self assert: aWorkSession status state equals: GtLWorkSessionState stopped.
	aProcessService imageBehavior: #ready.
	aSecond := aWorkSession startImage.
	self assert: aSecond isDone description: [ aSecond summary ].
	self assert: (aProcessService processesOfKind: #image) size equals: 1.
	^ aSecond
]

{ #category : 'examples - threading' }
GtLWorkbenchOperationExamples >> transcriptReadIsBoundedPerTick [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-7.5 agent-workbench/rule-11 the first read of a big transcript is bounded per monitor tick (transcriptChunksPerTick chunks); the rest waits for the next tick'>
	| aFile aReader anActivity theCalls aTranscript |
	aFile := FileSystem memory / 'transcript.jsonl'.
	aFile
		writeStreamDo: [ :aStream | 
			GtLClaudeTranscriptRecords new oneTurnWithASubAgentAndATitle
				do: [ :each | 
					aStream
						nextPutAll: each;
						nextPut: Character lf ] ].
	aReader := (GtLSessionEntryReader claudeCodeOn: aFile)
			chunkSize: 100;
			yourself.
	aTranscript := (GtLTranscript on: aFile)
			reader: aReader;
			yourself.
	anActivity := aTranscript activity.
	self assert: (aTranscript readWith: nil maxChunks: 2).
	self assert: aReader chunksRead equals: 2.
	self assert: aReader remainingBytes > 0.
	theCalls := 1.
	[ aReader remainingBytes > 0 ]
		whileTrue: [ aTranscript readWith: nil maxChunks: 2.
			theCalls := theCalls + 1 ].
	self assert: theCalls > 2.
	self assert: anActivity title equals: 'Debugger stack filter'.
	self assert: GtLWorkbenchSettings new transcriptChunksPerTick equals: 2.
	^ anActivity
]

{ #category : 'examples - precondition' }
GtLWorkbenchOperationExamples >> twoWorkSessionsOnOneInstallationNeverRunTwoImages [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-8 one image per installation: the workbench image writes workbench.lock at the spawn, so a second work session on the same installation is refused while the first VM has not run its startup yet; a lock written for another work session refuses the spawn but leaves this work session Stopped: its state comes from its own VM only'>
	| aWorkbench aProcessService theWorkSessions aWaiter aFirstStart aSecondStart anEnded aSecondState |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	GtLFakeWorkbenchProcesses
		createInstallationIn: (aWorkbench layout root fileSystem / 'images' / 'shared') ensureCreateDirectory.
	aProcessService := aWorkbench environment host processes.
	theWorkSessions := #('First on shared' 'Second on shared')
			collect: [ :aTitle | 
				| aRequest anOperation |
				aRequest := (GtLWorkbenchExamples new requestIn: aWorkbench)
						title: aTitle;
						yourself.
				aRequest imageSource: (GtLExistingInstallationImageSource path: '/images/shared').
				anOperation := aWorkbench create: aRequest.
				self assert: anOperation isDone description: [ anOperation summary ].
				self assert: anOperation workSession shutdown isDone.
				anOperation workSession ].
	self assert: (aProcessService processesOfKind: #image) isEmpty.
	aProcessService imageBehavior: #startupPending.
	aWaiter := GtLPausingWaiter clock: aWorkbench environment clock.
	aWorkbench environment waiter: aWaiter.
	anEnded := Semaphore new.
	[ [ aFirstStart := theWorkSessions first startImage ]
		on: Error
		do: [ :anError | anError return: nil ].
	anEnded signal ] fork.
	self assert: (aWaiter entered waitTimeoutMilliseconds: 2000) not.
	self assert: (aProcessService processesOfKind: #image) size equals: 1.
	aSecondStart := theWorkSessions second startImage.
	aSecondState := theWorkSessions second status state.
	aWaiter release.
	self assert: (anEnded waitTimeoutMilliseconds: 2000) not.
	self assert: aSecondStart isFailed.
	self
		assert: aSecondStart failedStep label
		equals: 'Check that no image of the installation runs'.
	self assert: (aSecondStart summary includesSubstring: 'the installation lock').
	self assert: aSecondState equals: GtLWorkSessionState stopped.
	self
		assert: (aProcessService commands
				select: [ :each | each executable endsWith: 'GlamorousToolkit-cli' ]) size
		equals: 3.
	self assert: (aFirstStart notNil and: [ aFirstStart isFailed ]).
	self assert: (aProcessService processesOfKind: #image) isEmpty.
	^ aSecondStart
]
