"
I test the runner ({{gtClass:GtLOperationRunner}}) and the run of a plan's steps.

They cover:
- admission: a plan is admitted atomically, and refused when its target is busy or a running limit is full, also when a write policy fails
- refusals: a refusal is not sticky, so the same plan is judged again later ({{gtMethod:GtLOperationRunnerExamples>>#aRefusedPlanSubmittedAgainIsJudgedAgain}})
- steps: each is checked first, a satisfied one is skipped, and a commit point drops the undo before it
- outputs: a step's outputs feed later steps and are journaled ({{gtMethod:GtLOperationRunnerExamples>>#stepOutputsFeedLaterStepsThroughTheJournal}})
- commands and checks: commands go through the host and are traced, and Check now asks a step's check again without changing anything ({{gtMethod:GtLOperationRunnerExamples>>#aStepRunChecksItsStepAgainNow}})
- who asked: the requester and the cause are journaled
- pending: an admitted operation is pending until its scheduler runs it ({{gtMethod:GtLOperationRunnerExamples>>#anAdmittedOperationIsPendingUntilItsSchedulerRunsIt}})
- announcements: the environment announces every event of its operations ({{gtMethod:GtLOperationRunnerExamples>>#theEnvironmentAnnouncesEveryEventOfItsOperations}}); its subscribers of the started event are told after the runner's mutex is released, an end hook that fails, blocks or never answers cannot keep the end from being settled, and the runner's readers never wait for a slow write
- processes: an operation runs in a named process below the priority of the MCP server, background work is a promise of the scheduler ({{gtMethod:GtLOperationRunnerExamples>>#backgroundWorkIsAPromiseOfTheScheduler}}), and one resource key runs one block at a time

{{gtExample:GtLOperationRunnerExamples>>#stepOutputsFeedLaterStepsThroughTheJournal|codeExpanded=false|previewExpanded=true|previewShow=#gtOutputsFor:|previewHeight=150}}
"
Class {
	#name : 'GtLOperationRunnerExamples',
	#superclass : 'GtLOperationExampleFixtures',
	#category : 'Gt4Llm-Operations-Examples-Running',
	#package : 'Gt4Llm-Operations-Examples',
	#tag : 'Running'
}

{ #category : 'examples - commit' }
GtLOperationRunnerExamples >> aCommitPointSkippedAsAlreadyDoneStillCommits [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 a commit point skipped as already done still commits'>
	| anEnvironment aTarget aPlan anOperation aFile |
	anEnvironment := self environment.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	aFile := GtLLocation root: 'images' path: 'gt-1.json'.
	aPlan := self
			planOn: aTarget
			with: {GtLExampleWriteJsonAction
						file: aFile
						contents: (Dictionary new
								at: 'carried' put: true;
								yourself).
					GtLExampleSatisfiedAction new.
					GtLExampleFailAction reason: 'Start image failed'}.
	aPlan steps second beCommitPoint.
	anOperation := anEnvironment runner submit: aPlan.
	self assert: anOperation state equals: #failed.
	self assert: anOperation states equals: #(#done #skipped #failed).
	self
		assert: (anOperation events anySatisfy: [ :each | each name = #committed ]).
	self assert: anOperation pendingUndo actions isEmpty.
	self assert: (anEnvironment host exists: aFile).
	^ anOperation
]

{ #category : 'examples' }
GtLOperationRunnerExamples >> aFailingEndHookStillSettlesTheEnd [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-24 a failing end hook still tells'>
	| anEnvironment aTarget anOperation isSettled |
	anEnvironment := self environment.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	aTarget endHook: [ :anEnded :aSettle | self error: 'the probe failed' ].
	anOperation := anEnvironment runner
			submit: (self planOn: aTarget with: {GtLExampleSatisfiedAction new}).
	isSettled := false.
	anOperation whenEnded: [ :anEnded | isSettled := true ].
	self assert: isSettled.
	self assert: anOperation isDone.
	self
		assert: (anOperation problems
				includes: 'the end hook failed: the probe failed: its status may be stale').
	self assert: anEnvironment runner holders isEmpty.
	^ anOperation
]

{ #category : 'examples - admission' }
GtLOperationRunnerExamples >> aFailingWritePolicyRefusesAndLeavesNothingHeld [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.1 a failing write policy refuses and leaves nothing held'>
	| anEnvironment aTarget aPlan aRefused anOperation |
	anEnvironment := self environment.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	aPlan := self planOn: aTarget with: {GtLExampleSatisfiedAction new}.
	aTarget journal writePolicy: [ self error: 'the lease file is unreadable' ].
	aRefused := anEnvironment runner submit: aPlan.
	self assert: aRefused isRefused.
	self assert: (aRefused reason endsWith: 'the lease file is unreadable').
	self assert: anEnvironment runner holders isEmpty.
	self assert: (anEnvironment runner operationAt: aPlan id) isNil.
	self deny: aTarget journal file exists.
	aTarget journal writePolicy: [ nil ].
	anOperation := anEnvironment runner submit: aPlan.
	self assert: anOperation isDone.
	^ anOperation
]

{ #category : 'examples' }
GtLOperationRunnerExamples >> aRefusedOperationIsFoundByItsCause [
	"A refused line journals its cause and parent, so the workbench finds a refused startup by the Start that caused it."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.1 a refused operation is found by its cause'>
	| anEnvironment aTarget aPlan anOperation aReadBack |
	anEnvironment := self environment.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	aPlan := (self plan: Dictionary new on: aTarget)
			refusal: 'refused for the example';
			yourself.
	anOperation := anEnvironment runner
			submit: aPlan
			confirmed: nil
			requester: 'startup.st'
			cause: 'workbench-vm9-7'
			parent: nil.
	self assert: anOperation isRefused.
	aReadBack := aTarget journal operationAt: aPlan id.
	self assert: aReadBack causeId equals: 'workbench-vm9-7'.
	self
		assert: ((aTarget journal operations
				select: [ :each | each causeId = 'workbench-vm9-7' ])
				collect: [ :each | each id ]) asArray
		equals: {aPlan id}.
	^ aReadBack
]

{ #category : 'examples' }
GtLOperationRunnerExamples >> aRefusedPlanSubmittedAgainIsJudgedAgain [
	"A refused plan may be submitted again under its id (refusals are not sticky); its refused line and the later started line are two attempts, never one operation with a problem. The refusal reads back apart, and the id is the run. Here the plan loses work and is first submitted without its confirmation."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.1 a refused plan submitted again is judged again'>
	| anEnvironment aTarget aPlan aRefused anAdmitted |
	anEnvironment := self environment.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	aPlan := self plan: {'settings' -> #(#('s' 'v0' 'v1'))} on: aTarget.
	aPlan steps first beLosingWork: 'the old value of s'.
	aRefused := anEnvironment runner submit: aPlan.
	self assert: aRefused isRefused.
	anAdmitted := anEnvironment runner
			submit: aPlan
			confirmed: aPlan digest
			requester: 'example'
			cause: nil
			parent: nil.
	self assert: anAdmitted isDone description: [ anAdmitted summary ].
	self assert: (aTarget journal operationAt: aPlan id) state equals: #done.
	self assert: (aTarget journal operationAt: aPlan id , ' (refused)') state equals: #refused.
	self assert: aTarget journal readProblems isEmpty.
	^ anAdmitted
]

{ #category : 'examples - admission' }
GtLOperationRunnerExamples >> aRequesterThatIsNotDataIsJournaledAsItsPrintString [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-24 a requester that is not data is journaled as its print string'>
	| anEnvironment aTarget anOperation aRequester |
	anEnvironment := self environment.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	aRequester := GtLLocation root: 'requesters' path: 'an MCP request'.
	anOperation := anEnvironment runner
			submit: (self planOn: aTarget with: {GtLExampleSatisfiedAction new})
			confirmed: nil
			requester: aRequester
			cause: nil
			parent: nil.
	self assert: anOperation isDone.
	self
		assert: ((aTarget journal operationAt: anOperation id) events first data at: 'requester')
		equals: aRequester printString.
	self assert: anEnvironment runner holders isEmpty.
	^ anOperation
]

{ #category : 'examples - running limit' }
GtLOperationRunnerExamples >> aResourceKeyRunsOneBlockAtATime [
	"Two blocks on one resource key never interleave: the second waits until the first left; a block on another key runs meanwhile. The key's mutex is taken outside the runner's, so a block may read the runner."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-8 the runner runs one block at a time per resource key (two image starts on one installation), and blocks on other keys run meanwhile'>
	| aRunner aHeld aRelease theOrder aFirst aSecond |
	aRunner := self environment runner.
	aHeld := Semaphore new.
	aRelease := Semaphore new.
	theOrder := OrderedCollection new.
	aSecond := nil.
	aFirst := [ aRunner
			critical: 'installation:gt-1'
			during: [ theOrder add: #first.
				aHeld signal.
				aRelease wait.
				theOrder add: #firstLeft ] ] forkAt: Processor activePriority - 1.
	[ self waitUntil: [ theOrder includes: #first ].
	aSecond := [ aRunner
			critical: 'installation:gt-1'
			during: [ theOrder add: #second ] ] forkAt: Processor activePriority - 1.
	aRunner
		critical: 'installation:gt-2'
		during: [ aRunner holderOf: 'installation:gt-2'.
			theOrder add: #otherKey ].
	(Delay forMilliseconds: 20) wait.
	self assert: theOrder asArray equals: #(#first #otherKey).
	aRelease signal.
	self waitUntil: [ aFirst isTerminated and: [ aSecond isTerminated ] ] ]
		ensure: [ aRelease signal.
			{aFirst.
				aSecond} do: [ :each | GtLProcessTerminator terminate: each ] ].
	self assert: theOrder asArray equals: #(#first #otherKey #firstLeft #second).
	^ theOrder
]

{ #category : 'examples' }
GtLOperationRunnerExamples >> aRestoreAndASubmitNeverWaitForEachOther [
	"A submit passed its first restore, and the restore was forgotten (the lease holder changed) before its locked check, while another process restores. One lock order: the runner's mutex never waits for a journal read or another lock, and a restore reads its journals with no lock held. So both end; the submit is refused, since the target is read again, and the next one runs."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-12 a restore and a submit never wait for each other'>
	| anEnvironment aTarget aRunner aHold anOperationsHold aPlan aSubmitter aRestorer aSubmitted |
	anEnvironment := self environment.
	aTarget := self blockingTargetIn: anEnvironment.
	aRunner := anEnvironment runner.
	self assert: (aRunner submit: (self plan: Dictionary new on: aTarget)) isDone.
	aHold := self gate.
	anOperationsHold := self gate.
	aPlan := self plan: Dictionary new on: aTarget.
	aPlan request at: 'holdGateUntil' put: aHold.
	aSubmitter := [ aSubmitted := aRunner submit: aPlan ]
			forkAt: Processor activePriority - 1.
	aRestorer := nil.
	[ self waitUntil: [ GtLExamplePlanner isHeld: aHold ].
	aTarget forgetRestore.
	aTarget holdOperationsUntil: anOperationsHold.
	aRestorer := [ aTarget ensureRestored ] forkAt: Processor activePriority - 1.
	self waitUntil: [ aTarget isHeld ].
	GtLExampleGateAction open: aHold.
	(Delay forMilliseconds: 50) wait.
	GtLExampleGateAction open: anOperationsHold.
	self waitUntil: [ aSubmitter isTerminated and: [ aRestorer isTerminated ] ] ]
		ensure: [ {aSubmitter.
				aRestorer} do: [ :each | GtLProcessTerminator terminate: each ] ].
	self
		assert: aSubmitted reason
		equals: 'the journals of installation:gt-1 are read again, since the lease holder changed: show the plan again'.
	self assert: aTarget isRestored.
	self assert: (aRunner submit: (self plan: Dictionary new on: aTarget)) isDone.
	^ aSubmitted
]

{ #category : 'examples - running limit' }
GtLOperationRunnerExamples >> aRunningLimitCountsAdmittedStartsAndRunningImages [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-12 a running limit counts admitted starts and running images'>
	| anEnvironment theRunning aFirst aSecond aGate aStart aRefused anAdmitted |
	anEnvironment := self environment
			scheduler: GtLForkingScheduler new;
			yourself.
	aGate := self gate.
	theRunning := Set new.
	anEnvironment
		addRunningLimit: (GtLRunningLimit
				named: 'runningImages'
				limit: [ 1 ]
				running: [ theRunning copy ]).
	aFirst := self installation: 'gt-1' in: anEnvironment.
	aSecond := self installation: 'gt-2' in: anEnvironment.
	aStart := anEnvironment runner
			submit: ((self planOn: aFirst with: {GtLExampleGateAction gate: aGate})
					runningLimitName: 'runningImages';
					yourself).
	self assert: aStart isRefused not.
	aRefused := anEnvironment runner
			submit: ((self planOn: aSecond with: {GtLExampleSatisfiedAction new})
					runningLimitName: 'runningImages';
					yourself).
	self
		assert: aRefused reason
		equals: '1 images are running or starting; the limit is 1'.
	theRunning add: aFirst id.
	GtLExampleGateAction open: aGate.
	self waitForTheEndOf: aStart.
	self assert: (anEnvironment runningLimitAt: 'runningImages') admitted isEmpty.
	self
		assert: (anEnvironment runner submit: aRefused plan) reason
		equals: '1 images are running or starting; the limit is 1'.
	theRunning remove: aFirst id.
	anAdmitted := anEnvironment runner submit: aRefused plan.
	self waitForTheEndOf: anAdmitted.
	self assert: anAdmitted isDone.
	^ anAdmitted
]

{ #category : 'examples - repair' }
GtLOperationRunnerExamples >> aSatisfiedCheckAnswersTheOutputsOfASkippedStep [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-24 a satisfied check answers the outputs of a skipped step'>
	| anEnvironment aTarget aPlan anOperation |
	anEnvironment := self environment.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	anEnvironment host
		writeJson: (Dictionary new at: 'mcp' put: 8301; yourself)
		to: (GtLLocation root: 'images' path: 'bound-8301.json').
	aPlan := self
			planOn: aTarget
			with: {GtLExampleOutputAction port: 8301.
					GtLExampleWriteJsonAction
						file: (GtLLocation root: 'images' path: 'gt-1.json')
						contents: (GtLOutputReference step: 1 key: 'boundPorts')}.
	anOperation := anEnvironment runner submit: aPlan.
	self assert: anOperation isDone.
	self assert: anOperation states equals: #(#skipped #done).
	self
		assert: ((anEnvironment host readJson: (GtLLocation root: 'images' path: 'gt-1.json')) at: 'mcp')
		equals: 8301.
	^ anOperation
]

{ #category : 'examples - running' }
GtLOperationRunnerExamples >> aStepRunChecksItsStepAgainNow [
	"Check now asks a step's check again on the read-only host: the setting that the done step wrote is there, so the step would change nothing if it ran now. The check writes nothing and appends no event."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-6 a step run checks its precondition again now'>
	| anEnvironment aTarget anOperation aRun aCount |
	anEnvironment := self environment.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	anOperation := anEnvironment runner
			submit: (self planOn: aTarget with: {GtLExampleSettingAction in: 'gt-1' key: 'a' from: 'v0' to: 'v1'}).
	self assert: anOperation isDone.
	aRun := anOperation stepRuns first.
	self assert: aRun check isNeeded.
	aCount := anOperation events size.
	self assert: aRun checkNow isSatisfied.
	self assert: aRun checkNow reason equals: 'a is v1 already'.
	self assert: anOperation events size equals: aCount.
	self assert: (self value: 'a' on: anEnvironment host) equals: 'v1'.
	^ aRun
]

{ #category : 'examples - running' }
GtLOperationRunnerExamples >> aStepRunsItsCommandsThroughTheHostAndTracesThem [
	"run:, runLong:exitCodeFile:processFile:leaving:timeout:progress: and spawn: take a GtLCommand: each goes through the host's gate, where its intent is recorded, and the step's record traces it with its exit code or its process."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-24 a step runs its commands (GtLCommand) through the host and traces each with its exit code or its process'>
	| anEnvironment aTarget anExit anOperation aCode theEntries |
	anEnvironment := self environment.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	anExit := GtLLocation root: 'logs' path: 'build.exit'.
	anOperation := anEnvironment runner
			submit: (self
					planOn: aTarget
					with: {GtLBlockAction
								label: 'Build'
								do: [ :aStep | 
									aStep run: (GtLCommand executable: '/bin/echo' arguments: #('ready')).
									aCode := aStep
											runLong: (GtLCommand
													executable: '/usr/bin/make'
													arguments: #('image'))
											exitCodeFile: anExit
											processFile: nil
											leaving: #()
											timeout: 5 seconds
											progress: [ (aStep host fileAt: anExit)
													writeStreamDo: [ :aStream | aStream nextPutAll: '0' ] ].
									aStep
										disown: (aStep
												spawn: (GtLCommand executable: '/usr/bin/open' arguments: #('report.html'))).
									theEntries := aStep stepTrace entries
											select: [ :each | each isKindOf: GtLTraceCommand ] ]}).
	self assert: anOperation isDone.
	self assert: aCode equals: 0.
	self
		assert: (theEntries collect: [ :each | each mode ]) asArray
		equals: #(#ran #started #spawned).
	self
		assert: (theEntries collect: [ :each | each commandLine ]) asArray
		equals: {(GtLCommand executable: '/bin/echo' arguments: #('ready')) commandString.
				(GtLCommand executable: '/usr/bin/make' arguments: #('image')) commandString.
				(GtLCommand executable: '/usr/bin/open' arguments: #('report.html'))
					commandString}.
	self assert: theEntries second exitCode equals: 0.
	self
		assert: ((anEnvironment host changes collect: [ :each | each at: 'intent' ]) asArray
				select: [ :each | #('runCommand' 'spawnDetached') includes: each ])
		equals: #('runCommand' 'spawnDetached' 'spawnDetached').
	^ theEntries
]

{ #category : 'examples - ending' }
GtLOperationRunnerExamples >> aStepsEndActionRunsAfterACancelPastTheCommitPoint [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.4 a steps end action runs after a cancel past the commit point'>
	| anEnvironment aTarget theBookkeeping aPlan anOperation |
	anEnvironment := self environment
			scheduler: GtLForkingScheduler new;
			yourself.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	theBookkeeping := OrderedCollection new.
	aPlan := self
			planOn: aTarget
			with: {GtLBlockAction
						label: 'Open terminal'
						do: [ :aStep | 
							aStep
								addEndAction: [ :anEnded | 
									anEnded state = #done
										ifFalse: [ theBookkeeping
												add: 'the agent of the terminal has no owner after ' , anEnded state ] ] ].
					GtLExampleGateAction gate: 'never-opened-terminal-gate'}.
	aPlan steps first beCommitPoint.
	anOperation := anEnvironment runner submit: aPlan.
	self waitUntil: [ anOperation stepRuns second state = #running ].
	anOperation cancel.
	self waitForTheEndOf: anOperation.
	self assert: anOperation states equals: #(#done #cancelled).
	self
		assert: theBookkeeping asArray
		equals: #('the agent of the terminal has no owner after cancelled').
	self assert: anEnvironment runner holders isEmpty.
	^ anOperation
]

{ #category : 'examples - locks' }
GtLOperationRunnerExamples >> aSubscriberOfTheStartedEventRunsAfterTheRunnersMutex [
	"Subscribers and announcements of the started event are told after the runner's mutex, so a subscriber that waits for another process's submit gets its answer."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-12 a subscriber of the started event runs after the runners mutex'>
	| anEnvironment aTarget anOther anOperation anAnswer aWaited |
	anEnvironment := self environment.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	anOther := self installation: 'gt-3' in: anEnvironment.
	anEnvironment
		subscribe: (GtLExampleBlockingSubscriber
				at: #started
				do: [ :anObserved :anEvent | 
					anObserved target == aTarget
						ifTrue: [ | aSemaphore |
							aSemaphore := Semaphore new.
							(self
								fork: [ anAnswer := anEnvironment runner
											submit: (self plan: Dictionary new on: anOther).
									aSemaphore signal ]
								at: Processor activePriority + 1) resume.
							aWaited := self
									millisecondsToRun: [ aSemaphore waitTimeoutMilliseconds: 1000 ] ] ]).
	anOperation := anEnvironment runner
			submit: (self plan: {'settings' -> #(#('a' 'v0' 'v1'))} on: aTarget).
	self assert: anOperation isDone.
	self assert: anAnswer notNil.
	self assert: anAnswer isDone.
	self assert: aWaited < 1000.
	self assert: anEnvironment subscriberProblems isEmpty.
	^ anOperation
]

{ #category : 'examples - views' }
GtLOperationRunnerExamples >> aViewTextShowsATimeToTheSecondAndADurationInWords [
	"The one-line text of a value in the views of the operations: a time and a duration answer their own (gtlViewText), inside lists and dictionaries too; any other object its print string."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-25 the views of the operations show times and durations readably'>
	| aTime |
	aTime := DateAndTime
			year: 2026
			month: 12
			day: 29
			hour: 10
			minute: 1
			second: 2.
	self assert: (GtLViewText of: aTime) equals: '2026-12-29 10:01:02'.
	self assert: (GtLViewText of: 90 seconds) equals: '1 minute 30 seconds'.
	self
		assert: (GtLViewText
				of: {aTime.
						2 minutes})
		equals: '2026-12-29 10:01:02, 2 minutes'.
	self
		assert: (GtLViewText of: {'took' -> 3 seconds} asOrderedDictionary)
		equals: 'took: 3 seconds'.
	self assert: (GtLViewText of: 3 @ 4) equals: '(3@4)'.
	^ GtLViewText of: aTime
]

{ #category : 'examples - scheduling' }
GtLOperationRunnerExamples >> anAdmittedOperationIsPendingUntilItsSchedulerRunsIt [
	"Submitted and admitted (its started line is journaled) but not yet run by its scheduler, an operation is pending; it runs once its scheduler runs it."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-11 an admitted operation is pending until its scheduler runs it'>
	| anEnvironment aScheduler aTarget anOperation |
	anEnvironment := self environment.
	aScheduler := GtLSteppedScheduler new.
	anEnvironment scheduler: aScheduler.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	anOperation := anEnvironment runner
			submit: (self planOn: aTarget with: {GtLBlockAction label: 'Note' do: [ :aStep |  ]}).
	self assert: anOperation state equals: #pending.
	self assert: anOperation hasBegunStartedLine.
	self assert: (anEnvironment runner operationAt: anOperation id) == anOperation.
	aScheduler runNext.
	self assert: anOperation state equals: #done.
	^ anOperation
]

{ #category : 'examples - ending' }
GtLOperationRunnerExamples >> anEndHookThatBlocksIsTimedOut [
	"The end hook runs in the operation's process (here the submitter's, which runs the operation): one that blocks it still tells within endHookTimeout, since the timeout starts before the hook."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-17 an end hook that blocks is timed out'>
	| anEnvironment aTarget anOperation isSettled aBlocker |
	anEnvironment := self environment.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	aTarget endHookTimeout: 50 milliSeconds.
	aBlocker := Semaphore new.
	aTarget endHook: [ :anEnded :aSettle | aBlocker wait ].
	isSettled := false.
	anOperation := GtLOperation
			plan: (self planOn: aTarget with: {GtLExampleSatisfiedAction new})
			target: aTarget
			environment: anEnvironment.
	anOperation whenEnded: [ :anEnded | isSettled := true ].
	[ [ anEnvironment runner submitOperation: anOperation confirmed: nil ]
		forkAt: Processor activePriority - 1.
	self waitUntil: [ isSettled ].
	self
		assert: (anOperation problems
				includes: 'the target did not look again within ' , 50 milliSeconds printString
						, ': its status may be stale') ] ensure: [ aBlocker signal ].
	^ anOperation
]

{ #category : 'examples' }
GtLOperationRunnerExamples >> anEndHookThatNeverSettlesIsTimedOut [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-17 an end hook that never tells is timed out'>
	| anEnvironment aTarget anOperation isSettled |
	anEnvironment := self environment.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	aTarget endHookTimeout: 50 milliSeconds.
	aTarget endHook: [ :anEnded :aSettle | nil ].
	anOperation := anEnvironment runner
			submit: (self planOn: aTarget with: {GtLExampleSatisfiedAction new}).
	isSettled := false.
	anOperation whenEnded: [ :anEnded | isSettled := true ].
	self waitUntil: [ isSettled ].
	self
		assert: (anOperation problems
				includes: 'the target did not look again within ' , 50 milliSeconds printString
						, ': its status may be stale').
	^ anOperation
]

{ #category : 'examples' }
GtLOperationRunnerExamples >> anEnvironmentShowsItsTargetsPlannersAndOperations [
	<gtExample>
	<return: #GtLOperationEnvironment>
	| anEnvironment aTarget anOperation |
	anEnvironment := self environment.
	anEnvironment
		addRunningLimit: (GtLRunningLimit
				named: 'images'
				limit: 2
				running: [ #() ]).
	aTarget := self installation: 'gt-1' in: anEnvironment.
	anOperation := anEnvironment runner
			submit: ((anEnvironment plannerAt: 'example')
					planFor: (Dictionary new
							at: 'settings' put: #(#('color' 'v0' 'blue'));
							yourself)
					on: aTarget).
	self assert: anOperation isDone.
	self
		assert: anEnvironment printString
		equals: 'Operations of ' , anEnvironment ids role , ' in vm1'.
	self assert: aTarget lastOutcome equals: 'example done'.
	#(#gtSummaryFor: #gtTargetsFor: #gtPlannersFor: #gtOperationsFor: #gtRunningLimitsFor:)
		do: [ :aSelector | self assertView: aSelector of: anEnvironment ].
	^ anEnvironment
]

{ #category : 'examples - running' }
GtLOperationRunnerExamples >> anOperationRunsInANamedProcessBelowTheMcpServer [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-11 an operation runs in a named process below the MCP server'>
	| anEnvironment aTarget anOperation aPriority aName |
	anEnvironment := self environment
			scheduler: GtLForkingScheduler new;
			yourself.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	anOperation := anEnvironment runner
			submit: (self
					planOn: aTarget
					with: {GtLBlockAction
								label: 'Note the process'
								do: [ :aStep | 
									aPriority := Processor activePriority.
									aName := Processor activeProcess name ]}).
	self waitForTheEndOf: anOperation.
	self assert: aPriority equals: 20.
	self assert: aName equals: 'GtL operation Example'.
	^ anOperation
]

{ #category : 'examples - scheduling' }
GtLOperationRunnerExamples >> backgroundWorkIsAPromiseOfTheScheduler [
	"Background work that ends with a value is a GT promise of the environment's scheduler: the inline scheduler settles it before it answers, so a then: block runs at once; the forking scheduler runs it in a process of its own and settles it there; an error rejects it."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-11 background work is a promise of the scheduler: at once inline, in a process of its own when forking, rejected by its error'>
	| anInline theValues aForked aFailed aProcessName |
	theValues := OrderedCollection new.
	anInline := GtLInlineScheduler new promiseOf: [ 3 + 4 ] named: 'GtL example'.
	anInline then: [ :aValue | theValues add: aValue ].
	self assert: theValues asArray equals: #(7).
	aForked := GtLForkingScheduler new
			promiseOf: [ aProcessName := Processor activeProcess name.
				5 ]
			named: 'GtL example work'.
	self waitUntil: [ aForked isSettled ].
	self assert: aForked isFulfilled.
	self assert: aProcessName equals: 'GtL example work'.
	aFailed := GtLInlineScheduler new promiseOf: [ 1 / 0 ] named: 'GtL example'.
	self assert: aFailed isRejected.
	^ aForked
]

{ #category : 'examples - views' }
GtLOperationRunnerExamples >> plannersAndSchedulersSayWhatTheyDo [
	"A planner's Summary says its kind, what it is about, and who decides its two questions to the admission; a scheduler's says where operations and background work run, and at which priority."

	<gtExample>
	| anEnvironment aPlanner theRows |
	anEnvironment := self environment.
	aPlanner := anEnvironment plannerAt: 'example'.
	theRows := Dictionary newFrom: aPlanner summaryRows.
	self assert: (theRows at: 'Kind') equals: 'example'.
	self
		assert: ((theRows at: 'About') beginsWith: 'I am the planner of the examples').
	self
		assert: (theRows at: 'Without confirmation')
		equals: 'as the plan says (GtLPlan>>#refusalWithoutConfirmation)'.
	self
		assert: ((Dictionary newFrom: GtLUndoPlanner new summaryRows) at: 'Refused when')
		equals: 'my refusalOf:from: says so (GtLUndoPlanner)'.
	self
		assert: GtLInlineScheduler new operationsRunText
		equals: 'in the caller, which waits for their end'.
	self
		assert: GtLForkingScheduler new backgroundWorkText
		equals: 'in a process of its own'.
	{aPlanner.
		GtLUndoPlanner new.
		GtLAcceptAsIsPlanner new}
		do: [ :each | self assertView: #gtSummaryFor: of: each ].
	{GtLInlineScheduler new.
		GtLForkingScheduler new.
		anEnvironment scheduler}
		do: [ :each | self assertView: #gtSummaryFor: of: each ].
	^ aPlanner
]

{ #category : 'examples' }
GtLOperationRunnerExamples >> stepOutputsFeedLaterStepsThroughTheJournal [
	<gtExample>
	<return: #GtLOperation>
	<gtLRequirement: 'agent-workbench/rule-24 step outputs feed later steps'>
	| anEnvironment aTarget aFile aPlan anOperation |
	anEnvironment := self environment.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	aFile := GtLLocation root: 'images' path: 'gt-1-ports.json'.
	aPlan := self
			planOn: aTarget
			with: {GtLExampleOutputAction port: 8301.
					GtLExampleWriteJsonAction
						file: aFile
						contents: (GtLOutputReference step: 1 key: 'boundPorts')}.
	aPlan := GtLPlan
			fromRecord: (GtLCanonicalJson read: (GtLCanonicalJson lineOf: aPlan asRecord)).
	aPlan planner: GtLExamplePlanner new.
	anOperation := anEnvironment runner submit: aPlan.
	self assert: anOperation isDone.
	self assert: ((anEnvironment host readJson: aFile) at: 'mcp') equals: 8301.
	self
		assert: (GtLCanonicalJson lineOf: anOperation stepRuns first outputs)
		equals: '{"boundPorts":{"mcp":8301}}'.
	self
		assert: anOperation stepRuns first outputs keys asArray
		equals: GtLExampleOutputAction outputs.
	self
		assert: (GtLCanonicalJson
				lineOf: ((GtLJournal file: aTarget journal file) operationAt: aPlan id) stepRuns first
						outputs)
		equals: '{"boundPorts":{"mcp":8301}}'.
	^ anOperation
]

{ #category : 'examples - admission' }
GtLOperationRunnerExamples >> theAdmissionAsksItsRulesInOneNamedOrder [
	"The runner's admission is one list of named rules in a fixed order: the unlocked ones outside the runner's mutex, then the locked ones inside it; already submitted and busy are asked in both. The first that refuses is named by the refused operation's line and by its Admission view, which has one row per rule: those asked before it passed, the later ones were not asked, and a rule asked in both phases says what each found. A plan that loses work and whose basis changed fails two rules: the basis, asked before the confirmation, refuses it. A plan with its basis as it was is refused by the confirmation, without a digest or with the digest of another plan."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-22 a plan that loses work runs only with the confirmation of its digest, and the refusal names the admission rule that refused it'>
	| anEnvironment anAdmission aTarget aStalePlan aStale aRefused aWrong theRows anIndex |
	anEnvironment := self environment.
	anAdmission := anEnvironment runner admission.
	self
		assert: (anAdmission rules collect: [ :each | each name ]) asArray
		equals: #('target' 'already submitted' 'busy' 'plan refusal' 'repair rule' 'basis' 'confirmation' 'lease' 'restored' 'running elsewhere' 'tenure' 'epoch' 'facts generation' 'running limit').
	self
		assert: (anAdmission askedOrder collect: [ :each | each key name , ' ' , each value ])
		equals: #('target unlocked' 'already submitted unlocked' 'busy unlocked' 'plan refusal unlocked' 'repair rule unlocked' 'basis unlocked' 'confirmation unlocked' 'already submitted locked' 'busy locked' 'lease locked' 'restored locked' 'running elsewhere locked' 'tenure locked' 'epoch locked' 'facts generation locked' 'running limit locked').
	self
		assert: ((anAdmission rules select: [ :each | anAdmission isStalePlanRule: each ])
				collect: [ :each | each name ]) asArray
		equals: #('basis' 'tenure' 'epoch' 'facts generation').
	aTarget := self installation: 'gt-1' in: anEnvironment.
	aStalePlan := self plan: {'settings' -> #(#('s' 'v0' 'v1'))} on: aTarget.
	aStalePlan steps first beLosingWork: 'the old value of s'.
	aStalePlan
		basis: (Dictionary new
				at: 'example fact' put: 'before';
				yourself).
	aStale := anEnvironment runner submit: aStalePlan.
	self assert: aStale refusingRuleName equals: 'basis'.
	self assert: aStale refusingPhase equals: 'unlocked'.
	theRows := aStale admissionRows.
	self
		assert: (theRows collect: [ :each | each first ])
		equals: (anAdmission rules collect: [ :each | each name ]) asArray.
	self
		assert: (theRows detect: [ :each | each first = 'busy' ]) allButFirst
		equals: #('before and in the mutex' 'passed before the mutex, then in the mutex not asked').
	anIndex := theRows findFirst: [ :each | each first = 'basis' ].
	self
		assert: ((theRows first: anIndex - 1) collect: [ :each | each third ]) asSet
		equals: #('passed' 'passed before the mutex, then in the mutex not asked') asSet.
	self
		assert: ((theRows at: anIndex) third beginsWith: 'refused: the plan is stale').
	self
		assert: ((theRows allButFirst: anIndex) collect: [ :each | each third ]) asSet asArray
		equals: #('not asked').
	aRefused := self plan: {'settings' -> #(#('s' 'v0' 'v1'))} on: aTarget.
	aRefused steps first beLosingWork: 'the old value of s'.
	aRefused := anEnvironment runner submit: aRefused.
	self assert: aRefused refusingRuleName equals: 'confirmation'.
	self assert: (aRefused events last data at: 'rule') equals: 'confirmation'.
	aWrong := self plan: {'settings' -> #(#('s' 'v0' 'v1'))} on: aTarget.
	aWrong steps first beLosingWork: 'the old value of s'.
	aWrong := anEnvironment runner
			submit: aWrong
			confirmed: (self plan: Dictionary new on: aTarget) digest
			requester: 'example'
			cause: nil
			parent: nil.
	self assert: aWrong refusingRuleName equals: 'confirmation'.
	^ aStale
]

{ #category : 'examples - announcements' }
GtLOperationRunnerExamples >> theEnvironmentAnnouncesEveryEventOfItsOperations [
	"Every event an operation appends, its started and end lines included, is announced to the subscribers of its environment (GtLOperationEventAppended), in the process that appended it; a log or a status writer subscribes there (subscribe:). A subscriber that fails is one of the environment's subscriber problems, and the others still get every event."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-11 the environment announces every event of its operations; a failing subscriber changes nothing'>
	| anEnvironment aTarget theNames theProcesses anOperation |
	anEnvironment := self environment.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	theNames := OrderedCollection new.
	theProcesses := Set new.
	anEnvironment subscribe: [ :anAnnouncement | 1 / 0 ].
	anEnvironment
		subscribe: [ :anAnnouncement | 
			theNames add: anAnnouncement event name.
			theProcesses add: Processor activeProcess ].
	anOperation := anEnvironment runner
			submit: (self planOn: aTarget with: {GtLBlockAction label: 'Note' do: [ :aStep |  ]}).
	self assert: anOperation isDone.
	self
		assert: theNames asArray
		equals: (anOperation events collect: [ :each | each name ]) asArray.
	self assert: theNames first equals: #started.
	self assert: theNames last equals: #ended.
	self assert: theProcesses asArray equals: {Processor activeProcess}.
	self assert: anEnvironment subscriberProblems notEmpty.
	self
		assert: (anEnvironment subscriberProblems
				allSatisfy: [ :each | each endsWith: 'BlockClosure: ZeroDivide' ]).
	^ anEnvironment
]

{ #category : 'examples - locks' }
GtLOperationRunnerExamples >> theReadersOfTheRunnerDoNotWaitForASlowStartedLine [
	"HolderOf:, holders and operationAt: take no lock, so the monitor and the views do not wait while a started line's write is held (a slow disk)."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-12 the readers of the runner do not wait for a slow started line'>
	| anEnvironment aTarget aJournal aPlan aSubmitter aWaited anOperation |
	anEnvironment := self forkingEnvironment.
	aTarget := self faultyTarget: 'gt-1' in: anEnvironment.
	aJournal := aTarget journal.
	aPlan := self plan: {'settings' -> #(#('a' 'v0' 'v1'))} on: aTarget.
	aJournal hold: #rotate in: nil.
	aSubmitter := self
			fork: [ anOperation := anEnvironment runner submit: aPlan ]
			at: 30.
	aSubmitter resume.
	self waitUntil: [ aJournal isHolding ].
	aWaited := self
			millisecondsToRun: [ anEnvironment runner holderOf: aTarget id.
				anEnvironment runner holders.
				anEnvironment runner operationAt: aPlan id ].
	aJournal releaseHold.
	self waitUntil: [ anOperation notNil and: [ anOperation isEnded ] ].
	self assert: aWaited < 500.
	self assert: anOperation isDone.
	^ anOperation
]

{ #category : 'examples - running' }
GtLOperationRunnerExamples >> theRequesterIsWhoThisProcessSaysAsks [
	"submit: journals the requester the submitting process names (GtLOperationRequester), and nil, the API, when it names none."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-24 the journaled requester is who the submitting process says asks, nil for the API'>
	| aTarget aRunner aFromMenu aFromApi |
	aTarget := self installation.
	aRunner := aTarget environment runner.
	aFromMenu := GtLOperationRequester
			value: 'the Lifecycle menu'
			during: [ aRunner submit: (self plan: Dictionary new on: aTarget) ].
	aFromApi := aRunner submit: (self plan: Dictionary new on: aTarget).
	self
		assert: ((aTarget journal operationAt: aFromMenu id) events first data at: 'requester')
		equals: 'the Lifecycle menu'.
	self assert: ((aTarget journal operationAt: aFromApi id) events first data at: 'requester') isNil.
	self assert: aFromMenu requester equals: 'the Lifecycle menu'.
	^ aFromMenu
]
