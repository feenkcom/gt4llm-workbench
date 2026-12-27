"
I test the undo of a step: it is decided before the step performs, journaled before it, and it never reverts the work of another operation.

They cover:
- write-ahead: a step whose undo line or start line cannot be journaled does not perform, and the steps before it are undone ({{gtMethod:GtLOperationUndoExamples>>#aStepWhoseUndoCannotBeJournaledDoesNotPerform}})
- an undo's start is journaled before it runs, and an action is repeatable only with a check of its own
- after a restart an undo that may have run runs again only when its check can tell what it did ({{gtMethod:GtLOperationUndoExamples>>#anUndoThatMayHaveRunAndCannotCheckIsNotRunAgain}})
- the undo of a write keeps a later write of another operation ({{gtMethod:GtLOperationUndoExamples>>#theUndoOfAWriteKeepsALaterWrite}})
- owned processes: the undo of an owned process names it by its identity, and after a restart never signals a reused pid

{{gtExample:GtLOperationUndoExamples>>#theUndoOfAWriteKeepsALaterWrite|codeExpanded=false|previewExpanded=true|previewShow=#gtStepsFor:|previewHeight=250}}
"
Class {
	#name : 'GtLOperationUndoExamples',
	#superclass : 'GtLOperationExampleFixtures',
	#category : 'Gt4Llm-Operations-Examples-Running',
	#package : 'Gt4Llm-Operations-Examples',
	#tag : 'Running'
}

{ #category : 'examples - undo' }
GtLOperationUndoExamples >> aStepWhoseStartCannotBeJournaledDoesNotPerform [
	"The stepStarted line of the second step cannot be written, so the step fails before its perform; its undo, recorded already, never runs, since the step never started (I8)."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-13 a step whose start cannot be journaled does not perform'>
	| anEnvironment aTarget anOperation |
	anEnvironment := self environment.
	aTarget := self faultyTarget: 'gt-1' in: anEnvironment.
	GtLExampleHookAction hook: 'd7s-do' do: [ :aStep | ].
	GtLExampleHookAction hook: 'd7s-undo1' do: [ :aStep | ].
	GtLExampleHookAction hook: 'd7s-undo2' do: [ :aStep | ].
	aTarget journal fail: 'stepStarted' after: 1.
	anOperation := anEnvironment runner
			submit: (self
					planOn: aTarget
					with: {self hook: 'd7s-do' undo: 'd7s-undo1'.
							self hook: 'd7s-do' undo: 'd7s-undo2'}).
	self assert: anOperation state equals: #failed.
	self assert: (anOperation reason includesSubstring: 'its start could not be journaled: the file system refused: disk full').
	self assert: (self countOf: 'd7s-do') equals: 1.
	self assert: (self countOf: 'd7s-undo2') equals: 0.
	self assert: (self countOf: 'd7s-undo1') equals: 1.
	self assert: anOperation pendingCompensations isEmpty.
	^ anOperation
]

{ #category : 'examples - undo' }
GtLOperationUndoExamples >> aStepWhoseUndoCannotBeJournaledDoesNotPerform [
	"The compensationRecorded line of the second step cannot be written (disk full, not the lease), so that step fails before its perform and the operation undoes the first one. No step performs unless its undo line is in the journal."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-13 a step whose undo cannot be journaled does not perform'>
	| anEnvironment aTarget anOperation |
	anEnvironment := self environment.
	aTarget := self faultyTarget: 'gt-1' in: anEnvironment.
	GtLExampleHookAction hook: 'd7-do' do: [ :aStep | ].
	GtLExampleHookAction hook: 'd7-undo1' do: [ :aStep | ].
	aTarget journal fail: 'compensationRecorded' after: 1.
	anOperation := anEnvironment runner
			submit: (self
					planOn: aTarget
					with: {self hook: 'd7-do' undo: 'd7-undo1'.
							self hook: 'd7-do' undo: 'd7-undo2'}).
	self assert: anOperation state equals: #failed.
	self assert: (anOperation reason includesSubstring: 'its undo could not be journaled: the file system refused: disk full').
	self assert: (self countOf: 'd7-do') equals: 1.
	self assert: (self countOf: 'd7-undo1') equals: 1.
	self assert: anOperation pendingCompensations isEmpty.
	^ anOperation
]

{ #category : 'examples - undo' }
GtLOperationUndoExamples >> anActionIsRepeatableOnlyWithACheckOfItsOwn [
	"An undo may run again only if its check can tell that it ran. The default check answers needed, so an action is repeatable only with a check of its own."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.2 an action is repeatable only with a check of its own'>
	self deny: (GtLExampleHookAction hook: 'x' undo: nil) isRepeatable.
	self deny: (GtLExampleChangeAction name: 'x' blocker: nil) isRepeatable.
	self assert: (GtLExampleSettingAction new) isRepeatable.
	self assert: GtLExampleSatisfiedAction new isRepeatable.
	^ GtLExampleHookAction hook: 'x' undo: nil
]

{ #category : 'examples - repair' }
GtLOperationUndoExamples >> anUndoAfterARestartNeverSignalsAReusedPid [
	"The first image is gone before the restart: nothing of its runner may still run when the pid is reused, so the wait is for its end told (released and finished), not for the lease lost, which comes sooner. The journal is cut only once the undo of the spawn is in it: the process is owned before its undo is journaled. The Undo also removes a file, so it is not refused: the check of its stop skips the signal."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-10 an undo after a restart never signals a reused pid'>
	| aFirst aTarget aFile anOperation aProcess aSecond aRestarted aReadBack anUndo aStranger |
	aFirst := self environment
			beForking;
			yourself.
	aTarget := self installation: 'gt-1' in: aFirst.
	aFile := GtLLocation root: 'images' path: 'gt-1.json'.
	anOperation := aFirst runner
			submit: (self
					planOn: aTarget
					with: {GtLExampleWriteJsonAction file: aFile contents: Dictionary new.
							GtLExampleSpawnAction name: 'local build' pollsAfterTerm: nil}).
	self
		waitUntil: [ (anOperation events count: [ :each | each name = #compensationRecorded ]) = 2 ].
	aProcess := anOperation ownedProcesses first.
	aTarget journal writePolicy: [ 'this image is gone' ].
	anOperation terminate.
	self waitUntil: [ anOperation isEndTold ].
	aFirst host kill: aProcess.
	aStranger := aFirst host reusePid: aProcess pid name: 'an editor of the user'.
	aSecond := self exampleEnvironmentOn: aFirst host vmSession: 'vm2'.
	aSecond noteLeaseHolder: 'vm2'.
	aSecond register: GtLExamplePlanner new.
	aRestarted := self installation: 'gt-1' in: aSecond.
	aReadBack := aRestarted journal operationAt: anOperation id.
	self assert: aReadBack state equals: #interrupted.
	anUndo := aSecond runner submit: (aReadBack undoPlanOn: aRestarted).
	self assert: anUndo isDone.
	self assert: anUndo states equals: #(#skipped #done).
	self
		assert: anUndo stepRuns first check reason
		equals: 'pid ' , aProcess pid printString
				, ' and its tree are gone: another process has the pid now, never signalled'.
	self deny: (aSecond host exists: aFile).
	self assert: aStranger signals isEmpty.
	^ anUndo
]

{ #category : 'examples - undo' }
GtLOperationUndoExamples >> anUndoStartIsJournaledAndARepeatedUndoChangesNothing [
	"An undo's start is journaled before its perform (compensationStarted). X's undo of a ran, and its compensated line was lost (disk full). A restart reads that undo as maybe run, and its check decides: Y set a since, so vm2's Undo of X leaves a as Y set it."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-13 an undo start is journaled and a repeated undo changes nothing'>
	| anEnvironment aTarget anOperation aLater aSecond aReadBack anUndo theNames |
	anEnvironment := self environment.
	aTarget := self faultyTarget: 'gt-1' in: anEnvironment.
	aTarget journal fail: 'compensated' after: 0.
	anOperation := anEnvironment runner submit: (self plan: {'settings' -> #(#('a' 'v0' 'v1')). 'fail' -> 'it fails at the end'} on: aTarget).
	self assert: anOperation state equals: #failed.
	self assert: (self value: 'a' on: anEnvironment host) equals: 'v0'.
	theNames := ((GtLJournal file: aTarget journal file) operationAt: anOperation id) events collect: [ :each | each name ].
	self assert: (theNames includes: #compensationStarted).
	self deny: (theNames includes: #compensated).
	aLater := anEnvironment runner submit: (self plan: {'settings' -> #(#('a' 'v0' 'v7'))} on: aTarget).
	self assert: aLater isDone.
	aSecond := self secondLeaseHolderOn: anEnvironment.
	anEnvironment noteLeaseHolder: 'vm2'.
	aReadBack := self readBackOf: anOperation in: aSecond.
	self assert: (self labelsOf: aReadBack pendingCompensations) equals: #('Set a to v0').
	anUndo := aSecond runner submit: (aReadBack undoPlanOn: (aSecond targetAt: 'installation:gt-1')).
	self assert: (self value: 'a' on: anEnvironment host) equals: 'v7'.
	self deny: anUndo isDone.
	^ anUndo
]

{ #category : 'examples - undo' }
GtLOperationUndoExamples >> anUndoThatMayHaveRunAndCannotCheckIsNotRunAgain [
	"An undo without a check of its own started (its compensationStarted line) and its end was never written. A restarted image's Undo plans it as impossible, so it does not run a second time, and leaves it to Accept as is."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.2 an undo that may have run and cannot check is not run again'>
	| anEnvironment aTarget anOperation aSecond aReadBack aPlan anUndo |
	anEnvironment := self environment.
	aTarget := self faultyTarget: 'gt-1' in: anEnvironment.
	GtLExampleHookAction hook: 'r8c-do' do: [ :aStep | ].
	GtLExampleHookAction hook: 'r8c-undo' do: [ :aStep | ].
	aTarget journal fail: 'compensated' after: 0.
	anOperation := anEnvironment runner
			submit: (self
					planOn: aTarget
					with: {self hook: 'r8c-do' undo: 'r8c-undo'.
							GtLExampleFailAction reason: 'it fails at the end'}).
	self assert: anOperation state equals: #failed.
	self assert: (self countOf: 'r8c-undo') equals: 1.
	aSecond := self secondLeaseHolderOn: anEnvironment.
	aReadBack := self readBackOf: anOperation in: aSecond.
	self assert: (self labelsOf: aReadBack pendingCompensations) equals: #('Hook r8c-undo').
	self assert: (aReadBack undoMayHaveRun: aReadBack pendingCompensations first).
	aPlan := aReadBack undoPlanOn: (aSecond targetAt: 'installation:gt-1').
	self assert: (aPlan steps first action isKindOf: GtLMayHaveRunAction).
	anUndo := aSecond runner submit: aPlan.
	self assert: anUndo state equals: #failed.
	self assert: (self countOf: 'r8c-undo') equals: 1.
	self assert: (anUndo stepRuns first message includesSubstring: 'it may have run').
	^ anUndo
]

{ #category : 'examples - repair' }
GtLOperationUndoExamples >> theUndoOfAWriteKeepsALaterWrite [
	<gtExample>
	<return: #GtLOperation>
	<gtLRequirement: 'agent-workbench/rule-14 the undo of a write keeps a later write'>
	| anEnvironment aTarget aFile anOperation |
	anEnvironment := self environment.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	aFile := GtLLocation root: 'images' path: 'gt-1.json'.
	anEnvironment host writeJson: (Dictionary new at: 'v' put: 0; yourself) to: aFile.
	anOperation := anEnvironment runner
			submit: (self
					planOn: aTarget
					with: {GtLExampleWriteJsonAction file: aFile contents: (Dictionary new at: 'v' put: 1; yourself).
							GtLBlockAction
								label: 'Another operation writes'
								do: [ :aStep | aStep host writeJson: (Dictionary new at: 'v' put: 2; yourself) to: aFile ].
							GtLExampleFailAction reason: 'Start image failed'}).
	self assert: anOperation state equals: #failed.
	self assert: anOperation stepRuns first compensationStates equals: #(#skipped).
	self assert: ((anEnvironment host readJson: aFile) at: 'v') equals: 2.
	^ anOperation
]

{ #category : 'examples' }
GtLOperationUndoExamples >> theUndoOfAnOwnedProcessIdentityNamesIt [
	"An operation owns a process given by its identity (pid and start time) as it owns a host process: the undo that stops its tree names it, with its pid once."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-7 an owned process given by its identity gets the undo that stops its tree'>
	| anUndo |
	anUndo := GtLStopProcessTreeAction
			process: (GtLProcessIdentity pid: 4711 startTime: 'Mon Dec 21 10:00:00 2026').
	self assert: anUndo stopsProcessTree.
	self assert: anUndo pid equals: 4711.
	self
		assert: anUndo label
		equals: 'Stop process started Mon Dec 21 10:00:00 2026 (pid 4711)'.
	^ anUndo
]
