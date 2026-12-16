"
I am the examples of how operations run: steps built inside the operation, processes owned until handed over, fresh preconditions, one image per installation, locked shared state, background priorities, and failures shown with their step and stack.
"
Class {
	#name : 'GtLWorkbenchOperationExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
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
	aProcess terminate.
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

{ #category : 'examples - recovery' }
GtLWorkbenchOperationExamples >> failingEndActionIsShownOnTheOperation [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-13 an end action that fails (the carry rollback, restoring the old installation) is recorded on the operation; its summary, the Operations view, the last outcome and the journal say so, and a later manager reads it from the journal'>
	| aWorkSession anOperation aRestored |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	anOperation := aWorkSession
			submit: #refreshConfiguration
			building: [ :anOperationToBuild | 
				anOperationToBuild addStep: 'Change nothing' do: [ :aStep | nil ].
				anOperationToBuild
					addEndAction: [ :anEnded | self error: 'restoring the old installation failed' ] ].
	self assert: anOperation isDone description: [ anOperation summary ].
	self
		assert: (anOperation recoveryProblems
				anySatisfy: [ :each | each includesSubstring: 'restoring the old installation failed' ]).
	self
		assert: (anOperation summary
				includesSubstring: 'recovery failed: restoring the old installation failed').
	self
		assert: (aWorkSession lastOutcome
				includesSubstring: 'restoring the old installation failed').
	self
		assert: ((aWorkSession operations detect: [ :each | each id = anOperation id ]) summary
				includesSubstring: 'restoring the old installation failed').
	aRestored := aWorkSession journal operations
			detect: [ :each | each id = anOperation id ].
	self assert: aRestored isDone.
	self
		assert: (aRestored summary
				includesSubstring: 'recovery failed: restoring the old installation failed').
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
	aWorkSession environment processRunner imageBehavior: #exitsAtOnce.
	aStart := aWorkSession submitOperation: #startImage.
	self assert: aStart isFailed.
	self assert: aStart failureContext notNil.
	aQueue historyLimit: 1.
	aWorkSession
		submit: #stopAgent
		building: [ :anOperation | anOperation addStep: 'Nothing to do' do: [ :aStep |  ] ].
	self assert: (aQueue history includes: aStart) not.
	self assert: aStart failureContext isNil.
	self
		assert: (aStart summary
				includesSubstring: 'the image process ended before it reported ready').
	^ aStart
]

{ #category : 'examples - recovery' }
GtLWorkbenchOperationExamples >> failureViewShowsTheFailedStepAReadableStackAndADebugThatDebugs [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-14.2 the Failure view of a failed operation leads with the failed step and its message, then the error and one readable frame per line (class, selector, line) that opens its method; Debug is offered only with a kept stack, and an operation read back from the journal says its stack is not kept'>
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
	aRestored := anOperation workSession journal operations
			detect: [ :each | each id = anOperation id ].
	self assert: aRestored isFailed.
	self assert: aRestored canDebugFailure not.
	self
		assert: (aRestored failureRows
				anySatisfy: [ :each | each first = 'Stack' and: [ each second includesSubstring: 'not kept' ] ]).
	^ anOperation
]

{ #category : 'examples - seams' }
GtLWorkbenchOperationExamples >> noBranchOnTheKindOfFileSystem [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-16 the core has no branch on the kind of file system: no isMemoryFileSystem in the two packages outside examples and fakes; the stores answer the exclusive create and the atomic replace'>
	| theSenders aDirectory |
	theSenders := (#('Gt4Llm-Workbench-Session' 'Gt4Llm-Workbench')
			flatCollect: [ :aName | 
				(aName asPackage definedClasses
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
		timesRepeat: [ aWorkSession
				submit: #stopAgent
				building: [ :anOperation | anOperation addStep: 'Nothing to do' do: [ :aStep |  ] ] ].
	anAction := GtLWorkSessionAction
			kind: (aWorkSession workbench registry kindAt: #stopImage)
			workSession: aWorkSession.
	aPlan := anAction plan.
	aWorkSession
		submit: #stopAgent
		building: [ :anOperation | anOperation addStep: 'Nothing to do' do: [ :aStep |  ] ].
	aConfirmed := anAction confirm: aPlan.
	self assert: aQueue history size equals: 3.
	self assert: aQueue admittedCount - aBefore equals: 6.
	self
		assert: ((aConfirmed refusalReason ifNil: [ '' ]) beginsWith: 'the plan is stale')
		description: [ aConfirmed summary ].
	^ aQueue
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
		ensure: [ theProcesses do: [ :each | each isTerminated ifFalse: [ each terminate ] ] ].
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
	| aWorkSession aRunner aStart |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aRunner := aWorkSession environment processRunner.
	aRunner spawnDetached: aWorkSession imageCommand.
	self assert: (aRunner processesOfKind: #image) size equals: 1.
	self assert: aWorkSession status state equals: GtLWorkSessionState stopped.
	aStart := aWorkSession startImage.
	self assert: aStart isFailed.
	self
		assert: aStart failedStep label
		equals: 'Check that no image of the installation runs'.
	self assert: (aStart summary includesSubstring: 'is alive').
	self assert: (aRunner processesOfKind: #image) size equals: 1.
	^ aStart
]

{ #category : 'examples - operations own children' }
GtLWorkbenchOperationExamples >> stepsAreBuiltInsideTheOperation [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-5 the steps are built inside the operation: a builder that raises fails the operation, never the caller (a UI or MCP request)'>
	| aWorkSession anOperation |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	anOperation := aWorkSession
			submit: #stopAgent
			building: [ :anUnbuilt | self error: 'the spec cannot build this' ].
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
	GtLFakeProcessRunner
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

{ #category : 'examples - operations own children' }
GtLWorkbenchOperationExamples >> timedOutStartLeavesNoImage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-7 an operation owns what it spawned: a start that timed out stops its VM; the work session is Stopped and the next start makes one VM'>
	| aWorkSession aRunner aStart aSecond |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aRunner := aWorkSession environment processRunner.
	aRunner imageBehavior: #neverReady.
	aStart := aWorkSession startImage.
	self assert: aStart isFailed.
	self assert: aStart failedStep label equals: 'Wait until the image is ready'.
	self assert: (aRunner processesOfKind: #image) isEmpty.
	self assert: aWorkSession imageProcess isNil.
	aWorkSession workbench monitor probeAll.
	self assert: aWorkSession status state equals: GtLWorkSessionState stopped.
	aRunner imageBehavior: #ready.
	aSecond := aWorkSession startImage.
	self assert: aSecond isDone description: [ aSecond summary ].
	self assert: (aRunner processesOfKind: #image) size equals: 1.
	^ aSecond
]

{ #category : 'examples - threading' }
GtLWorkbenchOperationExamples >> transcriptReadIsBoundedPerTick [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-7.5 agent-workbench/rule-11 the first read of a big transcript is bounded per monitor tick (transcriptChunksPerTick chunks); the rest waits for the next tick'>
	| aFile aReader anActivity theCalls |
	aFile := FileSystem memory / 'transcript.jsonl'.
	aFile
		writeStreamDo: [ :aStream | 
			GtLClaudeTranscriptRecords new oneTurnWithASubAgentAndATitle
				do: [ :each | 
					aStream
						nextPutAll: each;
						nextPut: Character lf ] ].
	aReader := (GtLClaudeTranscriptReader on: aFile)
			chunkSize: 100;
			yourself.
	anActivity := GtLAgentActivity new.
	self assert: (aReader readInto: anActivity maxChunks: 2).
	self assert: aReader chunksRead equals: 2.
	self assert: aReader remainingBytes > 0.
	theCalls := 1.
	[ aReader remainingBytes > 0 ]
		whileTrue: [ aReader readInto: anActivity maxChunks: 2.
			theCalls := theCalls + 1 ].
	self assert: theCalls > 2.
	self assert: anActivity title equals: 'Debugger stack filter'.
	self assert: GtLWorkbenchSettings new transcriptChunksPerTick equals: 2.
	^ anActivity
]

{ #category : 'examples - precondition' }
GtLWorkbenchOperationExamples >> twoWorkSessionsOnOneInstallationNeverRunTwoImages [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-8 one image per installation: the manager writes workbench.lock at the spawn, so a second work session on the same installation is refused while the first VM has not run its startup yet; a lock written for another work session refuses the spawn but leaves this work session Stopped: its state comes from its own VM only'>
	| aWorkbench aRunner theWorkSessions aWaiter aFirstStart aSecondStart anEnded aSecondState |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	GtLFakeProcessRunner
		createInstallationIn: (aWorkbench layout root fileSystem / 'images' / 'shared') ensureCreateDirectory.
	aRunner := aWorkbench environment processRunner.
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
	self assert: (aRunner processesOfKind: #image) isEmpty.
	aRunner imageBehavior: #startupPending.
	aWaiter := GtLPausingWaiter clock: aWorkbench environment clock.
	aWorkbench environment waiter: aWaiter.
	anEnded := Semaphore new.
	[ [ aFirstStart := theWorkSessions first startImage ]
		on: Error
		do: [ :anError | anError return: nil ].
	anEnded signal ] fork.
	self assert: (aWaiter entered waitTimeoutMilliseconds: 2000) not.
	self assert: (aRunner processesOfKind: #image) size equals: 1.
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
		assert: (aRunner commands
				select: [ :each | each executable endsWith: 'GlamorousToolkit-cli' ]) size
		equals: 3.
	self assert: (aFirstStart notNil and: [ aFirstStart isFailed ]).
	self assert: (aRunner processesOfKind: #image) isEmpty.
	^ aSecondStart
]
