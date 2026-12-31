"
I test the rules of the operation core on a realistic plan: the example launcher's Install image, which installs a release with the actions this package ships.

The plan checks the room ({{gtClass:GtLCheckDiskSpaceAction}}), downloads the release ({{gtClass:GtLDownloadAction}}), checks that no image of the installation runs, unpacks it ({{gtClass:GtLUnpackAction}}) and records the installation, on a fake host with memory files. The examples cover:
- a plan is data: planning changes nothing, and checks and undo are decided on a read-only host ({{gtMethod:GtLInstallReleaseExamples>>#installPlanIsDataAndPlanningChangesNothing}})
- each step runs after its check, with its undo journaled first ({{gtMethod:GtLInstallReleaseExamples>>#installRunsEachStepAfterItsCheckWithItsUndoJournaledFirst}})
- staleness: a plan is stale once another operation ran since it was made or a fact it read changed, and the refusal names that fact ({{gtMethod:GtLInstallReleaseExamples>>#aPlanIsStaleWhenAFactItReadChanged}})
- a plan runs once: its admission is atomic, and after a restart it is not run again ({{gtMethod:GtLInstallReleaseExamples>>#admissionIsAtomicSoTheSamePlanRunsOnce}})
- cancels, terminates and the lease: a cancel is idempotent, a terminated operation keeps its undo, and an image that lost the lease leaves the undo to the new holder ({{gtMethod:GtLInstallReleaseExamples>>#anImageThatLostTheLeaseLeavesTheUndoToTheNewHolder}})
- the rest of the core works on this plan too: child operations, waits, failing subscribers, two readers of one journal, and a missing fact
- the same plan runs on macOS and Linux, and Windows refuses it in the plan, before anything runs ({{gtMethod:GtLInstallReleaseExamples>>#theSamePlanRunsOnMacOSAndLinuxAndWindowsRefusesItInThePlan}})

{{gtExample:GtLInstallReleaseExamples>>#installRunsEachStepAfterItsCheckWithItsUndoJournaledFirst|codeExpanded=false|previewExpanded=true|previewShow=#gtStepsFor:|previewHeight=250}}

{{gtExample:GtLInstallReleaseExamples>>#theSamePlanRunsOnMacOSAndLinuxAndWindowsRefusesItInThePlan|codeExpanded=false|previewExpanded=true|previewHeight=200}}
"
Class {
	#name : 'GtLInstallReleaseExamples',
	#superclass : 'GtLInstallReleaseExampleFixtures',
	#category : 'Gt4Llm-Operations-Images-Examples-Installations',
	#package : 'Gt4Llm-Operations-Images-Examples',
	#tag : 'Installations'
}

{ #category : 'examples - admission' }
GtLInstallReleaseExamples >> aFactThatChangesWhileThePlanIsJudgedMakesItStale [
	"A plan is judged outside the runner's mutex; a cached fact that changes meanwhile (the monitor's probe notes it) raises the target's facts generation, and the admission under the mutex refuses the plan as stale."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-6 a fact that changes while the plan is judged makes it stale'>
	| anEnvironment aSource aTarget aPlan isJudging anOperation |
	anEnvironment := self environment.
	aSource := self factSourceIn: anEnvironment.
	aTarget := self
			installation: 'gt-1'
			in: anEnvironment
			facts: aSource.
	aPlan := self installPlanOn: aTarget.
	isJudging := true.
	aSource
		at: 'neededBytes'
		put: [ isJudging
				ifTrue: [ isJudging := false.
					aTarget recordChangeOfFact: nil ].
			1024 * 1024 * 1024 ].
	anOperation := anEnvironment runner submit: aPlan.
	self assert: anOperation isRefused.
	self
		assert: anOperation reason
		equals: 'the plan is stale: the facts of installation:gt-1 changed while it was judged; show the plan again'.
	self assert: (anEnvironment runner submit: aPlan) isDone.
	^ anOperation
]

{ #category : 'examples - subscribers' }
GtLInstallReleaseExamples >> aFailingSubscriberDoesNotAbortTheRun [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-24 a failing subscriber does not abort the run'>
	| anEnvironment aTarget aPlan anOperation |
	anEnvironment := self environment.
	anEnvironment subscribe: GtLRecordingSubscriber new beFailing.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	aPlan := self installPlanOn: aTarget.
	anOperation := GtLOperation
			plan: aPlan
			target: aTarget
			environment: anEnvironment.
	anOperation announcer
		when: GtLOperationChanged
		do: [ :anAnnouncement | self error: 'a view that fails' ]
		for: self.
	anEnvironment runner admit: anOperation.
	anOperation run.
	self assert: anOperation isDone.
	self
		assert: (anOperation problems
				allSatisfy: [ :each | each beginsWith: 'a subscriber failed' ]).
	self assert: anOperation problems notEmpty.
	self assert: anEnvironment subscriberProblems notEmpty.
	self assert: (aTarget journal operationAt: anOperation id) state equals: #done.
	^ anOperation
]

{ #category : 'examples - admission' }
GtLInstallReleaseExamples >> aMissingFactIsAnError [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-11 a missing fact is an error'>
	| anEnvironment aSource aTarget aSignal |
	anEnvironment := self environment.
	aSource := GtLBlockFactSource new.
	aSource at: 'neededBytes' put: 1024.
	aTarget := self
			installation: 'gt-1'
			in: anEnvironment
			facts: aSource.
	aSignal := [ self installPlanOn: aTarget.
		nil ] on: GtLMissingFact do: [ :anError | anError return: anError ].
	self assert: aSignal messageText equals: 'no fact named ''release v1.1.84'''.
	^ aSignal
]

{ #category : 'examples - children' }
GtLInstallReleaseExamples >> aParentRunsEachChildOnItsOwnTargetAndTheirJournalsLink [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-7 a parent runs each child on its own target and their journals link'>
	| anEnvironment aWorkbench aParent theChildren |
	anEnvironment := self environment.
	aWorkbench := self workbenchTargetIn: anEnvironment.
	#('gt-1' 'gt-2') do: [ :each | self installation: each in: anEnvironment ].
	aParent := anEnvironment runner
			submit: (self
					planOn: aWorkbench
					with: (#('gt-1' 'gt-2')
							collect: [ :each | 
								GtLExampleRunChildAction
									kind: 'installImage'
									target: 'installation:' , each
									request: (self installRequest: each) ])).
	self assert: aParent isDone.
	theChildren := aParent childOperations.
	self
		assert: (theChildren collect: [ :each | each target id ]) asArray
		equals: #('installation:gt-1' 'installation:gt-2').
	self
		assert: (theChildren
				allSatisfy: [ :each | each isDone and: [ each parentId = aParent id ] ]).
	self
		assert: (aParent stepRuns
				allSatisfy: [ :each | each outputs keys asSet = GtLExampleRunChildAction outputs asSet ]).
	self
		assert: (aParent stepRuns collect: [ :each | each outputs at: 'childOperation' ])
				asArray
		equals: (theChildren collect: [ :each | each id ]) asArray.
	self
		assert: (((anEnvironment targetAt: 'installation:gt-2') journal operations
				select: [ :each | each causeId = aParent id ]) collect: [ :each | each id ])
				asArray
		equals: {theChildren last id}.
	self assert: (aWorkbench journal operationAt: aParent id) isDone.
	^ aParent
]

{ #category : 'examples - staleness' }
GtLInstallReleaseExamples >> aPlanIsStaleWhenAFactItReadChanged [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-6 a plan is stale when a fact it read changed'>
	| anEnvironment aSource aTarget aPlan anOperation |
	anEnvironment := self environment.
	aSource := self factSourceIn: anEnvironment.
	aTarget := self
			installation: 'gt-1'
			in: anEnvironment
			facts: aSource.
	aPlan := self installPlanOn: aTarget.
	aSource
		at: 'release v1.1.84'
		put: (Dictionary new
				at: 'url' put: self releaseUrl;
				at: 'sha256' put: 'another';
				yourself).
	anOperation := anEnvironment runner submit: aPlan.
	self
		assert: (anOperation reason beginsWith: 'the plan is stale: release v1.1.84: was ').
	self assert: (anOperation reason includesSubstring: 'is {"sha256":"another",').
	^ anOperation
]

{ #category : 'examples - staleness' }
GtLInstallReleaseExamples >> aPlanIsStaleWhenAnotherOperationRanSinceItWasMade [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-6 a plan is stale when another operation ran since it was made'>
	| anEnvironment aTarget aFirst aSecond anOperation |
	anEnvironment := self environment.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	aFirst := self installPlanOn: aTarget.
	aSecond := self installPlanOn: aTarget.
	self assert: (anEnvironment runner submit: aFirst) isDone.
	anOperation := anEnvironment runner submit: aSecond.
	self assert: anOperation isRefused.
	self
		assert: anOperation reason
		equals: 'the plan is stale: Install v1.1.84 as gt-1 ran after it was shown; show the plan again'.
	^ anOperation
]

{ #category : 'examples - admission' }
GtLInstallReleaseExamples >> aPlanReadBackFromItsRecordIsSubmittedThroughItsKind [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.8 a plan read back from its record is submitted through its kind'>
	| anEnvironment aTarget aPlan anOperation |
	anEnvironment := self environment.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	aPlan := GtLPlan
			fromRecord: (GtLCanonicalJson
					read: (GtLCanonicalJson lineOf: (self installPlanOn: aTarget) asRecord)).
	self assert: aPlan planner isNil.
	anOperation := anEnvironment runner submit: aPlan.
	self assert: anOperation isDone.
	^ anOperation
]

{ #category : 'examples - facts' }
GtLInstallReleaseExamples >> aStaleRefusalNamesTheFactThatChanged [
	"A fact that changes while the plan is judged makes it stale, and the refusal names that fact."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-6 a stale refusal names the fact that changed'>
	| anEnvironment aSource aTarget aPlan isJudging anOperation |
	anEnvironment := self environment.
	aSource := self factSourceIn: anEnvironment.
	aTarget := self
			installation: 'gt-1'
			in: anEnvironment
			facts: aSource.
	aPlan := self installPlanOn: aTarget.
	isJudging := true.
	aSource
		at: 'neededBytes'
		put: [ isJudging
				ifTrue: [ isJudging := false.
					aTarget recordChangeOfFact: 'neededBytes' ].
			1024 * 1024 * 1024 ].
	anOperation := anEnvironment runner submit: aPlan.
	self
		assert: anOperation reason
		equals: 'the plan is stale: neededBytes of installation:gt-1 changed while it was judged; show the plan again'.
	^ anOperation
]

{ #category : 'examples - repair' }
GtLInstallReleaseExamples >> aTerminatedOperationEndsAbandonedReleasesAndKeepsItsUndo [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-7 a terminated operation ends abandoned releases and keeps its undo'>
	| anEnvironment aTarget aGate anOperation |
	anEnvironment := self environment
			scheduler: GtLForkingScheduler new;
			yourself.
	aGate := Semaphore new.
	anEnvironment host unpackGate: aGate.
	self cacheTheReleaseOn: anEnvironment host.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	anOperation := anEnvironment runner submit: (self installPlanOn: aTarget).
	self
		waitUntil: [ (anOperation environment host
				fileAt: (GtLLocation root: 'images' path: 'gt-1/GlamorousToolkit.changes'))
				exists ].
	anOperation terminate.
	self waitForTheEndOf: anOperation.
	self assert: anOperation state equals: #abandoned.
	self
		assert: anOperation states
		equals: #(#done #skipped #done #interrupted #notRun).
	self waitUntil: [ anEnvironment runner holders isEmpty ].
	self
		assert: (anOperation pendingUndo actions collect: [ :each | each value label ]) asArray
		equals: #('Delete <images>/gt-1').
	self
		assert: (aTarget journal operationAt: anOperation id) state
		equals: #abandoned.
	^ anOperation
]

{ #category : 'examples - running' }
GtLInstallReleaseExamples >> aWaitAnswersTheOutcomeTimesOutOrRefusesAtOnce [
	"waitWithin: answers the outcome once the operation ended, also of an operation read back from the journal that ended, signals GtLWaitTimedOut (with the operation as lastSeen) when it did not end in time, and GtLWaitFailed at once for an operation read back from the journal that has not ended, which never ends in this image, and in a process the client refuses (a UI process)."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-24 a wait answers the outcome, times out with GtLWaitTimedOut or refuses at once with GtLWaitFailed'>
	| anEnvironment aTarget aGate aHeld aTimedOut aReadBack aRefusal aDone |
	anEnvironment := self environment
			scheduler: GtLForkingScheduler new;
			yourself.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	aDone := anEnvironment runner submit: (self plan: Dictionary new on: aTarget).
	self assert: (aDone waitWithin: 3 seconds) isDone.
	aReadBack := (GtLOperation readBack: aDone events id: aDone id)
			journal: aDone journal;
			yourself.
	self assert: aReadBack isEnded.
	self assert: (aReadBack waitWithin: 1 second) isDone.
	self
		assert: (GtLOperationEnvironment
				role: 'launcher'
				vmSession: 'vm9'
				host: (GtLFakeHost on: GtLHost macOS)) poller pollInterval
		equals: 200 milliSeconds.
	aGate := self gate.
	aHeld := anEnvironment runner
			submit: (self planOn: aTarget with: {GtLExampleGateAction gate: aGate}).
	aTimedOut := [ aHeld waitWithin: 50 milliSeconds.
		nil ] on: GtLWaitTimedOut do: [ :anError | anError return: anError ].
	self assert: aTimedOut lastSeen equals: aHeld.
	GtLExampleGateAction open: aGate.
	self assert: (aHeld waitWithin: 3 seconds) isDone.
	aReadBack := self interruptedInstallReadBackAfterARestart key.
	aRefusal := [ aReadBack waitWithin: 3 seconds.
		nil ] on: GtLWaitFailed do: [ :anError | anError return: anError ].
	self assert: aRefusal class equals: GtLWaitFailed.
	self
		assert: aRefusal messageText
		equals: aReadBack label
				, ' was read back from the journal and does not run in this image: it cannot be waited for here'.
	aGate := self gate.
	aHeld := anEnvironment runner
			submit: (self planOn: aTarget with: {GtLExampleGateAction gate: aGate}).
	anEnvironment waitRefusal: [ 'this process draws the UI: it must not wait' ].
	aRefusal := [ aHeld waitWithin: 3 seconds.
		nil ] on: GtLWaitFailed do: [ :anError | anError return: anError ].
	GtLExampleGateAction open: aGate.
	self
		assert: aRefusal messageText
		equals: 'this process draws the UI: it must not wait'.
	anEnvironment waitRefusal: nil.
	self assert: (aHeld waitWithin: 3 seconds) isDone.
	^ aRefusal
]

{ #category : 'examples - admission' }
GtLInstallReleaseExamples >> admissionIsAtomicSoTheSamePlanRunsOnce [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.1 admission is atomic so the same plan runs once'>
	| anEnvironment aSource aTarget aPlan theOperations theProcesses |
	anEnvironment := self environment.
	aSource := self factSourceIn: anEnvironment.
	aSource
		at: 'neededBytes'
		put: [ (Delay forMilliseconds: 30) wait.
			1024 ].
	aTarget := self
			installation: 'gt-1'
			in: anEnvironment
			facts: aSource.
	aPlan := self installPlanOn: aTarget.
	theOperations := OrderedCollection new.
	theProcesses := (1 to: 2)
			collect: [ :each | 
				[ theOperations add: (anEnvironment runner submit: aPlan) ]
					forkAt: Processor activePriority - 1 ].
	self waitUntil: [ theOperations size = 2 ].
	self assert: (theOperations count: [ :each | each isDone ]) equals: 1.
	self
		assert: (#('already submitted: running' 'already submitted: Install v1.1.84 as gt-1 done')
				includes: (theOperations detect: [ :each | each isRefused ]) reason).
	self
		assert: (aTarget journal events select: [ :each | each name = #started ]) size
		equals: 1.
	^ theOperations detect: [ :each | each isDone ]
]

{ #category : 'examples - repair' }
GtLInstallReleaseExamples >> afterARestartTheSamePlanIsNotRunAgain [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.1 after a restart the same plan is not run again'>
	| anInterrupted aTarget aRestored |
	anInterrupted := self interruptedInstallReadBackAfterARestart.
	aTarget := anInterrupted value.
	aRestored := aTarget environment runner
			submit: (GtLPlan fromRecord: anInterrupted key plan asRecord).
	self assert: aRestored isRefused.
	self
		assert: aRestored reason
		equals: 'already submitted: Install v1.1.84 as gt-1 interrupted at Unpack v1.1.84.zip into <images>/gt-1'.
	self
		assert: (aTarget environment runner operationAt: aRestored plan id) isReadBack.
	self
		assert: (aTarget journal events select: [ :each | each name = #started ]) size
		equals: 1.
	^ aRestored
]

{ #category : 'examples - end' }
GtLInstallReleaseExamples >> anEndWhoseOutcomeFailsIsSettledAllTheSame [
	"The end of an operation is settled even when its outcome cannot be computed: the promise is fulfilled with an outcome that says why, which is one of the operation's problems, so a wait for its end ends and its whenEnded: blocks run."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.7 the end of every operation is settled once, so every wait for it ends'>
	| anEnvironment aPlan anOperation aSeen |
	anEnvironment := self environment.
	aPlan := self
			plan: Dictionary new
			on: (self installation: 'gt-1' in: anEnvironment).
	anOperation := GtLExampleFailingOutcomeOperation
			plan: aPlan
			target: nil
			environment: anEnvironment.
	anOperation whenEnded: [ :anEnded | aSeen := anEnded ].
	anOperation settleEnd.
	self assert: anOperation isEndSettled.
	self assert: aSeen == anOperation.
	self
		assert: (anOperation problems
				anySatisfy: [ :each | each beginsWith: 'its outcome could not be computed: ' ]).
	self
		assert: ((anOperation waitWithin: 1 second) reason
				beginsWith: 'its outcome could not be computed: ').
	^ anOperation
]

{ #category : 'examples' }
GtLInstallReleaseExamples >> anImageThatLostTheLeaseLeavesTheUndoToTheNewHolder [
	"Vm1 loses the lease while it unpacks. It stops without undo: the folder stays, vm1 writes no line more and ends abandoned here; vm2 reads the operation interrupted with its whole undo pending, as the disk is, and its Undo removes the folder."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-3 an image that lost the lease leaves the undo to the new holder'>
	| aFirst aGate aTarget anOperation aFolder theLines aSecond aRestarted aReadBack anUndo |
	aFirst := self forkingEnvironment.
	aGate := Semaphore new.
	aFirst host unpackGate: aGate.
	self cacheTheReleaseOn: aFirst host.
	aTarget := self installation: 'gt-1' in: aFirst.
	anOperation := aFirst runner submit: (self installPlanOn: aTarget).
	aFolder := GtLLocation root: 'images' path: 'gt-1'.
	self
		waitUntil: [ (aFirst host
				fileAt: (GtLLocation root: 'images' path: 'gt-1/GlamorousToolkit.changes'))
				exists ].
	theLines := aTarget journal rawLines size.
	aSecond := self secondImageOn: aFirst.
	aSecond noteLeaseHolder: 'vm2'.
	aRestarted := self installation: 'gt-1' in: aSecond.
	aFirst noteLeaseHolder: 'vm2'.
	aFirst host unpackGate: nil.
	aGate signal.
	self waitForTheEndOf: anOperation.
	self assert: anOperation state equals: #abandoned.
	self assert: anOperation reason equals: 'this image lost the lease to vm2'.
	self assert: (aFirst host exists: aFolder).
	self assert: aTarget journal rawLines size equals: theLines.
	aReadBack := aRestarted journal operationAt: anOperation id.
	self assert: aReadBack state equals: #interrupted.
	self
		assert: (self labelsOf: aReadBack pendingUndo actions)
		equals: #('Delete <images>/gt-1').
	anUndo := aSecond runner submit: (aReadBack planUndoOn: aRestarted).
	self assert: anUndo isDone description: [ anUndo summary ].
	self deny: (aFirst host exists: aFolder).
	^ anUndo
]

{ #category : 'examples - restart' }
GtLInstallReleaseExamples >> anOperationRunsElsewhereOnlyWhileItsImageHoldsTheLease [
	"Liveness is the lease as the monitor last read it (a cached fact), never a process query: unknown refuses, held elsewhere refuses, and a takeover ends it: the operation reads back interrupted in the new holder, and the image that lost the lease stops it without undo and ends it abandoned here."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-10 an operation runs elsewhere only while its image holds the lease'>
	| aFirst aTarget aGate anOperation aSecond aRestarted aReadBack aRefused aBusy |
	aFirst := self environment
			scheduler: GtLForkingScheduler new;
			yourself.
	aGate := Semaphore new.
	aFirst host unpackGate: aGate.
	aTarget := self installation: 'gt-1' in: aFirst.
	anOperation := aFirst runner submit: (self installPlanOn: aTarget).
	self
		waitUntil: [ (aFirst host
				fileAt: (GtLLocation root: 'images' path: 'gt-1/GlamorousToolkit.changes'))
				exists ].
	aSecond := self exampleEnvironmentOn: aFirst host vmSession: 'vm2'.
	aSecond register: GtLExampleLauncherPlanner new.
	aRestarted := self installation: 'gt-1' in: aSecond.
	aReadBack := aRestarted journal operationAt: anOperation id.
	self assert: aReadBack state equals: #livenessUnknown.
	self
		assert: (aSecond runner submit: (self installPlanOn: aRestarted)) reason
		equals: 'cannot tell whether ' , aReadBack label , ' still runs in another image ('
				, anOperation id , '): the lease holder is not known yet'.
	aSecond noteLeaseHolder: aFirst ids vmSession.
	self assert: aReadBack state equals: #runningElsewhere.
	aRefused := aSecond runner submit: (aReadBack planUndoOn: aRestarted).
	self
		assert: aRefused reason
		equals: aReadBack label , ' still runs in another image (' , anOperation id , ')'.
	aBusy := aSecond runner submit: (self installPlanOn: aRestarted).
	self
		assert: aBusy reason
		equals: 'only the lease holder runs operations, and ' , aFirst ids vmSession
				, ' holds the lease'.
	aSecond noteLease: (GtLLeaseReading holder: aFirst ids vmSession stale: true).
	self assert: aReadBack state equals: #interrupted.
	aSecond noteLeaseHolder: 'vm2'.
	self assert: aReadBack state equals: #interrupted.
	self deny: anOperation isEnded.
	aFirst noteLeaseHolder: 'vm2'.
	aFirst host unpackGate: nil.
	aGate signal.
	self waitForTheEndOf: anOperation.
	self assert: anOperation state equals: #abandoned.
	self assert: anOperation reason equals: 'this image lost the lease to vm2'.
	aRestarted journal
		liveness: [ :anId :anImageRecord | self error: 'the monitor is gone' ].
	self
		assert: (aRestarted journal stateOfUnended: anOperation id image: aReadBack imageRecord)
		equals: #livenessUnknown.
	^ anOperation
]

{ #category : 'examples - cancel' }
GtLInstallReleaseExamples >> cancelIsIdempotentAndASubscriberThatCancelsNeverReenters [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.4 cancel is idempotent and a subscriber that cancels never reenters'>
	| anEnvironment aTarget aPlan anOperation aCount |
	anEnvironment := self environment.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	aPlan := self installPlanOn: aTarget.
	anOperation := GtLOperation
			plan: aPlan
			target: aTarget
			environment: anEnvironment.
	aCount := 0.
	anOperation announcer
		when: GtLOperationChanged
		do: [ :anAnnouncement | 
			aCount := aCount + 1.
			aCount < 50 ifTrue: [ anOperation cancel ] ]
		for: self.
	anEnvironment runner admit: anOperation.
	anOperation run.
	self assert: anOperation state equals: #cancelled.
	self
		assert: (anOperation events select: [ :each | each name = #cancelRequested ]) size
		equals: 1.
	self assert: aCount < 50.
	^ anOperation
]

{ #category : 'examples - running' }
GtLInstallReleaseExamples >> checksAndUndoAreDecidedOnAReadOnlyHost [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-6 checks and undo are decided on a read only host'>
	| anEnvironment aTarget anOperation theChanges |
	anEnvironment := self environment.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	anOperation := anEnvironment runner submit: (self installPlanOn: aTarget).
	theChanges := anEnvironment host changes collect: [ :each | each at: 'intent' ].
	self
		assert: theChanges asArray
		equals: #('ensureFolder' 'deleteTree' 'spawnDetached' 'downloadFile' 'replaceFile' 'deleteTree' 'deleteTree' 'deleteTree' 'rename' 'ensureFolder' 'replaceFile' 'deleteTree' 'spawnDetached' 'unpackArchive' 'deleteTree' 'replaceFile' 'replaceFile').
	self
		should: [ anEnvironment host asReadOnly
				deleteTree: (GtLLocation root: 'images' path: 'gt-1') ]
		raise: GtLReadOnlyHostRefusal.
	^ anOperation
]

{ #category : 'examples - admission' }
GtLInstallReleaseExamples >> factsAreLazyAndMemoised [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-11 facts are lazy and memoised'>
	| anEnvironment aSource aTarget aPlan |
	anEnvironment := self environment.
	aSource := self factSourceIn: anEnvironment.
	aSource at: 'git status of a repository' put: [ self error: 'never gathered' ].
	aTarget := self
			installation: 'gt-1'
			in: anEnvironment
			facts: aSource.
	aPlan := self installPlanOn: aTarget.
	self assert: (aSource readCounts at: 'release v1.1.84') equals: 1.
	self deny: (aSource readCounts includesKey: 'git status of a repository').
	self
		assert: aPlan basis keys asSortedCollection asArray
		equals: #('neededBytes' 'release v1.1.84').
	^ aPlan
]

{ #category : 'examples - plans' }
GtLInstallReleaseExamples >> installPlanIsDataAndPlanningChangesNothing [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-21 install plan is data and planning changes nothing'>
	| anEnvironment aTarget aPlan aCopy |
	anEnvironment := self environment.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	aPlan := self installPlanOn: aTarget.
	self
		assert: (aPlan steps collect: [ :each | each action class jsonType ]) asArray
		equals: #('host.checkDiskSpace' 'installation.download' 'image.checkNoLiveImage' 'installation.unpack' 'launcher.recordInstallation').
	self assert: anEnvironment host calls isEmpty.
	self assert: aPlan id equals: 'launcher-vm1-t1-1'.
	aCopy := GtLPlan
			fromRecord: (GtLCanonicalJson read: (GtLCanonicalJson lineOf: aPlan asRecord)).
	self assert: aCopy digest equals: aPlan digest.
	self
		assert: (aCopy steps collect: [ :each | each action ]) asArray
		equals: (aPlan steps collect: [ :each | each action ]) asArray.
	^ aPlan
]

{ #category : 'examples - running' }
GtLInstallReleaseExamples >> installRunsEachStepAfterItsCheckWithItsUndoJournaledFirst [
	<gtExample>
	<return: #GtLOperation>
	<gtLRequirement: 'agent-workbench/rule-6 install runs each step after its check with its undo journaled first'>
	| anEnvironment aTarget anOperation theNames aReadBack |
	anEnvironment := self environment.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	anOperation := anEnvironment runner submit: (self installPlanOn: aTarget).
	self assert: anOperation isDone.
	theNames := (anOperation events collect: [ :each | each name ]) asArray.
	self
		assert: theNames
		equals: #(#started #stepChecked #stepStarted #stepEnded #stepChecked #stepStarted #undoRecorded #undoEnded #stepEnded #stepChecked #stepStarted #stepEnded #stepChecked #undoRecorded #stepStarted #undoRecorded #undoEnded #stepEnded #stepChecked #stepStarted #stepEnded #ended).
	aReadBack := aTarget journal operationAt: anOperation id.
	self assert: aReadBack states equals: anOperation states.
	self
		assert: (aReadBack events collect: [ :each | each name ]) asArray
		equals: theNames.
	self
		assert: (((((aReadBack events select: [ :each | each name = #stepEnded ]) second data
				at: 'trace') at: 'entries')
				collect: [ :each | each at: 'text' ifAbsent: [ nil ] ])
				includes: 'verified ' , self archiveSha).
	self assert: aTarget lastOutcome equals: 'Install v1.1.84 as gt-1 done'.
	^ aReadBack
]

{ #category : 'examples - running' }
GtLInstallReleaseExamples >> theEndOfAnOperationIsOnePromiseSettledOnce [
	"An operation's end is one GT promise, settled once with its outcome. The whenEnded: blocks given before the end run when it is settled, in the order they were given, in the process that settles it (here the operation's own); one given after runs at once in the caller's process. A block that fails is a problem of the operation and changes neither its outcome nor the blocks after it, and a second settle changes nothing."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.7 a block given to whenEnded: runs once, however and whenever the operation ends, and one that fails is a problem of the operation'>
	| anEnvironment aTarget aGate anOperation theTold theProcesses |
	anEnvironment := self environment
			scheduler: GtLForkingScheduler new;
			yourself.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	aGate := self gate.
	anOperation := anEnvironment runner
			submit: (self planOn: aTarget with: {GtLExampleGateAction gate: aGate}).
	theTold := OrderedCollection new.
	theProcesses := OrderedCollection new.
	anOperation
		whenEnded: [ :each | 
			theTold add: #first.
			theProcesses add: Processor activeProcess ];
		whenEnded: [ :each | 1 / 0 ];
		whenEnded: [ :each | theTold add: #third ].
	self assert: anOperation endPromise isPending.
	self assert: theTold isEmpty.
	GtLExampleGateAction open: aGate.
	self assert: (anOperation waitWithin: 3 seconds) isDone.
	self assert: anOperation endPromise isFulfilled.
	self assert: theTold asArray equals: #(#first #third).
	self assert: theProcesses first ~~ Processor activeProcess.
	self
		assert: anOperation problems asArray
		equals: #('a whenEnded: block failed: ZeroDivide').
	anOperation
		whenEnded: [ :each | 
			theTold add: #late.
			theProcesses add: Processor activeProcess ].
	self assert: theTold asArray equals: #(#first #third #late).
	self assert: theProcesses last == Processor activeProcess.
	anOperation settleEnd.
	self assert: theTold size equals: 3.
	self assert: anOperation isDone.
	^ anOperation
]

{ #category : 'examples - platform' }
GtLInstallReleaseExamples >> theSamePlanRunsOnMacOSAndLinuxAndWindowsRefusesItInThePlan [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-16 the same plan runs on macOS and linux and windows refuses it in the plan'>
	| theCommands aWindows aPlan |
	theCommands := {GtLHost macOS.
			GtLHost linux}
			collect: [ :aSystemHost | 
				| anEnvironment aTarget |
				anEnvironment := self environmentOn: aSystemHost vmSession: 'vm1'.
				aTarget := self installation: 'gt-1' in: anEnvironment.
				self
					assert: (anEnvironment runner submit: (self installPlanOn: aTarget)) isDone.
				(anEnvironment host changes
					detect: [ :each | (each at: 'intent') = 'unpackArchive' ]) at: 'native' ].
	self
		assert: theCommands asArray
		equals: #('''/usr/bin/ditto'' ''-x'' ''-k'' ''/downloads/v1.1.84.zip'' ''/images/gt-1''' '''/usr/bin/bsdtar'' ''-xf'' ''/downloads/v1.1.84.zip'' ''-C'' ''/images/gt-1''').
	aWindows := self environmentOn: GtLHost windows vmSession: 'vm1'.
	aPlan := self installPlanOn: (self installation: 'gt-1' in: aWindows).
	self
		assert: aPlan refusal
		equals: 'Running a command is not built for Windows yet: it needs a shell and its commands'.
	self assert: (aWindows runner submit: aPlan) isRefused.
	^ aPlan
]

{ #category : 'examples - reading' }
GtLInstallReleaseExamples >> twoReadersOfOneJournalEachSeeTheirOwnProblems [
	"A read answers its own reading (GtLJournalReading): a reader keeps the problems of its read while another reader reads the journal again, after the torn line was cut."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.3 two readers of one journal each see only the problems of their own read'>
	| aTarget aJournal theContents aFirst aSecond |
	aTarget := self installation.
	self
		assert: (aTarget environment runner submit: (self installPlanOn: aTarget)) isDone.
	aJournal := aTarget journal.
	theContents := aJournal file contents.
	aJournal file
		ensureDelete;
		writeStreamDo: [ :aStream | 
			aStream
				nextPutAll: theContents;
				nextPutAll: '{"torn';
				lf ].
	aFirst := aJournal read.
	aJournal file
		ensureDelete;
		writeStreamDo: [ :aStream | aStream nextPutAll: theContents ].
	aSecond := aJournal read.
	self assert: aFirst problems size equals: 1.
	self assert: aSecond problems isEmpty.
	self assert: aFirst operations size equals: aSecond operations size.
	self assert: aFirst lines size equals: aSecond lines size.
	^ aFirst
]

{ #category : 'examples - ending' }
GtLInstallReleaseExamples >> whenEndedRunsAfterTheTargetLookedAtTheWorldAgain [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-24 when ended runs after the target looked at the world again'>
	| anEnvironment aTarget theOrder anOperation |
	anEnvironment := self environment.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	theOrder := OrderedCollection new.
	aTarget
		endHook: [ :anEnded :thenTell | 
			theOrder add: 'probed after ' , anEnded state.
			thenTell value ].
	anOperation := GtLOperation
			plan: (self installPlanOn: aTarget)
			target: aTarget
			environment: anEnvironment.
	anOperation whenEnded: [ :anEnded | theOrder add: 'told ' , anEnded state ].
	anEnvironment runner admit: anOperation.
	anOperation run.
	self assert: theOrder asArray equals: #('probed after done' 'told done').
	anOperation whenEnded: [ :anEnded | theOrder add: 'told at once' ].
	self assert: theOrder last equals: 'told at once'.
	^ anOperation
]
