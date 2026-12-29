"
I test the repairs of an operation that did not end done: Undo, Plan again, Retry and Accept as is.

They cover:
- Undo runs every pending undo, newest first, and an impossible one does not stop the others ({{gtMethod:GtLOperationRepairExamples>>#anUndoRunsEveryUndoAndAcceptAsIsEndsWhatIsLeft}})
- a failed Undo records no undo of its own, so the next Undo runs only what is left ({{gtMethod:GtLOperationRepairExamples>>#aFailedUndoRecordsNoUndoOfItsOwn}})
- Plan again plans the kind again and undoes its own failed steps; Accept as is ends what is left; Retry, a new plan of the kind, repairs the last interrupted operation of that kind while it can
- repairs are exclusive: once one repaired an operation the others are refused, a repair never names a repair, and a repair names an operation of its own target ({{gtMethod:GtLOperationRepairExamples>>#aRepairNamesAnOperationThatIsNotARepair}})
- the Undo of an operation that journals in its parent's journal journals there too
- owned processes: a long command that ended before a cut is no undo after it, and a process that ignores TERM gets KILL

{{gtExample:GtLOperationRepairExamples>>#anUndoRunsEveryUndoAndAcceptAsIsEndsWhatIsLeft|codeExpanded=false|previewExpanded=true|previewHeight=250}}
"
Class {
	#name : 'GtLOperationRepairExamples',
	#superclass : 'GtLOperationExampleFixtures',
	#category : 'Gt4Llm-Operations-Examples-Running',
	#package : 'Gt4Llm-Operations-Examples',
	#tag : 'Running'
}

{ #category : 'examples - repairs' }
GtLOperationRepairExamples >> aCancelledPlanAgainWhoseProcessIgnoresTermGetsKill [
	"A Plan again owns a process that ignores TERM; it is cancelled, so its undo TERMs the process, waits, and KILLs it."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.2 a cancelled plan again whose process ignores term gets kill'>
	| anEnvironment aTarget aGate anOperation aPlanAgain aProcess |
	anEnvironment := self forkingEnvironment.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	aGate := self gate.
	anOperation := anEnvironment runner
			submit: (self
					plan: {'spawnWhenOpen'
								-> {aGate.
										'installer'.
										nil}.
							'failUntilOpen' -> aGate}
					on: aTarget).
	self waitForTheEndOf: anOperation.
	self assert: anOperation state equals: #failed.
	GtLExampleGateAction open: aGate.
	aPlanAgain := anEnvironment runner submit: (anOperation planAgainOn: aTarget).
	self waitUntil: [ aPlanAgain ownedProcesses processes notEmpty ].
	aProcess := aPlanAgain ownedProcesses processes first.
	aPlanAgain cancel.
	self assert: aProcess gotTerm.
	self waitForTheEndOf: aPlanAgain.
	self assert: aPlanAgain isRepair.
	self assert: aPlanAgain state equals: #cancelled.
	self assert: (aProcess signals includes: 'KILL').
	self
		assert: ((aPlanAgain events detect: [ :each | each name = #undoEnded ]) data
				at: 'message')
		equals: 'KILLed pid ' , aProcess pid printString , ' after the timeout'.
	^ aPlanAgain
]

{ #category : 'examples' }
GtLOperationRepairExamples >> aFailedPlanAgainUndoesItsOwnSteps [
	"A repair undoes its own uncommitted steps like any operation. The Create-like operation failed and undid s; its Plan again sets s and fails too, so it undoes s itself and nothing is left pending."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.2 a failed plan again undoes its own steps'>
	| anEnvironment aTarget aRunner aGate anOperation aPlanAgain |
	anEnvironment := self environment.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	aRunner := anEnvironment runner.
	aGate := self gate.
	anOperation := aRunner
			submit: (self
					plan: {'settings' -> #(#('s' 'v0' 'v1')).
							'failUntilOpen' -> aGate}
					on: aTarget).
	self assert: anOperation state equals: #failed.
	self assert: (self value: 's' on: anEnvironment host) equals: 'v0'.
	aPlanAgain := aRunner submit: (anOperation planAgainOn: aTarget).
	self assert: aPlanAgain state equals: #failed.
	self assert: aPlanAgain isRepair.
	self
		assert: ((aPlanAgain events select: [ :each | each name = #undoEnded ])
				collect: [ :each | each data at: 'state' ]) asArray
		equals: #(#done).
	self assert: (self value: 's' on: anEnvironment host) equals: 'v0'.
	self assert: anOperation pendingUndo actions isEmpty.
	^ aPlanAgain
]

{ #category : 'examples' }
GtLOperationRepairExamples >> aFailedUndoRecordsNoUndoOfItsOwn [
	"An Undo records no undo, so after a failed Undo only what it did not run stays pending, and the next Undo never sets a back to v1."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.2 a failed undo records no undo of its own'>
	| anEnvironment aTarget aRunner aHost anOperation aFirstUndo aSecondUndo |
	anEnvironment := self environment.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	aRunner := anEnvironment runner.
	aHost := anEnvironment host.
	self
		block: 'a'
		to: 'v0'
		on: aHost.
	self
		block: 'b'
		to: 'v0'
		on: aHost.
	anOperation := aRunner
			submit: (self
					plan: {'settings' -> #(#('a' 'v0' 'v1') #('b' 'v0' 'v1')).
							'fail' -> 'the image did not start'}
					on: aTarget).
	self assert: anOperation state equals: #failed.
	self
		assert: (self labelsOf: anOperation pendingUndo actions)
		equals: #('Set a to v0' 'Set b to v0').
	self
		unblock: 'a'
		to: 'v0'
		on: aHost.
	aFirstUndo := aRunner submit: (anOperation planUndoOn: aTarget).
	self assert: aFirstUndo state equals: #failed.
	self
		assert: (aFirstUndo events noneSatisfy: [ :each | each name = #undoRecorded ]).
	self
		assert: (self labelsOf: anOperation pendingUndo actions)
		equals: #('Set b to v0').
	self
		unblock: 'b'
		to: 'v0'
		on: aHost.
	aSecondUndo := aRunner submit: (anOperation planUndoOn: aTarget).
	self assert: aSecondUndo isDone.
	self
		assert: (aSecondUndo stepRuns collect: [ :each | each label ]) asArray
		equals: #('Undo: Set b to v0').
	self assert: (self value: 'a' on: aHost) equals: 'v0'.
	self assert: (self value: 'b' on: aHost) equals: 'v0'.
	self assert: anOperation repairedBy equals: aSecondUndo.
	^ aSecondUndo
]

{ #category : 'examples' }
GtLOperationRepairExamples >> aLongCommandThatEndedAfterACutIsNoUndo [
	"The image is cut while the long command runs: its VM is gone, so nothing signals the command (keepOwnedProcesses) and no line says it ended. It is cut once the undo that stops the command is in the journal (GtLOperation>>#own:from:leaving: owns the process first, then journals its undo). Read back, the stop of the command is pending; once the command ended by itself, an Undo would only skip that stop."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.2 an operation cut while its long command ran (an unpack), whose command then ended by itself, offers no Undo: read back, its only pending undo stops a process that is gone, so its Undo is refused because nothing is left to undo, instead of reporting done for a stop that is skipped'>
	| aFirst aGate aTarget anExit anOperation aSecond aRestarted aReadBack aStop anUndo aLiveUndo |
	aFirst := self environment
			scheduler: GtLForkingScheduler new;
			yourself.
	aGate := Semaphore new.
	aTarget := self installation: 'gt-1' in: aFirst.
	anExit := GtLLocation root: 'logs' path: 'gt-1.unpack-exit'.
	anOperation := aFirst runner
			submit: (self
					planOn: aTarget
					with: {GtLBlockAction
								label: 'Unpack'
								do: [ :aStep | 
									aStep
										runLong: (GtLCommand
												executable: '/usr/bin/ditto'
												arguments: #('-x' '-k' 'gt.zip' 'gt-1'))
										exitCodeFile: anExit
										processFile: nil
										leaving: #()
										timeout: 5 seconds
										progress: [ aGate wait ] ]}).
	self
		waitUntil: [ aTarget journal events
				anySatisfy: [ :each | each operationId = anOperation id and: [ each name = #undoRecorded ] ] ].
	aTarget journal writePolicy: [ 'this image is gone' ].
	anOperation keepOwnedProcesses.
	anOperation terminate.
	self waitForTheEndOf: anOperation.
	aSecond := self exampleEnvironmentOn: aFirst host vmSession: 'vm2'.
	aSecond noteLeaseHolder: 'vm2'.
	aRestarted := self installation: 'gt-1' in: aSecond.
	aReadBack := aRestarted journal operationAt: anOperation id.
	aStop := aReadBack pendingUndo actions first value.
	self
		assert: (aReadBack pendingUndo actions collect: [ :each | each value stopsProcessTree ])
				asArray
		equals: #(true).
	self assert: (aLiveUndo := aReadBack planUndoOn: aRestarted) refusal isNil.
	aFirst host processes basicSignal: 'KILL' pid: aStop pid.
	anUndo := aReadBack planUndoOn: aRestarted.
	self
		assert: anUndo refusal
		equals: 'nothing of ' , aReadBack label
				, ' is left to undo: the processes its undo would stop have ended'.
	^ aReadBack
]

{ #category : 'examples - repair' }
GtLOperationRepairExamples >> aLongCommandThatEndedIsNoUndoAfterACut [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.2 a long command that ended by itself (an unpack) is no undo of its operation: read back after the image was cut in a later step, the operation has nothing pending, and its Undo is refused because nothing is left to undo, instead of reporting done for a stop of a process that is gone'>
	| aFirst aGate aTarget anExit anOperation aSecond aRestarted aReadBack anUndo |
	aFirst := self environment
			scheduler: GtLForkingScheduler new;
			yourself.
	aGate := Semaphore new.
	aTarget := self installation: 'gt-1' in: aFirst.
	anExit := GtLLocation root: 'logs' path: 'gt-1.unpack-exit'.
	anOperation := aFirst runner
			submit: (self
					planOn: aTarget
					with: {GtLBlockAction
								label: 'Unpack'
								do: [ :aStep | 
									aStep
										runLong: (GtLCommand
												executable: '/usr/bin/ditto'
												arguments: #('-x' '-k' 'gt.zip' 'gt-1'))
										exitCodeFile: anExit
										processFile: nil
										leaving: #()
										timeout: 5 seconds
										progress: [ (aStep host fileAt: anExit)
												writeStreamDo: [ :aStream | aStream nextPutAll: '0' ] ] ].
							GtLBlockAction label: 'Start image' do: [ :aStep | aGate wait ]}).
	self
		waitUntil: [ anOperation events
				anySatisfy: [ :each | each name = #stepStarted and: [ each step = 2 ] ] ].
	aTarget journal writePolicy: [ 'this image is gone' ].
	anOperation terminate.
	self waitForTheEndOf: anOperation.
	aSecond := self exampleEnvironmentOn: aFirst host vmSession: 'vm2'.
	aSecond noteLeaseHolder: 'vm2'.
	aRestarted := self installation: 'gt-1' in: aSecond.
	aReadBack := aRestarted journal operationAt: anOperation id.
	self assert: aReadBack pendingUndo actions isEmpty.
	anUndo := aReadBack planUndoOn: aRestarted.
	self assert: anUndo refusal notNil.
	self assert: (anUndo refusal beginsWith: 'nothing of ').
	^ aReadBack
]

{ #category : 'examples' }
GtLOperationRepairExamples >> aPlanAgainWithoutAStepRunsLikeAnyPlan [
	"Plan again of an operation whose planner adds no step for its request is no facts problem: the plan without a step runs no undo and ends done."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.2 a plan again to which its planner adds no step runs like any plan'>
	| aTarget anOperation aPlan aPlanAgain |
	aTarget := self installation.
	anOperation := self failedChangeOf: #('x') on: aTarget.
	aPlan := anOperation planAgainOn: aTarget.
	self assert: aPlan runsUndo not.
	aPlanAgain := aTarget environment runner submit: aPlan.
	self assert: aPlanAgain reason isNil.
	self assert: aPlanAgain state equals: #done.
	self assert: aPlan steps isEmpty.
	^ aPlanAgain
]

{ #category : 'examples' }
GtLOperationRepairExamples >> aRepairNamesAnOperationThatIsNotARepair [
	"One repair relation. A repair of a repair (Plan again or Accept as is of the failed Undo) is refused and names the operation to repair; the operation is repaired again (here a second Undo, after the failed one); Plan again of an operation that ended done, or that was repaired, is refused."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.2 a repair names an operation that is not a repair'>
	| aTarget aRunner anOperation anUndo aRepair aDone |
	aTarget := self installation.
	aRunner := aTarget environment runner.
	anOperation := self failedChangeOf: #('settings') on: aTarget.
	anUndo := aRunner submit: (anOperation planUndoOn: aTarget).
	self assert: anUndo state equals: #failed.
	aTarget environment host deleteTree: (self blocker: 'settings').
	self
		assert: (anUndo planAgainOn: aTarget) refusal
		equals: anUndo label , ' is a repair: repair ' , anOperation label , ' instead'.
	self
		assert: (anUndo planAcceptAsIsOn: aTarget) refusal
		equals: anUndo label , ' is a repair: repair ' , anOperation label , ' instead'.
	aRepair := aRunner submit: (anOperation planUndoOn: aTarget).
	self assert: aRepair isDone.
	self assert: aRepair plan repairs equals: anOperation id.
	self assert: anOperation repairedBy id equals: aRepair id.
	self
		assert: (aRunner submit: (anOperation planAgainOn: aTarget)) reason
		equals: anOperation label , ' was repaired by ' , aRepair label , ' (' , aRepair id , ')'.
	aDone := aRunner submit: (self planOn: aTarget with: {GtLExampleSatisfiedAction new}).
	self
		assert: (aRunner submit: (aDone planAgainOn: aTarget)) reason
		equals: 'nothing of ' , aDone label , ' is left to repair: it ended done'.
	^ aRepair
]

{ #category : 'examples' }
GtLOperationRepairExamples >> aRepairPlannedOnAnotherTargetIsRefused [
	"A repair names an operation of its own target."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.2 a repair planned on another target is refused'>
	| aTarget anOther anOperation anUndo |
	aTarget := self installation.
	anOther := self installation: 'gt-2' in: aTarget environment.
	anOperation := self failedChangeOf: #('settings') on: aTarget.
	anUndo := anOperation planUndoOn: anOther.
	self
		assert: anUndo refusal
		equals: anOperation label
				, ' ran on installation:gt-1, not on installation:gt-2: repair it there'.
	self assert: (aTarget environment runner submit: anUndo) isRefused.
	self assert: anOperation pendingUndo actions size equals: 1.
	^ anUndo
]

{ #category : 'examples' }
GtLOperationRepairExamples >> aRetryRepairsAnInterruptedCreate [
	"A Create interrupted in vm1 (it lost the lease) is read back interrupted in vm2; Retry repairs it, so its Undo is refused."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.2 a retry repairs an interrupted create'>
	| aFirst aTarget aGate anOperation aSecond aRestarted aReadBack aRetry |
	aFirst := self forkingEnvironment.
	aTarget := self installation: 'gt-1' in: aFirst.
	aGate := self gate.
	anOperation := aFirst runner
			submit: (GtLExamplePlanner new
					planFor: (Dictionary new
							at: 'gate' put: aGate;
							yourself)
					on: aTarget).
	self waitUntil: [ anOperation stepRuns first state = #running ].
	aSecond := self secondImageOn: aFirst.
	aSecond noteLeaseHolder: 'vm2'.
	aRestarted := self installation: 'gt-1' in: aSecond.
	aFirst noteLeaseHolder: 'vm2'.
	self waitForTheEndOf: anOperation.
	aReadBack := aRestarted journal operationAt: anOperation id.
	self assert: aReadBack state equals: #interrupted.
	GtLExampleGateAction open: aGate.
	aRetry := aSecond runner
			submit: (self planRetryOf: aReadBack plan request on: aRestarted).
	self assert: aRetry isDone description: [ aRetry summary ].
	self assert: aRetry plan repairs equals: anOperation id.
	self
		assert: (aSecond runner submit: (aReadBack planUndoOn: aRestarted)) reason
		equals: aReadBack label , ' was repaired by ' , aRetry label , ' (' , aRetry id , ')'.
	^ aRetry
]

{ #category : 'examples' }
GtLOperationRepairExamples >> aRetryRepairsTheCreateWhileItCan [
	"Retry repairs the last operation of the Create kind when a repair of it is admitted, so the Undo of that operation is refused; a second Retry repairs nothing (that operation is repaired) and is a plain operation, judged by its gate."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.2 a retry repairs the create while it can'>
	| aTarget aRunner anOperation aRetry |
	aTarget := self installation.
	aRunner := aTarget environment runner.
	anOperation := aRunner
			submit: (GtLExamplePlanner new
					planFor: (Dictionary new
							at: 'failUntilOpen' put: 'n6-' , UUID new asString;
							yourself)
					on: aTarget).
	self assert: anOperation state equals: #failed.
	GtLExampleGateAction open: (anOperation plan request at: 'failUntilOpen').
	aRetry := aRunner
			submit: (self planRetryOf: anOperation plan request on: aTarget).
	self assert: aRetry isDone.
	self assert: aRetry plan repairs equals: anOperation id.
	self assert: anOperation repairedBy id equals: aRetry id.
	self assert: (aRunner submit: (anOperation planUndoOn: aTarget)) isRefused.
	self
		assert: (self planRetryOf: anOperation plan request on: aTarget) repairs isNil.
	^ aRetry
]

{ #category : 'examples' }
GtLOperationRepairExamples >> anUndoOfACreateJournalsInTheParentAndRepairsIt [
	"The Undo of a parent-journaled Create journals in the parent journal (the session's folder may not exist), and the Create read back from the parent journal knows it was repaired."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.2 an undo of a create journals in the parent and repairs it'>
	| anEnvironment aWorkbench aTarget aPlan aCreate anUndo aReadBack |
	anEnvironment := self environment.
	aWorkbench := self workbenchTargetIn: anEnvironment.
	aTarget := GtLOperationTarget
			id: 'workSession:new-1'
			environment: anEnvironment
			journal: (GtLJournal
					file: (anEnvironment host
							fileAt: (GtLLocation root: 'sessions' path: 'new-1/logs/operations.jsonl')))
			factSource: GtLBlockFactSource new.
	aTarget parentJournal: aWorkbench journal.
	anEnvironment host writeJson: Dictionary new to: (self blocker: 'folder').
	aPlan := self
			planOn: aTarget
			with: {GtLExampleChangeAction name: 'folder' blocker: (self blocker: 'folder').
					GtLExampleFailAction reason: 'the image did not start'}.
	aPlan journalsInParent: true.
	aCreate := anEnvironment runner submit: aPlan.
	self assert: aCreate state equals: #failed.
	self assert: aCreate pendingUndo actions size equals: 1.
	anEnvironment host deleteTree: (self blocker: 'folder').
	anUndo := anEnvironment runner submit: (aCreate planUndoOn: aTarget).
	self assert: anUndo isDone.
	self assert: anUndo plan journalsInParent.
	self deny: aTarget journal file exists.
	aReadBack := aTarget operations detect: [ :each | each id = aCreate id ].
	self assert: aReadBack repairedBy id equals: anUndo id.
	self assert: aReadBack pendingUndo actions isEmpty.
	self
		assert: (anEnvironment runner submit: (aCreate planUndoOn: aTarget)) isRefused.
	^ aReadBack
]

{ #category : 'examples' }
GtLOperationRepairExamples >> anUndoRunsEveryUndoAndAcceptAsIsEndsWhatIsLeft [
	"An impossible undo does not stop the others; the Undo fails and names what failed; Accept as is of the operation then repairs it, and its Undo is refused."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.2 an undo runs every undo and accept as is ends what is left'>
	| aTarget aRunner anOperation anUndo anAccept |
	aTarget := self installation.
	aRunner := aTarget environment runner.
	anOperation := self failedChangeOf: #('settings' 'cache') on: aTarget.
	aTarget environment host deleteTree: (self blocker: 'settings').
	anUndo := aRunner submit: (anOperation planUndoOn: aTarget).
	self assert: anUndo states equals: #(#failed #done).
	self assert: anUndo state equals: #failed.
	self assert: anUndo reason equals: 'Undo: Restore cache failed: the rest ran'.
	self assert: anOperation repairedBy isNil.
	anAccept := aRunner submit: (anOperation planAcceptAsIsOn: aTarget).
	self assert: anAccept isDone.
	self assert: anAccept plan repairs equals: anOperation id.
	self assert: anOperation repairedBy id equals: anAccept id.
	self assert: anOperation pendingUndo actions isEmpty.
	self
		assert: (aRunner submit: (anOperation planUndoOn: aTarget)) reason
		equals: anOperation label , ' was repaired by ' , anAccept label , ' (' , anAccept id
				, ')'.
	^ anAccept
]

{ #category : 'examples' }
GtLOperationRepairExamples >> anUndoThatRanDoneIsNoLongerPending [
	"After a failed Undo, only what it did not run done stays pending, so the next Undo runs only that."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.2 an undo that ran done is no longer pending'>
	| aTarget aRunner anOperation anUndo aSecond |
	aTarget := self installation.
	aRunner := aTarget environment runner.
	anOperation := self failedChangeOf: #('settings' 'cache') on: aTarget.
	aTarget environment host deleteTree: (self blocker: 'settings').
	anUndo := aRunner submit: (anOperation planUndoOn: aTarget).
	self assert: anUndo states equals: #(#failed #done).
	self
		assert: (self labelsOf: anOperation pendingUndo actions)
		equals: #('Restore cache').
	aTarget environment host deleteTree: (self blocker: 'cache').
	aSecond := aRunner submit: (anOperation planUndoOn: aTarget).
	self assert: aSecond isDone.
	self
		assert: (aSecond stepRuns collect: [ :each | each label ]) asArray
		equals: #('Undo: Restore cache').
	self assert: anOperation repairedBy equals: aSecond.
	^ aSecond
]
