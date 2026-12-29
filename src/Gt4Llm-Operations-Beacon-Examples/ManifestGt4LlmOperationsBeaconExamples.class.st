"
Examples of {{gtPackage:Gt4Llm-Operations-Beacon}}, the Beacon signals and log files of the operations of {{gtPackage:Gt4Llm-Operations}}.

The examples run operations in the environments of {{gtClass:GtLOperationExampleFixtures}} on fake hosts, and write their log files in a memory file system: they start no system process and need no real folder. They test that:
- every operation event becomes a signal that a log file keeps and GT's reader reads back, grouped per operation
- an operation runs the same, with the same journal, with Beacon on, off, absent or failing
- a log file takes only the signals of its own origins, and a start appends to it
- a torn line or a signal class the image does not have is a problem of its line only
- calls that are not operations are signals too, and a change that a read-only host refuses is not one

Example classes:
- {{gtClass:GtLBeaconExamples}}: all of the above

Support (no examples of their own):
- {{gtClass:GtLBlockLogger}}: a logger that hands each signal to a block
- {{gtClass:GtLFailingLogger}}: a logger that fails on every signal
- {{gtClass:GtLExampleSignal}}, {{gtClass:GtLExampleNormalSignal}}, {{gtClass:GtLExampleOperationSignal}}: the signals of a client: a call, a signal of normal operation, the signal of the operations of one kind

The examples of the packages built on this one use {{gtClass:GtLBlockLogger}} and {{gtClass:GtLFailingLogger}} too.
"
Class {
	#name : 'ManifestGt4LlmOperationsBeaconExamples',
	#superclass : 'PackageManifest',
	#category : 'Gt4Llm-Operations-Beacon-Examples-Manifest',
	#package : 'Gt4Llm-Operations-Beacon-Examples',
	#tag : 'Manifest'
}
