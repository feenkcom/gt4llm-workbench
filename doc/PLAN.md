# Agent Workbench: the plan of the current application

This plan describes the Agent Workbench as it is now, so that a person or an agent can understand it and work on it. It
describes the code of the packages `Gt4Llm-Workbench` and `Gt4Llm-Workbench-Session` as of 2026-12-17 (447 classes and a trait,
and 94 classes and a trait; 1296 examples, 1285 of them non-live, all green), and the baseline `BaselineOfGt4LlmWorkbench`
(section 3.1). The optional package `Gt4Llm-Workbench-Requirements` (8 classes, 13 examples) is described in section 7.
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
   - 4.6 [Session image start](#46-session-image-start)
   - 4.7 [The control channel](#47-the-control-channel)
   - 4.8 [Agents](#48-agents)
   - 4.9 [The agent folder, its writers and ownership records](#49-the-agent-folder-its-writers-and-ownership-records)
   - 4.10 [Hooks and the registry](#410-hooks-and-the-registry)
   - 4.11 [The monitor](#411-the-monitor)
   - 4.12 [Ports](#412-ports)
   - 4.13 [Files and formats](#413-files-and-formats)
   - 4.14 [The session's own work](#414-the-sessions-own-work)
   - 4.15 [Code sync and the image contract](#415-code-sync-and-the-image-contract)
   - 4.16 [The platform seam](#416-the-platform-seam)
   - 4.17 [Manager agent, manager tools and workers](#417-manager-agent-manager-tools-and-workers)
   - 4.18 [Inside the session image](#418-inside-the-session-image)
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
session*: its own GT image (the *session image*) and its own coding agent (Claude Code or Codex), connected to that image through
the image's MCP server. One *manager image* creates, watches, stops, resumes and deletes the work sessions, and shows live
what each one does: its state, its current work, the context it uses, its tool calls and its conversation. The user
stays in control at all times.

**Who uses it.**
- A GT developer, from the manager image's UI: the Start card, the workbench tool, the work session tool.
- A script in the manager image, through the object API (`GtLWorkbenchActivation workbench`, `GtLWorkSessionRequest`,
  `GtLWorkSession`; section 4.19 *Programmatic use*). A client can build its own New session UI on that API.
- The manager's own agent, through the manager MCP tools (section 4.17 *Manager agent, manager tools and workers*), with
  a skill page, the Lepiter page "Agent Workbench: controlling work sessions (skill)", that teaches it the workbench
  when the user asks for it.
- A client package that extends it: its own image sources, Claude settings written for a session, Codex sign-in types,
  agent configuration writers, startup steps,
  profiles, cards. Section 6 describes these generically.

**What it supports.**
- Session images from a GT release, a new local build, a copy of an installation, or an existing installation used in
  place.
- Two agents, Claude Code and Codex, each in a Terminal window or through ACP inside the session image; or no agent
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
- The workbench code either pushed from the manager into the session image or kept from the image.
- The agent folder written by the manager or by the session image.

**What it is not.**
- It does not save the manager image, and it does not change global settings. It reads the `.claude.json` of the run's Claude
  folder and changes only the trust key of its own agent folders. In the Codex home's `config.toml` it appends one trust table per agent folder
  of a Codex run in Terminal and removes exactly that table at delete.
- It does not share Iceberg repositories between images. Each image has its own. GT's Lepiter database lives in the
  account's documents folder, outside the installation, so the images of one account see the same one
  (`GtLCopyPlan`).
- Code is never synchronised automatically.
- It is not the usual way to create sub-agents. Workers in their own images are for when the user asks for them.
- It does not hard-code one agent. The agent kind is a strategy (`GtLAgentKind`); Claude Code and Codex are its two
  built-in coding agents (`GtLCodingAgentKind`), and a third one is a new subclass (section 6 *Extension points*).
- It runs on macOS. The platform is a seam with one POSIX implementation (DEC-27).

**Optional activation.** The code can be part of GT without the workbench being active.
- A setting saved with the image, off by default, enables it (`GtLWorkbenchEnablement`, DEC-43).
- While it is off, the workbench does nothing: no Start card, nothing at image start, no files, no processes.
- `GtLWorkbenchActivation enable` and `disable` switch it and refresh the home of every open world, so the card appears
  or disappears. The Coder of `GtLWorkbenchActivation` has the same toggle (section 3.4 *One manager per root,
  activation*).
- The workbench folder is `~/gt/workbench` unless the image chose another (`GtLWorkbenchActivation enableIn:`, the
  Workbench folder… dropdown of the Coder) or `GTL_WORKBENCH_ROOT` names one at the image start (section 3.3, DEC-61).

## 2. Glossary

| Term | Meaning | Class |
|---|---|---|
| Workbench | The root object and its API. It owns one root folder | `GtLWorkbench` |
| Root | The folder of a workbench (default `~/gt/workbench`) | `GtLWorkbenchLayout` |
| Manager image | The GT image that runs the workbench | — |
| Session image | The GT image of one work session | — |
| Work session | One task: a session image, its services, its agent. One row of the list | `GtLWorkSession` |
| Profile | A template for new work sessions: a spec of prototype strategies | `GtLWorkbenchProfile` |
| Request | What the user asks for. It starts from a copy of a profile's template and is edited | `GtLWorkSessionRequest` |
| Request problem | Why the request cannot be created, or why an edit was refused, labelled with the part | `GtLRequestProblem` |
| Spec | What one work session is made of and runs with, resolved from its request and frozen at Create | `GtLWorkSessionSpec` |
| Descriptor | `session.json`: the spec plus the state that persists | `GtLWorkSessionDescriptor` |
| Strategy | A persisted part of a spec, written as a type and parameters | `GtLWorkbenchStrategy` |
| Operation | One run of an operation kind on a work session | `GtLWorkSessionOperation` |
| Operation kind | A registry entry: key, label, gate, builder | `GtLOperationKind` |
| Plan | An operation shown before it runs: its steps, inspected or run (Inspect plan); Create's is the form's plan of the request | `GtLWorkSessionOperation`, `GtLWorkSessionActionPlanElement`, `GtLWorkSessionCreatePlan` |
| Step builder | The object that adds an operation's steps, one class per kind | `GtLOperationStepBuilder` and its subclasses |
| Step | One step of an operation. Its record is its trace | `GtLOperationStep`, `GtLStepRecord` |
| Gate (operation gate) | The states and conditions that allow an operation kind; the Actions view says why not | `GtLOperationCondition` |
| Entry gate | What lets an entry point reach a workbench: the enablement for the image's own, an activation for another root; nil while disabled | `GtLWorkbenchActivation class>>#entryGateOf:` |
| Facts | One immutable probe result of a work session | `GtLWorkSessionFacts` |
| State | A row of the state table | `GtLWorkSessionState` |
| Glance status | The badge derived from the status | `GtLGlanceStatus` |
| Journal | The append-only `journal.jsonl` of a work session | `GtLWorkSessionJournal` |
| Monitor | The only background worker of a workbench | `GtLWorkbenchMonitor` |
| Lease | `manager.lock`: one manager may write a root | `GtLWorkbenchLease` |
| Enablement | The image's setting that makes the workbench active, off by default; also the entry gate of the image's own workbench | `GtLWorkbenchEnablement` |
| Root choice | What decides the folder (root) of the image's workbench: `GTL_WORKBENCH_ROOT`, the folder chosen in the image, the code's layout; it also judges a folder offered for the choice | `GtLWorkbenchRootChoice` |
| Activation | What starts and stops a workbench with the image: lease, scan, monitor, manager service | `GtLWorkbenchActivation` |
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
| Last answer | The text of the current conversation's last ended turn, or the answer a run's event reported when newer; one source for the Last answer view, the card, the Chat and the manager tools' `lastAnswer` | `GtLWorkSession>>#lastAnswer`, `GtLAgentAnswer` |
| Transcript | The agent's JSONL record of a conversation: Claude's `projects/<slug>/<id>.jsonl`, a Codex rollout. Read by a reader of the agent's format | `GtLTranscript`, `GtLAgentTranscriptReader` |
| Rollout | Codex's transcript, `$CODEX_HOME/sessions/YYYY/MM/DD/rollout-<time>-<id>.jsonl` | `GtLCodexTranscriptReader`, `GtLCodexHome` |
| Activity | What a conversation's transcript says | `GtLAgentActivity` |
| Agent folder | The agent's working directory (`CLAUDE.md`, `.claude/`, `.mcp.json` for Claude; `AGENTS.md`, `.agents/skills`, `.codex/` for Codex) | `GtLAgentFolder` |
| Manifest, record | What each writer of an agent folder owns | `GtLAgentFolderManifest`, `GtLAgentFolderRecord` |
| Claude folder | The folder Claude Code runs with (`CLAUDE_CONFIG_DIR`): its login, user `settings.json`, skills and the transcripts the conversations come from. `~/.claude` of the agent's HOME by default, set with no `CLAUDE_CONFIG_DIR`; another one when chosen (the request, a profile, the workbench setting `claudeFolder`) | `GtLClaudeSetup>>#claudeFolder`, `GtLClaudeFolder` |
| Codex home | Codex's configuration folder, `CODEX_HOME` (`~/.codex` by default): `config.toml`, `auth.json`, the rollouts | `GtLCodexHome` |
| Conversation store | The conversations an agent's own store keeps, for a new work session to continue | `GtLAgentConversationStore` |
| Chat | What a conversation shows: its turns and their states, from a chat source | `GtLConversationChat`, `GtLTurnState` |
| MCP delivery | How a run's MCP servers reach the agent | `GtLMcpDelivery`, `GtLCodexMcpDelivery` |
| Session image environment | What a session image's startup binds to: its services and files, faked in the examples | `GtLSessionImageEnvironment` |
| JSON lines file | A file of one JSON object per line (the journals) | `GtLJsonLinesFile` |
| Registry | `registry/` under the root, where hooks drop records | `GtLWorkbenchLayout>>registryDirectory` |
| Port claim | A port that a work session holds on to | `GtLPortClaim` |
| Port plan | The ranges and avoided ports a session image may fall back to | `GtLPortPlan` |
| Code sync | How the workbench code reaches a session image | `GtLCodeSync` |
| Code version | The number of the workbench code an image carries: what the manager relies on in the image | `GtLStartupRun class>>codeVersion` |
| Bootstrap export | The Tonel export a session image loads | `GtLBootstrapExport` |
| Image contract | The versions of the files each side writes for the other | `GtLImageContract` |
| Own work | A session image's own Epicea changes since its first start, read from its stores on disk | `GtLWorkSessionEpiceaStores` |
| Worker | A session image with no agent, used by another agent | `GtLWorkerOrchestrator` |
| Manager agent | The manager image's own agent | `GtLManagerAgent` |
| Manager tools | The MCP tools of the manager image | `GtLWorkbenchTool` |
| Skill part | A Lepiter page written as a skill into an agent folder (`.claude/skills` or `.agents/skills`) | `GtLLepiterSkillPart` |

## 3. Architecture

### 3.1 Two packages

| Package | Runs in | Holds |
|---|---|---|
| `Gt4Llm-Workbench` | the manager image | The workbench, work sessions, operations, monitor, agents and launch modes, image sources, UI, manager tools, fakes and examples |
| `Gt4Llm-Workbench-Session` | the manager and every session image | The descriptor and spec, strategies and their types, file formats and the image contract, the startup run and its steps, the agent-folder core (manifest, records, Claude settings files, configuration writers and plans), the ACP session driver, the replay of the session's own Epicea work, platform, port plan, traces |

The session package is **self-contained**. It uses nothing of the manager package. The example
`sessionPackageNeedsNoMethodOfTheManagerPackage` checks this. It must also work in older GT releases (v1.1.721 is the
default release tag, `GtLWorkbenchProfile class>>defaultReleaseTag`). Methods that need a work session are manager
extensions of session-package classes. For example, `GtLAgentFolder` is in the session package, and its `prepareFor:`
extension is in the manager package.

**The repository.** The packages, these documents (`doc/`) and the Lepiter database (`lepiter/`) are the public
repository gt4llm-workbench (DEC-58); the package names stay those of the time they lived in gt4llm.
- `BaselineOfGt4LlmWorkbench` lists only its packages: `Gt4Llm-Workbench-Session`, `Gt4Llm-Workbench` (requires
  Session) and `Gt4Llm-Workbench-Requirements` (requires the workbench); the group `Core` is the first two, `default`
  all three. It names no baseline of GT or gt4llm: it is loaded with Metacello into a GT that already has gt4llm
  (`Gt4LlmCore`, `Gt4Llm-ACP`), so loading it never fetches GT's or gt4llm's code. GT's baselines do not load it.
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

A session image loads both packages when it pushes the manager's code (section 4.15 *Code sync and the image contract*).
The built-in writer of the agent configuration, `GtLWorkbenchAgentConfigurationWriter`, lives in the manager package for
this reason.

### 3.2 Manager and session images

```
manager image (Gt4Llm-Workbench + -Session)
 ├─ GtLWorkbench ── catalog ── GtLWorkSession* ── GtLImageController ── control channel (PharoLink) ─┐
 │                └─ monitor (probes, hook records, transcripts)                                    │
 ├─ manager MCP server (GtLManagerService) ◀── manager agent (Claude Code, ~/gt/Claude-manager)     │
 └─ UI: Start card, workbench tool, work session tool                                               │
                                                                                                    ▼
session image (pushed or own workbench code)                         agent (Claude Code or Codex)
 ├─ GtLStartupRun (startup.st): MCP server, PharoLink, world marks ◀──── MCP (HTTP) ──── Terminal / ACP tab
 └─ writes startup-status.json, pulse.json, Epicea baselines; reads session.json
```

- Each session image is a separate GT installation. The manager spawns its VM and passes `startup.st` and
  `GTL_WORK_SESSION_DESCRIPTOR` (`GtLImageController>>imageCommand`). The image writes its status file and the manager
  waits for it (DEC-02).
- The manager talks to a running image only through its control channel, PharoLink (DEC-03).
- The agent talks to its image through the image's own MCP server (DEC-04). It talks to the manager only through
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
| `manager.lock` | the lease | the manager |
| `settings.json` | `GtLWorkbenchSettings` | lease holder |
| `categories.json` | `GtLSessionCategories` | lease holder |
| `journal.jsonl` | the workbench journal | lease holder |
| `sessions/<folder>/` | one work session (section 4.13 *Files and formats*) | manager; image writes its own files |
| `agents/<folder>/` | agent folders the workbench created | manager or session image |
| `downloads/` | releases, installer, ACP adapters (`downloads/acp/<package>@<version>`: `claude-agent-acp`, `codex-acp`) | single flight |
| `exports/<digest>/` | bootstrap exports | manager |
| `registry/` | hook records | hooks of agent runs |
| `measurements/` | monitor measurements | monitor |
| `backups/format-migration-<stamp>/` | copies of older-format files before their first write | manager |
| `trash/` | folders being deleted | manager |

The manager agent's folder is outside the root (`GtLWorkbenchLayout>>managerAgentFolder`): `~/gt/Claude-manager` for
the root of the code's layout, and beside any other root `<parent>/Claude-manager-<root name>`, so that two manager
images on two roots never share its `.mcp.json` (DEC-61); the setting `managerAgentFolder` decides when set.
Files with secret values go into a private directory outside every session folder: one per root, under the temp
directory (`GtLWorkbench>>privateDirectory`).

### 3.4 One manager per root, activation

- **Lease.** `GtLWorkbenchLease` is `manager.lock`, created exclusively. The holder is a random id plus the VM session
  id, so a copy of the manager image is not the holder. The holder renews it once per monitor period, in a
  process of its own, so that a long monitor tick never lets it go stale. A stale lease is taken
  over by a rename after a check. Only the holder writes under the root (`allowsWriting`). Another manager is
  read-only and says why (`GtLWorkbench>>readOnlyReason`) (DEC-01).
- **Enablement** (DEC-43). Whether the workbench is active in an image is a setting of that image, saved with it and
  off by default: `GtLWorkbenchEnablement`, kept by `GtLWorkbenchActivation class>>#enablement`. Loading the code into
  GT activates nothing. The class side of `GtLWorkbenchActivation` is the utility:

  | Message | What it does |
  |---|---|
  | `isEnabled` | whether the setting is on |
  | `enable` | turns it on, registers the startup handler, activates the image's workbench and refreshes the home of every open world (`GtWorld requestAllInstancesHomeUpdate`), so the Start card appears. Answers the workbench, or nil in a session image |
  | `enableIn:` | enables on a folder (a path or a folder reference), made when missing, and keeps it as the image's choice. Enabled on another folder it switches: `disable` there, a new workbench on the new root with the same environment becomes the image's (`Default`, the activation), `enable` activates it, reading the work sessions there. Refused with `GtLWorkbenchRootRefused` and nothing changed for a relative path, a file, a folder inside a workbench's `sessions/` or `agents/`, while `GTL_WORKBENCH_ROOT` decides, while operations run or work sessions of the current folder live, and while another live manager holds the new folder. A switch that fails after the disabling (the enabling fails, or another manager took the new folder's lease meanwhile) puts the old choice and the old workbench back, enables the old folder again when it was enabled (a disabled one keeps its reason) and is refused with the reason; only a switch that succeeded deactivates the old workbench with the moved reason. No file moves: the old folder keeps its work sessions and their files, only its `manager.lock` is removed (a disk measurement started before may still finish writing its files); it can be chosen again |
  | `root`, `rootChoice` | the folder of the image's workbench, enabled or not; what decided it (`GtLWorkbenchRootChoice`) |
  | `enableAtNextStart` | for build scripts: turns it on and registers the handler, but the entry gate answers nil until the image starts again, so the build image takes no lease before its save |
  | `disable` | stops the manager service (its port stays in the settings), applies the quit policy, stops the monitor, withdraws the lease, unregisters the handler and refreshes the homes. Refused with `GtLWorkbenchDisableRefused` while operations run; answers at once when already disabled; answers what is left running |
  | `disableStoppingOperations` | cancels the running operations first, then disables |
  | `enablement`, `entryGateOf:` | the image's enablement; the entry gate of a workbench (the enablement for the image's own, an activation for another root) |

  - While a disabling runs, `enable`, `enableAtNextStart` and a second `disable` signal `GtLWorkbenchEnablementBusy`.
    During it the lease is *being withdrawn*: only the quit policy's shutdowns are admitted.
  - The Coder of `GtLWorkbenchActivation` has a "Workbench enabled" / "Workbench disabled" toggle (a class action), a
    "Workbench folder…" dropdown (`GtLWorkbenchRootFormElement`: the folder in use and what decided it, a field with
    that folder, what a typed folder holds or why it is refused, and Enable, or Switch while enabled, with a note that
    a switch disables the workbench on the current folder and is refused while its work sessions or operations run;
    the toggle never asks for a folder) and an Enablement view, whose Folder row names the folder and what decided it. Turning it on enables in a protected background process, so the activation (lease, scan,
    monitor) never blocks the UI; `enable` in a script stays synchronous. Turning it off runs a `GtLWorkbenchDisabling`
    in the background, which shows what was left running, or the refusal with a "Cancel them and disable" action.
  - For all manager images of an account, a Pharo startup script may hold
    `Smalltalk at: #GtLWorkbenchActivation ifPresent: [ :aClass | aClass enable ]`. It runs after the image's startup
    list, so only `enable` belongs there, and only on an account whose GT images are manager images. No workbench
    code reads a preference file.
- **Disabled** means, for every entry point:
  - the startup handler is not registered, and a registration left by an earlier version returns at once;
  - the Start card is a `GtLAbsentHomeCard`, which GT's Start section drops because it `isEmpty`;
  - the entry gate (`GtLWorkbenchEnablement>>#activatedWorkbench`) answers nil before any workbench is made, so no file is
    read or written and no process starts;
  - the manager tools and the manager service refuse with the reason (`GtLWorkbenchEnablement>>#disabledReason`);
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
- **Loading into a running manager.** A manager image holds objects of the earlier code: the workbench, its work
  sessions and operations, the draft request, the enablement. After a load their new slots are nil, so every slot
  added to such an object reads nil safely, as the earlier behaviour (for example an operation whose end-told flag is
  nil counts as told once it has ended). Steps in flight that send the removed `onEnd:` reach a deprecated
  `GtLWorkSessionOperation>>#onEnd:`, which forwards to `addEndAction:`. Load while no operation runs, and reopen the
  open workbench tools after loading.
- **Activation.** While enabled, `GtLWorkbenchActivation` is a SessionManager handler.
  - At image start it resets the state the snapshot brought back (`GtLWorkbenchEnablement>>#resetAfterImageStart`:
    the activation's environment variables, the monitor, the lease, and what the workbench's environment read of the
    saving machine, `GtLWorkbenchEnvironment>>#resetAfterImageStart`) and activates the image's workbench (`activateAtImageStart`), unless this is a session or worker image whose spec
    does not manage sessions. An activation saved from an earlier session is reset at the entry gate
    (`resetIfFromAnEarlierSession`).
  - It then announces `GtLWorkbenchActivated` and rebuilds the homes. Saved home cards rebind to the new workbench.
  - `GtLWorkbench>>activate` takes the lease, sweeps the trash, scans the descriptors, sweeps leftover agent
    environment files, starts the monitor and restores the manager service when `managerMcpPort` is set.
- **Quit policy.** On quit, the monitor stops and the quit policy applies. Running work sessions stay running and are
  adopted at the next start, unless `stopSessionsOnQuit` or the one-shot `stopAllAtNextQuit` says to stop them
  (`GtLStopAll`). Then the lease is released. `disable` runs the same steps
  (`GtLWorkbenchActivation>>#deactivateBecause:cancellingOperations:`) and then withdraws the lease, also when a step
  failed.

## 4. Object model

### 4.1 Workbench, catalog, settings, layout

- **`GtLWorkbench`** is the root of the model and of the API.
  - It holds the layout, the profiles, the catalog, the environment, the port allocator, the settings, the monitor,
    the lease, the capacity, the operation registry, the manager service, the categories and the
    New session draft (`newSessionDraft`).
  - Its public API answers operations, never remote results. Every mutating call goes through a work session's queue.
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
    (`GtLWorkbenchProfile>>#isForQuickStart`), today "GT release + Claude in Terminal". The manager tool
    `launchWorkSession` uses it when no `profileName` is given, and `listProfiles` marks it.
  - A profile is an agent × a run mode × an image source: `GtLWorkbenchProfile class>>#templateFrom:agent:launchMode:`
    and `addAgent:launchMode:to:` build the template (`addClaudeInTerminalTo:`, `claudeInTerminalTemplateFrom:` and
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

- **`GtLWorkbenchSettings`** is `settings.json`. `GtLWorkbenchSettings class>>all` lists every setting once as a
  `GtLWorkbenchSetting`. Each setting has a `GtLSettingType` (duration, integer, boolean, path, text, port range, model
  ids, page titles, setup types, home path) that parses the user's text and refuses bad values with the reason. The
  settings are:
  - the port ranges `mcpPortRange`, `controlPortRange` and `otherPortRange` (8300–8349, 9300–9349, 9400–9449);
  - `agentHome`, `claudeFolder`, `maxRunningImages` (6) and `firstReleaseWithWorkbench`. `claudeFolder` ("Claude
    folder (empty: Claude's default, ~/.claude)") is the Claude folder that new Claude Code requests and the manager
    agent start from (`GtLWorkbench>>#defaultClaudeFolder`, which reads it as a typed folder through
    `GtLClaudeFolder class>>#storedPathOf:home:`, so `~/.claude` is Claude's default); it is always shown. Its type `GtLHomePathSettingType` takes an
    absolute path or `~`, `~/…` for the workbench's agent home, and refuses a relative one when it is typed ("Claude
    folder (empty: Claude's default, ~/.claude): an absolute path, or ~/… inside the agent home, not claude-custom");
    a relative value read from `settings.json` takes the default, and the Settings view says why;
  - timeouts: image start (120 s), agent launch, adapter install, channel, probe, stop, save, terminate, stop all;
  - `unresponsiveAfter`, `heartbeatPeriod`, `monitorPeriod` (5 s), `transcriptPeriod`, `transcriptChunksPerTick` and
    `backgroundPriority`;
  - the quit policy: `stopSessionsOnQuit`, `stopAllAtNextQuit`;
  - `managerMcpPort`, `managerAgentFolder` and `managerAgentSkillPages` (the Lepiter pages the manager agent gets as
    skills, one title per line; `GtLPageTitlesSettingType`, section 4.17 *Manager agent, manager tools and workers*);
  - the setup types offered, one `GtLSetupTypesSetting` per agent kind that has a key
    (`GtLAgentKind class>>#setupTypesSettingKey`): `claudeSignInTypes` ("Claude Code: Claude settings types offered",
    the Claude settings the workbench can write for a session) and `codexSignInTypes` (Codex's sign-in types). The
    label, description and nouns come from the agent kind class (`setupTypesSettingLabel`,
    `setupTypesSettingDescription`, `setupTypeNoun`, `setupTypesNoun`). The value is a list of type names
    (`GtLSetupTypesSettingType`) in the order of the offer, kept in `GtLWorkbenchSettings>>#setupTypesOf:`. The
    defaults are `none` (None only) for Claude and `plain`, `codexHome` for Codex (`defaultSetupTypes`), in every
    root: Bedrock is not offered until the setting lists it. The names are the form choices (`none`, `bedrock`);
    `settings.json` keeps each type by its `offerSettingName`, which for None is `agentFolder`, the name older
    managers know (`GtLSetupTypesSettingType>>#jsonOf:`), so `none, bedrock` is written as
    `["agentFolder","bedrock"]`. Older names read as the current ones (the setup classes' `setupTypeAliases`:
    Claude's `agentFolder` and `plain` are `none`) and a name that comes twice counts once
    (`GtLSetupTypesSettingType>>#namesOf:`, `GtLAgentKind class>>#currentSetupTypeNamesOf:`), so an older
    `plain, agentFolder, bedrock` offers None and Bedrock. A typed name the kind does not know is refused ("no Claude
    settings type is named nonee: choose among none, bedrock"); one read from `settings.json` (a newer workbench's)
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
  - the Bedrock settings, held as a `GtLBedrockClaudeSetup` (`bedrockSetup`). They are marked
    `forSetupType: GtLBedrockClaudeSetup`, and the Settings view leaves them out while Bedrock is not offered; their
    values stay in `settings.json`.
- **`GtLWorkbenchEnvironment`** holds every seam to the outside world: process runner, port probe, clock, waiter, id
  generator, downloader, channel connector, agent home, scheduler, inherited environment, private directory,
  package exporter, platform, manager GT base, manager directory and the VM session id of the lease holder. Examples
  fake each one (section 7 *Testing*).
- **`GtLImageCapacity`** enforces `maxRunningImages`. An operation that starts an image reserves a place at
  admission, under a mutex.
- **`GtLSessionCategories`** is `categories.json`: named groups of sessions, and which groups are folded. Only the
  lease holder changes it (`GtLWorkbench>>changeCategories:`). Delete forgets a session's category.
- **Views of the workbench:**
  - Sessions (`gtListFor:`), Table, Restore (resume lines derived from the descriptors), Profiles, Ports, Resources;
  - Monitor, Layout, Settings, Quit policy, Journal, Formats, Strategy types.
- **Actions of the workbench:** New session…, Continue a conversation… (the New session form with its conversation
  Spotter open), Stop all,
  Delete unused sessions…, Serve manager tools on port …, Open the manager agent, Log in Claude Code
  for the manager agent (section 4.17 *Manager agent, manager tools and workers*).
- **Announcements.** `aWorkbench announcer` announces `GtLWorkbenchSessionsChanged` (sessions added or removed),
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
    `useCodeSyncChoice:` and `useAgentConfigurationSourceChoice:`.
  - **The agent and the run mode are two choices** (DEC-50):
    - `useAgentKindChoice:` takes a key of the role `#agentKind` (`#claudeCode`, `#codex`, `#noAgent`), and
      `useAgentKind:` a kind. The run mode stays. The parts no agent owns stay: title, prompt, image, instructions
      and the other configuration parts, MCP servers, environment, folder policy. The new agent gets the workbench's
      defaults, or the edits it had when the request had it before (`GtLWorkSessionRequest>>#kindToChoose:` keeps
      the replaced kind per agent class). A conversation the new agent cannot continue is dropped.
    - `useRunModeChoice:` takes a key of `#runMode` (`#terminal`, `#acp`, `#noAgent`), and `useLaunchMode:` a mode.
      The agent and its settings stay. A mode the agent cannot run in is refused with the reason
      (`GtLAgentLaunchMode>>#refusalToRun:`). Without an agent, the first offered agent starts from its defaults.
    - The older names forward: `useAgentChoice:` = `useRunModeChoice:`, whose older keys `#claude` and
      `#claudeThroughAcp` give Claude Code again; `useClaudeInTerminal`, `useClaudeThroughAcp` = Claude Code in that
      mode, like `useCodexInTerminal`, `useCodexThroughAcp` and `useCodexIn:` for Codex. `agentKindChoice` and
      `runModeChoice` (older `agentChoice`) answer the keys.
  - **Edits of one agent** are refused with the reason for a request of another agent ("the agent of this request is
    not Claude Code: it has no Claude settings"): the `claude…` and `bedrock…` edits and `useClaudeSetupChoice:`;
    the Codex edits `useCodexSetupChoice:`, `codexHome:`, `codexModel:`, `codexReasoningEffort:`,
    `codexApprovalPolicy:`, `codexSandbox:` and `codexWebSearch:`.
  - **Setup choices** (DEC-51, DEC-57): `useClaudeSetupChoice:` and `useCodexSetupChoice:` take only an offered
    type (`GtLWorkbench>>#offeredSetupTypeChoicesOf:`) and refuse another with the setting's name; an older name is
    mapped first (`#agentFolder` and `#plain` are `#none` for Claude), and anything that is no name is refused as
    well ("Claude Code: no Claude settings type is offered as #x: choose one of #bedrock, #none").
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
  - `offeredChoicesOf:` lists what each choice edit takes, as key -> label, for the roles `#agentKind`, `#runMode`
    (older name `#agent`), `#imageSource`, `#window`, `#claudeSetup`, `#mcpDelivery`, `#agentConfigurationSource`,
    `#codeSync`, `#permissionMode`, `#codexSetup`, `#codexReasoningEffort`, `#codexApprovalPolicy` and
    `#codexSandbox`. It follows the request: a Codex request offers no Claude setup or permission mode, a Claude
    request no Codex choice, and the setup choices are only the offered ones.
  - `continuableConversations` lists the conversations the agent can continue.
  - `validate` asks every strategy, the naming policy and the port allocator. `notes` gives what does not refuse
    Create but should be seen, such as a skill page that does not exist.
  - `spec` answers the resolved spec.
  - `createPlan` answers a `GtLWorkSessionCreatePlan`: the exact Create operation, inspectable before it runs. Run
    refuses it when the request changed since.
  - Every field of the New session form is one of these edits, so a script or a client's own UI can make the same
    request (section 4.19 *Programmatic use*).
- **`GtLWorkSessionSpec`** is the resolved plan. It is frozen at Create and never rebuilt from a profile. It has two
  groups:
  - *image*, what the session image reads and runs: image source, services, startup steps, code sync, bootstrap
    packages, VM mode, initial worlds;
  - *agent*, what the manager starts: agent kind, launch mode, terminal application, agent environment, configuration
    parts, agent folder policy and agent folder, manager hooks, MCP servers, disabled MCP services.

  Environment variables are stored by name and source, never by value. Of the MCP servers the spec keeps only those the
  image does not serve.
- **`GtLWorkSessionDescriptor`** is `session.json`. The manager is its only writer; the session image only reads it.
  Concurrent writers of the manager merge by key (`GtLPersistedMerge`): the value on disk wins for a key unless this
  object changed that key since it read it.
- **`GtLWorkbenchStrategy`** is the root of every persisted part (DEC-14).
  - A record is `type` + parameters, never a class name. Types are per role.
  - `GtLStrategyTypes` resolves a record by type or alias.
  - A record no class reads becomes a `GtLUnresolvedStrategy` that keeps it verbatim, and as a startup step it fails.
  - Unknown keys survive through `TGtLKeepsUnknownKeys`.
  - A client type uses a `vendor.name` namespace.
  - The Strategy types view of the workbench lists the roles and types.
- **`GtLWorkSession`** is one row, identified by its folder.
  - It has an installation and its `GtLImageController`, its services (`GtLWorkSessionService`), its agent part
    (`GtLWorkSessionAgent`), its appearance (`GtLWorkSessionAppearance`, from the fixed `GtLWorkSessionColorPalette`),
    its queue, its facts and its journal.
  - Its mutex is shared by its operations and the monitor.
  - Once its folder went to trash, nothing is written any more.
  - Its title is the user's title, else the agent's (its rename, then its AI title), else the first prompt, else its
    name. Only the user's title is persisted; `rename:` sets it, and a read-only manager refuses it.
- **Naming.**
  - `GtLWorkSessionNamingPolicy` names folders `session-<yyyymmdd>-<hhmm>-<4 base-36>` whatever the title. The title
    is shown, never used for the folder.
  - A folder name the user gives uses `GtLExplicitNamingPolicy`: `[a-z0-9-]`, at most 64 characters, refused when it
    exists, compared in Claude's slug form against `sessions/` and `agents/`.
  - Folders are created with an exclusive mkdir (DEC-25).
- **Agent folder policies:**
  - `GtLNewAgentFolderPolicy`: a new folder under `agents/`, named like the work session;
  - `GtLInsideSessionAgentFolderPolicy`: inside the session folder;
  - `GtLExistingAgentFolderPolicy`: an existing folder, never deleted with the session.
- **Deletion.** `GtLWorkSessionDeletion` runs in this order:
  1. guards on fresh state;
  2. a rename to `trash/<name>-<id>`, which is the commit point;
  3. the trust and agent-folder rules;
  4. the tree delete (`GtLSafeDeletion`, links removed as links).

  Work that exists nowhere else makes the Delete plan lossy: uncommitted git work (`GtLRepositoryWork`), or the image's own
  Epicea work (section 4.14 *The session's own work*). The UI shows the loss and waits for Run; the MCP tools and `deleteUnlessItLosesWork` refuse it; a script's
  `delete` runs the plan it builds, as `submitOperation:` does (rule 22). An
  agent folder another session uses is never touched. A trash marker (`GtLTrashEntry`) lets the lease holder finish an
  interrupted delete. Delete frees the session's ports and forgets its category.

### 4.3 Operations, plans, steps, traces and the journal

- **`GtLOperationRegistry`** is the one list of implemented kinds. Kinds are class-side methods of `GtLOperationKind`
  with `<gtLWorkbenchOperationKind: n>`. A client adds kinds the same way. Each kind has:
  - a key and a label;
  - a gate: the states that allow it, and its `GtLOperationCondition`s;
  - a builder, a block that asks a step builder to add the steps;
  - optional default arguments;
  - flags: toolbar action, lifecycle action, starts an image, destructive, shows its plan (its menu item ends with
    "…").
- **Built-in kinds:**
  - create, retry;
  - Start image, Start with a GT window, Stop image, Stop without saving, Kill image, Shut down;
  - Interrupt the busy process, Suspend the restored processes;
  - Reallocate ports, Start MCP server;
  - New conversation, Continue the conversation, Start and continue, Stop agent, Answer permission;
  - Open a GT window, Close all worlds, Resume after a self-update;
  - Refresh configuration, Debug (startup), Open folder;
  - Refresh image, Update image, Change workbench code;
  - Delete, Delete with agent folder.
- **`GtLOperationQueue`** admits one mutating operation per work session at a time. Admission needs the operation's gate, the
  lease and a place in the capacity. A refused operation answers its reason. A deleted work session refuses every
  operation ("this work session was deleted"). Cancel and probes are not queued.
- **`GtLWorkSessionOperation`** owns the processes its steps spawn until a step hands them over. When it fails or is
  cancelled, it stops what it still owns, so no VM is left behind. Its outcome is a `GtLOperationOutcome`: done,
  failed, cancelled, refused or interrupted. `GtLOperationRequester` records who asked: the toolbar, a menu, an MCP
  tool, the card, or the API.
- **Reacting to the end** (DEC-46).
  - `whenEnded:` runs a block once, however the operation ends (a refusal at admission too, at once when it ended
    already), and only after the probe that follows the end, so the status the block reads shows the effect. The
    work session counts its probes for this. When that probe failed, the block runs all the same and the status is
    stale (`GtLWorkSessionStatus>>#isStale`, `staleReason`).
  - A failing block is noted in `reactionFailures` and in the monitor's errors, never re-signalled.
  - `waitWithin:` blocks until the same moment and answers the outcome. Waits refuse the UI process, an operation
    never submitted and one another manager runs. A timeout signals `GtLWaitTimedOut` (with `lastSeen`); a target
    that cannot come signals `GtLWaitFailed`, its superclass.
  - The steps' own end hook is `addEndAction:`, private to the steps.
  - The UI uses `whenEnded:` too: the Permissions page (`GtLWorkSession>>#answerPermission:thenDo:`) and the Code sync
    page.
- **Step builders** are subclasses of `GtLOperationStepBuilder`. Each decides the steps of a family of kinds from the spec
  and the facts:
  - `GtLWorkSessionCreationStepBuilder`, `GtLImageStartStepBuilder`, `GtLImageStopStepBuilder`,
    `GtLImageRefreshStepBuilder`;
  - `GtLAgentStartStepBuilder`, `GtLAgentStopStepBuilder`, `GtLConversationImportStepBuilder`;
  - `GtLImageWorldsStepBuilder`, `GtLImageInterruptStepBuilder`, `GtLRestoredProcessSuspensionStepBuilder`;
  - `GtLServiceChangeStepBuilder`, `GtLCodeSyncChangeStepBuilder`, `GtLProblemInspectionStepBuilder`.

  A step can be marked as a guard (it only checks) or as the commit point (stopping after it no longer undoes the
  operation), and it has an intent. Menus show a kind's plan before it runs; kinds that lose work show it first
  (`GtLWorkSessionAction`).
- **`GtLOperationScheduler`:**
  - `GtLBackgroundScheduler` (real): one background process per operation, so the UI and the MCP tools never wait;
  - `GtLSynchronousScheduler`, `GtLSteppedScheduler`, `GtLRecordingScheduler`, `GtLDeferringScheduler` (examples).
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
- **`GtLWorkSessionJournal`** is `journal.jsonl` in the session folder, append-only. It has one JSON line per
  operation start, step end and operation end, and per observed state change. Only the lease holder writes it. Read
  back, it rebuilds the operations with their steps and traces after a manager restart. The workbench has its own
  `journal.jsonl` at the root, `GtLWorkbenchJournal` (`GtLWorkbench>>#journal`): `GtLWorkbench>>#journalLines` answers its
  lines, and the Journal view (`GtLWorkbench>>#journalRows`) shows its unreadable lines and failed writes first, as
  problems. Both journals append through `GtLJsonLinesFile`, which keeps a torn last line a line of its own.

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
  disagree. The Actions view explains every refusal (its columns Action, Allowed, A click, Why not).
  - Scripts compare states through the status: `isInState:`, `isInAgentState:` and `isInState:agentState:`, with the
    keys the waits take. A state object does not equal its key.
  - A status is *stale* when the last probe failed (`isStale`, `staleReason`): it still shows the facts before it.
- **Waits on a work session** (DEC-46): `waitUntilState:within:`, `waitUntilAgentState:within:` and
  `waitUntilState:agentState:within:` answer the status. They first follow the operation in flight, or the last one
  submitted while its end is not told yet (`followedOperation`), so an agent-state wait after a prompt never answers
  with the answer from before it, and an earlier refusal or failure never decides a wait. They test only a status that
  is not stale. An unknown key, an agent state of a work session without an agent, or a target that can no longer
  come signals `GtLWaitFailed` at once. The manager tool `waitUntilWorkSession` delegates to them.
- **`GtLGlanceStatus`** is the badge: busy, not probed, failed, not responding, starting, stopped, agent unknown, asked
  you, working, ready for input, done, idle. Ordered rules derive it (`GtLGlanceStatus class>>rules`). Each kind has a
  reserved colour that no session colour uses.
- **`GtLImageCrash` and `GtLImageQuit`.** An image that ended while no operation stopped it is a crash: crash reports,
  `PharoDebug.log` and the log tail. An image that quit by itself is a quit, because its status says `quitting`. The
  Stopped row shows the reason until the next start.

### 4.5 Image sources and installations

`GtLImageSource` validates itself, resolves its parameters into the spec, adds provisioning steps to Create and Retry,
tells the version and whether the session owns the installation, and says what it knows of the image's workbench code
(`sessionImageCodeIn:`).

| Source | What it does |
|---|---|
| `GtLReleaseImageSource` | A GitHub release (`feenkcom/gtoolkit`), downloaded once into `downloads/` with curl (`GtLCachedDownload`: single flight, temp name then rename, `.sha256` checked when published), unpacked into `image/` |
| `GtLLocalBuildImageSource` | `gt-installer local-build` (what `mac.sh` runs), with its own Iceberg repositories. The installer is downloaded once per tag, and its stage lines are the progress |
| `GtLCopyInstallationImageSource` | A copy of an installation that is not running. Its `GtLCopyPlan` says what is copied (APFS clone with `cp -c`, else chunked with progress, `GtLFileCopier`), linked (shared on purpose, for example a Lepiter database), linked file by file, or skipped. `GtLPreCopyHook`s run first |
| `GtLExistingInstallationImageSource` | An existing installation registered in place, never deleted |
| `GtLBlockImageSource` | A block: a client's own mechanism, or fakes |

- **`GtLImageInstallation`** records the build kind, origin, version (`GtLInstallationVersion`: `gtoolkit.yaml`, the
  gtoolkit commit, the repository count) and ownership.
- **`GtLVersionComparison`** compares an installation's release with the manager's.
- **`GtLImageRefreshStepBuilder`** builds Refresh image and Update image.
  - It provisions `image.new`, then swaps by renames only. Nothing is removed before the new image exists.
  - The kept parts (`keptOnRefresh`) move into the new image.
  - Refresh and Update carry the session's own Epicea work into the new image (`GtLCarriedWork`).

### 4.6 Session image start

- **`GtLImageStartStepBuilder`** builds the steps of Create, Retry, Start image, Continue and Update. In order:
  1. check that no image of the installation runs (`GtLImageController>>installationLiveClaims`);
  2. reserve ports;
  3. write `startup.st` (`GtLStartupScript`);
  4. spawn the VM: identity recorded at once, `workbench.lock` (`GtLInstallationLock`) created exclusively;
  5. wait until `startup-status.json` says ready;
  6. connect and verify the control channel.

  The manager hooks run around these steps.
- **`startup.st`.**
  1. Its code-sync block asks the spec's code sync whether to load the manager's packages (section 4.15 *Code sync and
     the image contract*).
  2. It loads them with one `MCMultiPackageLoader`.
  3. It runs `GtLStartupRun` on the descriptor.

  Any error, a code-sync refusal too, writes a failed status itself, so the manager does not wait for the timeout. An
  image whose code is already in place can also start through `GtLWorkSessionCommandLineHandler` (`gtWorkSession
  --descriptor=`).
- **`GtLStartupRun`** runs the spec's `GtLStartupStep`s once per VM session.
  - It writes `logs/startup.log` and the status `GtLImageStatus`: state, steps, identity, bound ports, code
    digest, code version, contract, heartbeat.
  - A step is fatal or best effort. Ready means every fatal step is done.
  - Its watchdog (`GtLImageWatchdog`) writes `pulse.json` (`GtLImagePulse`).
- **Built-in startup steps:**
  - `GtLStopDuplicateServersStep`: stops servers inherited from the image it was copied from;
  - `GtLStartMcpServerStep`: the MCP service, a `GtLSessionMcpServer` on a `GtLGuardedHttpServer`;
  - `GtLStartPharoLinkStep`: the control service;
  - `GtLMarkWorldsStep`: window title, tint, top-bar label (`GtLWorldMarking`);
  - `GtLApplySentChangesStep`: replays, once, the files of the session's own work recorded in `changes/sent.json`;
  - `GtLWriteAgentConfigurationStep`: the image writes the agent folder (section 4.9 *The agent folder, its writers and
    ownership records*);
  - `GtLBlockStartupStep`: a client's block, for example a sandbox step.
- **Port fallback.** A service whose requested port is taken falls back to the free ports of its kind's range that the
  port plan does not avoid (`GtLStartupRun>>candidatePortsFor:`, `GtLSessionImageEnvironment`).
- **Window choice.** `GtLWindowChoice` is a closed catalogue of `vmMode` and `initialWorlds`:
  - A GT window (`#gtWindow`);
  - No window (open one later) (`#windowLater`): an interactive VM with no world;
  - Headless (never a window) (`#headless`).

  Open a GT window opens a marked world later. Start with a GT window starts a stopped headless session with one.
- **Not responding.** A silent pulse makes the state Not responding after `unresponsiveAfter`. `GtLImageOsState` tells
  why: VM stopped, busy at the timer's priority, or blocked in a call. Interrupt the busy process (`GtLImageInterruptStepBuilder`)
  asks the watchdog, through a file, to suspend the process that keeps the image busy (`GtLInterruptedProcess`). The
  Processes view then offers Resume or Terminate.
- **Restored processes.** Processes that a saved image brought back can be suspended at start and held for Resume or
  Terminate (`GtLRestoredProcessSuspensionStepBuilder`).
- **Stopping** (DEC-63). Stop image, Shut down and Stop all save when the image can (`GtLImageStopStepBuilder`: a ready
  image behind a verified channel saves and quits), else they quit without saving and keep the session's own Epicea work
  for the next start (`GtLUnsavedWork`). Stop without saving (`#stopImageWithoutSaving`, Lifecycle › Image, its plan
  shown first) always quits without saving and keeps that work too; its plan says that the rest of what changed in
  the image since its latest save is lost. Every stop runs the manager hooks' before-stop steps right before it quits
  the image. Kill never saves and says what it loses. Whether to save is a choice of each stop, not a setting of the
  session.

### 4.7 The control channel

- `GtLControlChannelKind` makes channels. `GtLPharoLinkChannelKind` and `GtLPharoLinkControlChannel` are the only real
  kind (DEC-03).
- `GtLControlChannel` evaluates clean block sources with a timeout, in a protected process, and answers a
  `GtLRemoteResult`: a value, an error or a time out. A failure is never a debugger in the manager.
- After connecting, the channel verifies the identity of the image: the remote image directory and the VM session id.
- `GtLChannelConnector` is the seam. `GtLFakeChannelConnector` and `GtLFakeControlChannel` stand in for it in examples.
- The channel is used for:
  - saving and quitting;
  - opening and closing worlds and re-marking them;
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
    (`prepareAgentFolderFor:in:`, `launchOwnedFilesFor:`);
  - the command lines of a new and a resumed conversation (`terminalCommandLineFor:conversation:in:continuing:`,
    `resumeLineFor:in:`), the variables of a launch (`launchVariablesIn:`), its MCP configuration and deliveries
    (`mcpConfigurationFor:in:`, `mcpDeliveryChoicesIn:`, `useMcpDeliveryChoice:among:in:`, `mcpDeliveryNoteIn:`;
    the form's offer is `offeredMcpDeliveryChoicesFor:in:`);
  - how a conversation gets its id (`identityModeIn:`, `capturedIdentityOf:in:`), its state without hooks
    (`liveness:of:in:`), its hook events (`eventKindOfHookNamed:data:`, `installedHookEvents`), where its transcript is
    (`transcriptFileFor:in:`) and how it is read (`transcriptReaderFor:`);
  - the trust of a folder (`trust:in:`, `untrust:in:`), the conversations of its own store
    (`continuableConversationsFor:`, `importConversation:into:`), whether it runs through ACP (`runsThroughAcp`,
    `acpClientClassName`, `acpAdapter`), whether it can run the manager's own agent (`canRunTheManagerAgent`);
  - its form sections (`formSectionsFor:`, section 5 *The user interface*), its setup types (below), the nouns the
    shared texts use for them (`setupTypeNoun`, `setupTypesNoun`, `setupRowLabel`; Claude Code: "Claude settings
    type", "Claude settings types", "How Claude Code runs"; Codex: "sign-in type"), the texts of how it runs
    (`setupLongTextFor:in:` for the Overview row, `setupShortTextFor:in:` for the header and the summaries), the object
    its Setup row opens (`inspectableSetupFor:in:`) and how the manager tools name it
    (`GtLAgentKind class>>#toolName`: `claude`, `codex`).
- `GtLCodingAgentKind` (abstract) is a kind that is a coding agent's command-line program. It holds `settings` (a
  `GtLAgentSettings`) and `setup` (its setup: the Claude setup, or Codex's sign-in type), and does what runs the same
  for each: giving a kind without a setup its first one, once (`GtLAgentKind>>#completeIn:` sends
  `completeIn:environment:`, which uses the hook
  `newSetupIn:environment:`: the first offered type), then letting the setup complete itself each time, the notes of
  a type no longer offered, the command line of a launch with the settings' arguments, the spec record.
- `GtLClaudeCodeAgentKind` (type `claudeCode`, executable `claude`) adds `mcpDelivery` (`GtLMcpDelivery`) and
  `setsAgentColor` (`/color` for a Terminal run without a prompt). It is the only kind that runs the manager agent.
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
  colour, no sub-agents, no Bedrock, not the manager agent.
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
| `GtLNoSettingsClaudeSetup` (choice `none`, record type `agentFolder`, "None: the Claude folder's and the project's own settings", short "no settings written", type label "None") | The default. Writes no key, sets no variable but the Claude folder's, removes none: variables inherited from the manager or a shell profile (such as `CLAUDE_CODE_USE_BEDROCK`) still reach Claude Code, and the Environment view lists them. Its notes name the provider keys an existing agent folder sets. It offers Log in (`offersLogin`). Its record type and its name in `settings.json` stay `agentFolder` (`offerSettingName`), which older session images and managers know; it reads the removed older type `plain` with its folder (`jsonTypeAliases`) |
| `GtLBedrockClaudeSetup` (`bedrock`, "Bedrock") | Writes `CLAUDE_CODE_USE_BEDROCK=1`, the AWS profile and region, the model id per family and `awsAuthRefresh` into `.claude/settings.local.json` (or `.claude/settings.json`, `settingsFile`). Missing values come from the workbench's Bedrock settings, then `~/.aws/config` of the agent home (`GtLAwsConfiguration`: the only profile, else the first SSO one, else default), then the model ids of the region (`modelIdsCompletedByTheRegion`); never from the Claude folder's `settings.json`. The region check still counts a region given there or in the agent folder's own settings (`isAwsValue:givenIn:folder:`), since Claude Code reads it; without one it refuses with "Claude Code through Bedrock needs an AWS region, …: type one here, or choose None: the Claude folder's and the project's own settings" (the last part only where None is offered). Since the agent folder's `settings.local.json` comes first, Bedrock chosen on a Claude folder that has Bedrock settings of its own replaces their profile, region and model ids; such a folder is run with None. No Log in |
| `GtLAbstractBedrockClaudeSetup` | The root for a client's own Bedrock variant |
| `GtLExampleGatewayClaudeSetup` (`example.gateway`, examples only) | A client kind that sets `ANTHROPIC_BASE_URL` and removes the Bedrock variables |

The choices are `#none` and `#bedrock`; `#agentFolder` (the record type) and `#plain` are older names of None
(`GtLAgentSetup class>>#setupTypeAliases`, from `GtLClaudeSetup class>>#otherSetupTypeNames`).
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
  `GtLManagerAgent>>#claudeLogin` is the same login for the manager agent's spec, on the same terms (section 4.17).
- **Older `plain` records.** The type `plain` (Claude Code on `<agent home>/.claude-plain` with Bedrock turned off) was
  removed. Its records read as None with their stored folder and are written back as `agentFolder`; a new None record is
  the record an earlier workbench wrote for the same values. A plain record's configuration digest differs from a new
  None record's, so a new work session cannot share an agent folder that a plain one configured (refused as for any
  other configuration). The Bedrock-off key `env.CLAUDE_CODE_USE_BEDROCK=0` that plain wrote is an owned key: the
  manager drops it at Refresh configuration or Delete, a session image when newer code reaches it (an image with older
  code keeps writing it until then).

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
| `GtLCodexHomeConfigSetup` (`codexHome`, "Model from the Codex home"; older type `agentFolder` read as an alias) | Leaves the model, the effort and the provider to the Codex home's `config.toml`: no model flag, no model key. Approvals and sandbox are still the request's |

A Bedrock type for Codex would be one more subclass with its own variables and keys; there is none now (DEC-51).

**Setup types offered** (DEC-51). A coding agent kind names its root class (`setupTypeRoot`), its setting
(`setupTypesSettingKey`) and its defaults (`defaultSetupTypes`); its types are the registered form choices under the
root (`setupTypeClasses`, without the example-only ones), and each type names its older names (`setupTypeAliases`)
and the name `settings.json` keeps it by (`offerSettingName`). `GtLAgentKind class>>#currentSetupTypeNameOf:` maps a
name to the current one, and `currentSetupTypeNamesOf:` a list, each once.
`GtLWorkbench>>#offeredSetupTypeClassesOf:` answers the types the setting lists, in its order, then the example-only
types where the workbench names them. A new request takes the first one (`GtLCodingAgentKind>>#newSetupIn:environment:`). The
form, the Settings view and the tools show only offered types; a kept type that is not offered is shown with "(not
offered by this workbench)" (`setupTypeTextIn:`) and still runs. For Claude Code the machinery is the same and only
its texts differ: what it offers are the Claude settings the workbench can write for a session, not sign-in types.
The selectors say setup type for both agents; only the settings keys keep the older name: `claudeSignInTypes` and
`codexSignInTypes` (older settings files and scripts use them).
- The agent's environment (`GtLAgentEnvironment`, `GtLAgentEnvironmentEntry`) is resolved at launch
  (`GtLWorkbench>>resolvedAgentEnvironmentFor:`).
- Values go into a 0600 file in a 0700 folder (`GtLAgentEnvironmentFile`), which the wrapper reads and deletes before
  the agent starts. No value is written into a wrapper, a trace or a journal.
- The agent's HOME comes from the user database, never from `$HOME` (`GtLUserAccount`).

**Launch modes.** `GtLAgentLaunchMode` gives a mode's capabilities, launch steps, identity mode, liveness, stop and
abandon, and resume line.

| Mode | How |
|---|---|
| `GtLTerminalLaunchMode` (`#terminal`) | Trusts the agent folder (`trustsTheAgentFolder`), opens a terminal (`GtLTerminalApplication`; `GtLMacTerminalApplication` on macOS) with a `GtLAgentWrapperScript`, and waits for the agent's pid file. Claude Code: the conversation id is pre-assigned with `--session-id`; continue uses `--resume`. Codex: `codex -C <folder> …`, the id is captured (below); continue is `codex resume <id> -C <folder> …` |
| `GtLAcpLaunchMode` (`#acp`) | Provisions the kind's adapter once per pinned version (`GtLAgentKind>>#acpAdapter`, `GtLAcpAdapter`, npm, under `downloads/acp/`): `claude-agent-acp` 0.114.0 or `@agentclientprotocol/codex-acp` 2.14.1 (`GtLAcpAdapter class>>#codexAcp`). Then it drives `GtLAcpSessionDriver` in the session image through the channel, which opens the ACP tab with the client the request names (`client`: `GtLACPClaudeCodeClient` or `GtLACPCodexClient`, `acpClientClassName`). An image without that client, or whose older driver cannot read client names, is refused before launch (`checkImageCanDriveAcpIn:`). The identity is captured from the adapter's session id (for Codex the thread id, which is also the rollout's), and liveness comes through the channel. Without a world the tab opens later (`addOpenGtWindowStepsTo:for:`). Until then, permissions and questions are answered from the workbench (`GtLPermissionsPage`, `GtLPendingPermission`, `GtLPendingQuestion`, `GtLPermissionAnswer`, `GtLQuestionAnswer`). Continue is a new run that loads the conversation by id, allowed only while the agent waits |
| `GtLDetachedLaunchMode` | The wrapper as a detached background process with no terminal: the script agents of the examples (workers have no agent, `GtLNoAgentLaunchMode`). Its run mode is reported as `detached`; the form does not offer it |
| `GtLNoAgentLaunchMode` | No agent (workers, image only). It is the null object of every work session without an agent, also of older descriptors that name no launch mode (`GtLWorkSession>>launchMode`, `GtLWorkSessionSpec>>launchModeOrNoAgent`): every agent call (`sendPrompt:`, `continueConversationWith:`, Continue, `answerPermission:`, `stopAgent`, `pendingRequestsThen:`) answers "this work session has no agent" in every state |

- `GtLAgentStartStepBuilder` builds the launch steps. The run is recorded as pending first, a run still pending at the end
  fails, and the manager hooks run after the launch.
- `GtLAgentLaunch` names the prompt, resume and MCP service. Its default service is the last run's, else the image's
  first.
- `GtLWorkSession>>sendPrompt:` is what the Chat's Send does: it continues the current conversation when the state
  allows it, starting a stopped image first (Continue), else starts a new one. It is refused while a Terminal run is
  alive (Claude Code or Codex). `launchAgent:` always starts a new conversation, `continueConversationWith:` always continues the current one.
  An ACP prompt marks the run `#prompted` at the manager's time.
- Only *gone* ends a run. *Unknown* keeps it (`GtLAgentLiveness`).

**Codex identity and state** (DEC-53). Codex takes no id at launch, so it is captured (`#captured` in both run modes):
- in Terminal, from the SessionStart hook record when the folder has the workbench's hooks; otherwise each monitor
  tick asks the kind (`GtLWorkbenchMonitor>>#captureIdentities`, `GtLWorkSession>>#captureIdentity`,
  `GtLCodexAgentKind>>#capturedIdentityOf:in:`). `GtLCodexHome>>#sessionStartedIn:since:until:excluding:` reads only
  the day folders from the day before the launch to the day after now, at most a week of them
  (`GtLCodexHome>>#dayFoldersFrom:to:`; Codex files a session under its own local date,
  and the manager image keeps the zone it started with), only rollouts changed since, up to their `session_meta`, and takes
  the oldest top-level session whose `cwd` is the agent folder, started since the launch (with a clock margin), of an
  id no other conversation of the workbench has. A run that ended before its rollout was found is scanned once more
  (`GtLWorkbenchMonitor>>#takesTheLastIdentityScanOf:`);
- through ACP, from the adapter's session id.

Without hook records the state follows the rollout (`GtLCodexAgentKind>>#liveness:of:in:`): a task started and not
completed is working, else the agent waits for you. Permission prompts are not seen in Terminal then; through ACP they
reach the workbench as for Claude.

**MCP delivery.** These are DEC-19 and DEC-20. Codex has one delivery (`GtLCodexMcpDelivery`, the choice `#codexConfig`
in both launch modes: the agent folder's `.codex/config.toml` in Terminal, "In the ACP request" through ACP), so the form
shows its line, not a choice.

| Claude Code delivery | Terminal | ACP |
|---|---|---|
| `GtLStrictRunMcpDelivery` (default) | `--mcp-config <session>/mcp-<launchId>.json --strict-mcp-config`: only the run's servers | the request carries the run's servers (no strict) |
| `GtLRunMcpDelivery` | `--mcp-config` without strict; a run server wins over a folder server of the same name | as above |
| `GtLFolderMcpDelivery` | the run's servers are written into the folder's `.mcp.json`, in the group `mcpDelivery/<work session>`, and enabled in `settings.local.json`, before each launch | nothing in the request; the adapter reads `.mcp.json` |

- **MCP servers.** `GtLMcpServerConfiguration` has three kinds:
  - `GtLSessionImageMcpServer`: one per MCP service of the image, never stored;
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

**Conversations, transcripts, activity.**
- `GtLWorkSessionAgent` holds the conversations (`GtLAgentConversation`) and their runs (`GtLAgentRun`, with
  `GtLLaunchOutcome`, `GtLAgentEvent`).
- The transcript is the source of activity (DEC-05): Claude's JSONL file in `projects/<slug>/<id>.jsonl` of the Claude
  folder, or the Codex rollout in `$CODEX_HOME/sessions/YYYY/MM/DD/rollout-<time>-<id>.jsonl` (the hook's
  `transcript_path`, else found by id, `GtLCodexHome>>#rolloutOf:`).
  - `GtLTranscript` owns the file, its reader, the activity and the persisted snapshot; it reads under its lock (taken
    per chunk; a work session's mutex is taken before it) and announces `GtLTranscriptRead`.
  - `GtLAgentTranscriptReader` reads it incrementally, by byte offset, in bounded chunks, and resets on truncation; a
    file replaced by a longer one is read again from its start when its first 1024 bytes changed. Its
    subclasses know the agent's records and feed the activity's neutral API (`consumeRecord:into:`): `GtLClaudeTranscriptReader`, and `GtLCodexTranscriptReader`
    over gt4llm's `GtLACPCodexRolloutEntry` (`session_meta`, `turn_context`, task started and complete, prompts,
    answers, function, custom, command and MCP tool calls with their outputs, MCP calls named
    `mcp__<server>__<tool>`, token counts as running totals, the context window). Codex records a prompt, an answer
    and a tool call twice (a response item and an event), so it keeps each once: an answer text that is the same as
    the turn's last text is that text again, and the same words after another text are a text of their own; prompts
    come from the `UserMessage` items once the rollout has them, and the injected `# AGENTS.md instructions for …` and
    `<…>` context messages are never prompts.
  - Claude Code's user texts: a text that starts with a tag is a prompt unless Claude Code wrote it, in a tag of its
    own (`GtLClaudeTranscriptReader class>>#injectedTagNames`: local command output and caveat, command, bash, system
    reminder, prompt-submit hook, task notification); a record marked `isMeta`, and the summary Claude Code writes
    when it compacts the conversation (`isCompactSummary`, after `/compact` or a full context), are no prompt. A slash
    command the user typed is a prompt `/name args` (`commandOf:`), and its turn is marked a command
    (`GtLAgentTurn>>#isCommand`). A command Claude Code runs itself, without the model (`/model`, `/cost`), then writes
    its output (`local-command-stdout`, `local-command-stderr`): that command's turn is no turn
    (`GtLAgentActivity>>#noteLocalCommand`), and such an output after a prompt removes nothing.
  - `GtLAgentActivity` collects the turns, the title, tokens per model, context size and agent colour; its prompts,
    tools and sub-agents are derived from the turns, and its messages are the prompts plus the agent's texts.
  - `GtLAgentTurn`, `GtLAgentToolCall` and `GtLAgentAnswer` are the chat. A turn's Texts view
    (`GtLAgentTurn>>#gtAnswerFor:`) shows the agent's texts as Markdown, styled by `GtLAnswerStyler` (`styledTexts`).
  - `GtLAgentConversation>>#lastAnswer` is the text of the last ended turn; the answer the latest run's event reported
    (the Stop hook's, an ACP turn end) comes first when it is newer (`GtLAgentRun>>#answersAfter:`). A turn has an
    answer only once the agent ended it (`GtLAgentConversation>>#hasEnded:`, `#endReasonOf:`), so the last answer may
    belong to an earlier prompt when the agent stopped or was interrupted in a later turn. The Last answer view, the
    card, the Chat, `nowText` and the manager tools' `lastAnswer` all read it (`GtLWorkSession>>#lastAnswer`).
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
    (`GtLACPExternalSessionStore>>#sessions`): the update time descending, then the id. The list is read in the
    background and refreshed after Create, after Delete and when its Spotter opens. Its `<gtSearch>` methods (DEC-49)
    find a conversation by title, id or recorded folder; a pasted id that the store has is offered too
    (`gtSearchByPastedIdFor:`), and the read problems are listed. For scripts,
    `conversationsOfDeletedFoldersOnly:matching:` narrows the list to the conversations whose folder is gone. The
    workbench keeps one per store.
  - `GtLClaudeFolderConversations` reads one Claude folder, the one the request runs with, and names it as the
    request does (`folderText`, `searchCaption`): as `~/…` against the agent's HOME, a relative folder as typed
    (`setFolderText:`). The workbench keeps one per folder text and HOME; `GtLCodexHomeConversations` the top-level
    sessions of a Codex
    home (gt4llm's `GtLACPCodexSessionStore`, titles from `session_index.jsonl`, a pasted id by its rollout's name).
  - The request's `continueConversation:` takes a `GtLConversationToContinue` (`GtLClaudeConversationToContinue`,
    `GtLCodexConversationToContinue`); `continueConversationWithId:` takes its id. A conversation that a work session
    of the workbench has is continued there; one whose owner's run is alive is refused with the reason
    (`GtLConversationToContinue>>#problemsFor:`), since the agents refuse to resume a conversation another process
    holds.
  - Claude Code: at Create, `GtLConversationImportStepBuilder` copies the latest transcript and its sidecar folder into the new
    agent folder's project before any process starts (`GtLClaudeCodeAgentKind>>#importConversation:into:`). Through ACP
    the other copies are renamed `<id>.superseded-<time>.jsonl`, unless `keepsOriginalTranscript`. Nothing is deleted.
  - Codex (DEC-55): nothing is copied (`GtLCodexAgentKind>>#importConversation:into:` records the rollout in place);
    the first run resumes the conversation by id in the new folder, `codex resume <id> -C <new folder>`, and Codex
    appends to the same rollout in the Codex home.
  - The conversation keeps its `origin`.

### 4.9 The agent folder, its writers and ownership records

- **`GtLAgentFolder`** (session package) is the agent's working directory with its manifest `.gtl-workbench.json`.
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
    links to as a file next to it. `resolvedIn:` reads the pages; the record keeps the resolved text, so a session
    image writes it from `session.json`. The name defaults to the title in the Agent Skills form (lowercase letters,
    digits, single hyphens, at most 64); a bad name or a description over 1,024 characters is a problem. A missing
    page writes nothing and is a note. The files are owned: Refresh writes the page's new text into a file the user
    did not change and keeps one the user edited. Its SKILL.md view shows the file.
- **Who writes it** (`GtLAgentConfigurationSource`, DEC-24):
  - `GtLManagerAgentConfigurationSource` (default): the manager writes at Create (`GtLAgentFolder>>prepareFor:`) and at
    Refresh configuration.
  - `GtLSessionImageAgentConfigurationSource`: the session image writes at every start, through a
    `GtLWriteAgentConfigurationStep` with the built-in `GtLWorkbenchAgentConfigurationWriter`. The image needs
    workbench code for this (`GtLWorkSessionSpec>>agentConfigurationProblems`).

  The choice is not a key. It is derived from the startup steps (`GtLWorkSessionSpec>>agentConfigurationSource`). Both
  writers go through one code path, so they write byte-identical folders. A profile can pin it.
- **Image writers.**
  - `GtLImageAgentConfigurationWriter` answers contributions as data, given a `GtLAgentConfigurationContext`. The
    contributions are `GtLAgentFileContribution`, `GtLClaudeSettingsEntry` and `GtLClaudeSettingsListEntry`.
  - `GtLRenderedFolderConfigurationWriter` lets a writer render a whole folder into a scratch folder and turns it into
    contributions.
  - `GtLAgentConfigurationPlan` decides each row (`GtLAgentConfigurationRow`: write, unchanged, share, keep, replace,
    remove) with the writer's own `GtLImageAgentFolderRecord` in `.gtl-image-configuration.json`. Identical entries of
    two records are co-owned.
  - With the built-in writer, a failure shows in the status. With a client writer it is fatal.
  - Mixed writers and duplicate writer types are refused.
- **Refresh configuration** (`GtLAgentFolderRefresh`) renders again and compares every owned file.
  - A stale file is backed up into the session folder and rewritten. A file the user edited or owns is never touched.
  - Keys the user removed are written again unless the folder sets them.
  - For an image writer, the running image is asked through the channel, with a dry run first
    (`GtLStartupRun>>rewriteAgentConfigurationDryRun:`).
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
    edited is kept, and the launch step says so. Refresh configuration keeps it until the next launch
    (`launchOwnedFilesFor:`, `GtLAgentConfigurationPlan>>#keepingLaunchOwnedFiles:`).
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
  (`GtLShellDialect`) writes the hook's input into `registry/` as `<launchId>.<event>.<epoch>-<pid>.json`, atomically
  with `cat` and `mv` (DEC-06).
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
    hooks and adds `--dangerously-bypass-hook-trust`). It is recorded because the session image also writes the agent
    folder and has no workbench settings.
  - The hook command is the same text in every folder (`GtLPosixShell>>#registryHookCommandFromEnvironmentFor:`): it
    reads the registry from `GTL_WORKBENCH_REGISTRY` (`GtLShellDialect class>>#registryVariableName`), which the
    launch sets (`GtLCodexAgentKind>>#launchVariablesIn:`), and the launch id from `GTL_WORKBENCH_LAUNCH_ID`; without
    the variable it does nothing. So a user who reviews the hooks once in `/hooks` reviews them for every folder.
  - Without hooks, no Codex record reaches the registry: the id and the state come from the rollout (section 4.8
    *Agents*).

### 4.11 The monitor

`GtLWorkbenchMonitor` is the only background worker of a workbench and the only one that probes. Its work:
- It probes each work session in its own protected process at `backgroundPriority`: ports, status files, identities,
  channels, pulse, crash reports. A probe that outlives `probeTimeout` is stopped.
- It probes the ports of all ranges, which validation reads instead of probing itself.
- It renews the lease.
- It consumes hook records.
- It captures the conversation id of a Codex run that has no hook record, from its rollout (section 4.8 *Agents*).
- It reads transcripts in bounded chunks per tick (`transcriptChunksPerTick`).
- It ends runs whose agent process is gone without a `SessionEnd`.
- It measures resources (`GtLWorkSessionResources`) into `measurements/`.
- It sweeps the trash.
- It re-reserves the ports of live images after a manager restart.

A manager that does not hold the lease runs its monitor but writes nothing: no hook records consumed, no ids
captured, no measurements, no sweep. A hook record is applied and persisted, then deleted; a record of a launch no
work session knows is kept for an hour (its session may not be scanned yet), then deleted. The monitor announces a
change after the record is applied, persisted and deleted (`GtLWorkbenchMonitor>>#announce:of:`); a failing subscriber
is noted as a monitor error. It announces every change of its own that way: the records it applied, a conversation id
it captured (`GtLWorkSession>>#captureIdentity`) and a same-second turn end it moved after its prompt
(`GtLWorkSession>>#moveSameSecondTurnEndAfterItsPrompt`); those methods only answer whether they changed something. An
element opened before a code load that is still subscribed with the selector the elements no longer use
(`TGtLUpdatesOnAnnouncements>>#onWorkSessionChanged:`) stops following the workbench and its work sessions at its next
announcement, whatever was announced; one made before a load that added slots to it gets its lock at its first update.
Through ACP, the session image's driver reports `completedPrompts` and `stopReason` in
`stateOf:`; the monitor records `#turnEnded` ("the ACP session ended its turn (<reason>)") when the count grows, for every
stop reason except `cancelled`, which marks the transcript's turn of the latest prompt interrupted. After a restart
the manager has seen no count yet (`GtLWorkbenchMonitor>>#isTurnEndIn:of:in:`): at its first probe, a session that does
not prompt and has ended prompts ends the turn of a run that has not ended one since it was asked; a session that
prompts then is counted from the next probe. A run that ended drops its count. Resources are measured
every 12 monitor periods.

Views, gates and manager tools read only what it cached. It announces per work session, only when something changed
(`GtLWorkSessionChanged`).

### 4.12 Ports

These are DEC-15 and DEC-16.
- There are three ranges, one per service kind (`GtLWorkbenchSettings>>portRangesByKind`): MCP 8300–8349, control
  9300–9349, other 9400–9449.
- `GtLPortAllocator` is the only source of ports. Choosing and reserving is one step under its mutex. A new port skips:
  - every claimed port (`GtLPortClaim`): reserved for a start, bound by a live image, or recorded by any work session,
    stopped and read-only ones included;
  - the manager tools' port.
- At Start a session keeps its recorded ports, unless another live session reserved one or a process holds it. A typed
  port stays where it was typed. Delete frees the ports.
- `GtLPortPlan` (in `session.json`) gives the image its fallback ports.
- Reallocate ports fixes a Conflict.
- `GtLPortProbe` checks that a port listens and that MCP answers JSON-RPC.
- The Ports view shows the claims, and shows a port two sessions claim as shared.

### 4.13 Files and formats

**Session folder** `sessions/<folder>/`:

| File | Written by | Format kind |
|---|---|---|
| `session.json` | manager | durable |
| `startup.st` | manager | — |
| `startup-status.json` | image | lenient (`protocolVersion`) |
| `pulse.json`, `interrupt-report.json` | image (watchdog) | no declared format |
| `journal.jsonl` | manager (lease holder) | line records |
| `logs/startup.log`, `logs/image.log` | image, VM | text |
| `mcp-<launchId>.json` (Claude's MCP configuration), `acp-<launchId>.json` (the ACP request) | manager | — , record |
| `launch-<launchId>.sh` (the wrapper), `prompt-<launchId>.md`, `run-<launchId>.pid` | manager (Terminal launch) | — |
| `changes/carried-<n>.ombu`, `changes/unsaved-<n>.ombu`, `changes/sent.json` | manager | Epicea / durable |
| `changes/reports/<vm>/<name>.report.json`, `changes/baselines/<vm>.json` | image | record |
| `image/` | image source | the GT installation (`workbench.lock` inside, owned by the manager) |

**Agent folder:** for Claude Code `CLAUDE.md`, `.claude/settings.json`, `.claude/settings.local.json`, `.mcp.json`,
`.claude/skills|agents|rules/`; for Codex `AGENTS.md`, `.agents/skills/`, `.codex/config.toml` and, when chosen,
`.codex/hooks.json` (TOML and JSON written whole, owned with their digest); for both `.gtl-workbench.json` (durable)
and `.gtl-image-configuration.json` (durable).

**Outside the root:** the trust entry in the `.claude.json` of the run's Claude folder, else `<agent home>/.claude.json` (Claude Code) or the appended
`[projects."<folder>"]` table in `$CODEX_HOME/config.toml` (Codex). Codex's rollouts stay in its Codex home.

**What the Codex support, the setup types and the Claude folder added to the formats** (all additive, no version raised):
- `settings.json`: `claudeSignInTypes`, `codexSignInTypes` (lists of type names), `codexWritesHooks`,
  `codexBypassesHookTrust`, `claudeFolder` (a path: absolute, or `~/…` in the agent home; a relative value read from
  the file takes the default, with the reason in the Settings view). A root without them reads the defaults: Bedrock is not offered and
  Claude Code runs on Claude's default folder (no migration, DEC-51, DEC-57). `claudeSignInTypes` keeps None as
  `agentFolder`, the name older managers know, so a manager with older code reading the same file still offers it;
  the older name `plain` reads as None and a repeated name counts once, and the file is written back as
  `agentFolder`, `bedrock`. A name the workbench does not know (from a newer one) is kept and ignored.
- `session.json`, Claude: the setup records of types `agentFolder` and `bedrock` keep their type and shape; the
  removed type `plain` reads as `agentFolder` with its `configDirectory`
  (`GtLNoSettingsClaudeSetup class>>#jsonTypeAliases`, section 4.8 *Agents*). The class of None was renamed; class
  names are not persisted.
- `session.json`: the agent kind's type `codex` (role `agentKind`); its `settings` (role `codexSettings`: `model`,
  `reasoningEffort`, `approvalPolicy`, `sandbox`, `webSearch`, and `writesHooks`, `bypassesHookTrust` once a request
  recorded them) and `setup` (role `codexSetup`: types `plain` and `codexHome`, with `codexHome`). The type
  `codexHome` reads its older name `agentFolder` as an alias (`GtLCodexHomeConfigSetup class>>#jsonTypeAliases`).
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
- **Every format is version 1 today** (the format reset, DEC-13). The mechanism stays.
- Durable files: `session.json`, `settings.json`, `categories.json`, the trash marker, `sent.json`,
  `.gtl-workbench.json`, `.gtl-image-configuration.json`.
- Record and lenient files: `startup-status.json`, baselines, apply reports, `agent-<port>.json`, hook records,
  `acp-<launchId>.json` (the ACP request; the driver refuses a newer one, `GtLAcpSessionDriver class>>requestFormat`).
- `GtLAtomicFile` writes with a temporary name and rename(2). `GtLOwnedLock` is created exclusively with link(2) and
  taken over by rename after a second read.

### 4.14 The session's own work

No code moves between images (DEC-62). Each session image commits and pushes from its own repositories
(`GtLRepositoryWork` refuses to delete unpushed work), and the workbench keeps the image's own Epicea work in that image.
An earlier design that sent the manager's changes to session images and gathered theirs back is archived outside this
repository.
- **Baselines.** At every start the image records the head of its Epicea store after the bootstrap and the replay as a
  `GtLEpiceaBaseline` (`changes/baselines/<vmSessionId>.json`): the session's own work of that VM session begins after
  it.
- **Own work.** `GtLWorkSessionEpiceaStores` reads it from the installation's `pharo-local/ombu-sessions` on disk, also
  when the image is stopped or crashed: per store, the code changes after its baseline, without the entries a replay
  logged.
- **Kept and carried.** Stop without saving, a Stop that cannot save and Kill keep the own work since the latest start
  (`GtLUnsavedWork`, `changes/unsaved-<n>.ombu`); Refresh image and Update image carry the own work since the first
  start into the new image (`GtLCarriedWork`, `changes/carried-<n>.ombu`). Each file is written with OmFileStore
  (`GtLEpiceaChangesFile`) and recorded in `changes/sent.json` (`GtLSentChanges`). The first one adds the replay step
  to the spec (`GtLWorkSession>>#ensureReplayAtStart:`); with Change workbench code, this is the only change of a spec
  after Create.
- **Replay.** `GtLApplySentChangesStep` applies each recorded file once and writes a `GtLChangesApplyReport`
  (`changes/reports/<vmSessionId>/<name>.report.json`); a change of a class the image lacks is skipped with its
  reason. `GtLHeldChanges` remembers what a saved image holds, so a start after a saved stop does not apply it again.
- **Delete.** The own work exists only in the image's stores: the Delete plan counts it as lost ("3 own Epicea changes
  (kept only in this image's Epicea stores)"), and the tools refuse such a plan.

### 4.15 Code sync and the image contract

- **`GtLCodeSync`** (DEC-28) says how the workbench code reaches a session image:

  | Code sync | What it does |
  |---|---|
  | `GtLPushCodeSync` | The manager's packages at every start where the image's code digest differs. The default for a copy of this manager image |
  | `GtLPushWhenOlderCodeSync` | The default everywhere else. Pushes only when the image's code version is older (or missing), or when it is the same version pushed by a manager with another digest. The image's own code is never replaced by the same or a lower version: no downgrade |
  | `GtLNoCodeSync` | The image keeps its own code. Refused for an image known to have none |

- **The load decision.** The one rule is `loadDecisionSourceWithDigest:`, plain code that answers `#load`, `#keep` or
  `#refuse`.
  - `startup.st` evaluates it in the session image before any workbench code runs there.
  - The manager evaluates the same rule against a `GtLSessionImageCode` (`decisionFor:`), for the form (`outcomeFor:`)
    and for validation (`problemsWith:`).
  - Change workbench code (`GtLCodeSyncChangeStepBuilder`, `GtLCodeSyncPage`) changes it for a stopped session.
- **Code version.** `GtLStartupRun class>>codeVersion` is 3. It numbers the workbench code an image carries, counting
  what the manager relies on in the image: the `session.json` it reads (format 1), the status and files it writes, the
  code the manager evaluates there. It is raised by one when that changes, not at every change of the code; the
  digest tells two loads of one version apart. Code from before code versions counts as 0.
  - The Codex support kept version 3: the ACP request's new key `client` is additive, and the manager sends a request
    for another client than Claude Code's only to a driver that reads it (`GtLAcpLaunchMode>>#checkImageCanDriveAcpIn:`
    asks the image for `GtLAcpSessionDriver class>>#defaultClientClassName`). An image that keeps older workbench code
    runs Claude Code through ACP as before, and refuses Codex through ACP with the reason.
- **What the manager knows.** `GtLManagerGtBase` is the manager's GT release and whether that GT ships the workbench.
  GT ships it when GT's own baselines load it: `BaselineOfGToolkit`, or a baseline it names in turn, names the
  workbench's baseline or one of its two packages (`GtLManagerGtBase class>>#gtShipsTheWorkbenchFrom:listing:`, over
  the names each loaded baseline's spec lists, `namesListedByBaselineOf:`; a baseline whose spec cannot be read is
  skipped, `namesListedBy:`). `BaselineOfGt4LlmWorkbench` loaded beside
  GT does not count; without `BaselineOfGToolkit` the answer is unknown (nil), and the manager then knows nothing of any
  release. A release that is not newer than a GT that does not ship it carries no workbench code. `firstReleaseWithWorkbench` decides the defaults
  for releases: the code sync, and who writes the agent folder.
- **Bootstrap export.** `GtLBootstrapExport` is the immutable Tonel export the image loads (`exports/<digest>/`).
  `GtLPackageExporter` keeps it in memory while the code is unchanged.

- **The texts say what the number is.** The form, the Code sync page and the image code's views say "the manager's
  workbench code at code version 3" and "workbench code at code version 2" (`GtLCodeSync>>#managerCodeText`,
  `GtLSessionImageCode>>#description`). The Code view of an image's code and the tooltip of the form's "Workbench code in the image"
  caption explain the number (`GtLSessionImageCode class>>#codeVersionExplanation`). A click on a row of the Code sync
  page opens the image's code.

- **`GtLImageContract`** names, with one `GtLImageContractPart` per part, the declared format of each file one side
  writes for the other, and the code version.
  - The status writes the contract.
  - Readers decide by the parts' formats: newer additive files are read when they declare `compatibleFormat`.
  - A part a newer workbench added is ignored (`unknownNamed:`).
  - Delete is refused for an incompatible newer image manifest.

### 4.16 The platform seam

- **`GtLPlatform`** (session package; manager extensions) is the operating system as the workbench needs it (DEC-27):
  - process ids and start times;
  - the expression a startup script evaluates for its pid (`currentProcessIdSource`);
  - the shell (`GtLShellDialect`);
  - the default terminal;
  - the account's home;
  - the names of GT downloads;
  - Claude's trust key of a folder.
- `GtLPosixPlatform` (macOS and Linux) is the only real platform, with `GtLPosixShell` (`/bin/sh`).
- The manager takes its platform from its environment (`GtLWorkbenchEnvironment>>platform:`). A session image takes
  `GtLPlatform current`, which a client may set (`current:`).
- `GtLExampleOtherPlatform` and `GtLExampleOtherShell` (PowerShell-shaped) prove the launch path writes no POSIX
  script.
- **`GtLProcessRunner`** runs commands in three ways:
  - short: blocking, only for commands that end at once;
  - long: detached with an exit-code file, polled;
  - detached spawn: servers, VMs, terminals.

  It checks identities (`GtLProcessIdentity`: pid plus start time) and terminates process trees.

### 4.17 Manager agent, manager tools and workers

- **`GtLManagerService`** is the manager's own MCP server on `managerMcpPort`. It serves only the manager tools. Serving
  configures the manager agent folder (`GtLManagerAgent>>#prepareFolderForMcpPort:`): the instructions as a
  rules file `.claude/rules/workbench.md` (`GtLManagerAgent>>#instructions`; the user's `CLAUDE.md` and the user's
  edits of that file are kept), the
  `.mcp.json` entry of the manager server, and the Claude settings its setup writes (none for None).
- **`GtLManagerAgent`** runs on that folder (`~/gt/Claude-manager` for the default root, section 3.3), with the kind, environment and terminal of the
  first profile that `isForManagerAgent` (a Claude Code profile: only that kind answers `canRunTheManagerAgent`).
  The workbench's action Log in Claude Code for the manager agent (`GtLWorkbench>>#gtLogInManagerAgentActionFor:`,
  after Open the manager agent) opens the login of the New session form on the Claude folder the manager agent runs
  with (`GtLManagerAgent>>#claudeLogin`): its preview is "Terminal with /login into the Claude folder <path>", and it
  is disabled, on the terms of the form (`GtLManagerAgent>>#claudeLoginRefusal`): "the manager agent does not run
  Claude Code" when its spec is of another kind, and "the manager agent runs with Bedrock, which has no Claude login"
  when its setup offers no login.
  Its setup is not stored: at each serve it is the first Claude settings type the workbench offers, on the Claude
  folder of the setting `claudeFolder` (by default None on `~/.claude` of the agent home, whose login and trust it
  uses), so a change of `claudeSignInTypes` or `claudeFolder` changes it at the next serve, and the keys it no longer
  writes are dropped from the manager folder. By
  default it runs with `--strict-mcp-config`, so it sees only the
  `workbench` server: no gt-image server of the manager image.
- **The manager agent's skills** (DEC-48). Each title of the setting `managerAgentSkillPages` becomes a
  `GtLLepiterSkillPart` (`GtLManagerAgent>>#skillParts`), written into the folder's group `skillPages` at Serve and at
  Open, with or without a manager profile (`writeSkillsIn:`). The default title is "Agent Workbench: controlling work
  sessions (skill)". Their description (`GtLManagerAgent class>>#skillDescription`) says to use the skill only when
  the user explicitly asks to use the Agent Workbench; Claude Code loads a skill's text only when its description fits
  the request. The manager agent's rules file agrees (`GtLManagerAgent>>#purposeInstructions`): it controls the
  workbench through its tools when the user asks, to create work sessions or sub-agents in their own images or to
  inspect or debug them, and never creates work sessions on its own initiative. The manager service's Agent folder
  view has a Skills row (`skillsNoteOf:`).
- **Other readers of the skill page.** Another agent of the manager image (one attached through a gt-image MCP server,
  for example) reads it as a Lepiter page: the page is named in that agent's own `CLAUDE.md`, so it reads it only when
  the user asks for the workbench. The agent of a work session gets it as a skill through a `GtLLepiterSkillPart` in
  its profile.
- **Manager tools** (`GtLWorkbenchTool`, over the API, never calling an image; refusals answer a
  `GtLWorkbenchToolProblem`). They reach the workbench through `GtLWorkbenchActivation workbench`, so while it is
  disabled, or another manager holds the root, they refuse with that reason. `sendPrompt` refuses an empty prompt,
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
  reports the ready ones through a `GtLWorkerExport`:
  - `GtLWorkerJsonExport` writes `agent-<port>.json`;
  - `GtLClaudeSubAgentWorkerExport` writes one Claude sub-agent per worker into a controlling agent's folder, with the
    server inline and its tools allowed. It is refused for a strict controlling agent.
- **Stop all** (`GtLStopAll`) is the one behaviour behind the quit policy, the UI and the tool.
- **Manager hooks** (`GtLManagerHook`) run on the manager side at fixed points of the lifecycle:
  - before every start, and after the reserved ports (`imageArgumentsFor:` can start a manager-side service and pass
    its port);
  - after the image is ready;
  - when the prompt is made (`promptFor:given:`);
  - after the launch, and before the image stops;
  - when the manager resumes an image that updated itself (`addResumeAfterSelfUpdateStepsTo:for:`).

  `GtLSetupThenPromptHook` runs a setup block in the image and feeds its answer into the prompt.

### 4.18 Inside the session image

- `GtLWorldMarking` marks every world, also those opened later: the title (session title and id), the tint, and a
  top-bar label that opens `GtLSessionImageInfo` with its `<gtSessionImageAction>` actions (copy id, open folders,
  inspect services).
- `GtLAcpSessionDriver` drives the ACP sessions for the manager, one per launch id, with literals only. Every start and
  open runs in a protected process, so a failure is a state, never a channel error. The adapter starts without the
  agent harness variables of the image.
- `GtLExecutedToolCalls` finds tool calls of the image's MCP servers for the manager.
- `GtLImageWatchdog` and `GtLImagePulse` watch the image from the inside (section 4.6 *Session image start*).
- The session image writes only its own files. It never writes `session.json`.

### 4.19 Programmatic use

The UI, the manager tools and scripts use the same API (DEC-44, DEC-45, DEC-46). Every snippet below is also an example
of `GtLWorkbenchScriptingExamples`, which runs it on a memory workbench with the fakes. The Lepiter page
"Agent Workbench: scripting" has the full set.

- **The workbench.** `GtLWorkbenchActivation workbench` is the one entry point of scripts: the image's workbench,
  activated as the Start card activates it, or `GtLWorkbenchNotActivated` with the reason (disabled, enabled only from
  the next start, being disabled, a session image, or another live manager holds the root). A workbench on another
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
  (`#agentFolder` and `#plain` are read as `#none`), keeping the request's Claude folder, and
  `claudeFolder: '~/.claude-custom'` chooses the folder of one request; `claudeFolderText` answers the folder
  a request runs with, as `~/…` (a relative one as typed, `'../claude-rel'`, which `validate` refuses).
  `useClaudeSetup:` / `useCodexSetup:` set a type the setting does not offer.
- **Operations.** Every mutating call answers a `GtLWorkSessionOperation` at once. `whenEnded:` reacts to its end;
  waits (`waitWithin:`, the work session's `waitUntil…within:`) block their process, so a script that waits forks
  and handles `Error`. A wait across a disable fails at once with the reason of the deactivation
  (`deactivationReason`). The queue runs one operation at a time, so a sequence is a chain of `whenEnded:` blocks.
- **The agent.** `sendPrompt:` (continue, else a new conversation), `launchAgent:`, `continueConversationWith:`, `stopAgent`,
  `pendingRequestsThen:` and `answerPermission:`, then `lastAnswer`.
- **The image and the folders.** `startImage`, `stopImage`, `stopImageWithoutSaving`, `shutdown`, `delete`,
  `deleteWithAgentFolder`. A deleted
  work session refuses every operation and wait.
- **Other operations.** Image and processes: `killImage`, `interruptImage`, `resumeInterruptedProcess`,
  `terminateInterruptedProcess`, `suspendRestoredProcesses`, `reallocatePorts`, `startMcpServer`, `refreshImage`,
  `updateImage`, `openWorld`, `changeCodeSyncTo:`. Others: `rename:`, `retry`, `cancel`. `submitWithoutConfirmation:` refuses a plan that loses
  work, as the manager tools do; `deleteUnlessItLosesWork` and `shutdownWithoutConfirmation` are the same for Delete
  and Shutdown.
- **The workbench.** `workSessions`, `workSessionNamed:`, `changeSettingAt:to:`, `stopAllBlocking`,
  `deleteUnusedSince:` (the sessions whose gate allows Delete, last used before the date: creation, a run's start or
  end, the agent's last activity; each by `deleteUnlessItLosesWork`), `managerService startOnPort:` (serves the
  manager tools and records the port; the action proposes the last port of the MCP range until one is recorded) and
  `managerService stop` (forgets the port).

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
  - It says why when the workbench is view-only, deactivated, empty, or this is a session image.
  - A saved world rebinds its card to the workbench each start activates.
- **The workbench tool** (`GtLWorkbenchPhlowTool`, `GtLWorkbenchToolElement`) has a header with New session… and Refresh,
  the narrow Sessions list (`GtLWorkbenchListElement`), and the other views of section 4.1 *Workbench, catalog,
  settings, layout*. While the workbench is read-only or deactivated it shows the reason and disables New session; so do
  the Work sessions card and the work session header. Selecting a row opens the work session in the next pane, so
  several sessions can be open side by side.
- **The Sessions list.**
  - Rows (`GtLWorkSessionRowElement`) show the colour bar (`GtLWorkSessionBarElement`), the title with its glance badge
    (`GtLGlanceStatusBadgeElement`), the glance reason under the title only when there is one (cut to two lines, the
    full text as a tooltip), what the agent does now (the running tool once, `GtLGlanceStatus>>#textBesideReason:`),
    and the ports and creation time. The state counts above the list use the badge words (Working, Ready for input, Asked you, …).
  - Rows are grouped by categories (`GtLSessionCategoryHeaderElement`, `GtLSessionCategoryEditorElement`): drag a row to
    a category, fold by triangle or name, the Add category button adds one.
  - After a rebuild the selection follows the work session, never the index.
  - What the agent does now is a short line without the answer text (`GtLConversationChat>>#nowTextWithoutAnswer`,
    which the work session asks), since
    an answer is usually long: the answer is in the Chat and the Last answer view. The workbench's Sessions view
    (`GtLWorkbench>>#gtListFor:`) uses the same rows.
- **The work session tool** (`GtLWorkSessionTool`, `GtLWorkSessionToolElement`) is a tinted header above the work
  session's views, in the order of use, the most asked first and the diagnostic views last:
  - Chat (with its Condensed toggle), Last answer, At a glance, Overview, Timeline, Work;
  - Conversations, Activity, Services, Actions (each operation kind: Action, Allowed, A click, Why not; it replaces
    the former Gates view), MCP servers (with the columns Where and Tool names), Agent settings, Environment, Claude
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
    counts all the tokens, input and output.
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
    `GtLAgentTurn>>#promptTitle`). While a manager that read the work session back reads a long transcript up to its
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
2. The reader of the agent's format, from `GtLAgentKind>>#transcriptReaderFor:` (`GtLClaudeTranscriptReader`,
   `GtLCodexTranscriptReader`; view Reading, "Changed since that read").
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
    - Image: the image source and its value, the workbench code in the image (code sync), the window, the control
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
    - Agent folder: which folder the agent runs in, who writes it, and its configuration parts
      (`GtLConfigurationPartsFieldElement`; their targets are the agent's, for example "Skill folders to copy into
      .agents/skills");
    - MCP servers (`GtLMcpServersFieldElement`), with "How <agent> gets them": Claude's delivery choices, or Codex's
      one line (the agent folder's `.codex/config.toml`, or In the ACP request);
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
  manager per root, activation*).
- **Other pages:**
  - `GtLPermissionsPage`, `GtLCodeSyncPage`;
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
| Image sources | Subclass `GtLImageSource` (or use `GtLBlockImageSource`). A class-side `formLabel` with `<gtLWorkbenchFormChoice: n>` puts it in the form |
| Pre-copy hooks | Subclass `GtLPreCopyHook` |
| Claude settings written for a session, Codex sign-in types | Subclass `GtLClaudeSetup` or `GtLAbstractBedrockClaudeSetup` for Claude settings the workbench writes into the agent folder (`settingsEntries`; it may also set variables), for example a gateway (`GtLExampleGatewayClaudeSetup`); the Claude folder stays the request's. A type that writes nothing and has nothing to fill in answers `isWithoutSessionSettings`, so the form hides the part when it is all a workbench offers. Subclass `GtLCodexSetup` for a Codex sign-in type (a Bedrock type for Codex would be one). A class-side `formLabel` with `<gtLWorkbenchFormChoice: n>` makes it a type the setting of its kind can offer |
| MCP servers | Subclass `GtLMcpServerConfiguration`. Known servers are class-side `default` methods with `<gtLWorkbenchKnownMcpServer: n>` |
| MCP delivery | Subclass `GtLMcpDelivery` |
| Configuration parts | Subclass `GtLAgentConfigurationPart`. A Lepiter page as a skill needs no subclass: a `GtLLepiterSkillPart` in a profile |
| Agent folder written in the image | Subclass `GtLImageAgentConfigurationWriter` or `GtLRenderedFolderConfigurationWriter` in the client's package, used by a `GtLWriteAgentConfigurationStep`. The spec bootstraps that package into the image |
| Startup steps | Subclass `GtLStartupStep`, or `GtLBlockStartupStep` |
| Manager hooks | Subclass `GtLManagerHook`, for example a service the manager starts and passes on the image's command line |
| Agent kinds and launch modes | Subclass `GtLCodingAgentKind` (or `GtLAgentKind`), `GtLAgentLaunchMode`, `GtLTerminalApplication`; see below |
| Naming | Subclass `GtLWorkSessionNamingPolicy` (`candidateNameFor:in:attempt:`) |
| Worker export | Subclass `GtLWorkerExport` or `GtLClaudeSubAgentWorkerExport` |
| Operation kinds | Class-side methods of `GtLOperationKind` with `<gtLWorkbenchOperationKind: n>` |
| At a glance cards | Class-side methods with `<gtLWorkSessionCard: n>` |
| Platform | Subclass `GtLPlatform` and `GtLShellDialect`. `GtLPlatform current:` in a session image |
| File formats | Declare a `GtLFileFormat` with `<gtLJsonFormat:>` and migration steps |
| A New session UI of its own | Build it on `GtLWorkSessionRequest` and `GtLWorkbench` (section 4.19 *Programmatic use*): edits answer the request, `offeredChoicesOf:` lists the choices, refusals are problems of the request |

- **A new agent kind** (a third coding agent) is a subclass of `GtLCodingAgentKind`, with its own settings
  (a `GtLAgentSettings` subclass, `settingsClass`) and setup types (a root class of `GtLWorkbenchStrategy`
  subclasses, `setupTypeRoot`, with `setupTypesSettingKey`, `defaultSetupTypes` and the nouns its texts use,
  `setupTypeNoun`, `setupTypesNoun`, `setupTypesSettingLabel`, `setupTypesSettingDescription`, `setupRowLabel`;
  each type class answers `setupTypeAliases` and `offerSettingName`). It implements what
  `GtLCodexAgentKind` implements: `jsonType`, a class-side `formLabel` with `<gtLWorkbenchFormChoice: n>`,
  `defaultExecutable`, `instructionsFileName` (the base answers `AGENTS.md`), the folders of the parts, `configurationContributionsIn:`,
  `prepareAgentFolderFor:in:` and `launchOwnedFilesFor:`, `commandLineFor:conversation:in:continuing:typing:`,
  `identityMode` and `capturedIdentityOf:in:` (or a pre-assigned id), `eventKindOfHookNamed:data:` and
  `installedHookEvents` when it has hooks, `liveness:of:in:`, `transcriptFileFor:in:`, `transcriptReaderFor:` (a
  `GtLAgentTranscriptReader` subclass), `trust:in:` / `untrust:in:`, `continuableConversationsFor:` (a
  `GtLAgentConversationStore` subclass) and `importConversation:into:`, `mcpDelivery`, `mcpDeliveryChoicesIn:` and `useMcpDeliveryChoice:among:in:`,
  `formSectionsFor:` (a `GtLAgentFieldElement` subclass), `notesIn:folder:` and `problemsIn:folder:`, and for ACP
  `acpClientClassName` and `acpAdapter` (a coding agent `runsThroughAcp`). The form, the monitor and the launch modes then work
  unchanged. Outside the kind, the code names an agent only where it is that agent's own API: its edits of the request
  (as `codex…`, `useCodexIn:`) and its profiles; the launch tool's list of agents comes from the kinds
  (`GtLLaunchWorkSessionTool>>#agentChoices`, `GtLAgentKind class>>#isOfferedByTheTools`), and `toolName` names each in the tools. No other code tests which
  agent runs: the context estimate, the MCP delivery choice and the manager agent ask the kind
  (`estimatedContextUsageOf:settings:`, `useMcpDeliveryChoice:among:in:`, `canRunTheManagerAgent`), and the typed
  accessors (`claudeAgentKind`, `codexAgentKind`) answer polymorphically.
- **Hooks renamed in this version.** A client subclass that overrides an old hook is no longer called: `signInTypeRoot`
  -> `setupTypeRoot`, `signInTypesSettingKey` -> `setupTypesSettingKey`, `defaultSignInTypes` -> `defaultSetupTypes`,
  `signInTypeNoun` -> `setupTypeNoun`, `signInTypesNoun` -> `setupTypesNoun`, `signInTypesSettingLabel` ->
  `setupTypesSettingLabel`, `signInTypesSettingDescription` -> `setupTypesSettingDescription`, `signInTypeAliases` ->
  `setupTypeAliases` (on `GtLAgentSetup class`), `activityReaderFor:` -> `transcriptReaderFor:`,
  `commandLineFor:conversation:in:resume:typing:` -> `commandLineFor:conversation:in:continuing:typing:`,
  `terminalCommandLineFor:conversation:in:resume:` -> `terminalCommandLineFor:conversation:in:continuing:`,
  `mcpDeliveryChoicesFor:in:` -> `mcpDeliveryChoicesIn:`, `GtLClaudeCodeAgentKind>>#configDirectoryFor:in:` ->
  `claudeFolderFor:in:`, `GtLClaudeSetup>>#configDirectory:` and `configDirectoryIn:home:` -> `claudeFolder:` and
  `claudeFolderIn:home:`, `signInTypeTextIn:` -> `setupTypeTextIn:`, `signInTypeClasses` -> `setupTypeClasses`,
  `currentSignInTypeNameOf:` and `currentSignInTypeNamesOf:` -> `currentSetupTypeNameOf:` and
  `currentSetupTypeNamesOf:`, `signInTypeIsOfferedIn:` -> `setupTypeIsOfferedIn:`, `describe:from:` ->
  `fillEvent:fromRecord:`, the capability `#canResume` -> `#canContinue`, `olderSetupTypeNames` ->
  `otherSetupTypeNames`, `problemsOfMcpServers:` -> `problemsOfMcpServers:in:`, `acpRefusalReason` ->
  `acpRefusalReasonFor:`, `useMcpDeliveryChoice:` -> `useMcpDeliveryChoice:among:in:`, and the Codex setups' `loginIn:`
  -> `loginFor:in:` and `shellPrefix` -> `shellPrefixWith:` (on `GtLAgentSetup`). The workbench query
  `offersSignInTypeClass:` is now `offersSetupTypeClass:` (DEC-59).
- A persisted client strategy declares its own `jsonType` in a `vendor.name` namespace. A client subclass without a type
  keeps its class name, and reads back only while it is loaded.
- Client-shaped examples prove each point: `GtLExampleClientPart`, `GtLExampleClientStartupStep`,
  `GtLExampleImageConfigurationWriter`, `GtLExampleDaemonHook`, `GtLExampleSnapshotHook` (a type alias, a type
  migration and a step before every stop), `GtLTimestampNamingPolicy`, `GtLExampleWorkerSubAgentExport`,
  `GtLExampleClientMcpServer`, `GtLExampleOtherPlatform`.
- Example-only choices appear only on workbenches that name them (`exampleFormChoiceClasses:`).

- **A client's own New session UI.** The example package `Gt4Llm-Workbench-ClientUiExample` (kept outside the
  repository, not loaded into GT) configures only a title, a prompt and a client's own option, with the image source and
  the agent fixed. It shows refused edits as problems, keeps the input after a refused or failed Create, and takes no
  edit while its Create runs.
- **A client's own way of running sessions** is built on these points in the client's package: a launch mode, an image source,
  startup steps, a manager hook and a worker export. A brief for an agent working in the client's
  image, which first verifies every assumption against both images, is kept with the client's material, outside the
  repository.

## 7. Testing

- **No Claude, no Codex and no images on CI** (DEC-29). Every behaviour is testable in isolation; Codex's rollouts,
  Codex homes, `config.toml` trust tables and hook records are written by the examples on memory file systems
  (`GtLWorkbenchCodexExamples`, `GtLWorkbenchCodexSessionExamples`, `GtLWorkbenchCodexAcpExamples`). Examples run the real code
  against a `GtLWorkbenchEnvironment` of fakes:
  - `GtLFakeProcessRunner` is a fake operating system: images that write their status and hold ports, agents that write
    pid files, long commands, programs such as `GtLFakeCopyProgram`, `GtLFakeInstallerProgram` and
    `GtLFakeNpmProgram`;
  - `GtLFakeChannelConnector`, `GtLFakeControlChannel` and `GtLFakeAcpImage` (the ACP driver);
  - `GtLFakePortProbe`, `GtLFakeClock`, `GtLFakeWaiter`, `GtLSequentialIdGenerator`, `GtLFakeDownloader` and
    `GtLFakePackageExporter`;
  - in the session package, `GtLFakeSessionImageEnvironment`, `GtLFakeEpiceaLogAccess`, `GtLFakeImageRunClass` and
    `GtLFakeVersionedImageRunClass`;
  - memory file systems, including `GtLUnlistableFolderMemoryStore`;
  - `GtLScriptAgentKind`, whose `#real` agent behaviour runs wrappers as real processes;
  - pausing probes and waiters (`GtLPausingPortProbe`, `GtLPausingWaiter`, `GtLRacingOwnedLock`) for interleavings.
- **UI.** Scripter examples (`GtLWorkbenchScripterExamples` and others) check the UI as GT hosts it, with
  `assertNoRenderingErrorsIn:`.
- **Guard examples** pin architecture rules:
  - the session package needs nothing of the manager;
  - every versioned file declares its format (`GtLWorkbenchJsonFormatExamples>>everyVersionedFileDeclaresItsFormat`);
  - every strategy declares its type.
- **Live checks** are in `GtLWorkbenchLiveExamples`, `GtLWorkbenchAcpLiveExamples`,
  `GtLWorkbenchImageSourceLiveExamples` and `GtLWorkbenchManagerLiveExamples` (`<noTest>`). They download releases,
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
  [`runall.st`](tools/runall.st) runs every non-live example in a protected fork and writes the failures to a file.
  [`runlist.st`](tools/runlist.st) runs a list. [`export.st`](tools/export.st) writes a Tonel export. A full run takes
  about 210 s for the 1265 non-live examples of the three packages (1252 of the two workbench packages, 13 of
  `Gt4Llm-Workbench-Requirements`).
- **Building a manager image** ([`tools/build-manager-image.st`](tools/build-manager-image.st), with the export named by
  `GTL_WORKBENCH_EXPORT`). It stops and forgets a default workbench the image already has (its manager service, monitor
  and lease), loads the packages of a Tonel export with one `MCMultiPackageLoader` (the optional
  `Gt4Llm-Workbench-Requirements` and `BaselineOfGt4LlmWorkbench` too when the export has them), runs the examples, opens a world
  if there is none (the build runs with `--interactive`: a world opened in a headless run keeps a Morphic window host,
  and the saved image then opens with no window), enables the workbench from the next start (`GtLWorkbenchActivation enableAtNextStart`) and saves; a
  failed load saves nothing. The build image takes no lease; the saved image activates at its next start and shows the
  card. The build chooses no folder: the saved image starts on `~/gt/workbench`, or on the folder
  `GTL_WORKBENCH_ROOT` names when it is started (DEC-61); `GtLWorkbenchActivation enableIn:` in it chooses one for good. Loading the code without this step leaves the workbench disabled. Loading into a manager that runs is
  section 3.4 *One manager per root, activation*: load while no operation runs, and reopen the open workbench tools
  after loading. With `GTL_WORKBENCH_LEPITER` set to the `lepiter` folder of a gt4llm-workbench checkout, the build adds
  that Lepiter database to the image, so the manager agent's skill page ("Agent Workbench: controlling work sessions
  (skill)") is found by its title; without it the manager agent gets no skill and a note says why.

### Requirements (optional)

The optional package `Gt4Llm-Workbench-Requirements` maps requirements to the examples that check them; the workbench
packages do not depend on it. Its use and upkeep are in `HOW-TO-WORK.md` §13 *Requirements (optional)*.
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
- It has no strict mode. It loads the folder's `.mcp.json` and the user's servers too.
- Its configuration option ids are model, effort, ultracode and mode, set after the session exists.
- Loading a conversation replays the first project folder, by name, that holds `<id>.jsonl`. That is why other copies
  are set aside.
- It cannot carry a `headersHelper`.
- A first install downloads about 460 MB.

**Codex** (checked with Codex CLI 0.177.3, live check of 2026-12-13):
- `CODEX_HOME` (default `~/.codex`) holds `config.toml`, `auth.json`, `models_cache.json` (`models[].slug`),
  `sessions/YYYY/MM/DD/rollout-<time>-<id>.jsonl` and `session_index.jsonl` (the titles). A `CODEX_HOME` the manager
  or the session image inherited would win, so every launch sets it.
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
  folder. MCP servers come with `session/new` and are not doubled.
- Its modes are `read-only`, `workspace-write`, `agent-full-access` (and `agent`, auto review, which the workbench does
  not use); the reasoning effort is the configuration option `reasoning_effort`.
- MCP permission requests reach the client and are answered from the workbench.
- Without a trust entry, it ignores the folder's `.codex/config.toml` and `hooks.json`.

**GT and Pharo:**
- Gt4Llm-ACP of GT 1.1.84 has `GtLACPCodexClient` and `GtLACPCodexSessionStore`; an older release without them
  (the check is by class name) cannot run Codex through ACP.
- `GtLACPCodexSessionStore` changed between Gt4Llm-ACP releases: older ones take a rollout into their sessions with
  `readRollout:`, GT 1.1.84's hands its `session_meta` record to a block (`readRollout:do:`, and adds
  `readSessionsSince:`). The workbench reads one rollout through `GtLCodexHome>>#readRollout:into:`, which works with
  both. Found when the manager image was built on GT 1.1.84: the copy used for development had the older store, so the
  Codex identity examples passed there and failed on 1.1.84.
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
- `FileReference>>delete` would rmdir a directory link, and `isDirectory` follows links: `GtLSafeDeletion`.
- An unhandled error in a forked process of a headless image can end it: every forked block is protected.
- A taken port must fail in the process that binds it (`GtLGuardedHttpServer`).
- PharoLink remote errors are notifications.
- Session images may be v1.1.721.

**macOS:**
- Terminal.app opens a titled, coloured window through a script.
- APFS clones (`cp -c`) make installation copies cheap.
- `lsof` lists itself, which `GtLProcessRunner>>isOwnQuery:` filters out.
- Spawned processes are reparented to launchd.
- Pids are reused, so an identity is pid plus start time.

## 9. Open points and known limits

- **Platform.** POSIX calls remain off the launch path: the real process runner, the monitor's `ps` and `du`, and the
  image sources' `cp`, `curl` and `git`. A second platform is only an example.
- **Examples in an image whose own workbench is active.**
  `GtLWorkbenchOneWriterExamples>>#leaseIsRenewedInItsOwnProcessWhileTheMonitorDoesNotTick` fails when run from a
  start-up script in a manager image started with its workbench enabled (seen in clones of two manager images built on
  different days); it passes in the build and in the development copy. It is older than the Codex support.
- **The workbench folder (DEC-61):**
  - the Workbench folder… dropdown reads the state when it opens and after its own Enable or Switch, so it lags a
    scripted `enableIn:` or a toggle used while it is open;
  - a switch refuses while work sessions of the current folder live; there is no switch that leaves them running
    for a later manager of that folder;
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
  - "active" in the migration means the monitor runs or the lease is held: an older manager whose monitor stopped and
    whose lease was released becomes disabled at the load;
  - a workbench a script makes with `GtLWorkbench root:environment:` is not gated by the setting;
  - the enabled path of the class-side `startUp:` has no example: it would reset the image's own workbench.
- **Scripts:**
  - `lastAnswer` compares the transcript's times with the manager's clock in whole seconds: a prompt sent within the
    second its previous turn ended shows the old answer until the transcript catches up;
  - a done edit of a part also clears that part's refusals that name no subject;
  - a wait whose probes keep failing times out instead of answering a stale status;
  - `whenEnded:` never runs for an operation read back from the journal as run by another manager;
  - a script that sends `activate:` must send `deactivate:`, or the lease of that root goes stale at quit.
- **Skills:**
  - every title of `managerAgentSkillPages` gets the same workbench description; a page on another subject needs its
    own part in a profile;
  - two parts that give the same skill name, or two linked titles with the same file name, write the same files;
  - non-ASCII letters are dropped from a derived name, and a title without ASCII letters needs a `skillName`;
  - skill loading was checked against the documentation of Claude Code, not with a live run;
  - a skill file in a folder of any other agent (one the workbench does not own) is not written: it would put a
    `.gtl-workbench.json` manifest into that folder. Such an agent names the page in its `CLAUDE.md` instead.
- **Manager tools.** The manager agent has no MCP tool to answer permissions and questions.
- **Ports:**
  - a typed port equal to the manager tools' port is not refused;
  - folders of earlier failed Creates stay;
  - after a manager restart, the claims of a running image read "reserved for a start".
- **ACP:**
  - tab states are prefix-matched strings, and a closed tab still reads "opened" in the state;
  - the tab reopen and the ACP replay are covered only by live checks;
  - inline sub-agent servers through ACP are not checked.
- **Resume:**
  - no "in use" note for a conversation;
  - setting copies aside also renames copies no work session owns;
  - the launch tool has no `keepsOriginalTranscript`;
  - gt4llm's transcript file filter is copied, because there is no method to call.
- **Agent folder:**
  - views of a long-lived folder may lag until the next write;
  - an unreadable `settings.json` during a manifest step adopts no hooks;
  - the Chat composer still offers another MCP service when the image writes `.mcp.json` (refused when chosen);
  - client writers have no form fields;
  - a client key in `spec.profile` is not kept.
- **Code sync:**
  - a re-push of the same version between two managers is not detected;
  - the startup script labels every failure "Load the workbench code".
- **Formats.** A migration tool (backups into one folder, restore) is designed, not built. A manager older than the
  format reset cannot read this root.
- **UI.** Pinned menus keep the item states they opened with. A view-only manager does not scan its catalog.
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
    the variable comes from the manager's own environment;
  - the Setup view says which HOME `~` is for every folder shown as `~/…`, also when it is the agent home;
  - Log in sets the session's HOME and `CLAUDE_CONFIG_DIR`, but for Claude's default folder it does not unset a
    `CLAUDE_CONFIG_DIR` that the terminal's shell profile exports;
  - Bedrock whose region comes only from the Claude folder's `settings.json` passes the region check but writes no
    model ids of that region: Claude Code then uses its own defaults;
  - a root whose sessions ran the removed `plain` type on `<agent home>/.claude-plain` gets Claude's default folder for
    new requests and the manager agent unless `claudeFolder` names that folder (no migration sets it);
  - the shared code that Claude and Codex use for their setup types says setup type, but the settings key
    `claudeSignInTypes` keeps the older name, and None is recorded as the type `agentFolder`; the user-visible texts
    name Claude's types "Claude settings types", the Claude settings written for a session.
- **Chat:**
  - a whole turn within one second is not moved after its prompt when the turn before ends with the same text: the
    agent then shows working until its next hook record;
  - a run read back from `session.json` keeps only its latest event: when that is a start, it waits for a prompt only
    if it went on in its conversation after the agent was in another (`wentOnAt`) and it knows a turn end; any other
    start, such as a compact during a turn, shows working;
  - a refusal in a GT menu item's preview cannot be styled apart from a description (the preview drops text
    attributes);
  - a transcript file replaced by another with the same first 1024 bytes is not noticed as replaced.
- **Codex:**
  - Codex keeps its two sign-in types and the Codex home chosen per sign-in type; it is not yet aligned with the
    Claude model (one explicit folder the agent runs with, chosen apart from what the workbench writes for the
    session, and a workbench default for it);
  - no Bedrock sign-in type (a `GtLCodexSetup` subclass would add it); no manager agent, no agent colour, no
    sub-agents for Codex;
  - in Terminal without hooks, permission prompts are not seen (a run that asks in its terminal stays working, as its
    turn has not ended), and the state is a few seconds late; with hooks, the first run stops until the user reviews them in `/hooks`;
  - the reasoning levels are the same list for every model: the levels a model supports
    (`supported_reasoning_levels` of `models_cache.json`) are not used yet, so the form offers a level a model may
    not support (what Codex then does was not checked);
  - Refresh configuration does not rewrite `.codex/config.toml`: it needs the run's servers, so it is written at the
    next launch;
  - glance question detection knows only Claude's question tool; a Codex title is its first prompt;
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
  - the README names the oldest GT the workbench needs (v1.1.722, for gt4llm v0.7.386's messages that examples use),
    not a GT that its baseline could enforce.
- **Names:**
  - the run record key `claudeSettings` (`GtLAgentRun`) holds the settings of every agent; renaming it needs a format
    step;
- **A session image that quits by itself without saving** (GT's Quit without saving, an agent's `snapshot: false
  andQuit: true`): the workbench is not involved, so its own work since the latest start stays only in its Epicea
  stores; no step records it for the next start, as Stop without saving and Kill do. The next start could keep it
  (`GtLUnsavedWork`) once it can tell whether that quit saved.
- **Moving code between images.** No code moves between images (DEC-62). The design that sent the manager's Epicea
  changes to session images (at start, after a checkpoint, and while they ran) and gathered theirs back into the
  manager is archived outside this repository, with its code, as the starting point if it is needed again.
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
3. **One writer.** Only the manager that holds the root's lease writes under it; a second manager does not activate and
   names the holder. Each file has one writer, a descriptor write merges per key, and readers keep the keys they do not
   know.
4. **Gates from one registry.** Each operation kind is registered once, so a kind a client loads later is offered too.
   The queue, toolbar, menus, gates and MCP tools read that registry, and an action shows the refusal the queue would
   give, naming what is needed.
5. **Build inside, run once.** An operation builds its steps in its own process: a failure to build is a failed
   operation, never an error in the caller. A previewed plan is the operation that is submitted, and an operation runs
   at most once.
6. **Fresh precondition before acting.** Gates offer actions from cached facts. An operation that spawns, destroys or
   replaces checks its precondition from fresh state in its first step: no live image before a start; no live image, run
   or unsaved work before a delete.
7. **Operations own their processes.** Every child process an operation starts belongs to it until handed over (the
   image process, a started run); on failure or cancel each is stopped, TERM then KILL, by identity. Cancel wins and is
   idempotent; an agent's environment file lives only as long as its launch.
8. **One image per installation.** Only one image process runs from an installation. Whether an image runs from it is
   one query (lock, open files, command line); which image is mine is another, and destroying actions act only on mine.
9. **Outcomes in the core.** A run is pending until its launch mode answers an outcome, which the core records once; the
   first end wins. The current conversation is the last one with a started run.
10. **Identity, not pids.** A process is known by its pid and start time, so a reused pid is not alive. Liveness is
   alive, gone or unknown, and only gone ends a run.
11. **Threading and priorities.** Only the monitor probes; views, gates, validation and MCP tools read cached facts.
   Background work runs below MCP requests and the UI, and blocking OS calls run only in steps and in the monitor.
12. **Shared state is locked.** Shared mutable state is locked, and each lock is named: admission and capacity, port
   reservation, a work session's files, the root's lease, one image per installation, one download or install at a time.
13. **Persist before you forget.** The manager image is never saved, so everything it needs after a restart is a file. A
   session image is saved at Stop when it can; the processes its start forks end when the VM session changes. A hook
   record is applied, persisted, then deleted.
14. **Guards, then a commit point.** Every step is a guard, a commit point or lossy, or states its intent. After the
   commit point a cancel undoes nothing; Delete first moves the folder to the trash, links are removed as links, and a
   failed recovery is recorded.
15. **Shared artefacts are immutable.** Downloads, exports and the ACP adapter are keyed by version or digest, written
   under a temporary name, verified, then renamed, one at a time per key. An install is complete only with its marker; a
   stale lock is one whose owner is dead.
16. **Strategies and seams.** Strategies are per profile and persisted; seams are the outside world, injected per
   workbench and faked in examples. The core does not ask objects for their kind, and fakes model the OS contract, not
   the built-in layout.
17. **Waits use real time and settings.** Waits use real time, with timeouts from settings or parameters, never
   hard-coded ones, and end early with the reason when their operation failed or the image process died.
18. **Examples name what they check.** Every example checks one behaviour at the level the user sees, and its selector
   or comment says what it shows. Proven means that the example ran and passed.
19. **One path per action.** The UI, the Start card, the MCP tools, the quit policy and image start call the same model
   object for an action: one activation, one admission, one Stop all.
20. **Only literals cross the channel.** The manager sends the session image code with literal arguments only. A failure
   in the session image is a failed result with the image's message, never a debugger in the manager, and what is sent
   tolerates an older session package.
21. **The plan shown is the plan run.** An operation's steps are built once, shown, then submitted as that object. A
   step never does less than its plan said, and a plan shown before another operation ran is refused as stale.
22. **Confirmation is decided by the plan.** A plan with a lossy step, or a Delete, waits for the user's Run. An entry
   point without a person (MCP tools, scripts at start) refuses such a plan and answers what it would lose. A script
   that calls an operation (`delete`, `submitOperation:`) is the person and runs the plan; one that must not lose work
   uses `deleteUnlessItLosesWork` or `submitWithoutConfirmation:`.
23. **Readers never lose state.** A row whose descriptor turns unreadable keeps its last state and shows the problem;
   nothing writes over a file it could not read; a torn last line of a log is one problem line.
24. **What happened is answered by objects.** Operations, plans, steps and traces are objects to inspect. A step records
   its commands (variable names only, never values), files, waits and remote calls (without their string literals and comments); an operation leaves journal lines
   with its id, writer and requester, also for a deleted work session.
25. **Views tell the truth, live.** Every view states its question and answers it. Tabs are always present, with an
   empty state; views follow the model live, and UI is checked as GT hosts it.
26. **Comments say what the code does.** Class comments state the responsibility and intent in a few sentences, without
   history or review references; a method comment states a hidden assumption only.
27. **A self-contained session package.** Everything the methods of Gt4Llm-Workbench-Session send or name is in it or
   in what it depends on, so it runs without the manager package (a session image may keep its own code or an older
   session package). The manager tolerates session images that run an older session package.
