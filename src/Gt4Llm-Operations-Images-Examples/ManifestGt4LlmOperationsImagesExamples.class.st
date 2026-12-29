"
Examples of {{gtPackage:Gt4Llm-Operations-Images}}: an example launcher, written on the operation core alone, installs GT images with the shipped installation actions, and starts and stops them.

Everything runs on a fake host ({{gtClass:GtLFakeHost}}) whose memory files stand for the disk and whose fake processes play the download, unpack and clone commands: no real process runs and no real folder is written. Fakes cut, fail and repeat the actions half way.

Example classes:
- {{gtClass:GtLLauncherExamples}}: the launcher's own planner, image controller, record action and fact source install, start, quit and kill; also the copy, the trash and long commands
- {{gtClass:GtLInstallReleaseExamples}}: the rules of the operation core on the Install image plan
- {{gtClass:GtLInstallReleaseRepairExamples}}: the installation actions cut, failed and repeated: the marker rule, the trash, the download's sha256 and make-once, repairs after a restart

Fixtures and fakes (no examples of their own): {{gtClass:GtLInstallReleaseExampleFixtures}}; the launcher's {{gtClass:GtLExampleLauncherPlanner}}, {{gtClass:GtLExampleTrashPlanner}}, {{gtClass:GtLExampleLauncherImageController}}, {{gtClass:GtLExampleUnlockedLauncherImageController}} and {{gtClass:GtLExampleRecordInstallationAction}}; the fakes {{gtClass:GtLExampleInterruptingHost}}, {{gtClass:GtLExampleRefusingDeletion}}, {{gtClass:GtLExampleMoveFailingHost}}, {{gtClass:GtLExampleFailingCloneProcesses}} and {{gtClass:GtLExampleJudgedLock}}. The evaluate and interrupt actions are shown in the workbench's examples ({{gtClass:GtLImageActionExamples}}, {{gtClass:GtLWorkbenchResilienceExamples}}).

Two workbench checks name methods of this package: {{gtMethod:GtLWorkbenchOperationExamples>>#operationTerminateSites}} lists those that terminate an operation, and {{gtMethod:GtLViewCheckExamples>>#fixtures}} opens the views of one example. A rename here must change them too.
"
Class {
	#name : 'ManifestGt4LlmOperationsImagesExamples',
	#superclass : 'PackageManifest',
	#category : 'Gt4Llm-Operations-Images-Examples-Manifest',
	#package : 'Gt4Llm-Operations-Images-Examples',
	#tag : 'Manifest'
}
