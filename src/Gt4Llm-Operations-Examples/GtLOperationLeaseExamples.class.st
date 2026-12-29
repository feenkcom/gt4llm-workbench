"
I test the lease: only the image that holds it runs operations and writes the journals, and an image that loses it stops at once.

They cover:
- only the lease holder writes, and taking the lease is not an operation ({{gtMethod:GtLOperationLeaseExamples>>#onlyTheLeaseHolderWritesAndTakingTheLeaseIsNotAnOperation}})
- a loss of the lease stops every operation of the image at once, without undo and without another line, whether another holder was noted or the lease file refused a write ({{gtMethod:GtLOperationLeaseExamples>>#aWriteRefusedByTheLeaseStopsTheOperationAtOnce}})
- the lease is asked before each undo, and an operation that lost it runs no end action or end hook and persists nothing
- after a takeover the new holder restores again, so it reads what the other image did, and its repairs act on that
- a plan is admitted only in the lease tenure it was made in: one shown before another image held the lease, or before the image restarted, is stale, and a plan made after the image took the lease again is admitted ({{gtMethod:GtLOperationLeaseExamples>>#aPlanShownBeforeAnotherImageHeldTheLeaseIsStale}})
- a new VM session (an image saved while an operation ran, started again) makes the operations of the last session inert without signalling their processes, and the runner keeps no ended operation of the last session

{{gtExample:GtLOperationLeaseExamples>>#aWriteRefusedByTheLeaseStopsTheOperationAtOnce|codeExpanded=false|previewExpanded=true|previewHeight=250}}
"
Class {
	#name : 'GtLOperationLeaseExamples',
	#superclass : 'GtLOperationExampleFixtures',
	#category : 'Gt4Llm-Operations-Examples-Running',
	#package : 'Gt4Llm-Operations-Examples',
	#tag : 'Running'
}

{ #category : 'examples - tenure' }
GtLOperationLeaseExamples >> aLeaseNotedAgainByItsHolderKeepsTheTenure [
	"The monitor notes the lease in each cycle: while this image holds it, and before it knows the holder, its tenure stays, so a plan shown between two notes is admitted."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.3 a plan made while this image held the lease without interruption is not stale by its tenure'>
	| anEnvironment aTarget aShown |
	anEnvironment := self
			exampleEnvironmentOn: (GtLFakeHost on: GtLHost macOS)
			vmSession: 'vm1'.
	anEnvironment register: GtLExamplePlanner new.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	aShown := self plan: Dictionary new on: aTarget.
	anEnvironment noteLeaseHolder: 'vm1'.
	anEnvironment noteLeaseHolder: 'vm1'.
	self assert: anEnvironment ids tenure equals: 'launcher-vm1-t1'.
	self assert: (anEnvironment runner submit: aShown) isDone.
	^ aShown
]

{ #category : 'examples - lease' }
GtLOperationLeaseExamples >> aLeaseNotedDuringAnUndoStopsTheUndosAfterIt [
	"The lease is asked before every undo. The monitor notes vm2 while the second undo runs: the first undo never runs in vm1, and vm2's Undo runs it once. The second may have run in vm1: this example hook has no check of its own (every undo of the production code has one), so it runs again."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-3 a lease noted during an undo stops the undos after it'>
	| anEnvironment aTarget anOperation aSecond aReadBack anUndo |
	anEnvironment := self environment.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	GtLExampleHookAction hook: 'd1-do' do: [ :aStep |  ].
	GtLExampleHookAction hook: 'd1-undo1' do: [ :aStep |  ].
	GtLExampleHookAction
		hook: 'd1-undo2'
		do: [ :aStep | anEnvironment noteLease: (GtLLeaseReading holder: 'vm2' stale: false) ].
	anOperation := anEnvironment runner
			submit: (self
					planOn: aTarget
					with: {self hook: 'd1-do' undo: 'd1-undo1'.
							self hook: 'd1-do' undo: 'd1-undo2'.
							GtLExampleFailAction reason: 'it fails at the end'}).
	self assert: anOperation state equals: #abandoned.
	self assert: (self countOf: 'd1-undo2') equals: 1.
	self assert: (self countOf: 'd1-undo1') equals: 0.
	aSecond := self secondLeaseHolderOn: anEnvironment.
	aReadBack := self readBackOf: anOperation in: aSecond.
	self assert: aReadBack state equals: #interrupted.
	self
		assert: ((self labelsOf: aReadBack pendingUndo actions) includes: 'Hook d1-undo1').
	anUndo := aSecond runner
			submit: (aReadBack planUndoOn: (aSecond targetAt: 'installation:gt-1')).
	self assert: anUndo state equals: #done.
	self assert: (self countOf: 'd1-undo1') equals: 1.
	self assert: (self countOf: 'd1-undo2') equals: 2.
	^ anUndo
]

{ #category : 'examples - lease' }
GtLOperationLeaseExamples >> aLineRefusedByTheLeaseStopsEveryOperationOfTheImage [
	"Any journal write refused because another image holds the lease stops this image's operations at once, not only the one whose line was refused."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-3 a line refused by the lease stops every operation of the image'>
	| anEnvironment aFirst aSecond aFirstGate aSecondGate anOperation anOther |
	anEnvironment := self forkingEnvironment.
	aFirst := self installation: 'gt-1' in: anEnvironment.
	aSecond := self installation: 'gt-3' in: anEnvironment.
	aFirstGate := self gate.
	aSecondGate := self gate.
	anOperation := anEnvironment runner
			submit: (self
					plan: {'gate' -> aFirstGate.
							'settings' -> #(#('a' 'v0' 'v1'))}
					on: aFirst).
	anOther := anEnvironment runner
			submit: (self
					plan: {'gate' -> aSecondGate.
							'installation' -> 'gt-3'.
							'settings' -> #(#('a' 'v0' 'v1'))}
					on: aSecond).
	self
		waitUntil: [ (anOperation stepRuns at: 1) state = #running
				and: [ (anOther stepRuns at: 1) state = #running ] ].
	aFirst journal writePolicy: [ 'vm2 holds the lease' ].
	GtLExampleGateAction open: aFirstGate.
	self waitForTheEndOf: anOperation.
	GtLExampleGateAction open: aSecondGate.
	self waitForTheEndOf: anOther.
	self assert: anOperation state equals: #abandoned.
	self assert: anOther state equals: #abandoned.
	self
		assert: (GtLExampleSettingAction
				valueIn: 'gt-3'
				key: 'a'
				on: anEnvironment host) isNil.
	^ anOther
]

{ #category : 'examples - inert' }
GtLOperationLeaseExamples >> aLossNotedAfterTheEndLineHoldsWhenTheLeaseCameBackBeforeTheEnd [
	"The monitor notes another holder right after the ended line, then this image again, before the end runs. The loss noted on the ended operation still makes it inert."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-3 a loss noted after the end line holds when the lease came back before the end'>
	| anEnvironment aTarget isHooked hasEndActionRun anOperation |
	anEnvironment := self environment.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	isHooked := false.
	hasEndActionRun := false.
	aTarget
		endHook: [ :anEnded :aSettle | 
			isHooked := true.
			aSettle value ].
	anEnvironment
		subscribe: (GtLExampleBlockingSubscriber
				at: #ended
				do: [ :anEnded :anEvent | 
					anEnvironment noteLease: (GtLLeaseReading holder: 'vm2' stale: false).
					anEnvironment noteLeaseHolder: anEnvironment ids vmSession ]).
	GtLExampleHookAction
		hook: 'l6-register'
		do: [ :aStep | aStep addEndAction: [ :anEnded | hasEndActionRun := true ] ].
	anOperation := anEnvironment runner
			submit: (self planOn: aTarget with: {self hook: 'l6-register' undo: nil}).
	self assert: anEnvironment holdsLease.
	self assert: anOperation state equals: #done.
	self deny: hasEndActionRun.
	self deny: isHooked.
	self assert: aTarget lastOutcome isNil.
	self assert: anOperation leaseLost equals: 'this image lost the lease to vm2'.
	^ anOperation
]

{ #category : 'examples - inert' }
GtLOperationLeaseExamples >> aLossNotedAfterTheEndLineRunsNoEndActionNoEndHookNoOutcome [
	"The monitor notes another holder right after the ended line (here a subscriber of #ended). Inertness is decided at the end too: no end action, no end hook, no lastOutcome."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-3 a loss noted after the end line runs no end action no end hook no outcome'>
	| anEnvironment aTarget isHooked hasEndActionRun anOperation |
	anEnvironment := self environment.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	isHooked := false.
	hasEndActionRun := false.
	aTarget
		endHook: [ :anEnded :aSettle | 
			isHooked := true.
			aSettle value ].
	anEnvironment
		subscribe: (GtLExampleBlockingSubscriber
				at: #ended
				do: [ :anOperation :anEvent | anEnvironment noteLease: (GtLLeaseReading holder: 'vm2' stale: false) ]).
	GtLExampleHookAction
		hook: 'r8-register'
		do: [ :aStep | aStep addEndAction: [ :anEnded | hasEndActionRun := true ] ].
	anOperation := anEnvironment runner
			submit: (self planOn: aTarget with: {self hook: 'r8-register' undo: nil}).
	self assert: anOperation state equals: #done.
	self deny: hasEndActionRun.
	self deny: isHooked.
	self assert: aTarget lastOutcome isNil.
	self assert: anOperation leaseLost notNil.
	self deny: anOperation isLive.
	^ anOperation
]

{ #category : 'examples - inert' }
GtLOperationLeaseExamples >> aLossThatDidNotReachTheEndedOperationYetStillMakesItInert [
	"The monitor noted another holder and was preempted before it told the operations, right after the ended line. The end asks the lease itself, so the operation is inert."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-3 a loss that did not reach the ended operation yet still makes it inert'>
	| anEnvironment aTarget isHooked hasEndActionRun anOperation |
	anEnvironment := self environment.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	isHooked := false.
	hasEndActionRun := false.
	aTarget
		endHook: [ :anEnded :aSettle | 
			isHooked := true.
			aSettle value ].
	anEnvironment
		subscribe: (GtLExampleBlockingSubscriber
				at: #ended
				do: [ :anEnded :anEvent | 
					anEnvironment
						instVarNamed: #lease
						put: (GtLLeaseReading holder: 'vm2' stale: false) ]).
	GtLExampleHookAction
		hook: 'l6-noted'
		do: [ :aStep | aStep addEndAction: [ :anEnded | hasEndActionRun := true ] ].
	anOperation := anEnvironment runner
			submit: (self planOn: aTarget with: {self hook: 'l6-noted' undo: nil}).
	self assert: anOperation state equals: #done.
	self deny: hasEndActionRun.
	self deny: isHooked.
	self assert: aTarget lastOutcome isNil.
	self
		assert: anOperation leaseLost
		equals: 'this image lost the lease to vm2 after my end'.
	^ anOperation
]

{ #category : 'examples' }
GtLOperationLeaseExamples >> aNewHolderInTheSameVmSessionMakesTheTargetsRestoreAgain [
	"Vm2 read the journal while a workbench object of vm1 held the lease and ran an operation, which then ended done. When another object of vm1 takes the lease, the VM session of the holder is the same but its holder id is not: vm2's targets restore again, so its Undo of that operation is refused, nothing is left to repair, rather than refused as still running."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-3 after a takeover the new holder restores again'>
	| aFirst aTarget aGate anOperation aSecond aRestarted aStale anUndo |
	aFirst := self forkingEnvironment.
	aTarget := self installation: 'gt-1' in: aFirst.
	aGate := self gate.
	anOperation := aFirst runner
			submit: (self
					planOn: aTarget
					with: {GtLExampleChangeAction name: 'x' blocker: (self blocker: 'x').
							GtLExampleGateAction gate: aGate}).
	self waitUntil: [ anOperation stepRuns last state = #running ].
	aSecond := self secondImageOn: aFirst.
	aSecond
		noteLease: (GtLLeaseReading
				holder: 'vm1'
				id: 'holder-1'
				stale: false).
	aRestarted := self installation: 'gt-1' in: aSecond.
	aRestarted epoch.
	aStale := aSecond runner operationAt: anOperation id.
	self assert: aStale state equals: #runningElsewhere.
	GtLExampleGateAction open: aGate.
	self waitForTheEndOf: anOperation.
	self assert: anOperation isDone.
	aSecond
		noteLease: (GtLLeaseReading
				holder: 'vm1'
				id: 'holder-2'
				stale: false).
	self assert: aRestarted isRestored not.
	anUndo := aStale planUndoOn: aRestarted.
	self
		assert: anUndo refusal
		equals: 'nothing of ' , anOperation label , ' is left to repair: it ended done'.
	^ anUndo
]

{ #category : 'examples' }
GtLOperationLeaseExamples >> aNewVmSessionKeepsNoEndedOperationInTheLedger [
	"A snapshot keeps the runner's ledger: at an image start the operations that ended leave it, so it does not grow with each VM session. The journal keeps them: the next restore reads them back, so the same plan is still refused as already submitted."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-13 a new VM session keeps no ended operation in the ledger, and a plan still runs at most once'>
	| anEnvironment aTarget aPlan anOperation aResubmit |
	anEnvironment := self environment.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	aPlan := self plan: {'settings' -> #(#('a' 'v0' 'v1'))} on: aTarget.
	anOperation := anEnvironment runner submit: aPlan.
	self assert: anOperation isDone.
	anEnvironment startNewVmSession: 'vm2'.
	self assert: (anEnvironment runner operationAt: anOperation id) isNil.
	anEnvironment noteLeaseHolder: 'vm2'.
	aResubmit := anEnvironment runner submit: aPlan.
	self assert: aResubmit isRefused.
	self assert: (aResubmit reason beginsWith: 'already submitted: ').
	self assert: (anEnvironment runner operationAt: anOperation id) isReadBack.
	^ aResubmit

]

{ #category : 'examples - restart' }
GtLOperationLeaseExamples >> aNewVmSessionMakesTheOperationsOfTheLastOneInert [
	"An image saved while an operation ran starts again in a new VM session. The environment takes new ids, notes the lease as unknown and forgets its restores; the operation of the previous session is inert, its process is terminated and it writes nothing more; read back, it is interrupted."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-3 a new VM session makes the operations of the last one inert'>
	| anEnvironment aTarget aGate anOperation theLines aNext |
	anEnvironment := self forkingEnvironment.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	aGate := self gate.
	anOperation := anEnvironment runner
			submit: (self
					plan: {'settings' -> #(#('a' 'v0' 'v1')).
							'gateAfter' -> aGate}
					on: aTarget).
	self waitUntil: [ anOperation stepRuns last state = #running ].
	theLines := aTarget journal lines size.
	anEnvironment startNewVmSession: 'vm1b'.
	self assert: anEnvironment ids vmSession equals: 'vm1b'.
	self deny: anEnvironment lease isKnown.
	self deny: aTarget isRestored.
	self
		assert: anOperation leaseLost
		equals: 'the image was restarted from a snapshot'.
	GtLExampleGateAction open: aGate.
	self
		waitUntil: [ (anOperation process isNil or: [ anOperation process isTerminated ])
				and: [ (anEnvironment runner holderOf: aTarget id) isNil ] ].
	self assert: anOperation state equals: #abandoned.
	self assert: aTarget journal lines size equals: theLines.
	anEnvironment noteLeaseHolder: 'vm1b'.
	self
		assert: (aTarget operations detect: [ :each | each id = anOperation id ]) state
		equals: #interrupted.
	aNext := anEnvironment runner
			submit: (self plan: {'settings' -> #(#('b' 'v0' 'v2'))} on: aTarget).
	self assert: (aNext id beginsWith: 'launcher-vm1b-').
	self waitForTheEndOf: aNext.
	self assert: aNext isDone.
	^ aNext
]

{ #category : 'examples - tenure' }
GtLOperationLeaseExamples >> aPlanMadeBeforeTheImageRestartedIsStale [
	"The image is saved and started again (a new VM session of the same objects): a plan shown before is of the earlier tenure and is refused, and a plan made after the start is admitted."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.3 a plan made before the image restarted is stale'>
	| anEnvironment aTarget aShown aRefused |
	anEnvironment := self environment.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	aShown := self plan: Dictionary new on: aTarget.
	anEnvironment startNewVmSession: 'vm1b'.
	anEnvironment noteLeaseHolder: 'vm1b'.
	self assert: anEnvironment ids tenure equals: 'launcher-vm1b-t1'.
	aRefused := anEnvironment runner submit: aShown.
	self assert: aRefused isRefused.
	self
		assert: aRefused reason
		equals: 'the plan is stale: since it was made, this image restarted or took the lease again (another image may have held it meanwhile); show the plan again'.
	self
		assert: (anEnvironment runner submit: (self plan: Dictionary new on: aTarget)) isDone.
	^ aRefused
]

{ #category : 'examples' }
GtLOperationLeaseExamples >> aPlanShownBeforeAnotherImageHeldTheLeaseIsStale [
	"vm1 shows a plan on gt-1, vm2 takes the lease and runs an operation on another target, then vm1 takes the lease again. Nothing ran on gt-1, so its epoch alone would admit the plan; it is refused by its lease tenure, since vm1 cannot tell from its journals what vm2 changed while it held the lease. A plan vm1 makes after it took the lease again is admitted."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.3 a plan made before another image held the lease is stale once this image holds it again; a plan made after it took the lease again is admitted'>
	| anEnvironment aTarget aShown aSecond anOther aRefused anAdmitted |
	anEnvironment := self environment.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	self
		assert: (anEnvironment runner submit: (self plan: Dictionary new on: aTarget)) isDone.
	aShown := self plan: Dictionary new on: aTarget.
	self assert: (GtLOperationIds tenureOf: aShown id) equals: 'launcher-vm1-t1'.
	aSecond := self secondLeaseHolderOn: anEnvironment.
	anEnvironment noteLeaseHolder: 'vm2'.
	anOther := aSecond runner
			submit: (self plan: Dictionary new on: (self installation: 'gt-2' in: aSecond)).
	self assert: anOther isDone.
	aSecond noteLeaseHolder: 'vm1'.
	anEnvironment noteLeaseHolder: 'vm1'.
	self assert: anEnvironment ids tenure equals: 'launcher-vm1-t2'.
	self assert: aTarget ensureRestored isNil.
	self assert: aShown epoch equals: aTarget knownEpoch.
	aRefused := anEnvironment runner submit: aShown.
	self assert: aRefused isRefused.
	self
		assert: aRefused reason
		equals: 'the plan is stale: since it was made, this image restarted or took the lease again (another image may have held it meanwhile); show the plan again'.
	anAdmitted := anEnvironment runner
			submit: (self plan: Dictionary new on: aTarget).
	self assert: anAdmitted isDone.
	self
		assert: (GtLOperationIds tenureOf: anAdmitted id)
		equals: 'launcher-vm1-t2'.
	^ aRefused
]

{ #category : 'examples' }
GtLOperationLeaseExamples >> aWriteRefusedByTheLeaseStopsTheOperationAtOnce [
	"Vm2 took the lease while vm1 waits inside an operation that already set t. vm2 reads it interrupted and sets t to v2. vm1's monitor has not noticed, but lease.lock refuses its next line: vm1 stops at once, runs no undo, writes nothing, and t stays what vm2's journal says."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-3 a write refused by the lease stops the operation at once'>
	| aFirst aTarget aGate anOperation aSecond aRestarted aReadBack aChange |
	aFirst := self forkingEnvironment.
	aTarget := self installation: 'gt-1' in: aFirst.
	aGate := self gate.
	anOperation := aFirst runner
			submit: (self
					plan: {'settings' -> #(#('t' 'v0' 'v1')).
							'gateAfter' -> aGate.
							'fail' -> 'the image did not start'}
					on: aTarget).
	self
		waitUntil: [ anOperation stepRuns size >= 2
				and: [ (anOperation stepRuns at: 2) state = #running ] ].
	aSecond := self secondImageOn: aFirst.
	aSecond noteLeaseHolder: 'vm2'.
	aRestarted := self installation: 'gt-1' in: aSecond.
	aTarget journal writePolicy: [ 'vm2 holds the lease' ].
	aReadBack := aRestarted journal operationAt: anOperation id.
	self assert: aReadBack state equals: #interrupted.
	aChange := aSecond runner
			submit: (self plan: {'settings' -> #(#('t' 'v1' 'v2'))} on: aRestarted).
	self assert: aChange isDone description: [ aChange summary ].
	GtLExampleGateAction open: aGate.
	self waitForTheEndOf: anOperation.
	self assert: anOperation state equals: #abandoned.
	self assert: (anOperation reason includesSubstring: 'lost the lease').
	self
		assert: (anOperation events noneSatisfy: [ :each | each name = #undoEnded ]).
	self assert: (self value: 't' on: aFirst host) equals: 'v2'.
	self
		assert: (aRestarted journal operationAt: anOperation id) state
		equals: #interrupted.
	^ anOperation
]

{ #category : 'examples' }
GtLOperationLeaseExamples >> afterATakeoverTheNewHolderRestoresAgain [
	"Vm2 read the journal while vm1 held the lease and ran an operation; the operation then ended done in vm1. When vm2 takes the lease it restores again, so its Undo of that operation is refused: nothing is left to repair."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-3 after a takeover the new holder restores again'>
	| aFirst aTarget aGate anOperation aSecond aRestarted aStale anUndo |
	aFirst := self forkingEnvironment.
	aTarget := self installation: 'gt-1' in: aFirst.
	aGate := self gate.
	anOperation := aFirst runner
			submit: (self
					planOn: aTarget
					with: {GtLExampleChangeAction name: 'x' blocker: (self blocker: 'x').
							GtLExampleGateAction gate: aGate}).
	self waitUntil: [ anOperation stepRuns last state = #running ].
	aSecond := self secondImageOn: aFirst.
	aSecond noteLeaseHolder: 'vm1'.
	aRestarted := self installation: 'gt-1' in: aSecond.
	aRestarted epoch.
	aStale := aSecond runner operationAt: anOperation id.
	self assert: aStale state equals: #runningElsewhere.
	GtLExampleGateAction open: aGate.
	self waitForTheEndOf: anOperation.
	self assert: anOperation isDone.
	aSecond noteLeaseHolder: 'vm2'.
	anUndo := aStale planUndoOn: aRestarted.
	self
		assert: anUndo refusal
		equals: 'nothing of ' , anOperation label , ' is left to repair: it ended done'.
	self assert: (aSecond runner submit: anUndo) isRefused.
	self assert: (aSecond runner operationAt: anOperation id) isDone.
	self assert: aRestarted runningElsewhere isNil.
	^ anUndo
]

{ #category : 'examples - restore' }
GtLOperationLeaseExamples >> afterTheLeaseCameBackTheLedgerAnswersTheJournal [
	"Vm1 loses the lease on X's second undo line, vm2 sets b, the lease comes back. X kept no event it did not journal and no longer counts as live, so the restore replaces it: vm1's Undo of X undoes a only, and b keeps vm2's value."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-3 after the lease came back the ledger answers the journal'>
	| anEnvironment aTarget aCount anOperation aSecond aSecondTarget aSetB aCopy anUndo |
	anEnvironment := self environment.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	aCount := 0.
	aTarget journal
		writePolicy: [ aCount := aCount + 1.
			aCount > 6 ifTrue: [ 'vm2 holds the lease' ] ifFalse: [ nil ] ].
	anOperation := anEnvironment runner
			submit: (self plan: {'settings' -> #(#('a' 'v0' 'v1') #('b' 'v0' 'v1'))} on: aTarget).
	self assert: anOperation state equals: #abandoned.
	self
		assert: anOperation events size
		equals: ((GtLJournal file: aTarget journal file) operationAt: anOperation id) events
				size.
	aSecond := self secondLeaseHolderOn: anEnvironment.
	anEnvironment noteLeaseHolder: 'vm2'.
	aSecondTarget := self installation: 'gt-1' in: aSecond.
	aSetB := aSecond runner
			submit: (self plan: {'settings' -> #(#('b' 'v0' 'v5'))} on: aSecondTarget).
	self assert: aSetB isDone.
	aSecond noteLeaseHolder: 'vm1'.
	anEnvironment noteLeaseHolder: 'vm1'.
	aTarget journal writePolicy: [ nil ].
	aTarget ensureRestored.
	aCopy := anEnvironment runner operationAt: anOperation id.
	self assert: aCopy isReadBack.
	self assert: aCopy state equals: #interrupted.
	self
		assert: (self labelsOf: aCopy pendingUndo actions)
		equals: #('Set a to v0').
	anUndo := anEnvironment runner submit: (aCopy planUndoOn: aTarget).
	self assert: anUndo isDone.
	self assert: (self value: 'a' on: anEnvironment host) equals: 'v0'.
	self assert: (self value: 'b' on: anEnvironment host) equals: 'v5'.
	^ anUndo
]

{ #category : 'examples - restart' }
GtLOperationLeaseExamples >> anImageStartSignalsNoProcessOfAChildOperation [
	"An image starts again while an operation runs a child operation that owns a process. Both become inert, and neither the parent's nor the child's processes get a signal: an interrupted operation waits for the user, and nothing is undone on its own. Every operation is marked before any of them stops, since the parent stops its children."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-3 a new VM session makes the operations of the last one inert'>
	| anEnvironment aWorkbench aParent aChild aProcess |
	anEnvironment := self forkingEnvironment.
	aWorkbench := self workbenchTargetIn: anEnvironment.
	self installation: 'gt-1' in: anEnvironment.
	aParent := anEnvironment runner
			submit: (self
					planOn: aWorkbench
					with: {GtLExampleRunChildAction
								kind: 'example'
								target: 'installation:gt-1'
								request: (Dictionary new
										at: 'spawn' put: #('child build' nil);
										yourself)}).
	self
		waitUntil: [ aParent childOperations notEmpty
				and: [ aParent childOperations first ownedProcesses processes notEmpty ] ].
	aChild := aParent childOperations first.
	aProcess := aChild ownedProcesses processes first.
	anEnvironment startNewVmSession: 'vm1b'.
	self waitUntil: [ aParent isEnded and: [ aChild isEnded ] ].
	self assert: aChild state equals: #abandoned.
	self assert: aParent state equals: #abandoned.
	self assert: aProcess signals isEmpty.
	^ aChild
]

{ #category : 'examples' }
GtLOperationLeaseExamples >> anOperationOfThisImageIsNotReadBackAsInterrupted [
	"An operation that runs in this image reads back running from its own journal, and the target's operations answer the live operation, never an interrupted copy."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-10 an operation of this image is not read back as interrupted'>
	| anEnvironment aTarget aGate anOperation |
	anEnvironment := self forkingEnvironment.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	aGate := self gate.
	anOperation := anEnvironment runner
			submit: (self planOn: aTarget with: {GtLExampleGateAction gate: aGate}).
	self waitUntil: [ anOperation stepRuns first state = #running ].
	self
		assert: (aTarget journal operationAt: anOperation id) state
		equals: #running.
	self
		assert: (aTarget operations detect: [ :each | each id = anOperation id ]) == anOperation.
	GtLExampleGateAction open: aGate.
	self waitForTheEndOf: anOperation.
	self assert: (aTarget journal operationAt: anOperation id) isDone.
	^ anOperation
]

{ #category : 'examples - lease' }
GtLOperationLeaseExamples >> anOperationStoppedByANotedLeaseIsNotJournalComplete [
	"An operation stopped because the monitor noted another holder never wrote its later lines, so it is not journal complete."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-3 an operation stopped by a noted lease is not journal complete'>
	| anEnvironment aTarget aGate anOperation |
	anEnvironment := self forkingEnvironment.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	aGate := self gate.
	anOperation := anEnvironment runner
			submit: (self
					plan: {'gate' -> aGate.
							'settings' -> #(#('a' 'v0' 'v1'))}
					on: aTarget).
	self waitUntil: [ (anOperation stepRuns at: 1) state = #running ].
	anEnvironment noteLease: (GtLLeaseReading holder: 'vm2' stale: false).
	GtLExampleGateAction open: aGate.
	self waitForTheEndOf: anOperation.
	self assert: anOperation state equals: #abandoned.
	self deny: anOperation isJournalComplete.
	^ anOperation
]

{ #category : 'examples - lease' }
GtLOperationLeaseExamples >> anOperationThatLostTheLeaseRunsNoEndActionAndNoEndHook [
	"An operation that lost the lease is inert. It runs no end action and no end hook and persists nothing (lastOutcome); it releases and tells in memory only."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-3 an operation that lost the lease runs no end action and no end hook'>
	| anEnvironment aTarget anOperation isHooked |
	anEnvironment := self environment.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	isHooked := false.
	aTarget
		endHook: [ :anEnded :aSettle | 
			isHooked := true.
			aSettle value ].
	GtLExampleHookAction hook: 'd5-end' do: [ :aStep |  ].
	GtLExampleHookAction
		hook: 'd5-register'
		do: [ :aStep | 
			aStep
				addEndAction: [ :anEnded | GtLExampleHookAction counts at: 'd5-end' put: (self countOf: 'd5-end') + 1 ].
			anEnvironment noteLease: (GtLLeaseReading holder: 'vm2' stale: false) ].
	anOperation := anEnvironment runner
			submit: (self planOn: aTarget with: {self hook: 'd5-register' undo: nil}).
	self assert: anOperation state equals: #abandoned.
	self assert: (self countOf: 'd5-end') equals: 0.
	self deny: isHooked.
	self assert: aTarget lastOutcome isNil.
	self assert: anEnvironment runner holders isEmpty.
	^ anOperation
]

{ #category : 'examples - lease' }
GtLOperationLeaseExamples >> anUndoLineRefusedByTheLeaseStopsTheUndosAfterIt [
	"Lease.lock refuses the line of the second undo, so the first never runs in vm1."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-3 an undo line refused by the lease stops the undos after it'>
	| anEnvironment aTarget anOperation |
	anEnvironment := self environment.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	GtLExampleHookAction hook: 'd1r-do' do: [ :aStep | ].
	GtLExampleHookAction hook: 'd1r-undo1' do: [ :aStep | ].
	GtLExampleHookAction hook: 'd1r-undo2' do: [ :aStep | aTarget journal writePolicy: [ 'vm2 holds the lease' ] ].
	anOperation := anEnvironment runner
			submit: (self
					planOn: aTarget
					with: {self hook: 'd1r-do' undo: 'd1r-undo1'.
							self hook: 'd1r-do' undo: 'd1r-undo2'.
							GtLExampleFailAction reason: 'it fails at the end'}).
	self assert: anOperation state equals: #abandoned.
	self assert: (self countOf: 'd1r-undo2') equals: 1.
	self assert: (self countOf: 'd1r-undo1') equals: 0.
	self
		assert: (aTarget journal rawLines count: [ :each | each utf8Decoded includesSubstring: '"undoEnded"' ])
		equals: 0.
	^ anOperation
]

{ #category : 'examples' }
GtLOperationLeaseExamples >> anotherHolderNotedStaleStillStopsTheOperation [
	"Operations run only in the lease holder. vm1 notes vm2 as the holder with a stale renewal (vm2 quit): vm1 still does not hold the lease, so what runs there stops at once, without undo and without another line. The lines are counted once the started line of the step it stops in is on disk."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-3 another holder noted stale still stops the operation'>
	| aFirst aTarget aGate anOperation theLines |
	aFirst := self forkingEnvironment.
	aTarget := self installation: 'gt-1' in: aFirst.
	aGate := self gate.
	anOperation := aFirst runner
			submit: (self
					plan: {'settings' -> #(#('t' 'v0' 'v1')).
							'gateAfter' -> aGate}
					on: aTarget).
	self
		waitUntil: [ anOperation stepRuns size >= 2
				and: [ (anOperation stepRuns at: 2) state = #running ] ].
	self
		waitUntil: [ aTarget journal lines
				ifEmpty: [ false ]
				ifNotEmpty: [ :theRead | 
					(theRead last at: 'event') = 'stepStarted'
						and: [ (theRead last at: 'step') = 2 ] ] ].
	theLines := aTarget journal rawLines size.
	aFirst noteLease: (GtLLeaseReading holder: 'vm2' stale: true).
	self waitForTheEndOf: anOperation.
	self assert: anOperation state equals: #abandoned.
	self assert: anOperation reason equals: 'this image lost the lease to vm2'.
	self assert: (self value: 't' on: aFirst host) equals: 'v1'.
	self assert: aTarget journal rawLines size equals: theLines.
	self
		assert: (aFirst runner submit: (self plan: Dictionary new on: aTarget)) reason
		equals: 'only the lease holder runs operations, and vm2 holds the lease'.
	GtLExampleGateAction open: aGate.
	^ anOperation
]

{ #category : 'examples - lease' }
GtLOperationLeaseExamples >> onlyTheLeaseHolderWritesAndTakingTheLeaseIsNotAnOperation [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.3 only the lease holder writes and taking the lease is not an operation'>
	| anEnvironment aTarget aLeaseHolder aPlan aRefused anOperation |
	anEnvironment := self environment.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	aLeaseHolder := 'the workbench image with pid 4242'.
	aTarget journal
		writePolicy: [ aLeaseHolder ifNotNil: [ 'the lease is held by ' , aLeaseHolder ] ].
	aPlan := self planOn: aTarget with: {GtLExampleSatisfiedAction new}.
	aRefused := anEnvironment runner submit: aPlan.
	self
		assert: aRefused reason
		equals: 'the journal cannot be written: the lease is held by the workbench image with pid 4242'.
	self deny: aTarget journal file exists.
	self assert: anEnvironment runner holders isEmpty.
	aLeaseHolder := nil.
	self deny: aTarget journal file exists.
	anOperation := anEnvironment runner submit: aPlan.
	self assert: anOperation isDone.
	self assert: aTarget journal events first name equals: #started.
	self assert: (aTarget journal events allSatisfy: [ :each | each operationId = anOperation id ]).
	^ anOperation
]
