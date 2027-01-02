"
I test how a work session's operations run: where their steps are planned, what they own, how they share state, and how a failure is shown.

The operations ({{gtClass:GtLWorkSessionOperation}}) and the submissions that keep them ({{gtClass:GtLWorkSessionSubmissions}}) run on a memory workbench with fake processes. The examples cover:
- the steps are planned inside the operation, so a planner that fails fails the operation, never the caller ({{gtMethod:GtLWorkbenchOperationExamples>>#stepsAreBuiltInsideTheOperation}})
- an operation owns what it spawned: a Start that timed out stops its VM ({{gtMethod:GtLWorkbenchOperationExamples>>#timedOutStartLeavesNoImage}})
- an installation runs one image: a start on stale facts or a second work session on the same installation makes no second image ({{gtMethod:GtLWorkbenchOperationExamples>>#twoWorkSessionsOnOneInstallationNeverRunTwoImages}})
- the running limit of images counts the starts in flight ({{gtMethod:GtLWorkbenchOperationExamples>>#runningLimitCountsStartsInFlight}})
- shared state is locked, so two port allocations never get the same port ({{gtMethod:GtLWorkbenchOperationExamples>>#parallelAllocationsNeverGetTheSamePort}})
- operations and probes run below the MCP server and the UI ({{gtMethod:GtLWorkbenchOperationExamples>>#backgroundWorkRunsBelowMcpAndUi}})
- the Failure view leads with the failed step and a readable stack, a failing end action is shown on the operation, and the failure context is kept only while the submissions keep the operation ({{gtMethod:GtLWorkbenchOperationExamples>>#failingEndActionIsShownOnTheOperation}})
- code checks over the workbench packages: every terminate of a process goes through the guard {{gtMethod:GtLProcessTerminator class>>#terminate:}} ({{gtMethod:GtLWorkbenchOperationExamples>>#everyTerminateOfAProcessGoesThroughTheGuard}}), no code branches on the kind of file system ({{gtMethod:GtLWorkbenchOperationExamples>>#noBranchOnTheKindOfFileSystem}}), and every undo of the production code is of a listed class with a check of its own ({{gtMethod:GtLWorkbenchOperationExamples>>#everyProductionUndoIsOfAListedClassWithACheckOfItsOwn}})
"
Class {
	#name : 'GtLWorkbenchOperationExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Operations',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Operations'
}

{ #category : 'examples' }
GtLWorkbenchOperationExamples >> aFailingBlockOfBackgroundWorkIsAMonitorError [
	"The workbench's background work (a read, a settling, an enabling, Stop all) is a promise of its scheduler: its then: block gets the work's value, and an error of the work or of the then: block is one of the monitor's errors, never lost, with the text its caller gives and not the name of its process."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-11 background work is a promise; an error of it or of its then: block is one of the monitor''s errors'>
	| aWorkbench theValues aPromise |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	theValues := OrderedCollection new.
	aPromise := aWorkbench
			inBackground: [ 3 + 4 ]
			named: 'GtL example work'
			noting: 'example work: '
			then: [ :aValue | 
				theValues add: aValue.
				1 / 0 ].
	self assert: aPromise isFulfilled.
	self assert: theValues asArray equals: #(7).
	aWorkbench
		inBackground: [ nil foo ]
		named: 'GtL example read'
		noting: 'reading the example: '
		then: [ :aValue | theValues add: aValue ].
	self assert: theValues asArray equals: #(7).
	self
		assert: (aWorkbench monitor errors collect: [ :each | each value ]) asArray
		equals: #('reading the example: #foo was sent to nil' 'example work: ZeroDivide').
	^ aWorkbench monitor
]

{ #category : 'examples' }
GtLWorkbenchOperationExamples >> aPlannerThatFailsAtTheSubmitEndsTheOperationWithoutRunningIt [
	"A work session operation's steps are planned once, before its admission. A planner that fails there ends the operation failed at once with why: it is not asked again, nothing runs and nothing is journaled, and the failure can still be debugged."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-5 the steps are planned once before the submit: a planner that raises fails the operation, never the caller, and no operation runs or is journaled without its steps'>
	| aWorkSession theCalls anOperation |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	theCalls := 0.
	anOperation := GtLExampleStepsPlanner
			submit: #stopAgent
			in: aWorkSession
			steps: [ :aPlanner | 
				theCalls := theCalls + 1.
				theCalls = 1 ifTrue: [ self error: 'the planner fails once' ].
				aPlanner
					addStep: 'A step planned later'
					do: [ :aStep | aStep message: 'ran' ] ].
	self assert: anOperation isFailed.
	self assert: anOperation reason equals: 'the planner fails once'.
	self assert: theCalls equals: 1.
	self assert: anOperation steps isEmpty.
	self assert: anOperation canDebugFailure.
	self
		assert: (aWorkSession operationTarget journal operations
				noneSatisfy: [ :each | each id = anOperation id ]).
	self assert: aWorkSession isBusy not.
	^ anOperation
]

{ #category : 'examples' }
GtLWorkbenchOperationExamples >> aPlannerThatRaisesOnABusyWorkSessionIsRefusedUnjournaled [
	"A planner that raises on a work session that another operation holds: the busy rule refuses the operation, which journals nothing, since its plan has no steps. A planner that raises on a free work session fails its operation, unjournaled too (stepsAreBuiltInsideTheOperation)."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-5 the steps are built by the operation before its admission: a planner that raises fails the operation, or a rule refuses it first, never the caller (a UI or MCP request), and nothing of it is journaled'>
	| aWorkSession anEnvironment aScheduler aBusy anOperation |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	anEnvironment := aWorkSession workbench system.
	aScheduler := GtLSteppedScheduler new.
	anEnvironment scheduler: aScheduler.
	aBusy := GtLExampleStepsPlanner
			submit: #refreshConfiguration
			in: aWorkSession
			steps: [ :aPlanner | aPlanner addStep: 'Render' do: [ :aStep | aStep message: 'rendered' ] ].
	self assert: aWorkSession isBusy.
	anOperation := GtLExampleStepsPlanner
			submit: #stopAgent
			in: aWorkSession
			steps: [ :aPlanner | self error: 'the planner broke' ].
	self assert: anOperation isRefused.
	self
		assert: anOperation refusingRuleName
		equals: GtLOperationAdmission busyRuleName.
	self assert: anOperation buildProblem notNil.
	self
		assert: (aWorkSession operationTarget journal operations
				noneSatisfy: [ :each | each id = anOperation id ]).
	aScheduler runNext.
	self assert: aBusy isDone.
	^ anOperation
]

{ #category : 'examples - threading' }
GtLWorkbenchOperationExamples >> anErrorThatEscapesAnOperationIsAMonitorError [
	"An error that escapes an operation's run in the workbench's forking scheduler ends the operation failed, once, and is one of the monitor's errors, with the error's description when its text cannot be read."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-11 an error that escapes an operation''s process ends it failed and is one of the monitor''s errors'>
	| aWorkbench anEnvironment aTarget anOperation |
	aWorkbench := GtLWorkbenchExamples new createdWorkSession workbench.
	aWorkbench system
		scheduler: GtLForkingScheduler new;
		poller: (GtLConditionPoller new
				pollInterval: 10 milliSeconds;
				yourself).
	anEnvironment := aWorkbench operationEnvironment
			register: GtLExamplePlanner new;
			yourself.
	aTarget := anEnvironment workbenchTarget.
	anOperation := GtLExampleEscapingErrorOperation
			plan: (GtLPlan new
					id: anEnvironment ids next;
					kindKey: 'example';
					label: 'Example';
					targetId: aTarget id;
					epoch: aTarget epoch;
					yourself)
			target: aTarget
			environment: anEnvironment.
	anEnvironment runner submitOperation: anOperation confirmed: nil.
	self assert: (anOperation waitWithin: 5 seconds) kind equals: #failed.
	self
		assert: (aWorkbench monitor errors collect: [ :each | each value ]) asArray
		equals: #('Example: its process failed: an error whose text cannot be read').
	^ anOperation
]

{ #category : 'examples' }
GtLWorkbenchOperationExamples >> anOperationRunWithoutItsStepsBuiltRunsNoneAndFails [
	"A work session's operation builds its steps once, before its submit (prepareToSubmit). One run without that runs no step: it fails and says why."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-4 an operation is planned once, before its admission, and never runs without its steps'>
	| aWorkSession aRan anOperation |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aRan := false.
	anOperation := GtLExampleStepsPlanner
			operationOf: #refreshConfiguration
			in: aWorkSession
			steps: [ :aPlanner | aPlanner addStep: 'Note' do: [ :aStep | aRan := true ] ].
	anOperation run.
	self assert: aRan not.
	self assert: anOperation state equals: #failed.
	self
		assert: anOperation reason
		equals: 'its steps were not built: it runs only once prepared to submit (prepareToSubmit)'.
	^ anOperation
]

{ #category : 'examples' }
GtLWorkbenchOperationExamples >> anOwnedProcessThatSurvivesAnEndStaysANoteUntilItIsGone [
	"A failed operation stops what it still owns at its end. A process that survives, here a build whose liveness cannot be read, is a note of the work session's problems, also after another operation ended, until a later end or probe finds it gone."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-7 an operation that did not end done stops at its end what it still owns'>
	| aWorkSession aFailed aRoot aNote |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aFailed := GtLOperationCancelExamples new
			anEndRunsItsEndActionsWhenItsProcessesCannotBeStopped.
	aRoot := aFailed ownedProcesses survivors first.
	aWorkSession problems noteEndOf: aFailed.
	aNote := aFailed label , ': owned process still alive: ' , aRoot printString.
	self assert: (aWorkSession problems notes includes: aNote) not.
	self
		assert: (GtLExampleStepsPlanner
				submit: #refreshConfiguration
				in: aWorkSession
				steps: [ :aPlanner | aPlanner addStep: 'Nothing' do: [ :aStep |  ] ]) isDone.
	self assert: (aWorkSession problems notes includes: aNote).
	aRoot
		failLivenessReads: 0;
		kill.
	aWorkSession problems forgetGoneSurvivors.
	self assert: (aWorkSession problems notes includes: aNote) not.
	^ aWorkSession
]

{ #category : 'examples - threading' }
GtLWorkbenchOperationExamples >> backgroundWorkRunsBelowMcpAndUi [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-11 operations and probes run below the MCP server (24) and the UI (40), at the background priority of the settings'>
	| aSettings aScheduler aProcess |
	aSettings := GtLWorkbenchSettings new.
	self assert: aSettings backgroundPriority < 24.
	aScheduler := GtLForkingScheduler new
			priority: [ aSettings backgroundPriority ].
	aProcess := aScheduler backgroundProcessFor: [ nil ] named: 'GtL probe example'.
	self assert: aProcess priority equals: aSettings backgroundPriority.
	GtLProcessTerminator terminate: aProcess.
	self
		assert: (GtLInlineScheduler new backgroundProcessFor: [ nil ] named: 'inline') isNil.
	^ aSettings
]

{ #category : 'fixtures' }
GtLWorkbenchOperationExamples >> directTerminateSites [
	"The sites that send terminate to a process directly: the guard, the proxy that stands for a process in an example of the guard (the guard sends it), the error handlers that end their own process unless it is terminating already, and the selectors the guard looks for."

	^ Dictionary new
		at: 'GtLProcessTerminator class>>#terminate:' put: 'the guard';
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

{ #category : 'examples' }
GtLWorkbenchOperationExamples >> everyProductionUndoIsOfAListedClassWithACheckOfItsOwn [
	"An undo whose start is journaled and whose end is not runs again at the next Undo, so its check must tell whether it already ran. The undo classes of the production code are listed here: every production undoActionIn: answers an instance of one of them or nil, every production sender of addUndo: in the workbench packages adds one of them (GT's refactoring change managers have an addUndo: of their own), and each of them has a check of its own (checkIn:). A new undo class, or an undo made in a helper method, fails this example until it is listed; whether its check tells that it ran is for its author to show."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.2 every undo checks whether it ran, so an Undo after an interrupted undo runs it again only when needed'>
	| theListed isProduction theFound theNilOnes |
	theListed := {GtLChangeCodePolicyAction.
			GtLChangeRunModeAction.
			GtLChangeSettingAction.
			GtLDeleteMarkedFolderAction.
			GtLForgetCarriedWorkAction.
			GtLMoveBackFromTrashAction.
			GtLReallocatePortsAction.
			GtLRemoveCreatedFolderAction.
			GtLRemoveImageNewAction.
			GtLRemoveMcpServiceAction.
			GtLRenameWorkSessionAction.
			GtLRestoreOtherTranscriptsAction.
			GtLStopProcessTreeAction} asSet.
	isProduction := [ :aMethod | 
		(GtLWorkbenchPackages packageNames includes: aMethod package name)
			and: [ (aMethod package name endsWith: '-Examples') not ] ].
	theFound := Set new.
	theNilOnes := OrderedCollection new.
	GtLAction allSubclasses
		do: [ :aClass | 
			(aClass compiledMethodAt: #undoActionIn: ifAbsent: [ nil ])
				ifNotNil: [ :aMethod | 
					(isProduction value: aMethod)
						ifTrue: [ | theClasses |
							theClasses := (aMethod referencedClasses
									select: [ :each | each inheritsFrom: GtLAction ]) asSet.
							(aMethod sendsSelector: #class) ifTrue: [ theClasses add: aClass ].
							theClasses
								ifEmpty: [ self
										assert: (aMethod ast allChildren
												select: [ :each | each isReturn ]
												thenCollect: [ :each | each value ]) asArray
										equals: {RBLiteralValueNode value: nil}.
									theNilOnes add: aClass ]
								ifNotEmpty: [ self
										assert: (theClasses difference: theListed) isEmpty
										description: [ aMethod printString , ' answers an undo that is not listed' ].
									theFound addAll: theClasses ] ] ] ].
	(SystemNavigation default allSendersOf: #addUndo:)
		do: [ :aReference | 
			(isProduction value: aReference compiledMethod)
				ifTrue: [ | theClasses |
					theClasses := (aReference compiledMethod referencedClasses
							select: [ :each | each inheritsFrom: GtLAction ]) asSet.
					self assert: theClasses notEmpty.
					self
						assert: (theClasses difference: theListed) isEmpty
						description: [ aReference printString , ' adds an undo that is not listed' ].
					theFound addAll: theClasses ] ].
	self assert: theFound equals: theListed.
	self
		assert: (theListed
				select: [ :each | (each lookupSelector: #checkIn:) methodClass == GtLAction ])
				isEmpty.
	^ OrderedDictionary new
		at: 'undo classes' put: (theListed asArray sort: [ :a :b | a name < b name ]);
		at: 'actions whose undoActionIn: answers nil'
			put: (theNilOnes asArray sort: [ :a :b | a name < b name ]);
		yourself
]

{ #category : 'examples - threading' }
GtLWorkbenchOperationExamples >> everyTerminateOfAProcessGoesThroughTheGuard [
	"A terminate waits for the unwinding of the process it terminates, and a second terminate of a process that is terminating cuts that unwinding short (its waits end at once) or fails at its bottom, which quits a headless image. So a process is terminated only through the guard, GtLProcessTerminator class>>#terminate:, which claims it once, and an operation through GtLOperation>>#terminate, which uses the guard. Every method of the workbench packages that sends a terminate selector (isTerminateOutsideTheGuard:) is a known site, whatever its variables are named: operationTerminateSites terminate an operation, and directTerminateSites are the guard itself and the few that end their own process or stand for one. In a load of every package of packageNames each known site is looked for, so one whose class was renamed or removed is reported; in a load of only some groups, a known site of a class that is not loaded is not."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-7 a process is terminated only through the guard, GtLProcessTerminator class>>#terminate:, an operation through GtLOperation>>#terminate; the only other terminates in the workbench packages are the guard''s own and those of a process that ends itself'>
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
		assert: (((GtLCanonicalJson read: (aWorkSession directory / 'session.json') contents)
				at: 'lastOutcome') at: 'summary')
		equals: aWorkSession lastOutcome.
	^ anOperation
]

{ #category : 'examples' }
GtLWorkbenchOperationExamples >> failureContextIsKeptOnlyWhileTheSubmissionsKeepTheOperation [
	"A failed Start keeps the context of its failure for the debugger while its submissions keeps it; once the bounded history forgets it, the context and its stack are let go. Its summary stays."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-3.8 failureContext is kept only while the operation is in a bounded history'>
	| aWorkSession theSubmissions aStart |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	theSubmissions := aWorkSession submissions.
	aWorkSession system host processes imageBehavior: #exitsAtOnce.
	aStart := aWorkSession submitOperation: #startImage.
	self assert: aStart isFailed.
	self assert: aStart failureContext notNil.
	theSubmissions historyLimit: 1.
	GtLExampleStepsPlanner
		submit: #stopAgent
		in: aWorkSession
		steps: [ :aPlanner | aPlanner addStep: 'Nothing to do' do: [ :aStep |  ] ].
	self assert: (theSubmissions history includes: aStart) not.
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
	"aSite names a method, as 'GtLProcessTerminator class>>#terminate:' does."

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
	GtLCanonicalJson write: #(1) toFile: aDirectory / 'a.json'.
	GtLCanonicalJson write: #(2) toFile: aDirectory / 'a.json'.
	self assert: (GtLCanonicalJson readFile: aDirectory / 'a.json') equals: #(2).
	self assert: aDirectory children size equals: 1.
	^ theSenders
]

{ #category : 'examples' }
GtLWorkbenchOperationExamples >> operationHistoryIsBoundedAndAPlanShownBeforeALaterOperationStaysStale [
	"The submissions keep the last operations only; whether a plan is stale is counted over every admitted operation, not over those it still keeps."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-3 the submissions history is bounded, with its own count of admitted operations for the stale-plan check'>
	| aWorkSession theSubmissions anAction aPlan aConfirmed aBefore |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	theSubmissions := aWorkSession submissions.
	theSubmissions historyLimit: 3.
	aBefore := theSubmissions admittedCount.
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
	self assert: theSubmissions history size equals: 3.
	self assert: theSubmissions admittedCount - aBefore equals: 6.
	self
		assert: ((aConfirmed refusalReason ifNil: [ '' ]) beginsWith: 'the plan is stale')
		description: [ aConfirmed summary ].
	^ theSubmissions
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
		at: 'GtLOperationCancelExamples>>#anAbandonedOperationStopsWhatItStillOwnsAtItsEnd'
			put: 'the operation of the example';
		at: 'GtLOperationCancelExamples>>#anOperationIsTerminatedOnceAlsoDuringItsUnwind'
			put: 'the operation of the example, three times';
		at: 'GtLOperationCancelExamples>>#anOperationTerminatedRightAfterALineEndsWithTheNextNumber'
			put: 'the operation of the example';
		at: 'GtLOperationCancelExamples>>#aTerminatedOperationWhoseWaitForItsChildrenFailsStillSettlesItsEnd'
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
	aWorkbench system portProbe: aProbe.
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
		ensure: [ theProcesses do: [ :each | GtLProcessTerminator terminate: each ] ].
	self assert: theFirst isInteger.
	self assert: theSecond isInteger.
	self assert: theFirst ~= theSecond.
	self assert: (anAllocator reservations at: theFirst) equals: 'first'.
	self assert: (anAllocator reservations at: theSecond) equals: 'second'.
	^ anAllocator
]

{ #category : 'examples - locked shared state' }
GtLWorkbenchOperationExamples >> runningLimitCountsStartsInFlight [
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
	aWorkbench settings at: #maxRunningImages put: 1.
	aScheduler := GtLSteppedScheduler new.
	aWorkbench system scheduler: aScheduler.
	aStart := aFirst startImage.
	self assert: aStart isRefused not.
	aRefused := aSecond startImage.
	self assert: aRefused isRefused.
	self assert: (aRefused summary includesSubstring: 'the limit is 1').
	aScheduler runNext.
	self assert: aStart isDone description: [ aStart summary ].
	self assert: aWorkbench imageRunningLimit admitted isEmpty.
	self assert: aSecond startImage isRefused.
	^ aRefused
]

{ #category : 'examples - fresh preconditions' }
GtLWorkbenchOperationExamples >> startOnStaleFactsMakesNoSecondImage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-6 agent-workbench/rule-8 a start checks fresh state: a live VM that claims the installation (status file, workbench.lock) refuses the spawn; there are never two VMs'>
	| aWorkSession aProcessService aStart |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aProcessService := aWorkSession system host processes.
	aProcessService spawnDetached: aWorkSession imageController imageCommand.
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
	"The operation's planner plans its steps before the admission (GtLWorkSessionOperation>>#prepareToSubmit), in the submitter's process: a planner that raises ends the operation failed, with the planner's error, and the submitter gets the failed operation, never the error."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-5 the steps are built by the operation before its admission: a planner that raises fails the operation, or a rule refuses it first, never the caller (a UI or MCP request), and nothing of it is journaled'>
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
	self
		assert: (isFlagged
				value: 'a | anOperation | anOperation := aProcess. anOperation terminate').
	self assert: (isFlagged value: 'a #terminate value: aProcess').
	self assert: (isFlagged value: 'a theProcesses do: #terminate').
	self assert: (isFlagged value: 'a Processor terminateActive').
	self assert: (isFlagged value: 'a aProcess terminateRealActive').
	self
		assert: (isFlagged value: 'a GtLProcessTerminator terminate: aProcess') not.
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
	aProcessService := aWorkSession system host processes.
	aProcessService imageBehavior: #neverReady.
	aStart := aWorkSession startImage.
	self assert: aStart isFailed.
	self assert: aStart failedStep label equals: 'Wait until the image is ready'.
	self assert: (aProcessService processesOfKind: #image) isEmpty.
	self assert: aWorkSession imageController imageProcess isNil.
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
	| aWorkbench aProcessService theWorkSessions aPoller aFirstStart aSecondStart anEnded aSecondState |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	GtLFakeWorkbenchProcesses
		createInstallationIn: (aWorkbench layout root fileSystem / 'images' / 'shared') ensureCreateDirectory.
	aProcessService := aWorkbench system host processes.
	theWorkSessions := #('First on shared' 'Second on shared')
			collect: [ :aTitle | 
				| aRequest anOperation |
				aRequest := (GtLWorkbenchExamples new requestIn: aWorkbench)
						title: aTitle;
						yourself.
				aRequest
					imageSource: (GtLExistingInstallationImageSource path: '/images/shared').
				anOperation := aWorkbench create: aRequest.
				self assert: anOperation isDone description: [ anOperation summary ].
				self assert: anOperation workSession shutdown isDone.
				anOperation workSession ].
	self assert: (aProcessService processesOfKind: #image) isEmpty.
	aProcessService imageBehavior: #startupPending.
	aPoller := GtLPausingConditionPoller clock: aWorkbench system clock.
	aWorkbench system poller: aPoller.
	anEnded := Semaphore new.
	[ [ aFirstStart := theWorkSessions first startImage ]
		on: Error
		do: [ :anError | anError return: nil ].
	anEnded signal ] fork.
	self assert: (aPoller entered waitTimeoutMilliseconds: 2000) not.
	self assert: (aProcessService processesOfKind: #image) size equals: 1.
	aSecondStart := theWorkSessions second startImage.
	aSecondState := theWorkSessions second status state.
	aPoller release.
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
