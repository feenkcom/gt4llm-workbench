"
Examples of {{gtPackage:Gt4Llm-Workbench-AgentImage}}, the workbench code that runs inside an agent image.

The examples run the real code of the package on session folders in a memory file system, with fakes for what the image itself would do: {{gtClass:GtLFakeAgentImageEnvironment}} opens no socket and no window, {{gtClass:GtLFakeEpiceaLogAccess}} applies nothing to the image, and {{gtClass:GtLFakeImageRunClass}} stands for the workbench code of other images. No agent, adapter or second image starts. Only the server examples open sockets, on the loopback interface, and the ACP driver's Continue examples and one startup example write into a temporary folder on the real disk, which they delete.

Example classes, by tag:
- Image: {{gtClass:GtLAgentImageStartupExamples}} (the startup as an operation and its status), {{gtClass:GtLAgentImagePackageExamples}} (specs, the startup, servers, watchdog, tool calls, worlds), {{gtClass:GtLRemoteSourceExamples}} (the sources the workbench image sends)
- Model: {{gtClass:GtLCodePolicyExamples}}, {{gtClass:GtLImageContractExamples}}, {{gtClass:GtLAgentImageFileFormatExamples}}
- Agent: {{gtClass:GtLAcpSessionDriverExamples}}
- OwnWork: {{gtClass:GtLOwnWorkReplaySessionExamples}}

Gt4Llm-Workbench-Examples uses these fakes and the fixtures of {{gtClass:GtLAgentImagePackageExamples}} too, so a change here can change their results. The agent folder and its writers are tested from the workbench side, in Gt4Llm-Workbench-Examples.
"
Class {
	#name : 'ManifestGt4LlmWorkbenchAgentImageExamples',
	#superclass : 'PackageManifest',
	#category : 'Gt4Llm-Workbench-AgentImage-Examples-Manifest',
	#package : 'Gt4Llm-Workbench-AgentImage-Examples',
	#tag : 'Manifest'
}
