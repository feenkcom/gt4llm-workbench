"
Examples of the operation core, {{gtPackage:Gt4Llm-Operations}}: a plan of typed actions is admitted by a runner, run step by step with the undo of each step journaled first, and repaired when it did not end done.

The examples run the core on fake hosts ({{gtClass:GtLFakeHost}}): files live in memory, processes are fake, and two images are two operation environments (vm1 and vm2) on one fake host, so a restart or a lease that moves takes a few lines. Only five journal examples write to the real disk, in a temporary folder that they delete. The steps are small example actions and a test planner.

Example classes:
- {{gtClass:GtLOperationPlanExamples}}: plans as data, typed records, confirmations, staleness
- {{gtClass:GtLOperationRunnerExamples}}: admission, pending, steps, outputs, running limits, announcements and end hooks
- {{gtClass:GtLOperationJournalExamples}}: the journal's lines, its tolerant reader and its rotation
- {{gtClass:GtLOperationLeaseExamples}}: who may run and write, takeovers, a new VM session
- {{gtClass:GtLOperationUndoExamples}}: write-ahead undo, undos that check whether they ran
- {{gtClass:GtLOperationRepairExamples}}: Undo, Plan again, Retry and Accept as is
- {{gtClass:GtLOperationCancelExamples}}: cancels and terminates, of operations and of their submitters
- {{gtClass:GtLOperationChildrenExamples}}: child operations
- {{gtClass:GtLInvariantCheckerExamples}}: runs of the randomized checker {{gtClass:GtLInvariantChecker}}

Support (no examples of their own): {{gtClass:GtLOperationExampleFixtures}}, the superclass of the example classes; the planner {{gtClass:GtLExamplePlanner}} and the example actions of the Support tag; the schedulers {{gtClass:GtLSteppedScheduler}} and {{gtClass:GtLErrorRecordingScheduler}}; and the fakes that stop or break the core ({{gtClass:GtLExampleFaultyJournal}}, {{gtClass:GtLExampleBlockingOperationTarget}}, {{gtClass:GtLExampleBlockingSubscriber}}, {{gtClass:GtLExampleProcessProxy}}, {{gtClass:GtLExampleEscapingErrorOperation}}, {{gtClass:GtLExampleFailingOutcomeOperation}}, {{gtClass:GtLExampleFailingWaitOperation}}). The examples of the packages built on the core subclass or use these fixtures, actions and planner, so a change to one of them can change their results too.
"
Class {
	#name : 'ManifestGt4LlmOperationsExamples',
	#superclass : 'PackageManifest',
	#category : 'Gt4Llm-Operations-Examples-Manifest',
	#package : 'Gt4Llm-Operations-Examples',
	#tag : 'Manifest'
}
