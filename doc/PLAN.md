# Agent Workbench: the plan of the current application

This plan describes the Agent Workbench as it is now, so that a person or an agent can understand it and work on it. It
describes the code of the workbench's packages (section 3.1 *The packages*) as of 2026-12-25 (625 classes and three traits
in the six packages of the group `Core`, and 227 classes in their examples packages, the group `Examples`, with 1933
examples, 1922 of them non-live, all green), and the baseline `BaselineOfGt4LlmWorkbench`
(section 3.1). The optional package `Gt4Llm-Workbench-Requirements` (6 classes; its examples package 2 classes and 13
examples) is described in section 7.
Class and method names are as in the code. The reasons
behind the main choices are in [`DECISIONS.md`](DECISIONS.md) (ids `DEC-n`), how to work on the workbench in
[`HOW-TO-WORK.md`](HOW-TO-WORK.md). The code, these documents and the user documentation, the Lepiter database `lepiter/`
starting with the page "Agent Workbench: architecture", are the repository gt4llm-workbench (section 3.1).

## Contents

1. [Purpose and scope](#1-purpose-and-scope)
2. [Glossary](#2-glossary)
3. [Architecture](#3-architecture)
4. [Object model](#4-object-model)
   - 4.1 [Workbench, catalog, settings, layout](#41-workbench-catalog-settings-layout)
   - 4.2 [Work sessions, requests, specs and strategies](#42-work-sessions-requests-specs-and-strategies)
   - 4.3 [Operations, plans, steps, traces and the journal](#43-operations-plans-steps-traces-and-the-journal)
   - 4.4 [Status: facts, states, gates, glance status](#44-status-facts-states-gates-glance-status)
   - 4.5 [Image sources and installations](#45-image-sources-and-installations)
   - 4.6 [Agent image start](#46-agent-image-start)
   - 4.7 [The control channel](#47-the-control-channel)
   - 4.8 [Agents](#48-agents)
   - 4.9 [The agent folder, its writers and ownership records](#49-the-agent-folder-its-writers-and-ownership-records)
   - 4.10 [Hooks and the registry](#410-hooks-and-the-registry)
   - 4.11 [The monitor](#411-the-monitor)
   - 4.12 [Ports](#412-ports)
   - 4.13 [Files and formats](#413-files-and-formats)
   - 4.14 [The session's own work](#414-the-sessions-own-work)
   - 4.15 [Agent image code and the image contract](#415-agent-image-code-and-the-image-contract)
   - 4.16 [The host](#416-the-host)
   - 4.17 [Workbench agent, workbench tools and workers](#417-workbench-agent-workbench-tools-and-workers)
   - 4.18 [Inside the agent image](#418-inside-the-agent-image)
   - 4.19 [Programmatic use](#419-programmatic-use)
5. [The user interface](#5-the-user-interface)
6. [Extension points](#6-extension-points)
7. [Testing](#7-testing)
   - [Requirements (optional)](#requirements-optional)
8. [Known constraints and upstream facts](#8-known-constraints-and-upstream-facts)
9. [Open points and known limits](#9-open-points-and-known-limits)
10. [Design rules](#10-design-rules)

---

## 1. Purpose and scope

**What it is.** A Glamorous Toolkit (GT) tool for working on several tasks in parallel. Each task gets a *work
session*: its own GT image (the *agent image*) and its own coding agent (Claude Code or Codex), connected to that image through
the image's MCP server. One *workbench image* creates, watches, stops, resumes and deletes the work sessions, and shows live
what each one does: its state, its current work, the context it uses, its tool calls and its conversation. The user
stays in control at all times.

**Who uses it.**
- A GT developer, from the workbench image's UI: the Start card, the workbench tool, the work session tool.
- A script in the workbench image, through the object API (`GtLWorkbenchActivation workbench`, `GtLWorkSessionRequest`,
  `GtLWorkSession`; section 4.19 *Programmatic use*). A client can build its own New session UI on that API.
- The workbench agent, through the workbench tools (section 4.17 *Workbench agent, workbench tools and workers*), with
  a skill page, the Lepiter page "Agent Workbench: controlling work sessions (skill)", that teaches it the workbench
  when the user asks for it.
- A client package that extends it: its own image sources, Claude settings written for a session, Codex sign-in types,
  agent configuration writers, startup steps,
  profiles, cards. Section 6 describes these generically.

**What it supports.**
- Agent images from a GT release, a new local build, a copy of an installation, or an existing installation used in
  place.
- Two agents, Claude Code and Codex, each in a Terminal window or through ACP inside the agent image; or no agent
  (worker images). The agent and where it runs are two choices of a request (DEC-50).
- How the agent runs, per agent (DEC-51, DEC-57). Claude Code: one Claude folder per work session, `~/.claude` of the
  agent home by default or another the user chooses (`~/.claude-bedrock`, `~/.claude-custom`, …), whose own settings
  decide the provider; and, apart from it, the Claude settings the workbench writes for the session into the agent
  folder: none by default, or the Amazon Bedrock settings, offered only once a workbench setting lists them.
  Codex: its own login in a Codex home (`~/.codex` by default), or the model and provider of the Codex home's
  `config.toml` (its sign-in types). Codex has no Bedrock type yet.
- A GT window, no window yet (one can be opened later), or a headless image.
- No code moves between images: each image commits and pushes from its own repositories, and its own Epicea work is
  kept across Stop without saving, Kill, Refresh and Update.
- Agent image code: take the workbench image's code, take it if newer, or keep its own code (code version 5 or later).
- The agent image writes the agent configuration the workbench image renders.

**What it is not.**
- It does not save the workbench image, and it does not change global settings. It reads the `.claude.json` of the run's Claude
  folder and changes only the trust key of its own agent folders. Before each Codex launch it lists the MCP servers the
  run's Codex home would load and turns them off for that run (DEC-20). In the Codex home's `config.toml` it appends one trust table per agent folder
  of a Codex run in Terminal and removes exactly that table at delete.
- It does not share Iceberg repositories between images. Each image has its own. GT's Lepiter database lives in the
  account's documents folder, outside the installation, so the images of one account see the same one
  (`GtLCopyPlan`).
- It is not the usual way to create sub-agents. Workers in their own images are for when the user asks for them.
- It does not hard-code one agent. The agent kind is a strategy (`GtLAgentKind`); Claude Code and Codex are its two
  built-in coding agents (`GtLCodingAgentKind`), and a third one is a new subclass (section 6 *Extension points*).
- It runs on macOS and Linux, through one host seam (DEC-73). On Windows it refuses to enable, with the reason.

**Optional activation.** The code can be part of GT without the workbench being active.
- A setting saved with the image, off by default, enables it (`GtLWorkbenchEnablement`, DEC-43).
- While it is off, the workbench does nothing: no Start card, nothing at image start, no files, no processes.
- `GtLWorkbenchActivation enable` and `disable` switch it and refresh the home of every open world, so the card appears
  or disappears. The Coder of `GtLWorkbenchActivation` has the same toggle (section 3.4 *One workbench image per root,
  activation*).
- The workbench folder is `~/gt/workbench` unless the image chose another (`GtLWorkbenchActivation enableIn:`, the
  Workbench folder… dropdown of the Coder) or `GTL_WORKBENCH_ROOT` names one at the image start (section 3.3, DEC-61).

## 2. Glossary

| Term | Meaning | Class |
|---|---|---|
| Workbench | The root object and its API. It owns one root folder | `GtLWorkbench` |
| Root | The folder of a workbench (default `~/gt/workbench`) | `GtLWorkbenchLayout` |
| Workbench image | The GT image that runs the workbench | — |
| Agent image | The GT image of one work session | — |
| Work session | One task: an agent image, its services, its agent. One row of the list | `GtLWorkSession` |
| Profile | A template for new work sessions: a spec of prototype strategies | `GtLWorkbenchProfile` |
| Request | What the user asks for. It starts from a copy of a profile's template and is edited | `GtLWorkSessionRequest` |
| Request problem | Why the request cannot be created, or why an edit was refused, labelled with the part | `GtLRequestProblem` |
| Spec | What one work session is made of and runs with, resolved from its request and frozen at Create | `GtLWorkSessionSpec` |
| Descriptor | `session.json`: the spec plus the state that persists | `GtLWorkSessionDescriptor` |
| Strategy | A persisted part of a spec, written as a type and parameters | `GtLTypedRecord` |
| Typed record | Anything persisted as a type and parameters, never a class name: strategies, actions, settings. Types are per role (the record types); a record no class reads stays verbatim, unresolved | `GtLTypedRecord`, `GtLRecordTypes`, `GtLUnresolvedRecord` |
| Operation | One run of an operation kind on a target (DEC-64); a work session's operations are `GtLWorkSessionOperation`s, a subclass | `GtLOperation`, `GtLWorkSessionOperation` |
| Outcome | How an operation ended: done, failed, cancelled, refused, interrupted (read back without an end, its image no longer running it) or abandoned (its process was terminated, or this image stopped it), with a reason and a step | `GtLOperationOutcome` |
| Running elsewhere | An operation read back without an end while the image of its started line holds the lease; while the lease is not known it is liveness unknown, and plans on its target are refused | `GtLLeaseFact` |
| Target | What operations act on and are admitted per (a work session, the workbench, an installation): an id, resource keys, a journal, a fact source and an epoch | `GtLTarget` |
| Location | A place on a host as records hold it: a root name and a relative path, never a machine path; an empty path names the root. The operation environment resolves it, through its own roots first, then its host's, and a step hands its host the file it resolved | `GtLLocation`, `GtLOperationEnvironment>>#fileAt:` |
| Folder marker | The file `.folder-marker.json` that an action of the marker rule writes into the folder it creates: in progress before the first file, complete once the folder is whole, deleting once its delete started (written before the first entry goes, in place when the volume is full, also as a new file into a folder that holds none, deleted last, so a delete that stopped half way leaves a folder that says so; a folder that cannot be marked, on a volume too full for any write or in a folder that cannot be written, is not deleted, and the text names both causes). Its check never touches a folder without its marker, an interrupted run is cleaned up and done again, its undo deletes the folder only through the marker, and a copy of a folder whose marker is not complete is impossible. A delete from the trash marks the trashed folder the same way, so it is never moved back half deleted | `GtLFolderMarker`, `GtLMarkedFolderAction` |
| Single flight | A shared artefact (a download, an install) made once, also when several runners or images want it at the same time: one owner works under a lock file that names it, the others wait until the lock goes away or its owner is gone (judged again about once a second; a cancel ends the wait) and check again; the lock of an owner that is gone is taken over. An owner's token is in flight before it tries the lock, so no flight of its own image takes a new lock over. The owner releases its lock by a rename to a name of its own, then a delete there, so a lock a waiter made meanwhile is never taken for it | `GtLSingleFlight`, `GtLOwnedLock` |
| Action | What a step of a plan does, as a typed record with declared parameters; one read back of an unknown type is unresolved and never runs. An action names the host intent it needs, and a host that has not built it refuses the plan that holds it | `GtLAction`, `GtLUnresolvedAction` |
| Image endpoint | What the image actions act on: one image, its process identity, its installation, its start, its status, its control channel and its ends; an image that is a process of its host has a `GtLProcessImageEndpoint`, and a work session's is its image controller, a subclass | `GtLImageEndpoint`, `GtLProcessImageEndpoint`, `GtLImageAction`, `GtLImageController` |
| Planner | What turns a request of an operation kind into a plan from the facts it reads, one class per kind; it changes nothing | `GtLPlanner`, `GtLWorkSessionPlanner` and its subclasses, `GtLWorkbenchPlanner` |
| Plan facts | The lazy, memoised facts a planner reads from a target's fact source; those it read are the plan's basis | `GtLFacts`, `GtLFactSource` |
| Epoch | The count of operations admitted or ended on a target; a plan made at an older epoch is stale | `GtLTarget>>#knownEpoch` |
| Operation runner | The one runner of an image: it admits plans under one mutex and runs their operations | `GtLOperationRunner` |
| Operation environment | What the operations of one image share: host, ids, clock, waiter, runner, planners, targets, observers and the lease fact | `GtLOperationEnvironment` |
| Repair | An operation that repairs one that did not end done: Undo, Plan again, Retry or Accept as is; once one repaired it, the others are refused | `GtLOperation>>#undoPlanOn:`, `#planAgainOn:`, `#acceptAsIsPlanOn:`, `GtLTarget>>#plan:repairsTheLastOperationOfKind:` (what `GtLRetryPlanner` uses) |
| Check | What a step asks just before it runs: satisfied (skipped, with the outputs it would give), needed or impossible, with a reason | `GtLCheck` |
| Undo | What undoes a step, decided before the step runs and journaled first; an operation that fails or is cancelled undoes its own uncommitted steps; an Undo whose every pending undo can never run again is refused with the reason | `GtLAction>>#compensationIn:`, `GtLOperation>>#pendingCompensations`, `GtLAction>>#neverPossibleReasonIn:` |
| Commit point | A step after which a failure does not undo the steps before it | `GtLPlanStep>>#role` |
| Invariant checker | Seeded random sequences of plans, failures, terminates, restarts, lease moves and repairs, checked against the core's invariants | `GtLInvariantChecker` |
| Operation kind | What can be asked, a registry entry: key, label, gate, planner | `GtLOperationKind` |
| Menu item | An entry of a work session's Lifecycle or Actions menu, for one operation kind | `GtLWorkSessionMenuItem` |
| Lifecycle hook | A typed record of the spec that answers typed actions at fixed points of the plans (section 4.17) | `GtLLifecycleHook` |
| Plan | Data: a target, a kind, its basis and its steps (each a plan step: an action and its role); the plan shown before it runs (Inspect plan) is the plan that runs. Create's is the form's plan of the request | `GtLPlan`, `GtLPlanStep`, `GtLWorkSessionActionPlanElement`, `GtLWorkSessionCreatePlan` |
| Owned process | A process that a step of an operation started and owns (`own:`) until it hands it over; the operation stops what it still owns when it fails, is cancelled or ends | `GtLOperation>>#ownedProcesses` |
| Step | One step of an operation. Its record is its trace. A plan step (data: an action and its role) runs as a step, which hands its action the host, the waits and the outputs, and its events tell its state (step run) | `GtLPlanStep`, `GtLOperationStep`, `GtLStepRecord`, `GtLStepRun` |
| Gate (operation gate) | The states and conditions that allow an operation kind; the Menu items view says why not | `GtLOperationCondition` |
| Entry gate | What lets an entry point reach a workbench: the enablement for the image's own, an activation for another root; nil while disabled | `GtLWorkbenchActivation class>>#entryGateOf:` |
| Facts | One immutable probe result of a work session | `GtLWorkSessionFacts` |
| State | A row of the state table | `GtLWorkSessionState` |
| Glance status | The badge derived from the status | `GtLGlanceStatus` |
| Journal | The append-only `journal.jsonl` of a target (a work session's in its folder, the workbench target's at the root): the required record of its operations' events and of the lines of no operation, rotated by groups into `journal.1.jsonl` and read tolerantly | `GtLJournal`, `GtLJournalReading` |
| Monitor | The only background worker of a workbench | `GtLWorkbenchMonitor` |
| Lease | `lease.lock`: one workbench image may write a root | `GtLWorkbenchLease` |
| Enablement | The image's setting that makes the workbench active, off by default; also the entry gate of the image's own workbench | `GtLWorkbenchEnablement` |
| Root choice | What decides the folder (root) of the image's workbench: `GTL_WORKBENCH_ROOT`, the folder chosen in the image, the code's layout; it also judges a folder offered for the choice | `GtLWorkbenchRootChoice` |
| Activation | What starts and stops a workbench with the image: lease, scan, monitor, workbench tools service | `GtLWorkbenchActivation` |
| Agent kind | The kind of agent a work session runs: Claude Code, Codex, a script (examples) | `GtLAgentKind`, `GtLCodingAgentKind`, `GtLClaudeCodeAgentKind`, `GtLCodexAgentKind` |
| Run mode (launch mode) | Where and how a run is launched: Terminal, ACP, detached, none. The form and the tools say run mode | `GtLAgentLaunchMode` |
| Agent settings | What an agent starts with: model and the agent's own settings | `GtLAgentSettings`, `GtLClaudeCodeSettings`, `GtLCodexSettings` |
| Setup type | One choice of how an agent runs that the workbench offers: Claude Code's Claude settings types (None, Bedrock), Codex's sign-in types | `GtLAgentSetup`, `GtLAgentKind class>>#setupTypeRoot` |
| Claude setup ("How Claude Code runs") | The Claude folder of a Claude Code session and, by its class, the Claude settings the workbench writes for the session: None (the default, choice `none`, writes nothing) or Bedrock (`bedrock`) | `GtLClaudeSetup`, `GtLNoSettingsClaudeSetup`, `GtLBedrockClaudeSetup` |
| Claude settings written for the session | What the workbench writes into the agent folder's `.claude/settings.local.json` apart from hooks, MCP and the configuration parts: nothing (None) or the Bedrock keys; one choice per session | `GtLClaudeSetup>>#settingsEntries` |
| Sign-in type (Codex setup) | How Codex reaches its model: its login in a Codex home, or the Codex home's config | `GtLCodexSetup` |
| Setup types offered | The workbench setting per agent kind (its keys keep their first names): `claudeSignInTypes` (the Claude settings types: the Claude settings the workbench can write for a session), `codexSignInTypes` (Codex's sign-in types); the first is a new request's choice | `GtLSetupTypesSetting` |
| Conversation | One agent conversation (Claude's session id, Codex's thread id) | `GtLAgentConversation` |
| Run | One launch of the agent for a conversation | `GtLAgentRun` |
| Turn | One prompt and what the agent did for it, up to its end | `GtLAgentTurn` |
| Last answer | The text of the current conversation's last ended turn, or the answer a run's event reported when newer; one source for the Last answer view, the card, the Chat and the workbench tools' `lastAnswer` | `GtLWorkSession>>#lastAnswer`, `GtLAgentAnswer` |
| Transcript | The agent's JSONL record of a conversation: Claude's `projects/<slug>/<id>.jsonl`, a Codex rollout. Read by gt4llm's entry reader of the agent's format into `GtLAgentActivityBuilder` | `GtLTranscript`, `GtLAgentActivityBuilder` |
| Rollout | Codex's transcript, `$CODEX_HOME/sessions/YYYY/MM/DD/rollout-<time>-<id>.jsonl`, read through the same entry reader into `GtLAgentActivityBuilder` | `GtLCodexHome`, `GtLAgentActivityBuilder` |
| Activity | What a conversation's transcript says | `GtLAgentActivity` |
| Agent folder | The agent's working directory (`CLAUDE.md`, `.claude/`, `.mcp.json` for Claude; `AGENTS.md`, `.agents/skills`, `.codex/` for Codex) | `GtLAgentFolder` |
| Manifest, record | What each writer of an agent folder owns | `GtLAgentFolderManifest`, `GtLAgentFolderRecord` |
| Claude folder | The folder Claude Code runs with (`CLAUDE_CONFIG_DIR`): its login, user `settings.json`, skills and the transcripts the conversations come from. `~/.claude` of the agent's HOME by default, set with no `CLAUDE_CONFIG_DIR`; another one when chosen (the request, a profile, the workbench setting `claudeFolder`) | `GtLClaudeSetup>>#claudeFolder`, `GtLClaudeFolder` |
| Codex home | Codex's configuration folder, `CODEX_HOME` (`~/.codex` by default): `config.toml`, `auth.json`, the rollouts | `GtLCodexHome` |
| Conversation store | The conversations an agent's own store keeps, for a new work session to continue | `GtLAgentConversationStore` |
| Chat | What a conversation shows: its turns and their states, from a chat source | `GtLConversationChat`, `GtLTurnState` |
| MCP delivery | How a run's MCP servers reach the agent | `GtLMcpDelivery`, `GtLCodexMcpDelivery` |
| Agent's own MCP servers | The MCP servers the agent would load from its own configuration (a Codex home's `config.toml`), listed before a Codex launch and turned off for the run by default | `GtLAgentOwnMcpServers`, `GtLReadOwnMcpServersAction` |
| Rendered agent configuration | `agent-configuration.json` in the session folder: what the workbench image renders for the agent folder, which the agent image writes at every start | `GtLRenderedAgentConfiguration` |
| Host | The operating system as both images use it, one object per system; steps ask it for intents, and a system it has not built refuses each with the capability it lacks | `GtLHost`, `GtLHostService` |
| Agent image environment | What an agent image's startup binds to: its services and files, faked in the examples | `GtLAgentImageEnvironment` |
| Registry | `registry/` under the root, where hooks drop records | `GtLWorkbenchLayout>>registryDirectory` |
| Port claim | A port that a work session holds on to | `GtLPortClaim` |
| Port plan | The ranges and avoided ports an agent image may fall back to | `GtLPortPlan` |
| Agent image code | How the workbench code reaches an agent image, a code policy of the spec: Take the workbench image's code, Take it if newer, Keep its own code | `GtLCodePolicy` |
| Code version | The number of the workbench code an image carries: what the workbench image relies on in the image; 5 since process start times read in UTC, and the oldest an agent image may keep as its own | `GtLStartupRun class>>codeVersion` |
| Bootstrap export | The Tonel export an agent image loads | `GtLBootstrapExport` |
| Image contract | The versions of the files each side writes for the other | `GtLImageContract` |
| Own work | An agent image's own Epicea changes since its first start, read from its stores on disk | `GtLWorkSessionEpiceaStores` |
| Worker | An agent image with no agent, used by another agent | `GtLWorkerOrchestrator` |
| Workbench agent | The workbench image's own agent | `GtLWorkbenchAgent` |
| Workbench tools | The MCP tools of the workbench image | `GtLWorkbenchTool` |
| Skill part | A Lepiter page written as a skill into an agent folder (`.claude/skills` or `.agents/skills`) | `GtLLepiterSkillPart` |

## 3. Architecture

### 3.1 The packages

| Package | Runs in | Holds |
|---|---|---|
| `Gt4Llm-Host` | the workbench image and every agent image | The host (`GtLHost` and its services, section 4.16), with `GtLCommand`, `GtLProcessResult` and `GtLShellDialect`. Files and formats: `GtLAtomicFile` (with the `DiskStore` and `MemoryStore` extensions it calls), `GtLOwnedLock`, `GtLSafeDeletion`, `GtLProcessIdentity`, `GtLFileFormat` with its migrations and readings, `GtLJsonFile`, `GtLPersistedKeys`, `TGtLKeepsUnknownKeys`; the step records and trace entries (`GtLStepRecord`, `GtLCurrentStepRecord`, `GtLTraceEntry` and its subclasses, `GtLTraceCommand`). Plain Pharo and `GtExternalProcessBuilder` |
| `Gt4Llm-Operations` | the workbench image and every agent image | The operation core (DEC-64 to DEC-68): plans of typed actions (`GtLPlan`, `GtLPlanStep`, `GtLAction`), planners and facts, the runner, operations and their steps, the journal, the lease fact, outcomes, requesters and waits; the typed records: `GtLTypedRecord`, `GtLRecordTypes`, `GtLUnresolvedRecord`; the locations (`GtLLocation`) and the views of a step (Trace, Intent). Plain Pharo with Phlow views; processes and other files through its environment's host, and the journal writes its own files |
| `Gt4Llm-Operations-Beacon` | the workbench image, and an agent image that has GT's Beacon | Beacon signals of the operations and their steps (`GtLSignal` and its subclasses, start and end typed for GT's `GtBeaconEventsGrouper`) and of host calls; the observer that emits them (`GtLBeaconObserver`), the log file (`GtLBeaconLogFile`), the tolerant reader (`GtLBeaconLogReader`) and the grouper per operation (`GtLEventsGrouper`). Needs only Host, Operations and GT's Beacon; Host finds it by name (`GtLHostService class>>#callSignals`) |
| `Gt4Llm-Operations-Images` | the workbench image | The generic image actions (`GtLImageAction` and its subclasses: start, wait until ready, connect the channel, evaluate, interrupt, save and quit, quit, kill, wait for the exit) on an image endpoint (`GtLImageEndpoint`; `GtLProcessImageEndpoint` for an image that is a process of its host: spawn, installation lock, kill of a confirmed identity, wait for the exit), a target that holds one image (`GtLImageTarget`) and the installation lock (`GtLInstallationLock`, its file name chosen by its creator); the installation actions on locations (the core's `GtLLocation`): the room check (`GtLCheckDiskSpaceAction`), the download (`GtLDownloadAction`, one at a time through the single flight on its lock, `GtLSingleFlight`), the unpack (`GtLUnpackAction`) and the copy of a tree (`GtLCopyTreeAction`) under the marker rule (`GtLMarkedFolderAction`, `GtLFolderMarker`) with their undo (`GtLDeleteMarkedFolderAction`), the move to a trash folder (`GtLMoveToTrashAction`, undone by `GtLMoveBackFromTrashAction`) and the delete from it (`GtLDeleteFromTrashAction`); the workbench installs with them |
| `Gt4Llm-Workbench-AgentImage` | the workbench image and every agent image | The descriptor and spec, the strategies, the formats of the session's files and the image contract, the startup run and its steps, the agent-folder core (manifest, records, Claude settings files, configuration writers and plans, the rendered configuration `GtLRenderedAgentConfiguration` and the built-in writer `GtLWorkbenchConfigurationWriter`), the ACP session driver, the replay of the session's own Epicea work, port plan; `GtLWorkbenchPackages`, which reads the workbench's packages from the baseline |
| `Gt4Llm-Workbench` | the workbench image | The workbench, work sessions, operations, monitor, agents and launch modes, image sources, UI, workbench tools; the renderer of the agent configuration (`GtLAgentConfigurationRenderer`); the Beacon signals of launches, MCP tool calls, monitor cycles, the lease and the ports (`GtLLaunchSignal`, `GtLMcpToolCallSignal`, `GtLMonitorCycleSignal`, `GtLLeaseSignal`, `GtLPortSignal`) |
| `Gt4Llm-Workbench-ExampleClient` | an agent image whose spec names it | The example client's startup step (`GtLExampleClientStartupAction`) and writer of the agent configuration (`GtLExampleImageConfigurationWriter`), a client package of its own: the group `ExampleClient` of the baseline |
| `<package>-Examples`, one per package above but the example client's, and one for `Gt4Llm-Workbench-Requirements` | the workbench image, with the group `Examples`; never an agent image | The examples of its package, tagged by the topic they exercise as the package's classes are, with the fakes, fixtures and example actions they use in the tag `Support`: Host's `GtLFakeHost` and `GtLFakeProcesses`; the core's example actions and planners, `GtLOperationExampleFixtures` and the invariant checker; Operations-Beacon's example signals and loggers; Operations-Images' example launcher (`GtLExampleLauncherPlanner`, `GtLExampleLauncherEndpoint`, `GtLLauncherExamples`) and the examples of the shipped actions (`GtLInstallReleaseExamples`, `GtLInstallReleaseRepairExamples`); the agent-image package's `GtLFakeAgentImageEnvironment`; the workbench's fakes of section 7, its client-shaped examples and example-only choices (`GtLScriptAgentKind`, `GtLTimestampNamingPolicy`, `GtLExampleClientMcpDelivery`, `GtLSynchronousScheduler`, `GtLSteppedScheduler`). The methods of production classes that only examples send are extension methods of the examples package (`GtLWorkbenchActivation class>>#useEnablement:during:`). Each requires its package and the examples packages it uses |

The packages form no cycle: `Gt4Llm-Operations` needs `Gt4Llm-Host`; `Gt4Llm-Operations-Beacon` needs Operations;
`Gt4Llm-Operations-Images` and the agent-image package need Host and Operations; the workbench package needs all of
them. Host, Operations and Operations-Images are generic: they
name no class of gt4llm and nothing of a workbench package above them, so a GT image launcher can load them without
the workbench. The examples packages follow the same order: Host's requires Host; Operations' Operations and Host's
examples; those of Operations-Beacon and Operations-Images their package and the examples of Host and Operations; the
agent-image package's its package and the examples of Host and Operations (and gt4llm's
`Gt4Llm-AgentSessions-Examples`); the workbench's the workbench, the example client package and the
examples of Host, Operations, Operations-Beacon and the agent-image package (and gt4llm's `Gt4Llm-AgentSessions-Examples`);
the requirements' the requirements package and the workbench's examples. No other package names a class of an examples
package in its code or sends a selector that only an examples package implements, so `Core` loads and runs without them (`GtLWorkbenchRepositoryExamples>>#examplesAreInTheirOwnPackages`).

Every agent image loads Host, Operations and the agent-image package, plus Operations-Beacon when it has GT's Beacon,
the **agent-image packages** (`GtLWorkbenchPackages class>>#agentImagePackageNames`: the agent-image package and what it
requires in the baseline, and the optional agent-image packages, `optionalAgentImagePackages`),
so these are **self-contained** (rule 27): none of their
methods, extension methods included, names a class of another workbench package or sends a selector that only another
workbench package implements. The example `agentImagePackagesNeedNoOtherWorkbenchPackage` checks this and the generic
packages' rule, and `agentImageExportHoldsEveryPackageItNeeds` checks the export an agent image loads. They must also work
in older GT releases (v1.1.721 is the default release tag, `GtLWorkbenchProfile class>>defaultReleaseTag`). Methods that need a work session are workbench-package
extensions of agent-image-package classes. For example, `GtLAgentFolder` is in the agent-image package, and its `prepareFor:`
extension is in the workbench package.

**The repository.** The packages, these documents (`doc/`) and the Lepiter database (`lepiter/`) are the public
repository gt4llm-workbench (DEC-58); the package names stay those of the time they lived in gt4llm.
- `BaselineOfGt4LlmWorkbench` lists only its packages, each after the ones it requires: `Gt4Llm-Host`,
  `Gt4Llm-Operations` (requires Host), `Gt4Llm-Operations-Beacon` (requires Operations), `Gt4Llm-Operations-Images` and
  `Gt4Llm-Workbench-AgentImage` (require Host and Operations), `Gt4Llm-Workbench` (requires Operations-Beacon,
  Operations-Images and the agent-image package), `Gt4Llm-Workbench-Requirements` (requires the workbench) and
  `Gt4Llm-Workbench-ExampleClient` (requires the agent-image package), then the examples package of each, which requires
  its package and the examples packages it uses; the group `Core`, every package a workbench image
  runs, is the first six, the group `ExampleClient` holds the example client package, the group `Examples` every
  examples package, and `default` adds the requirements package, `ExampleClient` and `Examples`. It names no baseline of GT or gt4llm: it is loaded with Metacello into a GT that already has gt4llm
  (`Gt4LlmCore`, `Gt4Llm-AgentSessions`, `Gt4Llm-ACP`), so loading it never fetches GT's or gt4llm's code. GT's
  baselines do not load it. No class definition of its packages names a class of `Gt4Llm-AgentSessions`, so it loads
  on an older GT too, where its activation refuses (`GtLWorkbenchActivation>>#startUp`).
  `BaselineOfGt4LlmWorkbench>>#project` is atomic (`loadType: #atomic`): Metacello loads the packages in one load, so
  a class moved between them keeps its instances.
- `GtLWorkbenchLepiterRegistration current register` registers the Lepiter database explicitly: `current` finds the checkout of the repository that Iceberg holds the package
  `Gt4Llm-Workbench` in (whatever its folder is called), `register` adds its `lepiter/` to the image's logical
  database with `addDB:` and its URL to the registered ones (`addRegisteredUrl:`), relative to the image directory
  (`{imageDirectory}`) when the checkout is inside it, so that a copy of the installation opens its own checkout. It
  does nothing when the logical database has the checkout's database already (by the uuid or name of its
  `lepiter.properties`; without a readable checkout, by the name "Agent Workbench"), never reloads the logical
  database, opens nothing, and answers itself with the outcome, which names the database found and where it is from
  (view Facts). No lookup calls it; the note of a missing skill page whose title starts
  with "Agent Workbench:" names it (`GtLLepiterSkillPart>>#registrationHint`).
  `BaselineOfGt4LlmWorkbench class>>#loadLepiter`, the name other baselines use for the same, answers
  `GtLWorkbenchLepiterRegistration current register`.
- The files of the repository are found the same way: `GtLRequirementCatalog>>#repositoryLocationIn:` takes the
  checkout of the first repository that holds one of the catalog's packages.
- **The baseline is the one list of the workbench's packages.** `GtLWorkbenchPackages` reads it by name: the workbench
  packages (`workbenchPackageNames`: the baseline's, less those of a group `ExampleClient`, and the former
  `Gt4Llm-Workbench-Session`), which follow the agent image code policy together in the startup script
  (`GtLStartupScript>>#workbenchPackageNames`) and tell whether GT ships the workbench
  (`GtLWorkbenchImageGtBase class>>#workbenchNames`); the agent-image packages a spec bootstraps
  (`agentImagePackageNames`); and the packages of the requirements coverage (`GtLRequirementCatalog class>>#workbench`).
  So a workbench image has the baseline loaded; a Tonel export of the workbench holds it (`tools/export.st`).

An agent image loads the bootstrap packages when it takes the workbench image's code (section 4.15 *Agent image code and
the image contract*): the agent-image packages, plus the client packages the spec names and the package of every
image-side strategy (`GtLWorkSessionSpec>>#bootstrapPackages`). The export holds `Gt4Llm-Operations-Beacon`; the
startup script skips it in an image without GT's Beacon (the six Beacon classes its class definitions name,
`GtLWorkbenchPackages class>>#optionalAgentImagePackages`, tested by `GtLStartupScript>>#optionalPackagesSource`), and an image that keeps its own code never loads it. An agent image never
loads `Gt4Llm-Workbench`: the workbench image renders the agent configuration into `agent-configuration.json` at every
start, and the built-in writer, `GtLWorkbenchConfigurationWriter`, is in the agent-image package and writes the agent
folder from that file. An image-side strategy in a workbench package that agent images do not load is a problem of the
spec (`GtLWorkSessionSpec>>#imageSideStrategyProblems`), never a bootstrap package. The startup script loads them with one
`MCMultiPackageLoader` and then drops the pragmas of the classes the load made obsolete, since it may load over older
workbench code (section 4.15).

### 3.2 Workbench image and agent images

```
workbench image (the Core packages: Host, Operations, -Beacon, -Images, -AgentImage, Workbench)
 ├─ GtLWorkbench ── catalog ── GtLWorkSession* ── GtLImageController ── control channel (PharoLink) ─┐
 │                └─ monitor (probes, hook records, transcripts)                                    │
 ├─ workbench tools server (GtLWorkbenchToolsService) ◀── workbench agent (~/gt/Claude-workbench)   │
 └─ UI: Start card, workbench tool, work session tool                                               │
                                                                                                    ▼
agent image (the workbench image's code or its own)                agent (Claude Code or Codex)
 ├─ GtLStartupRun (startup.st): the startup operation (MCP server, PharoLink, world marks) ◀── MCP ── Terminal / ACP tab
 ├─ writes the agent folder from agent-configuration.json, which the workbench image renders
 └─ writes startup-status.json, pulse.json, Epicea baselines, logs/agent-image-journal.jsonl; reads session.json
```

- Each agent image is a separate GT installation. The workbench image spawns its VM and passes `startup.st` and
  `GTL_WORK_SESSION_DESCRIPTOR` (`GtLImageController>>imageCommand`). The image writes its status file and the workbench image
  waits for it (DEC-02).
- The workbench image talks to a running image only through its control channel, PharoLink (DEC-03).
- The agent talks to its image through the image's own MCP server (DEC-04). It talks to the workbench image only through
  hooks (DEC-06) and its transcript (DEC-05). A Codex run without hooks talks through its rollout only (DEC-53).
- Several workbenches can live in one image. The image's own workbench is made by its enablement only
  (`GtLWorkbench class>>default` is the private maker); scripts reach it through `GtLWorkbenchActivation workbench`.
  A script or an example builds another one with `GtLWorkbench root:environment:`.

### 3.3 The root folder

`GtLWorkbenchLayout` (default `~/gt/workbench`; a client may add a class-side method with a higher
`<gtLWorkbenchLayout: n>`). The root of the image's workbench is decided in one place, `GtLWorkbenchRootChoice>>#layout`
(DEC-61), in this order:

| Order | Root | Where it comes from |
|---|---|---|
| 1 | the folder `GTL_WORKBENCH_ROOT` names | the environment of this image start (scripts, builds), checked like a typed folder; a refused one is skipped, with its reason in the Folder row and the dropdown; a start without it goes back to 2 |
| 2 | the folder chosen in this image | `GtLWorkbenchActivation enableIn:` or the Workbench folder… dropdown; kept by `GtLWorkbenchEnablement>>#chosenRoot` and saved with the image |
| 3 | the root of the code's layout | `GtLWorkbenchLayout current`: `~/gt/workbench`, or a client layout's root |

Whatever decides the root, the other names of the code's layout stay (`GtLWorkbenchLayout>>#withRoot:`).
`GtLWorkbench class>>#default` makes the image's workbench on that layout (`GtLWorkbenchEnablement>>#workbenchLayout`);
at every image start (after the activation is reset) and at an `enable` of a disabled workbench it follows the root
decided then (`GtLWorkbenchEnablement>>#followTheRootChoice`); a workbench it replaces is deactivated, with a reason
that says where the image's workbench went (`GtLWorkbenchEnablement>>#useWorkbench:`). `GtLWorkbenchActivation root` answers the folder in use, `rootChoice`
what decided it. Under the root:

| Path | Content | Writer |
|---|---|---|
| `lease.lock` | the lease | the workbench image |
| `settings.json` | `GtLWorkbenchSettings` | lease holder |
| `categories.json` | `GtLWorkSessionCategories` | lease holder |
| `journal.jsonl`, `journal.1.jsonl` | the workbench journal (the workbench target's) and its older generation (Create and Delete journal here); during a rotation also `journal.rotating.jsonl`, `journal.1.jsonl.new` and its lock `journal.rotation.lock` | lease holder |
| `sessions/<folder>/` | one work session (section 4.13 *Files and formats*) | workbench image; image writes its own files |
| `agents/<folder>/` | agent folders the workbench created | the agent image writes the agent configuration; the workbench image the manifest, trust and what a launch writes (section 4.9) |
| `downloads/` | releases, installer, ACP adapters (`downloads/acp/<package>@<version>`: `claude-agent-acp`, `codex-acp`) | single flight |
| `exports/<digest>/` | bootstrap exports | workbench image |
| `registry/` | hook records | hooks of agent runs |
| `measurements/` | monitor measurements | monitor |
| `logs/` | the workbench image's Beacon files `beacon-workbench-<VM session>-<instance>.jsonl`, and `logs/sessions/<name>/` with the Beacon files kept from deleted work sessions; never deleted | lease holder |
| `backups/format-migration-<stamp>/` | copies of older-format files before their first write | workbench image |
| `trash/` | folders being deleted | workbench image |

The workbench agent's folder is outside the root (`GtLWorkbenchLayout>>workbenchAgentFolder`): `~/gt/Claude-workbench` for
the root of the code's layout, and beside any other root `<parent>/Claude-workbench-<root name>`, so that two workbench
images on two roots never share its `.mcp.json` (DEC-61); the setting `workbenchAgentFolder` decides when set.
Files with secret values go into a private directory outside every session folder: one per root, under the temp
directory (`GtLWorkbench>>privateDirectory`). Before a secret is written below it, the directory is made the user's
only (mode 700) and every folder of its real path is checked (`DiskStore>>#gtlEnsurePrivateDirectory:`): each belongs
to the user or to the system, and one that other accounts may write to is sticky; otherwise nothing is written
("… may be changed by other accounts: no secret is written below it"). The sweep of leftover environment files
removes the directory when it is empty (`GtLWorkbench>>#sweepAgentEnvironmentFiles`).

### 3.4 One workbench image per root, activation

- **Lease.** `GtLWorkbenchLease` is `lease.lock`, created exclusively. The holder is a random id plus the VM session
  id, so a copy of the workbench image is not the holder. The holder renews it once per monitor period, in a
  process of its own, so that a long monitor tick never lets it go stale. A renewal the system refused to write keeps
  the lease while `lease.lock` still names this image: the failure is one of the monitor's errors, and the next
  period renews again (`GtLWorkbenchLease>>#renewMine:`). A stale lease is taken
  over by a rename after a check. Only the holder writes under the root (`allowsWriting`), and the lease is the write
  policy of every journal of the root. Only the holder runs operations: the monitor notes the lease in each cycle
  (`GtLWorkbench>>#noteLease`, `GtLOperationEnvironment>>#noteLease:`), another holder noted, stale or not, stops this
  image's operations at once without undo, and a holder change makes every target read its journals again. Taking the
  lease is not an operation; once it is held, the workbench journal gets one `leaseTaken` line, which names the stale holder it was taken from (null when it took no stale lease over). Another workbench image is
  read-only and says why (`GtLWorkbench>>readOnlyReason`) (DEC-01).
- **Enablement** (DEC-43). Whether the workbench is active in an image is a setting of that image, saved with it and
  off by default: `GtLWorkbenchEnablement`, kept by `GtLWorkbenchActivation class>>#enablement`. Loading the code into
  GT activates nothing. The class side of `GtLWorkbenchActivation` is the utility:

  | Message | What it does |
  |---|---|
  | `isEnabled` | whether the setting is on |
  | `enable` | turns it on, registers the startup handler, activates the image's workbench and refreshes the home of every open world (`GtWorld requestAllInstancesHomeUpdate`), so the Start card appears. Answers the workbench, or nil in an agent image |
  | `enableIn:` | enables on a folder (a path or a folder reference), made when missing, and keeps it as the image's choice. Enabled on another folder it switches: `disable` there, a new workbench on the new root with the same environment becomes the image's (`Default`, the activation), `enable` activates it, reading the work sessions there. Refused with `GtLWorkbenchRootRefused` and nothing changed for a relative path, a file, a folder inside a workbench's `sessions/` or `agents/`, while `GTL_WORKBENCH_ROOT` decides, while operations run or work sessions of the current folder live, and while another live workbench image holds the new folder. A switch that fails after the disabling (the enabling fails, or another workbench image took the new folder's lease meanwhile) puts the old choice and the old workbench back, enables the old folder again when it was enabled (a disabled one keeps its reason) and is refused with the reason; only a switch that succeeded deactivates the old workbench with the moved reason. No file moves: the old folder keeps its work sessions and their files, only its `lease.lock` is removed (a disk measurement started before may still finish writing its files); it can be chosen again |
  | `root`, `rootChoice` | the folder of the image's workbench, enabled or not; what decided it (`GtLWorkbenchRootChoice`) |
  | `enableAtNextStart` | for build scripts: turns it on and registers the handler, but the entry gate answers nil until the image starts again, so the build image takes no lease before its save |
  | `disable` | stops the workbench tools service (its port stays in the settings), applies the quit policy, stops the monitor, withdraws the lease, unregisters the handler and refreshes the homes. Refused with `GtLWorkbenchDisableRefused` while operations run (a work session's, or one of the workbench, such as Stop all, Delete unused or a setting change); answers at once when already disabled; answers what is left running |
  | `disableStoppingOperations` | cancels the running operations first, then disables; one that does not end within the Stop all timeout ends abandoned, since the lease is withdrawn before it ends |
  | `enablement`, `entryGateOf:` | the image's enablement; the entry gate of a workbench (the enablement for the image's own, an activation for another root) |

  - While a disabling runs, `enable`, `enableAtNextStart` and a second `disable` signal `GtLWorkbenchEnablementBusy`.
    During it the lease is *being withdrawn*: only the quit policy's shutdowns are admitted. Stop all at quit and
    disable runs before the lease is released, so its journal lines are written.
  - The Coder of `GtLWorkbenchActivation` has a "Workbench enabled" / "Workbench disabled" toggle (a class action), a
    "Workbench folder…" dropdown (`GtLWorkbenchRootFormElement`: the folder in use and what decided it, a field with
    that folder, what a typed folder holds or why it is refused, and Enable, or Switch while enabled, with a note that
    a switch disables the workbench on the current folder and is refused while its work sessions or operations run;
    the toggle never asks for a folder) and an Enablement view, whose Folder row names the folder and what decided it. Turning it on enables in a protected background process, so the activation (lease, scan,
    monitor) never blocks the UI; `enable` in a script stays synchronous. Turning it off runs a `GtLWorkbenchDisabling`
    in the background, which shows what was left running, or the refusal with a "Cancel them and disable" action.
  - For all workbench images of an account, a Pharo startup script may hold
    `Smalltalk at: #GtLWorkbenchActivation ifPresent: [ :aClass | aClass enable ]`. It runs after the image's startup
    list, so only `enable` belongs there, and only on an account whose GT images are workbench images. No workbench
    code reads a preference file.
- **Disabled** means, for every entry point:
  - the startup handler is not registered, and a registration left by an earlier version returns at once;
  - the Start card is a `GtLAbsentHomeCard`, which GT's Start section drops because it `isEmpty`;
  - the entry gate (`GtLWorkbenchEnablement>>#activatedWorkbench`) answers nil before any workbench is made, so no file is
    read or written and no process starts;
  - the workbench tools and the workbench tools service refuse with the reason (`GtLWorkbenchEnablement>>#disabledReason`);
  - a workbench that was active refuses to act: its lease is withdrawn (`GtLWorkbenchLease>>#withdrawBecause:`), so
    the queue, Create, settings changes, spawns and the monitor refuse with the reason. Open tools are told
    (`GtLWorkbenchDeactivated`; `GtLWorkbenchDeactivationLifted` when it is activated again) and show it, with
    New session disabled;
  - a disabled workbench holds nothing that is not on disk: activating it again reads its settings, its work sessions
    with their conversations and journals, its journal and its lists of conversations to continue again, and the
    monitor probes at its next tick (`GtLWorkbench>>#forgetWhatWasReadFromDisk`). So a workbench an earlier version
    made and disabled works after a load, also when the image was saved and started again in between. The open
    workbench tools and the Start card keep the same workbench; an open work session tool keeps the row it showed
    until it is opened again.

  A workbench a script builds on another root is not gated by the setting; it has its own activation
  (`GtLWorkbenchActivation activate:` and `deactivate:`, section 4.19 *Programmatic use*).
- **Migration.** An earlier version registered the startup handler at every load. Where the image's enablement is made
  (`GtLWorkbenchEnablement>>#migrateAnEarlierVersion`), an image whose default workbench is active stays enabled and
  adopts that workbench (`existingActivation`); elsewhere the old registration is removed and the image stays
  disabled.
- **Loading into a running workbench image.** A workbench image holds objects of the earlier code: the workbench, its work
  sessions and operations, the draft request, the enablement. After a load their new slots are nil, so every slot
  added to such an object reads nil safely, as the earlier behaviour (for example an operation whose end-told flag is
  nil counts as told once it has ended). Load while no operation runs, and reopen the
  open workbench tools after loading.
- **Activation.** While enabled, `GtLWorkbenchActivation` is a SessionManager handler.
  - At image start it resets the state the snapshot brought back (`GtLWorkbenchEnablement>>#resetAfterImageStart`:
    the activation's environment variables, the monitor, the lease, and what the workbench's environment read of the
    saving machine, `GtLWorkbenchEnvironment>>#resetAfterImageStart`) and activates the image's workbench (`activateAtImageStart`), unless this is an agent image (of a work session or a
    worker) whose spec does not manage sessions. An activation saved from an earlier session is reset at the entry gate
    (`resetIfFromAnEarlierSession`).
  - It then announces `GtLWorkbenchActivated` and rebuilds the homes. Saved home cards rebind to the new workbench.
  - `GtLWorkbench>>activate` takes the lease, sweeps the trash, scans the descriptors, sweeps leftover agent
    environment files, starts the monitor and restores the workbench tools service when `workbenchToolsPort` is set.
- **Quit policy.** On quit, the monitor stops and the quit policy applies. Running work sessions stay running and are
  adopted at the next start, unless `stopWorkSessionsOnQuit` or the one-shot `stopAllAtNextQuit` says to stop them
  (`GtLStopAll`). Then the lease is released. `disable` runs the same steps
  (`GtLWorkbenchActivation>>#deactivateBecause:cancellingOperations:`) and then withdraws the lease, also when a step
  failed.

## 4. Object model

### 4.1 Workbench, catalog, settings, layout

- **`GtLWorkbench`** is the root of the model and of the API.
  - It holds the layout, the profiles, the catalog, the environment, the port allocator, the settings, the monitor,
    the lease, the capacity, the operation registry, the workbench tools service, the categories and the
    New session draft (`newSessionDraft`).
  - Its public API answers operations, never remote results. A mutating call of a work session goes through its
    queue; the workbench's own operations (Stop all, Delete unused, a change of a setting) run on the workbench target.
- **`GtLWorkSessionCatalog`** scans `sessions/*/session.json`.
  - Rows are keyed by folder. A copied folder is its own row. A folder that went away takes its row with it.
  - An unreadable descriptor, one of a newer format, or one that names another folder becomes a problem row, never an
    empty list.
- **`GtLWorkbenchProfile`** is a template.
  - Built-in profiles are class-side methods with `<gtLWorkbenchProfile: n>`. A client adds its own the same way.
  - A request copies the template once. A profile is never looked up again.
  - `GtLWorkbench>>defaultProfile` is the first profile: the local build (priority 5). The New session form and
    `newRequest` start from it.
  - `GtLWorkbench>>quickStartProfile` is the first one that is quick to provision and has no problems
    (`GtLWorkbenchProfile>>#isForQuickStart`), which is "GT release + Claude in Terminal". The workbench tool `launchWorkSession` uses it when no `profileName` is given, and `listProfiles` marks it.
  - A profile is an agent × a run mode × an image source: `GtLWorkbenchProfile class>>#templateFrom:agent:launchMode:`
    and `addAgent:launchMode:to:` build the template (`claudeInTerminalTemplateFrom:` and
    `claudeThroughAcpTemplateFrom:` forward to them). A built-in template stores no setup: a request takes the
    first choice the workbench offers (`GtLCodingAgentKind>>#completeIn:environment:`), for Claude Code with the
    workbench's Claude folder (section 4.8 *Agents*).
  - Built-in profiles, in order:

    | n | Profile |
    |---|---|
    | 5 | GT local build + Claude in Terminal |
    | 10 | GT release + Claude in Terminal |
    | 15 | GT release + Claude through ACP |
    | 20 | GT local build + Claude through ACP |
    | 25 | GT local build + Codex in Terminal |
    | 26 | GT release + Codex in Terminal |
    | 27 | GT release + Codex through ACP |
    | 28 | GT local build + Codex through ACP |
    | 35 | Copy of an installation + Claude in Terminal |
    | 40 | Existing installation + Claude in Terminal |
    | 50 | Worker image (no agent) |
    | 60 | Image only |

- **`GtLWorkbenchSettings`** is `settings.json`. A `settings.json` that cannot be read (it does not parse) is a
  problem, as a journal line or a `session.json` that cannot be read: the workbench is made on the default settings,
  never writes over the file, and every change and save answers "settings.json <what is wrong with it>: the workbench
  uses the default settings and never writes over the file; correct or remove <file>, then disable and enable the
  workbench" (`GtLWorkbench>>#readSettings`, `GtLWorkbenchSettings>>#readProblem`). What is wrong is said in words
  (`GtLWorkbench>>#whySettingsCannotBeRead:`): it is a folder, it cannot be read (permission), it is empty, it is not
  UTF-8 text, it is not JSON (with the parser's reason), or it is not a JSON object.
  `GtLWorkbenchSettings class>>all` lists every setting once as a `GtLWorkbenchSetting`. Each setting has a `GtLSettingType` (duration, integer, boolean, path, text, port range, model
  ids, page titles, setup types, home path) that parses the user's text and refuses bad values with the reason. A value
  of `settings.json` that its type refuses (`GtLSettingType>>#problemOfJson:`: a text for true or false, anything but a
  whole number above 0, a number of seconds that is not above 0, a port range that is not two ports) leaves the
  setting at its default, and the Settings view says why (`GtLWorkbenchSettings>>#refusedValueOf:`). The
  settings are:
  - the port ranges `mcpPortRange`, `controlPortRange` and `otherPortRange` (8300–8349, 9300–9349, 9400–9449);
  - `agentHome`, `claudeFolder`, `maxRunningImages` (6) and `firstReleaseWithWorkbench`. `claudeFolder` ("Claude
    folder (empty: Claude's default, ~/.claude)") is the Claude folder that new Claude Code requests and the workbench
    agent start from (`GtLWorkbench>>#defaultClaudeFolder`, which reads it as a typed folder through
    `GtLClaudeFolder class>>#storedPathOf:home:`, so `~/.claude` is Claude's default); it is always shown. Its type `GtLHomePathSettingType` takes an
    absolute path or `~`, `~/…` for the workbench's agent home, and refuses a relative one when it is typed ("Claude
    folder (empty: Claude's default, ~/.claude): an absolute path, or ~/… inside the agent home, not claude-custom");
    a relative value read from `settings.json` takes the default, and the Settings view says why;
  - timeouts: image start (120 s), agent launch, adapter install, channel, probe, stop, save, terminate, stop all,
    and `endHookTimeout` (60 s: how long the end of an operation waits for the monitor's next probe before its
    `whenEnded:` blocks are told; the core's default is 5 s, shorter than a monitor period);
  - `unresponsiveAfter`, `heartbeatPeriod`, `monitorPeriod` (5 s), `transcriptPeriod`, `transcriptChunksPerTick` and
    `backgroundPriority`;
  - the quit policy: `stopWorkSessionsOnQuit`, `stopAllAtNextQuit`;
  - `workbenchToolsPort`, `workbenchAgentFolder` and `workbenchAgentSkillPages` (the Lepiter pages the workbench agent gets as
    skills, one title per line; `GtLPageTitlesSettingType`, section 4.17 *Workbench agent, workbench tools and workers*);
  - the setup types offered, one `GtLSetupTypesSetting` per agent kind that has a key
    (`GtLAgentKind class>>#setupTypesSettingKey`): `claudeSignInTypes` ("Claude Code: Claude settings types offered",
    the Claude settings the workbench can write for a session) and `codexSignInTypes` (Codex's sign-in types). The
    label, description and nouns come from the agent kind class (`setupTypesSettingLabel`,
    `setupTypesSettingDescription`, `setupTypeNoun`, `setupTypesNoun`). The value is a list of type names
    (`GtLSetupTypesSettingType`) in the order of the offer, kept in `GtLWorkbenchSettings>>#setupTypesOf:`. The
    defaults are `none` (None only) for Claude and `plain`, `codexHome` for Codex (`defaultSetupTypes`), in every
    root: Bedrock is not offered until the setting lists it. The names are the form choices (`none`, `bedrock`), and
    `settings.json` keeps them as they are (`GtLSetupTypesSettingType>>#jsonOf:`), so `none, bedrock` is written as
    `["none","bedrock"]`. A name that comes twice counts once (`GtLSetupTypesSettingType>>#namesOf:`). A typed name
    the kind does not know is refused ("no Claude settings type is named nonee: choose among none, bedrock"), and so
    are `agentFolder` and `plain`, which name no choice; one read from `settings.json` (a newer workbench's)
    is kept and ignored (`valueFrom:keeping:`). A list without a type the kind knows is refused. The Settings view
    shows one checkbox per type (`GtLSetupTypesEditorElement`), for Claude Code in the row "Claude Code: Claude
    settings types offered", in the order of the offer: the checked ones first, as offered, so the first checked is
    the choice of a new work session, then the others (`GtLSetupTypesEditorElement>>#showChecked`). Unchecking one
    moves it after the checked ones, and checking one puts it last among them. The description says so ("The New
    session form and the MCP tools offer the checked types, one checkbox each, in the order shown; at least one stays
    checked, and the first checked is the choice of a new work session") and names the types as "type": "The type
    None (none) writes nothing", "a type no longer offered";
  - the Codex hooks (`GtLWorkbenchSettings class>>#codexSettings`): `codexWritesHooks` (off) and
    `codexBypassesHookTrust` (off, implies the hooks), section 4.10 *Hooks and the registry*;
  - `writesBeaconLogs` (on): the workbench image's Beacon file while it holds the lease; off writes no Beacon file and
    the workbench emits no signal of its own (host calls are still signals, for a logger started by hand); the
    journal is written either way (section 6, DEC-70);
  - the Bedrock settings, held as a `GtLBedrockClaudeSetup` (`bedrockSetup`). They are marked
    `forSetupType: GtLBedrockClaudeSetup`, and the Settings view leaves them out while Bedrock is not offered; their
    values stay in `settings.json`.
  - A change of a setting (`GtLWorkbench>>#change:to:`, `changeSettingAt:to:`, `setting:to:`) is an operation on the
    workbench target, `workbench.changeSetting` from the old JSON value to the new one, journaled in the root's
    `journal.jsonl`; a refused text is refused when the plan is made, with the setting's reason, and is not journaled.
    The change answers once the operation ended, so a failed write reaches the caller, and the setting's effect (such
    as the Beacon file for `writesBeaconLogs`) is applied at the end of the operation, not in the middle of its step (section 4.17).
    A change whose write fails leaves the setting as it was, applies nothing and fails its step with the reason.
- **`GtLWorkbenchEnvironment`** holds every seam to the outside world: port probe, clock, waiter, id
  generator, channel connector, agent home, scheduler, inherited environment, private directory,
  package exporter, host (section 4.16), workbench image GT base, workbench image directory and the VM session id of the lease holder. Examples
  fake each one (section 7 *Testing*).
- **The capacity of running images** is a `GtLCapacity` named `images` of the workbench's operation environment
  (`GtLWorkbench>>#capacity`); it enforces `maxRunningImages`. An operation that starts an image reserves a place at
  admission, in the runner's mutex.
- **`GtLWorkSessionCategories`** is `categories.json`: named groups of sessions, and which groups are folded. Only the
  lease holder changes it (`GtLWorkbench>>changeCategories:`). Delete forgets a session's category.
- **Views of the workbench:**
  - Sessions (`gtListFor:`), Table, Restore (resume lines derived from the descriptors), Profiles, Ports, Resources;
  - Monitor, Layout, Settings, Quit policy, Operations (the operations of its work sessions, newest first, each row's
    menu with its repairs: `GtLWorkbench>>#operationsOfWorkSessions`), Journal, Formats, Record types.
- **Actions of the workbench:** New session…, Continue a conversation… (the New session form with its conversation
  Spotter open), Stop all,
  Delete unused sessions…, Serve workbench tools on port …, Open the workbench agent, Log in Claude Code
  for the workbench agent (section 4.17 *Workbench agent, workbench tools and workers*).
- **Announcements.** `aWorkbench announcer` announces `GtLWorkbenchWorkSessionsChanged` (sessions added or removed),
  `GtLWorkbenchCategoriesChanged` (its subclass, for the categories), `GtLWorkbenchMonitorChanged` and
  `GtLWorkbenchSettingsChanged`; a work session announces `GtLWorkSessionChanged` (section 4.11), and
  `GtLAgentConversationStore` announces `GtLContinuableConversationsChanged`. A client UI updates from them.
- **`GtLWorkbenchLayout`** names the files and folders of the root of section 3.3 (`leaseFile`, `settingsFile`,
  `categoriesFile`, `journalFile`, `sessionsDirectory`, `registryDirectory`, …).

### 4.2 Work sessions, requests, specs and strategies

- **`GtLWorkSessionRequest`** is what the user asks for: a profile, a title, a first prompt, an optional folder name,
  and the settings (a copy of the profile's template).
  - Intention-revealing edits change the settings, for example `useReleaseImage:`, `useAgentKindChoice:`,
    `useRunModeChoice:`, `useCodexThroughAcp`, `useNoAgent`, `useWindowChoice:`, `claudeModel:`,
    `usePermissionModeChoice:`, `codexReasoningEffort:`, `bedrockAwsProfile:`, `addMcpServerConfiguration:`,
    `port:forService:`, `addConfigurationPart:`, `inheritAgentEnvironmentVariable:`,
    `agentEnvironmentVariable:value:`, `continueConversationWithId:`,
    and `useCodePolicyChoice:`.
  - **The agent and the run mode are two choices** (DEC-50):
    - `useAgentKindChoice:` takes a key of the role `#agentKind` (`#claudeCode`, `#codex`, `#noAgent`), and
      `useAgentKind:` a kind. The run mode stays. The parts no agent owns stay: title, prompt, image, instructions
      and the other configuration parts, MCP servers, environment, folder policy. The new agent gets the workbench's
      defaults, or the edits it had when the request had it before (`GtLWorkSessionRequest>>#kindToChoose:` keeps
      the replaced kind per agent class). A conversation the new agent cannot continue is dropped.
    - `useRunModeChoice:` takes a key of `#runMode` (`#terminal`, `#acp`, `#noAgent`), and `useLaunchMode:` a mode.
      The agent and its settings stay. A mode the agent cannot run in is refused with the reason
      (`GtLAgentLaunchMode>>#refusalToRun:`). Without an agent, the first offered agent starts from its defaults.
    - `useClaudeInTerminal` and `useClaudeThroughAcp` give Claude Code in that mode, like `useCodexInTerminal`,
      `useCodexThroughAcp` and `useCodexIn:` for Codex. `agentKindChoice` and `runModeChoice` answer the keys.
  - **Edits of one agent** are refused with the reason for a request of another agent ("the agent of this request is
    not Claude Code: it has no Claude settings"): the `claude…` and `bedrock…` edits and `useClaudeSetupChoice:`;
    the Codex edits `useCodexSetupChoice:`, `codexHome:`, `codexModel:`, `codexReasoningEffort:`,
    `codexApprovalPolicy:`, `codexSandbox:` and `codexWebSearch:`.
  - **Setup choices** (DEC-51, DEC-57): `useClaudeSetupChoice:` and `useCodexSetupChoice:` take only an offered
    type (`GtLWorkbench>>#offeredSetupTypeChoicesOf:`) and refuse another with the setting's name, and anything that
    is no name is refused as well ("no Claude settings type is offered as plain: choose one of none, bedrock").
    `useClaudeSetupChoice:` keeps the request's Claude folder, and so does `useClaudeSetup:` for a setup without a
    folder of its own. `useClaudeSetup:` and `useCodexSetup:` set any type: the way around the setting for a script.
    `useClaudeSetup:` gives the request a copy, so the given setup is not changed, and the copy's own folder follows
    the rules of a typed folder below (`claudeFolderOf:`): the HOME's `.claude` as a full path is stored as
    none, `~/.claude-y` becomes `<agent's HOME>/.claude-y`, and a relative folder stays as given and is a problem of
    `validate` ("the Claude folder must be an absolute path: claude-y").
    A request, a profile
    or a work session that keeps a type no longer offered stays valid; its line says "(not offered by this
    workbench)" and a note says Create still uses it.
  - **The Claude folder**: `claudeFolder:` takes the folder as typed and stores what
    `GtLWorkSessionRequest>>#claudeFolderOf:` answers (`GtLClaudeFolder class>>#storedPathOf:home:` with the
    request's `agentHome`, the HOME of its resolved agent environment: a profile's HOME, else the agent home,
    `GtLWorkbench>>#agentHomeFor:`). Blank is none. `~` and `~/` are that HOME and `~/rest` is rest inside it, also
    when rest starts with a slash (`GtLClaudeFolder class>>#fileAtTypedPath:home:ifNotInHome:`, which Import's
    `GtLWorkSessionRequest>>#fileAtTypedPath:` uses too). The folder is canonicalized, and that HOME's `.claude`
    (Claude's default, however it is typed: `~/.claude`, `~/x/../.claude`, its full path) is stored as none, so it
    sets no `CLAUDE_CONFIG_DIR`. A relative path is kept and refused. `GtLClaudeSetup>>#claudeFolder:` only trims,
    and records are read as stored. The rules of a typed folder are on `GtLClaudeFolder`'s class side, with
    `textOf:in:`, which names a folder as `~/…` again for the form and the summaries.
  - **Every edit answers the request**, so edits cascade (DEC-45). An edit that cannot apply changes nothing and is
    kept as a `GtLRequestProblem`: its `source` is the label of the part as the form names it ("Claude Code",
    "Window", "Ports", …), its `text` says why, and its `edit` names the edit. `validate` lists it and Create is
    refused until an edit of that part is done, a choice replaces or removes the part, another profile is chosen, or
    `forgetRefusals` is sent. `lastRefusal` answers the refusal of the latest edit at once.
  - `offeredChoicesOf:` lists what each choice edit takes, as key -> label, for the roles `#agentKind`, `#runMode`,
    `#imageSource`, `#window`, `#claudeSetup`, `#mcpDelivery`,
    `#codePolicy`, `#permissionMode`, `#codexSetup`, `#codexReasoningEffort`, `#codexApprovalPolicy` and
    `#codexSandbox`. It follows the request: a Codex request offers no Claude setup or permission mode, a Claude
    request no Codex choice, and the setup choices are only the offered ones.
  - `continuableConversations` lists the conversations the agent can continue.
  - `validate` asks every strategy, the naming policy and the port allocator. `notes` gives what does not refuse
    Create but should be seen, such as a skill page that does not exist.
  - `spec` answers the resolved spec.
  - `createPlan` answers a `GtLWorkSessionCreatePlan`: the exact Create operation with its plan (`GtLPlan`),
    inspectable before it runs. Its `run` is refused as stale when the request changed since, and the runner judges
    its plan as any other (DEC-65).
  - Every field of the New session form is one of these edits, so a script or a client's own UI can make the same
    request (section 4.19 *Programmatic use*).
- **`GtLWorkSessionSpec`** is the resolved plan. It is frozen at Create and never rebuilt from a profile. It has two
  groups:
  - *image*, what the agent image reads and runs: image source, services, startup steps, code policy, bootstrap
    packages, VM mode, initial worlds. The bootstrap packages (`bootstrapPackages`, derived only) are the agent-image
    packages of the baseline, the client packages the spec names (`clientPackages`) and the package of every image-side
    strategy; `session.json` keeps only the client packages (key `clientPackages`), less any workbench package
    (`keptClientPackages`), and the rest is derived each time a start writes `startup.st`, so a change of the
    agent-image packages reaches work sessions created before it;
  - *agent*, what the workbench image starts: agent kind, launch mode, terminal application, agent environment, configuration
    parts, agent folder policy and agent folder, lifecycle hooks, MCP servers, disabled MCP services. The lifecycle
    hooks are typed records (role `lifecycleHook`) that answer typed actions at fixed points of the plans (section
    4.17).

  Environment variables are stored by name and source, never by value. Of the MCP servers the spec keeps only those the
  image does not serve.
- **`GtLWorkSessionDescriptor`** is `session.json`. The workbench image is its only writer; the agent image only reads it.
  Concurrent writers of the workbench image merge by key (`GtLPersistedMerge`): the value on disk wins for a key unless this
  object changed that key since it read it. It keeps `setupResult`, what the setup of a lifecycle hook answered, once a
  setup ran (`GtLWorkSession>>#persistSetupResult:`).
- **`GtLTypedRecord`** is the root of every persisted part (DEC-14).
  - A record is `type` + parameters, never a class name. Types are per role.
  - `GtLRecordTypes` resolves a record by type or alias. A type that two classes of a role name is refused: the record
    stays unresolved (`#duplicateType`), never read as whichever class comes first.
  - Actions are typed records of the role `action` (`GtLAction`); a client's actions, such as a lifecycle hook's, have
    `vendor.name` types (`client.exportBeforeStop`).
  - The `block` records of the three client roles keep their source string: the image source, the startup step and
    the pre-copy hook (whose action, `GtLBlockPreCopyAction`, has the type `preCopyHook.block` in the role `action`).
  - A record no class reads becomes a `GtLUnresolvedRecord` that keeps it verbatim, and as a startup step it fails. In
    the role `action` it is a `GtLUnresolvedAction` over that record, read from a plan or from a spec alike
    (`GtLTypedRecord class>>#unresolvedRecord:`).
  - Unknown keys survive through `TGtLKeepsUnknownKeys`.
  - A client type uses a `vendor.name` namespace.
  - The Record types view of the workbench lists the roles and types.
- **`GtLWorkSession`** is one row, identified by its folder.
  - It has an installation and its `GtLImageController`, its services (`GtLWorkSessionService`), its agent part
    (`GtLWorkSessionAgent`), its appearance (`GtLWorkSessionAppearance`, from the fixed `GtLWorkSessionColorPalette`),
    its queue, its facts and its journal.
  - Its mutex is shared by its operations and the monitor.
  - Once its folder went to trash, nothing is written any more.
  - Its title is the user's title, else the agent's (its rename, then its AI title), else the first prompt, else its
    name. Only the user's title is persisted; `rename:` sets it, and a read-only workbench image refuses it.
- **Naming.**
  - `GtLWorkSessionNamingPolicy` names folders `session-<yyyymmdd>-<hhmm>-<4 base-36>` whatever the title. The title
    is shown, never used for the folder.
  - A folder name the user gives uses `GtLExplicitNamingPolicy`: `[a-z0-9-]`, at most 64 characters, refused when it
    exists, compared in Claude's slug form against `sessions/` and `agents/`.
  - Folders are created with an exclusive mkdir (DEC-25).
  - Create names the session in a step of its own (`session.chooseName`), before its folder step: the names are chosen
    one at a time across the workbench, and a name another work session of the workbench holds is never chosen again,
    even when its folder is gone from disk. The folder step (`session.createFolder`, the commit point) makes the folder
    exclusively under its name in the root's `creating/` folder, allocates the ports, writes `session.json` there and
    then renames the folder into `sessions/`: no session folder is ever seen without its descriptor. The work session
    holds the folder in `creating/` until that rename succeeded, so a folder of its name that someone else made in
    `sessions/` meanwhile fails the rename and Create ("exists already") and is never removed. So every line of the
    Create from the folder step on names the session: a Create cut at that step is one of the row's operations, and its
    Undo (`session.removeCreatedFolder`) removes the folder it holds (the one in `creating/` before the rename), keeps
    its Beacon files under `logs/sessions/<name>/` and removes the row. A cut inside the folder step, before the rename,
    leaves only the folder in `creating/`, which the next activation removes (`GtLWorkbench>>#sweepCreatingFolders`),
    unless a Create of that image still makes it.
- **Agent folder policies:**
  - `GtLNewAgentFolderPolicy`: a new folder under `agents/`, named like the work session;
  - `GtLInsideWorkSessionAgentFolderPolicy`: inside the session folder;
  - `GtLExistingAgentFolderPolicy`: an existing folder, never deleted with the session.
- **Deletion.** Delete and Delete with agent folder are planned by `GtLDeletePlanner` and
  `GtLDeleteWithAgentFolderPlanner`, as typed actions that act through the work session's `GtLWorkSessionDeletion`:
  1. `session.checkDeletable`, the guard on fresh state; it holds the work the plan showed it loses and refuses work
     the plan did not show;
  2. `journal.close` (its undo `journal.reopen`), so a Delete that stops before the move writes the journal again;
  3. `session.keepBeaconFiles`: the work session's Beacon files move to `logs/sessions/<name>/` under the root, since
     no Beacon file is deleted (DEC-70);
  4. `session.moveToTrash`, the commit point: the trash marker, then the rename to `trash/<name>-<id>` under the work
     session's mutex, the journal marked `targetDeleted` and the row removed; its output is the folder's location in
     the trash;
  5. the finish steps (`GtLDeleteFinishPlanner`): `agent.removeTrust`, `agent.cleanFolder` (`agent.deleteFolder` for
     Delete with agent folder) and `session.deleteTrashedFolder` on that location (`GtLSafeDeletion`, links removed as
     links; it keeps the Beacon files of the trashed folder first).

  The planner reads the work that would be lost itself, once, when it plans (not in the monitor's probe). When the
  Delete ends, a trash entry still there is marked interrupted, so the trash sweep finishes it with the same finish
  steps.

  Work that exists nowhere else makes the Delete plan lossy: uncommitted git work (`GtLRepositoryWork`), or the image's own
  Epicea work (section 4.14 *The session's own work*). The UI shows the loss and waits for Run; the MCP tools and `deleteUnlessItLosesWork` refuse it, with the plan's own
  text of what its move to trash loses; a script's
  `delete` runs the plan it builds, as `submitOperation:` does (rule 22). An
  agent folder another session uses is never touched. A trash marker (`GtLTrashEntry`) lets the lease holder finish an
  interrupted delete. Delete frees the session's ports and forgets its category.

### 4.3 Operations, plans, steps, traces and the journal

- **The operation core** (`Gt4Llm-Operations`, DEC-64 to DEC-68) is what the workbench's operations run on: a
  `GtLWorkSessionOperation` is a `GtLOperation`, described after it.
  - A **planner** (`GtLPlanner`) turns a request of a kind into a **plan** (`GtLPlan`) from the **facts** it reads
    (`GtLFacts`: lazy, memoised reads of the target's `GtLFactSource`; those read are the plan's basis). Planning
    changes nothing. A plan's steps (`GtLPlanStep`) each hold a typed **action** (`GtLAction`) and a role (a change, a
    guard or the commit point); a step's undo is decided when it runs, from the action and what its check found.
  - The **runner** (`GtLOperationRunner`, one per image, in the `GtLOperationEnvironment`) admits a plan under one
    mutex: the lease, the target's restore and epoch, the basis, the resources, the capacity and the confirmation of a
    plan that loses work. Every refusal has a reason and none sticks. A plan runs at most once: its id is the
    idempotency key (DEC-68). The requester is who the process says asks (`GtLOperationRequester`).
  - An **operation** (`GtLOperation`) runs each step as a `GtLOperationStep`: the check (`GtLCheck`: satisfied, needed or
    impossible), the undo journaled first, then the action, which reaches the host, its waits, the outputs of
    earlier steps and the processes it owns (`run:`, `spawn:`, `runLong:…`, traced as `GtLTraceCommand`). A step owns
    a process with `own:`, and so does its operation (`GtLOperation>>#ownedProcesses`, its Owned processes view); its
    child operations are another list (`childOperations`, its Children view). Its state,
    each step's state (`GtLStepRun`) and its outcome (`GtLOperationOutcome`) are computed from its events
    (`GtLOperationEvent`), so a live operation and one read back show the same. A step run is the one model of a step
    that a view, the work session's operation and the workbench read, live or read back: its state, message, record,
    failure frames and outputs come from the events, and the live `GtLOperationStep`, while there is one
    (`GtLOperation>>#liveStepAt:`), only adds what is running (its progress). A failed step's end line keeps the frames of its failure
    as readable lines (`GtLOperation>>#frameTextOf:`), which the workbench's Failure view resolves to methods. A step run's Check now view asks its
    action's check again on the read-only host (`GtLStepRun>>#checkNow`). A cancel stops its processes at once; a
    stop of a process tree TERMs every member, and after the wait it stops (STOP) every member left and every child
    one started meanwhile, listing the tree again until it finds no new one (`GtLHost>>#freezeTreesOf:`, by identity, so
    a reused pid is never taken for a member), then KILLs them all, root first: a process that ignores TERM cannot
    leave a child behind.
  - Each **target** (`GtLTarget`) has a **journal** (`GtLJournal`) of JSON lines, written only by the lease holder and
    read tolerantly into a `GtLJournalReading` (its lines, events, operations and problems, one per read). An
    operation that did not end done offers its **repairs**: Undo, Plan again, Retry and Accept as is (DEC-66).
  - `waitWithin:` answers the outcome, signals `GtLWaitTimedOut` with what it saw last, and `GtLWaitFailed` at once
    for a wait that can never end (an operation read back from a journal that has not ended: another image runs it,
    or it was interrupted) and in a process the client refuses (`GtLOperationEnvironment>>#waitRefusal:`; the
    workbench refuses the UI process, `GtLWaitFailed class>>#refusalInTheActiveProcess`). A wait for an operation read
    back that has ended answers its outcome at once, and `whenEnded:` runs its block at once.
  - An operation read back **interrupted** (no end line, and no image runs it any more) has not ended
    (`GtLOperation>>#isEnded`, `#isInterrupted`): it waits for a repair, a rotation keeps its lines, and a wait for it
    is refused; its summary and outcome say interrupted. A work session's operation follows the same rule
    (`GtLWorkSessionOperation>>#isRepairable`, `#outcome`).

- **`GtLOperationRegistry`** is the one list of implemented kinds. Kinds are class-side methods of `GtLOperationKind`
  with `<gtLWorkbenchOperationKind: n>`. A client adds kinds the same way. Each kind has:
  - a key and a label;
  - a gate: the states that allow it, and its `GtLOperationCondition`s;
  - a typed planner (`planner:`, a `GtLWorkSessionPlanner` subclass, or a `GtLWorkbenchPlanner` subclass for a kind on
    the workbench) that plans its typed actions from the work session's facts. A client's kind has one too
    (`GtLWorkSession>>#newOperation:planner:with:`); the operation keeps the planner and its arguments until its steps
    are added. Plan again of an interrupted operation of a kind plans it again through that planner, which the
    operation environment finds through the registry (`GtLWorkbench>>#plannerAt:`); a kind planned from what it was
    asked with, which its journal does not keep (`GtLWorkSessionPlanner class>>#plansFromItsArguments`: New
    conversation, Continue the conversation, Start and continue, Answer permission, Change agent image code, Rename,
    Create, an example's evaluation), refuses Plan
    again with that reason;
  - optional default arguments;
  - flags: toolbar action, lifecycle action, starts an image, replaces the image (`beReplacingTheImage`: Refresh and
    Update, read by the Undo rule of section 4.5), destructive, shows its plan (its menu item ends with
    "…"), without a menu item (`beWithoutMenuItem`: Rename and the held processes' Resume and Terminate, offered
    by their own views), on the workbench (`beOnTheWorkbench`: Stop all, Delete unused, a change of a setting).
  - A planner that is read-only says so once, with its class's `isReadOnly`, and the operation's plan is read-only
    then (`GtLWorkSessionOperation>>#addStepsOf:for:`).
  - Without a confirmation a plan is refused through its kind's planner, one way for every caller
    (`GtLWorkSessionPlanner>>#refusalWithoutConfirmationOf:`): Delete refuses only when it would lose work, with that
    work; another kind when it needs a confirmation.
- **Built-in kinds:**
  - create, retry;
  - Start image, Start with a GT window, Stop image, Stop without saving, Kill image, Shut down;
  - Interrupt the busy process, Suspend the restored processes;
  - Reallocate ports, Start MCP server;
  - New conversation, Continue the conversation, Start and continue, Stop agent, Answer permission;
  - Open a GT window, Close all worlds, Resume after a self-update;
  - Refresh configuration, Debug (startup), Open folder;
  - Refresh image, Update image, Change agent image code;
  - Delete, Delete with agent folder;
  - without a menu item: Rename, Resume and Terminate of the held processes;
  - on the workbench: Stop all, Delete unused, a change of a setting.
- **`GtLOperationQueue`** admits one mutating operation per work session at a time, through the workbench's runner
  (`GtLOperationRunner`, in the `GtLWorkbenchOperationEnvironment`). `submit:gate:` adds the operation's steps
  (`GtLWorkSessionOperation>>#prepareToSubmit`), then asks the gate outside the runner's mutex, unless the plan is
  refused already or the target's journal cannot be read: a deleted work session ("this work session was deleted"), another operation of the
  work session ("busy with …"), the admission of the workbench, then the kind's gate. A repair passes the same gate
  (`GtLWorkSessionOperation>>#gateRefusalIn:`; a repair kind the registry does not know has no state gate). The runner
  checks again in its mutex: one operation per work session, the epoch (a plan shown before a later operation ran:
  "the plan is stale: …"), the facts noted since (a fact that the monitor's probe changed meanwhile is named: `GtLTarget>>#noteFactsChanged:`),
  the lease and the capacity (`GtLCapacity` named `images`; an image start reserves its place). A refused operation
  answers its reason. A plan that was not shown takes its epoch once the gate found the work session free, so the end
  of the operation before never makes it stale. An operation submitted again is refused as a record of its own
  ("already submitted: …"). A submitter terminated before its operation was admitted (in the gate) leaves it refused, never pending
  (`GtLOperationQueue>>#curtailedSubmitOf:`). The queue confirms a workbench plan with its own digest, so the core's
  confirmation does not act on it; the confirmation is the UI's, and `GtLWorkSessionOperation>>#refusalWithoutConfirmation` for a caller that cannot
  confirm (DEC-64). Cancel and probes are not queued.
- **`GtLWorkSessionOperation`** is a `GtLOperation` on its work session's target (`GtLWorkSessionTarget`). Its kind's
  planner adds its steps once, before it is submitted or for a plan shown first (in its own process when that
  failed, where it fails the operation). It owns the processes its steps spawn until a step hands them over, each with
  the core's `process.stopTree` undo, which stops it when the operation fails or is cancelled; at its end it stops
  again what it still owns, so no VM is left behind. Its host is the workbench's (`GtLWorkbenchEnvironment>>#host`,
  a `GtLFakeHost` in examples), and its read-only copy, on which checks run, refuses every change.
  A work session operation's id is `<VM session>-<8 random base-36 characters>`
  (`GtLWorkSessionOperation>>#setKindKey:workSession:`), so two workbench images in a row never share one; it does
  not draw from the environment's id generator. The plans the core makes for the workbench (Plan again through
  `GtLPlanner>>#planFor:on:`, the refusal plan of `GtLWorkSessionPlanner>>#planFor:on:`) take their ids from the
  operation environment (`GtLOperationIds`): `workbench-<VM session>-<instance>-<n>`, the instance part random as the
  lease's holder id: a workbench made again on a root in the same VM session (the image's workbench moved to another
  root and back, a script's workbench) starts its counter again, and without that part its first operations would
  have the ids the root's journals already hold and be refused as already submitted. The core's ids stay
  `<role>-<VM session>-<n>`.
  Its end runs as the core's: forked out of its process, so a terminate never waits for it, and a terminated
  operation ends abandoned. Every terminate of an operation process goes through `GtLOperation>>#terminate`. At an image start, `GtLWorkbench>>#resetAfterImageStart`
  starts a new VM session of the operation environment (`GtLOperationEnvironment>>#startNewVmSession:`): the
  operations of the saved image, and their child operations, become inert, with no signal and no undo: an interrupted
  operation waits for the user, and nothing is undone on its own. They write nothing more, the
  processes they owned are left as they are (the monitor adopts an image still alive, and only an Undo the user
  chooses stops them, by identity: pid and start time), and they read back interrupted. The lease is not known until
  the monitor's first cycle notes it (`GtLWorkbench>>#noteLease`); until then a line without an end of another VM
  session reads `livenessUnknown`, which refuses the plans of its target. Then the next operation of the work session
  is admitted. A Create stopped there before its folder leaves no row and no target. Another lease holder noted is
  different: this image's operations stop at once without undo, and the processes they own get TERM, as at a cancel,
  each by its identity, a step's long command too (`GtLWorkSessionOperation>>#termOwnedProcesses`).
  Each work session also forgets the state it observed, so the first probe after an image start compares with the
  journal's last baseline (a change made while no workbench image ran is marked so), and the image an interrupted
  Start launched is the new baseline, not a change no operation made.
  The operations that ended leave the runner's ledger at an image start (their journals keep them, and each target
  reads them back at its next restore), so the image does not keep more of them with each restart. Its outcome is a
  `GtLOperationOutcome`: done, failed, cancelled, refused, interrupted or abandoned (its process was terminated, or
  this image stopped it). To the user an abandoned operation ended without doing what was asked, as a failed one
  does (`GtLWorkSessionOperation>>#endedWithoutDoingIt`; `isFailed` answers only failed): the MCP tools answer a
  problem, a wait following it stops, the header keeps its failure line, and its summary names the step it was cut
  at and why; its reason says that its undo is pending only when it recorded one. Its views are the workbench's Outcome (with a row for each problem its
  end noted, such as an end hook that failed or did not look again in time), Basis, Plan, Steps (with Check now), Trace
  and Failure, then the core's Summary (who asked, the target, the journal, the problems), Pending undo, Events,
  Children and Outputs. `GtLOperationRequester` records who asked:
  the toolbar, a menu, an MCP tool, the card, or the API. A work session's operations include its repairs, which are
  operations of the work session too (Undo, Plan again, Accept as is), so its status, its Operations view and its
  scripts meet one kind of operation; a kind the registry does not know, such as Undo, takes its plan's label, so the
  live and the read-back Undo read the same ("Undo Change agent image code"). An operation that did not end done
  offers its repairs as its actions (Undo…, Plan again…, Accept as is…) and in its row's menu of the Operations
  view (on a row that did not end done); each opens the repair with its plan, a refused one with only its reason in
  its Outcome view, and Run submits it. A repair is labelled after what it repairs ("Plan again Stop image"), the
  Summary column says which repaired which ("repaired by …", "repairs …", `GtLWorkSessionOperation>>#rowSummary`), and
  a repair taken from the UI names "operation actions" or "operations menu" as who asked. The work session's
  `operations` restores its target first, so an operation read back after a restart says that it was repaired from
  the first time it is shown. An operation read back interrupted gives its reason (its journal has no end for it)
  and the step after which it stopped.
- **Its target** (`GtLWorkSessionTarget`) is admitted on by the work session's id. A work session that Create still
  makes has a target of its own id until Create named it; then, once nothing holds it, the target takes the work
  session's id (`GtLWorkSessionTarget>>#followWorkSessionId`, `GtLOperationRunner>>#renameTarget:to:`), and the
  journals keep the ids it had (`GtLTarget>>#ids`). Create's step that names the work session journals its id. A
  target is in the operation environment, so it restores after a restart or a new lease holder, while its work
  session has an id and is not deleted: a Create's target from its submit unless it is refused, and Delete takes it
  out. The target's end hook is cut after its timeout, also when it blocks (`GtLTarget>>#operationEnded:thenDo:`).
- **Reacting to the end** (DEC-46).
  - `whenEnded:` runs a block once, however the operation ends (a refusal at admission too, at once when it ended
    already), and only after the probe that follows the end, so the status the block reads shows the effect. The
    work session counts its probes for this. When that probe failed, the block runs all the same and the status is
    stale (`GtLWorkSessionStatus>>#isStale`, `staleReason`).
  - A failing block is noted in `reactionFailures` and in the monitor's errors, never re-signalled.
  - The end tracking is the core's (`GtLOperation>>#whenEnded:`, `#tellEndObservers`): an operation read back that
    ended tells at once.
  - `waitWithin:` blocks until the same moment and answers the outcome. Waits refuse the UI process, an operation
    never submitted, one another workbench image runs and one read back interrupted
    (`GtLWorkSessionOperation>>#reasonNotToWait`, which ends with the core's reasons). A timeout signals `GtLWaitTimedOut` (with `lastSeen`); a target
    that cannot come signals `GtLWaitFailed`, its superclass.
  - The steps' own end hook is `addEndAction:`, private to the steps.
  - The UI uses `whenEnded:` too: the Permissions page (`GtLWorkSession>>#answerPermission:thenDo:`) and the Agent image code page.
- **Planners.** Every built-in kind has a typed planner (`GtLWorkSessionPlanner` subclasses, named with
  `GtLOperationKind>>#planner:`), which plans its steps from the facts of the work session's target:
  - Stop image, Stop without saving, Kill image, Interrupt the busy process and Suspend the restored processes
    (`GtLStopImagePlanner`, `GtLStopWithoutSavingPlanner`, `GtLKillImagePlanner`, `GtLInterruptImagePlanner`,
    `GtLSuspendRestoredProcessesPlanner`);
  - Refresh configuration (`GtLRefreshConfigurationPlanner`), Start MCP server (`GtLStartMcpServerPlanner`: a guard
    `image.checkCode`, `session.addMcpService`, then `session.startAddedService` through `image.evaluate`), Reallocate
    ports (`GtLReallocatePortsPlanner`), Open a GT window and Close all worlds (`GtLOpenAGtWindowPlanner`,
    `GtLCloseWorldsPlanner`, through `image.evaluate`), Debug and Open folder (`GtLDebugStartupPlanner`,
    `GtLOpenFolderPlanner`: read-only plans, admitted beside other operations, without the epoch rule and counted in no
    epoch); a setup's evaluation goes through `image.evaluate` too (`GtLRunSetupAction`);
  - the compositions: Create (`GtLCreatePlanner`), Retry (`GtLRetryPlanner`), Refresh image and Update image
    (`GtLRefreshImagePlanner`, `GtLUpdateImagePlanner`), Start and continue (`GtLStartAndContinuePlanner`), Shut down
    (`GtLShutdownPlanner`) and Change agent image code (`GtLChangeCodePolicyPlanner`) compose the planners of their
    parts: the image source's fragment, `GtLStartImagePlanner`, `GtLAgentLaunchPlanner`, the agent's stop and
    `GtLShutdownImagePlanner`.

  A step can be marked as a guard (it only checks) or as the commit point (stopping after it no longer undoes the
  operation), and it has an intent. Menus show a kind's plan before it runs; kinds that lose work show it first
  (`GtLWorkSessionMenuItem`).
- **`GtLOperationScheduler`:**
  - `GtLBackgroundScheduler` (real): one background process per operation, so the UI and the MCP tools never wait;
  - `GtLSynchronousScheduler`, `GtLSteppedScheduler`, `GtLRecordingScheduler`, `GtLDeferringScheduler` (examples, in
    `Gt4Llm-Workbench-Examples`).
- **Traces.** A step's `GtLStepRecord` keeps `GtLTraceEntry` subclasses:
  - `GtLTraceNote`, `GtLTraceDecision`, `GtLTraceCommand`, `GtLTraceFile`, `GtLTraceWait`, `GtLTraceRemoteCall`;
  - `GtLCurrentStepRecord` lets file writes and remote calls add their entry without passing the step down;
  - a command keeps the names of its variables, never their values; a remote call keeps the start of its source with
    every string literal replaced by `'…'`, so the environment an ACP start sends never reaches the journal.

  Traces hold variable names, never values.
- **`GtLTraceCommand`** has two views. Command (`gtCommandFor:`) lists the command line, its mode, the working
  directory, the names of the variables set and removed, and the process; a click on a row opens its value. Command line (`gtShellLineFor:`) is the line that runs the command again
  by hand, with a copy button. A variable it set is written `NAME="${NAME:?export NAME first}"`, so the shell refuses
  the line while it is not exported. The line uses the runner's shell dialect, in which the command was quoted
  (`GtLShellDialect>>#handRunLineOf:in:removing:requiring:`).
- **The journals** are the core's `GtLJournal` files of JSON lines (§4.13; one line's format is
  `GtLJournal class>>#lineFormat`).
  - Each work session's target journals in `journal.jsonl` of the session folder, and the workbench target in
    `journal.jsonl` at the root, the workbench journal (`GtLWorkbench>>#journal`). Create and Delete journal there, since they make or remove
    the session folder (their plans journal in the parent). A work session without a folder yet has a journal that
    writes nothing.
  - A plan's request keeps its work session's name, and for Create and Delete also its title and how its last
    operation ended, so the workbench journal says whose operation it holds after the folder is gone.
  - A target may be known by another id than its plan's while an operation holds it (`GtLTarget>>#knownId`: a work
    session's id, which Create gives it). The core then writes `targetId` in the first `stepEnded` line after that
    and in the ended line, so a later image, a new lease holder or a new read of the disk finds the Create among what
    ran on that work session, also when it was interrupted (`GtLOperation>>#journaledTargetIds`).
  - A workbench operation's steps join its plan when it is submitted (`GtLWorkSessionOperation>>#prepareToSubmit`), so
    its started line has the whole plan, each step with its intent.
  - Only the lease holder writes (`GtLWorkbench>>#journalWriteRefusal` is the write policy of every journal of the
    root). A line the lease refuses stops this image's operations; another line that cannot be written is a problem
    of its journal (`GtLJournal>>#writeProblems`, the last 20, in memory), shown first in the Journal views.
  - Lines of no operation: in a work session's journal `observation` (a state change no operation made, and since
    when no workbench image watched it), `baseline` (the state the next image compares with), `crash` and
    `quitByItself`, written by `GtLWorkSessionStateLines`, which keeps the baseline; in the workbench journal
    `leaseTaken` (`GtLWorkbench>>#noteLeaseTakenFrom:`), once the lease is held. The core reads `leaseTaken` and
    `epochsCarried`; a client adds the events of its own lines (`GtLJournal>>#otherEvents:`).
  - The journals rotate by groups (an operation and its repairs) into `journal.1.jsonl` through the set-aside
    `journal.rotating.jsonl`, the new generation written as `journal.1.jsonl.new` and led by an `epochsCarried` line.
    A rotation runs only while it holds the journal's rotation lock `journal.rotation.lock` (a `GtLOwnedLock`,
    created exclusively; `GtLJournal>>#rotateIfNeeded`), so two images never rotate one journal at once: while
    another image's rotation holds it, the line goes to the current file and a later line rotates; a lock older than
    `GtLJournal class>>#rotationLockStaleAge` (10 minutes) was left by an image that quit while it rotated and is
    taken over, and so is a lock further ahead of this image's clock than that (a clock set back, a folder shared
    between machines); a rotation checks that it still holds its lock before each rename, write and removal, so one
    whose lock was taken over meanwhile changes nothing more. The lock is never made without the journal's folder
    (`GtLOwnedLock class>>#inItsFolder:`): a rotation beside a Delete does not make the folder again.
    They are read tolerantly into a `GtLJournalReading`: a torn or unreadable line, a line of another shape (values
    of another type), one of a newer format and an operation that cannot be read back (an ended state or a step
    state of another type; such an Undo is then not a repair) are problems, and the lines after them are kept. A
    baseline or observation line of another shape is not an observed state, and the Journal views show such lines
    without an error. A rotation keeps the lines of an operation it cannot read back, and the whole generation
    when it cannot read it. A restore refuses a journal it cannot read.
  - Each line is appended in one write of the system at the end of the file (`GtLAtomicFile>>#append:`: `O_APPEND`
    and one `write(2)` on macOS and Linux), so the lines of two journal objects on one file, of an image that froze
    inside an append and of the lease holder too, never land at one offset or inside each other. A missing file is
    created exclusively in its folder (`DiskStore>>#gtlCreateEmptyFileExclusively:`), so a file another image created
    meanwhile keeps its lines. A file another image's rotation moves away between the create and the open is created
    once more (`DiskStore>>#gtlOpenToAppend:`), and its size is read inside the append's guard, so an append beside
    another image's rotation never fails with a raw error
    (`GtLOperationJournalExamples>>#anAppendSurvivesAnotherImageMovingTheFileAway`).
  - Operations are read back as `GtLWorkSessionOperation`s with their plan, their steps (the message and trace of
    each `stepEnded` line, or the start of a step that never ended) and their outcome; a failure is read back without its stack. A target reads its journals
    again only after one of their files changed (`GtLWorkSessionTarget>>#readings`).
  - `GtLWorkbench>>#journalLines` answers the lines of every journal, each with its work session, newest first; the
    workbench's Journal view (`GtLWorkbench>>#journalRows`) and each work session's (`GtLWorkSession>>#gtJournalFor:`)
    show the problems first.
  - An end action that fails, or an owned process that could not be stopped, is a problem of the operation
    (`GtLOperation>>#problems`, the one list of them), shown in its summary, its Outcome view and the last outcome of
    `session.json`, not in the journal: the ended line comes before the end actions.

#### A launcher on the core

A launcher loads Host, Operations and Operations-Images, and nothing of the workbench. `GtLLauncherExamples` is one, with
its setup in `GtLInstallReleaseExampleFixtures>>#environmentOn:vmSession:` and `#installation:in:facts:`:

- **The environment** (`GtLOperationEnvironment role:vmSession:host:`): the launcher's role, its VM session and its host;
  `noteLeaseHolder:` says that this image holds the lease, and `register:` adds the launcher's planners.
- **The locations.** Records name places as locations (`GtLLocation`): a root and a path. The environment resolves
  them (`fileAt:`): the roots it names itself (`folderOfRoot:`, overridden by a client whose records name its own
  folders), else the roots of its host (`GtLHost>>#root:is:`). A step resolves through its environment
  (`GtLOperationStep>>#fileAt:`) and hands its host the file.
- **The target**: a `GtLImageTarget` for each installation, with an id, a journal (`GtLJournal file:`), a fact source
  (`GtLBlockFactSource`, or a class of the launcher's own), its resource keys (the host's canonical key of its
  folder) and its image endpoint.
- **The planner**: a subclass of `GtLPlanner` that answers `kindKey` and adds its steps in `addStepsTo:for:from:`
  from the facts it reads, never from the host. One planner reads the host, and says so: the Undo (`GtLUndoPlanner`)
  asks whether the processes its pending stops name still live, or left files to delete (`stopsOnlyEndedProcesses:on:`), as the runner's repair
  rule asks at admission, so an Undo that would only skip its steps is refused with its reason; so is an Undo whose
  every pending undo can never run again (`GtLAction>>#neverPossibleReasonIn:`, read on a read-only host: the move back of a
  folder whose delete from the trash started, or that left the trash), with the first one's reason, rather than planned
  to fail; that liveness is not on the basis, and the refusal is asked again at submit. `GtLPlan>>#add:` refuses the plan when the host has not built the
  intent of an action (section 4.16). The shipped actions: the room check, the download (`GtLDownloadAction`: a part
  file per operation, renamed once its sha256, given or published beside the URL, is right, and deleted when its
  operation ends without that rename, after a cancel or a failure, or by the undo that stops its command after a cut;
  a file that failed its check is deleted before it is downloaded again, and the published checksum kept beside it is
  written over only by one fetched whole; one download of a file at
  a time across the runners and the images that share its folder, through a single flight on its lock,
  `GtLSingleFlight`, whose wait a cancel ends and which takes over the lock of an owner that died meanwhile; while its
  command runs, a download names it by pid and start time in a process file beside its part file
  (`<file>.process-<operation id>`, `aDownloadCutWhileItsCommandRunsLeavesTheProcessFileThatNamesIt`); under the lock
  a download stops the command such an owner left running, the process its process file names and only while the pid
  is still that process, before it deletes the files that owner left, listed again once the command ended, so the exit
  file its shell writes as it is stopped goes too
  (`GtLInstallReleaseRepairExamples>>#aDownloadStopsTheCommandAGoneOwnerLeftRunning`); a process whose arguments name
  those files, as a viewer of the exit file, is never signalled
  (`aDownloadNeverSignalsAProcessThatOnlyNamesTheFilesAGoneOwnerLeft`)), the unpack, the copy of a tree (every entry, or chosen ones at their
  relative paths; a source whose marker is not complete is impossible; while its clone command runs, its step shows
  the bytes its target holds so far against the source's, `GtLLauncherExamples>>#aCopyShowsTheBytesItCopiedWhileItsCommandRuns`),
  the move to a trash and back (one rename each, which never copies: the system refuses it to another volume or out of a
  folder it may not write, and the text names both; a move of a folder that is gone answers where it is or was in the
  trash, where its repaired operation put it after a cut right after the move, else where it would put it, so the
  delete from the trash finds it there or gone), the delete from the trash (which marks the trashed folder as deleting
  first, so the move back is impossible once it started, its Undo is refused, and a Plan again finishes it), and the image actions; an action of the launcher's own is a subclass of `GtLAction`
  (`GtLExampleRecordInstallationAction`). The workbench installs with the same actions: it plans the release and
  installer downloads with `GtLDownloadAction`, and its unpack, copy of entries and trash steps are subclasses that
  only find their places otherwise (`GtLUnpackReleaseAction`, `GtLCopyEntriesAction`, `GtLMoveSessionToTrashAction`,
  `GtLDeleteTrashedFolderAction`).
- **Long commands.** An action runs a program as a long command of its step: `GtLOperationStep>>#runLongOrFail:exitCodeFile:timeout:progress:failure:`
  owns the process while it runs, reports progress at each poll, deletes the exit file before, after and on a cancel,
  and fails with the exit code (127: the program is not installed), before a pointer to a log that ends the text. About
  once a second the wait asks the host whether the process still lives: one that is gone without an exit code (a full
  disk refused the file, or it was killed) fails the step at once
  (`GtLLauncherExamples>>#aLongCommandThatEndsWithoutItsExitCodeFailsAtOnce`), once the rest of the process group its
  wrapper led (its cp or curl, when the wrapper alone was killed) is stopped, TERM then KILL after the timeout
  (`GtLOperationStep>>#stopTheGroupLeftBy:`, `aLongCommandWhoseWrapperAloneWasKilledStopsItsGroupBeforeItFails`), so
  its undo never races a command that still writes. A liveness read that fails is no answer: it is read again at the
  next look (`aLivenessReadThatFailsIsReadAgain`). The step notes the members it found as the command's tree, so the
  undo that stops the command stops them too. Only that step takes a group, by the pid of the wrapper it saw alive at
  its last look: a stored undo never takes a group by its pid alone, since once the wrapper is gone a group of that id
  may be another program's; after a restart it stops only the processes it confirms by pid and start time
  (`GtLStopProcessTreeAction>>#liveTreeOn:environment:`,
  `GtLInstallReleaseRepairExamples>>#theUndoOfACommandReadBackAfterARestartNeverSignalsAGroupByItsGonePid`). The undo also deletes the files it leaves (`runLongOrFail:exitCodeFile:processFile:leaving:timeout:progress:failure:`: its exit file when it
  is a location, its process file, a part file), so the Undo of an operation cut while a download ran removes them. A
  command whose files another image may find once its own image died has a process file: the step writes the
  command's pid and start time into it once the command started, and deletes it once the command ended, else when its
  operation ends.
- **The marker rule.** The unpack and the copy create their folder under the marker rule (glossary: Folder marker),
  so a run that was cut is cleaned up and done again, a folder of the user is never touched, and an undo deletes only
  a folder its operation made (`GtLInstallReleaseRepairExamples`).
- **The endpoint**: a subclass of `GtLProcessImageEndpoint` says where its image runs from (`imageCommandIn:`,
  `installationLock` with the lock's file name, `lockOwner`) and how it holds the process (`noteSpawned:`,
  `forgetImageProcess`); the start (which fails when the process is gone right after its spawn), the check that no
  image of the installation runs, the quit, the kill of a confirmed identity and the wait for the exit are the
  superclass's (`GtLExampleLauncherEndpoint`, whose VM is where the release layout of its host places it, on the image
  with `-- --no-quit`, as an image without a command quits and the VM refuses an option of the image before `--`).
- **Intents**: a launcher's own host intents are a class-side method of `GtLHost` with the pragma `<gtlHostIntents>`
  that answers them with their labels and capabilities (`GtLHost class>>#intents`), and its own capabilities one with
  the pragma `<gtlHostCapabilities>` (`GtLHost class>>#capabilityLabels`).

### 4.4 Status: facts, states, gates, glance status

- **`GtLWorkSessionFacts`** is one immutable probe of a work session, with its time. It holds:
  - the directory, the descriptor problems, whether the installation is complete;
  - the image status file, whether its process identity is alive, whether the image was started outside;
  - the listening ports and the ports others hold, whether MCP answers, whether the channel is verified;
  - agent liveness, the latest hook event, the pulse, a crash.

  Only the monitor makes facts. Destructive steps check fresh state themselves.
- **`GtLWorkSessionStatus`** is derived from the facts, the running operation and the spec's capabilities. It has:
  - a state (`GtLWorkSessionState all`), its label and the key scripts and waits use: Unknown (`unknown`), Busy
    (`busy`), Descriptor problem (`descriptorProblem`), Starting (`starting`), Startup failed (`startupFailed`), Not
    responding (`unresponsive`), Running (`running`), Running (adopted) (`adopted`), Incomplete (`incomplete`),
    Conflict (`conflict`), Image down, agent alive (`imageDownAgentAlive`), Stopped (`stopped`);
  - an agent state: `#none`, `#working`, `#needsPermission`, `#waitingForYou`, `#unknown`, `#launchFailed`, `#ended`
    (at a start, the agent waits for you when its run has no prompt, or when it ended a turn or the conversation since
    its latest prompt and then went back to that conversation; `GtLWorkSessionStatus>>#deriveAgentState`);
  - the operation gates (which kinds it allows, and why not).

  The registry, not the state, says which kinds a state allows, so the table, the gates and the toolbar cannot
  disagree. The Menu items view (`GtLWorkSession>>#gtMenuItemsFor:`, over `menuItems`) explains every refusal (its
  columns Menu item, Allowed, A click, Why not).
  - Scripts compare states through the status: `isInState:`, `isInAgentState:` and `isInState:agentState:`, with the
    keys the waits take. A state object does not equal its key.
  - A status is *stale* when the last probe failed (`isStale`, `staleReason`): it still shows the facts before it.
  - A problem derived from the facts joins the row's problems (`GtLWorkSession>>#rowProblems`): while the image
    status says the agent image's write of the agent configuration failed, or the folder's `.mcp.json` lacks the image's
    MCP server once it wrote it, "Agent configuration: <message>" (`agentConfigurationProblem`), shown in the header,
    the glance and the Menu items view; a launch then says the agent starts without the workbench's configuration, and
    Refresh configuration writes it again and ends the problem.
  - A failed marking of the image's worlds ("worlds not marked: …") ends once Open a GT window or Close all worlds
    marked them (`GtLMarkWorldsAction`, `session.markWorlds`).
  - A read-only kind (Debug, Open folder; its planner's `isReadOnly`) is judged on the state under the operation that
    holds the work session (`GtLWorkSessionStatus>>#withoutBusyOperation`), and its plan is admitted while that
    operation runs (section 4.3).
- **Waits on a work session** (DEC-46): `waitUntilState:within:`, `waitUntilAgentState:within:` and
  `waitUntilState:agentState:within:` answer the status. They first follow the operation in flight, or the last one
  submitted while its end is not told yet (`followedOperation`), so an agent-state wait after a prompt never answers
  with the answer from before it, and an earlier refusal or failure never decides a wait. They test only a status that
  is not stale. An unknown key, an agent state of a work session without an agent, or a target that can no longer
  come signals `GtLWaitFailed` at once. The workbench tool `waitUntilWorkSession` delegates to them.
- **`GtLGlanceStatus`** is the badge: busy, not probed, failed, not responding, starting, stopped, agent unknown, asked
  you, working, ready for input, done, idle. Ordered rules derive it (`GtLGlanceStatus class>>rules`). Each kind has a
  reserved colour that no session colour uses.
- **`GtLImageCrash` and `GtLImageQuit`.** An image that ended while no operation stopped it is a crash: crash reports,
  `PharoDebug.log` and the log tail. An image that quit by itself is a quit, because its status says `quitting`. The
  Stopped row shows the reason until the next start.

### 4.5 Image sources and installations

`GtLImageSource` validates itself, resolves its parameters into the spec, adds its provisioning to Create, Retry,
Refresh image and Update image as a plan fragment of typed actions (`addProvisioningActionsTo:from:planner:`), tells the
version and whether the session owns the installation, and says what it knows of the image's workbench code
(`agentImageCodeIn:`).

| Source | What it does |
|---|---|
| `GtLReleaseImageSource` | A GitHub release (`feenkcom/gtoolkit`), downloaded once into the release cache `downloads/` (`GtLDownloadAction`: one download at a time, a part file renamed once it matches the `.sha256` published beside the asset, a warning when none is published), unpacked into `image/` (`GtLUnpackReleaseAction`) |
| `GtLLocalBuildImageSource` | `gt-installer local-build` (what `mac.sh` runs), with its own Iceberg repositories. The installer is downloaded once per tag into the release cache (`GtLDownloadAction`), and its stage lines are the progress |
| `GtLCopyInstallationImageSource` | A copy of an installation that is not running. Its `GtLCopyPlan` says what is copied (`GtLCopyEntriesAction`, the copy of a tree of Gt4Llm-Operations-Images: `cp -c`, an APFS clone, which copies where the volume cannot clone), linked (shared on purpose, for example a Lepiter database), linked file by file, or skipped. First its `GtLPreCopyHook`s, then the spec's lifecycle hooks, answer their actions at `#beforeCopy` (`GtLWorkSessionPlanner>>#beforeCopyActionsOf:from:`) |
| `GtLExistingInstallationImageSource` | An existing installation registered in place, never deleted |
| `GtLBlockImageSource` | A block: a client's own mechanism, or fakes |

- **The fragments.** Each action holds its source as a record, so the plan shows it and the journal reads it back:

  | Source | Actions, in order |
  |---|---|
  | Release | `installation.download` (the download of `Gt4Llm-Operations-Images`, `GtLDownloadAction`, into the release cache: one at a time, verified against the checksum published beside the asset), `release.unpack` (the unpack of `Gt4Llm-Operations-Images`, `GtLUnpackAction`, on the cached zip: its marker `.folder-marker.json` in `image/` says whether the unpack is in progress or complete); no version step of its own, since its tag is its version |
  | Copy | the pre-copy hooks' and the spec's hooks' actions at `#beforeCopy`, `installation.planCopy` (the entries to copy or link, never the source's marker), `copyInstallation.copyEntries` (the copy of a tree of `Gt4Llm-Operations-Images`, `GtLCopyTreeAction`, of the copied entries at their relative paths, under its marker) and `installation.linkSharedEntries` (both read the copy plan's entries as an output of the plan, `GtLOutputReference`), `session.recordVersion` |
  | Local build | `host.checkDiskSpace` (a guard), `installation.download` of the installer when no installer path is given, `build.runInstaller`, `session.recordVersion` |
  | Existing installation | `session.registerInPlace` |
  | Block | `imageSource.block`: a record that keeps the block's source |

  An action names the host intent it needs (the copy and the links `#copyWithLinks`, the unpack `#unpackArchive`); a host
  that has not built it refuses the plan before it runs, with its text (section 4.16).
- The host renders what the sources run (section 4.16): the unpack (`ditto` on macOS, `bsdtar` or `unzip` on Linux), the clone
  (`cp -c`, `cp --reflink=auto`), the executable bit, the release's download name and the VM's path in an installation
  (`GtLImageInstallation>>#vmExecutableOn:`).
- **`GtLImageInstallation`** records the build kind, origin, version (`GtLInstallationVersion`: `gtoolkit.yaml`, the
  gtoolkit commit, the repository count) and ownership. A Refresh or Update of a copy or of a local build reads the parts it keeps from
  the image it replaces where they are, until the swap moves them in (`GtLInstallationVersion>>#readKept:from:`,
  `GtLImageSource>>#pathsKeptFromTheImageReplacedBy:of:`), so the commit is that of the session's own repositories,
  not of the ones a new build made and the swap deletes
  (`GtLWorkbenchRefreshExamples>>#refreshOfALocalBuildRecordsTheCommitOfTheRepositoriesItKeeps`).
- **`GtLVersionComparison`** compares an installation's release with the workbench image's.
- **Refresh image and Update image** are planned by `GtLRefreshImagePlanner` and `GtLUpdateImagePlanner` (Refresh,
  then the steps of Start image), on a `GtLImageRefresh` of the work session:
  - a guard on fresh state (`session.checkRefreshable`): the installation is the session's own and an image folder of
    the session, no image runs from it, no other work session links into it (a copy links into its source when its
    plan links and an operation of it runs, or its installation has a link it made; a copy that failed or was
    cancelled before it linked holds none: `GtLCopyInstallationImageSource>>#linksInto:for:`), the agent folder is not
    inside it, the
    image source can provide a new one, and no repository that Refresh does not keep has work that exists nowhere
    else;
  - `session.clearImageNew` begins the provisioning in `image.new`, then the image source's fragment provisions it. Its
    undo (`session.removeImageNew`) removes `image.new`, which nothing but that operation uses, so the Undo of a Refresh
    cut before its swap and read back after a restart leaves no `image.new`; a work session forgets the new installation
    of an operation that ended without its swap, also one that ended inert after a restart. Only the steps of that
    operation see the new installation (`GtLWorkSession>>#installationIn:`); the work session's installation stays the
    old one until the swap commits it (`commitReplacementBy:`), so a Refresh cut before the swap and read back after a
    restart leaves the session on its old image;
  - `session.carryOwnWork` carries the session's own Epicea work into the new image (`GtLCarriedWork`), into the file
    named by its operation (`carried-<operation id>.ombu`), skipping the changes an earlier carried file holds (a
    Refresh keeps the installation's Epicea stores, so an Update after it carries the same changes once). Its undo
    (`session.forgetCarriedWork`) rolls that back: only that file and its record in `changes/sent.json` are removed,
    and the startup step that replays the sent files goes only when `changes/sent.json` then records no file,
    decided when the undo runs. A Refresh cut at its swap and read back by another workbench object is undone so.
    The Undo of a Refresh or Update is refused once a later one swapped in a newer image
    (`GtLWorkSessionTarget>>#refusalToUndo:`);
  - `session.swapInNewImage`, the commit point, swaps by renames only and moves the kept parts (`keptOnRefresh`) into
    the new image. A copy leaves the kept parts that the old image holds out of the new one (`installation.planCopy`
    says how many, `GtLImageSource>>#pathsKeptFromTheImageReplacedBy:of:`), so they are not copied
    only to be deleted; an unpacked release's or a local build's own copy of them is deleted in `image.new` first. Nothing is removed
    before the new image exists, and unless the new image was swapped in, the session keeps its old installation. A
    rename that fails names both folders ("could not move <image> to <trash folder>: …", `GtLImageRefresh>>#move:to:`).

### 4.6 Agent image start

- **The start planners.** Start image is planned by `GtLStartImagePlanner`, a typed planner (its kind names it with
  `planner:`), from the work session's facts. Every step is a typed action: those that reach the image are image
  actions on the work session's image endpoint (section 4.7), the others act on the work session. The kinds that
  compose a start (Create, Retry, Update image, Start and continue) add the same steps through the planner. In order:
  1. check that no image of the installation runs (`image.checkNoLiveImage`, a guard;
     `GtLImageController>>liveImageClaims`);
  2. reserve ports (`session.reservePorts`);
  3. render the agent configuration (`agent.renderConfiguration`, `GtLAgentConfigurationRenderer`), once per start and
     only for a work session with an agent: `agent-configuration.json` in the session folder, which the agent image
     writes into the agent folder at its startup (section 4.9);
  4. write `startup.st` (`session.writeStartupScript`, `GtLStartupScript`);
  5. start the image (`image.start`): the descriptor names this Start first (`startOperation` in `session.json`), then
     the VM is spawned inside the runner's critical section of the installation's canonical key
     (`GtLOperationRunner>>#critical:during:`), its identity recorded at once, `workbench.lock` (`GtLInstallationLock`)
     created exclusively. Two starts of one installation never interleave: the second waits while the first holds
     the key. The runner keeps a key's mutex only while a process holds it or waits for it, so its table stays as
     small as the starts that run. Inside that section the start checks again that the workbench allows image starts
     (`checkImageStartAllowed`): a start admitted before the workbench was disabled or withdrawn spawns no image;
  6. wait until `startup-status.json` says ready or failed (`image.waitUntilReady`). Only a status whose `cause` is this
     Start and that names this process counts, so a status an earlier Start of the same image left is never taken. Its
     outputs are the bound ports (`boundPorts`) and the agent image's startup operation that wrote the status
     (`agentOperation`), and the steps of the agent image's startup, as that status reports
     them, join the step's trace, one note each, which its journal line keeps. While the image starts, the step's
     message names the startup step it is at ("agent image: <label> <state>") and its progress counts the startup
     steps done; a timeout names that step too and notes the steps reported so far, and a failed startup step is
     noted with its message;
  7. connect and verify the control channel (`image.connectChannel`, the commit point).

  The lifecycle hooks' actions join the plan at two points: at `#beforeEveryStart` after the ports are reserved, and at
  `#afterImageReady` after the control channel is connected (section 4.17). The render comes after the hooks at
  `#beforeEveryStart`, before `startup.st`.
- **Start with a GT window** (`GtLStartWithAGtWindowPlanner`) is a start with `session.useGtWindow` after the guard:
  it writes an interactive VM and one marked world into the descriptor, for this start and the next ones, and has no
  undo, so a start that fails after it keeps the choice.
- **Provisioning** is bracketed by the work session's own steps, so no image source can forget them:
  `session.beginProvisioning` before the source's fragment (section 4.5), `session.recordInstallation` after it (an
  installation without an image file or a VM fails it), then `agent.prepareFolder` when the work session has an agent.
- **Retry** (`GtLRetryPlanner`), on an incomplete work session, plans from the facts of its descriptor (`imageSource`,
  `conversationAwaitingImport`) the conversation import a failed Create left to do, the provisioning and the start,
  without the agent launch. While the journals still hold the last Create and the repair rule admits a repair of it,
  the Retry repairs that Create (`GtLTarget>>#plan:repairsTheLastOperationOfKind:`): it journals where the Create
  journaled, and once it ended done the Create's Undo is refused. It is a plain operation, judged by its gate, only
  when nothing of that Create is left to repair: the journals no longer hold it, it ended done, or a repair of it did.
  Otherwise Retry is refused with the rule's reason, such as "Create still runs in another image (<id>)". It is refused
  while an earlier operation of the work session still owns a process that runs, such as the installer of a Create
  that an image start cut ("Create still owns process <pid>, which still runs: Retry once it has ended"); those
  processes are the fact `processesOwnedByEarlierOperations` of its plan's basis.
- **Resume after a self-update** (`GtLResumeAfterSelfUpdatePlanner`) checks that the workbench image adopted the
  restarted image and that its control channel is verified (`image.checkRestarted`, a guard), then adds the hooks'
  actions at `#resumeAfterSelfUpdate`, which read the ports the work session persisted as the fact `servicePorts`.
- **The Open a GT window steps of a launch mode** are typed actions too: the ACP mode adds `GtLOpenAcpTabAction`
  (`agent.acp.openTab`) to the plan of `GtLOpenAGtWindowPlanner` (`addOpenGtWindowActionsTo:host:`); the other modes
  add none.
- **`startup.st`.**
  1. Its code-policy block asks the spec's code policy whether to load the workbench image's packages (section 4.15 *Agent image
     code and the image contract*). Keep its own code needs workbench code of code version 5 or above; otherwise the
     block fails with the policy's text, built in the image (`GtLCodePolicy>>#refusalTextSource`).
  2. It loads them with one `MCMultiPackageLoader`; a former workbench package the image has (`Gt4Llm-Workbench-Session`)
     gets an empty snapshot in the same loader, so its classes and methods go.
  3. It runs `GtLStartupRun` on the descriptor.

  Any error, a code-policy refusal too, writes a failed status itself, so the workbench image does not wait for the timeout.
  Its `cause` is the descriptor's `startOperation`, read from `session.json` by the script itself, since the workbench
  code may not be loaded (`GtLStartupScript>>#failureHandlerTemplate`). An
  image whose code is already in place can also start through `GtLWorkSessionCommandLineHandler` (`gtWorkSession
  --descriptor=`).
- **The startup is an operation of the agent image** (DEC-71). `GtLStartupRun` stays the entry point and is its
  façade; it runs once per VM session and session folder for the whole image (`runOnce`). Its scope
  (`GtLStartupScope`, on its class side) keeps the id of the startup operation of each session folder of the current
  VM session, forgetting those of earlier VM sessions, and the current startup, which the workbench image's sources
  reach.
  - Each start makes a new operation environment from the image's VM session id, so an agent image saved and started
    again takes new ids in its new VM session. Its target is `GtLAgentImageTarget` (`agentImage:<name>`), whose
    journal is `logs/agent-image-journal.jsonl` and whose fact `startupSteps` is the spec's steps as records. The
    startup's id is `agent-<name>-<VM session>-startup`, and its cause is the descriptor's `startOperation`.
  - `GtLStartupPlanner` plans one action per startup step, the writer step included: a step that is not fatal is best
    effort, and a record of a type the image does not read is unresolved, so its step is impossible and fails the
    startup. A client's `block` step keeps its source in the plan.
  - The duties of a start run before the plan, in the order they always had: the previous run's heartbeat, watchdog
    and Beacon log stop, `logs/` exists, the new operation environment starts this VM session's Beacon log, the
    restored processes are noted, the Epicea baseline is recorded unless a step replays sent changes (one it cannot
    record is the first row of the status, with the reason), the pending rows are set, the pending status is written,
    the sockets are guarded. The heartbeat and the watchdog start after the
    end of the startup (`GtLStartupRun>>#runOnceThenBeat`).
  - `GtLStartupStatusWriter` writes the status `GtLImageStatus` from the operation's events, after every step event:
    state, steps (with the stack of a failed one), identity, its `cause`, the `operation`, bound ports, code digest,
    code version, contract, heartbeat; and `logs/startup.jsonl`, one trace per step from its `stepEnded` event (the
    operation's steps are the one record: the run's Steps view is the operation's). `logs/startup.log` is the run's
    log. `startOperation` is kept after the Start ended, so an image started by hand (`gtWorkSession --descriptor=`)
    names the last Start as its cause.
  - A step is fatal or best effort; the Startup steps view of the image status shows it in the column If it fails ("startup
    fails", "startup goes on"). A row's `fatal` is its action's (`isFatal`), also after a single-step run, whose
    plan is never best effort. Ready means every fatal step is done. A refused startup (its journal cannot be read,
    say, also a folder at its path on a real disk) writes a failed status whose first row, Plan the startup, says why,
    with the rows of the plan skipped; it stops its Beacon log, starts no heartbeat and is not kept, so a later
    startup of the same VM session runs.
  - With Beacon in the image (`Smalltalk globals includesKey: #GtLBeaconObserver`), the startup writes the events of
    its operations to `logs/beacon-agent-<VM session>.jsonl`. The class is named through `Smalltalk globals`, so an
    image without Beacon starts the same way, without the file. Delete and the trash sweep keep it with the session's
    other Beacon files (section 3.3).
  - The workbench image's single steps, Start MCP server and Refresh configuration, run through
    `GtLStartupRun>>#runSingle:causedBy:` as operations of one step, never best effort, and answer plain values (a
    port, the configuration rows as JSON). Their cause is the workbench step that asks (`<operation id>#<step
    index>`): asked again with the same cause, the image answers its earlier run instead of running the step again,
    with the outputs its journal holds (`GtLOperation>>#outputsOfStep:`, also after a restart), and a run that did
    not do its work signals its reason. A failed single step fails its row of the status, not the
    image.
  - A run given a scope of its own (an example, each image of the fake processes, `GtLFakeWorkbenchProcesses`) has its own current run, so
    it never stops or replaces the startup of the image it runs in.
  - Its watchdog (`GtLImageWatchdog`) writes `pulse.json` (`GtLImagePulse`).
- **Built-in startup actions** (the types of the `spec.startupSteps` records):
  - `GtLStopDuplicateServersAction`: stops servers inherited from the image it was copied from;
  - `GtLStartMcpServerAction`: the MCP service, a `GtLWorkSessionMcpServer` on a `GtLGuardedHttpServer`;
  - `GtLStartPharoLinkAction`: the control service;
  - `GtLMarkWorldsStartupAction`: window title, tint, top-bar label (`GtLWorldMarking`);
  - `GtLApplySentChangesAction`: replays, once, the files of the session's own work recorded in `changes/sent.json`;
  - `GtLWriteAgentConfigurationAction`: the image writes the agent folder from `agent-configuration.json` (section 4.9
    *The agent folder, its writers and ownership records*); a spec with an agent gets one with the built-in
    `GtLWorkbenchConfigurationWriter`, after the steps that start MCP services and before a client's writer steps, and
    it is not fatal;
  - `GtLBlockStartupAction`: a client's block, for example a sandbox step.
- **Port fallback.** A service whose requested port is taken falls back to the free ports of its kind's range that the
  port plan does not avoid (`GtLStartupRun>>candidatePortsFor:`, `GtLAgentImageEnvironment`).
- **Window choice.** `GtLWindowChoice` is a closed catalogue of `vmMode` and `initialWorlds`:
  - A GT window (`#gtWindow`);
  - No window (open one later) (`#windowLater`): an interactive VM with no world;
  - Headless (never a window) (`#headless`).

  Open a GT window opens a marked world later. Start with a GT window starts a stopped headless session with one.
- **Not responding.** A silent pulse makes the state Not responding after `unresponsiveAfter`. `GtLImageOsState` tells
  why: VM stopped, busy at the timer's priority, or blocked in a call. Interrupt the busy process
  (`GtLInterruptImagePlanner`) asks the watchdog, through a file, to suspend the process that keeps the image busy
  (`image.requestInterrupt`), and waits for its report (`image.waitForInterruptReport`, `GtLInterruptedProcess`). Both
  steps name the image process the plan was made for: they are impossible once it ended or another process runs in
  its place. The Processes view then offers Resume or Terminate. Resume and Terminate are kinds of the work session
  (`#resumeHeldProcesses`, `#terminateHeldProcesses`, `GtLHeldProcessesPlanner`, `image.evaluate` on the startup run),
  refused when the image holds nothing.
- **Restored processes.** Processes that a saved image brought back can be suspended at start and held for Resume or
  Terminate (`GtLSuspendRestoredProcessesPlanner`: an `image.evaluate` step that asks the startup run to suspend them,
  through the control channel and impossible without a verified one, then `session.readImageStatus`).
- **Stopping** (DEC-63). Stop image, Shut down and Stop all save when the image can (a ready image behind a verified
  channel saves and quits), else they quit without saving and keep the session's own Epicea work for the next start
  (`GtLUnsavedWork`). The image collects its garbage before it saves, so what died is finalized in the session that
  owns its handles, not at the next start (`GtLImageController class>>#collectGarbageBeforeSaveSource`). Stop without saving (`#stopImageWithoutSaving`, Lifecycle › Image, its plan shown first) always
  quits without saving and keeps that work too; its plan says that the rest of what changed in the image since its
  latest save is lost. Every stop has the lifecycle hooks' actions at `#beforeStop` right before it quits the image; a
  hook that answers none adds nothing, and one that cannot be read or fails to answer adds none either and is a
  problem of the session, so a hook never refuses a stop. Such an action that fails when it runs is best effort: its
  step is shown failed, the session keeps the failure as a problem, and the stop goes on. Kill never saves, runs no
  hook and says what it loses.
  Each kind has a typed planner (`GtLStopImagePlanner`, `GtLStopWithoutSavingPlanner`, `GtLKillImagePlanner`, on
  `GtLEndImagePlanner`) that plans from the session's facts: the image process (`imageIdentity`), whether it is alive
  (`imageAlive`), why it cannot save (`saveRefusal`) and whether its unsaved work can be read (`unsavedWorkReadable`).
  They are the plan's basis, so a plan shown before one changed is stale: a Stop image plan that promised a save is
  refused once the channel is lost, and the plan shown again quits without saving. The steps are image actions that
  name the process the plan was made for (`image.saveAndQuit`, `image.quit`, `image.kill`, `image.waitForExit`,
  `GtLImageStopAction`); after a quit without saving or a kill, `session.keepUnsavedWork` (`GtLKeepUnsavedWorkAction`)
  writes the changes file the plan names; when that work cannot be read, the quit or the kill says that it loses it.
  Checked again when they run, an image that restarted since the plan makes them impossible, and an image that is
  gone satisfies them: a Stop whose image already died is done, and its outcome says that nothing was saved because
  the image was not running. Shut down finds the image when it runs (`image.findLive`, `GtLShutdownImagePlanner`), so
  its actions name no identity; when `image.findLive` adopts an image that restarted since the channel was opened, it
  opens a new channel, so the save goes to the image found. Whether to save is a choice of each stop, not a setting of
  the session.
- **The processes an operation owns** have the core's `process.stopTree` undo, journaled when a step owns a process
  (its pid and start time). The members of its tree found when it was signalled (`GtLOperationEnvironment>>#noteProcessTree:of:`)
  are kept in memory only: after a workbench image restart, an Undo stops the owned root by identity, but a child
  that ignored TERM and outlived its root is no longer found below it, and stays (a known limit). A process an
  operation no longer owns (it ended by itself, or its step handed it over) gets its `compensated` line as skipped
  (`GtLOperation>>#release:`), so an Undo after a cut never signals a pid that another process may have taken
  (`GtLOperationRepairExamples>>#aLongCommandThatEndedIsNoUndoAfterACut`). An operation cut while its long command
  ran has no such line; once the command ended by itself, an Undo whose every step stops a process tree none of whose
  members lives, and that left no file to delete, is refused: "nothing of <operation> is left to undo: the processes
  its undo would stop have ended" (`GtLUndoPlanner>>#stopsOnlyEndedProcesses:on:`,
  `GtLOperationRepairExamples>>#aLongCommandThatEndedAfterACutIsNoUndo`). A stop that names the files its command
  leaves (a download's part and exit files) is still needed while they are there, and deletes them
  (`GtLInstallReleaseRepairExamples>>#theUndoOfADownloadCutWhileItRanDeletesItsPartAndExitFiles`).

### 4.7 The control channel

- `GtLControlChannelKind` makes channels. `GtLPharoLinkChannelKind` and `GtLPharoLinkControlChannel` are the only real
  kind (DEC-03).
- `GtLControlChannel` evaluates clean block sources with a timeout, in a protected process, and answers a
  `GtLRemoteResult`: a value, an error or a time out. A failure is never a debugger in the workbench image.
- After connecting, the channel verifies the identity of the image: the remote image directory and the VM session id.
- `GtLChannelConnector` is the seam. `GtLFakeChannelConnector` and `GtLFakeControlChannel` stand in for it in examples.
- PharoLink signals a failure in the agent image as a `PharoLinkRemoteError`, which is a Notification, not an Error: a
  handler on Error misses it, and its default action opens a debugger. The channel catches it and answers a failed result
  (`GtLControlChannel>>#resultOf:`).
- **The image endpoint.** `GtLImageEndpoint` is what the image actions (`GtLImageAction`) act on; a work session's is its
  `GtLImageController`, which its target answers (`imageEndpoint`). Its remote calls answer plain values (a port, JSON
  rows), never remote objects. `image.evaluate` sends a source through the verified channel; the image writes its value
  as JSON and the workbench image decodes it (`GtLImageController class>>#plainValueSourceOf:`), so no proxy stays
  registered in the agent image. nil, booleans, integers, finite floats, strings, Arrays and Dictionaries with string
  keys, nested at most 64 deep, come back as values; any other value (a fraction, an infinite float, another
  collection class, a cycle) fails the step with a text that names its class. A source that does not parse, or that
  returns with `^`, is refused before it is sent (`GtLImageController class>>#sourceRefusalOf:`). Without a verified channel it is
  impossible, and it is never repeated after it may have run.
- The channel is used for:
  - saving and quitting;
  - opening and closing worlds and re-marking them (a failed re-marking is a problem of the row until the image
    ends; a re-marking that ends after a restart of the image does not set it);
  - the ACP driver;
  - permission answers;
  - Refresh configuration in the image;
  - tool-call lookup (`GtLImageToolCall`);
  - the image playground (`GtLImagePlayground`, `GtLImageEvaluation`).

### 4.8 Agents

**Agent kind** (DEC-33, DEC-50). The agent kind is a strategy, and nothing outside it needs to know which agent runs.
- `GtLAgentKind` (role `agentKind`) says, for its agent:
  - what goes into the agent folder: its instructions file (`instructionsFileName`), where the configuration parts
    write (`rulesFolder`, `skillsFolder`, `subAgentsFolder`, `settingsFilesFolder`; nil for what the agent does not
    read, which the part notes), whether rules go into the instructions (`writesRulesIntoInstructions`), its settings
    keys and hooks (`configurationContributionsIn:`, `settingsFileEntriesFor:`), the files a launch writes
    (`prepareAgentFolderFor:in:`);
  - the command lines of a new and a resumed conversation (`terminalCommandLineFor:conversation:in:continuing:`,
    `resumeLineFor:in:`), the variables of a launch (`launchVariablesIn:`), its MCP configuration and deliveries
    (`mcpConfigurationFor:in:`, `mcpDeliveryChoicesIn:`, `useMcpDeliveryChoice:among:in:`, `mcpDeliveryNoteIn:`;
    the form's offer is `offeredMcpDeliveryChoicesFor:in:`);
  - how a conversation gets its id (`identityModeIn:`, `capturedIdentityOf:in:`), its state without hooks
    (`liveness:of:in:`), its hook events (`eventKindOfHookNamed:data:`, `installedHookEvents`), where its transcript is
    (`transcriptFileFor:in:`) and how it is read (`entryReaderFor:`);
  - the trust of a folder (`trust:in:`, `untrust:in:`), the conversations of its own store
    (`continuableConversationsFor:`, `importConversation:into:`), whether it runs through ACP (`runsThroughAcp`,
    `acpClientClassName`, `acpAdapter`), whether it can run the workbench agent (`canRunTheWorkbenchAgent`);
  - its form sections (`formSectionsFor:`, section 5 *The user interface*), its setup types (below), the nouns the
    shared texts use for them (`setupTypeNoun`, `setupTypesNoun`, `setupRowLabel`; Claude Code: "Claude settings
    type", "Claude settings types", "How Claude Code runs"; Codex: "sign-in type"), the texts of how it runs
    (`setupLongTextFor:in:` for the Overview row, `setupShortTextFor:in:` for the header and the summaries), the object
    its Setup row opens (`inspectableSetupFor:in:`) and how the workbench tools name it
    (`GtLAgentKind class>>#toolName`: `claude`, `codex`).
- `GtLCodingAgentKind` (abstract) is a kind that is a coding agent's command-line program. It holds `settings` (a
  `GtLAgentSettings`) and `setup` (its setup: the Claude setup, or Codex's sign-in type), and does what runs the same
  for each: giving a kind without a setup its first one, once (`GtLAgentKind>>#completeIn:` sends
  `completeIn:environment:`, which uses the hook
  `newSetupIn:environment:`: the first offered type), then letting the setup complete itself each time, the notes of
  a type no longer offered, the command line of a launch with the settings' arguments, the spec record.
- `GtLClaudeCodeAgentKind` (type `claudeCode`, executable `claude`) adds `mcpDelivery` (`GtLMcpDelivery`) and
  `setsAgentColor` (`/color` for a Terminal run without a prompt). It is the only kind that runs the workbench agent.
  Its first setup takes the workbench's `claudeFolder` unless the agent environment (a profile) sets
  `CLAUDE_CONFIG_DIR` (`newSetupIn:environment:`). `claudeFolderFor:in:` answers the Claude folder a run of a spec
  uses: the setup's folder, else the `CLAUDE_CONFIG_DIR` of the resolved agent environment, else `.claude` in the
  agent's HOME (the agent home, or the HOME a profile sets). The trust file, the transcripts, the conversations to
  continue, the form's lines and the login all use it, and the texts name it as `~/…` against that HOME
  (`claudeFolderTextFor:in:`). A work session's Overview row and header open a `GtLResolvedClaudeSetup`: the setup
  with the spec and workbench, whose Setup view names the folder and trust file of the resolved environment and, for
  a folder shown as `~/…`, which HOME `~` is ("~/.claude (Claude's default; ~ is /home)", "~/.claude-own (the
  profile's; ~ is /home)"; `GtLClaudeSetup>>#folderRowsIn:home:`). The resolved environment always holds HOME, so it
  says so for the agent home as well as for a HOME a profile sets.
- `GtLCodexAgentKind` (type `codex`, executable `codex`): its MCP delivery is always `GtLCodexMcpDelivery`; no agent
  colour, no sub-agents, no Bedrock, not the workbench agent.
- `GtLScriptAgentKind` (a `/bin/sh` script that writes a Claude-format transcript) runs the whole path without a real
  agent.

**Agent settings.** `GtLAgentSettings` is what the settings of every agent share: `model`, `summaryText`,
`commandLineArgumentsFor:`, `acpRequestEntriesFor:`, `environmentEntries`, `notesFor:`, `actsWithoutAsking` (the run
acts without asking: Claude's permission mode, Codex's approvals `never`) and the fields of the header's properties
(`sessionOptionsIn:`, `livePairsIn:`). Each agent has its own subclass and its own edits; they share nothing else
(DEC-52).

**Claude settings.** `GtLClaudeCodeSettings` holds the model, the context size (model default, 1M or 200K), effort,
ultracode, permission mode (`GtLClaudePermissionMode`) and language (English by default).
- For Terminal they become `--model`, `--effort`, `--permission-mode` and `--settings '{…}'`. 200K is
  `CLAUDE_CODE_DISABLE_1M_CONTEXT=1` plus `CLAUDE_CODE_AUTO_COMPACT_WINDOW`.
- For ACP they become request entries and configuration options.
- A setting at its default is not passed. The exceptions are language and permission mode, which are explicit unless
  left to the agent folder (`fromAgentFolder`).

**How Claude Code runs** (the Claude setup, DEC-17, DEC-18, DEC-57). `GtLClaudeSetup` (role `claudeSetup`) is two
things. Its slot `claudeFolder` (JSON key `configDirectory`) is the Claude folder Claude Code runs with: nil is Claude's default, `~/.claude` of
the agent home, with no `CLAUDE_CONFIG_DIR` (Claude Code then keeps its `.claude.json` in the agent home); another
folder is set as `CLAUDE_CONFIG_DIR` (`addVariablesTo:`) and holds its own `.claude.json`. The provider and every other
setting come from the settings of that folder and of the agent folder. Its subclass is the Claude settings the workbench
writes for the session into the agent folder (`settingsEntries`), one choice per session, the Claude settings type. It
also names the variables the agent must not inherit (`removedVariableNames`) and the Claude folder and trust file
(`claudeFolderIn:home:`, `trustFileIn:home:`); the Setup view (`gtSetupFor:`, rows `setupRowsIn:home:`: Claude
settings type, Claude folder, Trust file, Settings written, Variables set, Inherited, Removed) shows them. The first
row names the type (`typeLabel`: None, Bedrock, Gateway). An empty part says so: Variables set "none", Inherited "the agent's environment but the removed ones",
Settings written "none: the folders' own settings decide", Removed "none: inherited ones still reach it".

| Setup (type) | Effect |
|---|---|
| `GtLNoSettingsClaudeSetup` (choice `none`, record type `agentFolder`, "None: the Claude folder's and the project's own settings", short "no settings written", type label "None") | The default. Writes no key, sets no variable but the Claude folder's, removes none: variables inherited from the workbench image or a shell profile (such as `CLAUDE_CODE_USE_BEDROCK`) still reach Claude Code, and the Environment view lists them. Its notes name the provider keys an existing agent folder sets. It offers Log in (`offersLogin`). Its record type is `agentFolder` (`jsonType`); its name in `settings.json` is `none` |
| `GtLBedrockClaudeSetup` (`bedrock`, "Bedrock") | Writes `CLAUDE_CODE_USE_BEDROCK=1`, the AWS profile and region, the model id per family and `awsAuthRefresh` into `.claude/settings.local.json` (or `.claude/settings.json`, `settingsFile`). Missing values come from the workbench's Bedrock settings, then `~/.aws/config` of the agent home (`GtLAwsConfiguration`: the only profile, else the first SSO one, else default), then the model ids of the region (`modelIdsCompletedByTheRegion`); never from the Claude folder's `settings.json`. The region check still counts a region given there or in the agent folder's own settings (`isAwsValue:givenIn:folder:`), since Claude Code reads it; without one it refuses with "Claude Code through Bedrock needs an AWS region, …: type one here, or choose None: the Claude folder's and the project's own settings" (the last part only where None is offered). Since the agent folder's `settings.local.json` comes first, Bedrock chosen on a Claude folder that has Bedrock settings of its own replaces their profile, region and model ids; such a folder is run with None. No Log in |
| `GtLAbstractBedrockClaudeSetup` | The root for a client's own Bedrock variant |
| `GtLExampleGatewayClaudeSetup` (`example.gateway`, examples only) | A client kind that sets `ANTHROPIC_BASE_URL` and removes the Bedrock variables |

The choices are `#none` and `#bedrock`; `#agentFolder` (the record type) and `#plain` are no choice names and are
refused.
- **The Claude folder.** A request's folder comes, in this order, from what the request types (`claudeFolder:`,
  section 4.2), else a profile's own `CLAUDE_CONFIG_DIR`, else the workbench setting `claudeFolder`, else Claude's
  default. `claudeFolder` is applied once, when the kind gets its first setup: a later change of the setting does not
  reach a request already open, and a request that typed `~/.claude` keeps Claude's default. A switch of the Claude
  settings (`useClaudeSetupChoice:`, `useClaudeSetup:` with a setup without a folder, the Bedrock box's Load and
  Import) keeps the folder. A chosen folder that does not exist or has no `.claude.json` gives a note, not a problem
  (`GtLWorkSessionRequest>>#claudeFolderNotes`, `GtLClaudeSetup>>#claudeFolderNotesForHome:`, `GtLClaudeFolder>>#hasLogin`):
  "the Claude folder ~/.claude-custom does not exist yet: log in first (Log in…), or Claude Code stops at its
  first-run onboarding" ("has no login yet" for a folder that exists). While the setup has no folder of its own (the
  editor is empty, or holds a spelling of Claude's default) and the agent's environment makes Claude Code run with
  another folder than the agent home's `.claude`, a note under the editor names it
  (`GtLClaudeCodeAgentKind>>#folderInUseNoteFor:in:typed:`, given the editor's text). The `CLAUDE_CONFIG_DIR` of the
  environment wins over a typed default, so the note says so: "~/.claude is Claude's default, but this profile sets
  CLAUDE_CONFIG_DIR=~/.claude-own, which Claude Code uses: type another folder, or use a profile without
  it"; for a HOME a profile sets, "~/.claude is the .claude of the agent's HOME /profile/home (its profile)". Only an
  empty editor gets "empty: Claude Code runs with ~/.claude-own, the CLAUDE_CONFIG_DIR of the agent's environment (its
  profile); type a folder to choose another" or "empty: Claude Code runs with ~/.claude, the .claude of its HOME
  /profile/home (its profile); type a folder to choose another".
- **Log in.** `GtLWorkSessionRequest>>#claudeLogin` answers a `GtLClaudeLogin` (`GtLClaudeLogin class>>#workbench:spec:`,
  the agent kind is the spec's); `open` opens a terminal running Claude Code on the folder a work session of the
  request would use (`folderName`), with that session's HOME and, for a folder that is not the setup's own, the
  `CLAUDE_CONFIG_DIR` of its environment (`sessionEntries`): `exec env [CLAUDE_CONFIG_DIR=…] HOME=… 'claude'`. The
  user types `/login` once. The form offers it for None only, on any folder (`offersLogin`); a Bedrock-only workbench
  has no Log in. `claudeLogin` answers nil for a request without Claude Code (Codex, or no agent).
  `GtLWorkbenchAgent>>#claudeLogin` is the same login for the workbench agent's spec, on the same terms (section 4.17).
- **A setup record of a type the workbench does not know**, such as `plain`, reads as an unresolved record
  (`GtLUnresolvedRecord`) whose problem names it ("Unknown claudeSetup type 'plain'"), and is written back as it
  was read.

**Codex settings.** `GtLCodexSettings` (role `codexSettings`) holds the model (free text, with the models of the Codex
home's `models_cache.json` as suggestions, `GtLCodexHome>>#cachedModelNames`), the reasoning effort (`low`, `medium`,
`high`, `xhigh`, `max`, or Codex's default), the approval policy (`on-request` by default, or `never`), the sandbox
(`read-only`, `workspace-write` by default, `danger-full-access`), web search, and the recorded hook choice
(`writesHooks`, `bypassesHookTrust`, section 4.10 *Hooks and the registry*).
- For Terminal they become `-m`, `-a`, `-s`, `-c model_reasoning_effort="…"`, `--search` and
  `--dangerously-bypass-hook-trust` (`commandLineArgumentsFor:`). The approvals and the sandbox are always passed,
  so a run does not depend on the Codex home's `config.toml`; the model and the effort only when set and when the
  sign-in type passes them (`GtLCodexSetup>>#passesModelSettings`). The effort and web search also go into the
  folder's `.codex/config.toml` (`projectConfigurationEntriesFor:`).
- For ACP they become the model, a `reasoning_effort` configuration option and one mode of the adapter for the
  approvals and the sandbox (`acpModeId`): `read-only` (on-request, read-only), `workspace-write` (on-request,
  workspace-write), `agent-full-access` (never, full access); another combination gets the mode that never acts more
  freely, with a note (`acpModeNote`). Web search has no ACP option.

**Codex sign-in types.** `GtLCodexSetup` (role `codexSetup`) names the Codex home (`codexHome`, `CODEX_HOME`; nil is
the account's `~/.codex`, `GtLCodexSetup class>>#defaultHomeIn:`) and whether the workbench passes the model and the
effort.

| Setup (type) | Effect |
|---|---|
| `GtLPlainCodexSetup` (`plain`, "Codex login") | Codex with the login of its Codex home. Log in runs `codex login` there once (`GtLCodexLogin`); a note says when the home has no `auth.json` (only its existence is checked) |
| `GtLCodexHomeConfigSetup` (`codexHome`, "Model from the Codex home") | Leaves the model, the effort and the provider to the Codex home's `config.toml`: no model flag, no model key. Approvals and sandbox are still the request's |

A Bedrock type for Codex would be one more subclass with its own variables and keys; there is none (DEC-51).

**Setup types offered** (DEC-51). A coding agent kind names its root class (`setupTypeRoot`), its setting
(`setupTypesSettingKey`) and its defaults (`defaultSetupTypes`); its types are the registered form choices under the
root (`setupTypeClasses`, without the example-only ones), each named by its form choice (`formChoice`), which is also
its name in `settings.json`.
`GtLWorkbench>>#offeredSetupTypeClassesOf:` answers the types the setting lists, in its order, then the example-only
types where the workbench names them. A new request takes the first one (`GtLCodingAgentKind>>#newSetupIn:environment:`). The
form, the Settings view and the tools show only offered types; a kept type that is not offered is shown with "(not
offered by this workbench)" (`setupTypeTextIn:`) and still runs. For Claude Code the machinery is the same and only
its texts differ: what it offers are the Claude settings the workbench can write for a session, not sign-in types.
The selectors say setup type for both agents; the settings keys are `claudeSignInTypes` and `codexSignInTypes`.
- The agent's environment (`GtLAgentEnvironment`, `GtLAgentEnvironmentEntry`) is resolved at launch
  (`GtLWorkbench>>resolvedAgentEnvironmentFor:`).
- Values go into a 0600 file in a 0700 folder (`GtLAgentEnvironmentFile`), which the wrapper reads and deletes before
  the agent starts. No value is written into a wrapper, a trace or a journal.
- The agent's HOME comes from the user database, never from `$HOME` (the host's `account`, `GtLAccountService`).

**Launch modes.** `GtLAgentLaunchMode` gives a mode's capabilities, launch steps, identity mode, liveness, stop and
abandon, and resume line.

| Mode | How |
|---|---|
| `GtLTerminalLaunchMode` (`#terminal`) | Trusts the agent folder (`trustsTheAgentFolder`), opens a terminal (`GtLTerminalApplication`; `GtLMacTerminalApplication` on macOS) with a `GtLAgentWrapperScript`, and waits for the agent's pid file. Claude Code: the conversation id is pre-assigned with `--session-id`; continue uses `--resume`. Codex: `codex -C <folder> …`, the id is captured (below); continue is `codex resume <id> -C <folder> …` |
| `GtLAcpLaunchMode` (`#acp`) | Provisions the kind's adapter once per pinned version (`GtLAgentKind>>#acpAdapter`, `GtLAcpAdapter`, npm, under `downloads/acp/`): `claude-agent-acp` 0.114.0 or `@agentclientprotocol/codex-acp` 2.14.1 (`GtLAcpAdapter class>>#codexAcp`). Then it drives `GtLAcpSessionDriver` in the agent image through the channel, which opens the ACP tab with the client the request names (`client`: `GtLACPClaudeCodeClient` or `GtLACPCodexClient`, `acpClientClassName`). An image without that client, or whose older driver cannot read client names, is refused before launch (`checkImageCanDriveAcpIn:`). The identity is captured from the adapter's session id (for Codex the thread id, which is also the rollout's), and liveness comes through the channel. Without a world the tab opens later (`addOpenGtWindowActionsTo:host:`). Until then, permissions and questions are answered from the workbench (`GtLPermissionsPage`, `GtLPendingPermission`, `GtLPendingQuestion`, `GtLPermissionAnswer`, `GtLQuestionAnswer`). Continue is a new run, allowed only while the agent waits: a Claude Code conversation is loaded by id (`session/load`, its stored session handed to the client), a Codex conversation is resumed by id (`session/resume`, not replayed) when the agent image's gt4llm can resume, and an adapter that cannot resume then fails the start with the reason; an agent image whose gt4llm cannot resume loads it (`session/load`), and the launch ends with a note that says so (DEC-55; `GtLAcpSessionDriver>>#continue:with:in:`) |
| `GtLDetachedLaunchMode` | The wrapper as a detached background process with no terminal: the script agents of the examples (workers have no agent, `GtLNoAgentLaunchMode`). Its run mode is reported as `detached`; the form does not offer it |
| `GtLNoAgentLaunchMode` | No agent (workers, image only). It is the null object of every work session without an agent, also of older descriptors that name no launch mode (`GtLWorkSession>>launchMode`, `GtLWorkSessionSpec>>launchModeOrNoAgent`): every agent call (`sendPrompt:`, `continueConversationWith:`, Continue, `answerPermission:`, `stopAgent`, `pendingRequestsThen:`) answers "this work session has no agent" in every state |

- The agent's operations are plans of typed actions (`GtLAgentAction`), made by the planners of their kinds:
  `GtLNewConversationPlanner` (`#launchAgent`), `GtLContinueConversationPlanner` (`#resumeAgent`),
  `GtLStopAgentPlanner` (`#stopAgent`, one `GtLStopAgentAction`, the commit point) and `GtLAnswerPermissionPlanner`
  (`#answerPermission`, `GtLAnswerAgentAction`). Create and Start and continue compose the launch with the same
  planner (`GtLAgentLaunchPlanner`). A launch is the agent kind's actions before it (Codex reads its own MCP
  servers, below), Prepare launch (`GtLPrepareLaunchAction`), which records the run as pending and holds the prompt,
  then the launch mode's start actions (`addStartActionsTo:launchStep:host:`; through ACP the image check is a guard,
  the start is the commit point in every mode), and the lifecycle hooks' actions at `#afterAgentLaunch`. A prompt into
  a live ACP session that waits is one action (`GtLSendAcpPromptAction`). A run still pending at the end fails.
  - The launch step holds the prompt it sends (`GtLAgentLaunchPlanner>>#plannedPromptOf:in:from:`), as the lifecycle hooks
    render it (`promptFor:given:`), so the plan confirmed holds the prompt sent. When a step of the same plan makes the
    setup result (a Create), it holds a reference to that step's output and renders the prompt when it runs; otherwise
    it holds the prompt as a literal, rendered from the setup result read as a fact, and a setup result that changed
    after the plan was shown makes the plan stale. The Plan view shows what each step holds (its Holds column): the
    prompt the launch step sends, and the parameters of each typed action, each as the action shows it
    (`GtLAction>>#heldTextAt:`): a stop action shows the image process it names by pid and start time, not as JSON.
    The Steps view of an operation offers Check now on every typed step that has a check (`GtLAction>>#hasCheck`), which
    asks its check again on the read-only host (`GtLWorkSessionOperation>>#checkNowOf:`). Check now says what the
    check finds now (a Save and quit image that saved: "no image process is alive: nothing to save"); "nothing was
    saved" is only the outcome of a commit point skipped because the image was not running
    (`GtLAction>>#skippedReasonFrom:`).
- `GtLAgentLaunch` names the prompt, resume and MCP service. Its default service is the last run's, else the image's
  first.
- `GtLWorkSession>>sendPrompt:` is what the Chat's Send does: it continues the current conversation when the state
  allows it, starting a stopped image first (Continue), else starts a new one. It is refused while a Terminal run is
  alive (Claude Code or Codex). `launchAgent:` always starts a new conversation, `continueConversationWith:` always continues the current one.
  An ACP prompt marks the run `#prompted` at the workbench image's time.
- Only *gone* ends a run. *Unknown* keeps it (`GtLAgentLiveness`).

**Codex identity and state** (DEC-53). Codex takes no id at launch, so it is captured (`#captured` in both run modes):
- in Terminal, from the SessionStart hook record when the folder has the workbench's hooks; otherwise each monitor
  tick asks the kind (`GtLWorkbenchMonitor>>#captureIdentities`, `GtLWorkSession>>#captureIdentity`,
  `GtLCodexAgentKind>>#capturedIdentityOf:in:`). `GtLCodexHome>>#sessionStartedIn:since:until:excluding:` reads only
  the day folders from the day before the launch to the day after now, at most a week of them
  (`GtLCodexHome>>#dayFoldersFrom:to:`; Codex files a session under its own local date,
  and the workbench image keeps the zone it started with), only rollouts changed since, up to their `session_meta`, and takes
  the oldest top-level session whose `cwd` is the agent folder, started since the launch (with a clock margin), of an
  id no other conversation of the workbench has. A run that ended before its rollout was found is scanned once more
  (`GtLWorkbenchMonitor>>#takesTheLastIdentityScanOf:`);
- through ACP, from the adapter's session id.

Without hook records the state follows the rollout (`GtLCodexAgentKind>>#liveness:of:in:`): a task started and not
completed is working, else the agent waits for you. Permission prompts are not seen in Terminal then; through ACP they
reach the workbench as for Claude.

**MCP delivery.** These are DEC-19 and DEC-20. Each agent offers the same deliveries in both launch modes.

| Codex delivery | Terminal | ACP |
|---|---|---|
| `GtLCodexTurnsOffItsOwnMcpDelivery` (`#codexRunOnly`, default) | the run's servers in the folder's `.codex/config.toml`; Codex's own servers turned off with `-c 'mcp_servers={…}'` on the command line and the resume line | the run's servers in the request; Codex's own turned off with `CODEX_CONFIG`, merged over the one the adapter would otherwise get |
| `GtLCodexMcpDelivery` (`#codexConfig`) | the run's servers in the folder's `.codex/config.toml`, and Codex's own | the run's servers in the request, and Codex's own |

- **Codex's own servers.** Before every Codex launch the plan reads them ("Read the agent's own MCP servers",
  `GtLReadOwnMcpServersAction`): `codex mcp list --json` of the codex the launch runs (the adapter's through ACP),
  with the run's `CODEX_HOME` and `HOME`, in the agent folder, without blocking and for 15 s at most
  (`runCapturing:timeout:`; past it the command and its children are killed by identity), else a text scan of the
  Codex home's and the folder's `config.toml`
  (`GtLCodexConfigurationFile`) with a note. Only names, transports, host:port or the command's basename, enabled and
  sources are kept (`GtLAgentOwnMcpServer`, `GtLAgentOwnMcpServers`); the run records them (`ownMcpServers`) with the
  names it gave the agent (`givenMcpServerNames`). Through ACP the workbench's own unedited `.codex/config.toml` is
  removed first. A server of Codex's own named like one of the run's is refused with the remedies. The check runs once
  the image runs, since a server name may hold the port the image bound (the server name option with `<port>`), so the
  refusal says that the agent image keeps running and that a New conversation starts once it is fixed.

| Claude Code delivery | Terminal | ACP |
|---|---|---|
| `GtLStrictRunMcpDelivery` (default) | `--mcp-config <session>/mcp-<launchId>.json --strict-mcp-config`: only the run's servers | the request carries the run's servers and `claudeCodeOptions` `{strictMcpConfig: true}`, which the driver gives claude-agent-acp as SDK options; an agent image whose gt4llm cannot pass them runs not strict, and the start step says so; another adapter fails the start with the reason |
| `GtLRunMcpDelivery` | `--mcp-config` without strict; a run server wins over a folder server of the same name | the request carries the run's servers; the adapter also loads the folder's `.mcp.json` and the user's servers |
| `GtLFolderMcpDelivery` | the agent image writes its own MCP server into the folder's `.mcp.json` at every start, and enables it; before each launch the run's other servers are written there, in the group `mcpDelivery/<work session>`, and enabled in `settings.local.json`; a launch never writes the image's server, and a folder without it is the work-session problem "Agent configuration" (`GtLFolderMcpDelivery>>#imageServerProblemIn:`) | nothing in the request; the adapter reads `.mcp.json` |

- **MCP servers.** `GtLMcpServerConfiguration` has three kinds:
  - `GtLAgentImageMcpServer`: one per MCP service of the image, never stored;
  - `GtLHttpMcpServer`: URL, headers with `${NAME}` references, an optional `headersHelper` that only Claude Code reads (Terminal, or the folder's `.mcp.json`): ACP and Codex refuse it, each
    delivery with its remedy (`GtLMcpDelivery>>#headersHelperRemedy`: "the agent folder's .mcp.json or Claude Code in
    Terminal" for Claude Code through ACP, "Claude Code in Terminal" for Codex);
  - `GtLStdioMcpServer`.

  Each server gives its Codex table (`codexEntryIn:`) or the reason Codex cannot take it (`codexRefusalReason`), and
  its refusal through ACP (`acpRefusalReasonFor:`, with the delivery's remedy). `GtLMcpDelivery>>#problemsOfMcpServers:in:`
  is the one place for these refusals in both run modes; the Codex delivery reports them as problems of the request,
  and the Configuration view shows the Codex table.

  Known servers are class-side `default` methods with `<gtLWorkbenchKnownMcpServer: n>`. Secrets are never stored, only
  `${NAME}` references to the agent environment.

- **The MCP servers view** (`GtLWorkSession>>#gtMcpServersFor:`) lists the servers the agent gets: the work session's and
  the agent's own (Codex: what the last launch read; Claude Code: the Claude folder's `.claude.json`, its project entry
  for the agent folder, and the folder's `.mcp.json`), each with its source and what it is for the run (given, turned
  off for the run, off in its configuration, given too, blocked by strict, or replaces this work session's server),
  and the calls of each server. Showing the view reads nothing and changes nothing: it shows what was read last; its
  "Read again" action reads the agent's own servers again in the background (`readOwnMcpServersAgainInBackground`),
  and only reads. Removing the Codex project file the workbench owns is a step of the launch
  (`GtLAgentKind>>#prepareListingFor:in:`, before the listing). A launch that trusts the agent folder counts the
  folder's own `.codex/config.toml` servers as well.
- **Tool calls of outside servers.** A tool call is judged against the run live at its start (`GtLWorkSession>>#runAt:`),
  never the current spec: `GtLAgentToolCall>>#isOfAnOutsideServer` is true when its server is none of that run's given
  names, compared after rewriting every character outside `[A-Za-z0-9]` to `_`; `GtLWorkSession>>#toolCallsOfOutsideServers`
  lists them. The chat flags such a call (`GtLAgentToolCallElement`, "outside server"), and the MCP servers view
  counts them. A run records whether it was strict; a run started not strict (an ACP launch whose gt4llm cannot pass
  the strict options) says so (`GtLAgentRun>>#isNotStrict`).

**Conversations, transcripts, activity.**
- `GtLWorkSessionAgent` holds the conversations (`GtLAgentConversation`) and their runs (`GtLAgentRun`, with
  `GtLLaunchOutcome`, `GtLAgentEvent`).
- The transcript is the source of activity (DEC-05): Claude's JSONL file in `projects/<slug>/<id>.jsonl` of the Claude
  folder, or the Codex rollout in `$CODEX_HOME/sessions/YYYY/MM/DD/rollout-<time>-<id>.jsonl` (the hook's
  `transcript_path`, else found by id, `GtLCodexHome>>#rolloutOf:`).
  - `GtLTranscript` owns the file, its entry reader, the activity its `GtLAgentActivityBuilder` fills and the persisted
    snapshot. Reads are one at a time; each chunk is read and decoded outside its lock and applied under it (a work
    session's mutex is taken before it), so a Chat waits for one apply at most; a read is refused while the caller
    holds the lock. It is caught up only once the chunk it read is applied, and it announces `GtLTranscriptRead`,
    which says whether the file was read again from its start (`isRestart`).
  - gt4llm's session reading layer (`Gt4Llm-AgentSessions`) reads it: `GtLSessionEntryReader` (made by
    `GtLAgentKind>>#entryReaderFor:`) reads incrementally, by byte offset, in bounded chunks, and reads again from the
    start when the file got shorter or its first 1024 bytes changed; a record that fails to decode changes nothing of
    its decoder's state (`GtLSessionDecoder>>#forgetRecord`), so the records after it decode as if it was not there,
    and a file read again from its start links its side chains again. In an example or a test, a store without a
    root of its own refuses (`GtLSessionStore>>#defaultDirectory`), so no example reads the user's own sessions. Its
    decoders (`GtLClaudeCodeDecoder`,
    `GtLCodexDecoder`) turn the agent's records into entries, and `GtLAgentActivityBuilder`, a visitor of the entries,
    feeds the activity's neutral API (Codex: `session_meta`, `turn_context`, task started and complete, prompts,
    answers, function, custom, command and MCP tool calls with their outputs, MCP calls named
    `mcp__<server>__<tool>`, token counts as running totals, the context window). The builder's rules: a prompt the user
    queued while the agent worked (Claude Code's
    `queued_command`) starts its own turn; Claude Code's `turn_duration` record ends its turn, as Codex's task
    completion does; a task notification gives its call (an Agent call or a command run in the background) the final
    result and ends it, also in an earlier turn; and a sub-agent's usage is not the main conversation's. Codex records a
    prompt, an answer and a tool call twice (a response item and an event), so it keeps each once: an answer text that
    is the same as the turn's last text is that text again, and the same words after another text are a text of their
    own; prompts come from the `UserMessage` items once the rollout has them, and the injected
    `# AGENTS.md instructions for …` and `<…>` context messages are never prompts.
  - Claude Code's user texts: a text that starts with a tag is a prompt unless Claude Code wrote it, in a tag of its
    own (`GtLClaudeCodeDecoder class>>#injectedTagNames` and `localCommandOutputTagNames`: local command output and caveat, command, bash, system
    reminder, prompt-submit hook, task notification); a record marked `isMeta`, and the summary Claude Code writes
    when it compacts the conversation (`isCompactSummary`, after `/compact` or a full context), are no prompt. A slash
    command the user typed is a prompt `/name args` (`commandOf:`), and its turn is marked a command
    (`GtLAgentTurn>>#isCommand`). A command Claude Code runs itself, without the model (`/model`, `/cost`), then writes
    its output (`local-command-stdout`, `local-command-stderr`): that command's turn is no turn
    (`GtLAgentActivity>>#noteLocalCommand`), and such an output after a prompt removes nothing.
  - `GtLAgentActivity` collects the turns, the title, tokens per model of the main conversation (the sub-agents' are
    counted apart, with a total with sub-agents), context size and agent colour; its prompts, tools and sub-agents are
    derived from the turns, and its messages are the prompts plus the agent's texts.
  - Sub-agents' tokens are counted as Claude Code reports them. Claude Code writes the main conversation's requests
    into the main transcript and each sub-agent's requests into the sub-agent's own file
    (`<id>/subagents/agent-<agentId>.jsonl`, workflows in `workflows/<run>/`); its status line's context and its
    prompt-cache line are the main conversation's only, and its session totals (the cost and usage by model of
    `/usage`) add every sub-agent's requests. For each sub-agent call it reports tool uses, tokens and duration (the
    Agent result's `totalToolUseCount`, `totalTokens` and `totalDurationMs`; for a call run in the background, the
    task notification's `<usage>`); those tokens are the sub-agent's final context (input, output and cache of its
    last request), not what it used. So:
    - the activity's tokens, context and the Output tokens card are the main conversation's own requests, each once;
      the side chains of older transcripts, where a sub-agent's records are inline, are the sub-agent's;
    - each sub-agent call shows Claude Code's line, `3 tool uses · 4.3k tokens · 2.5 s` (`GtLSubagentUsage`, in a
      turn's Tool calls view and the call's Sub-agent usage view), and its tokens are never added up;
    - the activity's Tokens with sub-agents view gives the session totals as Claude Code counts them
      (`GtLTranscript>>#tokensByModelWithSubagents`: the main requests, the inline side chains and every sub-agent
      file's own requests, nested and workflow ones too), read from the files when the view is shown, never on a
      monitor tick. Claude Code deletes sub-agent files after its cleanup period (30 days by default), so the view
      says how many calls are not counted because their file is gone (`subagentCallsWithoutSidecar`).
  - A sub-agent's content is on the Agent or Task call that started it, a workflow's agents' on its Workflow call
    (`GtLAgentToolCall>>#startsSubagents`, `#subagentEntries`, its Sub-agent view): the entries of its own files, or of
    its inline side chain in an older transcript, each shown as a plain view of a conversation shows it
    (`GtLSessionEntries>>#isConversationEntry:`), read when asked
    through gt4llm's stored session of the transcript (`GtLTranscript>>#storedSession`, made from the file without
    reading a store and kept by the transcript). A call whose sub-agent file is gone has none.
  - Every branch of a Claude Code transcript is read and shown; a rewind or a retried answer leaves its earlier branch
    in the file. The activity's Turns view marks what is not on the latest branch, the one Claude Code resumes
    (`GtLAgentActivity>>#latestBranchTextOf:`: a whole turn whose prompt a rewind left, or the texts and tool calls a
    retry left). The builder keeps the record (no content) each turn, text and tool call came from, and where the last
    record it applied starts; the transcript asks the layer (`GtLClaudeCodeBranches>>#isRecordOnLatestBranch:`) over
    its file read to its end, up to that record, so a last line without its newline, which the monitor has not read
    yet, marks nothing. It is found when the view is shown, outside the transcript's lock, once after each change of
    the file or the activity (`GtLTranscript>>#objectsOffTheLatestBranch`). Parallel tool calls are no branch.
  - `GtLAgentTurn`, `GtLAgentToolCall` and `GtLAgentAnswer` are the chat. A turn's Texts view
    (`GtLAgentTurn>>#gtAnswerFor:`) shows the agent's texts as Markdown, styled by `GtLAnswerStyler` (`styledTexts`).
  - `GtLAgentConversation>>#lastAnswer` is the text of the last ended turn; the answer the latest run's event reported
    (the Stop hook's, an ACP turn end) comes first when it is newer (`GtLAgentRun>>#answersAfter:`). A turn has an
    answer only once the agent ended it (`GtLAgentConversation>>#hasEnded:`, `#endReasonOf:`), so the last answer may
    belong to an earlier prompt when the agent stopped or was interrupted in a later turn. The Last answer view, the
    card, the Chat, `nowText` and the workbench tools' `lastAnswer` all read it (`GtLWorkSession>>#lastAnswer`).
  - `/clear` and `/resume` in Claude Code: `SessionEnd` with reason `clear` or `resume` ends the conversation the user
    leaves, not the run (`#conversationEnded`), and the `SessionStart` that follows with another session id makes a new
    conversation with its own transcript in the same run (`GtLWorkSessionAgent>>#captureStartOf:from:in:`,
    `GtLAgentRun>>#continuationAfter:`). The Chat shows it, the old one stays listed, and Continue resumes the current
    one. Going back to an earlier conversation (`/resume`) continues that one (`GtLAgentRun>>#goesOnAfter:`); it never
    makes a second conversation with the same id, and there the agent waits for your prompt
    (`GtLAgentRun>>#waitsForAPromptAfterStart`). The conversations stay in the order they first started; the current
    one is the one the agent last started in (`GtLWorkSessionAgent>>#currentConversation`), from the runs: a run
    records when it went on in a conversation after the agent was in another (`wentOnAt`,
    `GtLAgentRun>>#latestStartTime`), so a writer that read the work session before the agent went back cannot change
    which one is current. Writing a descriptor matches conversations by id first, then by a shared run.
  - `GtLContextUsage` is exact through ACP and estimated (≈) for Terminal; a context in use that rounds to 0 % reads
    "<1%", or "≈<1%" for an estimate.
  - `GtLWorkSessionTimeline` is the timeline.
- `GtLImageToolCall` links a transcript tool call to the tool message the image's MCP server kept, by tool use id (else
  name, arguments, time). It does this through `GtLExecutedToolCalls` in the image and opens the remote object.
- **Properties.** `GtLAcpSessionProperties` holds the live options, changed in the running session and kept for the
  next run (`GtLWorkSession>>#changeAgentSettings:`). `GtLNextRunProperties` (Terminal) holds the settings of the next
  run. Both are `GtLAgentSessionProperties` and ask the agent's settings object for their rows: Claude's model,
  effort, mode and language; Codex's model, reasoning effort and mode (through ACP), or approvals and sandbox
  (Terminal).

**Resume and continue.** These are DEC-22 and DEC-23.
- Within a work session: Continue the conversation, or Continue from Stopped, which starts the image first.
  `GtLResumeCommand` is "resume in a terminal" as an object: Run does it the workbench's way, and Copy gives the line.
- From the agent's own store, in a new work session:
  - `GtLAgentConversationStore` (abstract) lists the conversations a store keeps, the latest first, each saying whether
    its recorded folder exists. The latest first is the order of gt4llm's session stores
    (`GtLSessionStore>>#sessions`): the update time descending, then the id. The list is read in the
    background and refreshed after Create, after Delete and when its Spotter opens. Its `<gtSearch>` methods (DEC-49)
    find a conversation by title, id or recorded folder; a pasted id that the store has is offered too
    (`gtSearchByPastedIdFor:`), and the read problems are listed. For scripts,
    `conversationsOfDeletedFoldersOnly:matching:` narrows the list to the conversations whose folder is gone. The
    workbench keeps one per store.
  - `GtLClaudeFolderConversations` reads one Claude folder, the one the request runs with, and names it as the
    request does (`folderText`, `searchCaption`): as `~/…` against the agent's HOME, a relative folder as typed
    (`setFolderText:`). The workbench keeps one per folder text and HOME; `GtLCodexHomeConversations` the top-level
    sessions of a Codex
    home (gt4llm's `GtLCodexSessionStore`; a title is the name `session_index.jsonl` gives, else the first line of
    the first prompt, found within the rollout's first 1 MB; a pasted id by its rollout's name, with
    its title and update time from the index, through `storedSessionWithId:ifAbsent:`).
  - The request's `continueConversation:` takes a `GtLConversationToContinue` (`GtLClaudeConversationToContinue`,
    `GtLCodexConversationToContinue`); `continueConversationWithId:` takes its id. A conversation that a work session
    of the workbench has is continued there; one whose owner's run is alive is refused with the reason
    (`GtLConversationToContinue>>#problemsFor:`), since the agents refuse to resume a conversation another process
    holds.
  - Claude Code: at Create, `agent.importConversation` (`GtLImportConversationAction`) copies the latest transcript and
    its sidecar folder into the new agent folder's project before any process starts
    (`GtLClaudeCodeAgentKind>>#importConversation:into:`). Through ACP the other copies are renamed
    `<id>.superseded-<time>.jsonl`, unless `keepsOriginalTranscript`. Nothing is deleted.
  - Codex (DEC-55): nothing is copied (`GtLCodexAgentKind>>#importConversation:into:` records the rollout in place);
    the first run resumes the conversation by id in the new folder, `codex resume <id> -C <new folder>`, and Codex
    appends to the same rollout in the Codex home.
  - The conversation keeps its `origin`.

### 4.9 The agent folder, its writers and ownership records

- **`GtLAgentFolder`** (agent-image package) is the agent's working directory with its manifest `.gtl-workbench.json`.
  The manifest records:
  - the configuration owner;
  - whether the workbench created and trusted the folder;
  - what each writer owns, as a `GtLAgentFolderRecord`.

  Every write starts from the manifests on disk. A manifest that changed on disk since it was read is never saved over.
- **Structured files are written key by key** (DEC-21; Claude Code's JSON files):
  - `GtLClaudeFolderSettings`, `GtLClaudeSettingsFile` and `GtLClaudeSettingsEntry` handle `.claude/settings.json`,
    `.claude/settings.local.json` and `.mcp.json`.
  - `GtLClaudeSettingsListEntry` owns list elements one by one (`permissions.allow`, `hooks.<event>`).
  - A key the folder sets itself is kept. A key the user changed or removed stays so.
  - A required key the folder sets otherwise is a conflict the request refuses.
  - Whole files are recorded with their digest. A file the user edited is never overwritten.
- **Configuration parts** (`GtLAgentConfigurationPart`) are what a profile puts into the agent folder. Each asks the
  agent kind where it writes (`GtLAgentConfigurationPart>>#kindWritingInto:`; a kind that reads nothing there gets
  nothing, and the part's `notesFor:` says so, as a note, not a problem). Parts are written instructions first
  (`GtLAgentConfigurationPart class>>#inWritingOrder:`):
  - `GtLInstructionsPart`: the kind's instructions file (`CLAUDE.md`, `AGENTS.md`), from a Lepiter page
    (`GtLInstructionsPage`) with its `[[links]]`;
  - `GtLSkillsPart`, `GtLSubAgentsPart`, `GtLRulesPart` (subclasses of `GtLCopiedFilesPart`): explicit paths only,
    nothing from `~/.claude` unless named. Claude: `.claude/skills`, `.claude/agents`, `.claude/rules`. Codex: skills
    in `.agents/skills`, rules as sections of `AGENTS.md` (`# Rules`, `## <file>`), no sub-agents (DEC-52);
  - `GtLSettingsPart`: keys of a Claude settings file; for Codex a note (`settingsFilesFolder` is nil);
  - `GtLLepiterSkillPart` (type `lepiterSkill`, DEC-48): a Lepiter page as a skill,
    `<skills folder>/<name>/SKILL.md` with the frontmatter (`name`, `description`) and the page's text, and each page it
    links to as a file next to it. `resolvedIn:` reads the pages; the record keeps the resolved text, so an agent
    image writes it from `session.json`. The name defaults to the title in the Agent Skills form (lowercase letters,
    digits, single hyphens, at most 64); a bad name or a description over 1,024 characters is a problem. A missing
    page writes nothing and is a note. The files are owned: Refresh writes the page's new text into a file the user
    did not change and keeps one the user edited. Its SKILL.md view shows the file.
- **Rendered by the workbench image, written by the agent image** (DEC-69):
  - At every start (a Create's start included, so Create renders once) and at Refresh configuration, the step "Render
    the agent configuration" (`GtLRenderAgentConfigurationAction`, `agent.renderConfiguration`; its check is done while
    `agent-configuration.json` holds what it would write, so the step is skipped then; the check renders in memory and
    writes nothing, and the render it made is the one the step writes, kept on that step run
    (`GtLOperationStep>>#checkMemo`), never in the plan's action, so a start renders once and a Check now made
    meanwhile changes nothing) reads the instructions
    and skill pages again and renders the agent configuration (`GtLAgentConfigurationRenderer`): the agent kind's
    contributions (hooks, the setup's keys, the parts) and, for the folder delivery only, the agent image's MCP server
    with `{name}` and `{url}` where the agent image puts them. It writes `agent-configuration.json` in the
    session folder (`GtLRenderedAgentConfiguration`, a record format of version 1, the contract part
    `agentConfigurationRead`), whole and atomically, unless its digest is unchanged. The file holds `${NAME}`
    references only, never a secret.
  - Every spec with an agent has one `GtLWriteAgentConfigurationAction` with the built-in `GtLWorkbenchConfigurationWriter`
    (type `workbench`), after the steps that start the MCP services and before a client's writers. At every start the
    agent image writes the agent folder from the rendered file, with the agent-image packages alone, and fills the
    placeholders with the ports it bound. Create writes none of the configuration: it prepares the folder and its
    manifest.
  - A failed write does not stop the image (the step is not fatal); while the status says so, it is a work-session
    problem, "Agent configuration: <message>", and a launch says the agent starts without it. A Refresh configuration
    that writes the folder marks the step done again, which ends the problem. With the folder's `.mcp.json`, a folder
    that lacks the image's MCP server once the step is done is that problem too. The record `renderedBy` holds the
    code version only: the workbench image's own code has no digest.
- **Image writers.**
  - `GtLImageAgentConfigurationWriter` answers contributions as data, given a `GtLAgentConfigurationContext`. The
    contributions are `GtLAgentFileContribution`, `GtLClaudeSettingsEntry` and `GtLClaudeSettingsListEntry`.
  - `GtLRenderedFolderConfigurationWriter` lets a writer render a whole folder into a scratch folder and turns it into
    contributions.
  - `GtLAgentConfigurationPlan` decides each row (`GtLAgentConfigurationRow`: write, unchanged, share, keep, replace,
    remove) with the writer's own `GtLImageAgentFolderRecord` in `.gtl-image-configuration.json`. Identical entries of
    two records are co-owned.
  - With the built-in writer, a failure shows in the status and is a work-session problem. With a client writer it is
    fatal.
  - Duplicate writer types are refused.
- **Refresh configuration** (`GtLRefreshConfigurationPlanner`):
  - a running image: render again, then a dry run in the agent image (`GtLStartupRun>>rewriteAgentConfigurationDryRun:`,
    a step of its own, `agent.rewriteConfiguration` with its parameter `dryRun`, so a preview when the plan runs, never while it is made), then the agent image writes; keys and
    list elements the user removed are written again unless the folder sets them, and a file the user edited is kept;
  - an image that is not running (Stopped, Image down, Startup failed): render only, so a render failure shows now;
    nothing is written in the agent folder, and the next start writes the file;
  - an image that does not answer: refused.
- **Trust.** `GtLClaudeTrustFile` edits only `projects[<folder>].hasTrustDialogAccepted` in the `.claude.json` of the run's Claude folder
  when it is not Claude's default (`CLAUDE_CONFIG_DIR` set), else in `<agent home>/.claude.json`
  (`GtLClaudeSetup>>trustFileIn:home:`).
  Other keys and their order are kept. It writes atomically and retries when Claude rewrote the file meanwhile.
- **The Codex agent folder** (DEC-52):
  - `AGENTS.md`: the instructions, then the rules as sections; skills in `.agents/skills/<name>/SKILL.md`.
  - `.codex/config.toml` (`GtLCodexAgentKind class>>#projectConfigurationFile`) is launch-owned: written whole before
    each Terminal launch (`GtLCodexAgentKind>>#prepareAgentFolderFor:in:`, `GtLTomlWriter`), with one
    `[mcp_servers.<name>]` table per server of the run (`url`, `http_headers`, `env_http_headers` for HTTP;
    `command`, `args`, `env_vars` for stdio; secrets by name only), `default_tools_approval_mode = "approve"` on each
    when the run acts without asking (DEC-54), `model_reasoning_effort` and `web_search = "live"`. A file the user
    edited is kept, and the launch step says so. Refresh configuration leaves it to the next launch: it is no
    contribution of the rendered configuration.
  - `.codex/hooks.json` (`hooksFile`) only when the work session's Codex settings chose the hooks (section 4.10 *Hooks
    and the registry*). An owned hooks file no longer chosen is removed at Refresh.
  - Codex reads `.codex/` only in a folder its home trusts, and only a Terminal launch trusts it, so through ACP no
    `.codex` file is written (`GtLCodexAgentKind>>#writesProjectFilesFor:`, `GtLAgentLaunchMode>>#trustsTheAgentFolder`);
    Refresh after a change of the run mode writes or removes them.
  - **Trust.** `GtLCodexTrustFile` appends `[projects."<folder>"]` with `trust_level = "trusted"` to the Codex home's
    `config.toml` when the file has no table of that folder, and the manifest records the exact text (key
    `codexTrust`). Untrusting removes that text only if it is still there as appended; every other byte stays. A
    table the user had is never touched; one that does not say `trusted` is kept, and the step says Codex ignores the
    folder (`trustLevelFor:`, `isTrusted:`).

### 4.10 Hooks and the registry

- Claude Code's required hooks go into the agent folder's Claude settings as list elements
  (`GtLClaudeCodeAgentKind>>#hookEntriesForRegistry:shell:`). Each hook command
  (the host's `GtLShellDialect`, so each system renders its own) writes the hook's input into `registry/` as `<launchId>.<event>.<epoch>-<pid>.json`, atomically
  with `cat` and `mv` (DEC-06). A registry path given in the command is quoted for the shell, whatever characters it
  holds.
- The monitor consumes the records. A record of a busy work session waits for the next tick.
  `GtLClaudeCodeAgentKind>>eventKindOfHookNamed:data:` maps them to `GtLAgentEvent` kinds:

  | Hook | Event |
  |---|---|
  | `SessionStart` | `#started` |
  | `UserPromptSubmit` | `#prompted` |
  | `Stop` | `#turnEnded` |
  | `Notification` | `#needsPermission` (permission prompt), else `#turnEnded` |
  | `SessionEnd` | `#conversationEnded` for the reasons `clear` and `resume` (the run goes on in the next conversation), else `#ended` |

- The latest event persists with its run.
- Records of one second are ordered Stop before UserPromptSubmit, then the life cycle
  (`GtLAgentKind>>#sameSecondRecordOrder`); the monitor moves a same-second turn end after its prompt when the
  transcript's turn of the latest prompt ends with that answer. Hook records are a lenient format of the image contract.
- **Codex hooks** (DEC-53) use the same protocol, with stdin JSON (`session_id`, `transcript_path`, `cwd`), and only
  when chosen. `GtLCodexAgentKind>>#eventKindOfHookNamed:data:`:

  | Hook | Event |
  |---|---|
  | `SessionStart` | `#started` (and the conversation's id and rollout) |
  | `UserPromptSubmit` | `#prompted` |
  | `PermissionRequest` | `#needsPermission` |
  | `Stop` | `#turnEnded` |
  | `SessionEnd` | `#ended` |

  - The workbench writes `.codex/hooks.json` only when the work session's `GtLCodexSettings>>#writesHooks` is true.
    The work session records it when it is created, from the workbench settings of that moment
    (`GtLWorkSessionRequest>>#spec` → `GtLAgentKind>>#recordWorkbenchSettingsIn:` → `GtLCodexSettings>>#completeHooksIn:`;
    the request and the form's draft keep nil): `codexWritesHooks` (off) or `codexBypassesHookTrust` (off, implies the
    hooks and adds `--dangerously-bypass-hook-trust`). It is recorded because the agent image also writes the agent
    folder and has no workbench settings.
  - The hook command is the same text in every folder (`GtLPosixShell>>#registryHookCommandFromEnvironmentFor:`): it
    reads the registry from `GTL_WORKBENCH_REGISTRY` (`GtLShellDialect class>>#registryVariableName`), which the
    launch sets (`GtLCodexAgentKind>>#launchVariablesIn:`), and the launch id from `GTL_WORKBENCH_LAUNCH_ID`; without
    the variable it does nothing. So a user who reviews the hooks once in `/hooks` reviews them for every folder.
  - Without hooks, no Codex record reaches the registry: the id and the state come from the rollout (section 4.8
    *Agents*).

### 4.11 The monitor

`GtLWorkSession>>#isBusy` reads the runner's holder of the work session's target, or the target's `runningElsewhere`
(an operation read back from another workbench image that still runs there, or may): the monitor, the catalogue and
the gates read it without the runner's lock, so an action is not offered and then refused; the status says "runs in
another workbench image". While such an operation holds a row, each probe reads its journal again, so the row is busy
no longer than the operation runs there; the catalogue applies the other image's `session.json` to the row meanwhile.

`GtLWorkbenchMonitor` is the only background worker of a workbench and the only one that probes. Its work:
- It probes each work session in its own protected process at `backgroundPriority`: ports, status files, identities,
  channels, pulse, crash reports. A probe that outlives `probeTimeout` is stopped. A row whose Create has not written
  its `session.json` yet is not probed (`GtLWorkbenchMonitor>>#probedWorkSessions`, `GtLWorkSession>>#isBeingCreated`):
  its first probe would change every fact of its target while the Create is admitted, and refuse the Create as stale.
  A row whose `session.json` went away from outside is probed, so the crash of its image is seen.
- It probes the ports of all ranges, which validation reads instead of probing itself.
- It renews the lease, and notes the lease fact first in each cycle (`GtLWorkbench>>#noteLease`): only the lease
  holder runs operations, another holder noted stops this image's operations at once without undo, and a holder
  change makes every target read its journals again.
- After an operation ends, its target's end hook waits for the next probe before the `whenEnded:` blocks are told,
  for at most `endHookTimeout`; then they are told all the same and the operation notes that its status may be stale.
- An image process gone while no operation ran is a crash (`GtLImageCrash`), journaled as a `crash` line; when the
  work session's last operation was interrupted, its reason names that operation instead of saying that no
  operation stopped it. A repair that stopped the image an interrupted operation owned (the Undo of a Create cut
  while its image started) is such an operation: once it ended, the image process it stopped is forgotten, so its
  end is no crash (`GtLWorkSessionTarget>>#stoppedTheImage:`). An image that ended on its own while another repair
  ran (an Accept as is) is a crash.
- It consumes hook records.
- It captures the conversation id of a Codex run that has no hook record, from its rollout (section 4.8 *Agents*).
- It reads transcripts in bounded chunks per tick (`transcriptChunksPerTick`), through gt4llm's entry reader, each chunk
  decoded outside the transcript's lock and applied under it (`GtLTranscript>>#readWith:maxChunks:`).
- It ends runs whose agent process is gone without a `SessionEnd`.
- It measures resources (`GtLWorkSessionResources`) into `measurements/`.
- It sweeps the trash.
- It re-reserves the ports of live images after a workbench image restart.
- Each probe cycle applies the setting `writesBeaconLogs` to the workbench's Beacon log and emits a monitor-cycle signal
  (`GtLWorkbenchMonitor>>#signalCycleWriting:`, section 6 *Extension points*).

A workbench image that does not hold the lease runs its monitor but writes nothing: no hook records consumed, no ids
captured, no measurements, no sweep. A hook record is applied and persisted, then deleted; a record of a launch no
work session knows is kept for an hour (its session may not be scanned yet), then deleted. The monitor announces a
change after the record is applied, persisted and deleted (`GtLWorkbenchMonitor>>#announce:of:`); a failing subscriber
is noted as a monitor error. It announces every change of its own that way: the records it applied, a conversation id
it captured (`GtLWorkSession>>#captureIdentity`) and a same-second turn end it moved after its prompt
(`GtLWorkSession>>#moveSameSecondTurnEndAfterItsPrompt`); those methods only answer whether they changed something. An
element opened before a code load that is still subscribed with the selector the elements no longer use
(`TGtLUpdatesOnAnnouncements>>#onWorkSessionChanged:`) stops following the workbench and its work sessions at its next
announcement, whatever was announced; one made before a load that added slots to it gets its lock at its first update.
Through ACP, the agent image's driver reports `completedPrompts` and `stopReason` in
`stateOf:`; the monitor records `#turnEnded` ("the ACP session ended its turn (<reason>)") when the count grows, for every
stop reason except `cancelled`, which marks the transcript's turn of the latest prompt interrupted. After a restart
the workbench image has seen no count yet (`GtLWorkbenchMonitor>>#isTurnEndIn:of:in:`): at its first probe, a session that does
not prompt and has ended prompts ends the turn of a run that has not ended one since it was asked; a session that
prompts then is counted from the next probe. A run that ended drops its count. Resources are measured
every 12 monitor periods.

Views, gates and workbench tools read only what it cached. It announces per work session, only when something changed
(`GtLWorkSessionChanged`).

### 4.12 Ports

These are DEC-15 and DEC-16.
- There are three ranges, one per service kind (`GtLWorkbenchSettings>>portRangesByKind`): MCP 8300–8349, control
  9300–9349, other 9400–9449.
- Every server the workbench starts listens on 127.0.0.1 only: the agent image's MCP server and the work session's
  (`GtLGuardedHttpServer class>>#onPort:`, which first checks that no process holds the port on any address) and the
  workbench tools service (`GtLWorkbenchToolsService>>#setWorkbench:`). The PharoLink server of the control channel
  is a `GtLLoopbackPharoLinkServer`, which binds 127.0.0.1 (`GtLAgentImageEnvironment>>#startPharoLinkOn:for:`), and
  the control channel connects to 127.0.0.1 (`GtLPharoLinkControlChannel>>#open`,
  `GtLAgentImagePackageExamples>>#controlServerListensOnTheLoopbackInterfaceOnly`). The URLs the workbench writes for
  its agents (the run's MCP file, `.mcp.json`, `.codex/config.toml`) and the port probe name 127.0.0.1 too, never
  localhost, which a client may resolve to ::1 first (`GtLHost class>>#loopbackUrlOfPort:`).
- An MCP range of one port that is the workbench tools' port is refused ("… leaves no port for the work sessions: its
  only port is the workbench tools' port; give the range two ports at least, or set the workbench tools' port outside
  it", `GtLMcpPortRangeSetting`), and a Start that finds no free MCP port says so ("no free mcp port in 8632-8632: its
  only port is the workbench tools' port; widen the range in Settings to two ports at least").
- `GtLPortAllocator` is the only source of ports. Choosing and reserving is one step under its mutex. A new port skips:
  - every claimed port (`GtLPortClaim`): reserved for a start, bound by a live image, or recorded by any work session,
    stopped and read-only ones included;
  - the workbench tools' port.
- At Start a session keeps its recorded ports, unless another live session reserved one or a process holds it. A typed
  port stays where it was typed. Delete frees the ports.
- `GtLPortPlan` (in `session.json`) gives the image its fallback ports.
- Reallocate ports fixes a Conflict.
- `GtLPortProbe` (the host's `ports`) checks that a port listens and that MCP answers JSON-RPC. How ports are probed
  on Windows is open (P2 in section 4.16).
- The Ports view shows the claims, and shows a port two sessions claim as shared.

### 4.13 Files and formats

**Session folder** `sessions/<folder>/`:

| File | Written by | Format kind |
|---|---|---|
| `session.json` | workbench image | durable |
| `startup.st` | workbench image | — |
| `agent-configuration.json` | workbench image (rendered at every start and at Refresh configuration) | record (`GtLRenderedAgentConfiguration`, `formatVersion` 1; the contract part `agentConfigurationRead`) |
| `startup-status.json` | image | lenient (`protocolVersion`) |
| `pulse.json`, `interrupt-report.json` | image (watchdog) | no declared format |
| `journal.jsonl`, `journal.1.jsonl` (a rotation's `journal.rotating.jsonl`, `journal.1.jsonl.new` and its lock `journal.rotation.lock`) | workbench image (lease holder) | line records (`GtLJournal class>>#lineFormat`) |
| `logs/startup.log`, `logs/image.log` | image, VM | text |
| `logs/startup.jsonl` | image (the startup's status writer) | one JSON object per line for each startup step that ended: `vmSession`, `step` (its label), `state` and `message` (its row), `startedAt`, `endedAt` and `entries` (its record); no format version, a trace for people and tools, not read back |
| `logs/agent-image-journal.jsonl` | agent image (its startup operations and single steps) | line records (`GtLJournal class>>#lineFormat`) |
| `logs/beacon-agent-<VM session>.jsonl` (the agent image's own Beacon file, when it has Beacon) | agent image | Beacon JSON lines, read leniently (`GtLBeaconLogReader`); kept under the root's `logs/sessions/<name>/` when the work session is deleted |
| `mcp-<launchId>.json` (Claude's MCP configuration), `acp-<launchId>.json` (the ACP request) | workbench image | — , record |
| `launch-<launchId>.sh` (the wrapper), `prompt-<launchId>.md`, `run-<launchId>.pid` | workbench image (Terminal launch) | — |
| `changes/carried-<operation id>.ombu`, `changes/unsaved-<n>.ombu`, `changes/sent.json` | workbench image | Epicea / durable |
| `changes/reports/<vm>/<name>.report.json`, `changes/baselines/<vm>.json` | image | record |
| `image/` | image source | the GT installation (`workbench.lock` inside, owned by the workbench image) |

**Agent folder:** for Claude Code `CLAUDE.md`, `.claude/settings.json`, `.claude/settings.local.json`, `.mcp.json`,
`.claude/skills|agents|rules/`; for Codex `AGENTS.md`, `.agents/skills/`, `.codex/config.toml` and, when chosen,
`.codex/hooks.json` (TOML and JSON written whole, owned with their digest); for both `.gtl-workbench.json` (durable,
the workbench image's manifest) and `.gtl-image-configuration.json` (durable, the agent image's record of what it
wrote). The agent image writes the agent configuration; the workbench image writes there only the manifest, the trust
and what a launch writes (section 4.9).

**Outside the root:** the trust entry in the `.claude.json` of the run's Claude folder, else `<agent home>/.claude.json` (Claude Code) or the appended
`[projects."<folder>"]` table in `$CODEX_HOME/config.toml` (Codex). Codex's rollouts stay in its Codex home.

**What the Codex support, the setup types and the Claude folder added to the formats** (all additive, but for the names of the offered setup types, which raised `settings.json` to format 3):
- `settings.json`: `writesBeaconLogs` (a boolean, absent reads on), `claudeSignInTypes`, `codexSignInTypes` (lists of type names), `codexWritesHooks`,
  `codexBypassesHookTrust`, `claudeFolder` (a path: absolute, or `~/…` in the agent home; a relative value read from
  the file takes the default, with the reason in the Settings view). A root without them reads the defaults: Bedrock is not offered and
  Claude Code runs on Claude's default folder (DEC-51, DEC-57). `claudeSignInTypes` and `codexSignInTypes` keep the
  form choice names (`none`, `bedrock`; `plain`, `codexHome`), and a repeated name counts once. A name the workbench
  does not know (from a newer one) is kept and ignored.
- `settings.json` format 3: the migration step from format 2 renames the offered setup types to their form choice:
  `agentFolder` and `plain` of `claudeSignInTypes` become `none`, `agentFolder` of `codexSignInTypes` becomes
  `codexHome`, each type once (`GtLWorkbenchSettings class>>#jsonFormat`,
  `GtLWorkbenchJsonFormatExamples>>#settingsOfFormatTwoNameTheOfferedSetupTypesByTheirChoice`).
- `session.json`, Claude: the setup records of types `agentFolder` (None) and `bedrock` keep their type and shape; a
  record of another type, such as `plain`, is unresolved (section 4.8 *Agents*). Class names are not persisted.
- `session.json`: the agent kind's type `codex` (role `agentKind`); its `settings` (role `codexSettings`: `model`,
  `reasoningEffort`, `approvalPolicy`, `sandbox`, `webSearch`, and `writesHooks`, `bypassesHookTrust` once a request
  recorded them) and `setup` (role `codexSetup`: types `plain` and `codexHome`, with `codexHome`).
  A Claude kind of a built-in profile's template has no `setup` key; request specs and work sessions always have one.
- The run record of a conversation (`GtLAgentRun`) keeps its key `claudeSettings` for the settings of every agent,
  Codex's too: renaming it needs a format step (section 9 *Open points and known limits*).
- `acp-<launchId>.json`: the key `client` (the ACP client class); a request without it starts Claude Code
  (`GtLAcpSessionDriver class>>#defaultClientClassName`).
- `.gtl-workbench.json`: the manifest key `codexTrust` (the appended trust text).

**Formats** (DEC-12, DEC-13).
- Every versioned JSON file declares a `GtLFileFormat` on its class with `<gtLJsonFormat: #durable|#record|#lenient>`
  (`GtLFileFormat class>>declaredFormats`, the Formats view).
- **Durable** files are read and written through `GtLJsonFile`:
  - migration steps (`GtLFormatMigration`, `GtLBlockFormatMigration`) bring older dictionaries to the current shape;
  - the model reads the current format only;
  - unknown keys are kept at every level (`GtLPersistedKeys`, `TGtLKeepsUnknownKeys`);
  - before the first write of an older file, one copy goes into `backups/format-migration-<stamp>/`;
  - a newer file is read-only unless it declares `compatibleFormat`.
- **Lenient** files are read leniently, and a newer one is a problem only.
- Records carry `typeVersion`.
- **Every format is version 1, except `session.json`, which is version 2, and `settings.json`, which is version 3**
  (the format reset of DEC-13, the rename of DEC-74, then the names of the offered setup types of DEC-79;
  `GtLFileFormat class>>declaredFormats` lists them). The mechanism stays.
- Durable files: `session.json`, `settings.json`, `categories.json`, the trash marker, `sent.json`,
  `.gtl-workbench.json`, `.gtl-image-configuration.json`.
- Record and lenient files: `startup-status.json`, `agent-configuration.json`, baselines, apply reports, `agent-<port>.json`, hook records,
  `acp-<launchId>.json` (the ACP request; the driver refuses a newer one, `GtLAcpSessionDriver class>>requestFormat`),
  and each line of a journal (`GtLJournal class>>#lineFormat`, a record).
- **A journal line** is one JSON object with sorted keys: `operation` (its id, null for a line of no operation),
  `seq`, `event`, `time`, `step` (a plan step's index or null) and `data`, the same six for every line. A line has a
  top-level `version` only above version 1 of `GtLJournal class>>#lineFormat`; a reader leaves out a line of a newer
  version, or of a version that is not an integer, as a problem. An operation's events are `started` (its plan with every step, who asked, the image record
  with its role and VM session, the epoch; the workbench image's record has no pid or start time), `refused`,
  `stepChecked`, `compensationRecorded`, `stepStarted`, `stepEnded` (the message, the step's trace and its last
  progress, as text), `committed`, `cancelRequested`, `compensationStarted`, `compensated` and `ended` (state, reason,
  epoch). No separate progress line is written: a reader still accepts a `progress` event. A known limit: a step read
  back shows no progress text, though its `stepEnded` line keeps the last progress as text. When the target is known by
  another id than the plan's, the first `stepEnded` after that and the `ended` line also carry `targetId`. The lines
  of no operation are `leaseTaken` (holder and VM session, and the previous holder and its VM session, null unless a
  stale lease was taken over)
  and `epochsCarried` (the head of every new generation: each target's highest epoch, at the time of the last line the
  rotation set aside), read by every journal, and a work session's `observation`, `baseline`, `crash` and
  `quitByItself`. A torn line, a line that is no JSON object, one whose values have another type, one of an unknown
  event or of a newer format is a problem of the reading, and the lines after it are kept.
- `GtLAtomicFile` writes with a temporary name and rename(2), both paths encoded as the system's (a folder whose name
  is not ASCII); a rename the system refuses removes the temporary file, keeps the target and signals
  (`DiskStore>>#gtlReplace:with:`), and a write cut before its rename (a terminate, an error while it writes) deletes its
  temporary file (`GtLAtomicFile>>#deleteTemporary:`); the carried Epicea changes are replaced the same way (`GtLEpiceaChangesFile>>#write:`).
  `GtLOwnedLock` is created exclusively with link(2) and taken over by rename after a second read; its renewal
  answers false when it could not write (`GtLOwnedLock>>#renew:with:`); its owner releases it by a rename to a name of
  its own and a delete there, and a lock gone meanwhile counts as released (`GtLOwnedLock>>#deleteIf:`).

### 4.14 The session's own work

No code moves between images (DEC-62). Each agent image commits and pushes from its own repositories
(`GtLRepositoryWork` refuses to delete unpushed work), and the workbench keeps the image's own Epicea work in that image.
An earlier design that sent the workbench image's changes to agent images and gathered theirs back is archived outside this
repository.
- **Baselines.** At every start the image records the head of its Epicea store after the bootstrap and the replay as a
  `GtLEpiceaBaseline` (`changes/baselines/<vmSessionId>.json`): the session's own work of that VM session begins after
  it.
- **Own work.** `GtLWorkSessionEpiceaStores` reads it from the installation's `pharo-local/ombu-sessions` on disk, also
  when the image is stopped or crashed: per store, the code changes after its baseline, without the entries a replay
  logged. A store that begins at a baseline's head counts whole: Epicea begins a new store at the first change after a
  start, so the baseline of that start names the store before, and the work of the earlier start in it stays own work
  (`GtLWorkSessionEpiceaStores>>#baselineOf:startingAt:among:`).
- **Kept and carried.** Stop without saving, a Stop that cannot save and Kill keep the own work since the latest start
  (`GtLUnsavedWork`, `changes/unsaved-<n>.ombu`); Refresh image and Update image carry the own work since the first
  start into the new image (`GtLCarriedWork`, `changes/carried-<operation id>.ombu`), without the changes an earlier
  carried file holds. Each file is written with OmFileStore (`GtLEpiceaChangesFile`) and recorded in `changes/sent.json`
  (`GtLSentChanges`). The first one adds the replay step to the spec (`GtLWorkSession>>#ensureReplayAtStart:`); with
  Change agent image code, this is the only change of a spec after Create.
- **Replay.** `GtLApplySentChangesAction` applies each recorded file once and writes a `GtLChangesApplyReport`
  (`changes/reports/<vmSessionId>/<name>.report.json`); a change of a class the image lacks is skipped with its
  reason. `GtLHeldChanges` remembers what a saved image holds, so a start after a saved stop does not apply it again.
- **Delete.** The own work exists only in the image's stores: the Delete plan counts it as lost ("3 own Epicea changes
  (kept only in this image's Epicea stores)"), and the tools refuse such a plan.

### 4.15 Agent image code and the image contract

- **`GtLCodePolicy`** (DEC-28), the field Agent image code of the form, says how the workbench code reaches an agent image:

  | Code policy (type) | Label | What it does |
  |---|---|---|
  | `GtLWorkbenchImageCodePolicy` (`workbenchImage`) | Take the workbench image's code | The workbench image's packages at every start where the image's code digest differs, also over newer code. The default for a copy of this workbench image |
  | `GtLNewerCodePolicy` (`newer`) | Take it if newer | The default everywhere else. Loads only when the image's code version is older (or missing), or when it is the same version loaded from a workbench image with another digest. The image's own code is never replaced by the same or a lower version: no downgrade |
  | `GtLOwnCodePolicy` (`own`) | Keep its own code | The image keeps its own workbench code of code version 5 or above (`GtLOwnCodePolicy class>>#oldestOwnCodeVersion`). An image without workbench code, or with older code, is refused: code of version 4 writes its identity in local time, so its start would wait for a ready status that never names its process |

  - Under every choice the spec's client packages load where the image lacks them; gt4llm and the user's own code never
    move. Kept code is checked only by its code version, not for workbench packages.
  - A refusal has one text on both sides: `GtLCodePolicy>>#refusalTextSource` is plain code, like the load decision,
    from the image's `GtLStartupRun` class (or nil) to the text: "Keep its own code needs workbench code in the agent image, and it has none: choose …" or "Keep its own
    code needs code version 5 or above, and the agent image has code version 4: choose Take the workbench image's code or
    Take it if newer". The startup script fails with it, and the
    workbench image's validation (`problemsWith:`) and outcome say it, followed by how the workbench image knows, in parentheses. The
    Agent image code page and the form's caption start each outcome with what the choice does ("loads …", "keeps …",
    "replaces the image's newer code …, a downgrade", "refused: …").
  - Kept code is the same build's: every build between two releases says code version 5, so keeping its own code is
    supported only for an agent image whose code comes from the same build.

- **The load decision.** The one rule is `loadDecisionSourceWithDigest:`, plain code that answers `#load`, `#keep` or
  `#refuse`.
  - `startup.st` evaluates it in the agent image before any workbench code runs there.
  - The workbench image evaluates the same rule against a `GtLAgentImageCode` (`decisionFor:`), for the form (`outcomeFor:`)
    and for validation (`problemsWith:`).
  - Change agent image code (`GtLChangeCodePolicyPlanner`, `GtLCodePolicyPage`) changes it for a stopped session: the
    guard `session.checkCode`, then `session.changeCodePolicy` writes `session.json`; its undo writes the old policy
    back.
- **Code version.** `GtLStartupRun class>>codeVersion` is 5. It numbers the workbench code an image carries, counting
  what the workbench image relies on in the image: the `session.json` it reads (format 2, with the names of the agent
  image rename), the status and files it writes, the code the workbench image evaluates there. It is raised by one when
  that changes, not at every change of the code; the digest tells two loads of one version apart. Code from before code
  versions counts as 0. From version 4 on, the code of the agent-image packages (`Gt4Llm-Host`,
  `Gt4Llm-Operations` and `Gt4Llm-Workbench-AgentImage`) is the contract, and version 5 reads every process start time
  in UTC; below version 5 Keep its own code refuses the code and the other two choices load the workbench image's
  code. Version 4
  includes the startup as an operation, the agent configuration written from what the workbench image rendered, and
  the single-step selectors with a cause (`startAddedServiceNamed:causedBy:`,
  `rewriteAgentConfigurationDryRun:causedBy:`); the selectors without a cause stay, and the entry of `startup.st` stays
  `GtLStartupRun class>>#runFromDescriptorFile:heartbeatPeriod:`.
  - The Codex support kept version 3: the ACP request's new key `client` is additive, and the workbench image sends a request
    for another client than Claude Code's only to a driver that reads it (`GtLAcpLaunchMode>>#checkImageCanDriveAcpIn:`
    asks the image for `GtLAcpSessionDriver class>>#defaultClientClassName`). An image that keeps older workbench code
    runs Claude Code through ACP as before, and refuses Codex through ACP with the reason.
- **What the workbench image knows.** `GtLWorkbenchImageGtBase` is the workbench image's GT release and whether that GT ships the workbench.
  GT ships it when GT's own baselines load it: `BaselineOfGToolkit`, or a baseline it names in turn, names the
  workbench's baseline or one of its packages (`GtLWorkbenchImageGtBase class>>#gtShipsTheWorkbenchFrom:listing:`, over
  the names each loaded baseline's spec lists, `namesListedByBaselineOf:`; a baseline whose spec cannot be read is
  skipped, `namesListedBy:`). `BaselineOfGt4LlmWorkbench` loaded beside
  GT does not count; without `BaselineOfGToolkit` the answer is unknown (nil), and the workbench image then knows nothing of any
  release. A release that is not newer than a GT that does not ship it carries no workbench code. `firstReleaseWithWorkbench` decides the default
  agent image code for releases; the agent image writes the agent folder in every case (DEC-69).
- **Bootstrap export.** `GtLBootstrapExport` is the immutable Tonel export the image loads (`exports/<digest>/`).
  `GtLPackageExporter` keeps it in memory while the code is unchanged.

- **The texts say what the number is.** The form, the Agent image code page and the image code's views say "the workbench image's code at code version 5" and "workbench code at code version 4" (`GtLCodePolicy>>#workbenchImageCodeText`,
  `GtLAgentImageCode>>#description`). The Code view of an image's code and the tooltip of the form's "Agent image code"
  caption explain the number and say that the choice is about the workbench packages agent images run, not all the code
  of the workbench image (`GtLAgentImageCode class>>#codeVersionExplanation`). A click on a row of the Agent image code page opens the image's code.

- **`GtLImageContract`** names, with one `GtLImageContractPart` per part, the declared format of each file one side
  writes for the other, and the code version.
  - The status writes the contract.
  - Readers decide by the parts' formats: newer additive files are read when they declare `compatibleFormat`.
  - A part a newer workbench added is ignored (`unknownNamed:`).
  - Delete is refused for an incompatible newer image manifest.

### 4.16 The host

- **`GtLHost`** (`Gt4Llm-Host`) is the operating system as both images use it, one object per system (DEC-73):
  `GtLMacHost`, `GtLLinuxHost` (both under `GtLPosixHost`), `GtLWindowsHost` and `GtLUnknownHost` (both under
  `GtLUnbuiltHost`, which has no capabilities and the base services, which refuse). `GtLHost class>>#forOSPlatform:`
  picks the host of a system and never falls back to POSIX: a system it does not know gets `GtLUnknownHost`, with the
  system's name in its texts. `GtLHost class>>#named:architecture:` answers the host of a system by its name (`MacOS`,
  `Linux`, `Windows`) whatever the VM runs on, for fakes and examples. Both choose the host class closest to
  `GtLHost` (`hostClassAmong:such:ifNone:`), whatever the order of the classes: a client's subclass of a host is never
  detected, a client sets it (`current:`, the environment's `host:`). `Gt4Llm-Host` names no class of gt4llm or of
  the workbench; it is Pharo and `GtExternalProcessBuilder`.
- A host is made of services:
  - `processes` (`GtLProcessService`): the current process's id, identity (`ownIdentity`; the host's
    `currentProcessIdentity` is the same as a dictionary) and the expression a startup script evaluates for it
    (`currentProcessIdSource`); identities (`GtLProcessIdentity`: pid plus start time), trees, signals, short, long
    and detached runs; the executable of a process (`executablePathOf:`); the image processes of an installation; a
    command without some variables (`commandRemoving:from:`, `env -u` while gt4llm's ACP process only sets variables);
  - `files` (`GtLFileService`): real and native paths, checksums, free space, and the commands of unpack, clone, link,
    chmod and disk usage (`…CommandOf:`; the base class refuses each, `GtLPosixFiles` renders them);
  - `shell` (`GtLShellDialect`): quoting, the command line and the detached line of a `GtLCommand` (which renders
    through it), the variables prefix of an agent command (`envPrefixOf:removing:`), the wrapper, hook and login
    scripts;
  - `terminals`, `layout` (`GtLInstallationLayout`: the VM path, the release asset and installer names), `account`
    (home, user name, the private folder's name), `ports` (`GtLPortProbe`) and `agents` (`GtLAgentConventions`:
    Claude's trust key, Codex's trust key).
- Steps ask for intents, never for native commands, and every host renders an intent as its own command:

| | macOS | Linux |
|---|---|---|
| process identity | `ps -o lstart=` | `/proc/<pid>/stat`, field 22 |
| process arguments and tree | `ps` | `/proc/<pid>/cmdline` and `stat` |
| executable of a process | `ps -o comm=` | the `/proc/<pid>/exe` link |
| resident memory | `ps -o rss=` | `VmRSS` of `/proc/<pid>/status` |
| open files, working folder | `lsof` | `/proc/<pid>/fd`, `/proc/<pid>/cwd` |
| unpack a release zip | `ditto -x -k` | `bsdtar -xf`, else `unzip -q -o`, else an error that names both |
| copy an installation | `cp -c -R` (clones) | `cp --reflink=auto -R` |
| checksum | `shasum -a 256` | `sha256sum`; in the image when the tool is missing |
| VM | `GlamorousToolkit.app/Contents/MacOS/GlamorousToolkit-cli` | `bin/GlamorousToolkit-cli` |
| release asset | `GlamorousToolkit-MacOS-<arch>-<tag>.zip` | `GlamorousToolkit-Linux-<arch>-<tag>.zip` |
| installer | `gt-installer-<arch>-apple-darwin` | `gt-installer-<arch>-unknown-linux-gnu` |

- **Refusals, one rule** (`GtLHost>>#refusalFor:`, `refuseUnless:`): every intent needs a capability. A host without
  it answers "<intent label> is not built for <system name> yet: it needs <capability label>", for example "Starting
  an image is not built for Windows yet: it needs process identity, detaching and tree termination". macOS and
  Linux have every capability; Windows and an unknown system have none, and their services refuse with the intent
  of the effect asked (running a command, a link, free space, a shell), never with a POSIX command.

| Capability | Label | Intents |
|---|---|---|
| `imageProcesses` | process identity, detaching and tree termination | start, stop and kill an image; delete a work session; detached spawns; identities; tree termination |
| `atomicFiles` | replacing a file atomically | enabling the workbench; replacing a file |
| `releaseImages` | the release layout and the installer asset | the release layout (download of a GT release), local build |
| `copyWithLinks` | junctions or hard links | copying an installation with links; linking a file; refreshing an image |
| `terminalRunMode` | the terminal scripts and a terminal | Terminal launch |
| `acpAgents` | the adapter's `.cmd` shims and removing variables | ACP launch |
| `ports` | reliable port checks | port probes |
| `commands` | a shell and its commands | running a command; downloading a file; unpacking an archive; copying a folder tree; writing scripts and hook commands |

  The generic intents are `GtLHost class>>#genericIntents` (the download of a GT release among them: the release
  layout of `GtLInstallationLayout` refuses it), and the generic capabilities `#genericCapabilityLabels`; the
  workbench declares its own intents (enabling the workbench, the local build, the copy with links, Refresh image,
  Delete, the Terminal launch) in `GtLHost class>>#workbenchIntents` and the agent image the ACP launch in
  `#agentImageIntents`, each with the pragma `<gtlHostIntents>` that `GtLHost class>>#intents` collects; their own
  capabilities (`terminalRunMode`, `acpAgents`) come the same way, with the pragma `<gtlHostCapabilities>`
  (`#workbenchCapabilityLabels`, `#agentImageCapabilityLabels`, collected by `#capabilityLabels`). A generic service
  refuses only generic intents (`GtLProcessService>>#commandRemoving:from:` refuses `runCommand`).

  - Enabling the workbench (`GtLWorkbenchActivation>>#unbuiltHostReason`) is refused with that text, and so are the
    lifecycle operations, so nothing half-works. Each image action and each image source's action names the intent it
    needs (`GtLAction class>>#hostIntent`, or an action's own `hostIntent` where a parameter sets it): the image's
    start steps `startImage`, its stop steps `stopImage`, its kill `killImage`, the download `downloadFile`, the
    unpack `unpackArchive`, the copy of entries `cloneTree`, the build theirs, and a launch's actions theirs: Prepare launch `writeScripts`, Trust the agent folder and the
    terminal start `terminalLaunch`, a detached start `spawnDetached`, the ACP adapter's provisioning and the ACP
    session's start `acpLaunch`. A plan that holds an action whose intent the
    host has not built is refused when it is made, with the text of its first such action (`GtLPlan>>#add:`), so
    the preview says why before anything runs; its Plan view marks each step the host refuses, and a Create refused so
    adds no row. Both Deletes are refused the same way, when their plan is made: each of their steps needs
    `deleteSession` (they check that no image process is alive, `imageProcesses`). So are Refresh image and Update
    image: their guard, the begin of the provisioning and the swap need `refreshImage` (a new copy of an installation
    beside the old one, `copyWithLinks`).
- **One gate.** Every effect of a service goes through `change:do:` (`GtLHostService>>#change:do:`, the host's
  `change:do:`): short runs (`runShort:`, intent `runCommand`), detached and long runs (`spawnDetached:`,
  `startLong:exitCodeFile:`), signals and tree termination (`terminateTree`), and the file effects. The gate refuses
  on a read-only host, then by the rule above, and only then the effect runs (the `basic…` methods, which a system
  overrides). Queries that change nothing run through `query:`, which needs `runCommand` but no write access, for
  the reading tools only (`GtLProcessService class>>#readingToolNames`: `ps`, `lsof`, `df`, `du`, `shasum`, `sha256sum`);
  any other program given to `query:` goes through the gate. `query:timeout:` runs a reading tool that may take a while
  (`du` of a large tree) while the image goes on: only the caller waits.
- **The host's process protocol**, which the core's steps use (`GtLOperationStep>>#run:`, `spawn:`, `runLong:`):
  `run:`, `spawn:`, `startLong:exitCodeFile:`, `processWithPid:` (a `GtLHostProcess`), `processTreeOf:`, `isAlive:`,
  `signal:treeOf:` and `kill:` go through the processes service, so a `GtLFakeHost` answers them the same whether its
  processes are its own fakes or the workbench's (`GtLFakeWorkbenchProcesses`); `GtLFakeHost>>#startLong:exitCodeFile:` writes the exit
  file into its file system.
- **Tree termination** (`GtLProcessService>>#terminate:waiter:timeout:`) lists the tree once, TERMs every member and
  waits for all of them; the survivors are stopped (STOP) with every child they started meanwhile, listing the tree
  again until no new member appears (`frozenTreeOf:`), and then KILLed by identity, root first (`killTree:`), so a
  process that ignores TERM cannot start a child that outlives the stop.
- **Detached spawns** (`GtLPosixProcesses>>#basicSpawnDetached:`) make their native command first (it registers its
  resources for finalization, under a semaphore that a process of lower priority may hold), then mark every descriptor of the image above 2
  close-on-exec (`markDescriptorsCloseOnExec`), so a detached process inherits none of the image's files and sockets,
  and then run the detached line with `/bin/sh` (dash on Debian and Ubuntu, bash on macOS). The line
  (`GtLPosixShell>>#detachedLineOf:`) is POSIX shell, as is every line and script the shell dialect writes
  (`GtLHostExamples>>#everyShellLineOfThePosixShellReadsUnderDash`); it gives the process a session of its own with
  `setsid` where the system has it (Linux), else a process group of its own (`set -m`, macOS), so a Ctrl-C or a hangup
  of the terminal that started GT does not reach it. The group holds the process's children: the members of a group
  that outlive its leader are found by `GtLHost>>#processGroupLeftBy:` (`GtLProcessService>>#groupMembersOf:`, from one
  listing of `ps -o pid=,pgid=,lstart=` or `/proc/<pid>/stat`), none when another process has the leader's pid, and
  none of the group of this image, whoever led it (`GtLHostExamples>>#theProcessGroupOfThisImageIsNeverListed`,
  `GtLWorkbenchTreeStopExamples>>#aProcessGroupIsReadFromOneListingOfPidGroupAndStartTime`,
  `GtLHostExamples>>#linuxProcessGroupsComeFromProc`). Only the step that started a long command asks for its group
  (section 4.3); a stored identity is refused (`GtLHostExamples>>#aStoredIdentityNeverListsAProcessGroup`). The marking and the spawn run at `Processor timingPriority - 1`,
  with no wait between the marking and the spawn, so no file the image opens in between reaches the child
  (`GtLHostExamples>>#aFileOpenedDuringASpawnDoesNotLeakIntoTheDetachedProcess`).
- **The reading locale.** Queries run with the dates and numbers of the C locale and UTF-8 characters
  (`GtLPosixProcesses>>#inTheReadingLocale:`: `LANG`, `LC_TIME` and `LC_NUMERIC` are `C`, `LC_CTYPE` is `UTF-8` on macOS
  and `C.UTF-8` on Linux, `LC_ALL` is removed, `TZ` is `UTC`), so a start time reads the same under any locale and
  when the time zone of the machine changes, and a path that is not ASCII reads as it is. A `ps` that fails other
  than for a pid no process has is an error, never a process that is gone (`GtLPosixProcesses>>#identityOf:`). A working folder is the same as an installation's when its name is, or when it is the same
  file on disk (`GtLFileService>>#is:theSameFileAs:`), since a system may answer a name in another Unicode form.
- **`asReadOnly`** answers a copy of the host with services of its own that refuses every change
  (`GtLSideEffectWhilePlanning`), for plans, checks and previews; the host it was copied from is unchanged.
  `GtLHostExamples>>#aReadOnlyHostRefusesEveryChange` takes the list of changes from the services themselves (every
  method that sends `change:do:`), so a new effect is covered when it is added.
- **`canonicalKeyOf:`** is a resource's real path, case-folded where the file system is not case sensitive: the
  longest existing parent is resolved (`realpath`) and the rest appended, so a key taken before a folder exists equals
  the one taken after (`/tmp/x` is `/private/tmp/x` on macOS); a link whose target does not exist yet is followed to
  its target. **`nativePathOf:`** renders a path for a script or a
  startup file; the startup script and the image command use it.
- **Image processes of an installation** (`GtLProcessService>>#imageProcessesNaming:`) are the GT VMs of that
  installation only: a process whose argument line names the image, or one that holds the image file open, counts
  when its executable (asked of the system, not split from the argument line) is a GT VM. A process that merely holds
  the image file open is none (macOS Spotlight opens a freshly copied image), nor one that only names it (a shell, an
  agent's command, the workbench's own `lsof`); a VM in a folder with a space counts.
- The workbench image takes its host from its environment (`GtLWorkbenchEnvironment>>host:`); the installation's VM
  and its completeness are asked of that host (`GtLImageInstallation>>#vmExecutableOn:`, `isCompleteOn:`). An agent
  image takes `GtLHost current`, which a client may set (`current:`); otherwise it is detected once per image start
  (`hostOfTheImageIsDetectedOncePerImageStart`).
- The workbench's steps, its monitor, its operations and the core's actions reach processes and files through that one
  host and its services (`processes`, `files`), through the same gate:
  - short (`runShort:`): blocking, only for commands that end at once;
  - long (`startLong:exitCodeFile:`): detached with an exit-code file, polled;
  - detached spawn (`spawn:`): servers, VMs, terminals;
  - file changes, on file references or locations: `ensureFolder:`, `deleteTree:` (a file or a tree, never following
    a link: a link is removed as a link, a dangling link at the root too; answers the `GtLSafeDeletion`, which counts
    the entries and the links; `GtLHostExamples>>#aDeleteOfADanglingLinkRemovesTheLink`; a delete the system refuses
    names the file and the cause: a folder that has entries again was refilled by a process that still writes into it,
    `aDeleteOfAFolderAProcessRefillsSaysSo`, else the system refused it, `aDeleteTheSystemRefusesSaysWhy`),
    `rename:to:` (one rename(2) to another path of the volume, `FileExists` when the path is taken, refused to
    another volume: no move of the host copies), `write:to:` and
    `writeJson:to:` (atomic, through `GtLAtomicFile`), `overwriteJson:in:` (in place, padded to the file's former size, a missing file made:
    the deleting marker on a volume too full for a temporary file, `GtLFolderMarker>>#deleteFolder:on:`), `copyFile:to:`. So the read-only host refuses them and the fake host lists
    them (`GtLWorkbenchDeleteExamples>>#aDeleteMakesItsFileChangesThroughTheWorkbenchsHost`): the trash entries
    (`GtLTrashEntry on:host:`), Delete, Refresh and Update, Create's folder, the downloads, the ACP adapter's install,
    the launch files, the logins, the startup script and its bootstrap export, the copy of an installation, the
    links' folders, the transcript copy of a continued conversation, Codex's trust entries, the monitor's records
    and the workbench's sweeps.
  - reads, on file references or locations: `exists:`, `isFolder:` (not a link to one), `childNamesOf:`,
    `contentsOf:`, `readJson:`, `sha256Of:` (`shasum`), `bytesIn:` (a folder's apparent size through `du`, in
    kilobytes, read in the image where the system has no `du` and on a fake host;
    `GtLHostExamples>>#theBytesOfAFolderAreReadThroughTheSystemsTool`) and `freeBytesAt:`.
- **Fakes:** `GtLFakeHost on:` a real host (`GtLHost macOS`, `linux`, `windows`) keeps that host's pure services and
  fakes its effects (processes with start times and reused pids, ports, downloads, an in-memory file system), so one
  scenario runs on all three systems. In an example environment the host is a `GtLFakeHost` whose processes service is
  the workbench's fake (`GtLFakeWorkbenchProcesses`, a `GtLPosixProcesses`), so no example runs a real `ps`, `lsof`,
  `kill`, `shasum` or `df` on its memory installations: the processes of a machine asked about a file in memory fail
  (`GtLProcessService>>#holdsFilesOf:`), so such an example fails. Real commands run only in the examples that check
  the real thing: real process trees (tree stop, the grandchildren of a long command, inherited descriptors), links
  on a disk temp folder (`ln`, `realpath`) and git in temp repositories. The fake
  installations are laid out by their host. `GtLWorkbenchHostMatrixExamples` runs Create, Stop, Refresh and Delete on
  the macOS and Linux fakes, and Windows refuses each lifecycle operation with its text; `GtLImageActionExamples` shows the refusals in the preview. `GtLLinuxProcesses` reads an in-memory
  `/proc`. `GtLExampleOtherHost` and `GtLExampleOtherShell` (PowerShell-shaped, `C:\` native paths) prove the launch
  path writes no POSIX script.
- **Not built yet**, as nothing calls them: file links through the files service (the link maker runs the host's
  `linkCommandOf:to:`), a list of the terminals a system has, the exclusive create and owner-only changes of the
  files service, and recording each host call in the step trace (the steps record the commands they run).
- **Written below the host.** These files call the store extensions directly, not the host's services: the files
  written through `GtLJsonFile` (`settings.json`, `categories.json`, `session.json`, `sent.json`), the journals, the
  locks (`GtLOwnedLock`, the single flights' locks too), the exclusive create of a session folder
  (`GtLWorkbenchLayout>>#createExclusively:`), the owner-only agent environment file (`GtLAgentEnvironmentFile`) and
  its private directory, which the sweep removes only when it is empty, and the files the agent-image packages write
  (the agent folder's configuration, the watchdog's request, the carried Epicea changes). Nothing but POSIX paths reaches the
  account and the agent environment yet: the profile names absolute programs, the agent environment reads its
  variables by name, and a path typed or stored by the user is absolute when it begins with `/` (`GtLAgentSetup`,
  `GtLClaudeSetup`, `GtLClaudeFolder`, `GtLCodexAgentKind`, `GtLHomePathSettingType`, `GtLClaudeFieldElement`, and the
  relative image names of `GtLProcessService>>#argumentLine:namesRelatively:`), which a system with drive letters
  replaces through the host when it is built.
- **Still POSIX, through the host's processes:** the download command (`GtLFileService>>#downloadCommandOf:to:`:
  `curl` on macOS; on Linux `curl` where it is installed, else `wget`) and `git` (`GtLRepositoryWork`, local builds),
  which run the same on macOS and Linux; `GtLScriptAgentKind`, an example agent kind that is a `/bin/sh`
  script; `GtLMacTerminalApplication` (`osascript`), a macOS terminal. A system that is not POSIX gets them through its
  own services when it is built.
- **Assumed, to be checked:** an APFS volume is taken as case-insensitive (the default; a case-sensitive APFS volume
  would get keys that fold two names into one); a BSD gets `GtLUnknownHost` (`GtLLinuxHost` needs `/proc/self/stat`),
  so it refuses with its own name; `GtLHost current` is detected once per image start, not built per call.
- **Linux is tested on fakes only.** What needs a real machine before a system is built further:

| | Unknown |
|---|---|
| P1 | Windows file plugin: does rename overwrite, and which share modes do open files get? |
| P2 | Windows sockets: `SO_REUSEADDR` and shared ports |
| P3 | Linux and Windows release zip layouts, exec bits, the installer's Windows asset name |
| P4 | Claude Code on Windows: hook shell, trust key, slug, `HOME` vs `USERPROFILE`, `CLAUDE_CONFIG_DIR` |
| P5 | Codex on Windows: hook runner, projects key, `CODEX_HOME` |
| P6 | Linux: the locations of `lsof`, `bsdtar`, `unzip` and `sha256sum`; what `cp --reflink=auto` does on the file system; that `realpath(3)`, `/proc/<pid>/exe` and `VmRSS` read as the fakes do |
| P7 | `MAX_PATH`: is the GT VM long-path aware? |
| P8 | Windows: `_getpid`, Job Objects through FFI, `CREATE_NO_WINDOW` |
| P9 | Linux: systemd killing user-session processes (`KillUserProcesses`) |
| P10 | `.cmd` shims through `GtExternalProcessBuilder` |
| P11 | Mark-of-the-Web on downloads |

### 4.17 Workbench agent, workbench tools and workers

- **`GtLWorkbenchToolsService`** is the workbench image's own MCP server on `workbenchToolsPort`. It serves only the workbench tools. Serving
  configures the workbench agent folder (`GtLWorkbenchAgent>>#prepareFolderForMcpPort:`): the instructions as a
  rules file `.claude/rules/workbench.md` (`GtLWorkbenchAgent>>#instructions`; the user's `CLAUDE.md` and the user's
  edits of that file are kept), the
  `.mcp.json` entry of the workbench tools server, and the Claude settings its setup writes (none for None).
- **`GtLWorkbenchAgent`** runs on that folder (`~/gt/Claude-workbench` for the default root, section 3.3), with the kind, environment and terminal of the
  first profile that `isForWorkbenchAgent` (a Claude Code profile: only that kind answers `canRunTheWorkbenchAgent`).
  The workbench's action Log in Claude Code for the workbench agent (`GtLWorkbench>>#gtLogInWorkbenchAgentActionFor:`,
  after Open the workbench agent) opens the login of the New session form on the Claude folder the workbench agent runs
  with (`GtLWorkbenchAgent>>#claudeLogin`): its preview is "Terminal with /login into the Claude folder <path>", and it
  is disabled, on the terms of the form (`GtLWorkbenchAgent>>#claudeLoginRefusal`): "the workbench agent does not run
  Claude Code" when its spec is of another kind, and "the workbench agent runs with Bedrock, which has no Claude login"
  when its setup offers no login.
  Its setup is not stored: at each serve it is the first Claude settings type the workbench offers, on the Claude
  folder of the setting `claudeFolder` (by default None on `~/.claude` of the agent home, whose login and trust it
  uses), so a change of `claudeSignInTypes` or `claudeFolder` changes it at the next serve, and the keys it no longer
  writes are dropped from the workbench agent folder. By
  default it runs with `--strict-mcp-config`, so it sees only the
  `workbench` server: no gt-image server of the workbench image.
- **The workbench agent's skills** (DEC-48). Each title of the setting `workbenchAgentSkillPages` becomes a
  `GtLLepiterSkillPart` (`GtLWorkbenchAgent>>#skillParts`), written into the folder's group `skillPages` at Serve and at
  Open, with or without a workbench agent profile (`writeSkillsIn:`). The default title is "Agent Workbench: controlling work
  sessions (skill)". Their description (`GtLWorkbenchAgent class>>#skillDescription`) says to use the skill only when
  the user explicitly asks to use the Agent Workbench; Claude Code loads a skill's text only when its description fits
  the request. The workbench agent's rules file agrees (`GtLWorkbenchAgent>>#purposeInstructions`): it controls the
  workbench through its tools when the user asks, to create work sessions or sub-agents in their own images or to
  inspect or debug them, and never creates work sessions on its own initiative. The workbench tools service's Agent folder
  view has a Skills row (`skillsNoteOf:`).
- **Other readers of the skill page.** Another agent of the workbench image (one attached through a gt-image MCP server,
  for example) reads it as a Lepiter page: the page is named in that agent's own `CLAUDE.md`, so it reads it only when
  the user asks for the workbench. The agent of a work session gets it as a skill through a `GtLLepiterSkillPart` in
  its profile.
- **Workbench tools** (`GtLWorkbenchTool`, over the API, never calling an image; refusals answer a
  `GtLWorkbenchToolProblem`). They reach the workbench through `GtLWorkbenchActivation workbench`, so while it is
  disabled, or another workbench image holds the root, they refuse with that reason. `sendPrompt` refuses an empty prompt,
  which would only continue the conversation and leave `lastAnswer` at the previous turn (an empty Send in the Chat
  still continues it, on purpose).
  `launchWorkSession` without a `profileName` uses `GtLWorkbench>>#quickStartProfile`. Its optional `agent`
  (`claude`, `codex`, as `GtLAgentKind class>>#toolName` names them) and `runMode` (`terminal`, `acp`) edit the
  request after the profile, the agent first; a value the request refuses is an error with the reason, and both are
  refused together with `noAgent` (`GtLLaunchWorkSessionTool>>#settingsEdits`, `conflictIn:`). `listProfiles` and
  `listWorkSessions` name each one's `agent` (`claude`, `codex`, `none`) and `runMode`; `listProfiles` also the
  `claudeFolder` a work session of the profile runs with (`GtLProfileSummary>>#claudeFolder`, as `~/…`), which is
  the only folder `launchWorkSession`'s `continueConversation` looks a Claude conversation up in (it has no folder
  parameter: the profile decides):

  | Tool | Class |
  |---|---|
  | `listProfiles` | `GtLListProfilesTool` |
  | `listWorkSessions` | `GtLListWorkSessionsTool` |
  | `launchWorkSession` | `GtLLaunchWorkSessionTool` |
  | `startWorkSession` | `GtLWorkSessionOperationTool class>>#startWorkSession` |
  | `sendPrompt` | `GtLSendPromptTool` |
  | `stopAgent` | `GtLWorkSessionOperationTool class>>#stopAgent` |
  | `waitUntilWorkSession` | `GtLWaitUntilWorkSessionTool` |
  | `shutdownWorkSessions` | `GtLShutdownWorkSessionsTool` |
  | `deleteUnusedWorkSessions` | `GtLDeleteUnusedWorkSessionsTool` |
  | `deleteWorkSession`, `updateImage`, `stopImage` | `GtLDeleteWorkSessionTool`, `GtLWorkSessionOperationTool` |

  They answer `GtLWorkSessionSummary`, `GtLWorkSessionSummaries`, `GtLProfileSummary` and `GtLProfileSummaries`, which
  have LLM data views (`<gtLlmDataView>`). The completion signal is `agentState` waitingForYou with `lastAnswer`.
- **Workers.** `GtLWorkerOrchestrator` launches N worker images within the capacity, waits until they are ready, and
  reports the ready ones through a `GtLWorkerExport`; the ones refused or failed are its `leftOutWorkers`, each with
  why in its summary:
  - `GtLWorkerJsonExport` writes `agent-<port>.json`;
  - `GtLClaudeSubAgentWorkerExport` writes one Claude sub-agent per worker into a controlling agent's folder, with the
    server inline and its tools allowed. It is refused for a strict controlling agent.
- **Stop all** (`GtLStopAll`) is the one behaviour behind the quit policy, the UI and the tool. It runs one operation on
  the workbench target (`GtLWorkbenchTarget`, journaled in the root's `journal.jsonl`), planned by `GtLStopAllPlanner`:
  - `workbench.cancelOperations`: cancel the operation in flight of every work session, wait for their end (at most the
    Stop all timeout), probe every work session;
  - one `workbench.runChild` step per work session live when the plan is made, best effort: when the step runs, the
    work session's Shut down is planned from fresh facts and submitted through its queue as a child of Stop all (its
    parent and cause, `GtLWorkSession>>#submitChild:of:confirmed:`); the first pass submits every Shut down and does
    not wait for each, and a work session still busy is not waited for: its step says so;
  - `workbench.shutdownLiveWorkSessions`, the second pass: it waits for the Shut downs of the first pass together,
    then shuts down the work sessions live and idle now whose Shut down this run did not see refused (a cancelled
    operation that ended late, a work session that came alive meanwhile); when it shuts down none it says why: none
    is live, or it names those still busy and those refused in the first pass;
  - `workbench.listLiveWorkSessions`: a final probe; its output `left` names what is still busy or alive.

  The request's `confirmsChildren` says whether the parent's confirmation covers its children: true from the UI and at
  quit, false from the workbench agent (`beWithoutConfirmation`), whose Shut down that would lose work is refused, with
  what it would lose, and left running. The Plan view lists each live work session with what it would lose when the
  plan is made. Stop all is never refused because another operation holds the workbench target: it cancels the
  holder, and if the holder has not ended within the Stop all timeout, Stop all runs beside it, on a target of its own
  (`beside-the-workbench`, `GtLWorkbenchOperationEnvironment>>#stopAllTarget`) that shares the workbench target's
  journal but has its own epoch; its children still pass each work session's queue. After a restart that target is
  restored when it is next used, and an interrupted Stop all there reads back as interrupted; Stop all has no undo. A
  second Stop all while one runs is not refused either: it waits for the one that runs
  (`GtLWorkbench>>#stopAllInFlight`) and answers what that one left, unless it is confirmed and that one left work
  sessions running (it could not confirm, as the workbench agent's): then it runs its own pass and answers what that
  pass left, so the quit stops what the agent's Stop all left. The first pass waits for no work session in turn, so one
  deadline bounds the whole run (`GtLStopAll>>#timeoutOf:`), however many work sessions are busy, and `run` answers only
  once its operation ended. Its Steps view, as a work session's, shows when each step started, how long it took, how far
  a child got, and names each child by its kind and its work session. While the workbench is being disabled only its
  quit policy is admitted (`GtLWorkbench class>>#kindsOfTheQuitPolicy`: Stop all and Shut down), and Stop all runs
  before the lease is released, so its lines are written; the lease is released also when Stop all failed.
- **The workbench's other operations** run on the workbench target too, planned by a `GtLWorkbenchPlanner`, whose gate
  is the workbench's (`GtLWorkbench>>#refusalOfWorkbenchOperation:`), asked when the plan is made and again at
  admission. They are kinds of the registry on the workbench (`GtLOperationKind>>#beOnTheWorkbench`: `#stopAll`,
  `#deleteUnused`, `#changeSetting`), and the operation environment finds the planner of every kind by its key
  (`GtLWorkbench>>#plannerAt:`), so an interrupted operation of the workbench or of a work session can be planned
  again:
  - Delete unused (`GtLWorkbench>>#deleteUnusedSince:`, `GtLDeleteUnusedPlanner`, the `deleteUnusedWorkSessions` tool):
    one `workbench.runChild` Delete per unused work session, best effort; a Delete that would lose work is refused
    with what it would lose, its step says so, and the others go on. Each child step checks again that its work
    session was not used since the time of the plan, and keeps one that was; a work session busy when its step runs
    is kept too, at once, so the step never holds the workbench target while a work session is busy, and each child
    Delete is waited for at most the Stop all timeout (an unused work session runs no process; a Delete still running
    then is cancelled, and the trash sweep finishes what it moved). The tool follows the shutdown tool:
    without `blocking` it answers at once with the sessions covered and their Deletes pending; with `blocking` true it
    answers when they ended, or after the Stop all timeout. The "Delete unused sessions…" dropdown submits the one
    parent operation for the sessions it showed.
  - A change of a setting (`GtLWorkbench>>#change:to:`, `GtLChangeSettingPlanner`): one `workbench.changeSetting` step
    from the old JSON value to the new one; if it is interrupted or fails, its undo sets the old value again (a user
    Undo of a done change is refused: the undo is a repair); a text the setting refuses, or a `settings.json` of a
    newer format or that cannot be read, refuses the plan with its reason, and nothing is journaled. `change:to:`, `changeSettingAt:to:`
    and `setting:to:` (for a listed setting) answer once the change ended, at most the Stop all timeout, so a
    `settings.json` that cannot be written reaches the caller.
- **Kinds without a menu item** (`GtLOperationKind>>#beWithoutMenuItem`) go through a work session's queue like the
  others: Rename (`#rename`, `GtLRenameWorkSessionPlanner`, `session.rename`, from the old title to the new one, undo
  back), and Resume or Terminate of the held processes (`#resumeHeldProcesses`, `#terminateHeldProcesses`,
  `GtLResumeHeldProcessesPlanner`, `GtLTerminateHeldProcessesPlanner`: an `image.evaluate` step on the image's
  startup run or its watchdog, then `session.readImageStatus`; what the image holds is the fact `heldProcesses`).
  They are refused while another operation holds the work session. The work session categories
  have no operations.
- **Lifecycle hooks** (`GtLLifecycleHook`) answer typed actions at fixed points of the plans
  (`actionsAt:for:`, the points of `GtLLifecycleHook class>>#points`):
  - `#beforeCopy`, before an installation is copied (the pre-copy hooks of a copy source, `GtLPreCopyHook`, are
    lifecycle hooks that answer only there);
  - `#beforeEveryStart`, after the ports are reserved;
  - `#afterImageReady`, after the control channel is connected;
  - `#afterAgentLaunch`, after the launch;
  - `#beforeStop`, right before every stop quits the image;
  - `#resumeAfterSelfUpdate`, when the workbench image resumes an image that updated itself.

  The plan reads the spec's hooks as a fact, `lifecycleHooks` (their records), and adds the actions each answers at a
  point, in the spec's order: the planner of the operation's kind adds them when it plans
  (`GtLWorkSessionOperation>>#buildSteps`, `GtLWorkSessionPlanner>>#addLifecycleHookActionsAt:to:from:`). The actions are shown in the
  plan, with the hooks in its basis, and run, are journaled and are read back like any step. A hook that answers none
  adds nothing, and a plan shown before a hook changed is stale. A hook that cannot be read (its class is not loaded)
  or whose `actionsAt:for:` signals adds no actions either: it is a problem of the work session's row and of the
  plan's basis (`GtLWorkSession>>#lifecycleHookProblems`, the fact `lifecycleHookProblems`), never a refusal, Stop
  and Start included. `actionsAt:for:` is asked while the plan is built, before it is admitted, in the process that
  asks for the plan (from the UI, the UI process), and possibly more than once: it only answers actions and does no
  work. A point that is not one of the points is an error of the planner that asks. Two hook methods stay values: `imageArgumentsFor:`
  (words on the image's command line, such as a daemon's port) and `promptFor:given:` (the first prompt).
  - Every entry point of a hook is covered the same way (DEC-72): a hook whose `actionsAt:for:`, `imageArgumentsFor:`
    or `promptFor:given:` cannot be read or signals adds nothing (no actions, no arguments, the prompt without the hook) and is a
    problem of the work session (`GtLLifecycleHookProblem`), also when the hook record is read back from
    `session.json`: such a record is not a problem of the descriptor, so the session can still Start and Stop. A
    problem is the hook's type and the entry point that failed, not the error text, so a hook whose message varies
    does not make a plan shown stale. The hooks are asked once per set of hook records (the problems are cached by
    their JSON), and the pre-copy hooks only at `#beforeCopy`, so a monitor probe or a row render does not ask every
    hook at every point. A problem noted at a later use (a plan's point, the image's arguments, the prompt) lasts
    until that use answers again or the hook records change (`GtLWorkSession>>#noteLifecycleHook:answeredAt:`).
  - A hook action that fails when it runs at `#beforeStop` is best effort (`GtLWorkSessionPlanner class>>#bestEffortPoints`):
    its step shows that it failed, the work session's row shows the problem (`GtLWorkSession>>#failedHookActions`,
    held in memory only, from the hook steps of the last operation that ran them, so a Stop cancelled before them or
    an Undo keeps the list), and the Stop goes on to save and quit. At the other points a hook action that fails fails its operation, as any
    step does.
  - What a hook's action makes reaches a later operation as a fact that the action persisted, never as an output
    reference, which names an earlier step of the same plan only. The facts of a work session's target
    (`GtLWorkSessionFactSource`) are `lifecycleHooks`, `preCopyHooks` (a copy source's pre-copy hooks; every image
    source answers them, none by default), `lifecycleHookProblems`, `setupResult` and `servicePorts`, besides those of
    the image and the start (`imageSource`, `imageIdentity`, `imageAlive`, `heldProcesses`, `saveRefusal`,
    `unsavedWorkReadable`, `conversationAwaitingImport`, `processesOwnedByEarlierOperations`) and of the agent
    (`agentKind`, `launchMode`, and `promptableLiveRun`, the live run a Continue prompts instead of launching). Each is
    a method with the pragma `<gtLWorkSessionFact>`, and `factNames` collects them, so a fact is added by adding a
    method. A planner reads what can change between its plan and its run as facts, so a plan shown before they changed
    is stale; where a planner's basis stays empty or reads a value once (Stop agent reads no fact: it stops whatever
    runs; Delete's loss is read once, when the plan is made, and shown in the plan), its class comment says why.
  - `GtLSetupThenPromptHook` runs a setup source in the image once it is ready (`GtLRunSetupAction`, type
    `session.runSetup`) and persists its answer in `session.json` (`setupResult`); the plan that sends the first prompt
    reads it (section 4.8).
  - `GtLExampleDaemonHook` starts a client's daemon before every start and persists the port it bound in the work
    session's services; Resume after a self-update reads the ports as a fact (`servicePorts`), and its action gives the
    restarted image that port.

### 4.18 Inside the agent image

- `GtLWorldMarking` marks every world, also those opened later: the title (session title and id), the tint, and a
  top-bar label that opens `GtLAgentImageInfo` with its `<gtAgentImageAction>` actions (copy id, open folders,
  inspect services).
- `GtLAcpSessionDriver` drives the ACP sessions for the workbench image, one per launch id, with literals only. Every start and
  open runs in a protected process, so a failure is a state, never a channel error. The adapter starts without the
  agent harness variables of the image.
- `GtLExecutedToolCalls` finds tool calls of the image's MCP servers for the workbench image.
- `GtLImageWatchdog` and `GtLImagePulse` watch the image from the inside (section 4.6 *Agent image start*).
- The agent image writes only its own files and the agent folder's configuration, from `agent-configuration.json`
  (`GtLWorkbenchConfigurationWriter`), with the agent-image packages alone. It never writes `session.json`. Its own
  files include the journal of its startup operations (`logs/agent-image-journal.jsonl`) and, with Beacon, its
  Beacon file (`logs/beacon-agent-<VM session>.jsonl`).
- Its startup is an operation (section 4.6): the duties that follow the startup, the heartbeat and the watchdog,
  start after the startup operation ended.

### 4.19 Programmatic use

The UI, the workbench tools and scripts use the same API (DEC-44, DEC-45, DEC-46). Every snippet below is also an example
of `GtLWorkbenchScriptingExamples`, which runs it on a memory workbench with the fakes. The Lepiter page
"Agent Workbench: scripting" has the full set.

- **The workbench.** `GtLWorkbenchActivation workbench` is the one entry point of scripts: the image's workbench,
  activated as the Start card activates it, or `GtLWorkbenchNotActivated` with the reason (disabled, enabled only from
  the next start, being disabled, an agent image, or another live workbench image holds the root). A workbench on another
  root is built with `GtLWorkbench root:environment:` and gets its lease and monitor from
  `GtLWorkbenchActivation activate:`; `deactivate:` releases them, and its work sessions keep running.
- **The request.** `newRequest` starts from the default profile (the local build), `profile:` takes another
  (`profileNamed:`). Every edit answers the request (section 4.2 *Work sessions, requests, specs and strategies*);
  `validate`, `createPlan`, then `create:` or the plan's `run`. Some edits behind form fields: `useImageChoice:text:`
  (a key of `offeredChoicesOf: #imageSource`, also a client's image source), `claudeContextSize:`,
  `claudePermissionMode:`, `claudeFolder:`, `enableMcpServer:` / `disableMcpServer:` /
  `removeMcpServerNamed:`, `removeConfigurationPart:`, `skillSources:`, `keepsOriginalTranscript:`,
  `runSetupSource:thenPrompt:`. The Bedrock box: Load is `loadTheWorkbenchBedrockSettings`, Save is
  `saveBedrockValuesAsTheWorkbenchSettings` (the request's values become the workbench settings), Import is
  `GtLWorkbench>>#importBedrockSettingsFrom:` (the Bedrock keys of a folder Claude Code already uses become the
  workbench settings; refused when they turn Bedrock off).
- **The agent and its run mode** (DEC-50). A profile names both (the Codex profiles: "GT release + Codex in Terminal",
  "… through ACP", the same for the local build). `useAgentKindChoice:` and `useRunModeChoice:` change one and keep
  the other; `offeredChoicesOf: #agentKind`, `#runMode`, `#claudeSetup` and `#codexSetup` list the keys. Each agent
  has its own edits (`claude…`, `codex…`), refused for the other agent.
- **Setup types** (DEC-51, DEC-57). `changeSettingAt: #claudeSignInTypes to: 'bedrock'` makes a Bedrock-only
  workbench; `'none, bedrock'` offers Bedrock after None. `changeSettingAt: #claudeFolder to: '~/.claude-bedrock'`
  makes that folder the one new requests start from (`GtLWorkbenchScriptingExamples>>#chooseTheClaudeFolder`, which
  puts the previous value back). `useClaudeSetupChoice: #bedrock` / `#none` choose among the offered ones
  (`#agentFolder` and `#plain` are refused), keeping the request's Claude folder, and
  `claudeFolder: '~/.claude-custom'` chooses the folder of one request; `claudeFolderText` answers the folder
  a request runs with, as `~/…` (a relative one as typed, `'../claude-rel'`, which `validate` refuses).
  `useClaudeSetup:` / `useCodexSetup:` set a type the setting does not offer.
- **Operations.** A mutating call of a work session answers a `GtLWorkSessionOperation` at once; `rename:` answers
  once the rename ended, and the workbench's `change:to:` and `stopAllBlocking` once they ended. `whenEnded:` reacts to its end;
  waits (`waitWithin:`, the work session's `waitUntil…within:`) block their process, so a script that waits forks
  and handles `Error`. A wait across a disable fails at once with the reason of the deactivation
  (`deactivationReason`). The queue runs one operation at a time, so a sequence is a chain of `whenEnded:` blocks.
  An operation's `outcome` says how it ended (done, failed, cancelled, refused, interrupted or abandoned). A work
  session's `submitOperation:` (a kind's key) plans the kind and submits it, the script being the person who confirms;
  `submitWithoutConfirmation:` refuses a plan that needs a confirmation. The core's runner submits a plan with the
  digest a person confirmed (`GtLOperationRunner>>#submit:confirmed:requester:cause:parent:`).
- **Repairs.** An operation that did not end done offers its repairs (`GtLWorkSessionOperation>>#isRepairable`):
  `aWorkSession undoOf: anOperation`, `planAgainOf:` and `acceptAsIsOf:` answer each as an operation of the work
  session that is not submitted yet, whose plan is refused with its reason (`refusal`) when the repair rule does not
  admit it; `aWorkSession submit:` runs it through the queue and gate of the work session. The core's
  `undoPlanOn:`, `planAgainOn:` and `acceptAsIsPlanOn:` on `operationTarget` make the plans, and a plan submitted to
  the runner (`operationTarget environment runner submit:`) becomes the same operation of the work session
  (`GtLTarget>>#newOperationFor:`, `#submit:confirmed:`); a plan of a deleted work session is refused there with
  that reason. An operation that still owns a process that runs is repaired only by its Undo, except the agent image
  its work session holds (the image of a cut Start, which the monitor adopts): that one is handed over
  (`GtLWorkSessionTarget>>#nameOfHeldProcessStoppedBy:`), Accept as is is admitted, and the Undo says that it stops
  the agent image without saving, and needs a confirmation. In GT the operation's actions (Undo…, Plan again…, Accept as
  is…) and its row's menu in the Operations view of the work session and of the workbench
  (`GtLWorkSessionOperation class>>#addRepairItemsTo:`) show the repair with its plan, and Run submits it; a repair
  refused already shows its reason first and offers no Run. The workbench tools offer no repair: an MCP caller cannot
  confirm a plan (DEC-38). Examples: `GtLWorkbenchBridgeExamples>>#aCutStopOffersItsRepairsWithTheirPlans`,
  `#theWorkbenchListsTheOperationsOfItsWorkSessionsWithTheirRepairs`, `#planAgainOfACutStartImageOwnsTheImageItStarts`,
  `#aChangeOfCodePolicyCutAfterItsWriteIsUndoneToTheOldPolicy`, `#anImageOfACutStartThatItsWorkSessionHoldsIsHandedOver`,
  `#aRepairShowsInBothOperationsViewsAndAfterARestart`.
- **The agent.** `sendPrompt:` (continue, else a new conversation), `launchAgent:`, `continueConversationWith:`, `stopAgent`,
  `pendingRequestsThen:` and `answerPermission:`, then `lastAnswer`.
- **The image and the folders.** `startImage`, `stopImage`, `stopImageWithoutSaving`, `shutdown`, `delete`,
  `deleteWithAgentFolder`. A deleted
  work session refuses every operation and wait.
- **Other operations.** Image and processes: `killImage`, `interruptImage`, `resumeHeldProcesses`,
  `terminateHeldProcesses`, `suspendRestoredProcesses`, `reallocatePorts`, `startMcpServer`, `refreshImage`,
  `updateImage`, `openAGtWindow`, `changeCodePolicyTo:`. Others: `rename:` (an operation of the work session, refused
  while another one runs; it answers once the rename ran, and an empty title gives the agent's title back), `retry`,
  `cancel`. `submitWithoutConfirmation:` refuses a plan that loses
  work, as the workbench tools do; `deleteUnlessItLosesWork` and `shutdownWithoutConfirmation` are the same for Delete
  and Shutdown.
- **The workbench.** `workSessions`, `workSessionNamed:`, `changeSettingAt:to:`, `stopAllBlocking`,
  `deleteUnusedSince:` (the sessions whose gate allows Delete, last used before the date: creation, a run's start or
  end, the agent's last activity; one Delete unused operation on the workbench target, answered, whose steps run each
  Delete as a child, refused when it would lose work or when its work session was used since; `childOperationsOf:`
  answers the children), `workbenchToolsService startOnPort:` (serves the
  workbench tools and records the port; the action proposes the last port of the MCP range until one is recorded) and
  `workbenchToolsService stop` (forgets the port).

```smalltalk
| aWorkbench aRequest aWorkSession |
aWorkbench := GtLWorkbenchActivation workbench.
aRequest := aWorkbench newRequest
	profile: (aWorkbench profileNamed: 'GT release + Claude in Terminal');
	title: 'Parser fix';
	prompt: 'Make the parser examples green.';
	useReleaseImage: 'v1.1.721';
	useWindowChoice: #windowLater;
	claudeModel: 'opus';
	usePermissionModeChoice: #acceptEdits.
aRequest validate.
aWorkSession := (aWorkbench create: aRequest) workSession.
```

```smalltalk
[ [ aWorkSession waitUntilAgentState: #waitingForYou within: 10 minutes.
	Transcript show: aWorkSession lastAnswer text; cr ]
	on: Error
	do: [ :anError | Transcript show: anError description; cr ] ] fork.
```

```smalltalk
aWorkSession shutdown
	whenEnded: [ :aShutdown | aShutdown isDone ifTrue: [ aWorkSession delete ] ].
```

```smalltalk
aRequest := aWorkbench newRequest
	profile: (aWorkbench profileNamed: 'GT release + Codex in Terminal');
	title: 'Parser fix';
	prompt: 'Make the parser examples green.';
	useCodexSetupChoice: #plain;
	codexModel: 'gpt-5.5';
	codexReasoningEffort: 'high';
	codexApprovalPolicy: 'on-request';
	codexSandbox: 'workspace-write';
	codexWebSearch: true.
aRequest useRunModeChoice: #acp.
aRequest validate.
```

The Codex snippet is `GtLWorkbenchScriptingExamples>>chooseTheAgentAndWhereItRuns`; the setup types a workbench
offers are `GtLWorkbenchScriptingExamples>>chooseTheSetupTypesAWorkbenchOffers`, the Claude folder
`GtLWorkbenchClaudeFolderExamples`.

- **A client's own UI.** The request API is enough for a client's New session UI that configures only the parts it
  needs. An example of one, the package `Gt4Llm-Workbench-ClientUiExample` (a form model, its element, a client's own
  configuration part and 8 examples), is kept outside the repository as a Tonel export and is not loaded into GT. Its
  class comments list the workbench API it relies on.

## 5. The user interface

- **The Start card.**
  - `GtHomeMultiCardGetStartedSection>>gtLWorkbenchCard`, priority 60, after the Chat card.
  - It is offered only while the workbench is enabled (`GtLWorkbenchEnablement>>#offersTheWorkbench`); otherwise the
    method answers a `GtLAbsentHomeCard` and GT's Start section drops it. `enable` and `disable` refresh the homes.
  - `GtLWorkbenchHomeCardElement` shows the sessions (newest first, with colour, title and state), New session… (the
    form in a dropdown), Continue a conversation… (the same form with its conversation Spotter open) and
    Workbench.
  - It says why when the workbench is view-only, deactivated, empty, or this is an agent image.
  - A saved world rebinds its card to the workbench each start activates.
- **The workbench tool** (`GtLWorkbenchPhlowTool`, `GtLWorkbenchToolElement`) has a header with New session… and Refresh,
  the narrow Sessions list (`GtLWorkbenchListElement`), and the other views of section 4.1 *Workbench, catalog,
  settings, layout*. While the workbench is read-only or deactivated it shows the reason and disables New session; so do
  the Work sessions card and the work session header. Selecting a row opens the work session in the next pane, so
  several sessions can be open side by side. The **Log** view (`GtLWorkbench>>#gtBeaconLogFor:`) lists the Beacon
  files under `logs/`, newest first, with their size; a file's row, once expanded, reads it and groups its signals
  per operation, tool call or launch (`GtLEventsGrouper`): time, signal, key, what and duration; a torn line or an
  unknown class is counted, not fatal (`GtLBeaconLogReader`).
- **The Sessions list.**
  - Rows (`GtLWorkSessionRowElement`) show the colour bar (`GtLWorkSessionBarElement`), the title with its glance badge
    (`GtLGlanceStatusBadgeElement`), the glance reason under the title only when there is one (cut to two lines, the
    full text as a tooltip), what the agent does now (the running tool once, `GtLGlanceStatus>>#textBesideReason:`),
    and the ports and creation time. The state counts above the list use the badge words (Working, Ready for input, Asked you, …).
  - Rows are grouped by categories (`GtLWorkSessionCategoryHeaderElement`, `GtLWorkSessionCategoryEditorElement`): drag a row to
    a category, fold by triangle or name, the Add category button adds one.
  - After a rebuild the selection follows the work session, never the index.
  - What the agent does now is a short line without the answer text (`GtLConversationChat>>#nowTextWithoutAnswer`,
    which the work session asks), since
    an answer is usually long: the answer is in the Chat and the Last answer view. The workbench's Sessions view
    (`GtLWorkbench>>#gtListFor:`) uses the same rows.
- **The work session tool** (`GtLWorkSessionTool`, `GtLWorkSessionToolElement`) is a tinted header above the work
  session's views, in the order of use, the most asked first and the diagnostic views last:
  - Chat (with its Condensed toggle), Last answer, At a glance, Overview, Timeline, Work;
  - Conversations, Activity, Services, Menu items (each operation kind: Menu item, Allowed, A click, Why not), MCP servers (with the columns Where and Tool names), Agent settings, Environment, Claude
    settings (the keys of the Claude settings files; absent for Codex);
  - Chat model, Facts, Journal, Operations, Processes, Descriptor.
  - Each view has a priority of its own, so this order does not depend on how GT orders views of the same priority; so
    have the workbench's views.
- **The header** (`GtLWorkSessionHeaderElement`).
  - The title row: the bar, the title, the status badge right after it (the badge is the status) and in grey only what
    the badge does not say (the running tool, waiting for your prompt, the failure), shown only when its words fit
    whole in the room the row leaves (`GtLWorkSessionHeaderElement>>#updateStateReasonVisibility`), else the Details
    line says it (`GtLWorkSessionDetailsExpander>>#reasonHiddenInHeader:`), the context in percent,
    the frequent operations, Lifecycle (`GtLWorkSessionLifecycleTarget`, grouped Image, Processes, Installation,
    Removal) and Actions (☰, `GtLWorkSessionActionTarget`, no kind in both menus).
  - Under it are the Details expander (`GtLWorkSessionDetailsExpander`; rows Image, Agent, Now, Ports, Installation,
    Agent folder, Conversation, Session folder, each opening its object) and the agent session properties expander
    (`GtLAgentSessionPropertiesExpander`, gt4llm's ACP configuration form), whose rows the agent's settings give
    (section 4.8 *Agents*); their Setup row is how the agent runs (`setupShortTextFor:in:`, for Claude Code
    `~/.claude · Bedrock`). The Overview has a row named by the kind (`setupRowLabel`): How Claude Code runs, with the
    Claude folder and the Claude settings written (`~/.claude · no settings written`, `~/.claude-bedrock · Bedrock ·
    <profile> · <region>`, `setupLongTextFor:in:`), or Codex's Sign-in type. The row and the Setup property open the
    setup as the work session runs it (`GtLResolvedClaudeSetup`, section 4.8 *Agents*). At a glance has no Sub-agents
    tile for Codex.
  - While an operation runs, the header shows its progress (`GtLOperationProgressElement`) and Cancel.
  - A refused menu item is disabled with a few words why ("needs Stopped", "not while Running", "stop the agent
    first"). An allowed one that shows its plan ends with "…" and has a submenu with its plan
    (`GtLWorkSessionActionPlanElement`: Run, Run and inspect, Inspect plan). A cancelled or interrupted creation
    shows the amber Incomplete badge ("creation cancelled at <step>").
  - Menus and the form are pinnable (`GtLPinnableMenu`).
- **Chat.**
  - `GtLWorkSessionChatElement` shows the full chat (`GtLFullChatElement`, `GtLAgentTurnElement`,
    `GtLAgentToolCallElement`) or the condensed one (`GtLCondensedChatElement`), with the composer
    (`GtLAgentComposerElement`; Send continues when allowed, else starts a new conversation,
    `GtLWorkSession>>agentLaunchChoices`).
  - At a glance: cards (`GtLWorkSessionCard`, `<gtLWorkSessionCard: n>`) with small charts (`GtLWorkSessionCharts`).
    The context size reads the same in the cards, the sessions list's row and the workbench Table
    (`GtLWorkSessionCard class>>#contextSizeText:`, "19.8k tokens"); the Table's Output tokens column is compact as
    the Output tokens card is ("14.5k"). A card without its value yet keeps its place with a dash (Context: "no
    messages yet", Last answer: "no answer yet"). The Agent card's figure is a phrase
    and is drawn smaller (`GtLWorkSessionCard>>#beFigureAPhrase`). The Output tokens card says that its second number
    counts all the tokens of the main conversation, input and output; the activity's Tokens with sub-agents view shows
    the total with sub-agents.
  - Timeline: `GtLTimelineElement` draws a `GtLWorkSessionTimeline` (lanes of bars, `GtLTimelineLane`,
    `GtLTimelineBar`) on one time axis, one `GtLTimelineLaneElement` per lane. A lane's track
    (`GtLTimelineTrackElement`, view Spans: what is drawn where, of which kind, how many bars of which time) draws the
    lane's spans itself, without an element per bar. A span (`GtLTimelineSpan`, view Bars: each bar's drawn and real
    pixel columns, from `GtLWorkSessionTimeline>>#spansOf:width:`) covers the bars of one kind that overlap or touch,
    each drawn at least three pixels wide, so the track covers the pixels the bars did when each had its own element,
    and a lane has at most one span per three pixels of each kind however many tool calls it has. The kinds are drawn
    in the order of `GtLTimelineBarKind class>>#all` (the legend's order), so a failed tool call lies over the tool
    calls. A bar's kind (`GtLTimelineBarKind`) owns its key, its name (legend, tooltips, the header's counts), its
    colour and whether it is drawn thin (tool calls). A conversation's tool calls lane is there only when a turn
    called a tool other than a sub-agent; it counts, draws and opens the same calls. The element builds the timeline again when what its lanes show changed, also when the agent
    stopped working on the last turn without a new transcript record (`GtLTimelineElement>>#signatureOf:`); the
    timeline and that signature read each conversation under its transcript's lock (`GtLTranscript>>#critical:`).
    The pointer means bars, not spans, in whole pixel columns (`GtLTimelineTrackElement>>#barsAt:`): at x it means
    column `x floor`. A bar's real columns are those its time touches, from its start's column, at least one. The
    pointer means the bars whose real columns hold its column, of the topmost kind that has some (several bars of
    that kind are answered together, also two turns that start in one column); else, in the topmost span drawn on
    that column, the bar whose real columns are nearest (of two as near, the later); else nothing. One bar: its
    tooltip and object, as before; several: the tooltip counts them, gives their time and lists the first five, and
    a click opens the list of their objects (`GtLTimelineBar class>>#tooltipTextOf:`, `#objectOf:`). The tooltip
    shows after GT's tooltip delay, changes at once when the pointer reaches other bars while it is shown, and hides
    after GT's hide delay when the pointer leaves the bars; when the lanes are built again under it, it stays for the
    same things under the pointer, switches at once to other bars there, and hides after the hide delay when nothing
    lies there. A turn's and a tool call's label is computed when it is shown, not when the timeline is built.
  - A turn's Texts view and the Last answer view show the agent's texts as Markdown.
  - A turn's caption carries its time, duration and tokens; its body says what the turn is while it has no answer
    (`GtLTurnState`: working…, waiting for your permission, no answer: the agent stopped, no answer: the turn was
    interrupted, …), in grey like the caption. A pending turn (a prompt the transcript does not show yet) is shown
    while the agent works; once the agent stopped, such a prompt has "no answer". A turn without a prompt text says
    "(before the first prompt)" when it holds what the agent did before the first prompt the transcript shows (after
    a resume), else "(the prompt's text is not known)" (a pending turn of a prompt event without its text;
    `GtLAgentTurn>>#promptTitle`). While a workbench image that read the work session back reads a long transcript up to its
    end, the Chat says "reading the transcript (40 kB of 118 kB)" above its turns (`GtLConversationChat>>#readingText`).
  - A work session whose `session.json` cannot be read has no conversation to show: the Chat says only "No
    conversation to show: the agent is not known.", and the composer gives the reason once, with what to do: "The work
    session's session.json cannot be read, so its agent and its conversation are not known (Descriptor problem): Open
    folder shows its folder." (`GtLWorkSession>>#imageRefusalTextIn:`).
  - Both Chats follow the end only when their last turn was shown, so a user who scrolled up keeps the place. The
    Condensed toggle shows the mode also after a tab switch. Last answer and the Timeline are built again only when
    what they show changed.

**A conversation shown live from its files.** Each step is an object with a view a developer inspects:
1. The transcript file: `GtLTranscript` (views Reading, Turns). The monitor tick reads it in chunks
   (`GtLWorkbenchMonitor>>#readTranscripts` → `GtLWorkSession>>#readTranscriptOf:maxChunks:` →
   `GtLTranscript>>#readWith:maxChunks:`).
2. gt4llm's entry reader of the agent's format, from `GtLAgentKind>>#entryReaderFor:` (`GtLSessionEntryReader`, with
   `GtLClaudeCodeDecoder` or `GtLCodexDecoder`), which `GtLTranscript>>#readWith:maxChunks:` reads chunk by chunk into
   its `GtLAgentActivityBuilder`.
3. The activity and its turns: `GtLAgentActivity` (view Turns), `GtLAgentTurn`.
4. The conversation and its runs: `GtLAgentConversation` (views Transcript, Turns with the Ended column and its
   reason, `GtLAgentConversation>>#endReasonOf:`) and `GtLAgentRun` (view Asked and answered,
   `GtLAgentRun>>#endReportOf:`).
5. The chat: `GtLConversationChat` (views Overview, which says how many turns in which states, and Turns, each turn with
   its state and why; the work session's Chat model view) asks its source
   through a small protocol (`chatConversation`, `chatRun`, `chatAgentText`, `chatNoAnswerText`, `subscribeChat:`,
   …) and announces `GtLConversationChatChanged`, and `GtLConversationLastAnswerChanged` only when the last answer
   changed.
6. The state of each turn: `GtLTurnState` (kind, text, reason, `isAnswer`), from `GtLConversationChat>>#stateOf:`.
7. The elements: `GtLFullChatElement` (view Updates), `GtLCondensedChatElement`, the Timeline, the header, the cards,
   the row, the composer and the home card update through `TGtLUpdatesOnAnnouncements`, which keeps at most one
   pending update.

From a live work session the way in is its Chat model view (`GtLWorkSession>>#chat`, step 5), or its Conversations view →
a conversation's Transcript view (`GtLAgentConversation>>#transcript`, step 1) → its reader and activity
(`GtLTranscript>>#reader`, `#activity`, steps 2 and 3).

The reuse seam is the source: a `GtLWorkSession`, or `GtLTranscriptOnlyChatSource` for a transcript file with no run
(`GtLConversationChat class>>#onTranscript:`); its conversation has no id and no run, and prints as its transcript file. Nothing reads the file for such a chat: its maker calls
`GtLTranscript>>#readWith:maxChunks:` as often as it wants to follow it. `GtLConversationChatExamples` tells the same
story step by step, on the fixtures of `GtLClaudeTranscriptRecords`.

- **The New session form** (`GtLWorkSessionRequestElement`, DEC-47, DEC-49, DEC-56) edits the workbench's draft
  request, so closing it loses nothing. It has the profiles on the left. The right column, from the top:
  - **Agent**, a bordered block (`initializeAgentBlock`): Claude Code | Codex | No agent (`#agentKind`), then "Runs in"
    Terminal | ACP (`#runMode`). A run mode the agent cannot run in is disabled, with the reason as its tooltip.
    Changing the agent keeps the title, prompt, image, instructions, MCP servers and folder choice, gives the new
    agent its defaults or its earlier edits, and validates at once.
  - **Conversation**, a bordered block, hidden without an agent: one line saying what the request does (New
    conversation, Choose the conversation to continue, or Continues <title>), then Continue a conversation…, a Spotter
    on the chosen agent's conversations (`GtSpotterDropdownButtonStencil`, the `<gtSearch>` methods of
    `GtLAgentConversationStore`: the Claude folder's or the Codex home's). For Claude Code a grey line under it names the
    folder it searches, "Searches the conversations of the Claude folder ~/.claude (set under Claude Code)"
    (`GtLClaudeFolderConversations>>#searchCaption`), and so does the button's tooltip (`searchTooltip`); both follow
    the folder chosen below (`claudeFolderFor:in:`, a profile's `CLAUDE_CONFIG_DIR` or HOME included, named as
    `~/…` against the agent's HOME, a relative one as typed: "Searches the conversations of the Claude folder
    ../claude-rel (set under Claude Code)"). Only that folder is
    searched, by the Spotter and for a pasted id. A conversation chosen in one folder and then continued with another
    is copied into the other at Create, with a note saying so. It
    reads the folder again when it opens and shows the latest conversations at once; typing searches by title, id and
    recorded folder (each row with the update time and whether its folder exists), and a pasted id that a transcript
    has is offered first. Enter or a click chooses; one some work session has opens that work session instead. Clear
    goes back to a new conversation; for Claude through ACP, Keep the other transcripts. Choosing fills the title.
  - Title and First prompt.
  - Sections, each summed up in one line when folded:
    - Image: the image source and its value, the agent image code (its three choices on two lines), the window, the control
      port;
    - the agent's own sections, from the kind (`GtLAgentKind>>#formSectionsFor:`, each a `GtLAgentFormSection`, with
      a field element of the kind, `GtLAgentFieldElement`). Claude Code (`GtLClaudeFieldElement`): the section
      Claude Code, captioned How Claude Code runs and summed up as `~/.claude · no settings written`
      (`setupLongTextFor:in:`): first the Claude folder ("Claude folder (login, settings, conversations); empty:
      ~/.claude", typed with `~`, kept as typed while it is typed; a folder set otherwise, by a script or `claudeFolder`,
      shows as `~/…`) with Log in… for None, and, while the editor is empty or holds Claude's default and the agent's
      environment runs Claude Code with another folder (a profile's `CLAUDE_CONFIG_DIR` or HOME), a note naming it
      ("empty: Claude Code runs with …; type a folder to choose another" for an empty editor, "~/.claude is Claude's
      default, but this profile sets CLAUDE_CONFIG_DIR=…, which Claude Code uses: type another folder, or use a profile
      without it" for a typed one, section 4.8 *Agents*); then the pane "Claude settings written for this session" with
      the
      choice "None: the Claude folder's and the project's own settings" | Bedrock, and under Bedrock the Bedrock box
      with Load, Save and Import. The pane is hidden only when there is nothing to choose or fill in: one choice
      shown, offered, and writing nothing for the session (`GtLClaudeSetup>>#isWithoutSessionSettings`,
      `refreshSessionSettingsFor:`); so a Bedrock-only workbench shows it. With the default offer the section is the
      Claude folder alone. Then Model (model, context, effort,
      ultracode, mode, language). Codex (`GtLCodexFieldElement`): the section Codex (the sign-in type, the Codex home
      with Log in and whether it is logged in) and Model (the model as text with the home's cached models as
      suggestions, reasoning effort, Approvals "Asks first | Never asks", Sandbox "Read only | Writes in the agent
      folder | Full access", web search; greyed with a note when the type takes the model from the Codex home). No
      agent: none;
    - Agent folder: which folder the agent runs in, and its configuration parts
      (`GtLConfigurationPartsFieldElement`; their targets are the agent's, for example "Skill folders to copy into
      .agents/skills");
    - MCP servers (`GtLMcpServersFieldElement`), with "How <agent> gets them": each agent's delivery choices, the same
      in both run modes;
    - Instructions (the Lepiter page, Open page, Create page, the fallback text, and the kind's file as Create writes
      it: `CLAUDE.md` or `AGENTS.md`);
    - Folder name, last: by default the profile's naming.

  Choices come from `GtLFormChoices`: classes with a class-side `formLabel` and `<gtLWorkbenchFormChoice: n>`. The form
  names no agent class: it asks the kind for its sections and the request for the offered choices. It
  validates on every change, shows problems (refused edits as "Part: why"), notes and the plan, and enables Create
  only without problems. Inspect plan opens the `GtLWorkSessionCreatePlan`.
  - The Start card's Continue a conversation… and the workbench action open this form with its conversation
    Spotter open (`GtLWorkSessionRequestElement class>>#continuingDropdownOn:menu:`). The Conversations view of a
    store (`GtLAgentConversationStore>>#gtConversationsFor:`) lists them in columns, with the same Spotter
    in the inspector's toolbar; a row opens the draft continuing the conversation, or the work session that has it.
- **The Coder of `GtLWorkbenchActivation`**: the Workbench enabled toggle and the Enablement view (section 3.4 *One
  workbench image per root, activation*).
- **Other pages:**
  - `GtLPermissionsPage`, `GtLCodePolicyPage`;
  - `GtLDeleteUnusedElement`, `GtLSettingEditorElement`;
  - the image playground (`GtLImagePlayground`);
  - the Restore view.

## 6. Extension points

A client package extends the workbench without editing it. The documents state a client's needs generically, as needs on
these extension points: no folder names, file names or naming schemes of a client's own tool.

| What | How |
|---|---|
| Profiles | Class-side extension methods of `GtLWorkbenchProfile` with `<gtLWorkbenchProfile: n>` |
| Root layout | A class-side method of `GtLWorkbenchLayout` with a higher `<gtLWorkbenchLayout: n>`; it may also name the sessions folder (`sessionsFolderName:`). Its root holds while the image chose no folder and `GTL_WORKBENCH_ROOT` is not set; its other names hold on any root (DEC-61) |
| Image sources | Subclass `GtLImageSource` (or use `GtLBlockImageSource`, a `block` record that keeps its block's source) and add the provisioning as a fragment of typed actions (`addProvisioningActionsTo:from:planner:`). A class-side `formLabel` with `<gtLWorkbenchFormChoice: n>` puts it in the form |
| Pre-copy hooks | Subclass `GtLPreCopyHook`: its actions at `#beforeCopy` (`actionsAt:for:`), or `GtLBlockPreCopyHook` with a block's source |
| Claude settings written for a session, Codex sign-in types | Subclass `GtLClaudeSetup` or `GtLAbstractBedrockClaudeSetup` for Claude settings the workbench writes into the agent folder (`settingsEntries`; it may also set variables), for example a gateway (`GtLExampleGatewayClaudeSetup`); the Claude folder stays the request's. A type that writes nothing and has nothing to fill in answers `isWithoutSessionSettings`, so the form hides the part when it is all a workbench offers. Subclass `GtLCodexSetup` for a Codex sign-in type (a Bedrock type for Codex would be one). A class-side `formLabel` with `<gtLWorkbenchFormChoice: n>` makes it a type the setting of its kind can offer |
| MCP servers | Subclass `GtLMcpServerConfiguration`. Known servers are class-side `default` methods with `<gtLWorkbenchKnownMcpServer: n>` |
| MCP delivery | Subclass `GtLMcpDelivery` |
| Configuration parts | Subclass `GtLAgentConfigurationPart`. A Lepiter page as a skill needs no subclass: a `GtLLepiterSkillPart` in a profile |
| Agent folder written in the image | Subclass `GtLImageAgentConfigurationWriter` or `GtLRenderedFolderConfigurationWriter` in the client's package, used by a `GtLWriteAgentConfigurationAction`. The spec bootstraps that package into the image |
| Startup steps | Subclass `GtLStartupAction`, or `GtLBlockStartupAction` |
| Lifecycle hooks | Subclass `GtLLifecycleHook` and answer typed actions at its points (`actionsAt:for:`), each a `GtLAction` subclass with a `vendor.name` type; a value an action makes is persisted by it and read by later plans as a fact. For example a service the workbench image starts and passes on the image's command line (`imageArgumentsFor:`) |
| Agent kinds and launch modes | Subclass `GtLCodingAgentKind` (or `GtLAgentKind`), `GtLAgentLaunchMode`, `GtLTerminalApplication`; see below |
| Naming | Subclass `GtLWorkSessionNamingPolicy` (`candidateNameFor:in:attempt:`) |
| Worker export | Subclass `GtLWorkerExport` or `GtLClaudeSubAgentWorkerExport` |
| Operation kinds | Class-side methods of `GtLOperationKind` with `<gtLWorkbenchOperationKind: n>`. A kind that has a typed planner names it with `planner:` (a `GtLWorkSessionPlanner` subclass); its API selector, gate and flags stay, and its plan is that planner's, refusals included (`GtLExampleEvaluationPlanner`, shown by `GtLImageActionExamples>>#aTypedPlannerPlugsIntoItsKind`) |
| Work-session facts | A method of `GtLWorkSessionFactSource` with `<gtLWorkSessionFact>`, named as the fact; `factNames` collects them |
| Image-source actions | Subclass `GtLImageSourceAction`, or use `TGtLImageSourceStep` in a subclass of a generic action: its parameter `imageSource` is the image source record, read with `imageSource`; create it with `label:imageSource:` |
| At a glance cards | Class-side methods with `<gtLWorkSessionCard: n>` |
| Host | Subclass `GtLHost` (its capabilities and its services' constructors) and the services it changes, such as `GtLShellDialect` or `GtLInstallationLayout`. `GtLWorkbenchEnvironment>>host:` in the workbench image, `GtLHost current:` in an agent image |
| File formats | Declare a `GtLFileFormat` with `<gtLJsonFormat:>` and migration steps |
| A New session UI of its own | Build it on `GtLWorkSessionRequest` and `GtLWorkbench` (section 4.19 *Programmatic use*): edits answer the request, `offeredChoicesOf:` lists the choices, refusals are problems of the request |

- **A new agent kind** (a third coding agent) is a subclass of `GtLCodingAgentKind`, with its own settings
  (a `GtLAgentSettings` subclass, `settingsClass`) and setup types (a root class of `GtLTypedRecord`
  subclasses, `setupTypeRoot`, with `setupTypesSettingKey`, `defaultSetupTypes` and the nouns its texts use,
  `setupTypeNoun`, `setupTypesNoun`, `setupTypesSettingLabel`, `setupTypesSettingDescription`, `setupRowLabel`;
  each type class answers its `formChoice`). It implements what
  `GtLCodexAgentKind` implements: `jsonType`, a class-side `formLabel` with `<gtLWorkbenchFormChoice: n>`,
  `defaultExecutable`, `instructionsFileName` (the base answers `AGENTS.md`), the folders of the parts, `configurationContributionsIn:`,
  `prepareAgentFolderFor:in:`, `commandLineFor:conversation:in:continuing:typing:`,
  `identityMode` and `capturedIdentityOf:in:` (or a pre-assigned id), `eventKindOfHookNamed:data:` and
  `installedHookEvents` when it has hooks, `liveness:of:in:`, `transcriptFileFor:in:`, `entryReaderFor:` (gt4llm's
  `GtLSessionEntryReader` with a `GtLSessionDecoder` subclass, or an existing one), `trust:in:` / `untrust:in:`, `continuableConversationsFor:` (a
  `GtLAgentConversationStore` subclass) and `importConversation:into:`, `mcpDelivery`, `mcpDeliveryChoicesIn:` and `useMcpDeliveryChoice:among:in:`,
  `formSectionsFor:` (a `GtLAgentFieldElement` subclass), `notesIn:folder:` and `problemsIn:folder:`, and for ACP
  `acpClientClassName` and `acpAdapter` (a coding agent `runsThroughAcp`). The form, the monitor and the launch modes then work
  unchanged. Outside the kind, the code names an agent only where it is that agent's own API: its edits of the request
  (as `codex…`, `useCodexIn:`) and its profiles; the launch tool's list of agents comes from the kinds
  (`GtLLaunchWorkSessionTool>>#agentChoices`, `GtLAgentKind class>>#isOfferedByTheTools`), and `toolName` names each in the tools. No other code tests which
  agent runs: the context estimate, the MCP delivery choice and the workbench agent ask the kind
  (`estimatedContextUsageOf:settings:`, `useMcpDeliveryChoice:among:in:`, `canRunTheWorkbenchAgent`), and the typed
  accessors (`claudeAgentKind`, `codexAgentKind`) answer polymorphically.
- **Hooks by another name are not called.** A client subclass that overrides a hook under a name the workbench does
  not send is never called: DEC-59, DEC-72 and DEC-74 list the hooks whose names changed, with their current names.
- A persisted client strategy declares its own `jsonType` in a `vendor.name` namespace. A client subclass without a type
  keeps its class name, and reads back only while it is loaded.
- Client-shaped examples prove each point: `GtLExampleClientPart`, `GtLExampleClientStartupAction`,
  `GtLExampleImageConfigurationWriter`, `GtLExampleDaemonHook` (a daemon's port persisted before the start and read as a
  fact by Resume), `GtLExampleSnapshotHook` (a type alias, a type migration and an action before every stop),
  `GtLExampleEveryPointHook` (an action at every point), `GtLTimestampNamingPolicy`, `GtLExampleWorkerSubAgentExport`,
  `GtLExampleClientMcpServer`, `GtLExampleOtherHost`.
- Example-only choices appear only on workbenches that name them (`exampleFormChoiceClasses:`).
- **Beacon signals.** Every operation event of a workbench that holds its lease is a Beacon signal of
  `Gt4Llm-Operations-Beacon`, and so are host calls; MCP tool calls, monitor cycles, lease and port changes are
  signals of the workbench package, and launches of agents start and end with its `GtLLaunchSignal`. A client logs them with any Beacon logger started for `GtLSignal`
  (the monitor-cycle, lease and port signals are normal operation, which `BeaconSignal excludingNormalOperationSignals`
  leaves out), reads a log file back with `GtLBeaconLogReader` and groups its signals per operation and call with
  `GtLEventsGrouper`. While the workbench holds its lease and `writesBeaconLogs` is on, it writes
  `logs/beacon-workbench-<VM session>-<instance>.jsonl` under its root, where the instance part is that of its
  operation environment's ids (`GtLOperationIds>>#instance`, which the plans the core makes for it carry), so two workbench objects of one VM session on one root never write one file (the Log view, section
  5, which reads a file only when its row is expanded); the workbench deletes no Beacon file, and a work session's
  Beacon files move to `logs/sessions/<name>/` (`GtLWorkbench>>#keepBeaconFilesOf:`, Delete's step
  `session.keepBeaconFiles`). A signal is delivered in the process that emits it, so a slow logger delays that process;
  a logger that fails changes no call of the workbench.

- **A client's own New session UI.** The example package `Gt4Llm-Workbench-ClientUiExample` (kept outside the
  repository, not loaded into GT) configures only a title, a prompt and a client's own option, with the image source and
  the agent fixed. It shows refused edits as problems, keeps the input after a refused or failed Create, and takes no
  edit while its Create runs.
- **A client's own way of running sessions** is built on these points in the client's package: a launch mode, an image source,
  startup steps, a lifecycle hook and a worker export. A brief for an agent working in the client's
  image, which first verifies every assumption against both images, is kept with the client's material, outside the
  repository.

## 7. Testing

- **No Claude, no Codex and no images on CI** (DEC-29). Every behaviour is testable in isolation; Codex's rollouts,
  Codex homes, `config.toml` trust tables and hook records are written by the examples on memory file systems
  (`GtLWorkbenchCodexExamples`, `GtLWorkbenchCodexSessionExamples`, `GtLWorkbenchCodexAcpExamples`). Examples run the real code
  against a `GtLWorkbenchEnvironment` of fakes:
  - `GtLFakeWorkbenchProcesses` is a fake operating system: images that write their status and hold ports, agents that write
    pid files, long commands, programs such as `GtLFakeCopyProgram`, `GtLFakeDownloadProgram` (curl and wget, with the checksum published,
    wrong or missing), `GtLFakeInstallerProgram` and `GtLFakeNpmProgram`;
  - `GtLFakeChannelConnector`, `GtLFakeControlChannel` and `GtLFakeAcpImage` (the ACP driver);
  - `GtLFakePortProbe`, `GtLFakeClock`, `GtLFakeWaiter`, `GtLSequentialIdGenerator` and
    `GtLFakePackageExporter`;
  - in `Gt4Llm-Host-Examples`, `GtLFakeHost` on the macOS, Linux and Windows hosts: their own commands, paths and refusals, fake
    processes with start times and reused pids, and an in-memory `/proc` for Linux (`GtLHostExamples`,
    `GtLWorkbenchHostExamples`; section 4.16);
  - in `Gt4Llm-Workbench-AgentImage-Examples`, `GtLFakeAgentImageEnvironment`, `GtLFakeEpiceaLogAccess`, `GtLFakeImageRunClass` and
    `GtLFakeVersionedImageRunClass`;
  - memory file systems, including `GtLUnlistableFolderMemoryStore`;
  - `GtLScriptAgentKind`, whose `#real` agent behaviour runs wrappers as real processes;
  - pausing probes and waiters (`GtLPausingPortProbe`, `GtLPausingWaiter`, `GtLRacingOwnedLock`) for interleavings.
- **The operation core** (`Gt4Llm-Operations`) has examples of its own in `Gt4Llm-Operations-Examples`, one class per subject: plans and facts,
  the runner, child operations, undo, repairs, the journal, the lease and cancels (`GtLOperationPlanExamples` to
  `GtLOperationCancelExamples`, with the fixtures of `GtLOperationExampleFixtures`). They run on an installation fake:
  example actions and planners on the one fake host, `GtLFakeHost on:` `GtLHost macOS`, `linux` or `windows`, with
  its fake processes and a memory file system; the same plan runs on macOS and Linux with each system's commands and
  is refused on Windows with the host's own refusal (`theSamePlanRunsOnMacOSAndLinuxAndWindowsRefusesItInThePlan`).
  - The invariant checker `GtLInvariantChecker` runs seeded random sequences of plans, repairs, restores, rotations,
    lease moves, cancels and terminates between two runners on three journals, and checks eleven invariants after each
    (I1 to I11: no lost update, an undo never re-applies, only the lease holder writes, exclusive repairs, own undo, a complete Undo and the epoch rule among them). Lines
    written by an image whose lease had moved count in an accepted window, apart from the violations. Its own waits
    are bounded: its lock held for 3 s (as by a process that ended without releasing it) is an I6 violation, not a
    hang (`aLockLeftHeldByAnEndedProcessIsAViolationNotAHang`).
    `(GtLInvariantChecker seed: 42) run` answers the violations of one sequence, `calmSeed:` one without chaos.
    `GtLInvariantCheckerExamples` runs short sequences, and keeps as examples the seeds that found something
    (`seedNKeepsEveryInvariant`); each names the deterministic example of its fix.
  - A long run of the checker loops over new seeds in a forked process below the MCP server. Run it when a rule of the
    core changes.
  - `GtLWorkbenchOperationExamples>>everyTerminateOfAProcessGoesThroughTheGuard` lists every method of the workbench
    packages that sends `terminate`, `terminateActive` or `terminateRealActive`, or names one as a literal
    (`perform: #terminate`, `do: #terminate`), whatever its variables are named. Each must be a known site: one that
    terminates an operation (`GtLOperation>>#terminate`), or the guard `GtLOperation class>>#terminateProcess:` itself
    and the few that end their own process (an error handler) or stand for one. Every other process, of the monitor,
    its probes, the lease renewal, a remote call, the watchdog, the startup run and the examples, is terminated through
    the guard: a terminate waits for the unwinding of the process it ends, and a second one cuts that unwinding short.
    A selector made at run time is not seen.
- **Lifecycle hooks in examples.** `GtLLifecycleHookExamples` shows the hooks' actions in the plans: at every point
  (`GtLExampleEveryPointHook`), shown, run, journaled and read back (`aLifecycleHookAnswersActionsThatThePlanRuns`), a
  hook that answers nothing, a hook that cannot be read or fails to answer (left out, a problem of the session, Stop
  and Start done), the same for a hook record read back from `session.json` in another workbench image and for a hook
  whose `imageArgumentsFor:` or `promptFor:given:` fails (`GtLExampleBrokenHook`), a hook action that fails before
  Stop (recorded, Stop done) and at another point (its operation failed), a hook whose message varies (the plan shown
  stays fresh), the hooks asked once per set of hook records, a plan made stale by a changed hook or pre-copy hook, the setup result through an output reference
  within a Create, on disk right after its step, merged per key and as a fact in a later plan (the first prompt's
  literal in the plan's record and digest, and sent), the daemon's port as a fact of Resume and its failure when the
  daemon never bound, the pre-copy hook's action, an unknown point, and a type that two classes name refused.
- **Image actions in examples.** `GtLImageActionExamples` shows the image actions and the sources' fragments: a Start
  joins only the status it caused, the wait's outputs, the startup's failure handler naming its cause (evaluated on a
  temporary disk folder), a stop action checked against the process its plan was made for, a Stop of an image that
  died (done, nothing saved), a Shut down whose actions name no image and stop the one it finds, two starts of one
  installation that never interleave, a start admitted before a disable that spawns no image, `image.evaluate`'s plain
  values and its failure on a value that is not plain, a typed planner plugged into its kind, the Windows refusals in
  the preview and a refused Create that adds no row, the fragments of the copy, the release, the local build and a
  block source, the hook reading of `GtLWorkSessionPlanner`, what the Plan view shows each step holds, and Check now
  in the Steps view.
- **UI.** Scripter examples (`GtLWorkbenchScripterExamples` and others) check the UI as GT hosts it, with
  `assertNoRenderingErrorsIn:`.
- **Guard examples** pin architecture rules:
  - the agent-image packages need no other workbench package, and the generic ones nothing above them
    (`GtLAgentImagePackageExamples>>agentImagePackagesNeedNoOtherWorkbenchPackage`); the export an agent image loads
    holds every package they need (`GtLWorkbenchLifecycleExamples>>agentImageExportHoldsEveryPackageItNeeds`); a real
    agent-image start in a copy checks what the fake processes cannot (HOW-TO-WORK section 7.5);
  - the examples of each package, with their fakes and fixtures, are in its examples package, and no other package
    names their classes in code or sends a selector only they implement
    (`GtLWorkbenchRepositoryExamples>>examplesAreInTheirOwnPackages`);
  - every versioned file declares its format (`GtLWorkbenchJsonFormatExamples>>everyVersionedFileDeclaresItsFormat`);
  - every strategy declares its type.
- **Live checks** are in `GtLWorkbenchLiveExamples`, `GtLWorkbenchAcpLiveExamples`,
  `GtLWorkbenchAgentImageSourceLiveExamples` and `GtLWorkbenchImageLiveExamples` (`<noTest>`). They download releases,
  start images, open Terminal and run real Claude Code. They are extra, tiny, and use a throw-away workbench root.
- **Enablement in examples.** No example enables the image's own workbench. Examples build their own
  `GtLWorkbenchEnablement` on a memory workbench, with a session manager and homes of their own, and put it in place of
  the image's for their own process only (`GtLWorkbenchEnablementVariable`, a `DynamicVariable`;
  `GtLWorkbenchActivation class>>#useEnablement:during:`). GT's home builds its sections in worker processes that do
  not see it, so the home examples use `GtLExampleStartSection`, GT's own Start section rebuilt in the example's
  process.
- **Scripts.** `GtLWorkbenchScriptingExamples` holds every script of section 4.19 *Programmatic use* and of the Lepiter
  page "Agent Workbench: scripting", run on memory workbenches; the waiting ones use the real `GtLBackgroundScheduler`
  with a fake agent that answers.
- **Live roots.** The live checks put their roots under one folder a developer sets
  (`GtLWorkbenchLiveExamples class>>#root:`, by default `FileLocator temp / 'gtl-live'`), and the Claude executable
  with `claudeExecutable:`. An example forbids personal paths in the live classes.
- **Run tools** (in [`tools/`](tools/) next to these documents, `doc/tools/` of the repository).
  [`runall.st`](tools/runall.st) runs every non-live example of the baseline's packages in a protected fork and writes
  the failures to a file. [`runlist.st`](tools/runlist.st) runs a list. [`export.st`](tools/export.st) writes a Tonel
  export of the baseline's packages and the baseline. A full run takes
  about six minutes; HOW-TO-WORK.md §6 gives the number of examples and the measured time.
- **Building a workbench image** ([`tools/build-workbench-image.st`](tools/build-workbench-image.st), with the export named by
  `GTL_WORKBENCH_EXPORT`). It stops and forgets a default workbench the image already has (its workbench tools service, monitor
  and lease), loads every package of a Tonel export (the baseline's packages and the baseline, as `export.st` writes them) with one
  `MCMultiPackageLoader`, with an empty snapshot of the former `Gt4Llm-Workbench-Session` when the image has it, drops
  the pragmas of the classes the load made obsolete from the pragma cache, runs the examples of the baseline's packages (it prints
  each failing one as `example failed Class>>selector | <first line of its failure>`), opens a world
  if there is none (the build runs with `--interactive`: a world opened in a headless run keeps a Morphic window host,
  and the saved image then opens with no window), enables the workbench from the next start (`GtLWorkbenchActivation enableAtNextStart`) and saves; a
  failed load saves nothing. The build image takes no lease; the saved image activates at its next start and shows the
  card. The build chooses no folder: the saved image starts on `~/gt/workbench`, or on the folder
  `GTL_WORKBENCH_ROOT` names when it is started (DEC-61); `GtLWorkbenchActivation enableIn:` in it chooses one for good. Loading the code without this step leaves the workbench disabled. Loading into a workbench image that runs is
  section 3.4 *One workbench image per root, activation*: load while no operation runs, and reopen the open workbench tools
  after loading. With `GTL_WORKBENCH_LEPITER` set to the `lepiter` folder of a gt4llm-workbench checkout, the build adds
  that Lepiter database to the image, so the workbench agent's skill page ("Agent Workbench: controlling work sessions
  (skill)") is found by its title; without it the workbench agent gets no skill and a note says why.

### Requirements (optional)

The optional package `Gt4Llm-Workbench-Requirements` maps requirements to the examples that check them; the workbench
packages do not depend on it, only its examples package `Gt4Llm-Workbench-Requirements-Examples` does. Its use and upkeep are in `HOW-TO-WORK.md` §13 *Requirements (optional)*.
- `GtLRequirementCatalog`: the requirements of a namespace (`agent-workbench`), read from
  [`requirements.ston`](requirements.ston), `doc/requirements.ston` of the checkout of the repository that holds its
  packages (`GtLRequirementCatalog class>>workbench`, `repositoryLocationIn:`); ids only without it. `GtLRequirement`: an entry (id, title, text, verdict).
- `GtLCoveredExample`: an example with its `<gtLRequirement:>` tag, the ids the tag starts with and what it says the
  example shows.
- `GtLRequirementCoverage`: requirements → examples → last result; views Requirements (by kind, `GtLRequirementKind`,
  with counts), Unproven, Without requirement, Unknown ids, Data file. `GtLRequirementCoverage current` keeps the
  results; the workbench action *Requirements coverage* (an extension method of the package) opens it.

## 8. Known constraints and upstream facts

**Claude Code** (checked with 2.1.33x–2.1.345):
- `--strict-mcp-config` loads only `--mcp-config` servers. It blocks inline sub-agent servers, the folder's `.mcp.json`
  and the user's servers. Inline sub-agent servers load only in a trusted folder, in list form.
- Without strict, a run-file server wins over a project server of the same name.
- Transcripts are `projects/<slug>/<id>.jsonl` in the Claude folder. The slug maps every non-ASCII-alphanumeric
  character of the path to `-` (`GtLClaudeFolder class>>#slugOfPath:`; the copy and set-aside file work of the transcripts is on `GtLClaudeFolder`). Sidecar folders hold sub-agents and tool
  results.
- The transcript records effort and permission mode. `--settings language` applies on a resumed conversation.
- `/color` works as the positional prompt.
- Trust is `projects[<path>].hasTrustDialogAccepted` in the `.claude.json` of `CLAUDE_CONFIG_DIR` when set, else `<HOME>/.claude.json`; Claude rewrites it concurrently.
- The Claude folder (`CLAUDE_CONFIG_DIR`, by default `<HOME>/.claude`) holds the login, the user `settings.json`, the
  user skills and the transcripts. Setting `CLAUDE_CONFIG_DIR` to `<HOME>/.claude` is not the default: Claude then
  looks for `.claude.json` (login, onboarding, trust) inside that folder instead of `<HOME>/.claude.json`. Hence the
  workbench stores Claude's default as no folder and sets no variable for it. A folder without its `.claude.json`
  stops at first-run onboarding until someone logs in with it.
- Settings precedence: the agent folder's `.claude/settings.local.json`, then its `.claude/settings.json`, then the
  Claude folder's user `settings.json`. Their `env` is applied by Claude Code, so a provider set in the Claude folder's
  settings (for example Bedrock in `~/.claude-bedrock/settings.json`) works without the workbench writing anything.
  Bedrock needs a region and does not read it from `~/.aws/config`.
- An agent started with a HOME that has no onboarding state stops at first-run onboarding, so HOME comes from the user
  database.
- `${NAME}` in MCP headers is expanded by Terminal and by ACP.
- The `Notification` hook also fires for an idle prompt after a minute. Only a permission prompt needs the user.
- Skills are found in `.claude/skills/<name>/SKILL.md` of the start folder and its parents up to the repository root,
  and in `~/.claude/skills`. Only names and descriptions are in context; the body loads when Claude judges the
  description fits, or on `/name`, and then stays. Keep `SKILL.md` under 500 lines; after compaction only the first
  5,000 tokens of each invoked skill are kept. The Agent Skills form of a name is 1–64 lowercase letters, digits and
  single hyphens; a description has at most 1,024 characters. Unknown frontmatter keys are ignored.

**The ACP adapter** (`claude-agent-acp` 0.114.0):
- Strict reaches it as `strictMcpConfig` in its Claude Code options, with a gt4llm that has `sdkOptions:`; without
  strict, or with an older gt4llm (the run is then not strict, and its record says so), it loads the folder's
  `.mcp.json` and the user's servers too. MCP servers come with `session/new` and are not doubled.
- Its configuration option ids are model, effort, ultracode and mode, set after the session exists.
- Loading a conversation replays the first project folder, by name, that holds `<id>.jsonl`. That is why other copies
  are set aside.
- It cannot carry a `headersHelper`.
- A first install downloads about 460 MB.

**Codex** (checked with Codex CLI 0.177.3, live check of 2026-12-13):
- `CODEX_HOME` (default `~/.codex`) holds `config.toml`, `auth.json`, `models_cache.json` (`models[].slug`),
  `sessions/YYYY/MM/DD/rollout-<time>-<id>.jsonl` and `session_index.jsonl` (the titles). A `CODEX_HOME` the workbench image
  or the agent image inherited would win, so every launch sets it.
- The project layer `.codex/config.toml` and `.codex/hooks.json` is read only for a trusted folder:
  `[projects."<path>"] trust_level = "trusted"` in `$CODEX_HOME/config.toml`. The Codex TUI itself adds other tables
  to that file during a run (for example `[tui.model_availability_nux]`).
- Instructions are `AGENTS.md`; Codex injects them, and an `<environment_context>`, as a user message
  (`# AGENTS.md instructions for <folder>`) into the rollout. Skills: the 0.177.3 binary names `.agents/skills` among
  its repository-scoped skill paths; a run with a skill was not done.
- MCP servers are `[mcp_servers.<id>]` with `url` (streamable HTTP) or `command` / `args`. Their tools are
  `mcp__<server>__<tool>` in the rollout.
- **MCP approval with `-a never`:** Codex still asks for MCP tools and then fails the call ("MCP tool call requires
  approval, but approval policy is never"). `default_tools_approval_mode = "approve"` under the server's table lets
  the call run (the binary knows `auto`, `prompt`, `writes`, `approve`).
- **Hooks:** SessionStart (`source` startup, resume, …), UserPromptSubmit, PermissionRequest, Stop
  (`last_assistant_message`), SessionEnd; stdin JSON with `session_id`, `transcript_path`, `cwd`. The TUI **stops at
  startup** on hooks it has not reviewed ("Hooks need review: 5 hooks are new or changed … 1. Review hooks 2. Trust all
  and continue 3. Continue without trusting") and writes no rollout until answered. `--dangerously-bypass-hook-trust`
  skips that review for every hook of the run.
- No flag gives a new session its id; it is captured. The first records of a rollout are `session_meta` (id, `cwd`,
  start time) and `turn_context`; a turn is `task_started` … `task_complete` (or `turn_aborted`); `token_count`
  events carry running totals. Prompts, answers and tool calls appear both as `response_item`s and as events
  (`item_completed` `UserMessage`).
- `codex resume <id> [prompt]` appends to the same rollout. Without `-C` (`--cd`) a resumed conversation runs in its
  first folder; with `-C <folder>` the turn runs there. A resume while another process holds the conversation is
  refused ("thread … already has an active writer (code -32600)").
- Flags: `-m`, `-a on-request|never`, `-s read-only|workspace-write|danger-full-access`,
  `-c model_reasoning_effort=…`, `--search`. A prompt after the options needs `--` before it
  (`GtLShellDialect>>#promptArgumentAfterOptionsFrom:`).
- Codex has a Bedrock provider (`model_providers.amazon-bedrock` with an AWS profile and region): the seam for a later
  Codex Bedrock type, not used.

**The Codex ACP adapter** (`@agentclientprotocol/codex-acp` 2.14.1, which bundles Codex 0.177.4):
- npm installs it into the root's `downloads/acp/`, as the Claude adapter.
- Its session id is the Codex thread id, the rollout's id; the rollout is in the Codex home, with `cwd` the agent
  folder. The run's MCP servers come with `session/new`; with the default delivery Codex's own servers are turned off
  for the run through `CODEX_CONFIG`, and a server of its own named like one of the run's is refused before the
  launch (`GtLCodexTurnsOffItsOwnMcpDelivery`).
- Its modes are `read-only`, `workspace-write`, `agent-full-access` (and `agent`, auto review, which the workbench does
  not use); the reasoning effort is the configuration option `reasoning_effort`.
- MCP permission requests reach the client and are answered from the workbench.
- Without a trust entry, it ignores the folder's `.codex/config.toml` and `hooks.json`.

**GT and Pharo:**
- Gt4Llm-ACP has `GtLACPCodexClient` in the GT releases from v1.1.721, the default release tag; a release without it
  (the check is by class name) cannot run Codex through ACP.
- The workbench reads stored sessions only through gt4llm's session reading layer (`Gt4Llm-AgentSessions`), which a
  Glamorous Toolkit has from the release `GtLWorkbenchActivation class>>#requiredGtRelease` names: its stores
  (`GtLClaudeCodeSessionStore`, `GtLCodexSessionStore`) and its entry reader. An older GT has none of them, and the
  workbench's activation refuses there. The layer's lookups read a rollout's header themselves.
- `GtExternalProcessBuilder>>output` freezes the whole VM until the child closes its pipes, so short commands only.
- Zinc cannot download GitHub release assets (`ZnLineTooLong`), so curl.
- A snapshot brings back processes, cached directories and held objects: everything is reset at start
  (`GtLWorkbenchEnablement>>#resetAfterImageStart`). Saved worlds keep old elements, which is why the card rebinds on
  `GtLWorkbenchActivated`.
- GT's start does not rebuild `GtHome`, so the activation at start rebuilds the homes itself.
  `GtWorld requestAllInstancesHomeUpdate` rebuilds every open home, each in its own UI process.
- `GtHomeMultiCardSection>>#cards` drops cards that answer `isEmpty`. GT's `GtEmptyHomeCard` is deprecated (its
  `create` answered itself and looped), so an absent card answers an empty frame.
- GT builds each home section in a `BrAsyncWidget`, whose future runs in a worker that does not see a
  `DynamicVariable`.
- GT switches a loaded package with class-side `enable`/`disable`/`isEnabled` saved with the image, for example
  `GtAutomaticNetworkProxySetter`; Pharo runs the startup scripts of the preferences folder after the image's startup
  list.
- `FileReference>>delete` would rmdir a directory link, and `isDirectory` follows links: `GtLSafeDeletion` (Host), which the host's `deleteTree:` uses.
- An unhandled error in a forked process of a headless image can end it: every forked block is protected.
- A taken port must fail in the process that binds it (`GtLGuardedHttpServer`).
- PharoLink remote errors are notifications.
- Agent images may be v1.1.721.

**macOS:**
- Terminal.app opens a titled, coloured window through a script.
- APFS clones (`cp -c`) make installation copies cheap.
- `lsof` lists itself; it is no GT VM, so the image processes of an installation never count it
  (`GtLProcessService>>#imageProcessesNaming:`).
- Spotlight opens a freshly copied image file, so a process that holds the image open is no image process: only GT
  VMs of the installation count (`GtLProcessService>>#imageProcessesNaming:`).
- Spawned processes are reparented to launchd.
- Pids are reused, so an identity is pid plus start time.

**Linux** (on fakes only):
- A process's start time is field 22 of `/proc/<pid>/stat` (clock ticks since boot), its arguments `cmdline`, its open
  files `fd` and its working folder `cwd`.
- `bsdtar` unpacks a release zip and `cp --reflink=auto` copies an installation (a clone where the file system can).
- There is no default terminal: a profile names its terminal application.
- systemd may kill the processes of a user session that ends (`KillUserProcesses`).

## 9. Open points and known limits

- **Host.** macOS and Linux are built; Linux is tested on fakes only, and Windows refuses (section 4.16 lists what
  needs a real machine). `curl` and `git` are still POSIX commands, not host intents. Refusals are made at
  activation and when a plan is made, so plan previews show them; Refresh is still refused at admission, until its
  steps are actions.
- **Examples in an image whose own workbench is active.**
  `GtLWorkbenchOneWriterExamples>>#leaseIsRenewedInItsOwnProcessWhileTheMonitorDoesNotTick` fails when run from a
  start-up script in a workbench image started with its workbench enabled (seen in clones of two workbench images built on
  different days); it passes in the build and in the development copy. It is older than the Codex support.
- **The workbench folder (DEC-61):**
  - the Workbench folder… dropdown reads the state when it opens and after its own Enable or Switch, so it lags a
    scripted `enableIn:` or a toggle used while it is open;
  - a switch refuses while work sessions of the current folder live; there is no switch that leaves them running
    for a later workbench image of that folder;
  - the class-side `startUp:` itself has no example (it would reset the image's own workbench); its two steps
    (`resetAfterImageStart; activateAtImageStart`) run on an example enablement in
    `GtLWorkbenchRootChoiceExamples>>#anImageStartOnAnotherFolderStopsTheSavedWorkbench`;
  - a disk measurement the old workbench started before a switch (a detached `du`) may still write its `du.out` and
    `du.exit` into the old folder's `measurements/` after the switch.
- **Enablement:**
  - `isDisabling` is a flag, not a mutex: two `disable` calls at the same instant from two processes could both pass
    the check;
  - a toggle clicked during a disabling stays "Disabling the workbench…" until its next click, and a toggle reads the
    state once, so it lags a scripted `enable` or `disable`;
  - quitting during a background disabling does not release the lease at that quit (it goes stale);
  - "active" in the migration means the monitor runs or the lease is held: an older workbench image whose monitor stopped and
    whose lease was released becomes disabled at the load;
  - a workbench a script makes with `GtLWorkbench root:environment:` is not gated by the setting;
  - the enabled path of the class-side `startUp:` has no example: it would reset the image's own workbench.
- **Scripts:**
  - `lastAnswer` compares the transcript's times with the workbench image's clock in whole seconds: a prompt sent within the
    second its previous turn ended shows the old answer until the transcript catches up;
  - a done edit of a part also clears that part's refusals that name no subject;
  - a wait whose probes keep failing times out instead of answering a stale status;
  - `whenEnded:` never runs for an operation read back from the journal as run by another workbench image;
  - a script that sends `activate:` must send `deactivate:`, or the lease of that root goes stale at quit.
- **Skills:**
  - every title of `workbenchAgentSkillPages` gets the same workbench description; a page on another subject needs its
    own part in a profile;
  - two parts that give the same skill name, or two linked titles with the same file name, write the same files;
  - non-ASCII letters are dropped from a derived name, and a title without ASCII letters needs a `skillName`;
  - skill loading was checked against the documentation of Claude Code, not with a live run;
  - a skill file in a folder of any other agent (one the workbench does not own) is not written: it would put a
    `.gtl-workbench.json` manifest into that folder. Such an agent names the page in its `CLAUDE.md` instead.
- **Workbench tools.** The workbench agent has no MCP tool to answer permissions and questions.
- **Ports:**
  - a typed port equal to the workbench tools' port is not refused;
  - folders of earlier failed Creates stay;
  - after a workbench image restart, the claims of a running image read "reserved for a start".
- **ACP:**
  - tab states are prefix-matched strings, and a closed tab still reads "opened" in the state;
  - the tab reopen and the ACP replay are covered only by live checks;
  - inline sub-agent servers through ACP are not checked.
- **Resume:**
  - no "in use" note for a conversation;
  - setting copies aside also renames copies no work session owns;
  - the launch tool has no `keepsOriginalTranscript`;
  - gt4llm's transcript file filter is copied (`GtLClaudeFolder>>#isTranscriptFile:`), because the layer's store has no
    method for it to call.
- **Agent folder:**
  - views of a long-lived folder may lag until the next write;
  - an unreadable `settings.json` during a manifest step adopts no hooks;
  - the Chat composer still offers another MCP service when the image writes `.mcp.json` (refused when chosen);
  - client writers have no form fields;
  - a client key in `spec.profile` is not kept;
  - with the folder's `.mcp.json`, the image's MCP server is the agent image's alone: when the key is missing (the
    user removed it), a launch does not write it back but says the agent starts without it, and the row shows the
    Agent configuration problem until the agent image writes it again (the next start, or Refresh configuration);
  - a Codex folder whose run mode became ACP keeps its `.codex/config.toml` after Refresh configuration.
- **Agent image code:**
  - a load of the same code version from another workbench image is detected only by its digest;
  - the startup script labels every failure "Load the workbench code", a refusal of Keep its own code too; its message
    is the policy's refusal text.
- **Formats.** A migration tool (backups into one folder, restore) is designed, not built. A workbench image older than the
  format reset cannot read this root.
- **UI.** Pinned menus keep the item states they opened with. A view-only workbench image does not scan its catalog.
- **Other:** `${NAME:-default}` syntax; changing the language of a live ACP session for its next conversation; queuing
  several live ACP changes.
- **The Claude folder and the Claude settings written** (DEC-57):
  - one Claude folder per request and one default (`claudeFolder`); a list of folders to search or to choose from is
    not built;
  - `claudeFolder` is applied when a request gets its first Claude setup: a change of the setting does not reach a
    draft already open, and a `CLAUDE_CONFIG_DIR` added to the request's environment after that loses to the folder
    the setting put there;
  - `~` in the workbench setting `claudeFolder` is the workbench's agent home, also for a profile that sets its own
    HOME (the setting is applied before a request knows its profile's environment); a folder typed in a request uses
    the HOME of that request's agent;
  - a typed `~/.claude` cannot override a `CLAUDE_CONFIG_DIR` that the agent's environment sets (a profile's): the
    environment's folder is used, and the note under the editor says so; the note says "this profile sets" also when
    the variable comes from the workbench image's own environment;
  - the Setup view says which HOME `~` is for every folder shown as `~/…`, also when it is the agent home;
  - Log in sets the session's HOME and `CLAUDE_CONFIG_DIR`, but for Claude's default folder it does not unset a
    `CLAUDE_CONFIG_DIR` that the terminal's shell profile exports;
  - Bedrock whose region comes only from the Claude folder's `settings.json` passes the region check but writes no
    model ids of that region: Claude Code then uses its own defaults;
  - a work session whose Claude setup record has the type `plain` is unresolved and shows why;
  - the shared code that Claude and Codex use for their setup types says setup type, but the settings key is
    `claudeSignInTypes`, and None is recorded as the type `agentFolder`; the user-visible texts
    name Claude's types "Claude settings types", the Claude settings written for a session.
- **Chat:**
  - a whole turn within one second is not moved after its prompt when the turn before ends with the same text: the
    agent then shows working until its next hook record;
  - a run read back from `session.json` keeps only its latest event: when that is a start, it waits for a prompt only
    if it went on in its conversation after the agent was in another (`wentOnAt`) and it knows a turn end; any other
    start, such as a compact during a turn, shows working;
  - a refusal in a GT menu item's preview cannot be styled apart from a description (the preview drops text
    attributes);
  - a transcript file replaced by another with the same first 1024 bytes is not noticed as replaced (gt4llm's entry
    reader keeps that rule: `GtLJsonLinesReader class>>#firstBytesSize`).
- **Codex:**
  - Codex keeps its two sign-in types and the Codex home chosen per sign-in type; it is not yet aligned with the
    Claude model (one explicit folder the agent runs with, chosen apart from what the workbench writes for the
    session, and a workbench default for it);
  - no Bedrock sign-in type (a `GtLCodexSetup` subclass would add it); no workbench agent, no agent colour, no
    sub-agents for Codex;
  - in Terminal without hooks, permission prompts are not seen (a run that asks in its terminal stays working, as its
    turn has not ended), and the state is a few seconds late; with hooks, the first run stops until the user reviews them in `/hooks`;
  - the reasoning levels are the same list for every model: the levels a model supports
    (`supported_reasoning_levels` of `models_cache.json`) are not used yet, so the form offers a level a model may
    not support (what Codex then does was not checked);
  - Refresh configuration does not rewrite `.codex/config.toml`: it needs the run's servers, so it is written at the
    next launch;
  - glance question detection knows only Claude's question tool; a Codex title is its index name, else the first line of
    its first prompt, found within the rollout's first 1 MB;
  - skills in `.agents/skills` and continuing in a new folder were checked live only by the binary's paths and a resume
    with `-C`, not with a skill run;
  - through ACP the Codex settings view's Command line column still shows the Terminal flags.
- **The repository** (DEC-58):
  - no CI runs the repository's examples yet: gt4llm's job only triggers GT's, and GT does not load the workbench;
  - the registration does nothing when the image has the checkout's database (same uuid or name), also when it was
    loaded from another folder (an older copy of the pages): the pages then come from that folder, which its outcome
    and Facts view name;
  - with two clones or worktrees that hold the workbench package, the registration and the catalog take the first in
    Iceberg's registry;
  - an image whose default database still holds older pages with the same titles finds those by title too;
  - the README names the GT the workbench needs (the first whose gt4llm has `Gt4Llm-AgentSessions`,
    `GtLWorkbenchActivation class>>#requiredGtRelease`), not a GT that its baseline could enforce: the activation
    checks it instead, and refuses on an older GT; the release is named once gt4llm ships the layer.
- **Names:**
  - the run record key `claudeSettings` (`GtLAgentRun`) holds the settings of every agent; renaming it needs a format
    step;
- **An agent image that quits by itself without saving** (GT's Quit without saving, an agent's `snapshot: false
  andQuit: true`): the workbench is not involved, so its own work since the latest start stays only in its Epicea
  stores; no step records it for the next start, as Stop without saving and Kill do. The next start could keep it
  (`GtLUnsavedWork`) once it can tell whether that quit saved.
- **Moving code between images.** No code moves between images (DEC-62). The design that sent the workbench image's Epicea
  changes to agent images (at start, after a checkpoint, and while they ran) and gathered theirs back into the
  workbench image is archived outside this repository, with its code, as the starting point if it is needed again.
- **Agent kinds.** Other agents than Claude Code and Codex are not built; section 6 *Extension points* says what a new
  kind implements.

## 10. Design rules

Each rule was broken at least once while the workbench was built, and each is kept by the code and its examples.
A change that breaks a rule is a decision (`DECISIONS.md`) and changes the rule here.

1. **A spec, not a profile name.** A request and a profile give a spec, written at creation and read back, never looked
   up again. Strategies persist as data (type and parameters), never as code; a type an image lacks keeps its data and
   makes the row a descriptor problem.
2. **Identity by place.** A work session is its session folder. A name or id that does not match it, a duplicate id or a
   spec without its required strategies is a descriptor problem row, never a merge; a copy takes no process,
   conversation or agent folder from what it copied.
3. **One writer.** Only the workbench image that holds the root's lease writes under it; a second workbench image does not activate and
   names the holder. The lease is the write policy of the journals, and only its holder runs operations. Each file has one writer, a descriptor write merges per key, and readers keep the keys they do not
   know. An agent image writes only its own journal (`logs/agent-image-journal.jsonl`), its status and its logs in its
   session folder, never a journal of the workbench image.
4. **Gates from one registry.** Each operation kind is registered once (a pragma method) with its planner, so a kind a
   client loads later is offered too. The planners, the queue, toolbar, menus, gates and MCP tools read that registry,
   and an action shows the refusal the queue would give, naming what is needed.
5. **Plan outside, change nothing; run once.** A planner makes the plan from facts and changes nothing; a plan that
   cannot be made fails its operation, never the caller. A previewed plan is the operation that is submitted. The plan
   id is the idempotency key: a second submit, also after a restart, is refused "already submitted".
6. **Fresh precondition before acting.** Gates offer actions from cached facts. An operation that spawns, destroys or
   replaces checks its precondition from fresh state in its first step: no live image before a start; no live image, run
   or unsaved work before a delete. Each step's check runs on fresh facts, on the read-only host.
7. **Operations own their processes.** Every child process an operation starts belongs to it until handed over (the
   image process, a started run), as a process tree whose identity (pid and start time) is in the step's undo; on
   failure or cancel each tree gets TERM at once, then KILL, by identity. Cancel wins and is idempotent; an operation
   whose process was terminated ends abandoned; an agent's environment file lives only as long as its launch.
8. **One image per installation.** Only one image process runs from an installation. Whether an image runs from it is
   one query (lock, open files, command line); which image is mine is another, and destroying actions act only on mine.
9. **Outcomes in the core.** A run is pending until its launch mode answers an outcome, which the core records once; the
   first end wins. The current conversation is the last one with a started run.
10. **Identity, not pids.** A process is known by its pid and start time, so a reused pid is not alive. The start
   time is read with the dates of the C locale, so an identity reads the same whatever locale an image runs in. A signal to a tree
   goes to each member by identity, and to none when the root is no longer the process its identity names. Liveness is
   alive, gone or unknown, and only gone ends a run. An operation runs elsewhere only while the image of its started
   line holds the lease; while the lease is not known, a line without an end refuses the plans of its target.
11. **Threading and priorities.** Only the monitor probes; views, gates, validation and MCP tools read cached facts.
   Background work runs below MCP requests and the UI (operations at the background priority, 20 by default), and
   blocking OS calls run only in steps and in the monitor. The monitor terminates its probes once each, through the
   guard and outside its own lock, which a probe's unwinding takes (`GtLWorkbenchResilienceExamples>>#aStoppedMonitorLeavesNoWorkSessionLockHeld`). Facts are lazy and memoised, and never read under a lock.
   The lease is a fact the monitor notes, never an OS call in the runner's mutex or in a view; the runner's mutex is
   taken last.
12. **Shared state is locked.** Shared mutable state is locked, and each lock is named: admission and capacity (the
   runner's lock, taken last; an admission rolls back before the started line and finishes after it), port
   reservation, a work session's files, the root's lease, one image per installation, one download or install at a time.
13. **Persist before you forget.** The workbench image is never saved, so everything it needs after a restart is a file. An
   agent image is saved at Stop when it can; the processes its start forks end when the VM session changes. A hook
   record is applied, persisted, then deleted. The journal is the required record of operations: the runner's ledger
   and each target's epoch are restored from it.
14. **Guards, then a commit point.** Every step is a guard, a commit point or lossy, or states its intent. An
   operation that fails or is cancelled undoes its own steps that are not committed; after the commit point a cancel
   undoes nothing before it, and an operation that did not end done offers its repairs (DEC-66). Delete first moves the
   folder to the trash, links are removed as links, and a failed recovery is recorded.
15. **Shared artefacts are immutable.** Downloads, exports and the ACP adapter are keyed by version or digest, written
   under a temporary name, verified, then renamed, one at a time per key. An install is complete only with its marker; a
   stale lock is one whose owner is dead.
16. **Strategies and seams.** Strategies are per profile and persisted; seams are the outside world, injected per
   workbench and faked in examples. The core does not ask objects for their kind, and fakes model the OS contract, not
   the built-in layout.
17. **Waits use real time and settings.** Waits use real time, with timeouts from settings or parameters, never
   hard-coded ones, and end early with the reason when their operation failed or the image process died. The end
   hook's wait for the next probe is the setting `endHookTimeout`.
18. **Examples name what they check.** Every example checks one behaviour at the level the user sees, and its selector
   or comment says what it shows. Proven means that the example ran and passed.
19. **One path per action.** The UI, the Start card, the MCP tools, the quit policy and image start call the same model
   object for an action: one activation, one admission, one Stop all.
20. **Only literals cross the channel.** The workbench image sends the agent image code with literal arguments only. A failure
   in the agent image is a failed result with the image's message, never a debugger in the workbench image. The answers
   are plain values.
21. **The plan shown is the plan run.** An operation's steps are planned once, shown, then submitted as that object;
   the plan's digest is what a person confirms. A step never does less than its plan said, and a plan shown before
   another operation ran, or one whose facts changed, is refused as stale.
22. **Confirmation is decided by the plan.** A plan with a lossy step, or a destructive plan (a Delete), waits for the
   user's Run. An entry
   point without a person (MCP tools, scripts at start) refuses such a plan and answers what it would lose. A script
   that calls an operation (`delete`, `submitOperation:`) is the person and runs the plan; one that must not lose work
   uses `deleteUnlessItLosesWork` or `submitWithoutConfirmation:`.
23. **Readers never lose state.** A row whose descriptor turns unreadable keeps its last state and shows the problem;
   nothing writes over a file it could not read; a torn last line of a log is one problem line.
24. **What happened is answered by objects.** Operations, plans, steps and traces are objects to inspect, and the
   journal and the Beacon files are read back into them. A step records
   its commands (variable names only, never values), files, waits and remote calls (without their string literals and comments); an operation leaves journal lines
   with its id, writer and requester, also for a deleted work session: its plan's request keeps the work session's
   name. An operation's outcome is done, failed, cancelled, refused, abandoned or interrupted.
25. **Views tell the truth, live.** Every view states its question and answers it. Tabs are always present, with an
   empty state; views follow the model live, and UI is checked as GT hosts it.
26. **Comments say what the code does.** Class comments state the responsibility and intent in a few sentences, without
   history or review references; a method comment states a hidden assumption only.
27. **Self-contained agent-image packages.** Everything the methods of the agent-image package send or name is in it or in
   Host and Operations, so an agent image runs without the other workbench packages; Operations-Beacon, loaded when the
   image has GT's Beacon (every class its definitions name), needs only Host and Operations, and nothing of the other
   three names it (an agent image may keep its own
   code, at code version 5 or above). Host and Operations name no class of gt4llm.
