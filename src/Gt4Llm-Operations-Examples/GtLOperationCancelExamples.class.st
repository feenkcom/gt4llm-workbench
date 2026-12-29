"
I test cancels and terminates: of an operation, of the processes it owns and of the process that submits it.

They cover:
- a cancel TERMs the owned processes at once and is never lost; it stops a process's whole tree, and the undo waits for a child that ignores TERM and KILLs it ({{gtMethod:GtLOperationCancelExamples>>#aCancelStopsTheWholeTreeAndKillsAChildThatIgnoresTerm}})
- the terminate guard ({{gtMethod:GtLProcessTerminator class>>#terminate:}}): a process is terminated once, also during its unwind, from above its priority, and two terminators send one terminate ({{gtMethod:GtLOperationCancelExamples>>#twoTerminatorsSendOneTerminate}})
- a terminated operation ends abandoned, terminating it does not wait for its end, and what it still owns is stopped at its end ({{gtMethod:GtLOperationCancelExamples>>#anAbandonedOperationStopsWhatItStillOwnsAtItsEnd}})
- a submitter terminated at each point of the admission (in the rotation, before, during and right after the started line's bytes, after the admission) leaves either no line or one whole operation that ends once, never a half-admitted plan
- a torn started line is written again before the end, and an operation terminated right after a line ends with the next line number ({{gtMethod:GtLOperationCancelExamples>>#anOperationTerminatedRightAfterALineEndsWithTheNextNumber}})

{{gtExample:GtLOperationCancelExamples>>#aCancelStopsTheWholeTreeAndKillsAChildThatIgnoresTerm|codeExpanded=false|previewExpanded=true|previewShow=#gtStepsFor:|previewHeight=250}}
"
Class {
	#name : 'GtLOperationCancelExamples',
	#superclass : 'GtLOperationExampleFixtures',
	#category : 'Gt4Llm-Operations-Examples-Running',
	#package : 'Gt4Llm-Operations-Examples',
	#tag : 'Running'
}

{ #category : 'examples' }
GtLOperationCancelExamples >> aCancelBeforeTheStartIsJournaledAfterIt [
	"A child cancelled before it was admitted (its parent was cancelling) journals its started line first, then the cancel."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.4 a cancel before the start is journaled after it'>
	| anEnvironment aTarget anOperation aReadBack |
	anEnvironment := self environment.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	anOperation := GtLOperation
			plan: (self planOn: aTarget with: {GtLExampleSatisfiedAction new})
			target: aTarget
			environment: anEnvironment.
	anOperation cancel.
	anEnvironment runner admit: anOperation.
	anOperation announceStarted.
	anOperation run.
	self assert: anOperation state equals: #cancelled.
	aReadBack := aTarget journal operationAt: anOperation id.
	self
		assert: ((aReadBack events first: 2) collect: [ :each | each name ]) asArray
		equals: #(#started #cancelRequested).
	self assert: aReadBack plan notNil.
	self deny: (aTarget journal readProblems anySatisfy: [ :each | each includesSubstring: anOperation id ]).
	^ aReadBack
]

{ #category : 'examples - cancel' }
GtLOperationCancelExamples >> aCancelIsKeptWhenTheOwnedProcessEndsOnTerm [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.4 a cancel is kept when the owned process ends on term'>
	| anEnvironment aTarget anOperation theRan |
	anEnvironment := self environment
			scheduler: GtLForkingScheduler new;
			yourself.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	theRan := OrderedCollection new.
	anOperation := anEnvironment runner
			submit: (self
					planOn: aTarget
					with: {GtLExampleSpawnAction name: 'local build' pollsAfterTerm: 0}).
	self waitUntil: [ anOperation ownedProcesses processes notEmpty ].
	anOperation cancel.
	self waitForTheEndOf: anOperation.
	self assert: anOperation state equals: #cancelled.
	self assert: anOperation states equals: #(#cancelled).
	self assert: anOperation stepRuns first undoStates equals: #(#skipped).
	^ anOperation
]

{ #category : 'examples - cancel' }
GtLOperationCancelExamples >> aCancelStopsTheWholeTreeAndKillsAChildThatIgnoresTerm [
	"The cancel notes the owned process's tree before it TERMs it. The root ends on TERM, a child that ignores TERM outlives it and is no longer found below it, and the undo still waits for that child and KILLs it."

	<gtExample>
	<return: #GtLOperation>
	<gtLRequirement: 'agent-workbench/request-17.4 a cancel stops the whole tree of an owned process: its undo KILLs a child that ignores TERM after the root ended'>
	| anEnvironment aTarget aRoot aChild anOperation |
	anEnvironment := self environment
			scheduler: GtLForkingScheduler new;
			yourself.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	anOperation := anEnvironment runner
			submit: (self
					planOn: aTarget
					with: {GtLBlockAction
								label: 'Build'
								do: [ :aStep | 
									aRoot := aStep
											own: (aStep spawn: (GtLCommand executable: 'build' arguments: #())).
									aChild := (aStep host processes newProcessNamed: 'compiler')
											parentPid: aRoot pid;
											pollsAfterTerm: nil;
											yourself.
									aStep
										waitFor: 'build to end'
										until: [ (aStep host isAlive: aRoot) not ]
										timeout: 10 seconds ]}).
	self waitUntil: [ aChild notNil ].
	anOperation cancel.
	self waitForTheEndOf: anOperation.
	self assert: anOperation state equals: #cancelled.
	self assert: aRoot gotTerm.
	self deny: (aRoot signals includes: 'KILL').
	self assert: aChild gotTerm.
	self assert: (aChild signals includes: 'KILL').
	self deny: aChild isRunning.
	self
		assert: ((anOperation events detect: [ :each | each name = #undoEnded ]) data
				at: 'message')
		equals: 'KILLed pid ' , aChild pid printString , ' after the timeout'.
	^ anOperation
]

{ #category : 'examples - cancel' }
GtLOperationCancelExamples >> aCancelTermsTheOwnedProcessAtOnceAndItsUndoWaits [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.4 a cancel terms the owned process at once and its undo waits'>
	| anEnvironment aTarget aPlan anOperation aProcess aStepRun |
	anEnvironment := self environment
			scheduler: GtLForkingScheduler new;
			yourself.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	aPlan := self
			planOn: aTarget
			with: {GtLExampleSpawnAction name: 'local build' pollsAfterTerm: 3}.
	anOperation := anEnvironment runner submit: aPlan.
	self waitUntil: [ anOperation ownedProcesses processes notEmpty ].
	aProcess := anOperation ownedProcesses processes first.
	anOperation cancel.
	self assert: aProcess gotTerm.
	anOperation cancel.
	self waitForTheEndOf: anOperation.
	self assert: anOperation state equals: #cancelled.
	aStepRun := anOperation stepRuns first.
	self assert: aStepRun state equals: #cancelled.
	self assert: aStepRun undoStates equals: #(#done).
	self
		assert: ((anOperation events detect: [ :each | each name = #undoEnded ]) data
				at: 'message')
		equals: 'ended after TERM'.
	self deny: (aProcess signals includes: 'KILL').
	self
		assert: (anOperation events select: [ :each | each name = #cancelRequested ]) size
		equals: 1.
	^ anOperation
]

{ #category : 'examples' }
GtLOperationCancelExamples >> aFailingWaitForTheChildrenIsAProblemAndTheOperationStillEnds [
	"An operation whose wait for its children fails still writes its end line, with the state its steps gave, and settles its end; the failed wait is one of its problems."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.7 an error that escapes an operation''s run ends it failed once, with its cause'>
	| anEnvironment aTarget anOperation theEnds |
	anEnvironment := self forkingEnvironment.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	anOperation := GtLExampleFailingWaitOperation
			plan: (self planOn: aTarget with: {GtLExampleSatisfiedAction new})
			target: aTarget
			environment: anEnvironment.
	theEnds := OrderedCollection new.
	anOperation addEndAction: [ :anEnded | theEnds add: anEnded ].
	anEnvironment runner submitOperation: anOperation confirmed: nil.
	self waitForTheEndOf: anOperation.
	self assert: anOperation state equals: #done.
	self assert: theEnds size equals: 1.
	self
		assert: anOperation problems asArray
		equals: #('its wait for its children failed: the wait for the children failed').
	^ anOperation
]

{ #category : 'examples - terminate' }
GtLOperationCancelExamples >> aProcessAtTheHighestPriorityIsTerminatedOnce [
	"The guard checks and terminates a process from above its priority, and from the highest priority for a process that runs at it (one the image watchdog interrupted can). Raising the caller above the highest priority failed once the process was claimed, so it was never terminated."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-7 a process at the highest priority is terminated once'>
	| aRecorder aProcess aPriority theAnswers |
	aRecorder := GtLExampleErrorRecorder new.
	aProcess := [ Semaphore new wait ] newProcess.
	aProcess
		priority: Processor highestPriority;
		name: 'GtLOperationExampleFixtures terminated';
		errorHandler: aRecorder.
	aProcess resume.
	aPriority := Processor activePriority.
	theAnswers := {GtLProcessTerminator terminate: aProcess.
			GtLProcessTerminator terminate: aProcess}.
	self assert: theAnswers equals: #(true false).
	self assert: aProcess isTerminated.
	self assert: Processor activePriority equals: aPriority.
	self assert: aRecorder errors isEmpty.
	^ theAnswers
]

{ #category : 'examples' }
GtLOperationCancelExamples >> aSubmitterTerminatedAfterItsAdmissionEndsTheOperation [
	"The submitter is terminated after the admission, before the schedule (here right after the target noted the admission). One curtail guard covers the whole way from the started line to the schedule: the operation ends abandoned, releases what it held, and the next plan runs."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.1 a submitter terminated after its admission ends the operation'>
	| anEnvironment aTarget aRunner aPlan aGate aSubmitter anOperation |
	anEnvironment := self environment.
	aTarget := self blockingTargetIn: anEnvironment.
	aRunner := anEnvironment runner.
	aPlan := self plan: Dictionary new on: aTarget.
	aGate := self gate.
	aTarget holdAdmissionUntil: aGate.
	aSubmitter := [ aRunner submit: aPlan ] forkAt: Processor activePriority - 1.
	self waitUntil: [ aTarget isHeld ].
	GtLProcessTerminator terminate: aSubmitter.
	self waitUntil: [ aSubmitter isTerminated ].
	GtLExampleGateAction open: aGate.
	anOperation := aRunner operationAt: aPlan id.
	self assert: anOperation notNil.
	self waitUntil: [ aRunner holders isEmpty ].
	self assert: anOperation state equals: #abandoned.
	self assert: (aTarget journal operationAt: aPlan id) state equals: #abandoned.
	self assert: (aRunner submit: (self plan: Dictionary new on: aTarget)) isDone.
	^ anOperation
]

{ #category : 'examples' }
GtLOperationCancelExamples >> aSubmitterTerminatedAfterTheStartedLineEndsTheOperation [
	"The subscriber blocks the submitter in the runner's admission, after the started line is written; the plan is not rolled back: it stays in the ledger, ends abandoned, and runs at most once."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.1 a submitter terminated after the started line ends the operation'>
	| anEnvironment aTarget aPlan aSubscriber aSubmitter anOperation anAgain |
	anEnvironment := self environment.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	aPlan := self planOn: aTarget with: {GtLExampleSatisfiedAction new}.
	aSubscriber := GtLExampleBlockingSubscriber blockingAt: #started.
	anEnvironment subscribe: aSubscriber.
	aSubmitter := [ anEnvironment runner submit: aPlan ]
			forkAt: Processor activePriority - 1.
	self waitUntil: [ aSubscriber isBlocked ].
	GtLProcessTerminator terminate: aSubmitter.
	self waitUntil: [ aSubmitter isTerminated ].
	anOperation := anEnvironment runner operationAt: aPlan id.
	self
		assert: anOperation notNil
		description: 'the admitted plan left the ledger'.
	self waitUntil: [ anEnvironment runner holders isEmpty ].
	self assert: anOperation state equals: #abandoned.
	self assert: (aTarget journal operationAt: aPlan id) state equals: #abandoned.
	anAgain := anEnvironment runner submit: aPlan.
	self assert: anAgain isRefused.
	self assert: (anAgain reason includesSubstring: 'already submitted').
	^ anOperation
]

{ #category : 'examples - curtail' }
GtLOperationCancelExamples >> aSubmitterTerminatedBeforeTheStartedBytesLeavesNoOrphanEnd [
	"The submitter is terminated after the begun mark and before the started line's bytes. The end writes the started line again first, so a reader finds the operation whole, abandoned with the reason that its started line may not have been written."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.1 a submitter terminated before the started bytes leaves no orphan end'>
	| anEnvironment aTarget aJournal aPlan aSubmitter anOperation aReader |
	anEnvironment := self forkingEnvironment.
	aTarget := self faultyTarget: 'gt-1' in: anEnvironment.
	aJournal := aTarget journal.
	aPlan := self plan: {'settings' -> #(#('a' 'v0' 'v1'))} on: aTarget.
	aTarget ensureRestored.
	aJournal hold: #write in: nil.
	aSubmitter := self fork: [ anEnvironment runner submit: aPlan ] at: 30.
	aSubmitter resume.
	self waitUntil: [ aJournal isHolding ].
	anOperation := anEnvironment runner operationAt: aPlan id.
	self assert: anOperation hasBegunStartedLine.
	GtLProcessTerminator terminate: aSubmitter.
	self waitUntil: [ aSubmitter isTerminated and: [ anOperation isEnded ] ].
	self waitUntil: [ (anEnvironment runner holderOf: aTarget id) isNil ].
	aReader := GtLJournal file: aJournal file.
	self assert: (aReader operationAt: anOperation id) state equals: #abandoned.
	self
		assert: (aReader readProblems
				select: [ :each | each includesSubstring: 'no started line' ]) isEmpty.
	self
		assert: anOperation reason
		equals: 'its started line may not have been written: the submitting process was terminated'.
	^ aReader
]

{ #category : 'examples - admission' }
GtLOperationCancelExamples >> aSubmitterTerminatedInTheRotationLeavesNoLine [
	"The begun mark is set after the rotation, right before the bytes, so a submitter terminated inside the rotation rolls the operation back and leaves no line (no orphan ended line)."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.1 a submitter terminated in the rotation leaves no line'>
	| anEnvironment aTarget aJournal aPlan aSubmitter aReader |
	anEnvironment := self forkingEnvironment.
	aTarget := self faultyTarget: 'gt-1' in: anEnvironment.
	aJournal := aTarget journal.
	aPlan := self plan: {'settings' -> #(#('a' 'v0' 'v1'))} on: aTarget.
	aJournal hold: #rotate in: nil.
	aSubmitter := self fork: [ anEnvironment runner submit: aPlan ] at: 30.
	aSubmitter resume.
	self waitUntil: [ aJournal isHolding ].
	GtLProcessTerminator terminate: aSubmitter.
	self waitUntil: [ aSubmitter isTerminated and: [ aJournal isHolding not ] ].
	self assert: (anEnvironment runner operationAt: aPlan id) isNil.
	aReader := GtLJournal file: aJournal file.
	self assert: aReader operations isEmpty.
	self assert: aReader readProblems isEmpty.
	self assert: anEnvironment runner holders isEmpty.
	^ aReader
]

{ #category : 'examples - admission' }
GtLOperationCancelExamples >> aSubmitterTerminatedRightAfterTheStartedBytesEndsItOnce [
	"The started event is in the operation's events before its bytes reach the file, so a submitter terminated right after the bytes ends the operation with an ended line numbered after the started one: one group, no split id."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.1 a submitter terminated right after the started bytes ends it once'>
	| anEnvironment aTarget aJournal aPlan aSubmitter anOperation aReader |
	anEnvironment := self forkingEnvironment.
	aTarget := self faultyTarget: 'gt-1' in: anEnvironment.
	aJournal := aTarget journal.
	aPlan := self plan: {'settings' -> #(#('a' 'v0' 'v1'))} on: aTarget.
	aJournal hold: #afterStarted in: nil.
	aSubmitter := self fork: [ anEnvironment runner submit: aPlan ] at: 30.
	aSubmitter resume.
	self waitUntil: [ aJournal isHolding ].
	anOperation := anEnvironment runner operationAt: aPlan id.
	self assert: anOperation hasBegunStartedLine.
	GtLProcessTerminator terminate: aSubmitter.
	self waitForTheEndOf: anOperation.
	self assert: anOperation state equals: #abandoned.
	self
		assert: (anOperation events detect: [ :each | each name = #ended ]) sequence
		equals: 2.
	aReader := GtLJournal file: aJournal file.
	self assert: aReader readProblems isEmpty.
	self assert: (aReader operationAt: aPlan id) state equals: #abandoned.
	self assert: (self value: 'a' on: anEnvironment host) isNil.
	^ anOperation
]

{ #category : 'examples - terminate' }
GtLOperationCancelExamples >> aTerminateThatFailsBeforeItIsSentLeavesTheProcessToALaterOne [
	"A call of the guard that fails before it sends terminate (here its check of the process signals) gives up its claim, so a later call terminates the process. A claim left behind made every later call answer false: the process was never terminated."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-7 a terminate that fails before it is sent leaves the process to a later one'>
	| aRecorder aProcess aProxy aPriority aFailure anAnswer |
	aRecorder := GtLExampleErrorRecorder new.
	aProcess := [ Semaphore new waitTimeoutMilliseconds: 3000 ] newProcess.
	aProcess
		priority: 20;
		name: 'GtLOperationExampleFixtures terminated';
		errorHandler: aRecorder.
	aProcess resume.
	aProxy := GtLExampleProcessProxy
			process: aProcess
			hook: [ self error: 'the check of the process failed' ].
	aPriority := Processor activePriority.
	aFailure := [ GtLProcessTerminator terminate: aProxy.
		nil ] on: Error do: [ :anError | anError return: anError messageText ].
	anAnswer := GtLProcessTerminator terminate: aProxy.
	self assert: aFailure equals: 'the check of the process failed'.
	self assert: anAnswer.
	self assert: aProcess isTerminated.
	self assert: Processor activePriority equals: aPriority.
	self assert: aRecorder errors isEmpty.
	^ aProcess
]

{ #category : 'examples' }
GtLOperationCancelExamples >> aTerminatedOperationWhoseWaitForItsChildrenFailsStillSettlesItsEnd [
	"Terminated, an operation ends abandoned and runs the rest of its end in a process of its own: when its wait for its children fails there, it still runs its end actions, releases its target and settles its end, and the failed wait is one of its problems."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-7 a terminated operation ends abandoned releases and keeps its undo'>
	| anEnvironment aTarget aGate anOperation theEnds |
	anEnvironment := self forkingEnvironment.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	aGate := self gate.
	anOperation := GtLExampleFailingWaitOperation
			plan: (self plan: {'gate' -> aGate} on: aTarget)
			target: aTarget
			environment: anEnvironment.
	theEnds := OrderedCollection new.
	anOperation addEndAction: [ :anEnded | theEnds add: anEnded ].
	anEnvironment runner submitOperation: anOperation confirmed: nil.
	self waitUntil: [ (anOperation stepRuns at: 1) state = #running ].
	anOperation terminate.
	self waitForTheEndOf: anOperation.
	self assert: anOperation state equals: #abandoned.
	self assert: theEnds size equals: 1.
	self assert: (anEnvironment runner holderOf: aTarget id) isNil.
	self
		assert: anOperation problems asArray
		equals: #('its wait for its children failed: the wait for the children failed').
	GtLExampleGateAction open: aGate.
	^ anOperation
]

{ #category : 'examples - curtail' }
GtLOperationCancelExamples >> aTornStartedLineIsWrittenAgainBeforeItsEnd [
	"Half the started line reaches the file, then the disk fails. The operation is never rolled back (the journal may hold the line); its end writes the started line again first, with the true reason, so a reader finds it whole."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.1 a torn started line is written again before its end'>
	| anEnvironment aTarget anOperation aReader |
	anEnvironment := self environment.
	aTarget := self faultyTarget: 'gt-1' in: anEnvironment.
	aTarget ensureRestored.
	aTarget journal tear: 'started'.
	anOperation := anEnvironment runner
			submit: (self plan: {'settings' -> #(#('a' 'v0' 'v1'))} on: aTarget).
	self waitForTheEndOf: anOperation.
	self
		assert: (anOperation reason beginsWith: 'its started line may not have been written: ').
	self
		assert: (anOperation reason includesSubstring: 'disk full after half the line').
	self assert: (self value: 'a' on: anEnvironment host) isNil.
	aReader := GtLJournal file: aTarget journal file.
	self assert: (aReader operationAt: anOperation id) state equals: #abandoned.
	self
		assert: (aReader readProblems
				select: [ :each | each includesSubstring: 'no started line' ]) isEmpty.
	^ aReader
]

{ #category : 'examples - terminate' }
GtLOperationCancelExamples >> anAbandonedOperationStopsWhatItStillOwnsAtItsEnd [
	"A terminated operation ends abandoned with its undo pending, but its end does not leave its processes behind: what it still owns gets TERM, then KILL after the terminate timeout (GtLOwnedProcesses>>#stopRemaining), here a build that ignores TERM."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-7 an operation that did not end done stops at its end what it still owns'>
	| anEnvironment aTarget aRoot anOperation |
	anEnvironment := self environment
			scheduler: GtLForkingScheduler new;
			terminateTimeout: 0 seconds;
			yourself.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	anOperation := anEnvironment runner
			submit: (self
					planOn: aTarget
					with: {GtLBlockAction
								label: 'Build'
								do: [ :aStep | 
									aRoot := (aStep
											own: (aStep spawn: (GtLCommand executable: 'build' arguments: #())))
											pollsAfterTerm: nil;
											yourself.
									aStep
										waitFor: 'build to end'
										until: [ (aStep host isAlive: aRoot) not ]
										timeout: 10 seconds ]}).
	self waitUntil: [ aRoot notNil ].
	self assert: anOperation terminate.
	self waitForTheEndOf: anOperation.
	self assert: anOperation state equals: #abandoned.
	self assert: aRoot gotTerm.
	self assert: (aRoot signals includes: 'KILL').
	self deny: aRoot isRunning.
	self assert: anOperation ownedProcesses processes isEmpty.
	self assert: anOperation pendingUndo actions notEmpty.
	^ anOperation
]

{ #category : 'examples - end' }
GtLOperationCancelExamples >> anEndRunsItsEndActionsWhenItsProcessesCannotBeStopped [
	"A failed operation stops at its end what it still owns. When that stop fails, here because no read can tell whether the build still lives, it is a problem of the operation, the build stays owned, and the end actions still run."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-7 an operation that did not end done stops at its end what it still owns'>
	| anEnvironment aTarget aRoot anOperation theEnds |
	anEnvironment := self environment
			terminateTimeout: 0 seconds;
			yourself.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	theEnds := OrderedCollection new.
	anOperation := GtLOperation
			plan: (self
					planOn: aTarget
					with: {GtLBlockAction
								label: 'Build'
								do: [ :aStep | 
									aRoot := aStep
											own: (aStep spawn: (GtLCommand executable: 'build' arguments: #())).
									aRoot failLivenessReads: 1000.
									self error: 'the build broke' ]})
			target: aTarget
			environment: anEnvironment.
	anOperation addEndAction: [ :anEnded | theEnds add: anEnded ].
	anEnvironment runner submitOperation: anOperation confirmed: nil.
	self assert: anOperation state equals: #failed.
	self assert: theEnds size equals: 1.
	self assert: (anOperation ownedProcesses owns: aRoot).
	self
		assert: (anOperation problems anySatisfy: [ :each | each beginsWith: 'could not stop ' ]).
	self
		assert: (anOperation problems
				anySatisfy: [ :each | each beginsWith: 'owned processes still alive: ' ]).
	^ anOperation
]

{ #category : 'examples - end' }
GtLOperationCancelExamples >> anErrorThatEscapesItsRunEndsTheOperationOnceWithItsCause [
	"An error that escapes an operation's run, outside the handlers of its steps, ends it failed under the forking scheduler, once: one end line, its end actions once, and as its reason the error's description when its text cannot be read. Nothing reaches the bottom of its process."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.7 an error that escapes an operation''s run ends it failed once, with its cause'>
	| aScheduler anEnvironment aTarget anOperation theEnds |
	aScheduler := GtLErrorRecordingScheduler new.
	anEnvironment := self environment
			scheduler: aScheduler;
			yourself.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	anOperation := GtLExampleEscapingErrorOperation
			plan: (self planOn: aTarget with: {GtLExampleSatisfiedAction new})
			target: aTarget
			environment: anEnvironment.
	theEnds := OrderedCollection new.
	anOperation addEndAction: [ :anEnded | theEnds add: anEnded ].
	anEnvironment runner submitOperation: anOperation confirmed: nil.
	self waitForTheEndOf: anOperation.
	self
		waitUntil: [ anOperation process notNil and: [ anOperation process isTerminated ] ].
	self assert: anOperation state equals: #failed.
	self assert: anOperation reason equals: 'an error whose text cannot be read'.
	self assert: theEnds size equals: 1.
	self
		assert: (anOperation events count: [ :each | each name = #ended ])
		equals: 1.
	self assert: aScheduler errorRecorder errors isEmpty.
	^ anOperation
]

{ #category : 'examples' }
GtLOperationCancelExamples >> anErrorThatEscapesItsRunUnderTheInlineSchedulerEndsTheOperationFailedWithItsCause [
	"Under the inline scheduler too, an error that escapes an operation's run ends it failed with its cause, once, and does not reach its submitter: the submit answers the ended operation."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.7 an error that escapes an operation''s run ends it failed once, with its cause'>
	| anEnvironment aTarget anOperation theEnds anAnswer |
	anEnvironment := self environment
			scheduler: GtLInlineScheduler new;
			yourself.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	anOperation := GtLExampleEscapingErrorOperation
			plan: (self planOn: aTarget with: {GtLExampleSatisfiedAction new})
			target: aTarget
			environment: anEnvironment.
	theEnds := OrderedCollection new.
	anOperation addEndAction: [ :anEnded | theEnds add: anEnded ].
	anAnswer := anEnvironment runner submitOperation: anOperation confirmed: nil.
	self assert: anAnswer == anOperation.
	self assert: anOperation isEndSettled.
	self assert: anOperation state equals: #failed.
	self assert: anOperation reason equals: 'an error whose text cannot be read'.
	self assert: theEnds size equals: 1.
	self
		assert: (anOperation events count: [ :each | each name = #ended ])
		equals: 1.
	^ anOperation
]

{ #category : 'examples - terminate' }
GtLOperationCancelExamples >> anOperationIsTerminatedOnceAlsoDuringItsUnwind [
	"A second terminate of a process that is terminating resumes it later in Process>>endProcess, whose return signals 'computation has been terminated' at the bottom of the process, and a headless image quits. An operation's terminate does nothing while its process unwinds (here held in its end, by a subscriber of its ended line) or after it ended, so the operation ends once, abandoned, and no error reaches the bottom of its process."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-7 an operation is terminated once also during its unwind'>
	| anEnvironment aRecorder aTarget aSubscriber aGate anOperation aProcess theAnswers aFirst |
	anEnvironment := self forkingEnvironment.
	aRecorder := GtLExampleErrorRecorder new.
	anEnvironment
		scheduler: (GtLErrorRecordingScheduler new
				errorRecorder: aRecorder;
				yourself).
	aTarget := self installation: 'gt-1' in: anEnvironment.
	aSubscriber := GtLExampleBlockingSubscriber blockingAt: #ended.
	anEnvironment subscribe: aSubscriber.
	aGate := self gate.
	anOperation := anEnvironment runner
			submit: (self plan: {'gate' -> aGate} on: aTarget).
	self waitUntil: [ (anOperation stepRuns at: 1) state = #running ].
	aProcess := anOperation process.
	theAnswers := OrderedCollection new.
	aFirst := self fork: [ theAnswers add: anOperation terminate ] at: 30.
	aFirst resume.
	self waitUntil: [ aSubscriber isBlocked ].
	self assert: aProcess isTerminating.
	theAnswers add: anOperation terminate.
	aSubscriber release.
	self waitUntil: [ aFirst isTerminated and: [ anOperation isEnded ] ].
	theAnswers add: anOperation terminate.
	self assert: theAnswers asArray equals: #(false true false).
	self assert: anOperation state equals: #abandoned.
	self
		assert: (anOperation events select: [ :each | each name = #ended ]) size
		equals: 1.
	self assert: aProcess isTerminated.
	self assert: aRecorder errors isEmpty.
	GtLExampleGateAction open: aGate.
	^ anOperation
]

{ #category : 'examples - terminate' }
GtLOperationCancelExamples >> anOperationTerminatedRightAfterALineEndsWithTheNextNumber [
	"A finding of the checker's chaos terminate (I5, with the reader's problem 'line n is repeated or out of order: skipped'): an operation terminated after a line's bytes reached the file and before the event was in its events numbered its end like that line, so a reader skipped the end and read the operation interrupted. Each event is now in the events right before its bytes, as the started one is."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-7 an operation terminated right after a line ends with the next number'>
	| anEnvironment aTarget aJournal anOperation aStarted anEnded aReader |
	anEnvironment := self forkingEnvironment.
	anEnvironment scheduler: GtLErrorRecordingScheduler new.
	aTarget := self faultyTarget: 'gt-1' in: anEnvironment.
	aJournal := aTarget journal.
	aJournal hold: #'after:stepStarted' in: nil.
	anOperation := anEnvironment runner
			submit: (self plan: {'settings' -> #(#('a' 'v0' 'v1'))} on: aTarget).
	self waitUntil: [ aJournal isHolding ].
	self assert: anOperation terminate.
	self waitForTheEndOf: anOperation.
	aStarted := anOperation events detect: [ :each | each name = #stepStarted ].
	anEnded := anOperation events detect: [ :each | each name = #ended ].
	self assert: anEnded sequence equals: aStarted sequence + 1.
	aReader := GtLJournal file: aJournal file.
	self assert: aReader readProblems isEmpty.
	self assert: (aReader operationAt: anOperation id) state equals: #abandoned.
	self assert: (self value: 'a' on: anEnvironment host) isNil.
	^ anOperation
]

{ #category : 'examples' }
GtLOperationCancelExamples >> terminatingAnOperationDoesNotWaitForItsEnd [
	"A process terminated from another one runs its unwind while the terminating process waits; so the end line is written there, and the waits, the end actions, the release and the tell run in a process of their own. The operation holds its resources until they ran."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-7 terminating an operation does not wait for its end'>
	| anEnvironment aTarget anOperation theEndAction isTerminated |
	anEnvironment := self forkingEnvironment.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	anOperation := anEnvironment runner submit: (self planOn: aTarget with: {GtLExampleGateAction gate: self gate}).
	self waitUntil: [ anOperation stepRuns first state = #running ].
	theEndAction := Semaphore new.
	anOperation addEndAction: [ :anEnded | theEndAction waitTimeoutMilliseconds: 3000 ].
	isTerminated := Semaphore new.
	[ [ anOperation terminate ] on: Error do: [ :anError | anError return: nil ].
	isTerminated signal ] forkAt: Processor activePriority named: 'a second terminator'.
	self assert: (isTerminated waitTimeoutMilliseconds: 1000) not description: 'the terminating process waited for the end actions'.
	self assert: anOperation state equals: #abandoned.
	self deny: anEnvironment runner holders isEmpty.
	theEndAction signal.
	self waitUntil: [ anEnvironment runner holders isEmpty ].
	^ anOperation
]

{ #category : 'examples - admission' }
GtLOperationCancelExamples >> terminatingTheSubmitterDuringAdmissionRollsItBack [
	"The started line is written in the runner's lock: the policy blocks on its first read, the one of that write, and the submitter is terminated there."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.1 terminating the submitter during admission rolls it back'>
	| anEnvironment aTarget aPlan aGate aReads isBlocked aSubmitter anOperation |
	anEnvironment := self environment.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	aPlan := self planOn: aTarget with: {GtLExampleSatisfiedAction new}.
	aGate := Semaphore new.
	aReads := 0.
	isBlocked := false.
	aTarget journal
		writePolicy: [ aReads := aReads + 1.
			aReads = 1
				ifTrue: [ isBlocked := true.
					aGate wait ].
			nil ].
	aSubmitter := [ anEnvironment runner submit: aPlan ]
			forkAt: Processor activePriority - 1.
	self waitUntil: [ isBlocked ].
	GtLProcessTerminator terminate: aSubmitter.
	self waitUntil: [ aSubmitter isTerminated ].
	self assert: anEnvironment runner holders isEmpty.
	self assert: (anEnvironment runner operationAt: aPlan id) isNil.
	self deny: aTarget journal file exists.
	aTarget journal writePolicy: [ nil ].
	anOperation := anEnvironment runner submit: aPlan.
	self assert: anOperation isDone.
	^ anOperation
]

{ #category : 'examples' }
GtLOperationCancelExamples >> theOwnedProcessesAreOneListThatSeveralProcessesChange [
	"The processes an operation owns are one list, guarded by a mutex (GtLOwnedProcesses): its steps own and release in the operation's process, a probe releases one that ended, a cancel or the end goes through them in processes of their own. A reader gets a copy, taken in the mutex, so a release after it changes nothing the reader goes through; owners in several processes at once leave one list of what they still own."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-7 an operation that did not end done stops at its end what it still owns'>
	| anEnvironment aTarget anOperation theOwned theProcesses aCopy theDone |
	anEnvironment := self environment.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	anOperation := GtLOperation
			plan: (self planOn: aTarget with: {GtLExampleSatisfiedAction new})
			target: aTarget
			environment: anEnvironment.
	theOwned := anOperation ownedProcesses.
	theProcesses := (1 to: 30)
			collect: [ :each | GtLProcessIdentity pid: 1000 + each startTime: 'Mon 09:00' ].
	theOwned own: theProcesses first.
	aCopy := theOwned processes.
	theOwned disown: theProcesses first.
	self assert: aCopy asArray equals: {theProcesses first}.
	self assert: theOwned processes isEmpty.
	theDone := Semaphore new.
	(theProcesses groupsOf: 10)
		do: [ :theGroup | 
			[ theGroup
				do: [ :each | 
					theOwned own: each.
					Processor yield ].
			theGroup allButFirst
				do: [ :each | 
					theOwned disown: each.
					Processor yield ].
			theDone signal ] forkAt: Processor activePriority + 1 ].
	3 timesRepeat: [ theDone wait ].
	self
		assert: (theOwned processes collect: [ :each | each pid ]) asSet
		equals: #(1001 1011 1021) asSet.
	^ theOwned
]

{ #category : 'examples - terminate' }
GtLOperationCancelExamples >> twoTerminatorsSendOneTerminate [
	"A terminator of higher priority preempts another right between its check and its terminate. The test-and-set lets only the first send terminate, so the process is never terminated while it terminates."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-7 two terminators send one terminate'>
	| aRecorder aProcess aProxy aWake theAnswers aFirst aSecond |
	aRecorder := GtLExampleErrorRecorder new.
	aProcess := [ [ (Delay forMilliseconds: 300) wait ]
			ensure: [ (Delay forMilliseconds: 5) wait ] ] newProcess.
	aProcess
		priority: 20;
		name: 'GtLOperationExampleFixtures terminated';
		errorHandler: aRecorder.
	aProcess resume.
	aWake := Semaphore new.
	theAnswers := OrderedCollection new.
	aProxy := GtLExampleProcessProxy process: aProcess hook: [ aWake signal ].
	aSecond := self
			fork: [ aWake wait.
				theAnswers add: (GtLProcessTerminator terminate: aProxy) ]
			at: 40.
	aSecond resume.
	aFirst := self
			fork: [ theAnswers add: (GtLProcessTerminator terminate: aProxy) ]
			at: 25.
	aFirst resume.
	self
		waitUntil: [ aFirst isTerminated
				and: [ aSecond isTerminated and: [ aProcess isTerminated ] ] ].
	self assert: (theAnswers select: [ :each | each = true ]) size equals: 1.
	self assert: aRecorder errors isEmpty.
	^ theAnswers
]
