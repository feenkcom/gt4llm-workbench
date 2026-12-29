"
Examples of the Agent Workbench of {{gtPackage:Gt4Llm-Workbench}}, with the fakes and fixtures they use.

The examples run the workbench's real code on a world of fakes, so most start no process and open no socket, terminal or window, and none runs a real agent or needs the network. A workbench lives in a memory file system ({{gtMethod:GtLWorkbenchExamples>>#memoryWorkbench}}); its system ({{gtMethod:GtLWorkbenchExamples>>#fakeEnvironmentWithHome:on:}}) has a fake operating system that plays installations, agent images and the agents' commands ({{gtClass:GtLFakeWorkbenchProcesses}}), a clock that moves only when told ({{gtClass:GtLFakeClock}}), fake ports and control channels, sequential ids and a scheduler that runs an operation at once. Transcripts and rollouts are fixture records written in memory ({{gtClass:GtLClaudeTranscriptRecords}}). A few examples use a temporary disk folder and real POSIX commands (links, the stop of a process tree). The live checks, the classes whose names end in LiveExamples, start real images and agents; their examples are marked `<noTest>`, so only a developer runs them, never CI. Many examples state the requirement they check with the pragma `<gtLRequirement:>`.

The tags, with their main example classes:
- Model: the workbench, its folder, settings, profiles and requests, its activation and the lease that allows one workbench image per folder, ports, folder names, JSON formats, and the scripts a user copies: {{gtClass:GtLWorkbenchExamples}} (with the fixtures most classes build on), {{gtClass:GtLWorkbenchActivationExamples}}, {{gtClass:GtLWorkbenchScriptingExamples}}
- Operations: how operations run their plans of steps, the journal and the step trace, the lifecycle of a work session (Stop, Kill, Refresh, Delete, Stop all) and trash: {{gtClass:GtLWorkbenchLifecycleExamples}}, {{gtClass:GtLWorkbenchBridgeExamples}}, {{gtClass:GtLWorkbenchPlanExamples}}
- Image: the agent image of a work session, built or copied by image sources, started and stopped by image actions, and the agent configuration written in it: {{gtClass:GtLImageActionExamples}}, {{gtClass:GtLWorkbenchAgentImageSourceExamples}}, {{gtClass:GtLWorkbenchRefreshExamples}}
- Agent: the agents (Claude Code, Codex) and how they run (Terminal, ACP), their folders, settings, MCP servers, skills and instructions, a transcript read into activity, continuing a conversation, lifecycle hooks: {{gtClass:GtLWorkSessionAgentExamples}}, {{gtClass:GtLWorkbenchAcpExamples}}, {{gtClass:GtLTranscriptExamples}}
- Status: the status of a work session derived from probes, what a user sees of it at a glance, and an agent image that misbehaves: {{gtClass:GtLWorkSessionStatusExamples}}, {{gtClass:GtLWorkSessionGlanceExamples}}, {{gtClass:GtLWorkbenchResilienceExamples}}
- Beacon: the workbench's Beacon log: {{gtClass:GtLWorkbenchBeaconExamples}}
- UI: the views of a work session, and the workbench UI clicked through with BlScripter (the list, the work session tool, the New session form, the actions): {{gtClass:GtLWorkSessionViewsExamples}}, {{gtClass:GtLWorkbenchScripterExamples}}, {{gtClass:GtLWorkbenchRequestFormExamples}}
- McpTools: the workbench MCP tools as an MCP client calls them, the export of workers, and the rules of the repository: {{gtClass:GtLWorkbenchMcpToolsExamples}}, {{gtClass:GtLWorkbenchRepositoryExamples}}
- Support: the fakes and fixtures, without examples of their own: the fake operating system, the fake ACP driver of an agent image ({{gtClass:GtLFakeAcpImage}}), control channels, schedulers, hooks, planners, agent kinds and hosts made for the examples

The examples also use the fakes of {{gtPackage:Gt4Llm-Host-Examples}} (a fake host, {{gtClass:GtLFakeHost}}) and of {{gtPackage:Gt4Llm-Operations-Examples}}, and the session fixtures of {{gtPackage:Gt4Llm-AgentSessions-Examples}}.
"
Class {
	#name : 'ManifestGt4LlmWorkbenchExamples',
	#superclass : 'PackageManifest',
	#category : 'Gt4Llm-Workbench-Examples-Manifest',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Manifest'
}
