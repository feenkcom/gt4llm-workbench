"
Examples of the operation core, {{gtPackage:Gt4Llm-Operations}}.

In the core a plan of typed actions is admitted by a runner, run step by step with the undo of each step journaled first, and repaired when it did not end done.

The examples run the core on fake hosts ({{gtClass:GtLFakeHost}} of Gt4Llm-Host-Examples): files live in memory, processes are fake, and two images are two operation environments (vm1 and vm2) on one fake host, so a restart or a lease that moves to another image is a few lines of an example. They need no real process; five journal examples write to a temporary folder on the real disk and delete it. The steps are small example actions, mostly settings files whose values a step changes, and a test planner. They test that:
- a plan is data: planning changes nothing, a plan reads back from its record, an unknown action reads back unresolved and never runs, a plan that is destructive or loses work runs only when that plan is confirmed, and a stale plan is refused
- the runner admits a plan atomically, a refusal is not sticky, each step is checked and its undo journaled before it runs, outputs feed later steps and secrets stay out of the journal
- the journal is the required record of a target: read tolerantly, rotated without losing an open operation, written only by the lease holder
- an operation that loses the lease, or whose image starts again, stops at once without undo; a cancel or a terminate ends it once, with its owned processes and its child operations
- the repairs (Undo, Plan again, Retry, Accept as is) are exclusive and an undo never runs twice or reverts another operation's work
- a randomized checker keeps the invariants of the core over many sequences of these events

Example classes:
- {{gtClass:GtLOperationPlanExamples}}: plans, typed records, confirmations, staleness
- {{gtClass:GtLOperationRunnerExamples}}: admission, steps, outputs, capacity, observers and end hooks
- {{gtClass:GtLOperationJournalExamples}}: the journal's lines, its tolerant reader and its rotation
- {{gtClass:GtLOperationLeaseExamples}}: who may run and write, takeovers, a new VM session
- {{gtClass:GtLOperationUndoExamples}}: the undo of a step, write-ahead, repeatable undos
- {{gtClass:GtLOperationRepairExamples}}: Undo, Plan again, Retry and Accept as is
- {{gtClass:GtLOperationCancelExamples}}: cancels and terminates, of operations and of their submitters
- {{gtClass:GtLOperationChildrenExamples}}: a parent operation that runs child operations
- {{gtClass:GtLInvariantCheckerExamples}}: runs of the randomized checker

Fixtures and support (no examples of their own):
- {{gtClass:GtLOperationExampleFixtures}}: the superclass of the example classes: environments, targets, plans, waits
- {{gtClass:GtLInvariantChecker}} and {{gtClass:GtLInvariantCheckedJournal}}: the randomized checker and its journal
- {{gtClass:GtLExamplePlanner}}: the planner of the examples' requests
- example actions: {{gtClass:GtLExampleSettingAction}}, {{gtClass:GtLExampleWriteJsonAction}} (with {{gtClass:GtLExampleRestoreJsonAction}} and {{gtClass:GtLExampleDeleteFileAction}}), {{gtClass:GtLExampleChangeAction}} (with {{gtClass:GtLExampleUndoChangeAction}}), {{gtClass:GtLExampleGateAction}}, {{gtClass:GtLExampleHookAction}}, {{gtClass:GtLExampleSpawnAction}}, {{gtClass:GtLExampleOutputAction}}, {{gtClass:GtLExampleFailAction}}, {{gtClass:GtLExampleSatisfiedAction}}, {{gtClass:GtLBlockAction}}, and the records {{gtClass:GtLExampleCopyAction}} and {{gtClass:GtLExampleOtherRoleBlockAction}}
- places to stop or break the core: {{gtClass:GtLExampleFaultyJournal}}, {{gtClass:GtLExampleBlockingTarget}}, {{gtClass:GtLExampleBlockingObserver}}, {{gtClass:GtLExampleProcessProxy}}, {{gtClass:GtLExampleErrorRecorder}}, {{gtClass:GtLRecordingObserver}}

The examples of the packages built on the core (Gt4Llm-Operations-Beacon-Examples, Gt4Llm-Operations-Images-Examples and those of its consumers) subclass or use GtLOperationExampleFixtures, these actions and the planner, so a change to a fixture can change their results too.
"
Class {
	#name : 'ManifestGt4LlmOperationsExamples',
	#superclass : 'PackageManifest',
	#category : 'Gt4Llm-Operations-Examples-Manifest',
	#package : 'Gt4Llm-Operations-Examples',
	#tag : 'Manifest'
}
