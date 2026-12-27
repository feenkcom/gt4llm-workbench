"
Examples of {{gtPackage:Gt4Llm-Workbench-AgentImage}}, the workbench code that runs inside an agent image.

The examples run the real code of the package on session folders in a memory file system, with fakes for what the image itself would do: a fake image environment opens no socket and no window, an Epicea log in memory applies nothing to the image, and fake run classes stand for the workbench code of other images. No agent, adapter or second image starts; the ACP driver runs the ACP protocol in memory, only the server examples open sockets, on the loopback interface, and a few examples write into a temporary folder on the real disk, which they delete: the ACP driver's Continue examples a small agent folder, and one startup example a session folder whose journal path is a folder. They test that:
- the startup is an operation of the agent image with a journal, a status the workbench image reads, single steps it asks for, and a port fallback
- each code policy decides which workbench code an image runs, and the workbench image predicts the same decision
- the files of the two images carry versioned formats, and a newer file is read leniently or read-only, never failed
- the ACP driver starts, continues and answers for the sessions the workbench image asks for
- the session's own work is replayed once per start and reported, and every start records its Epicea baseline

Example classes, by tag:
- Image: {{gtClass:GtLAgentImageStartupExamples}} (the startup as an operation and its status), {{gtClass:GtLAgentImagePackageExamples}} (specs and descriptors, the startup run, servers, watchdog, tool calls, worlds, and the rule that the agent-image packages need no other workbench package)
- Model: {{gtClass:GtLCodePolicyExamples}} (the code policies), {{gtClass:GtLImageContractExamples}} (the contract between the two images), {{gtClass:GtLAgentImageFileFormatExamples}} (files of a newer format)
- Agent: {{gtClass:GtLAcpSessionDriverExamples}} (the ACP driver)
- OwnWork: {{gtClass:GtLOwnWorkReplaySessionExamples}} (the replay of the session's own work)

Support, with no examples of their own: {{gtClass:GtLFakeAgentImageEnvironment}}, {{gtClass:GtLFakeEpiceaLogAccess}}, {{gtClass:GtLFakeImageRunClass}} and {{gtClass:GtLFakeVersionedImageRunClass}}. The examples of Gt4Llm-Workbench-Examples use these fakes and the fixtures of GtLAgentImagePackageExamples too, so a change here can change their results. The agent folder and its writers are tested from the workbench side, in Gt4Llm-Workbench-Examples.
"
Class {
	#name : 'ManifestGt4LlmWorkbenchAgentImageExamples',
	#superclass : 'PackageManifest',
	#category : 'Gt4Llm-Workbench-AgentImage-Examples-Manifest',
	#package : 'Gt4Llm-Workbench-AgentImage-Examples',
	#tag : 'Manifest'
}
