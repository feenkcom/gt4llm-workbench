# Agent Workbench: the plan of the current application

This plan is the map of the Agent Workbench as it is now: what it is for, its main concepts and how they relate, how
it is built, the rules that span several classes, where it can be extended, and what is known to be missing. It
describes the code of 2026-12-30: 665 classes and two traits in the six packages of the group `Core`, 251 classes in
the examples packages of the `Core` packages with 2092 examples, 11 of them live (`<noTest>`), all green; the optional
`Gt4Llm-Workbench-Requirements` has 7 classes, and its examples package (3 classes, 15 examples) is in the group
`Examples` too, so loading that group loads it. The counts include each package's manifest class.

The details live where they are kept true by the code: the **class comments** (each main class says its
responsibility and the rules a caller relies on, with links to the examples that show them) and the **Lepiter pages**
of the database `lepiter/` (for users: "Agent Workbench: architecture", the reference pages, the scripting page, the
skill page and the two operations pages). This plan names them instead of repeating them. The reasons are in
[`DECISIONS.md`](DECISIONS.md) (ids `DEC-n`), how to work on the code in [`HOW-TO-WORK.md`](HOW-TO-WORK.md), what was
asked for in [`PROMPT.md`](PROMPT.md).

## Contents

1. [Purpose and scope](#1-purpose-and-scope)
2. [Concept map](#2-concept-map)
3. [Architecture](#3-architecture)
4. [Rules and invariants](#4-rules-and-invariants)
5. [Extension points](#5-extension-points)
6. [Known constraints and upstream facts](#6-known-constraints-and-upstream-facts)
7. [Open points and known limits](#7-open-points-and-known-limits)

---

## 1. Purpose and scope

**What it is.** A Glamorous Toolkit (GT) tool for working on several tasks in parallel. Each task gets a *work
session*: its own GT image (the *agent image*) and its own coding agent (Claude Code or Codex), connected to that image
through the image's MCP server. One *workbench image* creates, watches, stops, resumes and deletes the work sessions,
and shows live what each one does: its state, its current work, the context it uses, its tool calls and its
conversation. The user stays in control at all times.

**Who uses it.**
- A GT developer, from the workbench image's UI: the Work sessions card in GT's Start section, the Workbench tool and
  the work session tool (page "Agent Workbench: enabling, UI, extensions and testing (reference)").
- A script in the workbench image, through the object API: `GtLWorkbenchActivation workbench`, `GtLWorkSessionRequest`,
  `GtLWorkSession` (page "Agent Workbench: scripting"). A client can build its own New session UI on that API.
- The workbench agent, the workbench image's own agent, through the workbench MCP tools and the skill page "Agent
  Workbench: controlling work sessions (skill)", only when the user asks for it.
- A client package that extends it (section 5).

**What it supports.** Agent images from a GT release, a new local build, a copy of an installation, or an existing
installation used in place. Claude Code and Codex, each in a Terminal window or through ACP inside the agent image, or
no agent (worker images): the agent and where it runs are two choices (DEC-50); a profile names the agent, not where
it runs, which the workbench setting Preferred run mode chooses, Terminal by default (DEC-101). Claude Code runs with one explicit
Claude folder, and the workbench writes Claude settings for a session only when chosen (DEC-57); Codex has its sign-in
types (DEC-52). A GT window, no window yet, or a headless image. Agent image code: Take the workbench image's code,
Take it if newer, or Keep its own code. The *code version* is the number of the image-side protocol of the agent-image
packages (`GtLAgentImageStartup class>>#codeVersion`), raised when what the workbench image relies on in an agent
image changes; Keep its own code needs code version 7 or later (DEC-28).

**What it is not.**
- It never saves the workbench image and never changes global settings (DEC-07). Outside its root it changes only
  the trust entry of its own agent folders (Claude's `.claude.json`, a table of the Codex home's `config.toml`).
- It moves no code between images: each image commits and pushes from its own repositories, and its own Epicea work
  stays in it (DEC-62).
- It is not the usual way to create subagents: workers in their own images are for when the user asks for them.
- It does not hard-code one agent (`GtLAgentKind`, DEC-33).
- It runs on macOS and Linux through one host seam; on Windows it refuses to enable, with the reason (DEC-73).

**Off by default.** Loading the code activates nothing. A setting saved with the image, off by default
(`GtLWorkbenchEnablement`, DEC-43), enables the workbench; until then it shows no card, runs nothing at image start,
writes no file and starts no process. The root folder is `~/gt/workbench` unless the image chose another
(`GtLWorkbenchActivation class>>#enableIn:`) or `GTL_WORKBENCH_ROOT` names one (`GtLWorkbenchRootChoice`, DEC-61).
Every format is at version 1 until the first release, and a root of an earlier version is not read: start from a new
root folder (DEC-81).

## 2. Concept map

Each concept is one class or a small family; its class comment holds the details, and its views answer the questions
a person asks of it.

**The operation core** (`Gt4Llm-Operations`; pages "Agent Workbench: operations, a first plan" and "Agent Workbench:
operations on images").

| Concept | Class | What it is | Relates to |
|---|---|---|---|
| Operation environment | `GtLOperationEnvironment` | What the operations of one image share: host, ids, clock, condition poller, runner, scheduler, planners, targets, the lease reading | holds one runner and the targets |
| Target | `GtLOperationTarget` | What operations act on and are admitted per: an id, a journal, a fact source and an epoch (the count of operations admitted or ended on it; a plan of an older epoch is stale) | a work session's is `GtLWorkSessionOperationTarget`, an image's `GtLImageOperationTarget` |
| Planner | `GtLPlanner` | Turns a request of one operation kind into a plan from the facts it reads; changes nothing | reads `GtLPlanFacts` from the target's `GtLFactSource` |
| Plan | `GtLPlan` | Data: a target, a kind, a basis (the facts read) and plan steps, each an action and its role | shown before it runs; its digest is what a person confirms |
| Step | `GtLPlanStep`, `GtLStepRun`, `GtLStepContext` | One step of a plan: an action and its role (change, guard, commit point, best effort); the step as its events tell it, live or read back; what the action works with while it runs | its undo is journaled before it runs |
| Action | `GtLAction` | A typed record that checks (`GtLCheckResult`), undoes and performs one step through a step context (`GtLStepContext`) | an unknown type reads back as `GtLUnresolvedAction` and never runs |
| Runner and admission | `GtLOperationRunner`, `GtLOperationAdmission` | The one runner of an image; its admission asks its rules in one named order | refuses with the rule's name |
| Operation | `GtLOperation` | One run of a plan: its events are its truth; its step runs (`GtLStepRun`), pending undo (`GtLPendingUndo`), owned processes (`GtLOwnedProcesses`) and outcome (`GtLOperationOutcome`) are read from them | its end is one GT promise (`GtLOperation>>#whenEnded:`); a work session operation (`GtLWorkSessionOperation`) is an operation of the core on a work session's target |
| Journal | `GtLJournal` | The append-only record of a target's operations, rotated and read tolerantly (`GtLJournalReading`, `GtLJournalRotation`) | only the lease holder writes it |
| Scheduler | `GtLOperationScheduler` | Where admitted operations and background work run: inline or each in a process (`GtLForkingScheduler`) | one per environment |
| Typed record | `GtLTypedRecord`, `GtLRecordTypes` | Anything persisted as a type and parameters, never a class name | an unread type stays verbatim (`GtLUnresolvedRecord`) |
| Location | `GtLLocation` | A place on a host as records hold it: a root name and a relative path | resolved by the environment |

**The host** (`Gt4Llm-Host`).

| Concept | Class | What it is | Relates to |
|---|---|---|---|
| Host | `GtLHost` | The operating system as both images use it, one object per system (`GtLMacHost`, `GtLLinuxHost`, `GtLWindowsHost`); a system it has not built refuses each intent with the capability it lacks | its services (`GtLHostService`): files, processes, shell, layout, account |
| Process identity | `GtLProcessIdentity` | A process as its pid and start time | every signal goes through it |
| File format | `GtLFileFormat`, `GtLJsonFile` | The version, kind and newer-file policy of one JSON file; `GtLCanonicalJson` is its one text | declared with `<gtLJsonFormat:>` |
| Step trace | `GtLStepTrace` | What a step asked of the host: commands, files, waits, remote calls | kept with the step's record |

**Images and installations** (`Gt4Llm-Operations-Images`).

| Concept | Class | What it is | Relates to |
|---|---|---|---|
| Image controller | `GtLImageController` | One image that is a process of its host: start, identity, installation lock, ends | the image actions (`GtLImageAction`) act on it; a work session's is `GtLWorkSessionImageController` |
| Installation lock | `GtLInstallationLock` | One image process per installation | taken by the start, released at the exit |
| Folder marker | `GtLFolderMarker` | The file in a folder an action of the marker rule made: who made it and in what state | `GtLMarkedFolderAction` and its subclasses |
| Download, unpack, copy, trash | `GtLDownloadAction`, `GtLUnpackAction`, `GtLCopyTreeAction`, `GtLMoveToTrashAction` | The installation actions the workbench installs with | shared artefacts are made once (`GtLMakeOnce`) |

**The workbench** (`Gt4Llm-Workbench`, `Gt4Llm-Workbench-AgentImage`; pages "Agent Workbench: architecture" and
"Agent Workbench: workbench, work sessions and operations (reference)").

| Concept | Class | What it is | Relates to |
|---|---|---|---|
| Workbench | `GtLWorkbench` | The root object and the API: one root folder, its settings, profiles, work sessions and monitor; every change is an operation | its outside world is `GtLWorkbenchSystem` |
| Layout and root | `GtLWorkbenchLayout`, `GtLWorkbenchRootChoice` | The folders under a root; what decides the image's root | section 3.3 |
| Lease | `GtLWorkbenchLease` | `lease.lock`: one workbench image may write a root; each uninterrupted holding is a lease tenure, and a plan of an earlier tenure is stale | the write policy of its journals |
| Enablement and activation | `GtLWorkbenchEnablement`, `GtLWorkbenchActivation` | Whether the workbench is active in this image; what starts and stops it with the image | the one entry gate of scripts |
| Settings | `GtLWorkbenchSettings`, `GtLWorkbenchSettingsFile` | The user's choices in `settings.json`, each a `GtLWorkbenchSetting` with a type | a change is an operation |
| Work session | `GtLWorkSession` | One task: its folder is its identity; its parts are its descriptor file, image controller, agent, chat and submissions (`GtLWorkSessionSubmissions`) | one row of the list |
| Profile, request, spec | `GtLWorkbenchProfile`, `GtLWorkSessionRequest`, `GtLWorkSessionSpec` | A template; what the user asks for, edited part by part; what a work session is made of, frozen at Create but for where its agent runs (DEC-98) | the spec is saved in `session.json` (`GtLWorkSessionDescriptor`) |
| Operation kind | `GtLOperationKind` | What can be asked of a work session or the workbench: key, label, description, menu group, header button, gate, planner | the registry every caller reads |
| Work session operation | `GtLWorkSessionOperation` | An operation of a work session, with its menu, gate and views | planned by a `GtLWorkSessionPlanner` |
| Menu item, preview, Help | `GtLWorkSessionMenuItem`, `GtLWorkSessionActionPlanElement`, `GtLOperationHelp` | One kind offered in the Lifecycle or Actions menu or as a header button, with the one plan it would run; its short preview; the explanation of that plan | the kind's group decides the menu |
| Work session button | `GtLWorldMarking` | The button at the right end of an agent image's world toolbar: the work session's title in its marker colour, opening what the image knows of it | a world action of `GtWorldElement` |
| Probe and monitor | `GtLWorkSessionProbe`, `GtLWorkbenchMonitor` | One immutable probe of a work session; the only background worker, which probes | views and gates read the latest probe |
| Image source | `GtLImageSource` | Where an agent image comes from; adds its provisioning to Create as typed actions | release, local build, copy, existing installation |
| Release choice | `GtLReleaseChoice` | Which GT release a release source downloads; resolved to a tag in the spec of Create | its kinds, each a class (`GtLReleaseChoice class>>#kinds`): the latest, the workbench image's, a fixed tag, the workbench setting's |
| Agent kind and run mode | `GtLAgentKind`, `GtLAgentRunMode` | Which agent runs (`GtLClaudeCodeAgentKind`, `GtLCodexAgentKind`) and where (Terminal, ACP, detached); the run mode is chosen at each start and kept, with the records of the run modes used (`GtLAgentSpec>>#keptRunModes`, DEC-98, DEC-100) | settings per kind (`GtLAgentSettings`) and setup types (`GtLClaudeSetup`, `GtLCodexSetup`) |
| Conversation, run, turn | `GtLAgentConversation`, `GtLAgentRun`, `GtLSessionChatTurn` | One agent conversation; one launch for it; one turn of its chat, gt4llm's, which every view reads with the run (`GtLWorkSessionChatRun`, DEC-95) | read from the transcript through gt4llm's session layer |
| Activity | `GtLAgentActivity` | The facts of a conversation's records: title, tokens, context size, running tool, first prompt, counts; no turn | built by `GtLAgentActivityBuilder` from the transcript's batches |
| Memory | `GtLClaudeMemory`, `GtLMemoryFolder` | Claude Code's memory for the runs of a work session: Claude's default (the agent folder's project folder in the Claude folder), a shared memory folder or off, chosen per work session and applied from its next run (DEC-104); a shared memory folder and the work sessions that use it (DEC-105) | a Claude Code setting (`GtLClaudeCodeSettings>>#memory`); the setting Claude Code memory of new work sessions fills a request (DEC-106); Codex keeps memories per Codex home (`GtLCodexSettings>>#memories`, DEC-107) |
| Agent folder | `GtLAgentFolder` | The agent's working directory, written key by key with ownership records; it holds one folder configuration (`GtLAgentSpec>>#folderConfigurationDigest`, DEC-108), while each work session's run choices differ | rendered by the workbench image (`GtLRenderedAgentConfiguration`), written by the agent image |
| Agent folder policy | `GtLAgentFolderPolicy` | Which folder the agent starts in: a new folder of its own, one inside the work session, a shared agent folder under `agents-shared/` (`GtLSharedAgentFolderPolicy`, DEC-109) or an existing folder; a shared or existing one is written once and again by Refresh configuration (DEC-110) | the setting Default shared agent folder is a new request's folder while it fits (DEC-109) |
| Agent image startup | `GtLAgentImageStartup` | The startup operation inside an agent image: its steps (`GtLStartupAction`), its status and pulse | started by `startup.st` |
| Control channel | `GtLControlChannel` | PharoLink to a running agent image, verified to reach that image | only literals cross it (`GtLRemoteSource`) |
| Code policy and image contract | `GtLCodePolicy`, `GtLImageContract` | How the workbench code reaches an agent image; the versions of the files each image writes for the other | code version `GtLAgentImageStartup class>>#codeVersion` |
| Workbench MCP tools and agent | `GtLWorkbenchMcpTool`, `GtLWorkbenchAgent` | The tools the workbench agent controls the workbench with; that agent's folder | its skill comes from a Lepiter page (`GtLLepiterSkillPart`) |

## 3. Architecture

### 3.1 Packages

| Package | Runs in | Holds |
|---|---|---|
| `Gt4Llm-Host` | both images | the host and its services, commands, files and formats, process identity, step traces |
| `Gt4Llm-Operations` | both images | the operation core and the typed records |
| `Gt4Llm-Operations-Beacon` | both images, when GT's Beacon is there | Beacon signals of operations and host calls, their log file and reader |
| `Gt4Llm-Operations-Images` | the workbench image | the image actions, the image controller, the installation actions |
| `Gt4Llm-Workbench-AgentImage` | both images | the descriptor and spec, the strategies, the session files and the image contract, the startup, the agent-folder writers, the ACP session driver |
| `Gt4Llm-Workbench` | the workbench image | the workbench, work sessions and their operations, the monitor, agents and run modes, image sources, UI, MCP tools |
| `Gt4Llm-Workbench-ExampleClient` | an agent image whose spec names it | the example client's startup step and configuration writer |
| `Gt4Llm-Workbench-Requirements` | optional | the requirements coverage (HOW-TO-WORK §13) |
| `<package>-Examples` | the workbench image, group `Examples` | the examples of each package, with its fakes and fixtures (tag `Support`) |

**Dependencies, without a cycle:** Operations needs Host; Operations-Beacon, Operations-Images and the agent-image
package need Host and Operations; the workbench needs all of them. Host, Operations and Operations-Images are generic:
they name nothing of gt4llm or of a package above them, so a launcher of GT images loads them alone
(`GtLLauncherExamples`). The examples packages follow the same order, and no other package names a class of an examples
package (`GtLWorkbenchRepositoryExamples>>#examplesAreInTheirOwnPackages`).

**The repository** gt4llm-workbench holds the packages, `doc/` and `lepiter/` (DEC-58). `BaselineOfGt4LlmWorkbench`
is the one list of the packages (`GtLWorkbenchPackages` reads it); its groups are `Core`, `Examples`, `ExampleClient`
and `default`. It names no baseline of GT or gt4llm, so loading it never fetches their code; the workbench needs a GT
whose gt4llm has `Gt4Llm-AgentSessions` and `Gt4Llm-AgentSessions-UI` with the shared chat of
`GtLWorkbenchActivation>>#sessionLayerProtocol` (README *Requirements*; `GtLWorkbenchActivation class>>#requiredGtRelease`):
`Gt4Llm-Workbench` cannot load without `Gt4Llm-AgentSessions-UI`, and on a gt4llm whose chat lacks part of that list
the activation refuses, naming the first method missing. The Lepiter database is registered explicitly
(`GtLWorkbenchLepiterRegistration current register`).

### 3.2 The two images

```
workbench image (Core: Host, Operations, -Beacon, -Images, -AgentImage, Workbench)
 ├─ GtLWorkbench ── GtLWorkSession* ── GtLWorkSessionImageController ── PharoLink channel ──────────┐
 │                └─ monitor (probes, hook records, transcripts)                                   │
 ├─ workbench MCP tools ◀── workbench agent                                                         │
 └─ UI: Start card, Workbench tool, work session tool                                              ▼
agent image (the workbench image's code or its own)                       agent (Claude Code or Codex)
 ├─ GtLAgentImageStartup (startup.st): MCP server, PharoLink server, world marks ◀── MCP ── Terminal / ACP tab
 ├─ writes the agent folder from agent-configuration.json
 └─ writes startup-status.json, pulse.json, its own journal and logs; reads session.json
```

- The workbench image spawns each agent image with `startup.st` and talks to it only through the control channel
  (DEC-02, DEC-03). The agent talks to its image through the image's MCP server (DEC-04), and to the workbench image
  only through hook records in `registry/` (DEC-06) and its transcript (DEC-05).
- An agent image loads the agent-image packages (Host, Operations, the agent-image package, and Operations-Beacon when
  it has Beacon) and the client packages its spec names, never `Gt4Llm-Workbench` (DEC-11, DEC-69). It may be an older
  GT release (from v1.1.721, `GtLReleaseImageSource class>>#oldestSupportedTag`). Which release a new one downloads is
  a rule of its image source (`GtLReleaseChoice`): the latest release, the workbench image's or a fixed tag; the
  built-in profiles follow the setting GT release of new agent images, by default the latest (DEC-96).
- Several workbenches can live in one image; the image's own is made by its enablement and reached through
  `GtLWorkbenchActivation workbench`; a script builds another with `GtLWorkbench root:system:` (page "Agent Workbench:
  scripting").

### 3.3 The files the images exchange

Under the root (`GtLWorkbenchLayout`; its Folders view lists them):

| Path | Content | Writer |
|---|---|---|
| `lease.lock` | the lease (`GtLWorkbenchLease`) | the workbench image |
| `settings.json`, `categories.json` | settings, session groups | lease holder |
| `journal.jsonl`, `journal.1.jsonl` | the workbench target's journal | lease holder |
| `creating/` | a session folder while Create writes its `session.json`, renamed into `sessions/` then; the undo of a cut Create removes it | workbench image |
| `sessions/<folder>/` | one work session (below) | workbench image; the agent image its own files |
| `agents/<folder>/` | agent folders the workbench made | the agent image writes the configuration; the workbench image the manifest, the trust and what a launch writes |
| `agents-shared/<name>/` | shared agent folders (`GtLSharedAgentFolderPolicy`), made by the first start that uses one, never deleted | as `agents/` |
| `downloads/`, `exports/<digest>/` | releases, installers, ACP adapters; the code an agent image loads | made once |
| `registry/` | hook records | the agent's hooks |
| `memories/<name>/` | shared memory folders of Claude Code (`GtLMemoryFolder`), made by the first launch that uses one, never deleted | Claude Code; the workbench image makes the folder |
| `measurements/`, `trash/`, `logs/` | disk measurements, folders being deleted, Beacon files (never deleted) | workbench image |

In a session folder (each format's kind and version: the Formats view of `GtLFileFormat`):

| File | Written by | Read by |
|---|---|---|
| `session.json` (`GtLWorkSessionDescriptor`) | workbench image | both |
| `startup.st` (`GtLStartupScript`) | workbench image | the agent image's VM |
| `agent-configuration.json` (`GtLRenderedAgentConfiguration`) | workbench image | agent image |
| `startup-status.json`, `pulse.json`, `interrupt-report.json` | agent image | workbench image |
| `interrupt-request.json`, `changes/sent.json` | workbench image | agent image |
| `changes/reports/…`, `changes/baselines/…` | agent image | workbench image |
| `journal.jsonl` | workbench image (lease holder) | workbench image |
| `logs/agent-image-journal.jsonl`, `logs/…` | agent image | both |
| `image/` | the image source | the agent image's VM |

The versions both sides rely on are the image contract (`GtLImageContract class>>#parts`, DEC-35); the agent image's
code version is `GtLAgentImageStartup class>>#codeVersion` (HOW-TO-WORK §7.4).

### 3.4 Activation and the root

`GtLWorkbenchActivation` is the utility: `enable`, `enableIn:`, `disable`, `root`; its Coder has the toggle and the
Workbench folder… dropdown. While enabled it is a startup handler: at image start it resets what the snapshot brought
back and activates the image's workbench, which takes the lease, sweeps the trash, reads the work sessions and starts
the monitor (`GtLWorkbench>>#activate`). At quit the quit policy applies; running work sessions keep running and are
adopted at the next start (DEC-37). Disabled means no handler, no card and an entry gate that answers nil
(`GtLWorkbenchEnablement>>#activatedWorkbench`). A workbench image is never loaded over while it runs its workbench:
build a new one (`doc/tools/build-workbench-image.st`) or disable, load and enable (README).

### 3.5 How it is tested

There is no Claude, no Codex and no image on CI (DEC-29). The examples run the real code against fakes of the outside
world: `GtLFakeHost` (macOS, Linux and Windows on a memory file system), the workbench's `GtLWorkbenchSystem` of fakes
(processes, channels, ports, clock, poller), and the agent image's `GtLFakeAgentImageEnvironment`. The invariant
checker (`GtLInvariantChecker`) runs seeded random sequences of plans, failures, restarts and lease moves against the
core's invariants. Guard examples pin the architecture (the rules of section 4 name them); the page examples run the
pages' snippets (`GtLWorkbenchScriptingExamples`), and
`GtLWorkbenchRepositoryExamples>>#workbenchPagesNestEachSectionUnderItsHeading` keeps every page in fine-grained
snippets, each section nested under its heading (DEC-93). The view check opens every view on the objects the examples answer
(`GtLViewCheckExamples>>#checkEveryView`); it takes about a minute, so it is a development check run with
`doc/tools/viewcheck.st` after a change of a view, a fixture or an object with views, not an example of the full run. Live checks (`<noTest>`) start real images and agents on a throw-away root. The
run tools are in `doc/tools/` (HOW-TO-WORK §6).

## 4. Rules and invariants

Each rule spans several classes, so no single class comment holds it. Each is stated once here, with where the code
holds it and an example that shows it. Rules 1 to 27 are the design rules the requirements name (`rule-N` in
`requirements.ston`); a change that breaks a rule is a decision (`DECISIONS.md`) and changes the rule here.

1. **A spec, not a profile name.** A request and a profile give a spec, written at Create and read back, never looked
   up again; it names no profile (DEC-103), and the run mode is the one part a start changes (DEC-98). Strategies
   persist as data (a type and parameters), and a type an image lacks keeps its data and makes the row a descriptor
   problem. Held in `GtLWorkSessionSpec`, `GtLTypedRecord`, `GtLRecordTypes`. Shown by
   `GtLAgentImagePackageExamples>>#specRoundTripKeepsClientStep`,
   `GtLWorkbenchRunModeExamples>>#theSpecRecordsNoProfile`.
2. **Identity by place.** A work session is its session folder; a name or id that does not match it, a duplicate id or
   a spec without its required strategies is a descriptor problem row, never a merge; a copy takes no process,
   conversation or agent folder from what it copied. Work session ids are fixed when the request is made (DEC-86).
   Held in `GtLWorkSessionCatalog`, `GtLWorkSessionDescriptor`. Shown by
   `GtLWorkbenchBridgeExamples>>#aWorkSessionsTargetHasItsIdFromCreateToDelete`.
3. **One writer.** Only the workbench image that holds the root's lease writes under it and runs operations; the lease
   is the write policy of the journals; a second workbench image does not activate and names the holder; a workbench
   that never asked for the lease (a script, an example) writes only while no live image holds it. An agent image writes
   only its own files in its session folder. A lease noted as lost stops this image's operations at once, without undo.
   Held in `GtLWorkbenchLease>>#allowsWriting`, `GtLOperationEnvironment>>#holdsLease`,
   `GtLOperationEnvironment>>#noteLease:`, `GtLOperationAdmission>>#leaseRefusalOf:`, `GtLJournal>>#writePolicy:`,
   `GtLWorkbench>>#mayWrite` (the query of the workbench). Shown by
   `GtLOperationLeaseExamples>>#aLineRefusedByTheLeaseStopsEveryOperationOfTheImage` and
   `GtLWorkbenchOneWriterExamples>>#aWriteWithoutTheLeaseFailsAStepAndIsSkippedOutsideOne`.
4. **Gates from one registry.** Each operation kind is registered once (`<gtLWorkbenchOperationKind: n>`) with its
   planner, label, description and menu group, so a kind a client loads later is offered too; the menus, header
   buttons, previews, Help, gates, submissions and MCP tools read that registry, and an action shows the refusal the
   submission would give. The kind's group decides its menu, a header button is an item of the same kind with the
   label of that menu's item, and a menu item keeps its plan while it is current, so the plan it shows is the plan it
   runs, and plans again once that plan was submitted or is stale (DEC-91). Held in `GtLOperationKind`,
   `GtLWorkSessionMenuItem class>>#menuGroups`, `GtLWorkSessionMenuItem>>#plan`,
   `GtLWorkSessionOperation>>#kindStateRefusalIn:`. Shown by
   `GtLWorkSessionStatusExamples>>#readOnlyWorkbenchImageShowsEveryActionRefusedWithTheLeaseReason` and
   `GtLWorkbenchActionsExamples>>#everyHeaderButtonIsAnItemOfOneMenuWithTheSameLabel`.
5. **Plan outside, change nothing; run once.** A planner makes the plan from facts and changes nothing; a plan that
   cannot be made fails its operation, never the caller; the plan id is the idempotency key, so a second submit, also
   after a restart, is refused "already submitted" (DEC-68). Held in `GtLPlanner>>#planFor:on:`,
   `GtLOperationAdmission`. Shown by `GtLWorkbenchAgentImageSourceExamples>>#copyProblemsBeforeCreate`.
6. **Fresh precondition before acting.** Gates offer actions from cached facts; an operation that spawns, destroys or
   replaces checks its precondition from fresh state in its first step (no live image before a start; no live image,
   run or unsaved work before a delete), and each step's check runs on fresh facts on the read-only host. Held in the
   checks of the actions (`GtLCheckNoLiveImageAction`, `GtLWorkSessionDeletion>>#checkGuardsShowing:step:`,
   `GtLImageSource>>#freshProblemsFor:`). Shown by `GtLOperationRunnerExamples>>#aStepRunChecksItsStepAgainNow`.
7. **Operations own their processes.** Every process an operation starts belongs to it until handed over, as a tree
   whose identity is in the step's undo; on a failure or a cancel each tree gets TERM at once, then KILL, by identity;
   a cancel wins and is idempotent; an operation whose process was terminated ends abandoned; the files a long command
   leaves (its process, exit-code and part files) are deleted by its step or its undo. Held in `GtLOwnedProcesses`,
   `GtLStepContext>>#own:leaving:`, `GtLOperation>>#cancel`, `GtLDownloadAction>>#deletePartsLeftOf:in:`. Shown by
   `GtLOperationCancelExamples>>#aCancelStopsTheWholeTreeAndKillsAChildThatIgnoresTerm` and
   `GtLWorkbenchDownloadExamples>>#aCancelledDownloadLeavesNoPartFile`.
8. **One image per installation.** Only one image process runs from an installation; whether an image runs from it
   is one query (lock, open files, command line), which image is mine another, and destroying actions act only on
   mine. Held in `GtLInstallationLock`, `GtLImageController>>#checkNoLiveImage`, `GtLStartImageAction>>#performIn:`.
   Shown by `GtLWorkbenchOperationExamples>>#twoWorkSessionsOnOneInstallationNeverRunTwoImages`.
9. **Outcomes in the core.** A run is pending until its run mode answers an outcome, which the core records once; the
   first end wins; an operation's end is one GT promise, settled once (DEC-83). Held in `GtLOperation>>#whenEnded:`,
   `GtLOperationOutcome`. Shown by `GtLWorkbenchJournalExamples>>#anOperationCutByAQuitIsInterrupted`.
10. **Identity, not pids.** A process is its pid and its start time, read in the C locale, so a reused pid is not
    alive; a signal to a tree goes to each member by identity, and to none when the root is no longer the process its
    identity names; liveness is alive, gone or unknown, and only gone ends a run. Held in
    `GtLProcessIdentity>>#isAliveIn:`, `GtLProcessService>>#signal:identity:`, `GtLProcessService>>#treeOf:`, the
    run modes' `livenessOf:in:`. Shown by `GtLWorkSessionStatusExamples>>#reusedPidIsNotAlive`.
11. **Threading and priorities.** Only the monitor probes; views, gates, validation and MCP tools read cached facts;
    background work runs below MCP requests and the UI; blocking OS calls run only in steps and in the monitor; the
    UI process never waits (a wait there is refused, `GtLWaitFailed class>>#refusalInTheActiveProcess`). Held in
    `GtLWorkbenchMonitor`, `GtLOperationEnvironment>>#waitRefusal:`. Shown by
    `GtLOperationRunnerExamples>>#anOperationRunsInANamedProcessBelowTheMcpServer` and
    `GtLWorkbenchScriptingExamples>>#aSettingChangedFromTheUiProcessAnswersWithoutWaiting`.
12. **Shared state is locked, each lock named, in one order.** Admission and running limits (the runner's mutex, taken
    first, then a journal's), port reservation, a work session's files, the root's lease, one image per installation,
    one download at a time. A started journal line that may have reached the file is never rolled back: an admission
    rolls back only before it. Held in `GtLOperationRunner>>#admit:`, `GtLJournal>>#append:beforeWrite:`,
    `GtLJournalUnavailable>>#hasWritten`. Shown by `GtLOperationRunnerExamples>>#aRestoreAndASubmitNeverWaitForEachOther`
    and `GtLOperationCancelExamples>>#aSubmitterTerminatedAfterTheStartedLineEndsTheOperation`.
13. **Persist before you forget; one VM session at a time.** The workbench image is never saved, so all it needs after
    a restart is a file; the journal is the required record, and the runner's ledger and each target's epoch are
    restored from it (DEC-67). What a snapshot brings back never acts in the next VM session: the startups, the
    watchdog, the heartbeat, the replay of sent changes. Held in `GtLOperationRunner>>#restore:generation:`,
    `GtLAgentImageStartup>>#runOnce`, `GtLEpiceaChangesFile>>#isAppliedIn:`, `GtLImageWatchdog`. Shown by
    `GtLOperationUndoExamples>>#aStepWhoseUndoCannotBeJournaledDoesNotPerform` and
    `GtLAgentImageStartupExamples>>#theStartupsOfAnEarlierVmSessionAreNotKept`.
14. **Guards, then a commit point.** Each step is a guard, a commit point or lossy, or states its intent; an operation
    that fails or is cancelled undoes its own uncommitted steps; after the commit point nothing before it is undone, and
    an operation that did not end done offers its repairs: Undo, Plan again, Accept as is; Retry, a kind of its own,
    repairs a failed Create (DEC-66). Best effort is a step role, and what it means to the outcome is the plan's flag
    (`GtLPlan>>#runsEveryStep`); in an agent image, a fatal startup step stops the image
    (`GtLStartupAction>>#isFatal`). Held in `GtLPlanStep`, `GtLPendingUndo`, `GtLOperation>>#planUndoOn:`,
    `GtLOperationTarget>>#plan:repairsTheLastOperationOfKind:`. Shown by
    `GtLOperationRunnerExamples>>#aCommitPointSkippedAsAlreadyDoneStillCommits` and
    `GtLAgentImagePackageExamples>>#agentImageStartupFatalFailure`.
15. **Shared artefacts are immutable; never touch a folder an action did not make.** Downloads, exports and the ACP
    adapter are keyed by version or digest, written under a temporary name, verified, then renamed, one at a time per
    key. A folder an action makes carries a marker; only the action of that key deletes it, the marker is written as
    deleting first and goes last, and a folder that cannot be marked is not deleted. Held in `GtLMakeOnce`,
    `GtLFolderMarker>>#deleteFolder:on:`, `GtLMarkedFolderAction>>#checkIn:`. Shown by
    `GtLWorkbenchDownloadExamples>>#checksumMismatchLeavesNoFile` and
    `GtLInstallReleaseRepairExamples>>#aFailedUnpackIsUndoneThroughItsMarkerAndTheDownloadIsKept`.
16. **Strategies and seams.** Strategies are per profile and persisted; seams are the outside world, injected per
    workbench and faked in examples (`GtLWorkbenchSystem`, `GtLHost`); the core does not ask objects for their kind,
    and fakes model the OS contract. Shown by
    `GtLInstallReleaseExamples>>#theSamePlanRunsOnMacOSAndLinuxAndWindowsRefusesItInThePlan`.
17. **Waits use real time and settings.** Every wait has a timeout from settings or parameters and ends early with the
    reason when its operation failed or the image died; the one timed wait of an environment is its condition poller,
    which measures real time (`DateAndTime now`), not the environment's clock (`GtLConditionPoller`). Shown by
    `GtLOperationChildrenExamples>>#aParentWaitsForItsChildAtMostTheTimeoutItsPlanNames`.
18. **Examples name what they check.** Every example checks one behaviour at the level the user sees, and its selector
    or comment says what. Shown by the requirements coverage (`GtLRequirementCoverageExamples`).
19. **One path per action.** The UI, the Start card, the MCP tools, the quit policy and the image start call the same
    model object for an action: one activation, one admission, one Stop all; a form edit goes through the request's own
    messages. Shown by `GtLWorkbenchActivationExamples>>#everyActivationEntryPointReachesStartUp`.
20. **Only literals cross the channel.** The workbench image sends an agent image code with literal arguments only
    (`GtLRemoteSource`); a failure there is a failed result with the image's message, never a debugger; the answers are
    plain values. Shown by `GtLWorkbenchLifecycleExamples>>#aFailureInTheImageIsAFailedResultNotADebugger`.
21. **The plan shown is the plan run.** A plan is planned once, shown, then submitted as that object; a step never does
    less than its plan said; a plan made before another operation was admitted on its target, in an earlier lease
    tenure or VM session, or whose facts changed, is refused as stale (DEC-65, DEC-82); a read-only plan counts in no
    epoch. *Is the plan stale?* is one question with four rules, each on its own record of what changed: basis (a fact
    the plan was made from), tenure (the lease or the VM session), epoch (another operation of the target), facts
    generation (a fact while the plan was judged); the Rules view of the admission marks them
    (`GtLOperationAdmission class>>#stalePlanRuleNames`). Held in `GtLOperationAdmission>>#basisRefusalOf:`, `GtLOperationAdmission>>#epochRefusalOf:`,
    `GtLOperationAdmission>>#tenureRefusalOf:`, `GtLOperationAdmission>>#factsGenerationRefusalOf:`. Shown by
    `GtLWorkbenchActionsExamples>>#aClickRunsThePlanItDecidedOnWhenTheFactsChangeBeforeItRuns` and
    `GtLOperationPlanExamples>>#aPlanStaleInOneVmSessionIsStaleInTheNext`.
22. **Confirmation is decided by the plan.** A destructive or lossy plan runs only with the digest of the plan a person
    confirmed; an entry point without a person (MCP tools, scripts, an agent image) submits with none and such a plan is
    refused, saying what it would lose, unless the planner of its kind allows it (a Delete that loses no work); a child
    operation loses no more than its parent showed. Held in `GtLOperationAdmission>>#confirmationRefusalOf:`,
    `GtLWorkSession>>#submitChild:of:losingAtMost:`. Shown by
    `GtLOperationPlanExamples>>#aPlanThatLosesWorkRunsOnlyWhenThatPlanIsConfirmed` and
    `GtLWorkbenchStopAllExamples>>#aChildThatWouldLoseMoreThanItsParentShowedIsRefused`.
23. **Readers never lose state.** Nothing writes over a file it could not read or one of a newer format; a reader
    keeps the keys it does not know; a row whose descriptor turns unreadable keeps its last state and shows the
    problem; a torn last line is one problem line. Held in `GtLJsonFile>>#contentsToWrite:`, `GtLUnknownKeys`,
    `GtLWorkSessionDescriptorFile>>#writeUnlessReadOnly`, `GtLWorkbenchSettingsFile>>#readProblem`. Shown by
    `GtLWorkbenchDescriptorReadExamples>>#aSessionJsonThatTurnsUnreadableIsNeverWrittenOver` and
    `GtLFileFormatExamples>>#newerDurableFileIsReadOnly`.
24. **What happened is answered by objects; no secret is written.** Operations, plans, steps and traces are objects
    to inspect, read back from the journal and the Beacon files; a step traces its commands with variable names only,
    never values, and remote calls without their string literals; no secret value is written into a record, a trace,
    a journal or an agent file (DEC-34). Held in `GtLTraceCommand>>#setCommand:mode:`,
    `GtLTraceRemoteCall class>>#withoutStringLiterals:`, `GtLAgentEnvironmentFile`. Shown by
    `GtLOperationRunnerExamples>>#aStepRunsItsCommandsThroughTheHostAndTracesThem` and
    `GtLWorkSessionAgentExamples>>#mcpServerSecretsStayVariableReferences`.
25. **Views tell the truth, live.** Every view states its question and answers it; tabs are always present, with an
    empty state; views follow the model live. Checked by the view check, a development check (`doc/tools/viewcheck.st`
    runs `GtLViewCheckExamples>>#checkEveryView`), and shown by
    `GtLWorkSessionStatusExamples>>#workObjectsHaveViewsWithQuestions`.
26. **Comments say what the code does.** Class comments state the responsibility and intent, without history; a
    method comment states a hidden assumption only. Shown by
    `GtLWorkbenchRepositoryExamples>>#classCommentsLinkToExistingCode`.
27. **Self-contained agent-image packages.** Everything the agent-image packages send or name is in them or in Host
    and Operations; Operations-Beacon needs only Host, Operations and GT's Beacon; Host and Operations name no class of
    gt4llm. Shown by `GtLAgentImagePackageExamples>>#agentImagePackagesNeedNoOtherWorkbenchPackage` and
    `GtLWorkbenchLifecycleExamples>>#agentImageExportHoldsEveryPackageItNeeds`.
28. **One change gate per host.** Every change of the world goes through `GtLHost>>#change:do:`, which refuses what
    the system has not built and every change of a read-only host; below the gate are only the atomic files, the lock
    files, the safe deletion and the canonical JSON writer, which read-only code never uses; queries go through
    `GtLProcessService>>#query:`. Shown by `GtLHostExamples>>#aReadOnlyHostRefusesEveryChange`.
29. **A failing listener never fails the run.** A failing subscriber of an operation's change becomes a problem of the
    operation (`GtLOperation>>#announceChange`), one of an appended event a subscriber problem of the environment
    (`GtLOperationEnvironment>>#subscribe:`), a failing `whenEnded:` block one of the operation, and a failing logger a
    note of the emitter (`GtLBeaconEmitter>>#emit:`). Shown by `GtLBeaconExamples>>#aFailingLoggerDoesNotFailTheOperation`
    and `GtLOperationRunnerExamples>>#aFailingEndHookStillSettlesTheEnd`.
30. **An image that saves is never killed.** A stop that saves waits for the save or fails; only a stop that does not
    save terminates the image after its timeout. Held in `GtLWorkSessionImageController>>#saveAndQuit:`,
    `GtLImageController>>#waitForExit:`. Shown by
    `GtLImageStopPlannerExamples>>#aChannelLostAfterAdmissionFailsTheSaveAndLeavesTheImageRunning`.
31. **A detached process is cut off from the image.** It gets a process group of its own and none of the image's open
    files. Held in `GtLPosixProcesses>>#markDescriptorsCloseOnExec`, `GtLPosixShell>>#detachedLineOf:`. Shown by
    `GtLHostExamples>>#aFileOpenedDuringASpawnDoesNotLeakIntoTheDetachedProcess`.
32. **Servers listen on the loopback and bind in their caller.** The agent image's MCP and PharoLink servers and the
    workbench MCP tools take connections from this machine only, and a taken port fails in the process that binds it.
    Held in `GtLGuardedHttpServer>>#start`, `GtLLoopbackPharoLinkServer>>#start`. Shown by
    `GtLAgentImagePackageExamples>>#workSessionMcpServerListensOnTheLoopbackInterfaceOnly`.
33. **What the user edited stays the user's.** A file or key of the agent folder that the user changed after a writer
    wrote it is kept; a writer replaces only what it owns unchanged; ownership shared between writers is recorded per
    writer. Held in `GtLAgentFolderRecord>>#isEditedFile:`, `GtLClaudeSettingsFile>>#ownsUnchanged:`,
    `GtLClaudeFolderSettings>>#decisionFor:`. Shown by
    `GtLWorkbenchAgentImageConfigurationExamples>>#editedFileIsKeptByDefault` and
    `GtLWorkSessionAgentFolderExamples>>#sharedAgentFolderMerged`.
34. **Nothing of a deleted work session is written, and no Beacon file is deleted.** Its journal stops at the delete,
    its descriptor is no longer written, and its Beacon files move to `logs/sessions/<name>/`. Held in
    `GtLWorkSession>>#beDeletedBy:`, `GtLWorkSessionDescriptorFile>>#mayWrite`, `GtLWorkbenchBeaconLog>>#keepFilesOf:`.
    Shown by `GtLWorkbenchScriptingExamples>>#aDeletedWorkSessionRefusesEveryOperation` and
    `GtLWorkbenchBeaconExamples>>#aDeleteKeepsTheBeaconFilesOfTheWorkSession`.
35. **Stop always works.** Stop, Kill and Delete are admitted in a root another workbench version wrote and while the
    workbench is being disabled; their stop steps are best effort. Held in `GtLWorkbench>>#rootProblem`,
    `GtLWorkSessionPlanner class>>#bestEffortPoints`. Shown by
    `GtLWorkbenchRootOfAnotherVersionExamples>>#stopAndDeleteStillRunInARootOfAnotherVersion`.
36. **Every prompt goes through each lifecycle hook**, a Continue's too; the setup hook changes only the first.
    Held in `GtLWorkSessionAgent>>#promptFor:`. Shown by
    `GtLLifecycleHookExamples>>#everyPromptGoesThroughEachHookAndTheSetupHookChangesOnlyTheFirst`.
37. **The workbench MCP tools' port is never a work session's port.** Held in `GtLPortAllocator`,
    `GtLMcpPortRangeSetting`. Shown by `GtLWorkbenchPortExamples>>#workbenchMcpToolsPortIsNeverGivenToASession`.
38. **Each agent gets only the MCP servers of its run.** Claude Code runs strict; before each Codex launch the servers
    its Codex home would load are turned off for the run, and a name that collides with one of the run's is refused.
    Held in `GtLMcpDelivery`, `GtLCodexMcpDelivery>>#problemsOfMcpServers:in:`. Shown by
    `GtLWorkbenchCodexExamples>>#codexDeliveryThatKeepsItsOwnServers`.
39. **A path is absolute by the rule of the host.** A path setting is a path of the machine the workbench image runs
    on, so the host of this VM says what is absolute: `/…` on macOS and Linux, `C:\…` or `\\server\share` on Windows.
    Held in `GtLHost>>#isAbsolutePath:`, `GtLPathSettingType>>#accepts:`, and by the memory, agent folder and
    Default shared agent folder texts (`GtLClaudeMemory class>>#problemOfFolderText:`,
    `GtLSharedAgentFolderSettingType>>#problemOfText:`, `GtLWorkbench>>#defaultSharedAgentFolderPolicy`). Shown by
    `GtLHostExamples>>#eachHostSaysWhichPathsAreAbsolute` and
    `GtLWorkbenchSettingsExamples>>#aPathSettingIsAbsoluteByTheRuleOfTheHost`.
40. **An agent folder holds one folder configuration.** The work sessions that start their agent in one folder agree on
    the agent, the sign-in type and its keys, an MCP delivery into the folder and the configuration parts; their run
    choices (model, effort, permission mode, language, memory, run mode) are their own. A folder is named by its real
    path, so one folder has one path. Held in `GtLAgentSpec>>#folderConfigurationDigest`,
    `GtLAgentFolder>>#isConfiguredLike:`, `GtLWorkbenchLayout>>#realPathOf:`. Shown by
    `GtLWorkbenchSharedAgentFolderExamples>>#anExistingFolderTakesAnotherModelButNotOtherInstructions` and
    `GtLWorkbenchSharedAgentFolderExamples>>#anAgentFolderNamedThroughALinkIsStoredByItsRealPath`.
41. **No Delete deletes a shared agent folder.** Delete keeps a folder under `agents-shared`, whichever choice reached
    it, and its trust, also for its last work session and with Delete with agent folder, and it keeps any folder
    another work session uses; the last one removes only what its agent image alone wrote and nobody changed. A trust
    entry goes only from a trust file the workbench added it to, with the last work session on the folder that keeps
    its trust there. Held in `GtLWorkSessionDeletion>>#keepsTheSharedFolder`,
    `GtLWorkSessionDeletion>>#otherUsersOfTrustFile`. Shown by
    `GtLWorkbenchSharedAgentFolderExamples>>#deleteNeverDeletesASharedFolder`,
    `GtLWorkbenchSharedAgentFolderExamples>>#deleteKeepsAFolderOfAgentsSharedAlsoChosenByItsPath` and
    `GtLWorkbenchSharedAgentFolderExamples>>#deleteRemovesOnlyTheTrustEntriesTheWorkbenchAddedPerClaudeFolder`.
42. **The run mode never changes while a run is alive or of unknown liveness.** So `GtLWorkSessionAgent>>#isRunAlive`
    and the liveness readers read the work session's current run mode, which is the run's own. Held in
    `GtLWorkSessionStatus>>#noAgentRunRefusal`, the status gate of the starts and of Change where the agent runs
    (`GtLWorkSession>>#refusalToRunIn:`), `GtLChangeRunModePlanner`, and the guard `GtLCheckRunModeAction`. Shown by
    `GtLWorkbenchRunModeExamples>>#aChangeIsRefusedWhileAnAgentRunIsAlive`.

## 5. Extension points

A client package extends the workbench without editing it (DEC-39). Client-shaped examples in the examples packages
prove each point; the page "Agent Workbench: enabling, UI, extensions and testing (reference)" shows them for users.

| What | How |
|---|---|
| Profiles | Class-side methods of `GtLWorkbenchProfile` with `<gtLWorkbenchProfile: n>`; a release source names a release choice (`GtLReleaseImageSource choice:`): the workbench setting's, as the built-in profiles do (`followingTheSetting`), the latest, the workbench image's or a fixed tag (`tag:`); a profile names no run mode (DEC-101) |
| Root layout | A class-side method of `GtLWorkbenchLayout` with a higher `<gtLWorkbenchLayout: n>` |
| Operation kinds | Class-side methods of `GtLOperationKind` with `<gtLWorkbenchOperationKind: n>`, naming a `GtLWorkSessionPlanner` subclass (`GtLExampleEvaluationPlanner`), with a label, a description of two or three sentences and a menu group (`menuGroup:`; the group decides the menu), and `beHeaderAction` for a button in the work session header |
| Image sources | Subclass `GtLImageSource` (or `GtLBlockImageSource`) and add the provisioning as typed actions (`addProvisioningActionsTo:from:planner:`); `GtLPreCopyHook` for a copy |
| Claude settings written for a session, Codex sign-in types | Subclass `GtLClaudeSetup` (`GtLExampleGatewayClaudeSetup`) or `GtLCodexSetup` |
| MCP servers and their delivery | Subclass `GtLMcpServerConfiguration` (known servers with `<gtLWorkbenchKnownMcpServer: n>`), `GtLMcpDelivery` |
| Agent configuration | Subclass `GtLAgentConfigurationPart` (`GtLExampleClientPart`); a Lepiter page as a skill is a `GtLLepiterSkillPart`; a writer in the agent image subclasses `GtLImageAgentConfigurationWriter` (`GtLExampleImageConfigurationWriter`) |
| Startup steps | Subclass `GtLStartupAction` (`GtLExampleClientStartupAction`) or use `GtLBlockStartupAction` |
| Lifecycle hooks | Subclass `GtLLifecycleHook` and answer typed actions at its points (`actionsAt:for:`; `GtLExampleDaemonHook`) |
| Agent kinds and run modes | Subclass `GtLCodingAgentKind` (its class comment lists what a kind implements), `GtLAgentRunMode`, `GtLTerminalApplication` |
| Naming, worker export | Subclass `GtLWorkSessionNamingPolicy`, `GtLWorkerExport` |
| Work-session facts, At a glance cards, form choices | `<gtLWorkSessionFact>`, `<gtLWorkSessionCard: n>`, `<gtLWorkbenchFormChoice: n>` |
| Host | Subclass `GtLHost` and the services it changes (`GtLExampleOtherHost`); `GtLWorkbenchSystem>>#host:` in the workbench image, `GtLHost class>>#current:` in an agent image |
| File formats | Declare a `GtLFileFormat` with `<gtLJsonFormat:>`, at version 1 |
| Beacon | Log `GtLBeaconSignal` with any Beacon logger; read a file back with `GtLBeaconLogReader` |
| A New session UI of its own | Build it on `GtLWorkSessionRequest` and `GtLWorkbench` (page "Agent Workbench: scripting") |

A persisted client strategy declares its own type in a `vendor.name` namespace, and a type two classes name is refused.
A client's way of running sessions is built on these points in its own package; briefs for agents working on a
client's image are kept with the client's material, outside the repository.

## 6. Known constraints and upstream facts

**Claude Code** (checked with 2.1.33x–2.1.345):
- `--strict-mcp-config` loads only `--mcp-config` servers; inline subagent servers load only in a trusted folder.
- Transcripts are `projects/<slug>/<id>.jsonl` in the Claude folder (`GtLClaudeFolder class>>#slugOfPath:`).
- Trust is `projects[<path>].hasTrustDialogAccepted` in the `.claude.json` of `CLAUDE_CONFIG_DIR` when set, else
  `<HOME>/.claude.json`; Claude rewrites it concurrently. Setting `CLAUDE_CONFIG_DIR` to `<HOME>/.claude` is not the
  default (Claude then looks for `.claude.json` inside it), so Claude's default folder is stored as none.
- Settings precedence: the agent folder's `.claude/settings.local.json`, then `.claude/settings.json`, then the Claude
  folder's `settings.json`; Bedrock needs a region and does not read `~/.aws/config`.
- An agent whose HOME has no onboarding state stops at first-run onboarding, so HOME comes from the user database.
- Memory (2.1.358): `autoMemoryDirectory` and `autoMemoryEnabled: false` are read from `--settings`; without them
  the memory is `projects/<slug>/memory/` of the Claude folder, where the slug is the agent folder's, or the git
  repository root's when the agent folder is inside a repository, so all folders of one repository share it. Claude
  makes that folder, empty, at the first run, and writes the approvals of a folder inside a repository to the root's
  `.claude/settings.local.json`.
- Two runs at once in one folder keep separate transcripts, and both add their approvals to the folder's
  `.claude/settings.local.json` (not checked for the same millisecond).
- The `Notification` hook also fires for an idle prompt; only a permission prompt needs the user.
- After a compaction only the first 5,000 tokens of an invoked skill are kept; a skill name is 1–64 lowercase letters,
  digits and single hyphens.

**The Claude ACP adapter** (`claude-agent-acp` 0.114.0): strict reaches it as `strictMcpConfig` with a gt4llm that
has `sdkOptions:`; its options are model, effort, ultracode and mode, set after the session exists; loading a
conversation replays the first project folder that holds `<id>.jsonl`, which is why other copies are set aside
(DEC-23); it cannot carry a `headersHelper`; a first install downloads about 460 MB. It merges the `settings` of the Claude
Code options into its SDK settings, so `autoMemoryDirectory` and `autoMemoryEnabled` reach it there (DEC-104).

**Codex** (Codex CLI 0.177.3):
- `CODEX_HOME` (default `~/.codex`) holds `config.toml`, `auth.json`, `models_cache.json`, the rollouts and
  `session_index.jsonl`; every launch sets it.
- The project layer `.codex/` is read only for a trusted folder (`[projects."<path>"] trust_level = "trusted"`).
- With `-a never` Codex still asks for MCP tools and fails the call; `default_tools_approval_mode = "approve"` lets it
  run (DEC-54).
- Hooks it has not reviewed stop the TUI at startup; `--dangerously-bypass-hook-trust` skips the review.
- Memories are off by default and kept per Codex home (`memories_v2/` and a store keyed by conversation, with no
  folder); `--enable memories` and `--disable memories` turn them on and off for a launch (DEC-107). A memory is
  made only after a conversation stays idle for hours, which was not checked.
- No flag gives a new session its id; it is captured from the rollout. `codex resume <id>` appends to the same rollout
  and is refused while another process holds the conversation.
- `-c 'mcp_servers={…}'` merges per server over the home's and the folder's `config.toml` and wins over both; a
  profile (`-p`) loses to the folder's file. `--help` labels `-c` deprecated, with no other flag for MCP servers, and
  prints no warning. Two runs in one folder, each with its own `-c` server, each see only their own.

**The Codex ACP adapter** (`@agentclientprotocol/codex-acp` 2.14.1): its session id is the Codex thread id; the run's
MCP servers come with `session/new`, and Codex's own are turned off through `CODEX_CONFIG`; its modes are
`read-only`, `workspace-write` and `agent-full-access`;
`CODEX_CONFIG` with `features.memories` turns memories on and off; it skips a requested server whose name the Codex
configuration defines already.

**GT and Pharo:**
- The session reading layer `Gt4Llm-AgentSessions` is in the GT releases `GtLWorkbenchActivation class>>#requiredGtRelease`
  names; Gt4Llm-ACP has `GtLACPCodexClient` from v1.1.721.
- `GtExternalProcessBuilder>>#output` freezes the VM until the child closes its pipes: short commands only.
- A snapshot brings back processes, cached directories and held objects; saved worlds keep old elements, so the card
  rebinds on `GtLWorkbenchActivated`. GT's start does not rebuild `GtHome`; GT builds each home section in a worker
  that does not see a `DynamicVariable`.
- `FileReference>>#delete` would rmdir a directory link, and `isDirectory` follows links (`GtLSafeDeletion`).
- An unhandled error in a forked process of a headless image can end it: every forked block is protected.
- PharoLink remote errors are notifications.
- Downloads use curl (or wget): Zinc needs five things for GitHub release assets (DEC-85, section 7).

**macOS:** Terminal.app opens a titled, coloured window through a script; APFS clones (`cp -c`) make copies cheap;
`lsof` and Spotlight hold image files without being images, so only GT VMs of an installation count
(`GtLProcessService>>#imageProcessesNaming:`); spawned processes are reparented to launchd; pids are reused.

**Linux** (on fakes only): a process's start time is field 22 of `/proc/<pid>/stat`; `bsdtar` unpacks and
`cp --reflink=auto` copies; the default terminal is the one `TERMINAL` names, else the first installed one of
`GtLLinuxTerminalApplication class>>#knownPrograms` (the desktop's choice first: xdg-terminal-exec, Debian's
x-terminal-emulator), each with its own arguments for the title and the command, its output in `logs/terminal.log`;
a sandbox in a user namespace (bubblewrap) shows root's folders with the overflow uid, which the private folder trusts
only for the system's temporary folder and the folders above it (`DiskStore>>#gtlFoldersThatMayBelongToRoot`);
systemd may kill a user session's processes (`KillUserProcesses`).

**Programs** (macOS and Linux): one rule of the host finds the programs the workbench and the agent images run by
name (`GtLHost>>#programNamed:usually:`, `GtLProgramSearch`): the usual place while it is an executable file, else an
executable file in a folder of the image's `PATH`, then of the login shell's `PATH`, else the usual place. /bin/sh,
/usr/bin/env, lsof, ditto and osascript keep fixed paths; claude and codex are found by the launch wrapper's shell. The
login shell prints its `PATH` after a marker, so what a login profile prints is never taken for a program; it runs
through the host (the gate, the fakes), once per image start, and again five minutes after a read that failed.

**Windows:** the host refuses every intent it has not built (DEC-73); its absolute paths start with a drive or a
network share (rule 39).

## 7. Open points and known limits

- **Host.** Linux is checked on fakes only; Windows refuses. `curl` and `git` are POSIX commands, not host intents.
  The arguments of ptyxis and konsole for a title are not passed (not confirmed), and a `TERMINAL` with arguments is
  refused rather than split. On a Linux without /bin/ps (NixOS), the first `ps` asked from the UI process reads the
  login shell's `PATH` in that process: up to 10 seconds, once per image start, and again every five minutes while
  the read fails. The look-up of the latest release with wget, on a Linux without curl, reads wget's Location header;
  it was checked on fakes, not against a real wget.
- **Claude login token:** while the workbench image's `CLAUDE_CODE_OAUTH_TOKEN` is set and not empty, None takes it for
  the login; a provider the agent folder's settings choose (Bedrock, Vertex, a gateway) is left to Claude Code's own
  precedence.
- **Downloads through Zn** (DEC-85) wait for one check on Linux: whether the Linux VM's SSL plugin finds the system's
  certificates. A Zn download also needs the line length raised, certificate verification on, a short body counted as
  a failure, the client closed in an `ensure:`, and the total time kept by the step. Refresh is still refused at
  admission, until its steps are actions.
- **Examples in an image whose own workbench is active:**
  `GtLWorkbenchOneWriterExamples>>#leaseIsRenewedInItsOwnProcessWhileTheMonitorDoesNotTick` fails when run from a
  start-up script of a workbench image started with its workbench enabled.
- **The workbench folder and enablement:** the Workbench folder… dropdown and the toggle read the state when they open;
  a switch refuses while work sessions of the current folder live; a disk measurement started before a switch may
  still write into the old folder; `isDisabling` is a flag, not a mutex; quitting during a background disabling leaves
  the lease to go stale; the class-side `startUp:` has no example of its own.
- **Scripts:** `lastAnswer` compares times in whole seconds; `whenEnded:` never runs for an operation read back as run by
  another workbench image; a script that sends `activate:` must send `deactivate:`.
- **Skills:** every title of `workbenchAgentSkillPages` gets the same description; two parts with the same skill name
  write the same files; non-ASCII letters are dropped from a derived name; skill loading was checked against the
  documentation, not with a live run.
- **Workbench MCP tools:** no tool answers permissions and questions.
- **Ports:** folders of failed Creates stay; after a restart the claims of a running image read "reserved for a start".
- **ACP:** tab states are prefix-matched strings; the tab reopen and the ACP replay are covered only by live checks.
  The language reaches Claude Code through ACP only with claude-agent-acp, which reads the Claude Code options. The
  adapter runs its own Claude Code version on a transcript a Terminal run of the user's CLI also writes; the live
  checks found no difference. After a change of run mode the effective permission mode can differ where the model
  offers no auto mode (DEC-98).
- **Memory:** Memory reaches Claude Code through ACP only with
  claude-agent-acp and an agent image whose gt4llm passes the Claude Code options; otherwise a start with a shared
  memory folder or Off is refused (DEC-104). The note that a folder is inside a git repository is read when the Overview
  or the form is shown; an agent folder that becomes part of a repository later changes its memory.
- **Resume:** no "in use" note for a conversation; setting copies aside also renames copies no work session owns;
  gt4llm's transcript file filter is copied (`GtLClaudeFolder>>#isTranscriptFile:`).
- **Agent folder:** views of a long-lived folder may lag until the next write; client writers have no form fields; a
  file the workbench wrote and the user removed is written again at the next start of a folder of its own, and only by
  Refresh configuration in a shared or existing folder; two Claude Code runs at once were checked in one folder, not
  their writes of `.claude/settings.local.json` in the same millisecond.
- **Not built:** Claude Code's memory as Lepiter pages (one page per work session) may come later; so may an action
  that stops the agent and switches its run mode in one step: a change of run mode is refused while a run is alive
  (DEC-99).
- **Environment values:** only an exact `${NAME}` refers to a variable of the agent environment; `${NAME:-default}`
  and text around a `${NAME}` are literals (`GtLMcpServerConfiguration`, `GtLAgentEnvironmentResolution`).
- **Agent image code:** a load of the same code version from another workbench image is told apart only by its
  digest; the startup script labels every failure "Load the workbench code".
- **Formats:** every format is at version 1 (DEC-81); the first change after the release adds the reading of the
  older version.
- **The Claude folder** (DEC-57): one folder per request and one default; a list of folders to search is not built;
  `~` in `claudeFolder` is the workbench's agent home; a typed `~/.claude` cannot override a `CLAUDE_CONFIG_DIR` a
  profile sets; Log in does not unset a `CLAUDE_CONFIG_DIR` the terminal's shell exports.
- **Chat:** a whole turn within one second may stay after its prompt; a transcript replaced by another with the same
  first 1024 bytes is not noticed.
- **The Chat on gt4llm's chat** (DEC-94, DEC-95): a live chat keeps the entries of its file, 1.3 to 1.9 times the
  file's size, and the activity only its facts; an ACP cancel is kept in memory, so a workbench image restarted after
  it shows the turn as not ended; a Timeline of several conversations makes the chat of each earlier one when it
  opens.
- **Codex:** not yet aligned with Claude Code's one explicit folder; no Bedrock sign-in type, workbench agent, agent
  colour or subagents; in Terminal without hooks permission prompts are not seen; the reasoning levels are one list
  for every model; Codex started by hand in an agent folder gets no workbench MCP server, since the servers are on
  the command line of a run; `-c` is labelled deprecated by Codex.
- **The repository:** no CI runs its examples yet; with two clones that hold the workbench package, the registration
  takes the first in Iceberg's registry; an image whose default database holds older pages with the same titles finds
  those by title too.
- **An agent image that quits by itself without saving:** its own work since its latest start stays only in its
  Epicea stores; no step traces it for the next start.
- **Rename** of a work session is a script-only operation (`GtLOperationKind class>>#rename`): no menu offers it.
- **Agent kinds:** other agents than Claude Code and Codex are not built (section 5).
