"
Examples of {{gtPackage:Gt4Llm-Operations-Images}}, the generic actions that install GT images and start, stop and interrupt them.

The actions run in the operation core of {{gtPackage:Gt4Llm-Operations}}. The examples run an example launcher, written on the operation core alone, on a fake host ({{gtClass:GtLFakeHost}}) whose memory files stand for the disk and whose fake processes play the download, unpack and clone commands; no real process runs, nothing is downloaded and no real folder is written. Fakes cut, fail and repeat the actions half way. They test that:
- a launcher's own planner, endpoint, record action and fact source, with the shipped actions, install, start and stop images
- the operation core's rules hold on such a plan: planning changes nothing, staleness, write-ahead undo, one run per plan, cancels, the lease, macOS and Linux alike, Windows refused in the plan
- the shipped actions are safe when cut or failed: the marker rule of the unpack and the copy, the trash, the download's sha256 and its single flight, and the repairs after a restart

Example classes:
- {{gtClass:GtLLauncherExamples}}: a launcher on the operation core alone: install, start, quit and kill, the copy, the trash, long commands
- {{gtClass:GtLInstallReleaseExamples}}: the rules of the operation core on the example launcher's Install image
- {{gtClass:GtLInstallReleaseRepairExamples}}: the safety rules of the installation actions, cut, failed and repeated

Fixtures and fakes (no examples of their own):
- {{gtClass:GtLInstallReleaseExampleFixtures}}: the environments, installations and plans of the example launcher
- {{gtClass:GtLExampleLauncherPlanner}}, {{gtClass:GtLExampleLauncherEndpoint}}, {{gtClass:GtLExampleUnlockedLauncherEndpoint}}, {{gtClass:GtLExampleRecordInstallationAction}}, {{gtClass:GtLExampleTrashPlanner}}: the example launcher's planners, endpoints and own action
- {{gtClass:GtLExampleInterruptingHost}}, {{gtClass:GtLExampleRefusingDeletion}}, {{gtClass:GtLExampleMoveFailingHost}}, {{gtClass:GtLExampleFailingCloneProcesses}}, {{gtClass:GtLExampleJudgedLock}}: fakes that stop a delete, refuse a rename, fill the volume during a clone, or judge a lock at a chosen moment

The fixtures build on those of {{gtPackage:Gt4Llm-Operations-Examples}} and the fake host of {{gtPackage:Gt4Llm-Host-Examples}}. No other package subclasses or calls the classes here, but a consumer's check of the code lists by name the methods here that terminate an operation, so a rename of one of them must change that list too (search the senders of the renamed selector).
"
Class {
	#name : 'ManifestGt4LlmOperationsImagesExamples',
	#superclass : 'PackageManifest',
	#category : 'Gt4Llm-Operations-Images-Examples-Manifest',
	#package : 'Gt4Llm-Operations-Images-Examples',
	#tag : 'Manifest'
}
