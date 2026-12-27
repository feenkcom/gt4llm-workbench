# Agent Workbench: decisions

This file records the decisions that shape the current workbench, with their reasons. It covers only decisions
that still hold. For decisions that replaced earlier ones, the entry names the earlier choice only where that explains
the reason. `PLAN.md` describes the result, `PROMPT.md` the direction and `HOW-TO-WORK.md` how to work on the
workbench. Each entry gives:
- **When**: the date;
- **Status** (some entries): how a later decision changed or narrowed it;
- **From**: the user, the design, or a live check;
- **Decision**;
- **Context**;
- **Reasoning**: the main alternatives and why they lost;
- **Consequences**;
- **In the code**.

## Index

| Id | Decision |
|---|---|
| [DEC-01](#dec-01-one-workbench-image-per-root-held-by-a-lease) | One workbench image per root, held by a lease |
| [DEC-02](#dec-02-each-work-session-has-its-own-gt-image-and-folder) | Each work session has its own GT image and folder |
| [DEC-03](#dec-03-pharolink-is-the-control-channel) | PharoLink is the control channel |
| [DEC-04](#dec-04-one-mcp-server-per-agent-image-mcp-servers-as-objects) | One MCP server per agent image; MCP servers as objects |
| [DEC-05](#dec-05-the-transcript-is-the-source-of-activity) | The transcript is the source of activity |
| [DEC-06](#dec-06-hooks-drop-records-into-a-registry-folder) | Hooks drop records into a registry folder |
| [DEC-07](#dec-07-the-workbench-image-is-never-saved-state-lives-in-files) | The workbench image is never saved; state lives in files |
| [DEC-09](#dec-09-only-the-monitor-probes-everything-else-reads-cached-facts) | Only the monitor probes |
| [DEC-10](#dec-10-a-spec-snapshot-profiles-only-pre-fill-a-request) | A spec snapshot; profiles only pre-fill a request |
| [DEC-11](#dec-11-agent-images-carry-self-contained-agent-image-packages) | Self-contained agent-image packages |
| [DEC-12](#dec-12-every-durable-json-file-has-its-own-format-and-migrations) | Every durable JSON file has its own format |
| [DEC-13](#dec-13-the-format-reset-every-format-is-version-1) | The format reset |
| [DEC-14](#dec-14-persisted-strategies-carry-stable-types-never-class-names) | Types, never class names |
| [DEC-15](#dec-15-three-port-ranges-one-per-service-kind) | Three port ranges |
| [DEC-16](#dec-16-ports-are-claimed-by-every-work-session-until-delete) | Port claims until Delete |
| [DEC-17](#dec-17-claude-setups-are-strategies-bedrock-none) | Claude setups are strategies: Bedrock, None |
| [DEC-18](#dec-18-bedrock-is-written-into-the-agent-folder-defaults-come-from-the-workbench-and-awsconfig) | Bedrock in the agent folder; defaults from `~/.aws/config` |
| [DEC-19](#dec-19-claude-settings-are-one-explicit-object) | Claude settings are one object |
| [DEC-20](#dec-20-mcp-delivery-is-a-choice-strict-by-default) | MCP delivery is a choice, strict by default |
| [DEC-21](#dec-21-the-agent-folder-is-written-key-by-key-with-ownership-records) | The agent folder is written key by key, with records |
| [DEC-22](#dec-22-a-conversation-is-continued-by-copying-its-transcript) | Continue by copying the transcript |
| [DEC-23](#dec-23-for-acp-other-copies-are-set-aside-never-deleted) | For ACP, other copies are set aside |
| [DEC-25](#dec-25-folders-are-named-by-time-not-by-title) | Folders are named by time |
| [DEC-28](#dec-28-the-agent-image-code-policy) | The agent image code policy |
| [DEC-29](#dec-29-no-claude-and-no-images-on-ci-fakes-of-the-outside-world) | No Claude and no images on CI |
| [DEC-30](#dec-30-one-window-choice-of-three-values) | One window choice of three values |
| [DEC-31](#dec-31-permissions-and-questions-can-be-answered-from-the-workbench) | Answer permissions from the workbench |
| [DEC-32](#dec-32-terminal-and-acp-are-both-launch-modes-of-one-api) | Terminal and ACP are both launch modes |
| [DEC-33](#dec-33-the-agent-is-not-hard-coded) | The agent is not hard-coded |
| [DEC-34](#dec-34-secrets-are-never-written-home-is-never-inherited) | Secrets are never written; HOME is never inherited |
| [DEC-35](#dec-35-the-image-and-the-workbench-image-share-a-versioned-contract) | A versioned image contract |
| [DEC-36](#dec-36-destructive-actions-rename-to-trash-first-and-refuse-to-lose-work) | Destructive actions go through trash and refuse lost work |
| [DEC-37](#dec-37-work-sessions-keep-running-when-the-workbench-image-quits) | Work sessions keep running when the workbench image quits |
| [DEC-38](#dec-38-workbench-tools-read-cached-facts-and-never-lose-work) | Workbench tools read cached facts and never lose work |
| [DEC-39](#dec-39-extension-points-are-generic-client-code-stays-in-the-client) | Extension points are generic |
| [DEC-40](#dec-40-instructions-come-from-a-lepiter-page) | Instructions come from a Lepiter page |
| [DEC-41](#dec-41-a-start-card-and-a-model-first-ui) | A Start card and a model-first UI |
| [DEC-42](#dec-42-stop-saves-only-through-a-verified-channel-unsaved-work-is-kept) | Stop saves only through a verified channel |
| [DEC-43](#dec-43-the-workbench-is-enabled-per-image-by-a-setting-saved-with-the-image-off-by-default) | The workbench is enabled per image, off by default |
| [DEC-44](#dec-44-scripts-reach-the-images-workbench-through-one-gated-entry-point) | One gated entry point for scripts |
| [DEC-45](#dec-45-every-edit-answers-the-request-a-refused-edit-is-kept-on-the-request) | Edits answer the request; refusals are kept |
| [DEC-46](#dec-46-reactions-and-waits-come-after-the-probe-that-follows-the-end) | Reactions and waits after the probe that follows the end |
| [DEC-47](#dec-47-the-conversation-block-comes-right-after-the-agent-the-folder-name-goes-last) | The Conversation block comes right after the agent; the folder name goes last |
| [DEC-48](#dec-48-a-lepiter-page-becomes-a-claude-code-skill-agents-use-it-only-when-the-user-asks) | A Lepiter page as a skill; agents use it only when the user asks |
| [DEC-49](#dec-49-the-conversation-to-continue-is-found-with-a-spotter) | The conversation to continue is found with a Spotter |
| [DEC-50](#dec-50-the-agent-and-how-it-runs-are-two-choices) | The agent and how it runs are two choices |
| [DEC-51](#dec-51-the-setup-types-offered-are-a-workbench-setting-per-agent-bedrock-is-hidden-unless-offered) | The setup types offered are a workbench setting per agent; Bedrock hidden unless offered |
| [DEC-52](#dec-52-codex-is-a-second-agent-kind-with-its-own-files-and-settings) | Codex is a second agent kind with its own files and settings |
| [DEC-53](#dec-53-a-codex-runs-id-and-state-come-from-its-rollout-hooks-only-when-chosen) | A Codex run's id and state come from its rollout; hooks only when chosen |
| [DEC-54](#dec-54-codexs-mcp-tools-are-approved-when-the-run-acts-without-asking) | Codex's MCP tools are approved when the run acts without asking |
| [DEC-55](#dec-55-continuing-a-codex-conversation-resumes-it-by-id) | Continuing a Codex conversation resumes it by id |
| [DEC-56](#dec-56-the-new-session-form-starts-with-the-agent) | The New session form starts with the agent |
| [DEC-57](#dec-57-claude-code-runs-with-one-explicit-claude-folder-the-workbench-writes-claude-settings-only-when-chosen) | One explicit Claude folder; Claude settings written only when chosen |
| [DEC-58](#dec-58-the-workbench-has-its-own-repository-loaded-on-demand-its-lepiter-database-registered-explicitly) | The workbench has its own repository, loaded on demand; its Lepiter database registered explicitly |
| [DEC-59](#dec-59-one-name-per-concept-responsibilities-in-the-owning-objects-a-clearer-ui-2026-12-15) | One name per concept, responsibilities in the owning objects, a clearer UI |
| [DEC-60](#dec-60-the-timeline-draws-each-lane-in-one-element-2026-12-16) | The Timeline draws each lane in one element |
| [DEC-61](#dec-61-the-user-chooses-the-workbench-folder-it-is-saved-with-the-image-2026-12-17) | The user chooses the workbench folder; it is saved with the image |
| [DEC-62](#dec-62-no-code-moves-between-images-a-sessions-own-epicea-work-stays-in-its-image-2026-12-17) | No code moves between images; a session's own Epicea work stays in its image |
| [DEC-63](#dec-63-stop-saves-when-it-can-stopping-without-saving-is-an-action-not-a-setting-of-the-session-2026-12-17) | Stop saves when it can; stopping without saving is an action |
| [DEC-64](#dec-64-an-operation-runs-a-plan-of-typed-actions-2026-12-20) | An operation runs a plan of typed actions |
| [DEC-65](#dec-65-a-plan-is-stale-when-an-operation-was-admitted-since-or-a-fact-it-read-changed-2026-12-20) | A plan is stale when an operation was admitted since, or a fact it read changed |
| [DEC-66](#dec-66-the-undo-is-journaled-before-each-step-undo-plan-again-retry-and-accept-as-is-are-the-repairs-2026-12-20) | The undo is journaled before each step; Undo, Plan again, Retry and Accept as is are the repairs |
| [DEC-67](#dec-67-the-journal-is-the-required-record-of-a-target-2026-12-20) | The journal is the required record of a target |
| [DEC-68](#dec-68-the-plan-id-is-the-idempotency-key-no-request-keys-2026-12-20) | The plan id is the idempotency key; no request keys |
| [DEC-69](#dec-69-the-workbench-image-renders-the-agent-configuration-the-agent-image-writes-it-2026-12-21) | The workbench image renders the agent configuration; the agent image writes it |
| [DEC-70](#dec-70-beacon-files-are-on-by-default-the-journal-is-always-written-and-no-beacon-file-is-deleted-2026-12-20) | Beacon files are on by default, the journal is always written, and no Beacon file is deleted |
| [DEC-71](#dec-71-the-agent-image-startup-is-an-operation-behind-gtlstartuprun-2026-12-21) | The agent-image startup is an operation behind GtLStartupRun |
| [DEC-72](#dec-72-lifecycle-hooks-answer-actions-2026-12-20) | Lifecycle hooks answer actions |
| [DEC-73](#dec-73-a-host-seam-macos-and-linux-windows-refuses-through-it-2026-12-20) | A host seam: macOS and Linux; Windows refuses through it |
| [DEC-74](#dec-74-the-full-rename-is-done-on-the-tonel-files-2026-12-20) | The full rename is done on the Tonel files |
| [DEC-75](#dec-75-stored-sessions-are-read-by-gt4llms-shared-layer-which-stops-at-entries-2026-12-20) | Stored sessions are read by gt4llm's shared layer, which stops at entries |
| [DEC-76](#dec-76-all-branches-are-read-entries-say-which-are-on-the-latest-side-chains-are-the-sub-agents-content-2026-12-20) | All branches are read; entries say which are on the latest; side chains are the sub-agent's content |
| [DEC-77](#dec-77-listing-and-viewing-stored-sessions-never-build-an-acp-session-2026-12-20) | Listing and viewing stored sessions never build an ACP session |
| [DEC-78](#dec-78-the-installation-changes-at-the-swap-one-operation-protocol-an-atomic-folder-step-2026-12-21) | The installation changes at the swap; one operation protocol; an atomic folder step |
| [DEC-79](#dec-79-no-compatibility-names-before-the-first-release-2026-12-23) | No compatibility names before the first release |
| [DEC-80](#dec-80-the-examples-of-each-package-are-in-its-examples-package-2026-12-25) | The examples of each package are in its examples package |

---

### DEC-01 One workbench image per root, held by a lease

- **When:** 2026-12-02/03.
- **From:** the user.
- **Decision:**
  - Only the holder of `<root>/lease.lock` writes under the root.
  - The holder is a random id plus the VM session id. It renews the lease once per monitor period in a process of its
    own, and a stale lease is taken over by a rename after a second read.
  - A second workbench image does not activate. It shows why it is read-only.
  - The lease is the write policy of every journal of the root, and only its holder runs operations; the monitor
    notes it in each cycle (DEC-67).
- **Context:** two workbench images on one root lost conversations, because each wrote the descriptors. A copy of the workbench
  image would also renew a lease it did not own.
- **Reasoning:**
  - A read-only second-workbench-image mode was rejected by the user.
  - A lease by pid only was rejected, because a copied image keeps the same objects. Adding the VM session id tells the
    copy apart.
  - Exclusive creation (link(2)) and take-over by rename avoid read-compare-write races.
- **Consequences:**
  - The workbench has one activation gate.
  - Every write checks `allowsWriting`.
  - Disabling the workbench withdraws its lease (DEC-43): a withdrawn lease is never acquired and allows no writing, so
    every check of this rule also refuses for a disabled workbench.
  - Concurrent writers inside one workbench image merge descriptors by key (`GtLPersistedMerge`).
  - Categories, settings and journals are written only by the holder.
- **In the code:** `GtLWorkbenchLease`, `GtLOwnedLock`, `GtLWorkbench>>activate`, `GtLWorkbench>>readOnlyReason`,
  `GtLPersistedMerge`.

### DEC-02 Each work session has its own GT image and folder

- **When:** 2026-12-01.
- **From:** the user (several agent sessions, each connected to its own GT image).
- **Decision:**
  - A work session is a folder `sessions/<name>/`, which is its identity.
  - The folder holds the descriptor, the installation (or a reference to one used in place) and the logs.
  - The image is a separate GT process, started by the workbench image.
- **Context:** parallel tasks need parallel live images. The agent of each must change its own image without disturbing
  the others or the workbench image.
- **Reasoning:**
  - Several sessions in one image would share one process scheduler and one class namespace, and one crash would end
    them all.
  - Folders as identity make a copied or renamed folder its own row. They make the state readable without the workbench image.
- **Consequences:**
  - Each session costs 0.2–1.7 GB of disk and one VM's memory (`maxRunningImages`).
  - Two questions must be kept apart: "may I spawn on this installation?" and "which VM is mine?".
  - Destructive steps check fresh state.
- **In the code:** `GtLWorkSession`, `GtLWorkSessionCatalog`, `GtLImageController`, `GtLImageInstallation`,
  `GtLInstallationLock`, `GtLCapacity`.

### DEC-03 PharoLink is the control channel

- **When:** 2026-12-01.
- **From:** the user (PharoLink for the control channel too).
- **Decision:**
  - The workbench image evaluates Smalltalk in the agent image through its PharoLink server, and sends only literals and
    clean block sources.
  - Each call has a timeout and runs in a protected process.
  - It answers a `GtLRemoteResult`: a value, an error or a timeout. After connecting, the channel verifies the image
    directory and the VM session id.
  - The agent image's PharoLink server listens on 127.0.0.1 only, as every server of the workbench does, and the
    channel connects there.
- **Context:**
  - The first real start opened post-mortem debuggers in the workbench image. `PharoLinkRemoteError` is a Notification, so
    `on: Error` misses it.
  - Agent images can be older GT releases; their workbench code is at code version 5 or above (DEC-28).
- **Reasoning:**
  - PharoLink is what GT uses between images, and it gives remote objects for inspection (tool calls, playground).
  - An MCP channel was considered as a second kind and left as a seam (`GtLControlChannelKind`).
  - Only literals cross, so an older image never meets a workbench image class.
- **Consequences:**
  - A failure is a row problem, never a debugger.
  - Driver sources that may name classes an older package lacks look them up with `Smalltalk at:`.
  - Fakes answer the channel in examples.
- **In the code:** `GtLControlChannel`, `GtLPharoLinkControlChannel`, `GtLPharoLinkChannelKind`,
  `GtLChannelConnector`, `GtLRemoteResult`, `GtLStartPharoLinkAction`, `GtLLoopbackPharoLinkServer`.

### DEC-04 One MCP server per agent image; MCP servers as objects

- **When:** 2026-12-01; the servers as objects 2026-12-07/08.
- **From:** the user (the same MCP server by default, with an option to start another; explicit, extensible objects that
  model the MCP server configurations).
- **Decision:**
  - Every agent image starts gt4llm's MCP server as a startup step. Start MCP server adds another at runtime.
  - A run gets one image server, chosen at launch, plus the enabled non-image servers.
  - Servers are `GtLMcpServerConfiguration` objects:
    - agent-image servers are derived from the spec's services and never stored;
    - HTTP and stdio servers can also be configured;
    - known servers are declared by a pragma.
  - Secrets appear only as `${NAME}` references.
- **Context:** the agent works in its image through MCP tools. Clients configure their own servers.
- **Reasoning:**
  - Offering every server at every launch, with no choice at launch, was rejected.
  - Giving session agents the workbench tools server was rejected, because a session agent with workbench tools could stop other
    sessions.
  - Literal secrets in files were rejected.
- **Consequences:**
  - A per-run MCP file.
  - Ports are reported back by the image.
  - The MCP servers section of the form.
  - `GtLImageToolCall` can link transcript tool calls to the image's executed calls.
- **In the code:** `GtLStartMcpServerAction`, `GtLWorkSessionMcpServer`, `GtLGuardedHttpServer`,
  `GtLMcpServerConfiguration`, `GtLAgentImageMcpServer`, `GtLHttpMcpServer`, `GtLStdioMcpServer`,
  `GtLStartMcpServerPlanner`.

### DEC-05 The transcript is the source of activity

- **When:** 2026-12-02/03, refined 2026-12-07/08.
- **Status:** amended by DEC-75: the transcript is read through gt4llm's session reading layer, whose entries
  `GtLAgentActivityBuilder` turns into the activity.
- **From:** the design.
- **Decision:**
  - The monitor reads Claude Code's JSONL transcript incrementally, by byte offset and in bounded chunks. From it come
    the activity, the chat turns, the tool calls, the tokens and the context size.
  - For Terminal the context usage is estimated from the transcript. ACP reports it exactly.
- **Context:** the user wants live detail: context, agents, tools, current work.
- **Reasoning:**
  - The transcript is the only complete record that works for both Terminal and ACP, and after a restart.
  - A statusLine command was rejected, because it would replace the user's own.
  - Parsing terminal output was not possible.
  - Unknown record types are ignored, because Claude Code adds types freely.
- **Consequences:**
  - The reader resets on truncation.
  - An activity snapshot is persisted, so a row is right after a restart.
  - The agent version is recorded per run, because the format drifts.
- **In the code:** `GtLAgentActivityBuilder` over the entries of gt4llm's `GtLSessionEntryReader`, `GtLTranscript`,
  `GtLAgentActivity`, `GtLAgentTurn`, `GtLAgentToolCall`, `GtLContextUsage`, `GtLWorkbenchMonitor`.

### DEC-06 Hooks drop records into a registry folder

- **When:** 2026-12-02/03.
- **From:** the user, who said hooks are installed by default. The mechanism is from the design.
- **Decision:**
  - The agent kind's required hooks (SessionStart, UserPromptSubmit, Stop, Notification, SessionEnd) are list elements
    of the agent folder's Claude settings.
  - Each writes its input atomically to `<root>/registry/<launchId>.<event>.<epoch>-<pid>.json`, with the command
    of the host's shell dialect (DEC-73).
  - Only the lease holder's monitor consumes them.
- **Context:** the workbench must know when an agent started, works, waits for the user or for a permission, and
  ended, without a connection to the agent.
- **Reasoning:**
  - A file drop needs nothing running on the workbench image side, survives a workbench image restart, and works for Terminal and ACP
    alike (the adapter loads the project settings).
  - A socket or HTTP callback would need the workbench image up and a port.
  - Polling the transcript alone cannot tell "needs permission".
  - Records are keyed by launch id, which is fixed per process: one run is one process.
- **Consequences:**
  - An ACP run uses its own adapter process.
  - Hook records are a lenient part of the image contract.
  - A record of a busy session waits for the next tick.
  - Hook elements are owned element by element (DEC-21).
- **In the code:** `GtLClaudeCodeAgentKind>>hookEntriesForRegistry:shell:`, `GtLClaudeCodeAgentKind>>eventKindOfHookNamed:data:`,
  `GtLShellDialect`, `GtLAgentEvent`, `GtLImageContract class>>hookRecordFormat`.

### DEC-07 The workbench image is never saved; state lives in files

- **When:** 2026-12-01/03.
- **From:** the user (the current image is not saved, since things can be running in it).
- **Decision:**
  - Everything the workbench image needs after a restart is a file under the root or the session folders: descriptors,
    journals, categories, settings, the lease.
  - At start the workbench image resets what a snapshot brought back, scans, sweeps the trash and adopts running images.
- **Context:**
  - A saved image restores forked processes and class-side caches.
  - A copied workbench image once renewed the lease on the user's root.
  - Saved worlds keep old UI objects.
- **Reasoning:**
  - Persisting in the image would lose state at every crash and tie it to one image.
  - Files can be read by another workbench image, a person, or an agent.
- **Consequences:**
  - In an image where the workbench is enabled, `GtLWorkbenchEnablement>>#resetAfterImageStart` runs at every start.
  - Home cards rebind on `GtLWorkbenchActivated`, and the activation at start rebuilds the homes.
  - Whether the workbench is enabled is the one state that is saved with the image (DEC-43). Since DEC-61 the
    folder chosen for the workbench is saved with it too.
  - The journal rebuilds operations for the views.
- **In the code:** `GtLWorkbenchEnablement>>#resetAfterImageStart`, `GtLWorkbenchActivated`,
  `GtLWorkSessionTarget>>#operations`.

### DEC-09 Only the monitor probes; everything else reads cached facts

- **When:** 2026-12-02/03.
- **Status:** Amended by DEC-65: the facts of a plan are lazy, memoised reads of what the monitor cached.
- **From:** the design.
- **Decision:**
  - One background worker per workbench probes ports, status files, identities, channels and pulses. It consumes hook
    records and reads transcripts, each probe in its own protected process at a background priority.
  - Views, gates and workbench tools read only the immutable `GtLWorkSessionFacts` it cached.
  - Destructive steps check fresh state themselves.
- **Context:** probes can hang (a busy image, a dead port). The UI runs at priority 40 and MCP requests at 24.
- **Reasoning:** probing from views or tool requests would freeze the UI or the workbench agent's calls. Several probing
  processes would race on the same files.
- **Consequences:**
  - The status can be a few seconds old.
  - `backgroundPriority` stays below 24.
  - The monitor announces only real changes.
- **In the code:** `GtLWorkbenchMonitor`, `GtLWorkSessionFacts`, `GtLWorkSessionStatus`, `GtLBackgroundScheduler`.

### DEC-10 A spec snapshot; profiles only pre-fill a request

- **When:** 2026-12-01/02.
- **From:** the user (a spec snapshot; selecting a profile fills the fields, which the user can still change).
- **Decision:**
  - A request copies a profile's template once. The user edits the copy.
  - Create resolves it into a `GtLWorkSessionSpec`, persisted in `session.json` and never rebuilt from the profile.
  - The default profile of New session is the first one (a local build). The quick start uses the first profile that
    is fast to provision.
- **Context:** profiles change and clients add them. A session must keep running as it was created.
- **Reasoning:**
  - Storing only a profile name would change old sessions when a profile changes, or break them when it is removed.
  - Fixed profiles without editing were too rigid for the user.
- **Consequences:**
  - Every form field is a request edit, so a script can make the same request.
  - The spec carries every strategy as data (DEC-14).
- **In the code:** `GtLWorkbenchProfile`, `GtLWorkSessionRequest`, `GtLWorkSessionSpec`, `GtLWorkSessionCreatePlan`.

### DEC-11 Agent images carry self-contained agent-image packages

- **When:** 2026-12-01; the agent-folder core moved on 2026-12-11.
- **From:** the user (an agent-image package and a workbench package). The move is from the design.
- **Decision:**
  - `Gt4Llm-Workbench-AgentImage`, with `Gt4Llm-Host` and `Gt4Llm-Operations` below it, holds everything that runs in an
    agent image, and uses nothing of the other workbench packages. The agent-image package covers the descriptor,
    strategies, the session files' formats, startup run, agent-folder core, ACP driver, the replay of the session's own
    Epicea work; Host the operating system (DEC-73), the files, formats and traces; Operations the operation core
    (DEC-64) and the typed records. Host and Operations name no class of gt4llm.
  - Methods that need a work session are workbench-package extensions.
- **Context:** agent images can be older GT releases (v1.1.721). Their own workbench code is kept only at code version 5
  or above, under Keep its own code; older agent-image code is refused (DEC-28).
- **Reasoning:**
  - One package for both sides would load UI and workbench image code into every image.
  - The agent-folder core lives in the agent-image package, so the agent image writes the agent configuration the
    workbench image renders (DEC-69) with the agent-image packages alone: the built-in writer needs no workbench package.
- **Consequences:**
  - The guard example `agentImagePackagesNeedNoOtherWorkbenchPackage`, extension methods included, and
    `agentImageExportHoldsEveryPackageItNeeds`.
  - Agent-image code must run on v1.1.721.
  - The bootstrap loads the agent-image packages, which the workbench image reads from its baseline
    (`GtLWorkbenchPackages`), and the spec's client packages with one `MCMultiPackageLoader`, because classes moved
    between them; the former package `Gt4Llm-Workbench-Session`, when the image has it, gets an empty snapshot in the
    same loader.
- **In the code:** `GtLStartupRun`, `GtLAgentFolder`, `GtLAcpSessionDriver`, `GtLStartupScript`,
  `GtLBootstrapExport`, `GtLWorkbenchPackages`.

### DEC-12 Every durable JSON file has its own format and migrations

- **When:** 2026-12-10; `compatibleFormat` came on 2026-12-11.
- **Status:** Amended by DEC-67: the journal of a target is a required record of JSON lines, and one line is a record
  of its own declared format (`GtLJournal class>>#lineFormat`); an action record of a newer type version reads back
  unresolved. The agent image's journal is in the same format, `agent-configuration.json` declares a record format of
  its own (DEC-69), and the Beacon files have no version: Beacon's serializer writes them (DEC-70).
- **From:** the user (JSON files that can evolve and stay backwards compatible). The format design followed.
- **Decision:**
  - Every versioned file declares a `GtLFileFormat` with `<gtLJsonFormat: #durable|#record|#lenient>`: an integer
    version and migration steps on plain dictionaries.
  - Durable files go through `GtLJsonFile`:
    - unknown keys are kept at every level;
    - one backup is made before the first write of an older file;
    - a newer file is read-only, unless its writer declared `compatibleFormat` for additive changes.
  - Status files and hook records are read leniently.
- **Context:** before, only some files had a version. Older shapes were read inside the model, and one rename broke old
  files.
- **Reasoning:**
  - STON and NeoJSON were rejected: one raises on unknown keys, the other drops them.
  - LeJsonV4 was rejected: one global type namespace, it drops unknown keys, and it ties the files to Lepiter.
  - One version for all files was rejected, because files evolve separately.
  - A reader judging "additive" was rejected. An older reader cannot tell a harmless key from one whose loss changes
    behaviour, for example a code policy key that protects against a downgrade.
  - Claude Code's own approach of lenient readers with no per-file version cannot tell a damaged file from a newer one.
- **Consequences:**
  - The model reads the current format only.
  - The Formats view lists every file.
  - A guard example requires every `formatVersion` writer to take its version from a declared format.
  - A migration tool is designed, not built.
- **In the code:** `GtLFileFormat`, `GtLJsonFile`, `GtLFormatMigration`, `GtLFormatReading`, `GtLPersistedKeys`,
  `TGtLKeepsUnknownKeys`, `GtLWorkbench>>gtFormatsFor:`.

### DEC-13 The format reset: every format is version 1

- **When:** 2026-12-11.
- **From:** the user (every format version back to 1, as recommended).
- **Decision:**
  - Every JSON format went back to version 1, in today's shape.
  - All pre-release migration steps and older readers were removed. That includes descriptor steps 1→4 and the frozen
    class-name table, the settings `portRange` step, the manifest hook adoption, the inherited Bedrock setup and the
    older control-port rule.
  - The mechanism stays: steps, backup, newer read-only, `compatibleFormat`, `typeVersion`.
  - `GtLStartupRun class>>codeVersion` became 3, because format 1 now means today's shape.
  - The agent image rename (DEC-74) starts the next formats: `session.json` is format 2, and a file of format 1 is
    refused with "recreate the work session"; `settings.json` is format 2, with one step that renames the four keys of
    the rename; `GtLStartupRun class>>codeVersion` is 4.
  - The names of the offered setup types (DEC-79) make `settings.json` format 3, with a second step.
- **Context:** nothing was released. The older formats existed only on the user's machine. The user moved
  `~/gt/workbench` aside and deleted the older workbench images, so a first release can start clean.
- **Reasoning:** keeping pre-release migrations would carry dead code and examples into the first release, and would
  make the format numbers meaningless to new users.
- **Consequences:**
  - A workbench image from before the reset cannot read a root written now. Going back needs the backups.
  - Some format paths are reached by no example until a format gets its first step.
  - An existing agent folder whose manifest cannot be written is refused.
- **In the code:** every `jsonFormat` method (`version: 1 migrations: #()`), `GtLWorkSessionDescriptor class>>#jsonFormat`
  and `GtLWorkbenchSettings class>>#jsonFormat` (format 3), `GtLFileFormat>>#olderFileReason:`,
  `GtLStartupRun class>>codeVersion`.

### DEC-14 Persisted strategies carry stable types, never class names

- **When:** 2026-12-10.
- **Status:** narrowed by DEC-74: the agent image rename changed persisted types without aliases.
- **From:** the user (no class names hard-coded in files). The type design followed.
- **Decision:**
  - A strategy record is `{"type": …, parameters}`.
  - Types are per role (image source, agent kind, launch mode, code policy…), declared by each class (`jsonType`). A
    renamed type keeps its old name as an alias (`jsonTypeAliases`), except in a rename that the file formats refuse or
    migrate: the agent image rename (DEC-74) changed types with no aliases, before the first release.
  - A role with a single class writes no type.
  - A record can carry its own `typeVersion`.
  - Actions are typed records of the role `action`, with the same flat shape (DEC-64).
  - Client types use a `vendor.name` namespace.
  - A record no class reads stays verbatim as a `GtLUnresolvedRecord`; an action, as a `GtLUnresolvedAction` over it.
- **Context:** `"class": "GtLServiceSpec"` in files meant that any rename broke every older descriptor.
- **Reasoning:**
  - Global type names were rejected: they are longer, and they cannot check that a record fits its slot.
  - Deriving the type from the class name would only move the problem.
  - Keeping unknown records verbatim means a newer or client record survives a round trip.
- **Consequences:**
  - Every new persisted class declares its type, which a guard example checks.
  - The Record types view.
  - A client subclass without a type keeps its class name and reads back only while loaded.
- **In the code:** `GtLTypedRecord`, `GtLRecordTypes`, `GtLUnresolvedRecord`, `GtLUnresolvedAction`.

### DEC-15 Three port ranges, one per service kind

- **When:** 2026-12-10.
- **From:** the user (separate port ranges for control and MCP ports).
- **Decision:**
  - `mcpPortRange` is 8300–8349, `controlPortRange` 9300–9349 and `otherPortRange` 9400–9449, for client daemons and
    other services.
  - One table maps kind to range (`portRangesByKind`).
  - The monitor probes every range.
- **Context:** one range mixed MCP and PharoLink ports. A port's number told nothing about its role.
- **Reasoning:**
  - One dictionary setting was rejected because it does not fit the settings editor.
  - 100-port ranges were rejected because the monitor would probe more ports.
- **Consequences:**
  - Settings have three range keys.
  - A typed port stays where it was typed, even outside its range.
  - The workbench tools' port is never given to a session.
- **In the code:** `GtLWorkbenchSettings>>portRangesByKind`, `GtLPortAllocator`, `GtLPortRangeSettingType`.

### DEC-16 Ports are claimed by every work session until Delete

- **When:** 2026-12-10.
- **From:** the user (a new port avoids the ports already allocated; a session keeps its port when started again;
  deleting the session frees it).
- **Decision:**
  - A new port skips the ports of every work session: reserved, bound, or recorded in a stopped or read-only
    descriptor.
  - At Start a session keeps its recorded ports, unless another live session holds one. Delete frees them.
  - A port plan in `session.json` gives the image a fallback within its range.
- **Context:**
  - The allocator knew only in-memory reservations, and stopped sessions shared ports.
  - A resumed conversation keeps MCP server names, and the user wants a session to keep its ports.
- **Reasoning:**
  - Moving ports at each start breaks agent configurations that name a port.
  - Releasing ports at Stop leads to collisions at the next Start.
- **Consequences:**
  - A workbench image restart re-reserves the ports of live images.
  - Conflict is a state, fixed by Reallocate ports.
  - The Ports view shows shared claims.
- **In the code:** `GtLPortAllocator`, `GtLPortClaim`, `GtLPortPlan`, `GtLStartupRun>>candidatePortsFor:`,
  `GtLAgentImageEnvironment`.

### DEC-17 Claude setups are strategies: Bedrock, None

- **When:** 2026-12-07/08; the folder setup 2026-12-11; plain removed 2026-12-15.
- **Status:** which setups the form offers, and the default, are DEC-51; the Claude folder as one explicit choice of
  every setup is DEC-57. The record type of None is `agentFolder`; records of the removed plain setup are unresolved
  (DEC-79).
- **From:** the user (Claude Code not always through Bedrock, supported both in scripts and in the UI; the names Bedrock
  and plain; choose Bedrock or not, then configure the values).
- **Decision:**
  - `GtLClaudeSetup` is a strategy: its `claudeFolder` is the Claude folder (DEC-57), and its class is the Claude
    settings written for the session, the Claude settings type: None (`GtLNoSettingsClaudeSetup`, the default, writes
    nothing; the provider is the Claude folder's and the agent folder's own) or Bedrock (`GtLBedrockClaudeSetup`). It
    decides the settings keys written, the variables set and removed, and the trust file.
  - Clients add subclasses.
- **Context:** the user runs Claude through Bedrock and sometimes directly. A client configures Bedrock differently.
  An image may write its own folder.
- **Reasoning:**
  - A boolean "Bedrock or not" would leave no room for gateways or other providers.
  - The folder setup exists so that no workbench image key wins over a folder someone else writes.
- **Consequences:**
  - The transcripts and trust file follow the setup's Claude folder.
  - A setup cannot change on an existing session.
  - The form offers the registered setups that the workbench's setting `claudeSignInTypes` lists (DEC-51).
  - The one shared login is now that of whichever Claude folder a session runs with; Log in is offered for None on
    any folder (DEC-57).
- **In the code:** `GtLClaudeSetup`, `GtLBedrockClaudeSetup`, `GtLAbstractBedrockClaudeSetup`,
  `GtLNoSettingsClaudeSetup` (the folder setup, renamed), `GtLClaudeLogin`.

### DEC-18 Bedrock is written into the agent folder; defaults come from the workbench and `~/.aws/config`

- **When:** 2026-12-09.
- **Status:** since DEC-57 a missing value no longer comes from the user settings of the Claude folder: the order is
  the workbench's Bedrock settings, then `~/.aws/config`, then the region's model ids. Bedrock is written only when
  the request chooses it as the Claude settings written for the session; a Claude folder whose own settings set
  Bedrock needs no workbench Bedrock at all.
- **From:** the user (the workbench image is started from the Dock, so there are no Bedrock variables to inherit; an explicit
  way to configure the settings in the Claude folder, `~/.claude` preferred for Bedrock; defaults so that a session
  starts at once).
- **Decision:**
  - `GtLBedrockClaudeSetup` writes `CLAUDE_CODE_USE_BEDROCK`, the AWS profile and region, the model id per family and
    `awsAuthRefresh` as owned keys of `.claude/settings.local.json`.
  - A missing value comes, in order, from the workbench's Bedrock settings, then `~/.aws/config`
    (`GtLAwsConfiguration`: the only profile, else the first SSO one, else default), then the model ids of the
    region. (Until DEC-57 the user settings of the Claude folder came second.)
  - The Claude folder is `~/.claude` unless one is chosen (DEC-57).
- **Context:** sessions inherited Bedrock from a terminal-started workbench image. A Dock-started workbench image has none of those
  variables, so its agents could not reach Bedrock.
- **Reasoning:**
  - Inheriting the process environment was rejected, because it does not exist in the normal case.
  - `.claude/settings.json` was rejected because the local file wins over it, and personal values belong in local.
  - A free settings part was rejected because the workbench would never remove its keys.
  - Defaults from `~/.aws/config` let a session start at once.
- **Consequences:**
  - Claude Code started by hand in the folder reaches Bedrock too.
  - A folder that turns Bedrock off is a conflict the request refuses.
  - The form's "use as the workbench's Bedrock settings" action.
- **In the code:** `GtLBedrockClaudeSetup`, `GtLAwsConfiguration`, `GtLClaudeFolderSettings`,
  `GtLClaudeSettingsEntry`, `GtLWorkbenchSettings>>bedrockSetup`, `GtLWorkbench>>useBedrockSettingsOf:`.

### DEC-19 Claude settings are one explicit object

- **When:** 2026-12-07/08.
- **From:** the user (model, effort, ultracode, mode and language, English by default, and the default or 1M context,
  modelled explicitly as objects; the fine-grained settings stay).
- **Decision:**
  - `GtLClaudeCodeSettings` holds the model, the context size (default, 1M or 200K), effort, ultracode, permission
    mode and language.
  - It turns them into Terminal flags and `--settings`, ACP request entries and configuration options, and environment
    entries.
  - Defaults are not passed, except language and permission mode, unless they are left to the agent folder.
  - A Terminal change applies at the next run. A live ACP change is sent to the session and kept for the next run.
- **Context:** the hard-coded `--permission-mode auto` and the launch mode's permission parameter did not cover the
  user's needs.
- **Reasoning:**
  - Two context values (default or 1M) cannot ask for 200K.
  - The ACP language goes in an appended system prompt, because the adapter has no option for it. A settings file is
    wrong for shared folders.
  - A model the adapter rejects fails the start, because a session silently on another model is easy to miss.
- **Consequences:**
  - The header's properties expander.
  - The transcript records effort and mode.
  - 200K needs two variables.
- **In the code:** `GtLClaudeCodeSettings`, `GtLClaudePermissionMode`, `GtLClaudeModelChoice`,
  `GtLAcpSessionProperties`, `GtLNextRunProperties`.

### DEC-20 MCP delivery is a choice, strict by default

- **When:** 2026-12-11.
- **Status:** holds for Claude Code, in both launch modes: through ACP strict asks claude-agent-acp for
  `strictMcpConfig` in its Claude Code options (an agent image whose gt4llm cannot pass them runs not strict, with a
  note). Codex has two deliveries in both launch modes: only the run's servers, Codex's own turned off for the run
  (`GtLCodexTurnsOffItsOwnMcpDelivery`, `#codexRunOnly`, the default), or the run's and Codex's own
  (`GtLCodexMcpDelivery`, `#codexConfig`; DEC-52). A server a delivery cannot carry
  is refused with that delivery's remedy (`GtLMcpDelivery>>#headersHelperRemedy`), and a request refuses a delivery
  its agent does not offer in its launch mode (`GtLAgentKind>>#useMcpDeliveryChoice:among:in:`).
- **From:** the design, from what a client needs.
- **Decision:** `GtLMcpDelivery` on the Claude agent kind has three values:
  - the run's file with `--strict-mcp-config` (the default);
  - the run's file without strict;
  - the agent folder's `.mcp.json`, rewritten before each launch in a per-session group.

  HTTP servers may name a `headersHelper`.
- **Context:**
  - Strict delivery keeps the user's own servers out of sessions.
  - Some setups need inline sub-agent servers, which strict blocks, or a folder whose `.mcp.json` Claude Code started
    by hand should also see.
- **Reasoning:**
  - Only strict would block those setups.
  - Only `.mcp.json` would let user-scope servers in and break shared folders.
  - Through ACP the same three are offered: strict travels as a Claude Code option of the request.
- **Consequences:**
  - A shared folder with folder delivery is refused unless server names differ.
  - A worker sub-agent export is refused for a strict controlling agent.
  - When the image writes `.mcp.json`, a launch on another service is refused.
- **In the code:** `GtLMcpDelivery`, `GtLStrictRunMcpDelivery`, `GtLRunMcpDelivery`, `GtLFolderMcpDelivery`,
  `GtLMcpDelivery>>refusalOfImageServices:in:`.

### DEC-21 The agent folder is written key by key, with ownership records

- **When:** 2026-12-02/03 (manifest), 2026-12-09 (settings entries), 2026-12-11 (list elements, records per writer).
- **From:** the user (the creator owns shared configuration; no global settings). The rest is from the design.
- **Decision:**
  - Structured files (`.claude/settings*.json`, `.mcp.json`) are written key by key, and list keys element by
    element. Whole files are recorded with their digest.
  - Each writer has its own record:
    - the folder's configuration;
    - workbench image groups (what a launch writes);
    - one `GtLImageAgentFolderRecord` per session and image writer; since DEC-69 the agent image's record of the
      built-in writer is the workbench's record of the agent configuration.
  - A key or file the user changed, or the folder sets itself, is kept.
  - Every write starts from the manifest on disk, and a stale save is refused.
- **Context:** agent folders are shared between sessions, edited by users, and written by the workbench image, the agent
  image and clients.
- **Reasoning:**
  - Overwriting whole files would destroy user edits and other writers' keys.
  - One manifest section for all writers was rejected, because it allowed two writers on one file.
  - A separate image manifest keeps one writer per record.
- **Consequences:**
  - Refresh configuration can tell stale from edited.
  - Delete removes only what its records own.
  - Two records writing the same entry co-own it.
- **In the code:** `GtLAgentFolder`, `GtLAgentFolderManifest`, `GtLAgentFolderRecord`, `GtLImageAgentFolderRecord`,
  `GtLClaudeSettingsFile`, `GtLClaudeSettingsListEntry`, `GtLAgentConfigurationPlan`, `GtLRefreshConfigurationPlanner`.

### DEC-22 A conversation is continued by copying its transcript

- **When:** 2026-12-11.
- **Status:** holds for Claude Code. A Codex conversation is resumed by id, nothing copied (DEC-55).
- **From:** the user (continue, in a new image, a conversation whose folders were deleted, from the form or a workbench
  action).
- **Decision:**
  - At Create, before any process starts, the latest `<id>.jsonl` and its sidecar folder are copied into the new agent
    folder's project in the Claude folder the session runs with (DEC-57), which is also the only folder the
    conversation is searched in.
  - The conversation records its `origin`.
  - Terminal resumes with `--resume`, and ACP loads the id.
  - Entry points: the Actions menu, the Start card, the form's conversation choice, and the launch tool.
- **Context:** `claude --resume` from another folder appends to the old file with the new `cwd`. The SessionStart hook
  then reports a path that does not exist, and the workbench reads the wrong transcript.
- **Reasoning:**
  - Resuming in place across folders gives wrong paths.
  - Moving the file would take it away from its original folder.
  - With a copy, the computed path, the hook path and the writes agree.
- **Consequences:**
  - A failed copy starts nothing, and Retry runs the copy again.
  - Delete keeps the copy in the Claude folder.
  - A conversation that a work session owns is refused: it is continued there.
- **In the code:** `GtLClaudeFolderConversations`, `GtLClaudeFolder`, `GtLClaudeConversationToContinue`,
  `GtLImportConversationAction`, `GtLClaudeCodeAgentKind>>importConversation:into:`,
  `GtLWorkSessionRequest>>continueConversation:`.

### DEC-23 For ACP, other copies are set aside, never deleted

- **When:** 2026-12-11.
- **From:** the design, after a live finding.
- **Decision:** an ACP continue renames the other copies of the conversation to `<id>.superseded-<yyyymmdd-hhmm>.jsonl`.
  gt4llm's store and Claude skip that pattern. The option `keepsOriginalTranscript` leaves them. Terminal only copies.
- **Context:** claude-agent-acp 0.114.0 replays the first project folder, by name, that holds `<id>.jsonl`, so the tab
  could replay the old copy.
- **Reasoning:**
  - Deleting the copies was rejected: nothing of the user's is deleted.
  - Renaming the project folder would affect other conversations.
  - Accepting the stale replay would show the wrong history.
- **Consequences:** copies that no work session owns are renamed too, which is a known limit.
- **In the code:** `GtLClaudeConversationToContinue`, `GtLWorkSessionRequest>>keepsOriginalTranscript:`,
  `GtLWorkSessionRequest>>setsAsideOtherTranscripts`.

### DEC-25 Folders are named by time, not by title

- **When:** 2026-12-10.
- **From:** the user (folders named like `session-20261209-1827-sx3t`, not by the session name, with an option to give
  the folder name).
- **Decision:**
  - Session and agent folders are `session-<yyyymmdd>-<hhmm>-<4 base-36>`, whatever the title.
  - The title is shown. Claude's own title is shown when none is given.
  - An explicit folder name (`[a-z0-9-]`, at most 64) uses `GtLExplicitNamingPolicy`. It is compared case-folded and in
    Claude's slug form, and refused when it exists.
  - Folders are created exclusively.
- **Context:**
  - Titles made long, unsafe and colliding folder names.
  - Claude maps `_` and `.` to `-` in project slugs, and APFS is case-insensitive.
- **Reasoning:**
  - Slugs of titles collide, and change meaning when the title changes.
  - A time stamp sorts and tells when a session began.
- **Consequences:**
  - Old folders are not renamed.
  - Naming policies are not persisted, so they have no type.
  - The folder name is rarely changed, so the form puts it in its last section (DEC-47).
- **In the code:** `GtLWorkSessionNamingPolicy`, `GtLExplicitNamingPolicy`, `GtLClaudeFolder class>>#slugOfPath:`,
  `GtLWorkSessionRequest>>folderName:`.

### DEC-28 The agent image code policy

- **When:** 2026-12-11; changed in place on 2026-12-20 (the labels, and keeping own code needs code version 4) and on 2026-12-24
  (keeping own code needs code version 5, whose process identities read in UTC).
- **From:** the user (no synchronization, or the workbench code sent from the current image, with not syncing as a
  typical future case; the recommendation taken; on 2026-12-18 the field "Agent image code" and its three labels, and
  no backward compatibility before the first release). The design chose the defaults.
- **Decision:**
  - The field Agent image code, `GtLCodePolicy`, has three values: Take the workbench image's code (`workbenchImage`),
    Take it if newer (`newer`, the default) and Keep its own code (`own`).
  - One load decision, plain code answering `#load`, `#keep` or `#refuse`, runs in `startup.st` before any workbench
    code. The workbench image evaluates the same rule for the form and for validation.
  - Images are compared by `GtLStartupRun class>>codeVersion`. Take it if newer never replaces the image's own code by
    the same or a lower version.
  - Keep its own code keeps only workbench code of code version 5 or above (`GtLOwnCodePolicy class>>#oldestOwnCodeVersion`):
    code of version 4 writes the start time of its process in local time, and the workbench image, which reads it in
    UTC, would never find that image ready. An image without workbench code or with older code is refused, and the
    refusal is one text built in the image (`GtLCodePolicy>>#refusalTextSource`) that names the image's code version and
    the two other choices. Kept code is checked only by its code version, not for workbench packages.
  - Take the workbench image's code loads over newer workbench code of the image too, on purpose: it is the choice that
    runs exactly the workbench image's code, a downgrade included.
  - A copy of the workbench image takes the workbench image's code by default, so its unsaved changes reach the copy.
- **Context:** once GT ships the workbench, users keep one workbench image and download newer releases. Loading the
  workbench image's older code would downgrade them. Nothing is released yet, so workbench code from before the agent
  image rename is not supported in an agent image that keeps its own code.
- **Reasoning:**
  - Keep its own code as the default for releases, as first proposed, fails for an older release that cannot read what the
    workbench image writes.
  - A digest-only comparison cannot order versions.
  - An empty `firstReleaseWithWorkbench` must not mean "take the workbench image's code".
  - Checking kept code for every workbench package of the export would refuse a kept image whenever the bootstrap list
    grows; the code version already says what the image can do.
  - A refusal text fixed in the workbench image could not say which code version the image has; built in the image, the
    startup failure and the workbench image's validation say the same sentence.
  - The labels say what happens to the agent image ("take", "keep"). "Push" read as code moving by itself, and "The image's
    own code" did not say what happens to the image.
- **Consequences:**
  - Keeping is per package, so client packages still load.
  - Keep its own code is refused before the start for an image known to have no workbench code or older code.
  - Change agent image code for stopped sessions.
  - `GtLWorkbenchImageGtBase` tells which releases carry no workbench code.
  - The texts say what the number is: "workbench code at code version 5", with an explanation in the image code's
    view and the form's tooltip. A bare version number made users ask which version it was.
  - Under Keep its own code, an agent image is supported only with code of the same build: builds between two releases
    all say code version 5.
- **In the code:** `GtLCodePolicy`, `GtLWorkbenchImageCodePolicy`, `GtLNewerCodePolicy`, `GtLOwnCodePolicy`,
  `GtLAgentImageCode`, `GtLStartupScript>>#codePolicySource`, `GtLChangeCodePolicyPlanner`.
- **Examples:** `GtLCodePolicyExamples>>#codePoliciesSayWhatTheyDoWithTheImagesCode`,
  `#ownKeepsCodeOfVersionFiveOrAboveAndRefusesTheRest`, `#newerPolicyReplacesTheCodeOfBeforeUtcStartTimes`,
  `GtLWorkbenchCodePolicyExamples>>#ownCodeBelowVersionFiveIsRefusedWithItsVersion`,
  `#ownCodeWithoutWorkbenchCodeIsRefusedWithThatReason`, `#keptCodeOfTheOldestOwnVersionLoadsOnlyTheClientPackagesItLacks`,
  `#workbenchImageCodeReplacesNewerCode`, `#formShowsAgentImageCodeOnTwoLines`.

### DEC-29 No Claude and no images on CI; fakes of the outside world

- **When:** from 2026-12-01, made explicit 2026-12-09.
- **From:** the user (model examples and scripter examples; testable in isolation, since CI has no Claude and should not
  start several images).
- **Decision:**
  - Every behaviour has an example at the user's level that runs the real code against `GtLWorkbenchEnvironment` fakes:
    a fake operating system (`GtLFakeHost` on each system's host, with the fake processes `GtLFakeWorkbenchProcesses`), fake channels and
    ACP image, a fake clock and waiter, memory file systems, and a script agent.
  - Each example says in its selector or comment what it shows.
  - Live checks are `<noTest>` classes, run by hand on a throw-away root.
- **Context:** CI has no Claude Code, no network credentials and no room for many GT images.
- **Reasoning:**
  - Mocks of single methods were rejected. The fakes model the OS contract (pid files, status files, exit files, ports),
    so the strategies' real command lines run.
  - Live-only tests would leave CI blind.
- **Consequences:**
  - The seams are injected per workbench.
  - Fakes must behave like the real code, which reviews checked.
  - Some behaviour (tab reopen, ACP replay) is covered live only.
  - Examples check that a disabled workbench creates no file and runs nothing at image start. They never enable the
    image's own workbench: they put an enablement of their own in place of the image's, for their own process only
    (`GtLWorkbenchEnablementVariable`).
  - Every script of the documentation is an example (`GtLWorkbenchScriptingExamples`).
- **In the code:** `GtLWorkbenchEnvironment`, `GtLFakeWorkbenchProcesses`, `GtLFakeAcpImage`, `GtLFakeChannelConnector`,
  `GtLScriptAgentKind`.

### DEC-30 One window choice of three values

- **When:** 2026-12-10.
- **From:** the user (a GT GUI or a terminal, with or without a GT window; an ACP session or Claude in a terminal with a
  headless GT image, and an action to open a window later).
- **Decision:**
  - `GtLWindowChoice` has three values over the spec's `vmMode` and `initialWorlds`:
    - A GT window;
    - No window (open one later): interactive, no world;
    - Headless (never a window).
  - Open a GT window opens a marked world, and the ACP tab through a launch-mode hook. A stopped headless session gets
    Start with a GT window.
- **Context:**
  - The two old independent fields allowed meaningless pairs.
  - A VM without `--interactive` can never open a window, because the answer is cached per VM session.
  - Restarting the image would end an ACP adapter.
- **Reasoning:**
  - Letting the world watcher open the tab was rejected in favour of an explicit, testable step.
  - A closed catalogue (not a registry) fits two spec fields that no client extends.
- **Consequences:**
  - ACP runs without a world (DEC-31).
  - The launch tool takes a `window` argument.
- **In the code:** `GtLWindowChoice`, `GtLOpenAGtWindowPlanner`, `GtLAcpLaunchMode>>addOpenGtWindowActionsTo:host:`, `GtLOpenAcpTabAction`,
  `GtLOperationKind class>>startWithWindow`.

### DEC-31 Permissions and questions can be answered from the workbench

- **When:** 2026-12-10.
- **From:** the design, following the user's request for headless images with ACP.
- **Decision:**
  - While no ACP tab shows them, the live run's pending permission requests, sub-agent requests and questions are
    listed through the channel.
  - They are answered from the Permissions page with the Answer permission operation, each to the run that asked.
  - Headless ACP is allowed in every permission mode. A form note says when prompts will wait.
- **Context:** an ACP agent in a headless image asks for permissions nobody could see.
- **Reasoning:**
  - Allowing headless ACP only in modes that never ask was rejected as too restrictive, since the workbench image can always
    answer.
  - Every image the workbench image starts loads the agent-image package, which can list the requests.
- **Consequences:** the workbench agent has no MCP tool for this yet.
- **In the code:** `GtLPermissionsPage`, `GtLPendingPermission`, `GtLPendingQuestion`, `GtLPermissionAnswer`,
  `GtLQuestionAnswer`, `GtLAcpSessionDriver`.

### DEC-32 Terminal and ACP are both launch modes of one API

- **When:** 2026-12-01, ACP built 2026-12-02/03.
- **From:** the user (the command line or Gt4Llm-ACP: both are needed, with an API for either; Terminal.app is fine;
  check what works best for the conversation identity; the adapter download allowed as needed).
- **Decision:**
  - `GtLAgentLaunchMode` subclasses launch and control runs: Terminal, ACP inside the agent image, detached, none.
  - Terminal pre-assigns the conversation id (`--session-id`). ACP captures the adapter's id.
  - Liveness is alive, gone or unknown, and only gone ends a run.
  - The ACP adapter is pinned and installed once per version, and its bundled Claude Code is used.
  - ACP Continue is a new adapter run that loads the conversation, refused while the agent works.
- **Context:** the user works both in a terminal and in GT's ACP chat. Workers need no terminal.
- **Reasoning:**
  - The adapter overrides a pre-assigned id, so ACP must capture it.
  - Treating "unknown" as ended would end runs during a slow probe.
  - Using the user's installed CLI through ACP would couple versions.
- **Consequences:**
  - Capabilities (`canContinue`, `canSendInput`, `hasProcess`) feed the gates.
  - The ACP driver lives in the agent-image package.
- **In the code:** `GtLAgentLaunchMode`, `GtLTerminalLaunchMode`, `GtLAcpLaunchMode`, `GtLDetachedLaunchMode`,
  `GtLNoAgentLaunchMode`, `GtLAcpAdapter`, `GtLAcpSessionDriver`, `GtLAgentLiveness`.

### DEC-33 The agent is not hard-coded

- **When:** 2026-12-01; the second real kind, Codex, and the coding-agent superclass 2026-12-13.
- **Status:** the kind is still the strategy; Codex was built on it (DEC-50, DEC-52), and the form's agent sections
  moved into the kind (DEC-56).
- **From:** the user (it should also work with Codex or another LLM agent, the agent not hard-coded; Codex not in the
  first milestone, but the hooks in place; Claude Code still used, with different configurations).
- **Decision:**
  - `GtLAgentKind` is a strategy. It covers the configuration files, command lines, identity mode, data location,
    activity reader, trust, continuable conversations, ACP client and adapter, setup types (Claude's Claude settings
    written for a session, DEC-57; Codex's sign-in types) and form sections.
  - `GtLCodingAgentKind` holds what a coding agent's command-line program has: its own settings and its setup.
    Claude Code (`GtLClaudeCodeAgentKind`) and Codex (`GtLCodexAgentKind`) are the real kinds. A script kind runs the
    whole path in examples.
  - A new agent is a new subclass; no code outside the kinds tests which agent runs. The agent's own API (its request
    edits, its profiles) names it.
- **Context:** the user wanted Codex or other agents later, and then asked for Codex.
- **Reasoning:** building Codex in the first release would have delayed it. A kind seam with a second, script
  implementation kept the core honest, so Codex needed a new kind, not a new core.
- **Consequences:**
  - Agent-specific objects (settings, setup types, MCP deliveries, transcript readers, conversation stores) live on
    their kind, and so do the nouns their shared texts use (`setupTypeNoun`).
  - The form asks the kind for its sections (DEC-56).
- **In the code:** `GtLAgentKind`, `GtLCodingAgentKind`, `GtLClaudeCodeAgentKind`, `GtLCodexAgentKind`,
  `GtLScriptAgentKind`, `GtLExampleWorkbenchAgentKind`.

### DEC-34 Secrets are never written; HOME is never inherited

- **When:** 2026-12-02/03.
- **From:** the design.
- **Decision:**
  - The spec stores environment variables by name and source.
  - Values are resolved at launch into a 0600 file in a 0700 private folder per root. The agent's wrapper reads and
    deletes that file before the agent starts.
  - Traces and journals keep names only. MCP secrets are `${NAME}` references.
  - The agent's HOME is the account's home from the user database, or the `agentHome` setting.
- **Context:**
  - Values passed as osascript arguments show in `ps`, in Terminal's scrollback and in traces.
  - A copied or CI workbench image has another HOME, and an agent with it stops at onboarding.
- **Reasoning:**
  - Writing values into the descriptor or the wrapper would leak them into the root.
  - Inheriting `$HOME` breaks headless and copied workbench images.
- **Consequences:**
  - The Environment view shows sources, never inherited values.
  - Leftover environment files are swept at activation.
  - A run through ACP sends the environment to the agent image as a literal of the start call; the trace of a remote
    call keeps its source without string literals (2026-12-14: before, its first 160 characters, which could hold the
    start of the environment, reached the journal).
- **In the code:** `GtLAgentEnvironment`, `GtLAgentEnvironmentEntry`, `GtLAgentEnvironmentFile`,
  `GtLAgentWrapperScript`, `GtLAccountService`, `GtLWorkbench>>privateDirectory`, `GtLTraceRemoteCall`.

### DEC-35 The image and the workbench image share a versioned contract

- **When:** 2026-12-11.
- **From:** the design (gaps found in the code policy), following the user's case of newer releases on an older workbench image.
- **Decision:**
  - The files an agent image writes for the workbench image (status, hook records, image manifest, baselines, apply
    reports) and what it reads (`session.json`, the ACP request, `agent-configuration.json` as the part
    `agentConfigurationRead`, DEC-69) form `GtLImageContract`. It has one part per declared
    format, plus the code version.
  - The status writes the contract.
  - A workbench image reads a newer status leniently. The driver refuses a newer ACP request. Delete refuses an incompatible
    newer image manifest.
- **Context:** the workbench image and an agent image may run different workbench versions.
- **Reasoning:**
  - Reading by trial would hide incompatibilities.
  - One global version would force both sides to upgrade together.
- **Consequences:** additive changes need `compatibleFormat`. A newer image changes the descriptor only additively.
  Agent-image code below code version 5 (DEC-28) has no contract: Keep its own code refuses it, and the other two
  choices load the workbench image's code over it.
- **In the code:** `GtLImageContract`, `GtLImageContractPart`, `GtLImageStatus`, `GtLAcpSessionDriver class>>requestFormat`.

### DEC-36 Destructive actions rename to trash first and refuse to lose work

- **When:** 2026-12-02/04.
- **From:** the user (workbench files go after the last delete; people confirm the loss list, agents are refused). The
  rest is from the design.
- **Decision:**
  - Delete and Refresh check fresh state, then rename the folder into `trash/` with a marker. That rename is the commit
    point. Their plan is destructive, so it waits for a person's Run (DEC-64).
  - Then they finish the work, removing links as links.
  - Work that exists nowhere else refuses the operation, or asks a person with the list: uncommitted or unpushed git
    work, the image's own Epicea work.
  - The lease holder's sweep finishes interrupted deletes.
  - Kill never saves, and says what it loses.
- **Context:** sessions hold the only copy of experiments. `FileReference>>delete` follows directory links.
- **Reasoning:**
  - Deleting in place leaves half-deleted rows after a crash.
  - A separate "Delete and discard" kind was not needed: people confirm, agents are refused.
- **Consequences:**
  - The row leaves the scan at once.
  - An agent folder another session uses is never touched.
  - Delete unused submits exactly the previewed plans.
  - A script's `delete` runs its lossy plan; `deleteUnlessItLosesWork` and `submitWithoutConfirmation:` refuse it.
  - A Delete cut after its commit point leaves its trash entry marked interrupted, and the sweep runs the same finish
    steps.
  - Delete unused is one operation of the workbench whose children are the Deletes; each child checks again that its
    work session was not used since the plan was made, and keeps one that is busy when its step runs, at once.
- **In the code:** `GtLDeletePlanner`, `GtLDeleteFinishPlanner`, `GtLMoveSessionToTrashAction`, `GtLKeepBeaconFilesAction`,
  `GtLWorkSessionDeletion`, `GtLTrashEntry`, `GtLSafeDeletion`, `GtLRepositoryWork`, `GtLDeleteUnusedElement`.

### DEC-37 Work sessions keep running when the workbench image quits

- **When:** 2026-12-01/03.
- **From:** the user (leave them running; a one-shot stop all at the next quit).
- **Decision:**
  - When the workbench image quits, running sessions stay running, and the next start adopts them.
  - The setting `stopWorkSessionsOnQuit` or the one-shot `stopAllAtNextQuit` makes the quit run Stop all first.
- **Context:** agents may work for hours, and a workbench image restart should not interrupt them.
- **Reasoning:** stopping everything at every quit would lose running work and make restarts costly.
- **Consequences:**
  - Adoption by identity (pid plus start time) and VM session.
  - Reservations of live images are restored.
  - Stop all is one behaviour behind every entry point.
  - Disabling the workbench applies the same quit policy (DEC-43).
- **In the code:** `GtLWorkbenchActivation>>shutDown`, `GtLStopAll`, `GtLWorkbenchSettings`,
  `GtLWorkbench>>gtQuitPolicyFor:`.

### DEC-38 Workbench tools read cached facts and never lose work

- **When:** 2026-12-02/03.
- **From:** the user (the full derived set of tools; the workbench image has its own agent that controls other images).
  The tool shape and the loss rule are from the design.
- **Decision:**
  - The workbench tools server serves only the workbench tools: list, launch, start, send a prompt, stop, wait, shut down,
    delete, update, stop the image.
  - Tools never call an agent image. They answer from cached facts, and mutating tools only submit operations.
  - A plan that needs confirmation is refused with what it would lose.
  - The completion signal is `agentState` waitingForYou with `lastAnswer`.
- **Context:** the workbench agent may control many sessions without a person watching each call.
- **Reasoning:**
  - One generic `submitOperation` tool was rejected for now: named tools are clearer to an agent.
  - An `acceptLoss` argument was rejected: the workbench agent never throws work away.
- **Consequences:**
  - Tool errors are `GtLWorkbenchToolProblem`. A refused operation answers its reason as the queue and the runner give
    it: "busy with …", "… needs a confirmation in the workbench: …", "already submitted: …", "the plan is stale:
    …"; there is no tool that confirms a plan by its digest.
  - Summaries have LLM data views.
  - Answering permissions is not yet a tool.
  - The tools reach the workbench through the scripts' gated entry point (DEC-44), so they refuse with its reason while
    the workbench is disabled or another workbench image holds the root.
  - `waitUntilWorkSession` delegates to the work session's waits (DEC-46).
- **In the code:** `GtLWorkbenchToolsService`, `GtLWorkbenchTool` and its subclasses, `GtLWorkSessionOperationTool`,
  `GtLWorkSessionSummary`, `GtLWorkbenchAgent`.

### DEC-39 Extension points are generic; client code stays in the client

- **When:** 2026-12-09/11.
- **Status:** amended by DEC-72: a lifecycle hook answers typed actions at the points of a plan.
- **From:** the user (support a client's configuration; learn from a client's code without copying its private data; do
  not hard-code how a client runs its sessions, but find the right ways to extend the infrastructure; never
  name the client).
- **Decision:**
  - A client extends the workbench through pragmas (profiles, layouts, operation kinds, cards, known MCP servers, form
    choices) and subclasses (image sources, Claude setups, writers, startup steps, lifecycle hooks,
    naming, worker exports, hosts), with its own `vendor.name` types.
  - A lifecycle hook, a pre-copy hook among them, answers typed actions at the points of a plan (DEC-72), each a
    `GtLAction` subclass with its own `vendor.name` type; a type that two classes of a role name is refused.
  - Since DEC-61 a client layout decides the root only while no folder is chosen in the image and `GTL_WORKBENCH_ROOT`
    is not set; its other names hold on any root.
  - Client-shaped examples prove each point without client code.
- **Context:** a client runs its sessions its own way, with its own Claude folder layout and operating system needs.
- **Reasoning:**
  - Copying a client's mechanisms into the workbench would make it client-specific.
  - Changing the client's logic is a last resort, used only where the framework cannot be extended well.
- **Consequences:**
  - The form shows a choice by its `formLabel`, without editing the form.
  - Example-only choices appear only on workbenches that name them.
  - Some points are later: form fields for client writers. A client writer is a step of its own beside the built-in
    one, which writes what the workbench image rendered (DEC-69).
  - A client's own New session UI is built on the request API (DEC-45). An example of one, a Tonel package
    that is not loaded into GT, and a brief for a client's agent, which adds the client's way of running sessions on these
    points after verifying every assumption in both images, stay outside the repository.
- **In the code:** `GtLFormChoices`, `GtLExampleImageConfigurationWriter`, `GtLExampleDaemonHook`,
  `GtLExampleSnapshotHook`, `GtLExampleEveryPointHook`, `GtLExampleGatewayClaudeSetup`, `GtLExampleOtherHost`,
  `GtLWorkbench>>exampleFormChoiceClasses:`.


### DEC-40 Instructions come from a Lepiter page

- **When:** 2026-12-07.
- **From:** the user (instructions not as a free text editor but as an explicit object, a Lepiter page the user can edit
  and link to other pages from).
- **Decision:**
  - The instructions part takes its text from a Lepiter page found by title. The default page is "Agent Workbench
    session instructions".
  - The text becomes `CLAUDE.md`. The pages it links to as `[[Page title]]` are named there for the agent to read in
    the image.
  - The form can create the page from the default text.
- **Context:** the user keeps working rules in Lepiter pages and edits them in GT.
- **Reasoning:**
  - A free-text field would duplicate the pages and drift from them.
  - Copying the linked pages into the folder would make two copies.
- **Consequences:** the part keeps the text as the fallback the page is created from. The spec keeps the text resolved at Create.
- **In the code:** `GtLInstructionsPart`, `GtLInstructionsPage`, `GtLWorkbenchProfile class>>defaultInstructionsPageTitle`.

### DEC-41 A Start card and a model-first UI

- **When:** 2026-12-01/11.
- **From:** the user (a phlow tool for the workbench; the sessions list as a tab; a vertical colour bar, categories,
  chat in ACP style, reserved state colours, cards, a timeline; the header, the menus, the chat first; a card in GT's
  Start section beside the Chat card, with no prompt).
- **Decision:**
  - Every object has views that answer its questions, and actions where they help.
  - The entry points:
    - the Start card (`gtLWorkbenchCard`, priority 60);
    - the workbench tool with a narrow Sessions list;
    - the work session tool with a tinted header (title, badge, context %, toolbar, Lifecycle, Actions as an icon),
      Details and Properties expanders, and the Chat tab first.
  - Status badges use reserved colours that no session colour uses.
- **Context:** the user must always see what each session does and act on it.
- **Reasoning:**
  - A list beside a session pane was replaced by side-by-side panes.
  - A Last answer expander in the header was removed: the chat and the Last answer view are enough.
  - A pinned menu keeps the item states it opened with, and the gate is checked at click.
- **Consequences:**
  - Many UI choices are pinned by scripter examples. Clients add cards by pragma.
  - The Start card exists only while the workbench is enabled (DEC-43).
  - Answers are long, so the Sessions rows show what the agent does without the answer, and a turn's texts and the
    Last answer are shown as Markdown.
  - A trace command has a Command line view, so a step can be rerun by hand.
- **In the code:** `GtHomeMultiCardGetStartedSection>>gtLWorkbenchCard`, `GtLWorkbenchHomeCardElement`,
  `GtLWorkbenchPhlowTool`, `GtLWorkSessionTool`, `GtLWorkSessionHeaderElement`, `GtLGlanceStatus`, `GtLPinnableMenu`.


### DEC-42 Stop saves only through a verified channel; unsaved work is kept

- **When:** 2026-12-03.
- **Status:** since DEC-63 saving is not a setting of the session: Stop image always saves when it can, and Stop
  without saving is its own action.
- **From:** the design. The user did not answer this question, so the default was taken.
- **Decision:**
  - Stop image saves the image only when it is ready behind a verified control channel.
  - Otherwise it quits without saving, and keeps the session's own Epicea work of that VM session for the next start.
  - Kill keeps what Epicea wrote, and its plan says so.
- **Context:** a busy or unresponsive image cannot be saved safely. Its work must not be lost.
- **Reasoning:**
  - Never saving loses in-image state such as open tools and data.
  - Always saving can hang on a stuck image.
- **Consequences:** carried and unsaved changes are replayed at start, once per file.
- **In the code:** `GtLStopImagePlanner`, `GtLKillImagePlanner`, `GtLKeepUnsavedWorkAction`, `GtLUnsavedWork`, `GtLCarriedWork`, `GtLSentChanges`, `GtLHeldChanges`.

### DEC-43 The workbench is enabled per image, by a setting saved with the image, off by default

- **When:** 2026-12-12.
- **Status:** the packages do not ship with GT: they are loaded on demand from their own repository (DEC-58). Off
  by default holds for any image that loads them.
  Since DEC-61 the enablement also owns the folder chosen for the workbench (`enableIn:`), and the Coder has a
  Workbench folder… dropdown beside the toggle.
- **From:** the user (all the code loaded in GT, the workbench not active by default; a setting that enables it, and a
  utility that enables it and refreshes the worlds so that the card appears or disappears; no other actions at startup,
  no other files). The design chose where it lives.
- **Decision:**
  - The setting is an object of the image, `GtLWorkbenchEnablement`, kept by `GtLWorkbenchActivation class>>#enablement`
    and saved with the image. It is off in every image that loads the code.
  - The class side of `GtLWorkbenchActivation` is the utility: `isEnabled`, `enable`, `enableAtNextStart` (builds),
    `disable`, `disableStoppingOperations`. `enable` and `disable` refresh the home of every open world. The Coder has
    a toggle that disables in the background.
  - Disabled means: no startup handler, no Start card (`GtLAbsentHomeCard`, which GT's section drops), a gate that
    answers nil before any workbench is made, tools and service that refuse with the reason. A workbench that was
    active refuses to act: its lease is withdrawn, and open tools are told.
  - An image of an earlier version stays enabled only when its default workbench is active.
  - An account that wants all its workbench images enabled puts a guarded `enable` into a Pharo startup script; no
    workbench code reads a preference file.
- **Context:**
  - The packages are to ship with GT, where most users never use the workbench. Before, loading the code registered a
    startup handler in every image.
  - GT switches a loaded package with class-side `enable`/`disable`/`isEnabled` state saved with the image
    (`GtAutomaticNetworkProxySetter`, `GtPagerSettings`, gt4llm's `GtLFeatures`). It has no preference that switches
    a package.
- **Reasoning:**
  - A preference file was rejected: it would need a handler that reads it at every start of every image, which is
    exactly what disabled must not do.
  - Per image fits the model: one workbench image per root (DEC-01).
  - A bare flag was rejected: the enablement also holds the image's activation, the session manager it registers with
    and the homes it refreshes, so examples can build their own on a memory workbench.
  - `enable` in the build image was rejected: it would take the lease of the user's root before the save. The build
    uses `enableAtNextStart`, and the saved image activates at its next start.
  - Only a stop of the entry points was rejected: an operation admitted before the disable, or an open tool, could still
    act. Withdrawing the lease reuses every existing check of the one-writer rule.
  - A disable that waits for running operations was rejected: it runs in the UI process. It is refused with the
    operations named, or cancels them on request.
- **Consequences:**
  - The user's workbench image enables the workbench explicitly, once.
  - While a disabling runs, `enable` and a second `disable` are refused (`GtLWorkbenchEnablementBusy`), and the queue
    admits only the quit policy's shutdowns.
  - Examples swap the enablement for their own process only (`GtLWorkbenchEnablementVariable`), and home examples use
    GT's Start section rebuilt in the example's process.
- **In the code:** `GtLWorkbenchEnablement`, `GtLWorkbenchActivation class>>#enable`,
  `GtLWorkbenchActivation class>>#disable`, `GtLWorkbenchEnablement>>#migrateAnEarlierVersion`, `GtLAbsentHomeCard`,
  `GtLWorkbenchLease>>#withdrawBecause:`, `GtLWorkbenchDeactivated`, `GtLWorkbenchDisabling`,
  `GtHomeMultiCardGetStartedSection>>#gtLWorkbenchCard`.

### DEC-44 Scripts reach the image's workbench through one gated entry point

- **When:** 2026-12-12.
- **From:** the user (a `GtLWorkSessionRequest` made programmatically, from which the workbench creates a new session;
  expressive, clear, object-oriented scripts).
- **Decision:**
  - `GtLWorkbenchActivation workbench` answers the image's workbench, activated as the Start card activates it, or
    signals `GtLWorkbenchNotActivated` with the reason: disabled, enabled only from the next start, being disabled, an
    agent image, or another live workbench image holds the root.
  - `GtLWorkbench class>>default` is the private maker, used only by the enablement.
  - A workbench on another root gets its lease and monitor from `GtLWorkbenchActivation activate:`, and gives them
    back with `deactivate:`. The image's own workbench is disabled, never deactivated.
  - The workbench tools use the same entry point.
- **Context:** a script had no way in: the enablement's gate answered nil, and `GtLWorkbench default` was not gated,
  so a script could write under the root of a disabled workbench. A workbench on another root had no lease and no
  monitor, so its statuses never moved.
- **Reasoning:**
  - Answering nil was rejected: the script fails later with a message not understood, far from the reason.
  - Answering a workbench that another workbench image holds was rejected: it would refuse every write one by one.
- **Consequences:**
  - Scripts and documentation start with `GtLWorkbenchActivation workbench`.
  - A script that sends `activate:` must send `deactivate:`, or the lease of that root goes stale at quit.
- **In the code:** `GtLWorkbenchActivation class>>#workbench`, `GtLWorkbenchActivation class>>#activate:`,
  `GtLWorkbenchActivation class>>#deactivate:`, `GtLWorkbenchNotActivated`, `GtLWorkbench>>#notActivatedReason`,
  `GtLWorkbenchTool>>#workbench`.

### DEC-45 Every edit answers the request; a refused edit is kept on the request

- **When:** 2026-12-12.
- **From:** the user (everything configurable programmatically, so that a client can build a UI on that API for just the
  parts it needs). The design, after two reviews.
- **Decision:**
  - Every edit of `GtLWorkSessionRequest` answers the request, so edits cascade.
  - An edit that cannot apply changes nothing and becomes a `GtLRequestProblem` of the part it concerns, which refuses
    Create until that part is edited again, replaced or removed. `PLAN.md` has the rule in full (Work sessions,
    requests, specs and strategies).
  - `offeredChoicesOf:` lists what each choice edit takes, following the request.
  - A work session without an agent is one null object, `GtLNoAgentLaunchMode`, whose every agent call says so.
- **Context:** edits answered nil or a reason, some failed with errors naming a block, and a refusal a script did not
  check was lost: Create then made a work session other than the one asked for.
- **Reasoning:**
  - Raising an error was rejected: a UI that edits on every keystroke would need a handler around each edit, and a
    half-typed value is normal there.
  - Answering the refusal was rejected: it breaks cascades, and a script that ignores the answer loses the refusal.
  - Keying a refusal by the edit's selector only was rejected: a corrected edit of the same part, or a choice that
    removes the part, must clear it, or Create stays refused for good.
  - The three Bedrock actions stay actions that answer a reason, because they change the workbench's settings and a
    failed import must not block Create.
- **Consequences:**
  - A client's UI shows the request's problems and needs no error handling of its own.
  - The form shows a refused edit as "Part: why".
- **In the code:** `GtLWorkSessionRequest`, `GtLRequestProblem`, `GtLWorkSessionRequest>>#lastRefusal`,
  `GtLWorkSessionRequest>>#forgetRefusals`, `GtLWorkSessionRequest>>#offeredChoicesOf:`, `GtLNoAgentLaunchMode`,
  `GtLWorkSessionSpec>>#launchModeOrNoAgent`.

### DEC-46 Reactions and waits come after the probe that follows the end

- **When:** 2026-12-12.
- **From:** the design, after two reviews of the scripts (the user asked for clear scripts that create, configure and
  drive work sessions).
- **Decision:**
  - `GtLWorkSessionOperation>>#whenEnded:` runs a block once, however the operation ends, refusals at admission
    included, and only after the probe that follows the end. When that probe failed, the block runs and the status is
    stale (`isStale`, `staleReason`). When the probe does not come within the setting `endHookTimeout` (60 s by
    default, a monitor period being longer than the core's 5 s), the blocks are told without it, and the operation
    notes that its status may be stale.
  - Waits have one shape, `within:`: `waitWithin:` answers the outcome, the work session's state waits answer the
    status. A timeout signals `GtLWaitTimedOut`; a target that cannot come signals `GtLWaitFailed` at once.
  - Waits refuse the UI process. Scripts chain `whenEnded:` blocks, and wait only in a fork that handles `Error`.
  - A state wait follows the operation in flight, or the last one submitted while its end is not told yet. An earlier
    refusal or failure never decides it, and an agent-state wait after a prompt never answers with the answer from
    before it.
  - A failing block is noted on the operation and in the monitor's errors, never re-signalled.
- **Context:** after a Shut down ended, the status still said Running until the next probe, so the Delete a script sent
  next was refused. An end action added after submit never ran for an operation that had ended or was refused.
- **Reasoning:**
  - A plain `wait` was rejected: its only bound would be the step timeouts of every queued operation.
  - A promise object was rejected: a third way to wait, which no script needs.
  - Re-signalling a failing block was rejected: it may run in a step's, a probe's or its own process, where a debugger
    in a headless image is worse than a noted failure.
  - Making a state equal its key was rejected: `aState = #running` would hold while `#running = aState` would not.
- **Consequences:**
  - The Permissions page and the Agent image code page use `whenEnded:` too, so a refused answer does not leave them busy.
  - The workbench tool `waitUntilWorkSession` delegates to the same waits.
  - The steps' own end hook is `addEndAction:`, private to them.
- **In the code:** `GtLWorkSessionOperation>>#whenEnded:`, `GtLOperation>>#waitWithin:`,
  `GtLWorkSession>>#waitUntilState:agentState:within:`, `GtLWorkSession>>#followedOperation`, `GtLWaitTimedOut`,
  `GtLWaitFailed`, `GtLWorkSessionStatus>>#isStale`.

### DEC-47 The Conversation block comes right after the agent; the folder name goes last

- **When:** 2026-12-12; the order after the agent 2026-12-13 (DEC-56).
- **Status:** the conversation is chosen with the Spotter of DEC-49.
- **From:** the user (the folder name is not that important and goes elsewhere; choosing an existing conversation to
  continue matters more and moves towards the top; as intuitive as possible). The design chose the layout from two
  mock-ups.
- **Decision:**
  - A bordered Conversation block right after the Agent block says whether the session starts a new conversation or
    continues one of the chosen agent; the conversation is chosen with the Spotter of DEC-49.
  - The folder name moves to a last section.
  - The Start card's Continue, the workbench action and the Conversations view open the form to continue a
    conversation.
- **Context:** continuing took four clicks: a section, the toggle, a nested Choose… dropdown, and Show all, because the
  list showed only conversations whose folder was gone. The folder name was the second field, though nearly everyone
  keeps the default.
- **Reasoning:**
  - Near the top, because choosing a conversation to continue decides more than the folder name, which nearly everyone
    keeps.
  - A separate paste field was rejected: the search takes an id, and offers it only when a transcript has it.
- **Consequences:**
  - The Continue entry points open the shared draft with its conversation Spotter open, so New session shows the chosen
    conversation too.
  - The pasted-id lookup reads the disk, in the UI process, only for a text shaped like an id that matches nothing
    listed.
- **In the code:** `GtLWorkSessionRequestElement>>#initializeConversation`,
  `GtLWorkSessionRequestElement class>>#continuingDropdownOn:menu:`,
  `GtLAgentConversationStore>>#conversationWithPastedId:`, `GtLConversationToContinue>>#matches:`.

### DEC-48 A Lepiter page becomes a Claude Code skill; agents use it only when the user asks

- **When:** 2026-12-12, including the final fix of the workbench agent's rules file.
- **Status:** the skill goes into the agent kind's skills folder: `.claude/skills` for Claude Code, `.agents/skills`
  for Codex (DEC-52).
- **From:** the user (a Lepiter skill page that teaches an LLM agent in the workbench image how to control the workbench
  and its sessions; the user must explicitly ask for the workbench, since this is not the common way sub-agents are
  created).
- **Decision:**
  - A configuration part, `GtLLepiterSkillPart`, renders a Lepiter page into `.claude/skills/<name>/SKILL.md` of any
    agent folder: frontmatter with a name and a description, then the page's text. Each page it links to is a file
    next to it.
  - The setting `workbenchAgentSkillPages` names the pages the workbench agent gets, by default "Agent Workbench:
    controlling work sessions (skill)". Their description says to use them only when the user explicitly asks to use
    the Agent Workbench.
  - The page stays the one source for people (in GT) and for the agent (the skill).
  - Every reader uses the page only when the user asks for the workbench, the workbench agent included: its rules file
    says it controls the workbench through its tools when the user asks (to create work sessions or sub-agents in
    their own images, or to inspect or debug them), and never creates work sessions on its own initiative.
  - Another agent of the workbench image reads the page in Lepiter, named in that agent's own `CLAUDE.md`. The agent of
    a work session gets it through a `GtLLepiterSkillPart` in its profile.
- **Context:**
  - Claude Code lists only a skill's name and description, and loads its text when the description fits the request.
  - The workbench agent runs with the strict MCP delivery, so it sees only the workbench server: it cannot read a
    Lepiter page through a gt-image server.
- **Reasoning:**
  - Putting the text into the always-loaded rules file was rejected: it would load in every conversation, and the
    rules file already lists the tools.
  - Naming the linked pages "to read with getLepiterPageContents", as the instructions part does (DEC-40), was rejected
    here: the workbench agent has no server to read them with. Files next to SKILL.md are Claude Code's way.
  - Names follow the Agent Skills form, which is stricter than Claude Code's.
  - A rules file saying that every request in the workbench agent's folder is a workbench request was rejected in the
    final review: it contradicted the skill's description and the user's rule, and would have turned any request for
    sub-agents into new GT images.
  - Writing the skill into the folder of any other agent was left open (`PLAN.md`, Open points and known limits): it
    would put a manifest into a folder the workbench does not own.
- **Consequences:**
  - A missing page writes nothing and is a note, not a problem, so Create is not refused.
  - The files are owned (DEC-21): Refresh writes a new page text into an unchanged file and keeps an edited one.
  - The workbench image renders the resolved text into `agent-configuration.json` at every start and at Refresh
    configuration (DEC-69), so the agent image writes the skill without the workbench image's Lepiter database.
- **In the code:** `GtLLepiterSkillPart`, `GtLWorkbenchAgent>>#skillParts`, `GtLWorkbenchAgent>>#writeSkillsIn:`,
  `GtLWorkbenchAgent class>>#skillDescription`, `GtLWorkbenchAgent>>#purposeInstructions`, `GtLPageTitlesSettingType`.

### DEC-49 The conversation to continue is found with a Spotter

- **When:** 2026-12-13.
- **Status:** since Codex came (DEC-52) the searches are those of `GtLAgentConversationStore`, over the chosen agent's store
  (a Claude folder, `GtLClaudeFolderConversations`, or a Codex home, `GtLCodexHomeConversations`), and the Conversation
  block follows the agent block (DEC-56). Since DEC-57 the searched Claude folder is the one the session runs with,
  named by the block's line and the button's tooltip, and no other folder is searched.
- **From:** the user (find the conversation to continue with a Spotter search, pasting an id as an alternative, sorted
  as gt4llm's store sorts its sessions, `GtLSessionStore`).
- **Decision:**
  - `GtLClaudeFolderConversations` has `<gtSearch>` methods: by title (shown on an empty query, 20 rows), by id, by
    recorded folder (its state too, so "deleted" finds the conversations whose folder is gone), a pasted id that a
    transcript has but the list does not, and the read problems.
  - Its order is the store's (`GtLSessionStore>>#sessions`): the update time descending, then the id.
  - The form's Conversation block is a line saying what the request does, Continue a conversation… (a
    `GtSpotterDropdownButtonStencil` on those searches) and Clear. The New conversation | Continue toggle and the
    inline chooser (`GtLConversationChooserElement`) are gone.
  - The Start card's Continue and the workbench action open the form with the Spotter already open. The
    Conversations view is a columned list; the inspector's Spotter action (`Object>>#gtActionSearchFor:`) gives the
    same searches there.
  - A conversation that some work session has is listed with "continue it in <name>"; choosing it opens that work
    session.
- **Context:**
  - GT's Spotter is the common way to find an object; `GtLClaudeCodeSessionStore` already offers it for the
    sessions of `~/.claude`.
  - A Spotter nested in the form's dropdown was tried first: Escape closes only the Spotter, and choosing leaves the
    form open with the conversation filled in. DEC-47 rejected a popup in the dropdown for these focus and closing
    problems; they did not occur.
- **Reasoning:**
  - The store's own Spotter was not reused: Create needs the latest copy and the other copies (DEC-22, DEC-23), and the
    workbench's list says per conversation whether a work session has it. gt4llm's store now keeps both too: of the
    files of one id the one modified last is the session, the others are its `copies`. The workbench reader stays; only the searches and the
    order follow the store.
  - An explicit New | Continue toggle was dropped: Continue is reached by the search, and Clear goes back.
- **Consequences:**
  - Supersedes DEC-47's inline chooser, its toggle and its Only deleted folders filter. The Conversation block stays
    first and the folder name stays last.
  - The Spotter reads the folder in the background; the pasted-id lookup reads the disk only for an id the list does
    not have.
- **In the code:** `GtLAgentConversationStore>>#gtSearchByTitleFor:`,
  `GtLAgentConversationStore>>#gtSearchByPastedIdFor:`, `GtLAgentConversationStore>>#conversationsToSearch`,
  `GtLWorkSessionRequestElement>>#newConversationSearchButton`,
  `GtLWorkSessionRequestElement>>#chooseConversationFrom:in:`, `GtLWorkSessionRequestElement>>#openConversationSearch`.

### DEC-50 The agent and how it runs are two choices

- **When:** 2026-12-13.
- **From:** the user (support Codex the same as Claude Code; profiles for both, such as a GT release or a local build
  with Codex in a terminal or through ACP; still configurable programmatically).
- **Decision:**
  - A request chooses the agent (role `#agentKind`: Claude Code, Codex, No agent) and, when there is one, where it runs
    (role `#runMode`: Terminal or ACP). The kind (`GtLAgentKind`, DEC-33) says what it can run in; a mode it cannot
    run in is refused with the reason.
  - Changing the agent keeps the parts no agent owns (title, prompt, image, instructions and other parts, MCP servers,
    environment, folder choice) and gives the new agent the workbench's defaults, or the edits it had in this request
    before.
  - Profiles are agent × run mode × image source (`GtLWorkbenchProfile class>>#templateFrom:agent:launchMode:`): GT release
    and local build, each with Claude Code or Codex, in Terminal or through ACP.
  - The run-mode keys are `#terminal` and `#acp`; `useClaudeInTerminal` and `useClaudeThroughAcp` give Claude Code in
    one of them. The older edit names and keys (`useAgentChoice:` with `#claude` / `#claudeThroughAcp`, role `#agent`)
    were removed (DEC-79).
  - The MCP tool `launchWorkSession` takes `agent` (`claude`, `codex`) and `runMode` (`terminal`, `acp`), applied after
    the profile.
- **Context:** before, the form's one agent choice was the launch mode with Claude in its name (`#claude`,
  `#claudeThroughAcp`); a second agent would have doubled every choice.
- **Reasoning:**
  - One choice per combination (Claude in Terminal, Codex through ACP, …) was rejected: it grows with every agent and
    every mode, and the agents differ in their files and flags, not in what a work session is.
  - Renaming the old keys away was rejected at first, so that scripts, specs and the tools written before kept
    working; DEC-79 removed them before the first release.
- **Consequences:**
  - Each agent has its own edits of the request (`claude…`, `codex…`), refused for the other agent with the reason.
  - The request keeps a replaced agent's kind per class until another profile or No agent, so switching back and
    forth loses no edit.
- **In the code:** `GtLWorkSessionRequest>>#useAgentKindChoice:`, `GtLWorkSessionRequest>>#useRunModeChoice:`,
  `GtLWorkSessionRequest>>#useAgentKind:`, `GtLWorkSessionRequest>>#useLaunchMode:`,
  `GtLWorkSessionRequest>>#kindToChoose:`,
  `GtLAgentLaunchMode>>#refusalToRun:`, `GtLWorkbenchProfile class>>#templateFrom:agent:launchMode:`,
  `GtLWorkbenchProfile class>>#addAgent:launchMode:to:`, `GtLLaunchWorkSessionTool>>#settingsEdits`.

### DEC-51 The setup types offered are a workbench setting per agent; Bedrock is hidden unless offered

- **When:** 2026-12-13.
- **Status:** for Claude Code the setup types are the Claude settings types (DEC-57): None and Bedrock; the Claude
  folder is chosen apart from them. For Codex they are its sign-in types. The settings keys keep their first names.
- **From:** the user (users of plain GT should normally not be aware of Bedrock; where it can be used, a flag offers it;
  a Bedrock-only user can drop the plain login in the UI; the same for Codex, which has no Bedrock now; Bedrock off
  everywhere, without a migration).
- **Decision:**
  - Each coding agent kind has a setting with the setup types the workbench offers, in order: `claudeSignInTypes`
    (default `none`, None only) and `codexSignInTypes` (default
    `plain`, `codexHome`). The first offered type is the type of a new request; a built-in profile stores none.
  - The form, the Settings view and the tools show only offered types. With one type the form shows its line, no
    choice (Claude Code with None alone shows not even the line: only the Claude folder, DEC-57). Bedrock's fields, its workbench actions (Load, Save, Import) and its four settings appear only while
    Bedrock is offered. A workbench that offers only Bedrock (`bedrock`) shows no Log in…: Bedrock signs in through AWS
    (Log in is None's, DEC-57).
  - The Settings view shows the checkboxes in the order of the offer: the checked ones first, as offered, so the first
    checked is the type of a new request, then the others.
  - A spec, profile or work session with a type no longer offered stays valid and runs, shown "not offered by this
    workbench". A form or choice edit refuses it; `useClaudeSetup:` / `useCodexSetup:` set it from a script.
  - Codex offers no Bedrock now: a Bedrock type would be one more `GtLCodexSetup` subclass.
- **Context:** Bedrock was the default and always shown, though plain GT users cannot use it.
- **Reasoning:**
  - A single Bedrock flag, as the request first put it, cannot remove the login for a user who only uses Bedrock; a list
    of offered types does both, and a client's own type (a gateway) is offered the same way.
  - Keeping Bedrock for existing roots (a migration) was rejected by the user: the setting brings it back in one
    click, and a work session that uses Bedrock keeps working.
  - Hiding the Bedrock settings (rather than folding them) follows "should not even be aware".
- **Consequences:**
  - Every root, the user's too, starts without Bedrock offered. The examples' memory workbench offers
    `bedrock, none`, so the Bedrock examples kept their assertions.
  - A list without a known type is refused; an unknown name read from `settings.json` (of a newer workbench) is kept
    and ignored, and since DEC-57 one that is typed is refused.
- **In the code:** `GtLSetupTypesSetting`, `GtLSetupTypesSettingType`, `GtLSetupTypesEditorElement`,
  `GtLSetupTypesEditorElement>>#showChecked`,
  `GtLWorkbenchSettings>>#setupTypesOf:`, `GtLWorkbench>>#offeredSetupTypeClassesOf:`,
  `GtLAgentKind class>>#setupTypesSettingKey`, `GtLAgentKind class>>#defaultSetupTypes`,
  `GtLCodingAgentKind>>#completeIn:environment:`, `GtLCodingAgentKind>>#setupTypeTextIn:`,
  `GtLWorkSessionRequest>>#refusalOfSetupTypeChoice:`.

### DEC-52 Codex is a second agent kind with its own files and settings

- **When:** 2026-12-13.
- **From:** the user (two configuration interfaces for Claude Code and Codex, sharing little; the user's `~/.codex`; the
  rest as recommended; as little work as possible using Codex): the design and the code were done with Claude, and Codex
  ran only in a few tiny live checks.
- **Decision:**
  - `GtLCodexAgentKind` is a `GtLCodingAgentKind` next to `GtLClaudeCodeAgentKind`. The two share only
    `GtLAgentSettings` (model, summary, command-line arguments, ACP entries, environment, whether the run acts without
    asking) and the mechanism of the offered setup types of DEC-51 (for Claude Code the Claude settings written for a
    session, DEC-57). Each has its own settings (`GtLCodexSettings`: model, reasoning
    effort, approvals, sandbox, web search), sign-in types (`GtLPlainCodexSetup`, `GtLCodexHomeConfigSetup`), form
    field and edits.
  - Codex uses the user's `~/.codex` by default (logged in already); another Codex home can be chosen.
  - The agent folder has `AGENTS.md` (instructions, then the rules as sections), skills in `.agents/skills`, no
    sub-agents, and for Terminal runs a launch-owned `.codex/config.toml` (the run's MCP servers, the reasoning effort,
    web search).
  - Codex reads `.codex/` only in a trusted folder: a Terminal launch appends
    `[projects."<agent folder>"] trust_level = "trusted"` to the Codex home's `config.toml` and delete removes exactly
    that text; a table the user had is left alone. Through ACP nothing trusts the folder, so no `.codex` file is
    written.
  - Command lines: `codex [resume <id>] -C <folder> [-m …] -a <approvals> -s <sandbox> [-c model_reasoning_effort=…]
    [--search] -- <prompt>`, `CODEX_HOME` always set.
  - Through ACP the workbench runs `@agentclientprotocol/codex-acp` (pinned 2.14.1); the request names the client
    class (`client`); the approvals and sandbox map to the nearest mode of the adapter, never a freer one; an image
    without the Codex client, or with an older driver, is refused before launch.
  - Codex's own MCP servers (the Codex home's and other layers') are read before each launch and, by default, turned
    off for the run (`-c mcp_servers={…}` in Terminal, `CODEX_CONFIG` through ACP); a server of its own named like the
    run's is refused with the remedies. The other delivery keeps them (DEC-20).
- **Context:** the agent kind was a seam from the start (DEC-33), but the base class still assumed Claude in its MCP
  file, its settings keys and its form.
- **Reasoning:**
  - One shared configuration object for both agents was rejected: their options differ (permission mode against
    approvals and sandbox, effort levels, context sizes), and a shared object would fill with fields one agent ignores.
  - A workbench Codex home with its own login (`~/.codex-workbench`) was the design's recommendation; the user chose
    `~/.codex`, which is logged in already. Another home stays choosable.
- **Consequences:**
  - The workbench edits one more file of the user's (`$CODEX_HOME/config.toml`), by appended text only.
  - Not for Codex now: the workbench agent, the agent colour, Bedrock, sub-agents.
- **In the code:** `GtLCodingAgentKind`, `GtLCodexAgentKind`, `GtLCodexSettings`, `GtLCodexSetup`,
  `GtLPlainCodexSetup`, `GtLCodexHomeConfigSetup`, `GtLCodexMcpDelivery`, `GtLCodexTrustFile`, `GtLTomlWriter`,
  `GtLCodexLogin`, `GtLCodexAgentKind>>#prepareAgentFolderFor:in:`,
  `GtLCodexAgentKind>>#commandLineContinuing:conversationId:folder:prompt:shell:turningOff:`,
  `GtLCodexAgentKind>>#writesProjectFilesFor:`, `GtLCodexAgentKind>>#projectConfigurationFor:in:`,
  `GtLCodexMcpDelivery>>#mcpServersTableFor:in:`, `GtLCodexSettings>>#acpModeId`, `GtLAcpAdapter class>>#codexAcp`,
  `GtLAcpLaunchMode>>#checkImageCanDriveAcpIn:`, `GtLAgentConfigurationPart>>#kindWritingInto:`.

### DEC-53 A Codex run's id and state come from its rollout; hooks only when chosen

- **When:** 2026-12-13, revised after a live check.
- **From:** the user (the best option chosen by the design) and a live check.
- **Decision:**
  - By default the workbench writes no Codex hooks. The monitor finds the run's rollout in `$CODEX_HOME/sessions`
    (the oldest top-level session whose `cwd` is the agent folder, started since the launch, of an id no other
    conversation has) and takes its id; the state follows the rollout (a started task without its end is working).
  - The setting `codexWritesHooks` (off) makes new Codex runs in Terminal write the workbench's hooks into
    `.codex/hooks.json`, one command text for every folder; `codexBypassesHookTrust` (off) adds
    `--dangerously-bypass-hook-trust` and implies the hooks. The work session records both in its Codex settings when it is created (the form's draft request keeps nil, so a setting changed while the form is open still counts).
- **Context:** Codex 0.177's TUI stops at startup on hooks it has not reviewed ("Hooks need review … 1. Review hooks
  2. Trust all and continue 3. Continue without trusting") and writes no rollout until answered. The first decision,
  hooks always written without the flag, made every first run wait for the user.
- **Reasoning:**
  - A run must start without a step the user did not ask for, and never run a hook the user did not trust; the
    rollout always exists.
  - The bypass flag by default was rejected: it also skips the review of every other hook of that run.
  - The setting is recorded per work session because the agent image also writes the agent folder and has no
    workbench settings, and because a changed setting must not change a running session.
- **Consequences:** without hooks the state is a few seconds late, and permission prompts are not seen in Terminal.
  With hooks the user reviews them once in `/hooks`, for every folder. Through ACP the adapter gives the id and the
  state, as for Claude.
- **In the code:** `GtLCodexAgentKind>>#capturedIdentityOf:in:`, `GtLCodexHome>>#sessionStartedIn:since:until:excluding:`,
  `GtLWorkbenchMonitor>>#captureIdentities`, `GtLWorkbenchMonitor>>#takesTheLastIdentityScanOf:`,
  `GtLCodexAgentKind>>#liveness:of:in:`, gt4llm's `GtLCodexDecoder`, `GtLCodexSettings>>#completeHooksIn:`, `GtLAgentKind>>#recordWorkbenchSettingsIn:`,
  `GtLWorkbenchSettings class>>#codexSettings`, `GtLPosixShell>>#registryHookCommandFromEnvironmentFor:`,
  `GtLCodexAgentKind>>#eventKindOfHookNamed:data:`.

### DEC-54 Codex's MCP tools are approved when the run acts without asking

- **When:** 2026-12-13, from a live check.
- **From:** a live check.
- **Decision:** with the approval policy `never`, each MCP server the workbench writes into `.codex/config.toml` gets
  `default_tools_approval_mode = "approve"`. With `on-request` Codex asks as usual; through ACP the workbench answers
  the permission requests.
- **Context:** Codex asks for MCP tools even with `-a never`, and then fails the call ("MCP tool call requires
  approval, but approval policy is never"), so a run that acts alone could not call its own image.
- **Reasoning:** "acts without asking" means the same for both agents: Claude's permission mode covers MCP tools too.
  With `on-request` the run asks first, so its tools are not approved.
- **Consequences:** only the servers of the run get it; the user's own servers of the Codex home are untouched.
- **In the code:** `GtLCodexAgentKind>>#projectConfigurationFor:in:`, `GtLCodexSettings>>#actsWithoutAsking`.

### DEC-55 Continuing a Codex conversation resumes it by id

- **When:** 2026-12-13.
- **From:** the design, checked live.
- **Decision:** continuing a conversation of the Codex home in a new work session copies nothing: the first run is
  `codex resume <id> -C <new folder>`, and Codex appends to the same rollout in the Codex home. Continuing a
  conversation whose run is alive is refused with the reason.
- **Context:** Codex keeps a conversation's first folder unless `-C` is given, and refuses a resume while another
  process writes the conversation ("already has an active writer"). Through ACP a Codex conversation is continued
  with `session/resume` when the agent image's gt4llm can (`GtLAcpSessionDriver class>>#resumesSessions`); an agent
  image whose gt4llm cannot (every GT release up to now) continues it by load (`session/load`), and the step's message
  ends with a note that says so, as the message of a run that cannot be strict does. When the agent image's gt4llm
  can resume and only the ACP adapter cannot, the Continue fails with the reason and nothing is replayed. It becomes resume only once a gt4llm release with resume is the
  oldest one supported.
- **Reasoning:** copying the rollout, as Claude's transcript is copied (DEC-22), was rejected: Codex finds a
  conversation by id in its home from any folder, and a copy would be a second conversation with the same id.
- **Consequences:** the conversation's rollout stays where it is; the new work session's conversation records it
  (origin `inPlace`). The Spotter over a Codex home works as over a Claude folder (DEC-49).
- **In the code:** `GtLCodexAgentKind>>#importConversation:into:`, `GtLCodexConversationToContinue`,
  `GtLCodexHomeConversations>>#conversationWithId:` (gt4llm's targeted lookup, with the title and update time of
  `session_index.jsonl`), `GtLConversationToContinue>>#problemsFor:`,
  `GtLCodexAgentKind>>#commandLineContinuing:conversationId:folder:prompt:shell:turningOff:`,
  `GtLAcpSessionDriver>>#continue:with:in:`, `GtLAcpLaunchMode>>#imageResumesAcpSessionsIn:`.

### DEC-56 The New session form starts with the agent

- **When:** 2026-12-13.
- **Status:** since DEC-62 the form has no At start section.
- **From:** the user (a deep planning of how best to restructure the New session dialog, still configurable
  programmatically; the interface is one way).
- **Decision:**
  - The right column starts with the agent block (Claude Code | Codex | No agent, then Runs in Terminal | ACP; a mode
    the agent cannot run in is disabled with its reason), then the Conversation block over the chosen agent's
    conversations, the title and prompt, Image, the kind's own sections (`GtLAgentKind>>#formSectionsFor:`), Agent
    folder, MCP servers ("How <agent> gets them"), Instructions, At start and Folder name.
  - The form names no agent class: each kind gives its sections and field element; the request gives the choices.
- **Context:** the form had fixed Claude Code and Model sections, and an Agent section that mixed the run mode and the
  agent folder.
- **Reasoning:**
  - The agent decides which other fields exist, so it comes first; the run mode next to it shows at once what the
    agent can run in.
  - Fixed Claude Code and Model sections with a "no Claude settings" line for another kind (DEC-33) would have left a
    second agent without its fields.
- **Consequences:** a third agent adds its sections in its kind; the form, scripts and the MCP tools make the same
  request (DEC-45).
- **In the code:** `GtLWorkSessionRequestElement>>#initializeAgentBlock`,
  `GtLWorkSessionRequestElement>>#showSectionsOf:`, `GtLAgentFormSection`, `GtLAgentFieldElement`,
  `GtLClaudeFieldElement`, `GtLCodexFieldElement`, `GtLCodexAgentKind>>#formSectionsFor:`,
  `GtLAgentKind>>#mcpDeliveryNoteIn:`.

### DEC-57 Claude Code runs with one explicit Claude folder; the workbench writes Claude settings only when chosen

- **When:** 2026-12-14/15.
- **From:** the user (the Conversation part and the choice of the Claude folder were confusing; the Claude folder
  should default to `~/.claude` and let the user choose another, because users keep different folders with different
  setups; the folder the conversations are searched in must be explicit, one folder now, maybe a list later; the main
  place to configure Bedrock or not should be the work session's own settings, not the default Claude folder; enabling
  Bedrock should write the Bedrock settings into the session's Claude settings, and other such settings may come
  later; the UI shows that part only where it is offered). Confirmed with the user: the plain type goes away,
  Bedrock values no longer come from `~/.claude/settings.json`, no search outside the chosen folder, one choice of
  written settings rather than a list of presets, Codex as it is for now, and a workbench setting for the default
  folder.
- **Decision:**
  - "How Claude Code runs" (the Claude setup, `GtLClaudeSetup`) is two things. First, one Claude folder: Claude's
    default, `~/.claude` of the agent home, unless the request, a profile's `CLAUDE_CONFIG_DIR` or the workbench
    setting `claudeFolder` names another (in that order). A typed `~` is the HOME of the agent, a profile's when it
    sets one. Claude's default is stored as no folder and sets no `CLAUDE_CONFIG_DIR`, also when typed as `~/.claude`
    or as its full path. The provider and everything else come
    from that folder's settings and the agent folder's own; the workbench enables nothing by itself.
  - Second, by the setup's class, the Claude settings the workbench writes for the session into the agent folder's
    `.claude/settings.local.json`: None (the default, choice `none`, `GtLNoSettingsClaudeSetup`, writes nothing) or
    Bedrock (`bedrock`, `GtLBedrockClaudeSetup`); a client adds its own as a subclass. It is one choice per session,
    not a list of presets that combine.
  - Which choices a workbench offers stays the setting `claudeSignInTypes` (default: None only). With the default the
    form shows only the Claude folder; the choice "Claude settings written for this session" and the Bedrock box
    appear while Bedrock is offered. The texts call them Claude settings types, the Claude settings the workbench can
    write for a session, never sign-in types.
  - The Conversation part names the Claude folder it searches and searches only that folder (the Spotter and a pasted
    id); a conversation of another folder is copied into the session's folder at Create, as before.
  - The type `plain` (Claude Code on `<agent home>/.claude-plain` with Bedrock turned off) is removed. Its records and
    the names `plain` and `agentFolder` read as None at first; DEC-79 removed those readers.
  - Bedrock's missing values come from the workbench's Bedrock settings, then `~/.aws/config` of the agent home, then
    the region's model ids, no longer from the Claude folder's `settings.json`; the region check still counts a
    region given there, since Claude Code reads it.
  - Log in… is offered for None, on any folder, Claude's default included; it opens Claude Code on the folder and
    with the HOME a work session of the request would use. Bedrock has none: a workbench that offers only Bedrock shows no Log in….
    The workbench agent has the same login in the workbench's actions menu (Log in Claude Code for the workbench agent),
    on the folder it runs with and on the same terms: none when it runs with Bedrock.
  - A typed Claude's default (`~/.claude`) does not override a `CLAUDE_CONFIG_DIR` that the agent's environment sets
    (a profile's): Claude Code runs with the environment's folder, and the note under the editor says so ("~/.claude
    is Claude's default, but this profile sets CLAUDE_CONFIG_DIR=…, which Claude Code uses: type another folder, or
    use a profile without it").
  - The settings key `claudeSignInTypes`, the record types `agentFolder` and `bedrock` and their shapes are kept;
    `settings.json` names None in `claudeSignInTypes` as `none` (DEC-79).
  - Codex is unchanged: its two sign-in types, its Codex home per type.
- **Context:** the user's root offered plain first, so every new request ran on `~/.claude-plain` with Bedrock forced
  off, and its Spotter searched that folder, while the existing work sessions ran Bedrock on `~/.claude`. Nothing in
  the form named the folder the Spotter searched, which was decided by a choice further down. The user had also moved
  the Bedrock settings out of `~/.claude/settings.json`, from which Bedrock took its values. Setting
  `CLAUDE_CONFIG_DIR=~/.claude` is not Claude's default: Claude then looks for its login and trust inside that folder
  instead of `~/.claude.json`.
- **Reasoning:**
  - A folder per setup type (plain's `~/.claude-plain`) mixed two questions: which folder Claude Code runs with, and
    what the workbench writes. A user who keeps `~/.claude-bedrock` with Bedrock in its own settings needs no
    workbench Bedrock at all; one who wants the workbench to write Bedrock for a session needs no special folder.
  - Plain forced Bedrock off with a required local key and removed the Bedrock variables, so a folder configured for
    Bedrock could not bring it back: that contradicts "the provider comes from the folder's settings". None does what
    remained of plain's purpose, and `~/.claude-plain` is now just a folder one may choose.
  - Reading Bedrock values from the Claude folder's `settings.json` made the user's default folder a hidden source of
    the workbench's Bedrock configuration; the workbench's own settings and `~/.aws/config` are explicit.
  - A list of combinable presets was rejected for now: one choice keeps the form and the ownership of the written keys
    simple, and a client's need is one more subclass.
  - Bedrock as a configuration part (`GtLSettingsPart`) was rejected: parts are a list and agent-neutral, while Bedrock
    is one choice with its own validation, model ids, form box and workbench defaults; and moving its record out of
    the agent kind would change the configuration digest and break older agent images.
  - Keeping plain as one more choice was rejected: its own folder and its forced Bedrock-off are what the explicit
    folder and None now say, and a second way to get a folder would bring back the confusion the user reported.
  - The choice is named `none` in the form, the setting and scripts, while records keep `agentFolder`: the name says
    what the choice does, and agent images still read the records.
  - The settings key was kept because settings keys have no alias mechanism, and older workbench images and documented
    scripts use `claudeSignInTypes`; only its label and description changed. The record types were kept so that older
    agent images read new records and the configuration digest of a None or Bedrock record is unchanged.
  - Login was kept for None only so that a workbench that offers only Bedrock still has no Log in… button (DEC-51).
  - Removing an inherited `CLAUDE_CONFIG_DIR` when Claude's default is typed on purpose was rejected for now: Claude's
    default is stored as no folder, so it would need a flag in the request and its records; the note names the folder
    Claude Code uses and the two ways to choose another.
  - Codex stays as it is until the same question is asked for it (an open point).
- **Consequences:**
  - The workbench agent's setup is the first offered choice on the folder of `claudeFolder`: by default None on
    `~/.claude`, so it uses that folder's login and trust, where it used plain on `~/.claude-plain` before.
  - A plain work session's record is unresolved, and a script that sends `useClaudeSetupChoice: #plain` is refused
    (DEC-79); it types `claudeFolder: '~/.claude-plain'` for that folder.
  - A `settings.json` of format 2 with `plain, agentFolder, bedrock` offers None and Bedrock, once each, and is written
    back as `none, bedrock` (DEC-79).
  - Bedrock chosen for a session is written into `settings.local.json`, which Claude Code reads before the Claude
    folder's settings: on a folder that has its own Bedrock settings it replaces their profile, region and model ids.
    Such a folder is run with None.
  - A client's code that named `GtLPlainClaudeSetup` must use `GtLNoSettingsClaudeSetup` and a folder; one that named
    `GtLFolderClaudeSetup` uses its new name `GtLNoSettingsClaudeSetup`.
  - A change of `claudeFolder` reaches the next new request, not a draft already open.
  - A setup a script gives with `useClaudeSetup:` is copied, and its own folder follows the rules of a typed folder: a
    full path of the HOME's `.claude` sets no `CLAUDE_CONFIG_DIR`, `~/…` is inside the agent's HOME, and a relative
    folder is a problem of `validate`.
- **In the code:** `GtLClaudeSetup`, `GtLClaudeFolder class>>#storedPathOf:home:`, `GtLClaudeFolder class>>#fileAtTypedPath:home:ifNotInHome:`,
  `GtLClaudeSetup>>#claudeFolderNotesForHome:`, `GtLWorkSessionRequest>>#claudeLogin`, `GtLClaudeLogin`,
  `GtLWorkbenchAgent>>#claudeLogin`, `GtLWorkbenchAgent>>#claudeLoginRefusal`, `GtLWorkbench>>#gtLogInWorkbenchAgentActionFor:`,
  `GtLClaudeCodeAgentKind>>#folderInUseNoteFor:in:typed:`, `GtLWorkSessionRequest>>#useClaudeSetup:`,
  `GtLBedrockClaudeSetup>>#completeIn:`, `GtLWorkbench>>#defaultClaudeFolder`, `GtLHomePathSettingType`,
  `GtLClaudeCodeAgentKind>>#newSetupIn:environment:`, `GtLClaudeCodeAgentKind>>#claudeFolderFor:in:`,
  `GtLWorkSessionRequest>>#claudeFolder:`, `GtLWorkSessionRequest>>#claudeFolderOf:`,
  `GtLWorkSessionRequest>>#useClaudeSetupChoice:`,
  `GtLSetupTypesSettingType>>#jsonOf:`, `GtLClaudeFieldElement>>#refreshSessionSettingsFor:`,
  `GtLClaudeFolderConversations>>#searchCaption`, `GtLResolvedClaudeSetup`, `GtLWorkbenchClaudeFolderExamples`.

### DEC-58 The workbench has its own repository, loaded on demand; its Lepiter database registered explicitly

- **When:** 2026-12-15.
- **From:** the user (move the code and the Lepiter pages of the workbench from gt4llm to a public repository of its
  own, gt4llm-workbench; the workbench may depend on gt4llm's ACP, ACP must not depend on the workbench; generic parts
  move to gt4llm later). The user chose loading on demand over GT loading it, a baseline that names only its packages,
  and an explicit registration of the Lepiter database; the design chose the rest.
- **Decision:**
  - The repository gt4llm-workbench holds the packages (`src/`, Tonel), the documents (`doc/`) and the Lepiter
    database "Agent Workbench" (`lepiter/`, same database uuid and page uids as before). The package names and the
    `GtL` prefix stay.
  - `BaselineOfGt4LlmWorkbench` lists only its packages, with the groups `Core` (Host, Operations, Operations-Images,
    AgentImage, Workbench) and `default` (adds Requirements). It names no baseline of GT or gt4llm. It is loaded with Metacello, on demand, into a GT that
    has gt4llm; the README names the oldest GT it was checked on. GT's baselines do not load it. Its project is atomic
    (`loadType: #atomic`, as `BaselineOfSpec2`): Metacello loads the packages in one load, so a class moved between
    them keeps its instances when a running image is updated.
  - GT ships the workbench only when GT's own baselines load it: `BaselineOfGToolkit`, or a baseline it names in turn,
    names the workbench's baseline or packages. Unknown without `BaselineOfGToolkit`. A baseline whose spec cannot be
    read is skipped.
  - The Lepiter database is registered explicitly, with `GtLWorkbenchLepiterRegistration current register`: the
    checkout is the one Iceberg holds the package `Gt4Llm-Workbench` in; `addDB:` and a registered URL relative to the
    image directory when the checkout is inside it; nothing when the logical database has the checkout's database
    already, by the uuid or name of its `lepiter.properties`, and the outcome names the database found and where it
    is from; no reload, no popup. Nothing registers it on its own. The expression is the same in every image that has
    the workbench, also one built from a Tonel export without the baseline, and the build script registers the same
    way. Since 2026-12-17 `BaselineOfGt4LlmWorkbench class>>#loadLepiter`, the name of GT's convention, answers the
    same registration, so the workbench's pages load as other repositories' do, without the convention's reload and
    absolute path.
  - The files of the repository are found through the package too: the requirements catalog reads
    `doc/requirements.ston` of the checkout of the repository that holds its packages.
- **Context:**
  - In gt4llm the workbench made a general library carry a large tool with its own life cycle, documents and pages,
    and gt4llm's baseline would have had to load it. DEC-43 assumed that the packages ship with GT.
  - Before, "GT ships the workbench" meant "a loaded baseline names the workbench package". With the workbench's own
    baseline loaded that is always true, and the workbench image would have stopped knowing that the releases up to its own
    carry no workbench code.
  - GT's convention for a repository's Lepiter database, a class-side `loadLepiter` of its baseline, adds a directory
    to the logical database's properties, reloads all databases and opens a popup when the repository is missing.
- **Reasoning:**
  - GT loading the workbench (a line in a GT baseline) was not chosen: GT's maintainers decide that, and nothing in the
    workbench needs it. `firstReleaseWithWorkbench` and the rule that only GT's own baselines, followed through the baselines they name,
    decide whether GT ships the workbench keep both futures right.
  - A baseline that names `BaselineOfGt4Llm2` with a GitHub URL was rejected: a GT release keeps almost nothing in its
    Metacello registry, so a load would fetch gt4llm's main branch over the release's gt4llm. The repositories GT loads
    as extensions (gt4aws, gt4rabbitmq) name only their own packages too.
  - Registering from the skill lookup was rejected: a lookup can run in a background process, and a hidden write, a
    reload of the user's databases or a popup there are wrong. GT's own register button (`LeRegisterDbDropdown`) also
    adds the database without a reload.
  - An absolute registered URL was rejected for a checkout inside the image: a copy of the installation copies
    `pharo-local/lepiter` with it and would open the original's pages.
  - Finding the checkout by its folder name was rejected: a clone in a folder of another name, or a second worktree,
    would not be found.
  - Wrong answers of that rule are safe: true by mistake makes the releases unknown; false by mistake takes the
    workbench image's code, and the image-side load decision still never downgrades (DEC-28).
- **Consequences:**
  - No GT release carries workbench code, so every release agent image takes the workbench image's code: the default
    agent image code for releases, Take it if newer (`GtLNewerCodePolicy`), already does that.
  - A user loads the repository with Metacello (from GitHub or from a local clone), then registers the pages once.
  - Without the database registered, the workbench agent gets no skill, and the note says how to register it.
  - No CI runs the examples of the repository yet (PLAN.md §9).
  - Parts that are more generic than the workbench move to gt4llm later, each with a decision of its own.
- **In the code:** `BaselineOfGt4LlmWorkbench`, `BaselineOfGt4LlmWorkbench>>#project`,
  `GtLWorkbenchLepiterRegistration`, `GtLWorkbenchImageGtBase class>>#currentGtShipsTheWorkbench`,
  `GtLWorkbenchImageGtBase class>>#gtShipsTheWorkbenchFrom:listing:`, `GtLWorkbenchImageGtBase class>>#namesListedByBaselineOf:`,
  `GtLWorkbenchImageGtBase class>>#namesListedBy:`,
  `GtLRequirementCatalog class>>#workbench`, `GtLRequirementCatalog>>#repositoryLocationIn:`,
  `GtLLepiterSkillPart>>#registrationHint`, `GtLWorkbenchRepositoryExamples`.

### DEC-59 One name per concept, responsibilities in the owning objects, a clearer UI (2026-12-15)

- **When:** 2026-12-15.
- **Status:** since DEC-62 the changes selection and the code transfers are removed; they are archived outside this
  repository. Amended by DEC-74: the agent image rename renamed persisted names too, with no aliases.
- **From:** the user, after a deep review of the code, the documents and the UI (clear, well-defined code; a good
  object-oriented domain model; intention-revealing names, the same name for the same concept everywhere; comments and
  documents in sync; only changes that improve the system).
- **Decision:**
  - One name per concept, in the code, the UI and the documents: setup type (`GtLSetupTypesSetting`,
    `setupType…`; Claude Code's are Claude settings types, Codex's sign-in types), last answer (`lastAnswer`,
    `GtLAgentAnswer`, the view Last answer), planner (`GtLWorkSessionPlanner` and its subclasses; a plan is an
    operation shown before it runs), Claude folder (`claudeFolder…`), continue (`continueConversationWith:`,
    `#canContinue`), entry gate (`entryGateOf:`), agent image environment (`GtLAgentImageEnvironment`), changes
    selection, the code transfers by what they send at start, conversation store (`GtLAgentConversationStore`),
    requirement kind (`GtLRequirementKind`), existing installation (`GtLExistingInstallationImageSource`).
  - Responsibilities move to the object that owns the data: the workbench agent's folder to `GtLWorkbenchAgent`, the Claude
    transcript files to `GtLClaudeFolder`, the Codex MCP configuration to `GtLCodexMcpDelivery`, the shared setup
    protocol to `GtLAgentSetup`, the agent-specific questions to the agent kind (no type tests), the workbench journal
    to an object of its own, which reports unreadable lines instead of dropping them (since DEC-67 the core's
    `GtLJournal`).
  - A conversation is shown live from its files through objects of their own: `GtLTranscript`, gt4llm's entry reader
    of the agent's format, the activity's turns, `GtLConversationChat` with its source, `GtLTurnState`, and elements that
    update through `TGtLUpdatesOnAnnouncements` (PLAN.md §5 *A conversation shown live from its files*).
  - The UI says one status in the same words everywhere (the badge is the status, the grey text says only what it does
    not), orders the work session's views by use with the diagnostic views last, merges Gates into Actions, marks a
    cancelled creation Incomplete, and says why a menu item is refused ("needs Stopped", "not while Running").
  - Since 2026-12-17 the labels tell the continues apart: Continue the conversation (`#resumeAgent`, a running
    image), Start and continue (`#continueFromStopped`, a stopped image: it starts the image, then continues), and
    Resume after a self-update (`#resumeAfterSelfUpdate`, an image that updated itself, not a conversation; before,
    "Continue" and "Continue after a self-update"). The kind keys stay, as they are journaled.
- **Context:** the review found concepts with two or three names (sign-in type, Claude settings type, setup), classes
  named for an old role (a "plan" that builds steps, a "binder" that is the image's environment), logic in the wrong
  object, and labels that differed between the header, the list and the views.
- **Reasoning:**
  - Persisted names stay, so older files still read (HOW-TO-WORK.md §7): the settings keys `claudeSignInTypes` and
    `codexSignInTypes`, the JSON keys `configDirectory`, `lastAnswer` and `resume`, the journaled kind keys
    (`#resumeAgent`, `#openWorld`, `#startWithWindow`), the MCP tool and argument names, the page titles.
  - Renames that only swapped one clear name for another were left out.
  - Selectors that scripts and the pages used kept a deprecated forwarder at first (`lastResponse`, `openWorld`,
    `settings` of a request, `claudeConfigDirectory:`, `defaultClaudeConfigDirectory`, `configDirectory`,
    `signInTypesOf:`, `gateOf:`); DEC-79 removed them.
- **Consequences:**
  - Extension hooks were renamed, and a client subclass that overrides an old one is no longer called: `signInTypeRoot`
    -> `setupTypeRoot`, `signInTypesSettingKey` -> `setupTypesSettingKey`, `defaultSignInTypes` -> `defaultSetupTypes`,
    `signInTypeNoun` -> `setupTypeNoun`, `signInTypesNoun` -> `setupTypesNoun`, `signInTypesSettingLabel` ->
    `setupTypesSettingLabel`, `signInTypesSettingDescription` -> `setupTypesSettingDescription`, `signInTypeAliases` ->
    `setupTypeAliases` (removed by DEC-79), `activityReaderFor:` ->
    `transcriptReaderFor:` (since DEC-75 `entryReaderFor:`), `commandLineFor:conversation:in:resume:typing:` ->
    `commandLineFor:conversation:in:continuing:typing:`, `terminalCommandLineFor:conversation:in:resume:` ->
    `terminalCommandLineFor:conversation:in:continuing:`, `mcpDeliveryChoicesFor:in:` -> `mcpDeliveryChoicesIn:`,
    `GtLClaudeCodeAgentKind>>#configDirectoryFor:in:` -> `claudeFolderFor:in:`, `GtLClaudeSetup>>#configDirectory:` and
    `configDirectoryIn:home:` -> `claudeFolder:` and `claudeFolderIn:home:`, `signInTypeTextIn:` -> `setupTypeTextIn:`,
    `signInTypeClasses` -> `setupTypeClasses`, `currentSignInTypeNameOf:` and `currentSignInTypeNamesOf:` ->
    `currentSetupTypeNameOf:` and `currentSetupTypeNamesOf:` (removed by DEC-79), `signInTypeIsOfferedIn:` ->
    `setupTypeIsOfferedIn:`,
    `describe:from:` -> `fillEvent:fromRecord:`, the capability `#canResume` -> `#canContinue`, `problemsOfMcpServers:`
    -> `problemsOfMcpServers:in:`, `acpRefusalReason` -> `acpRefusalReasonFor:`, a kind's `useMcpDeliveryChoice:` ->
    `useMcpDeliveryChoice:among:in:`, and the Codex setups' `loginIn:` -> `loginFor:in:` and `shellPrefix` ->
    `shellPrefixWith:in:` (now on `GtLAgentSetup`, with the host's shell); `acceptsClaudeSettings` and `acceptsCodexSettings` are gone. The
    workbench query `offersSignInTypeClass:` is now `offersSetupTypeClass:`.
  - Removed classes and methods a client may have called: `GtLStartWorkSessionTool` and `GtLStopAgentTool` (now
    `GtLWorkSessionOperationTool class>>#startWorkSession` and `#stopAgent`), the workbench agent folder methods of
    `GtLWorkbench` (now on `GtLWorkbenchAgent`), `GtLClaudeCodeAgentKind`'s `stampOf:` (to `GtLIdGenerator class>>#stampOf:`), `slugOf:`, `slugOfPath:`,
    `copyTranscript:of:to:`, `setAsideTranscriptsOf:besides:in:at:` and `supersededFileFor:at:` (now on `GtLClaudeFolder`
    and its class: `copyTranscript:of:into:` and `setAsideTranscriptsOf:besides:at:` on a Claude folder), and
    the home card's own handler `GtLWorkbenchHomeCardElement>>#onWorkSessionChanged:` (now `onWorkbenchStateChanged:`, as the header's;
    `onWorkSessionChanged:` is only the stale handler of `TGtLUpdatesOnAnnouncements`).
  - Which conversation is current is a fact of the runs, not a place in the list: a run in `session.json` has the new
    key `wentOnAt` (when it went on in its conversation after the agent was in another, `/clear` or `/resume`); a file
    without it reads as the run's start, and the conversations stay in the order they first started.
  - A workbench image that runs work sessions is restarted after a new version is loaded into it: the objects the
    running image holds keep their old slots after a load. A fresh load into an image whose workbench is not enabled
    needs nothing.
- **In the code:** `GtLSetupTypesSetting`, `GtLAgentSetup`, `GtLAgentAnswer`, `GtLWorkSessionPlanner`,
  `GtLAgentImageEnvironment`, `GtLWorkbenchAgent`, `GtLJournal`, `GtLTranscript`, `GtLConversationChat`,
  `GtLTurnState`, `TGtLUpdatesOnAnnouncements`, `GtLGlanceStatus`, `GtLWorkSession>>#gtMenuItemsFor:`,
  `GtLWorkbenchActivation class>>#entryGateOf:`, `GtLWorkSessionAgent>>#currentConversation`,
  `GtLAgentRun>>#latestStartTime`, `GtLImageRefresh`.

### DEC-60 The Timeline draws each lane in one element (2026-12-16)

- **When:** 2026-12-16.
- **From:** the user, after asking how the Chat performs on large sessions (the user chose: draw each lane's bars in
  one element, merge bars that fall on the same pixels, labels computed only when needed), and after two reviews of
  the change (merging changes only the drawing, not what the pointer means).
- **Decision:**
  - A lane's track (`GtLTimelineTrackElement`) draws the lane's spans itself (`drawOnSpartaCanvas:`), without an
    element per bar. A span (`GtLTimelineSpan`) covers the bars of one kind that overlap or touch on the track, each
    drawn at least three pixels wide; `GtLWorkSessionTimeline>>#spansOf:width:` makes them. So the track covers the
    same pixels as the elements per bar did, and the spans of one kind never overlap. The kinds are drawn in one
    ordered list, `GtLTimelineBarKind class>>#all`, which the legend also shows: a failed tool call lies over the
    tool calls. Since 2026-12-17 a bar's kind is a `GtLTimelineBarKind` that owns its key, name, colour, thinness
    and place in that order (before, a symbol whose properties lay in four places).
  - The pointer means bars, in whole pixel columns (`GtLTimelineTrackElement>>#barsAt:`): at x, column `x floor`.
    A bar's real columns are those its time touches, from its start's column, at least one (`GtLTimelineSpan>>#realColumns`).
    The pointer means (1) the bars whose real columns hold its column, of the topmost kind that has some, all of
    them together; (2) else, in the topmost span drawn on the column, the bar whose real columns are nearest (of two
    as near, the later); (3) else nothing. One bar: its tooltip and object, as before; several: a tooltip that counts
    them, gives their time and lists the first five, and a click opens the list of their objects
    (`GtLTimelineBar class>>#tooltipTextOf:` and `#objectOf:`).
  - The labels of turns and tool calls are computed when first asked (the tooltip, the Bars views), not when the
    timeline is built (`GtLTimelineBar class>>#labelComputedBy:start:end:object:kind:`).
  - The tooltip keeps GT's timing: the first one shows after GT's tooltip delay
    (`BrPopoverMouseHoverEventHandler class>>#defaultShowDelay`) and hides after its hide delay once the pointer left
    the bars; while one is shown, reaching other bars shows theirs at once. When the lanes are built again under a
    shown tooltip, the track asks again what lies under the pointer: the same things keep the tooltip (its text
    refreshed), other bars show theirs at once, nothing hides it after the hide delay.
  - The element still builds the timeline again only when what its lanes show changed (`TGtLUpdatesOnAnnouncements`);
    that build is now cheap.
- **Context:** measured on long Claude Code sessions (91 and 178 MB transcripts, up to 410 turns and about 10 000
  tool calls): the Timeline tab opened in 0.95 s and 1.8 s, and every append while it was shown built it again in
  0.7 s and 2 s of UI time, so with a monitor tick every 2 s the UI was nearly always busy. One element per bar (10 600
  elements, each with a tooltip and a click handler) cost most of it: in a profile of one append of 2 s their layout
  took 1.3 s and making them (`GtLTimelineLaneElement>>#newBarFor:in:`, during the layout of the list) 0.7 s; the
  turn labels (the prompt previews) took 65 of the model's 88 ms. Rebuilding only the changed lane would not help: the
  axis runs to the latest time and the working turn's bar to now, so every append moves every bar.
- **Reasoning:**
  - A lane has at most one span per three pixels of each kind, so the cost of a lane is bounded by its width, not by
    the number of its bars. After the change the tab opens in about 0.1 s and an append costs about 50–80 ms (91 and
    178 MB), of which the timeline's build is under 10 ms.
  - Spans cover the bars' pixels, so a dense stretch shows no gap that the bars did not leave.
  - A pointer lies on whole pixels (at 1x always), so the pointer's rule is in whole columns: bars that start in one
    column are answered together wherever the pointer lies in it. The real time decides, not the widened drawing, so
    a dense stretch drawn as one bar still tells and opens the turn under the pointer, and a tool call under the
    widened part of a failed call is the tool call.
  - GT's tooltip shows one text while the pointer stays in its element; the track shows the text of the bars under
    the pointer with GT's delays, so moving across the Timeline does not pop a tooltip on every bar crossed, and a
    resting pointer keeps its tooltip while the agent works.
- **Consequences:**
  - What the user sees: the track covers the same pixels as before. Where one bar's time lies under the pointer, the
    tooltip and the click are that bar's, as before, also inside a dense stretch drawn as one bar. Where several bars
    of a kind lie in the pointer's column (for example tool calls that start in the same pixel, or two short turns),
    the tooltip says how many (for example "7 tool calls · 14:02:05–14:02:06") and lists the first five, and a click
    opens the list of their objects.
  - `GtLTimelineLaneElement>>#barElements` and `#newBarFor:in:` are gone: a lane element answers its `track`, which
    answers its `spans`, `spanAt:` (the span drawn on a column), `barsAt:` (the bars the pointer means) and
    `boundsOf:`.
- **In the code:** `GtLTimelineSpan`, `GtLTimelineTrackElement`, `GtLWorkSessionTimeline>>#spansOf:width:`,
  `GtLTimelineBarKind class>>#all`, `GtLTimelineBar class>>#tooltipTextOf:`, `GtLTimelineBar>>#label`,
  `GtLWorkSessionViewsExamples>>#timelineOfALongSessionDrawsEachLaneInOneElement`,
  `GtLWorkSessionViewsExamples>>#timelineDenseLaneIsDrawnWithoutGaps`,
  `GtLWorkSessionViewsExamples>>#timelineDenseLaneTellsTheTurnUnderThePointer`,
  `GtLWorkSessionViewsExamples>>#timelineToolCallsOnTheSamePixelsAreOneSpan`,
  `GtLWorkSessionViewsExamples>>#timelinePointerMeansTheToolCallUnderAFailedCallsWidenedPart`,
  `GtLWorkSessionViewsExamples>>#timelineTooltipFollowsALaneBuiltAgainUnderThePointer`.

### DEC-61 The user chooses the workbench folder; it is saved with the image (2026-12-17)

- **When:** 2026-12-17.
- **From:** the user ("we need it to be customisable if the user would want to configure the workbench folder to a
  different location"), who decided: the folder is stored in the image, with the enablement; an environment variable
  overrides it at an image start; choosing another folder switches and keeps the old one; enabling offers the folder.
- **Decision:**
  - The folder of the image's workbench (its root) is decided in one place, `GtLWorkbenchRootChoice>>#layout`, in this
    order: the folder that `GTL_WORKBENCH_ROOT` names at this image start; the folder chosen in this image
    (`GtLWorkbenchEnablement>>#chosenRoot`, saved with the image, so a copy keeps it); the root of the code's layout
    (`GtLWorkbenchLayout current`: `~/gt/workbench`, or the root of a client layout with a higher
    `<gtLWorkbenchLayout: n>`). Whatever decides the root, the other names of the code's layout stay
    (`GtLWorkbenchLayout>>#withRoot:`). `GtLWorkbench class>>#default` makes the image's workbench on that layout
    (`GtLWorkbenchEnablement>>#workbenchLayout`).
  - `GtLWorkbenchActivation enableIn: aPathOrFolder` enables on a folder, made when missing, and keeps it as the
    choice (choosing the code's own root clears the choice). `GtLWorkbenchActivation root` answers the folder in use,
    `rootChoice` what decided it; the Enablement view has a Folder row, the workbench's Layout view a "Root decided
    by" row, and the home card's Workbench button names the folder in its tooltip.
  - Enabled on another folder, `enableIn:` is a switch: the workbench is disabled there (`disable`: the workbench
    tools service stops keeping its port, the quit policy, the monitor stops, the lease is withdrawn), then a new
    `GtLWorkbench` is made on the new root with the same environment, it becomes the image's (`GtLWorkbench`'s
    `Default`, the enablement's activation through `GtLWorkbenchActivation>>#forWorkbench:`), and `enable` activates
    it: its lease, a scan that reads the work sessions there, its monitor, and its own workbench tools service from its own
    settings. No file moves: the old folder keeps its work sessions and their files; the withdrawal of its lease removes
    its `lease.lock`, and a disk measurement its monitor started before (a detached `du`) may still finish writing
    `du.out` and `du.exit`. It can be chosen again, which makes a new workbench on it that reads it as usual. Once the
    switch succeeded, the replaced workbench is deactivated again with a reason that names the new folder ("the
    image's workbench moved to /second (chosen in this image): GtLWorkbenchActivation enableIn: '/workbench' switches
    back"), which its open tools and its Layout view's "Root decided by" row show; a tool that fails on that
    announcement does not undo the switch (`GtLWorkbenchEnablement>>#deactivateReplaced:`).
  - After the disabling, the choice, the new workbench becoming the image's (`replaceWorkbenchBy:`) and `enable` are
    one protected step (`GtLWorkbenchEnablement>>#failureOfSwitchingTo:choosing:`). When it fails (a step raises, or
    another workbench image took the new folder's lease between the check and the acquire), the old choice and the old
    workbench come back, enabled again when they were, and a workbench that was disabled keeps its reason ("the
    workbench is disabled in this image…"); the dropped new workbench is stopped (workbench tools service, monitor, lease)
    and names no move; with no workbench made before the switch, none is the image's again
    (`GtLWorkbenchEnablement>>#switchBackFrom:to:choice:enabled:`). The switch is refused with the reason.
  - Refused with the reason (`GtLWorkbenchRootRefused`), with nothing changed (nothing chosen, nothing made, the
    workbench enabled and active where it was): a relative path, a file, a folder inside the `sessions/` or `agents/`
    of a workbench (`GtLWorkbenchRootChoice>>#refusalOf:`); while `GTL_WORKBENCH_ROOT` decides (the variable is
    judged the same way: a refused one is not used, the chosen folder or the default decides, and the Folder row and
    the dropdown say why); while operations run;
    while work sessions of the current folder live (`GtLStopAll>>#liveWorkSessions`: they keep absolute paths of that
    folder); while another live workbench image holds the new folder's lease (its usual `readOnlyReason`).
  - At every image start (`GtLWorkbenchEnablement>>#resetAfterImageStart`: the activation is reset first, so the
    saved monitor stops and the lease is a new one) and at an `enable` of a disabled workbench, the workbench follows
    the folder decided now (`followTheRootChoice`): a start with `GTL_WORKBENCH_ROOT` moves to its folder, a later
    start without it goes back to the chosen one; the workbench it replaces is deactivated (`useWorkbench:`: its
    monitor, lease renewal and workbench tools service stop), so a saved workbench never keeps writing in its old folder.
  - The environment variables have one holder, the enablement (`GtLWorkbenchEnablement>>#environmentVariables`, nil
    in the image: those of the VM session); every activation, also one for a workbench on another root, gets them
    from it (`newActivationOn:`) and has none of its own.
  - A start also makes the workbench's environment read the machine again (`GtLWorkbenchEnvironment>>#resetAfterImageStart`):
    what it read of the saving machine (the inherited environment variables such as `HOME` and `PATH`, the account's
    home, the image's folder, the temp folder, the host; `fromThisMachine:read:`) is forgotten, so a copied
    workbench image gives its agents and agent images this start's values. Values an example or a client gives
    (`inheritedEnvironment:`, `agentHome:`, `workbenchImageDirectory:`, `privateDirectory:`, `host:`) are kept apart in
    `givenState` (`given:put:`, `givenAt:orRead:`) and stay. The five slots that cached these readings before are
    gone, so loading this version into a workbench image saved with them drops the saved readings (a Monticello load
    migrates the other slots by name) and its next start reads the machine. This is older than the folder choice:
    before it, a saved workbench kept the saving image's variables.
  - The UI: the brief asked for the folder in "the home card's Enable", but there is none: while disabled the Start
    section shows no card (DEC-43). So the form is a dropdown beside the enable toggle in the Coder of
    `GtLWorkbenchActivation`, "Workbench folder…" (`GtLWorkbenchRootFormElement`): the folder in use and what decided
    it, a field with that folder, what a typed folder holds ("a workbench with 3 work sessions", "a new folder…") or
    why it is refused, and Enable, or Switch while enabled, whose note says that a switch disables the workbench on
    the current folder and is refused while its work sessions or operations run. The toggle stays as it was and never
    asks for a folder: it enables on the folder in use.
  - **The workbench agent folder.** A layout moved to another root (`withRoot:`) has its workbench agent folder beside
    that root, `<parent>/Claude-workbench-<root name>`; the root of the code's layout keeps `~/gt/Claude-workbench`, and
    the setting `workbenchAgentFolder` (per root) still decides when set.
- **Context:**
  - The root was chosen in code only, by the layout pragma; `settings.json` is inside the root, so the choice cannot
    live there.
  - The workbench agent folder was `~/gt/Claude-workbench` for every root. Serving writes the entry `workbench` of its
    `.mcp.json` with the serving workbench image's port (`GtLWorkbenchAgent>>#prepareFolderForMcpPort:`): two workbench images on
    two roots with that default rewrote one entry, the last one served won, and the workbench agent of the other talked
    to the wrong workbench image. A probe with two workbenches sharing one workbench agent folder, served on 8301 and 8302, left
    one `.mcp.json` naming 8302 only.
- **Reasoning:**
  - In the image, not in a file: a file outside every root would be read by every image of the account; the choice
    belongs to the one workbench image, as the enablement does (DEC-43). The environment variable serves scripts and
    builds without saving the image.
  - Switch rather than move: installations and running agent images hold absolute paths of their folder.
  - Refusing while work sessions live, rather than leaving them behind: the next workbench image of the old folder would find
    them, but this one would no longer manage them.
  - The workbench agent folder: a refusal when the folder names another workbench image's port was rejected (the user would
    have to set a path first); a folder inside the root was rejected (the root's folders are the workbench's, swept and
    listed). Beside the root is the simplest default
    that differs per root and keeps today's folder for today's root.
  - `GtLWorkbenchRootChoice` is an object so that the precedence, the folder judgement and the texts the UI shows
    have one owner, with a view.
- **Consequences:**
  - It changes DEC-07: whether the workbench is enabled is no longer the only state saved with the image; the chosen
    folder is saved too. It extends DEC-43 (the enablement owns the choice) and DEC-39 (a client layout decides the
    root only when nothing is chosen and the variable is not set).
  - A workbench image built for another root needs no change of the build: start it with `GTL_WORKBENCH_ROOT`, or call
    `enableIn:` once in it.
  - A workbench on a chosen folder starts a workbench agent folder of its own: the user's edits of
    `~/gt/Claude-workbench` stay with the default root.
- **In the code:** `GtLWorkbenchRootChoice`, `GtLWorkbenchRootRefused`, `GtLWorkbenchEnablement>>#enableIn:`,
  `#refusalToMoveTo:`, `#failureOfSwitchingTo:choosing:`, `#switchBackFrom:to:choice:enabled:`, `#useWorkbench:`,
  `#followTheRootChoice`, `GtLWorkbenchEnvironment>>#resetAfterImageStart`, `GtLWorkbenchActivation class>>#enableIn:`,
  `#root`, `#gtWorkbenchFolderFor:`, `GtLWorkbenchLayout>>#withRoot:`, `GtLWorkbenchRootFormElement`.
- **Examples:** `GtLWorkbenchRootChoiceExamples` (all sixteen),
  `GtLWorkbenchRegistryExamples>>#aClientLayoutIsTheLayoutTheWorkbenchImageStartsWith`.

### DEC-62 No code moves between images; a session's own Epicea work stays in its image (2026-12-17)

- **When:** 2026-12-17.
- **From:** the user ("we do not need that part where epicea changes are gathered from the agent image and brought
  back to the current workbench image"; "we still need to keep all the parts related to each individual image"; the
  New session form's choice to send changes at start goes too; the design is archived, as a starting point if the
  exchange is needed again; the archive is kept outside the repository).
- **Decision:**
  - No changes of the user's code move between images; only the workbench packages and the spec's client packages
    load, per the agent image code policy (DEC-28). Each agent image commits and pushes from its own repositories.
  - The workbench image sends no Epicea changes to an agent image (at start or later) and gathers none back: no checkpoints,
    no Sync, no Gather, no Apply, no Code changes card, no code transfer role in the spec.
  - The session's own Epicea work stays in its image: Stop without saving, a Stop that cannot save and Kill keep it for
    the next start (`GtLUnsavedWork`), Refresh and Update carry it into the new image (`GtLCarriedWork`), and Delete
    counts it as lost.
- **Context:** the first version of the workbench manages several agent images; bringing their changes back into
  the workbench image is not needed now, and the exchange made the form, the menus and the model larger.
- **Reasoning:**
  - Keeping the exchange behind a default of "nothing" kept its cost (a spec role, a form section, three operation
    kinds, two tools, a card and a file in the root) for a feature not used.
  - Removing the per-image part too would lose a session's work at Stop without saving, Kill, Refresh and Update.
- **Consequences:**
  - It replaces DEC-26 (Code moves only on request, through Epicea files), which is archived outside this repository
    with the design, the removed code and the passages of these documents.
  - The record `changes/sent.json` and the startup step type `applySentChanges` (`GtLApplySentChangesAction`) keep
    their names; they now hold only the session's own work.
  - The status file does not write the Epicea head: the baseline files hold it.
  - A store that begins at a baseline's head counts whole, so the work of an earlier start in it stays own work (PLAN
    section 4.14, *Own work*).
- **In the code:** `GtLWorkSessionEpiceaStores`, `GtLUnsavedWork`, `GtLCarriedWork`, `GtLSentChanges`,
  `GtLApplySentChangesAction`, `GtLEpiceaBaseline`, `GtLWorkSessionDeletion>>#ownChangesText`.
- **Examples:** `GtLOwnWorkReplaySessionExamples`,
  `GtLWorkbenchLifecycleExamples>>#updateCarriesTheSessionsOwnWorkIntoTheNewImage`,
  `GtLWorkbenchLifecycleExamples>>#ownWorkOfAnEarlierStartStaysOwnWhenTheNextStartBeginsANewStore`,
  `GtLWorkbenchDeleteExamples>>#deleteOfASessionWithOwnChangesListsThem`.

### DEC-63 Stop saves when it can; stopping without saving is an action, not a setting of the session (2026-12-17)

- **When:** 2026-12-17.
- **Status:** amended by DEC-72: what runs before a stop is the lifecycle hooks' actions at `#beforeStop`.
- **From:** the user ("ideally we do not need any option for that"; the lifecycle actions should say what happens when
  the image exits), who chose a Lifecycle action Stop without saving and kept the label Stop image.
- **Decision:**
  - The New session form has no "When the image stops" choice, and the spec no `saveOnStop`.
  - Stop image, Shut down and Stop all save when the image can (DEC-42), else quit keeping the own work.
  - Lifecycle › Image has Stop without saving (`#stopImageWithoutSaving`), after Stop image: the lifecycle hooks'
    actions at `#beforeStop`, then a quit without saving that keeps the own work; its menu item shows its plan first.
    A hook that answers no action adds nothing, and one that cannot be read or fails to answer adds none either and is
    a problem of the session (DEC-72), so a hook never refuses a stop.
  - The MCP tool `stopImage` saves when it can; there is no tool that stops without saving.
- **Context:** the choice was set per session at Create, but whether to save is decided at each stop; no profile set it
  to false.
- **Reasoning:**
  - A workbench setting instead was rejected: the user asked for no option.
  - Without a new action only Kill would stop without saving, abruptly.
  - A Shut down without saving is Stop agent, then Stop without saving; no third kind is needed.
- **Consequences:** an agent image that quits by itself without saving keeps its own work only in its Epicea stores;
  this is an open point of PLAN section 9.
- **In the code:** `GtLOperationKind class>>#stopImageWithoutSaving`, `GtLStopWithoutSavingPlanner`,
  `GtLEndImagePlanner>>#addQuitKeepingTheWorkTo:because:for:from:`, `#quitWithoutSavingReasonFrom:`,
  `GtLWorkSession>>#stopImageWithoutSaving`.
- **Examples:** `GtLWorkbenchLifecycleExamples>>#stopWithoutSavingIsALifecycleActionWithItsPlan`,
  `#stopWithoutSavingCountsTheKeptChanges`, `#everyStopRunsTheLifecycleHooksBeforeItQuitsTheImage`,
  `#quitWithoutSavingKeepsTheWorkForTheNextStart`, `#stopSavesTheImageThroughTheControlChannel`.

### DEC-64 An operation runs a plan of typed actions (2026-12-20)

- **When:** 2026-12-20.
- **From:** the user, on 2026-12-18 (every kind of step becomes a typed action with declared parameters, block actions
  only during the migration; the vocabulary: an operation is one run, an operation kind is what can be asked, a step
  does an action), with the earlier UI requests (plans previewed like refactorings, inspectable actions). The design
  of the operation framework followed.
- **Decision:**
  - A plan (`GtLPlan`) is data: a target, a kind, the basis of the facts its planner read, and steps (`GtLPlanStep`).
    Each step holds a typed action (`GtLAction`, a typed record of the role `action`, DEC-14); its undo is decided
    when it runs, from the action and what the check found. A step of an Undo names the recorded undo it runs.
  - A step that runs is a `GtLOperationStep`: it hands its action the host, the waits, the outputs of earlier steps
    and the processes it owns, and keeps the step's trace.
  - Planning changes nothing. The plan shown is the plan that runs, and a stale plan is refused (DEC-65).
  - The runner (`GtLOperationRunner`) admits a plan as an operation under one mutex: the lease, the journal, the
    staleness rules, the busy resources and the capacity. Every refusal has a reason, and a refusal is not sticky: the
    same plan can be submitted again once its reason is gone.
  - Each step is checked first (satisfied, needed or impossible), its undo is journaled, then it runs (DEC-66). The
    outputs of a step feed later steps; secret outputs stay in memory only.
  - A plan that is destructive or loses work runs only with the confirmation of its digest. An entry point without a
    person refuses it and says what would be lost.
  - An operation owns the processes it starts. A cancel stops them at once and is never lost, and a terminate of an
    operation's process goes once through `GtLOperation>>#terminate`.
- **Context:** the workbench's steps were blocks. A block cannot be shown before it runs, read back after a restart or
  checked, so the plan shown and the record kept were only labels.
- **Reasoning:**
  - Steps as blocks were rejected for the reasons above.
  - Run logic per kind was rejected: gates and journaling would spread over many places, as ad-hoc methods per action
    did before the operations.
  - Building the plan again at Run could run something other than what was shown.
- **Consequences:**
  - It replaces DEC-08 (Every change is an operation of a registered kind; the plan shown is the plan run), which is
    archived outside this repository.
  - `Gt4Llm-Operations` is plain Pharo with Phlow views. It names no gt4llm class, no workbench class and no Beacon
    class. It reaches processes and other files through its environment's host; the journal writes its own files.
  - An action of an unknown type or version reads back unresolved and never runs.
  - The workbench's operations are built on the core: a `GtLWorkSessionOperation` is a `GtLOperation`, its queue
    (`GtLOperationQueue`) submits it to the workbench's runner, and the typed planner of its kind adds every step as
    a typed action before it is submitted. Kinds are pragma methods of `GtLOperationRegistry`, one registry feeds the
    planners, the toolbar, the menus, the Menu items view and the MCP tools, and every refusal has a reason.
  - The queue submits a workbench plan with its own digest, so the confirmation of a destructive kind, or of one that
    loses work, is the UI's (the plan shown first), and a caller that cannot confirm is refused through the kind's
    planner (`GtLWorkSessionPlanner>>#refusalWithoutConfirmationOf:`).
  - A block action (`GtLBlockAction`) is for examples only: it cannot be journaled, and read back it is unresolved.
  - Installations are made with generic actions too: `Gt4Llm-Operations-Images` holds the room check, the download,
    the unpack, the copy of a tree, the move to a trash folder, the delete from it and their undos, on locations of
    the target's roots (`GtLOperationEnvironment>>#fileAt:`), so a launcher plans with the framework alone
    (`GtLLauncherExamples`). An action that creates a folder follows the marker rule: a marker in the folder names the
    action and says in progress or complete, the check never touches a folder without it, the undo deletes only
    through it, and a copy of a folder whose marker is not complete is impossible. The workbench installs with these
    actions: its release and installer downloads are the download (one at a time across runners and images, through
    a single flight on the file's lock, verified against the checksum published beside the asset), and its unpack, copy
    of a copy plan's entries and session trash are subclasses that only find their places, entries and texts
    (`GtLUnpackReleaseAction`, `GtLCopyEntriesAction`, `GtLMoveSessionToTrashAction`, `GtLDeleteTrashedFolderAction`).
    So a fix of a generic action is a fix of the workbench, and the workbench gets what the generic actions do better
    (a part file per operation, wget on Linux, the text for a program that is not installed, a copy that clones where
    it can and copies otherwise).
  - A step has one model: its step run (`GtLStepRun`), derived from the events, live or read back; the live step
    (`GtLOperationStep`) only adds what is running. A step owns its processes with `own:`; an operation's owned
    processes and its child operations are two lists.
  - A check over the code flags every terminate of a process that does not go through the guard (`GtLOperation class>>#terminateProcess:`).
- **In the code:** `GtLPlan`, `GtLPlanStep`, `GtLAction`, `GtLOperationStep`, `GtLPlanner`, `GtLOperation`,
  `GtLOperationRunner`, `GtLOperationEnvironment`, `GtLTarget`; for the workbench's operations `GtLOperationKind`,
  `GtLOperationRegistry`, `GtLOperationQueue`, `GtLWorkSessionOperation`, `GtLWorkSessionPlanner`,
  `GtLWorkbenchOperationEnvironment`, `GtLWorkSessionTarget`.
- **Examples:** `GtLInstallReleaseExamples>>#installPlanIsDataAndPlanningChangesNothing`,
  `#installRunsEachStepAfterItsCheckWithItsUndoJournaledFirst`,
  `GtLOperationPlanExamples>>#anUnknownActionReadsBackUnresolvedAndDoesNotRun`,
  `#aPlanThatLosesWorkRunsOnlyWhenThatPlanIsConfirmed`,
  `GtLOperationRunnerExamples>>#aRefusalIsNotStickyAndResourceKeysAreCanonical`, `GtLOperationCancelExamples>>#twoTerminatorsSendOneTerminate`,
  `GtLWorkbenchOperationExamples>>#everyTerminateOfAProcessGoesThroughTheGuard`.
- **Sources of the reasoning:** the user's requests of 2026-12-18 and the earlier UI requests; the design of the
  operation framework and a prototype of it, with two reviews of each; the port of the prototype into the workbench's
  packages, checked by the full example run.

### DEC-65 A plan is stale when an operation was admitted since, or a fact it read changed (2026-12-20)

- **When:** 2026-12-20.
- **From:** the user, on 2026-12-18 (both rules: stale if another operation was admitted since planning, or if a fact
  the planner read changed; the refusal names the fact). The design of the operation framework followed.
- **Decision:**
  - Facts (`GtLFacts`) are lazy and memoised reads of a fact source: only the facts a planner reads are gathered, each
    once. A planner never probes; a fact source answers what the monitor cached.
  - A plan keeps the epoch of its target when it was made and the facts it read (its basis).
  - A plan is refused as stale when an operation of its target was admitted or ended since (the epoch rule), when a
    fact of its basis reads differently now, or when a cached fact changed while the plan was judged (the facts
    generation). The refusal names what changed.
  - A value that crosses operations is a fact, never a slot of an earlier plan.
- **Context:** a plan can be shown long before it is submitted, and other operations, other images or the user can
  change the world meanwhile.
- **Reasoning:**
  - Comparing only the facts was rejected: an operation that ran in between may change what no fact of the plan reads.
  - Comparing only the epoch was rejected: a change made outside the workbench has no epoch.
  - Reading the facts again at Run and planning again was rejected: it could run another plan than the one shown.
- **Consequences:**
  - A user who waits too long sees "the plan is stale" with its reason, and shows the plan again.
  - It amends DEC-09: the facts of a plan are lazy, memoised reads of what the monitor cached.
- **In the code:** `GtLFacts`, `GtLFactSource`, `GtLPlan>>#basis`, `GtLTarget>>#knownEpoch`,
  `GtLOperationRunner>>#lockedRefusalOf:on:factsGeneration:`, `GtLOperationRunner>>#refusalOf:from:confirmed:`.
- **Examples:** `GtLInstallReleaseExamples>>#factsAreLazyAndMemoised`,
  `#aPlanIsStaleWhenAnotherOperationRanSinceItWasMade`, `#aPlanIsStaleWhenAFactItReadChanged`,
  `#aFactThatChangesWhileThePlanIsJudgedMakesItStale`, `#aStaleRefusalNamesTheFactThatChanged`,
  `GtLOperationPlanExamples>>#aPlanStaleInOneVmSessionIsStaleInTheNext`.
- **Sources of the reasoning:** the user's requests of 2026-12-18; the design of the operation framework and a
  prototype of it, with two reviews of each; the examples of the staleness rules.

### DEC-66 The undo is journaled before each step; Undo, Plan again, Retry and Accept as is are the repairs (2026-12-20)

- **When:** 2026-12-20.
- **From:** the user, on 2026-12-18 (interrupted operations offer Undo and Plan again; the undo is journaled before
  each step runs) and on 2026-12-19 (an abandoned operation waits for the user; nothing is undone on its own at the
  next activation). The design of the operation framework followed.
- **Decision:**
  - Before a step runs, its undo is journaled (write-ahead). A step whose start or undo cannot be journaled does not
    run.
  - A commit point drops the undo of the steps before it: past it, a failure undoes only the later steps.
  - An operation that fails undoes its own steps that are not committed. An Undo records no undo of its own.
  - An operation that did not end done offers its repairs: Undo (every pending undo, newest first), Plan again (its kind
    planned again from fresh facts), Retry (its own planner and gate; it repairs the last Create while the rule admits a
    repair of it) and Accept as is (ends what is left). They are exclusive: once one repaired the operation, the others are refused, and a repair names an
    operation that is not itself a repair.
  - An undo that may have run and cannot check is not run again, and an undo never touches what it did not make.
  - An operation interrupted by a quit or a lease change waits for the user: nothing is undone at the next start.
- **Context:** an operation can fail half way, an image can quit while it runs, and another image can take the lease.
- **Reasoning:**
  - Undo kept only in memory was rejected: a quit would lose it.
  - Undoing automatically at the next start was rejected: the user may want Plan again or Accept as is, and the world
    may have changed.
  - Several repair kinds open at once were rejected: two repairs of one operation could undo each other.
- **Consequences:**
  - The operation views show the pending undo, and the journal is read back so that an interrupted operation shows
    its repairs after a restart. An operation of a work session that did not end done offers its repairs as its
    actions and in its row's menu of the Operations views of the work session and of the workbench, each shown with
    its plan before Run. The workbench tools offer none, since they cannot confirm a plan.
  - A repair of a work session's operation is an operation of that work session: the runner makes the operation of
    every plan through its target (`GtLTarget>>#newOperationFor:`, `#submit:confirmed:`), so it is admitted through
    the work session's queue and gate and ends as its other operations do.
  - An operation that still owns a process that runs is repaired only by its Undo, and Retry gives the same advice:
    one rule (`GtLOperation>>#ownedLiveProcessesOn:`) and one text. A process its target holds as its own is handed
    over (`GtLTarget>>#nameOfHeldProcessStoppedBy:`): the agent image of a cut Start that its work session holds (the
    monitor adopts it) no longer counts as owned, so Accept as is is admitted; its Undo is still offered, names the
    agent image it stops, loses the image's unsaved work and needs a confirmation.
  - A repair is labelled after what it repairs ("Undo Stop image", "Plan again Stop image", "Accept as is Stop
    image"), and the Operations views say which repaired which ("repaired by …", "repairs …"). The repair menu is on
    the rows that did not end done. A repair taken from the UI names the operation's actions or the operations menu as
    who asked.
  - A randomized invariant checker (`GtLInvariantChecker`) runs sequences of plans, failures, cancels, terminates,
    restarts, lease changes and repairs, and checks after each that the journal, the undo and the repairs keep their
    invariants (write-ahead undo, own undo, a complete Undo, exclusive repairs).
- **In the code:** `GtLOperation>>#pendingCompensations`, `#undoPlanOn:`, `#planAgainOn:`, `#acceptAsIsPlanOn:`,
  `#ownedLiveProcessesOn:`, `GtLUndoPlanner`, `GtLAcceptAsIsPlanner`, `GtLMayHaveRunAction`,
  `GtLOperationRunner>>#repairRefusalOf:on:`, `#ownedProcessRefusalOf:on:`; for a work session `GtLWorkSession>>#undoOf:`,
  `#planAgainOf:`, `#acceptAsIsOf:`, `GtLWorkSessionOperation>>#isRepairable`, `GtLWorkSessionOperation class>>#addRepairItemsTo:`,
  `GtLWorkSessionTarget>>#newOperationFor:`, `#nameOfHeldProcessStoppedBy:`, `GtLWorkSessionOperation>>#rowSummary`.
- **Examples:** `GtLInstallReleaseExamples>>#installRunsEachStepAfterItsCheckWithItsUndoJournaledFirst`,
  `GtLOperationUndoExamples>>#aStepWhoseUndoCannotBeJournaledDoesNotPerform`,
  `GtLOperationRepairExamples>>#anUndoRunsEveryUndoAndAcceptAsIsEndsWhatIsLeft`,
  `#aFailedUndoRecordsNoUndoOfItsOwn`, `#aFailedPlanAgainUndoesItsOwnSteps`, `#aRepairNamesAnOperationThatIsNotARepair`,
  `#aRetryRepairsAnInterruptedCreate`,
  `GtLInstallReleaseRepairExamples>>#interruptedOperationReadBackShowsItsPendingUndo`,
  `GtLInvariantCheckerExamples>>#aShortRunOfTheCheckerKeepsEveryInvariant`,
  `GtLWorkbenchBridgeExamples>>#aCutStopOffersItsRepairsWithTheirPlans`, `#planAgainOfACutStartImageOwnsTheImageItStarts`,
  `#aRepairIsRefusedWhileTheWorkbenchIsBeingDisabledAsAnyOperation`,
  `#theWorkbenchListsTheOperationsOfItsWorkSessionsWithTheirRepairs`, `#anImageOfACutStartThatItsWorkSessionHoldsIsHandedOver`,
  `#aRepairShowsInBothOperationsViewsAndAfterARestart`, `#aRepairTakenFromTheUiIsAskedForByIt`.
- **Sources of the reasoning:** the user's requests of 2026-12-18 and 2026-12-19; the design of the operation framework
  and a prototype of it, with two reviews of each; runs of the invariant checker over thousands of sequences, with and
  without terminates.

### DEC-67 The journal is the required record of a target (2026-12-20)

- **When:** 2026-12-20.
- **From:** the design of the operation framework.
- **Decision:**
  - Every target has a journal (`GtLJournal`) of JSON lines: an operation is admitted only when its started line can
    be written, and each event of it is a line.
  - Only the image that holds the lease writes the journals (DEC-01). Taking the lease is not an operation.
  - A journal never creates its folder. An operation that creates its target journals in the parent's journal until
    the folder exists.
  - The journal rotates by groups: a rotation keeps the lines of every operation whose group is still open (not ended,
    or with undo pending, with its repairs), and carries every target's epoch.
  - The reader is tolerant: torn, orphan, duplicated lines, lines of another shape (also values of another type) and
    operations that cannot be read back are problems of the reader, never errors, and a journal that cannot be read
    refuses operations until it reads. A rotation never refuses the line it rotates for: it keeps the lines of an
    operation it cannot read back, and the whole generation when it cannot read it.
  - One line is a record of a declared format (`GtLJournal class>>#lineFormat`, `<gtLJsonFormat: #record>`, DEC-12):
    an object with `operation`, `seq`, `event`, `time`, `step` and `data`, for every line. A line carries a top-level
    `version` only above version 1, and a reader leaves out a line of a newer version as a problem. A line that is no
    JSON object, or one of an unknown event, is a problem of the reader, and the lines after it are kept.
  - A line of no operation records what happened outside the operations: an observed state change, the baseline the
    next image compares with, a crash, an image that quit by itself, the lease taken, and the epochs a rotation
    carried. The core reads the lease and epoch lines; a client declares the events of its own lines.
  - The monitor notes the lease in each cycle. Another holder noted, stale or not, stops this image's operations at
    once without undo; an image start makes the operations of the saved image and their child operations inert, with
    no signal and no undo, and the lease is not known until the monitor noted it.
- **Context:** the journal is what an image reads back after a restart or a lease change, to know what ran, what is
  interrupted and what is left to undo.
- **Reasoning:**
  - An optional journal was rejected: an operation without a record cannot be repaired after a quit.
  - Writing from every image was rejected: two writers would interleave lines of operations that each think they own
    the target.
  - Rotating by size alone was rejected: it could drop the lines of an operation still running or waiting for repair.
- **Consequences:**
  - An image that lost the lease stops its operations without undo and leaves the undo to the new holder.
  - It amends DEC-12: the journal is a required record, and one line is a declared record format.
  - When a target is known by another id than its plan's (a Create names its work session), the core writes that id
    as `targetId` in the first stepEnded line after it and in the ended line, so an interrupted Create is found and
    repaired from its work session by any image; a plan's request keeps its work session's name, so the workbench
    journal still names a deleted work session.
  - What an end action fails at is not in the journal: the ended line comes before the end actions.
- **In the code:** `GtLJournal`, `GtLJournal class>>#lineFormat`, `GtLJournal>>#kindOfLine:noting:`,
  `GtLOperation>>#journaledTargetIds`, `GtLTarget>>#knownId`, `GtLLeaseFact`, `GtLOperationRunner`,
  `GtLOperationEnvironment>>#holdsLease`, `GtLOperationEnvironment>>#noteLease:`, `GtLWorkbench>>#noteLease`,
  `GtLWorkbench>>#journalOn:`.
- **Examples:** `GtLOperationJournalExamples>>#aTargetsJournalIsRequiredAndNeverRecreatesItsFolder`,
  `#aCreateJournalsInTheParentJournalBeforeTheTargetsFolderExists`, `#theJournalReadsTornOrphanAndDuplicateLines`,
  `#aRotationKeepsARunningRepairAndItsOperation`, `#aRotationKeepsTheEpochAndTheLinesOfWhatDidNotEnd`,
  `GtLOperationLeaseExamples>>#onlyTheLeaseHolderWritesAndTakingTheLeaseIsNotAnOperation`,
  `GtLInstallReleaseExamples>>#twoReadersOfOneJournalEachSeeTheirOwnProblems`,
  `GtLWorkbenchJournalExamples>>#createJournalsInTheWorkbenchTargetsJournalWithItsWholePlan`,
  `#anUnreadableWorkbenchJournalRefusesTheDeleteAndIsAProblemInItsJournalView`,
  `GtLWorkbenchBridgeExamples>>#anotherLeaseHolderNotedSendsTermToTheOwnedProcesses`,
  `#aCreateInFlightAtAnImageRestartLeavesItsWorkSessionOpenToTheNextOperation`,
  `#anInterruptedCreateIsRepairableByTheNextLeaseHolder`,
  `GtLOperationJournalExamples>>#aLineOfValuesOfAnotherTypeIsAProblemAndTheJournalStaysWritable`,
  `#aLineOfANewerFormatIsLeftOutAsAProblem`, `GtLOperationLeaseExamples>>#anImageStartSignalsNoProcessOfAChildOperation`.
- **Sources of the reasoning:** the design of the operation framework and a prototype of it, with two reviews of each;
  runs of the invariant checker, which found the rotation and numbering faults its seed examples keep; the user's
  rule that an interrupted operation waits for the user and that nothing is undone on its own, which is why an image
  start signals no process; reviews of the journal's reader and of the lease, which found the lines of values of
  another type and the interrupted Create that an image that did not run it could not find.

### DEC-68 The plan id is the idempotency key; no request keys (2026-12-20)

- **When:** 2026-12-20.
- **From:** the design of the operation framework.
- **Decision:**
  - Each plan has an id, made when it is planned. A plan runs at most once: submitted again, also after a restart, it
    answers a refused record of its own ("already submitted").
  - Callers pass no request keys of their own.
- **Context:** a caller can submit twice, by a double click, a retried MCP request or a restart in the middle.
- **Reasoning:**
  - Request keys chosen by callers were rejected: each caller would need its own rule, and two callers could pick the
    same key for different plans.
  - Comparing the steps of plans was rejected: two plans with the same steps may both be meant.
- **Consequences:** a refused plan submitted again is judged again, as a new operation, and a refusal does not stick.
- **In the code:** `GtLOperationIds`, `GtLPlan>>#id`,
  `GtLOperationRunner>>#submit:confirmed:requester:cause:parent:`.
- **Examples:** `GtLInstallReleaseExamples>>#admissionIsAtomicSoTheSamePlanRunsOnce`,
  `#afterARestartTheSamePlanIsNotRunAgain`, `GtLOperationRunnerExamples>>#aRefusedPlanSubmittedAgainIsJudgedAgain`,
  `GtLOperationJournalExamples>>#aRefusedThenAdmittedIdSurvivesTwoRotations`.
- **Sources of the reasoning:** the design of the operation framework and a prototype of it, with two reviews of each;
  the examples of double submits, restarts and rotations.

### DEC-69 The workbench image renders the agent configuration; the agent image writes it (2026-12-21)

- **When:** 2026-12-21.
- **From:** the user, on 2026-12-18 (the workbench image renders the configuration as data, and the agent image writes it
  at start with its bound ports, from agent-image code only; no choice of who writes the agent folder), and the design
  of the rendered agent configuration.
- **Decision:**
  - At every start, a Create's start included, and at Refresh configuration, the workbench image renders the agent
    configuration into `agent-configuration.json` in the session folder: the agent kind's contributions (hooks, the
    setup's keys, the parts, read again from their pages) and, for the folder delivery, the agent image's MCP server as
    a shape with `{name}` and `{url}`. Its record `renderedBy` holds the code version that rendered it.
  - The agent image writes the agent folder from that file at every start, with the built-in
    `GtLWorkbenchConfigurationWriter` of the agent-image package, and fills the placeholders with the ports it bound.
  - Who writes is no choice: every spec with an agent has the built-in writer's step, once; a spec without an agent
    has none.
  - A failed write does not stop the image; it is a problem of the work session while the status says so, and a
    Refresh configuration that writes the folder ends it.
  - With the folder delivery, the agent image's MCP server in `.mcp.json` is the agent image's alone: a launch writes
    the run's other servers there, never that one. A folder without it, once the agent image wrote its configuration,
    is the same problem of the work session, and the launch says the agent starts without it; there is no fallback
    that writes it with a port the workbench image only allocated.
  - Refresh configuration of a running image renders again, asks the image what it would write (a dry run, as a step),
    then has it write; of an image that is not running it renders only.
- **Context:** the workbench image knows the pages, the settings and the agent kind; only the agent image knows the
  ports it bound. An agent image that wrote the folder with the workbench's own code needed the workbench package.
- **Reasoning:**
  - Rendering in the workbench image keeps the code that knows the configuration in one place, and the agent image
    needs only the agent-image packages, so it never loads `Gt4Llm-Workbench`.
  - One writer per folder and work session removes the mixed-writers refusals and the profile's pin.
  - The dry run as a step of the plan keeps planning free of side effects.
- **Consequences:**
  - It replaces DEC-24 (The agent folder is written by the workbench image or by the agent image), which is archived
    outside this repository.
  - The bootstrap of an agent image is the agent-image packages and the client packages; an image-side strategy in a
    workbench package that agent images do not load is a problem of the spec.
  - Create writes no configuration in the agent folder; the agent image does at the start Create runs.
  - `agent-configuration.json` is a declared record format (version 1) and a part of the image contract,
    `agentConfigurationRead`; the code version stays 4.
- **In the code:** `GtLAgentConfigurationRenderer`, `GtLRenderAgentConfigurationAction`, `GtLRenderedAgentConfiguration`,
  `GtLWorkbenchConfigurationWriter`, `GtLScratchFolderContributions`, `GtLRefreshConfigurationPlanner`,
  `GtLWorkSessionRequest>>#addAgentConfigurationStepTo:`, `GtLWorkSession>>#agentConfigurationProblem`,
  `GtLFolderMcpDelivery>>#imageServerProblemIn:`.
- **Examples:** `GtLWorkbenchRenderedConfigurationExamples`, `GtLWorkbenchAgentImageConfigurationExamples`,
  `GtLWorkbenchMcpDeliveryExamples>>#aLaunchLeavesTheServerOfTheAgentImageToTheImage`.

### DEC-70 Beacon files are on by default, the journal is always written, and no Beacon file is deleted (2026-12-20)

- **When:** 2026-12-20.
- **From:** the user's request for full traceability with Beacon for observability only, and the user's choice that
  every Beacon file is kept.
- **Decision:**
  - The journal is the required record of every target and is always written (DEC-67). Beacon is a second record,
    for observability only: every operation event is a Beacon signal (`GtLSignal` and its subclasses in
    `Gt4Llm-Operations-Beacon`), and so are host calls (the changes of the host's services, signalled
    inside the host's gate; the host's own file changes, such as a tree delete or a rename, are not signalled), and,
    with signal classes of the workbench package, MCP tool calls, monitor cycles and the changes of the lease and the
    ports; the launches of agents start and end with launch signals. Signals are delivered in the emitting process, so a slow logger delays what emits; none is emitted
    inside a mutex of the workbench.
  - Beacon files are on by default. While it holds the lease, the workbench image appends its signals to
    `logs/beacon-workbench-<VM session>-<instance>.jsonl` under its root, one JSON line per signal in GT's format, one
    file per start of the image and workbench object (the instance part of its operation environment's ids). The setting
    `writesBeaconLogs` off writes no file and the workbench emits no signal of its own (host calls are still signals,
    which only a logger started by hand takes); the journal is written either way. The Log view lists the files with
    their size and reads one when its row is expanded, grouped per operation and call, reading again only a file that
    changed.
  - The workbench deletes no Beacon file: the user removes old ones by hand. A work session's Beacon files move to
    `logs/sessions/<name>/` under the root before its folder goes: Delete's typed step `session.keepBeaconFiles`
    before the move to trash, and the trash sweep before it deletes a trashed folder.
  - Only the lease holder writes under the root: a lease found held by another, also at admission, stops the file
    before anything more is written, and the release is the last line written while the lock is still held.
  - An agent image loads `Gt4Llm-Operations-Beacon` only when it has GT's Beacon: the startup script skips it
    otherwise, and the workbench runs the same.
- **Context:** an operation's journal says what it did and what can be undone; it does not show the calls that are not
  operations (MCP tools, the monitor, the lease, the ports, the host) or how long each step took next to them. GT reads
  Beacon logs with its own tools.
- **Reasoning:**
  - Beacon as the only record was rejected: a failing or missing logger would lose what the undo and the restart need.
    So a failing logger is a problem of the observer and never fails an operation, and an operation with Beacon on,
    off or absent runs the same way and writes the same journal.
  - Deleting old Beacon files by age or size was rejected: the user wants every file kept, and cleans `logs/` by hand.
  - A log file per workbench and not per image: every signal names the object whose log takes it (its origin), and a
    file takes only the signals of its own workbench and the hosts that workbench calls, so the examples' workbenches
    in an image never write into the file of its real workbench.
  - Signals copy plain data and are stamped with the time of their event, so that GT's reader reads them back typed and
    their times agree with the journal; the plan and the trace values of a step are not copied.
- **Consequences:**
  - The files grow, one per start of the workbench image; the monitor's cycle, lease and port signals are normal
    operation, which Beacon's usual starting point leaves out.
  - Host names no class of `Gt4Llm-Operations-Beacon`: it finds the host-call signal by name and otherwise signals
    nothing.
- **In the code:** `GtLBeaconObserver`, `GtLBeaconLogFile`, `GtLBeaconLogReader`, `GtLEventsGrouper`,
  `GtLWorkbench>>#applyBeaconLogSetting`, `#gtBeaconLogFor:`, `#keepBeaconFilesOf:`,
  `GtLWorkbenchSettings>>#writesBeaconLogs`, `GtLHostService class>>#callSignals`,
  `GtLStartupScript>>#optionalPackagesSource`.
- **Examples:** `GtLBeaconExamples>>#beaconOnOffOrAbsentGivesTheSameOperation`,
  `#aBeaconLogIsReadBackByGtsReaderAndGroupedPerOperation`, `#aFailingLoggerDoesNotFailTheOperation`,
  `#aLogFileTakesOnlyTheSignalsOfItsOrigins`,
  `GtLWorkbenchBeaconExamples>>#aWorkbenchThatHoldsItsLeaseWritesItsBeaconLogUnderItsRoot`,
  `#theBeaconLogSettingTurnsTheFileOffAndOnAgain`, `#theWorkbenchDeletesNoBeaconFile`,
  `#anImageWithoutBeaconSkipsOperationsBeaconAtStart`.
- **Sources of the reasoning:** the design of the operation framework and its prototype of the Beacon package, with
  their reviews; the user's choices that Beacon files are on by default and that every Beacon file is kept.

### DEC-71 The agent-image startup is an operation behind GtLStartupRun (2026-12-21)

- **When:** 2026-12-21.
- **From:** the user's choice to run the agent image's startup on the operation core in this release, keeping the
  contract of `startup-status.json` that the workbench image reads.
- **Decision:**
  - `GtLStartupRun` stays the entry point of `startup.st` and the façade the workbench image reaches through the
    control channel. Behind it the startup is an operation of the agent image: each start makes a new operation
    environment from the image's VM session id, on the target `GtLAgentImageTarget`, journaled in
    `logs/agent-image-journal.jsonl`, and `GtLStartupPlanner` plans one action per startup step of the spec, the
    writer step included. A step of a type the image does not read is unresolved and fails the startup.
  - The duties of a start run before the plan in the order they always had, and the heartbeat and the watchdog start
    after its end. A startup runs once per VM session and session folder for the whole image; a refused one is not
    kept and writes a failed status that says why.
  - `GtLStartupStatusWriter` writes the status through `GtLImageStatus`, with its `cause` (the Start that started the
    image) and the `operation`: the workbench image reads it as before.
  - The workbench image's single steps (Start MCP server, Refresh configuration) run as operations of one step
    (`runSingle:causedBy:`) caused by the workbench step that asks: asked again, the image answers its earlier run;
    they answer plain values, and one that did not do its work signals its reason.
  - With Beacon in the image, the startup writes `logs/beacon-agent-<VM session>.jsonl`, which Delete and the trash
    sweep keep (DEC-70).
- **Context:** the startup ran its steps in its own loop, with a status but without a journal: what it did could not
  be read back, and a step the workbench image asked for again ran again.
- **Reasoning:**
  - Running the startup on the core gives the agent image what every other operation has: a plan, a journal, typed
    actions and the idempotency of a cause. Keeping `GtLStartupRun` and the status contract keeps every workbench image
    and script that reads the status, and the remote selectors keep their plain answers.
  - A new environment at each start, rather than one kept in the image, because a saved agent image is started again
    in a new VM session: its ids must name that session, so a restart never reads as the same operation.
  - A single step is never best effort: the workbench image asked for it, so its failure is the answer; it fails only
    its row, since the image runs on.
- **Consequences:** the startup's operations are in the session folder's `logs/`; `GtLFakeWorkbenchProcesses` runs the real
  startup for every example that starts an image, each image with a scope of its own (`GtLStartupScope`), so an
  example never stops or replaces the startup of the image it runs in. The code version stays 4.
- **In the code:** `GtLStartupRun>>#run`, `#runOnce`, `#runSingle:causedBy:`, `#newOperationEnvironment`,
  `GtLAgentImageTarget`, `GtLStartupPlanner`, `GtLStartupStatusWriter`, `GtLStartupScope`,
  `GtLStartupAction>>#performIn:`,
  `GtLImageStatus>>#operation`, `GtLImageController>>#waitUntilReady:causedBy:`.
- **Examples:** `GtLAgentImageStartupExamples` (the operation and the status contract, a new VM session, a refused
  startup, a block step's source and order, a single step, also asked again after a restart, an unknown step type,
  the status written after every step event, the agent image's Beacon file, startups of an example, the façade's
  answers to the workbench image's sources), `GtLWorkbenchBeaconExamples>>#aRefusedStartupStopsItsBeaconLog`,
  `GtLWorkbenchAgentImageConfigurationExamples>>#refreshConfigurationAsksTheRunningImage`,
  `GtLWorkbenchAgentImageConfigurationExamples>>#aFailedRewriteInTheAgentImageSignalsItsReason`,
  `GtLWorkbenchBeaconExamples>>#aDeleteKeepsTheBeaconFileTheAgentImageWrote`,
  `GtLImageActionExamples>>#waitUntilReadyAnswersTheBoundPorts`.
- **Sources of the reasoning:** the design of the operation core for the agent image, its reviews (the status
  contract, the kept cause of a status), and real starts of a release image with the startup as an operation.

### DEC-72 Lifecycle hooks answer actions (2026-12-20)

- **When:** 2026-12-20.
- **From:** the design of the operation framework, after the user's requests of 2026-12-18 (every kind of step
  becomes a typed action with declared parameters).
- **Decision:**
  - A lifecycle hook (`GtLLifecycleHook`) is a typed record of the spec that answers typed actions at a point:
    `actionsAt: aPoint for: aWorkSession`. The points are `#beforeCopy`, `#afterAgentLaunch`, `#afterImageReady`,
    `#beforeEveryStart`, `#beforeStop` and `#resumeAfterSelfUpdate` (`GtLLifecycleHook class>>#points`). A hook adds
    no steps to an operation: the plan runs its actions.
  - The plan reads the spec's hooks as a fact, `lifecycleHooks`, and adds the actions each answers at the point, in
    the spec's order. They are in the plan shown and its basis, so a plan shown before a hook changed is stale
    (DEC-65).
  - A hook that answers no action adds nothing. A hook never refuses an operation, Stop included: a hook that cannot
    be read (its class is not loaded) or whose `actionsAt:for:` signals adds no actions at any point, and is a problem
    of the work session (its row problems) and of the plan's basis (the fact `lifecycleHookProblems`). A point that
    is not one of the points is an error of the code that asks.
  - Every entry point of a hook is covered the same way: a hook whose `actionsAt:for:`, `imageArgumentsFor:` or
    `promptFor:given:` cannot be read or signals adds nothing (no actions, no arguments, no text to the prompt) and is
    a problem of the work session, also when the hook record is read back from `session.json`. The hooks are asked
    once per set of hook records; the problems are kept until the records change, so a hook whose message varies
    does not make a plan shown stale. A problem noted at a later use lasts until that use answers again.
  - A hook action that fails when it runs at `#beforeStop` is recorded as a problem of the work session (its row
    problems, held in memory only and replaced by the next operation that runs the hooks' steps) and the Stop goes
    on: Stop must always work. At the other points a hook action that fails fails its
    operation, as any step does.
  - `actionsAt:for:` is asked while the plan is built, before it is admitted, in the process that asks for the plan
    (from the UI, the UI process), and possibly more than once: it only answers actions and does no work, which the
    actions do when they run.
  - A value an action makes reaches a later operation as a fact the action persisted, never as an output reference,
    which names an earlier step of the same plan only. The setup of `GtLSetupThenPromptHook` persists its answer in
    `session.json` (`setupResult`); within a Create the launch step holds a reference to that step's output, and a
    later plan holds the prompt as a literal, rendered from the fact, which the plan shows. The port a client's daemon bound is persisted in
    the work session's services, and Resume reads it as the fact `servicePorts`.
  - A pre-copy hook (`GtLPreCopyHook`) is a lifecycle hook that answers at `#beforeCopy`, in its own role
    `preCopyHook`; a copy asks its source's pre-copy hooks first, then the spec's lifecycle hooks, and reads both as
    facts (`preCopyHooks`, `lifecycleHooks`).
  - A client's actions have `vendor.name` types (`client.exportBeforeStop`). A type that two classes of a role name is
    refused: the record reads unresolved (`#duplicateType`), so it is never read as whichever class comes first.
- **Context:** the hooks added block steps to an operation while it ran, through one method per point. Those steps
  could not be shown before they ran, read back after a restart or checked (DEC-64), and a hook that refused a point
  refused the whole operation, a Stop among them.
- **Reasoning:**
  - Hooks that add steps were rejected for the reasons of DEC-64: what they did was only a label in the plan.
  - One method per point was rejected: a client implemented as many methods as points, and a new point needed a new
    method on every hook. One method with the point keeps a new point to one symbol.
  - An output reference across operations was rejected: an output lives in the memory of one operation, and the plan
    of a later one is shown before it runs. A persisted fact can be shown, read and checked for staleness.
  - Reading the hooks from the spec when the plan runs was rejected: the plan shown would not be the plan run.
- **Consequences:**
  - A hook has one method for every point: a client hook that overrides one of the earlier methods per point
    (`addBeforeEveryStartStepsTo:for:`, `addAfterImageReadyStepsTo:for:`, `addAfterAgentLaunchStepsTo:for:`,
    `addBeforeStopStepsTo:for:`, `addResumeAfterSelfUpdateStepsTo:for:`, `GtLPreCopyHook>>#addStepsTo:for:copying:`)
    is not called; it answers `actionsAt:for:` instead.
  - `imageArgumentsFor:` and `promptFor:given:` stay values a hook answers, not actions.
  - The planners ask the hooks when they plan, before the plan is admitted
    (`GtLWorkSessionPlanner>>#lifecycleHookActionsAt:from:`), so every kind adds the same hook actions, and the facts
    they read are the plan's basis.
  - `session.json` has an optional key `setupResult`, written only after a setup ran; its format version is unchanged.
- **In the code:** `GtLLifecycleHook`, `GtLSetupThenPromptHook`, `GtLRunSetupAction`, `GtLPreCopyHook`,
  `GtLBlockPreCopyHook`, `GtLBlockPreCopyAction`, `GtLWorkSessionFactSource`,
  `GtLAgentLaunchPlanner>>#plannedPromptOf:in:from:`, `GtLWorkSession>>#persistSetupResult:`,
  `#lifecycleHookProblems`, `#lifecycleHookArguments`, `#promptFor:`, `#failedHookActions`, `GtLLifecycleHookProblem`,
  `GtLWorkSessionPlanner class>>#bestEffortPoints`, `GtLWorkSessionPlanner>>#lifecycleHookActionsAt:from:`,
  `GtLRecordTypes>>#classesOfType:in:`; for the examples `GtLExampleDaemonHook`, `GtLExampleSnapshotHook`,
  `GtLExampleEveryPointHook`, `GtLExampleFailingHook`, `GtLExampleBrokenHook`, `GtLExampleBrokenPreCopyHook`.
- **Examples:** `GtLLifecycleHookExamples>>#aLifecycleHookAnswersActionsThatThePlanRuns`,
  `#aPlanShownBeforeALifecycleHookChangedIsStale`, `#aHookThatAnswersNothingAddsNothingAndNeverRefusesStop`,
  `#everyPointOfTheLifecycleHooksIsAPlaceInAPlan`,
  `#withinOnePlanTheLaunchReadsTheSetupResultThroughAnOutputReference`, `#aLaterPlanReadsTheSetupResultAsAFact`,
  `#theResumeReadsTheDaemonPortAsAFact`, `#aPreCopyHookAnswersItsBlockAsAnActionBeforeTheCopy`,
  `#aClientActionHasAVendorTypeAndATypeTwoClassesNameIsRefused`,
  `#aHookThatCannotBeReadOrFailsAddsNothingAndNeverRefusesStopOrStart`, `#aPlanShownBeforeAPreCopyHookChangedIsStale`,
  `#theSetupResultIsOnDiskRightAfterTheSetupStep`, `#aSetupResultAnotherImageWroteIsMergedAndKept`,
  `#anUnknownPointIsAnErrorOfThePlannerThatAsks`, `#aHookRecordReadBackFromSessionJsonThatCannotBeReadNeverRefusesStartOrStop`,
  `#aHookThatFailsToGiveItsArgumentsOrThePromptAddsNothing`, `#aHookActionThatFailsBeforeStopIsRecordedAndStopGoesOn`,
  `#aHookActionThatFailsAtAnotherPointFailsItsOperation`, `#aHookWhoseMessageVariesKeepsAShownPlanFresh`,
  `#theHooksAreAskedOncePerSetOfHookRecords`.
- **Sources of the reasoning:** the user's requests of 2026-12-18; the design of the operation framework and its
  prototypes, with their reviews; the port of the hooks into the workbench's packages, checked by the full example run
  and a real Create, Start, Stop and Delete with the setup hook set; the reviews of that port, after which a hook that
  cannot be read or fails to answer became a problem of the session instead of a refusal.

### DEC-73 A host seam: macOS and Linux; Windows refuses through it (2026-12-20)

- **When:** 2026-12-20.
- **From:** the user, on 2026-12-17 (the workbench will need to work on Linux and Windows too; have the design make that
  easily possible now). The design is the workbench's own, from an inventory of every operating system call of both
  images.
- **Decision:**
  - `GtLHost` is the operating system as both images use it, one object per system: `GtLMacHost`, `GtLLinuxHost`,
    `GtLWindowsHost` and, for a system the workbench does not know, `GtLUnknownHost` (the last two under
    `GtLUnbuiltHost`, whose services refuse). It replaces the platform, which
    answered a few questions while the process runner called POSIX tools directly.
  - A host is made of services: `processes` (identities, trees, signals, spawns, the image processes of an
    installation), `files` (real and native paths, checksums, free space, the commands of unpack, clone, link and
    chmod), `shell` (the dialect of command lines, scripts and hooks), `terminals`, `layout` (the VM path, the
    download names), `account`, `ports` and `agents` (Claude's trust key, Codex's trust key).
  - Steps ask the host for intents, never for native commands. macOS keeps today's commands (`ps`, `lsof`, `ditto`,
    `cp -c`, `shasum`); Linux reads processes from `/proc` and uses `bsdtar`, `cp --reflink=auto` and `sha256sum`.
  - One rule refuses what a system has not built: every intent needs a capability, and a host without it answers
    "<intent label> is not built for <system name> yet: it needs <capability label>", for example "Starting an agent
    image is not built for Windows yet: it needs process identity, detaching and tree termination". Windows and an
    unknown system have no capability, so enabling the workbench and the lifecycle operations are refused with that
    text; nothing falls back to POSIX. Create, every start of an image, Stop, Stop without saving, Kill, Shut down, a
    launch of the agent, Refresh image, Update image and both Deletes are refused when their plan is made, by the
    intent of the first action the host has not built (`GtLAction class>>#hostIntent`, `GtLPlan>>#add:`), so the
    preview says why.
  - Every effect of a service goes through one gate (`change:do:`), which refuses on a read-only host and by the rule
    above before the effect runs; queries that change nothing run through `query:`.
  - `asReadOnly` answers a copy that refuses every change, for planning, checks and previews. `canonicalKeyOf:` is the
    real path, case-folded where the file system is not case sensitive. `nativePathOf:` renders a path for a script.
  - The agent image's own calls go through its host too: its process identity, and the ACP adapter started without
    the harness variables, through `env -u` as the fallback while its gt4llm only sets variables.
  - The workbench image's environment takes a client's host (`host:`), and an agent image takes `GtLHost current`,
    which a client may set (`current:`). The workbench, its operations and the core's actions reach that one host
    and its services (`environment host`): the commands the workbench builds (git, the terminal, disk use) and those
    of the files service (downloads, the unpack, the clone) run through the host's gate, and so do their file changes:
    folders, deletes, renames, writes and copies (`ensureFolder:`, `deleteTree:`, `rename:to:`, `write:to:`,
    `writeJson:to:`, `copyFile:to:`), so a read-only host refuses them and a fake host lists them. The durable files
    written through `GtLJsonFile`, the journals, the locks, exclusive creates and owner-only files stay below the host
    until the files service has those changes.
- **Context:** the first version ran on macOS, with a platform seam that covered about a third of the calls; the rest
  was POSIX or macOS in the process runner, the image sources and the monitor. Linux is close to macOS; Windows needs a
  second implementation of nearly every effect.
- **Reasoning:**
  - One object per system keeps the system's knowledge in one place; services keep each part small.
  - Intents let a plan show what a step does, on every system, and let examples run one scenario on fake hosts of all
    three systems.
  - Refusing in one rule, with the reason, is better than a step that fails half-way on a system that cannot do it.
  - A process that only holds an image file open is no image: Spotlight opens a freshly copied image on macOS, and the
    installation check must count only GT VMs.
  - Linux is tested on fakes only (an in-memory `/proc`, fake hosts); what needs a real machine is listed in PLAN §4.16.
- **Consequences:**
  - It replaces DEC-27 (The platform is a seam, POSIX only), which is archived outside this repository. A client that
    subclassed the platform subclasses `GtLHost` and gives its own services; the example host is
    `GtLExampleOtherHost`.
  - Windows refuses until it has run on a real machine; the unknowns to check are listed in PLAN §4.16.
- **In the code:** `GtLHost`, `GtLPosixHost`, `GtLMacHost`, `GtLLinuxHost`, `GtLUnbuiltHost`, `GtLWindowsHost`,
  `GtLUnknownHost`,
  `GtLProcessService`, `GtLPosixProcesses`, `GtLLinuxProcesses`, `GtLFileService`, `GtLShellDialect`,
  `GtLInstallationLayout`, `GtLAgentConventions`, `GtLFakeHost`,
  `GtLWorkbenchEnvironment>>host:`.
- **Examples:** `GtLHostExamples`, `GtLWorkbenchHostExamples`, `GtLWorkbenchHostMatrixExamples`,
  `GtLAcpSessionDriverExamples>>#adapterVariablesAreRemovedThroughTheHost`.
- **Sources of the reasoning:** the user's request of 2026-12-17; the inventory of the operating system calls of both
  images and probes in a Glamorous Toolkit image (rename semantics, the process builder, sockets, the Windows file
  store and environment); a freshly copied installation refused as "an image process of this installation is alive"
  while Spotlight read it; the examples on the fake hosts.

### DEC-74 The full rename is done on the Tonel files (2026-12-20)

- **When:** 2026-12-20.
- **From:** the user, on 2026-12-18 (the full rename, persisted names too, no aliases: manager → workbench image, session image →
  agent image, manager agent → workbench agent, manager tools → workbench tools, manager hooks → lifecycle hooks, the
  package `Gt4Llm-Workbench-Session` → `Gt4Llm-Workbench-AgentImage`, `manager.lock` → `lease.lock`; "work session"
  stays). The method is the design's.
- **Decision:**
  - One identifier map, generated from the code and checked in, is applied to the Tonel files and the documents as
    whole-token replacement: classes, selectors (compound and example selectors too), slots, temporaries, JSON keys,
    symbols, template keys, protocols, Tonel metadata, comments and the documents with their annotations; phrase rules
    only for prose. Hand fixes that keep every example green come as patches with their reasons.
  - The rename is never done with the refactoring tools in an image.
  - The result is checked by tools: no old word left, no identifier the rules made up, a method-by-method comparison
    with the base, then a load into an image and the full example run.
  - Persisted names change with no aliases: `session.json` is format 2 and an older one is refused with "recreate the
    work session"; `settings.json` is format 2 with one step that renames its four keys; `lease.lock`; the types
    `agentImage`, `insideWorkSession`, `workbenchImage`, `newer`, `own`, `example.workbenchAgent`. `listWorkSessions`
    answers `conversationId` where it answered `agentSessionId`.
- **Context:** the names of the first version mixed "manager", "session image" and "session" for different things.
  Nothing is released, so the persisted names can change once now, and the user recreates the existing work sessions.
- **Reasoning:**
  - A rename refactoring is image-wide: a probe rename rewrote a GT example outside the workbench. Selectors such as
    `codeSync` are also implemented in GT, so a refactoring would have renamed their senders there too.
  - Renaming by hand class by class would miss texts, documents and persisted keys, and could not be checked.
  - Aliases for the old names would keep two names for one concept (DEC-59).
- **Consequences:**
  - It amends DEC-59: the glossary rule covers persisted names too, renamed without aliases.
  - Clients that subclass `GtLManagerHook` or use `canRunTheManagerAgent`, `<gtSessionImageAction>` or
    `GtLSessionImageEnvironment` break; their new names are `GtLLifecycleHook`, `canRunTheWorkbenchAgent`,
    `<gtAgentImageAction>` and `GtLAgentImageEnvironment`.
  - A workbench image or an agent image that has `Gt4Llm-Workbench-Session` loads the new code with an empty snapshot of
    that package in the same `MCMultiPackageLoader` (README, HOW-TO-WORK §7.7, `doc/tools/build-workbench-image.st`, the
    startup script).
  - The user stops and deletes the work sessions of the old code, loads the new code, restarts the workbench image and
    recreates them; `Claude-manager[-<root>]` is renamed to `Claude-workbench[-<root>]` by hand to keep the workbench
    agent's login.
  - The persisted Lepiter page title "Agent Workbench session instructions" stays.
- **In the code:** `GtLWorkSessionDescriptor class>>#jsonFormat`, `GtLWorkbenchSettings class>>#jsonFormat`,
  `GtLStartupScript>>#template`, `GtLFileFormat class>>#declaredFormats`, `GtLWorkSessionCard class>>#cardsFor:`.
- **Examples:** `GtLWorkbenchJsonFormatExamples>>#settingsOfFormatOneGetTheKeysOfTheRename`,
  `GtLWorkbenchDescriptorReadExamples>>#sessionJsonOfFormatOneAsksToRecreateTheWorkSession`,
  `GtLWorkbenchRepositoryExamples>>#workbenchBaselineListsOnlyItsOwnPackages`.
- **Sources of the reasoning:** the user's request of 2026-12-18; the rename tooling and its proof: a probe rename with the
  refactoring tools, which rewrote a GT example, and the rename of the Tonel files, checked by the tools, a load and the
  full example run.

### DEC-75 Stored sessions are read by gt4llm's shared layer, which stops at entries (2026-12-20)

- **When:** 2026-12-20.
- **Status:** amends DEC-05.
- **From:** the user, while the reading layer was designed (a shared reading layer in gt4llm, separate from ACP, that
  stops at format-neutral entries; the incremental reading in the layer; gt4llm's released API keeps working). The
  method is the design's.
- **Decision:**
  - The workbench reads Claude Code transcripts and Codex rollouts only through gt4llm's session reading layer, the
    package `Gt4Llm-AgentSessions`: its stores (`GtLClaudeCodeSessionStore`, `GtLCodexSessionStore`) for the
    conversations to continue and the lookups by id, and its entry reader (`GtLSessionEntryReader`, with a decoder per
    format) for the activity. The layer stops at entries (prompts of a kind, answer texts, thoughts, tool uses and
    results, usage, compactions, titles, sub-agent links, each with its record's time and line); the workbench builds
    its own model from them with `GtLAgentActivityBuilder`, and Gt4Llm-ACP builds its `GtLACPSession`.
  - `GtLTranscript` keeps its protocol and becomes smaller: the file, the entry reader made by the agent kind
    (`entryReaderFor:`), the activity, the persisted snapshot, the lock between the monitor and a Chat, and the
    announcement. Reads are one at a time; each chunk is read and decoded outside the lock and applied under it; a
    read is refused while the caller holds the lock; the transcript is caught up only once the chunk it read is
    applied.
  - The workbench requires the Glamorous Toolkit release that ships the layer
    (`GtLWorkbenchActivation class>>#requiredGtRelease`). No class definition of a workbench package names a layer
    class, so the workbench loads on an older GT, and every activation refuses there with that release
    (`GtLWorkbenchActivation>>#startUp`).
  - The builder's rules for the activity: a prompt queued while the agent works starts its own turn,
    `turn_duration` ends a Claude Code turn, a task notification gives its call the final result and ends it, and the
    tokens of sub-agents are kept apart from the main conversation's.
  - Sub-agents' tokens follow what Claude Code itself reports. Its main transcript holds the main conversation's
    requests and each sub-agent file its own; its context and prompt-cache figures are the main conversation's, and
    its session totals add every sub-agent's requests. So the activity's tokens and context are the main
    conversation's; a view gives the total with sub-agents, read from the sub-agents' files when it is shown, and says
    how many calls are not in it because their file is gone; and each sub-agent call shows Claude Code's line (tool
    uses, tokens, duration), whose tokens are the sub-agent's final context and are never added up.
  - What only the whole file and the sub-agents' files tell (the total with sub-agents, a sub-agent's content on its
    call, the turns off the latest branch) is read through the layer's stored session of the transcript when a view
    asks, never on a monitor tick.
- **Context:** the workbench, Gt4Llm-ACP and later clients each read the same files with their own rules: three
  readers of the Claude format and two of the Codex one, which drifted apart (titles, sub-agents, branches).
- **Reasoning:**
  - One reader per format, in gt4llm, is the one place where the agents' formats are known; a shared conversation
    model was rejected, because each consumer shows a different thing (ACP's replay, the workbench's turns and
    activity).
  - The incremental reading belongs to the layer, with no lock and no announcement, so that the workbench keeps only
    its own concerns: the snapshot, the lock and the announcement.
  - Reading outside the lock keeps a Chat from waiting for a whole read, and one read at a time keeps the chunks in
    order.
  - A baseline cannot enforce a GT release; the activation can, and its refusal says what to load.
- **Consequences:**
  - It amends DEC-05: the reader of the transcript is the layer's, and the workbench's own readers are gone.
  - A new agent kind needs a `GtLSessionDecoder` subclass in gt4llm, or an existing one, answered by
    `GtLAgentKind>>#entryReaderFor:` (it replaces `transcriptReaderFor:`).
  - The Claude folder and the Codex home delegate their lookups to the layer's stores (`copiesOfSessionId:`,
    `sessionFileOf:inProjectOf:`, `rolloutOf:`, `sessionStartedIn:since:until:excluding:`,
    `storedSessionWithId:ifAbsent:`); the shim for gt4llm's earlier Codex stores is gone. Copying a transcript and
    setting copies aside stay the workbench's.
  - gt4llm's old `GtLACP…` stored-session classes stay as deprecated subclasses of the layer's, so released code that
    names them keeps working.
  - Measured on 1000 synthetic sessions, the layer reads the list's titles in 253 ms and 422 MB, against 1673 ms and
    1169 MB for the full scan it replaces.
- **In the code:** `GtLAgentActivityBuilder`, `GtLTranscript>>#readWith:maxChunks:`,
  `GtLTranscript>>#tokensByModelWithSubagents`, `GtLSubagentUsage`, `GtLAgentKind>>#entryReaderFor:`,
  `GtLWorkbenchActivation class>>#requiredGtRelease`, `GtLWorkbenchActivation>>#missingSessionLayerReason`,
  `GtLClaudeFolder>>#transcriptsOf:`, `GtLCodexHome>>#sessionStore`.
- **Examples:** `GtLTranscriptExamples>>#twoReadersReadEachRecordOnce`,
  `GtLTranscriptExamples>>#caughtUpOnlyOnceTheChunkIsApplied`,
  `GtLTranscriptExamples>>#readingWhileHoldingTheLockIsRefused`,
  `GtLWorkbenchActivationExamples>>#olderGlamorousToolkitRefusesTheActivation`,
  `GtLWorkbenchActivationExamples>>#workbenchNeedsNoLayerClassToLoad`,
  `GtLWorkbenchActivationExamples>>#everyActivationEntryPointReachesStartUp`,
  `GtLTranscriptExamples>>#readDecodesOutsideTheLock`, `GtLTranscriptExamples>>#aClaudeTurnEndsAtItsTurnDuration`,
  `GtLTranscriptExamples>>#aQueuedPromptStartsItsOwnTurn`,
  `GtLTranscriptExamples>>#aTaskNotificationEndsItsBackgroundCall`,
  `GtLTranscriptExamples>>#subagentUsageStaysOutOfTheMainConversation`,
  `GtLTranscriptExamples>>#subagentTokensAreCountedApartAsClaudeCodeDoes`.
- **Sources of the reasoning:** the user's rulings on the reading layer (one layer in gt4llm that stops at entries;
  the incremental reading in it, with no lock and no announcement; the released gt4llm names kept as deprecated
  subclasses), on the GT release the workbench requires, and on the activity's rules (a Claude Code turn ends at
  `turn_duration`; a queued prompt is a turn of its own; sub-agents' tokens are counted apart, following how Claude
  Code reports them); the layer's prototype and its comparison with the workbench's earlier readers on synthetic
  transcripts and rollouts, which gave the same activity apart from inline side chains; and a count of the record
  shapes Claude Code writes (key names and numbers only: its session cost records match the main transcript plus the
  sub-agents' files, not the main transcript alone, and a sub-agent call's reported tokens match the sub-agent's last
  request, within 0.4 %, background calls within 2 %) together with Claude Code's public documentation on costs,
  sub-agents and the status line.

### DEC-76 All branches are read; entries say which are on the latest; side chains are the sub-agent's content (2026-12-20)

- **When:** 2026-12-20.
- **From:** the user, while the reading layer was designed (all branches are read; inline sub-agent records become
  the sub-agent's content). The method is the design's.
- **Decision:**
  - The layer reads every branch of a Claude Code transcript: a rewind or a retried answer leaves the earlier branch
    in the file, and its entries are read too. Each entry carries its record's `uuid` and `parentUuid`, and the
    entries say which are on the latest branch (`isOnLatestBranch:`): the one that ends at the last main record with a
    `uuid`, followed back by `parentUuid`. A compaction links the branch over its logical parent (or the record before
    it when that parent is not in the file); parallel tool calls are no fork; side-chain records and records without
    a `uuid` are on no branch and count as on the latest.
  - A sub-agent's records are its content, never prompts of the conversation: those of its own file
    (`<id>/subagents/agent-<agentId>.jsonl`, workflows too) and the inline side-chain records of older files
    (`isSidechain`, `agentId`), attached to the Task or Agent call that started it, a workflow's agents to its Workflow
    call.
- **Context:** Claude Code writes every attempt into the file and marks no branch as the current one; older versions
  wrote a sub-agent's records inline, newer ones into files of their own.
- **Reasoning:**
  - Reading only the latest branch would lose what a rewind replaced, which a view may show; marking it lets each
    consumer choose (ACP replays the latest branch only, as the adapter does).
  - Treating side chains as prompts made a sub-agent's task a prompt of the user.
- **Consequences:** the workbench's activity keeps sub-agent content out of the main turns, and an older file with
  inline side chains gives a different activity than before (the sub-agent's prompt is no turn). The activity's Turns
  view marks the turns, texts and tool calls that are not on the latest branch, found over the records the activity
  has read, and the Agent, Task or Workflow call shows its sub-agents' content.
- **In the code:** `GtLSessionEntries>>#isOnLatestBranch:`, `GtLSessionEntries>>#subagentEntriesOfCall:`,
  `GtLClaudeCodeDecoder`, `GtLAgentActivity>>#latestBranchTextOf:`, `GtLTranscript>>#objectsOffTheLatestBranch`,
  `GtLAgentToolCall>>#subagentEntries`, `GtLAgentToolCall>>#startsSubagents`.
- **Examples:** `GtLSessionReadingExamples>>#rewoundBranchIsLeft`,
  `GtLSessionReadingExamples>>#compactionLinksTheBranchOverItsLogicalParent`,
  `GtLSessionReadingExamples>>#sidecarSubagentIsReadWithItsCall`,
  `GtLTranscriptExamples>>#sideChainIsSubagentContentNeverAPrompt`,
  `GtLTranscriptExamples>>#aRewoundTurnIsMarkedOffTheLatestBranch`,
  `GtLTranscriptExamples>>#parallelToolCallsLeaveNothingOffTheLatestBranch`,
  `GtLTranscriptExamples>>#aRewindIsMarkedOnceTheActivityHasReadIt`,
  `GtLTranscriptExamples>>#aPastedImageIsNotKeptForTheBranches`,
  `GtLTranscriptExamples>>#anAgentCallShowsWhatItsSubagentDid`.
- **Sources of the reasoning:** the user's rulings on branches and on inline sub-agent records; Claude Code's own
  rules for its latest branch, followed by the layer; synthetic transcripts with rewinds, retries, compactions,
  parallel tool calls, side chains and sidecar files.

### DEC-77 Listing and viewing stored sessions never build an ACP session (2026-12-20)

- **When:** 2026-12-20.
- **From:** the user, while the reading layer was designed (a plain view from disk for the Spotter and the stored
  sessions; an action starts or continues the ACP session).
- **Decision:** gt4llm's stores list stored sessions and a stored session shows plain views of its file (its entries,
  titles, records, details) without starting an agent or building an ACP session. Continue, an action of the stored
  session and of the store's Sessions view, starts the adapter in a process of its own and resumes the session when
  the adapter can (else, for Claude Code only, loads it by replay); Load stays beside it. The Spotter's selection
  opens the plain view.
- **Context:** opening a stored session from the Spotter loaded it into ACP at once, which started an adapter and
  replayed the session for a look.
- **Reasoning:** a look must cost a file read; an adapter is started only when the user asks to go on with the
  session.
- **Consequences:** it amends no workbench decision: it is about gt4llm's views. The workbench's own Spotter over the
  conversations to continue (DEC-49) is unchanged.
- **In the code:** `GtLFileStoredSession>>#gtEntriesFor:`, `GtLStoredSession>>#gtContinueFor:`,
  `GtLStoredSession>>#continueFrom:`, `GtLConversationOverview>>#openStoredSession:from:`.
- **Examples:** `GtLACPStoredSessionSearchExamples>>#worldStoredSessionSearchOpensThePlainView`,
  `GtLACPStoredSessionExamples>>#continueActionResumesTheSessionBuiltFromTheFile`.
- **Sources of the reasoning:** the user's ruling on the stored sessions' views; the cost of the earlier Spotter
  selection, which started an adapter and replayed the session; the search examples, which check that a selection
  builds no ACP session and that Continue goes through the registry.

### DEC-78 The installation changes at the swap; one operation protocol; an atomic folder step (2026-12-21)

- **When:** 2026-12-21.
- **From:** three rulings on a review of the operations' second pass (the Refresh's typed actions, repairs read back
  by another workbench object, the Create's folder step).
- **Decision:**
  - A work session's installation changes only at the swap. Refresh image and Update image keep the new installation
    for the steps of their own operation (`GtLWorkSession>>#installationIn:`) until the swap commits it; nothing else
    sees `image.new` before.
  - The operations a work session lists, a core Undo among them, answer one protocol, defined once in the core:
    `requestedBy`, `label`, `startedAt`, `kindKey`, `state`, `summary`. A kind the registry does not know takes its
    plan's label, so a live and a read-back Undo read the same.
  - The folder step is atomic: the folder is made under its name in the root's `creating/` folder, gets its ports
    and `session.json` there and is then renamed into `sessions/`. The work session holds the folder in `creating/`
    until that rename succeeded: a folder of its name made meanwhile in `sessions/` fails the rename and Create
    ("exists already"), and is never removed. The undo of the folder step and the next activation remove only a
    folder left in `creating/`.
  - With them: the carry of the session's own work writes a file named by its operation (`carried-<operation id>.ombu`),
    so no carry takes a name an earlier one had, and skips the changes an earlier carried file holds already (a Refresh
    keeps the installation's Epicea stores). Its undo (`session.forgetCarriedWork`) forgets only that file and its
    record, and removes the replay step only when `changes/sent.json` then records no file, decided when the undo runs.
    The Undo of a Refresh or Update is refused once a later one swapped in a newer image. The step that begins
    `image.new` has an undo that removes it (`session.removeImageNew`), so the Undo of a Refresh cut before its swap
    leaves no `image.new`; Retry is a plain operation only when nothing of the last Create is left to repair, else it is
    refused with the repair rule's reason; a repair forgets only the image process it stopped; what the check of a step
    hands to its perform stays on that step run.
- **Context:** a Refresh cut before its swap and read back after a restart started the image of `image.new`, since
  the installation was set when the provisioning began and only an end action put it back. A cut Refresh had no
  undo for its carried work. The Operations view of a work session failed on a live Undo, whose label differed from
  the read-back one. A cut between the exclusive mkdir and the write of `session.json` left a session folder
  without its descriptor and without a row.
- **Reasoning:** what a restart reads must be what the journal says happened: an end action that may never run cannot
  be the only thing that restores a fact. One protocol in one place keeps every view and tool working for every
  operation a target lists, rather than selector by selector. A rename is the only atomic step a file system gives;
  a temporary folder outside `sessions/` is never scanned.
- **Consequences:** amends the folder step of DEC-25 and the Refresh's provisioning (PLAN section 4.5). A cut Create
  whose folder never reached `sessions/` has no row to repair it from; the next activation removes its folder. An
  earlier Refresh or Update that was cut cannot be undone once a later one swapped: Accept as is ends it.
- **In the code:** `GtLWorkSession>>#installationIn:`, `#beginReplacingInstallationBy:in:`, `#commitReplacementBy:`,
  `GtLImageRefresh>>#discardUnlessSwapped`, `GtLCarryOwnWorkAction>>#compensationIn:`, `GtLForgetCarriedWorkAction`,
  `GtLCarriedWork class>>#fileNameOf:`, `GtLCarriedWork>>#entriesToCarry`, `GtLWorkSessionTarget>>#refusalToUndo:`,
  `GtLTarget>>#refusalToUndo:`, `GtLRemoveImageNewAction`, `GtLWorkSession>>#writeDescriptorIn:thenMoveTo:`,
  `GtLOperation>>#requestedBy`, `GtLWorkSessionOperation>>#label`, `GtLWorkSession>>#createFolderIn:`,
  `GtLWorkbench>>#sweepCreatingFolders`, `GtLTarget>>#plan:repairsTheLastOperationOfKind:`,
  `GtLWorkSessionTarget>>#stoppedTheImage:`, `GtLOperationStep>>#checkMemo`.
- **Examples:** `GtLWorkbenchBridgeExamples>>#aRefreshCutAtItsSwapLeavesTheSessionOnItsImageAfterARestart`,
  `GtLWorkbenchBridgeExamples>>#aRefreshCutAtItsSwapIsUndoneByTheNextWorkbenchImage`,
  `GtLWorkbenchBridgeExamples>>#aLiveUndoIsListedLikeTheOperationsOfItsWorkSession`,
  `GtLWorkbenchBridgeExamples>>#aCreateCutInItsFolderStepLeavesNoSessionFolderWithoutItsDescriptor`,
  `GtLWorkbenchBridgeExamples>>#aRetryIsRefusedWhileTheCreateStillRunsInAnotherImage`,
  `GtLWorkbenchBridgeExamples>>#anImageThatEndsWhileARepairThatDoesNotStopItRunsIsACrash`,
  `GtLWorkbenchRenderedConfigurationExamples>>#aCheckNowWhileAStartRunsLeavesTheRenderOfItsStep`,
  `GtLWorkbenchBridgeExamples>>#anUndoOfARefreshIsRefusedOnceALaterRefreshSwappedInItsImage`,
  `GtLWorkbenchBridgeExamples>>#anUndoOfACutRefreshKeepsTheReplayOfALaterCutRefresh`,
  `GtLWorkbenchBridgeExamples>>#anUndoOfARefreshCutAtItsSwapRemovesImageNew`,
  `GtLWorkbenchBridgeExamples>>#aSessionFolderMadeMeanwhileFailsCreateAndIsKept`,
  `GtLWorkbenchBridgeExamples>>#aFolderStepThatFailsAfterMakingItsFolderRemovesIt`,
  `GtLWorkbenchLifecycleExamples>>#updateAfterRefreshDoesNotCarryTheSameWorkTwice`.
- **Sources of the reasoning:** the review's probes (a Refresh cut at its swap and read back, the Operations view
  with a live Undo, a cut inside the folder step); the revert checks, each of which fails its example.

### DEC-79 No compatibility names before the first release (2026-12-23)

- **When:** 2026-12-23.
- **From:** the user (no backward compatibility inside the workbench until its first release), on a review of the
  compatibility readers and forwarders that DEC-50, DEC-57 and DEC-59 kept.
- **Decision:**
  - The workbench keeps no alias, reader of an earlier name or forwarder of its own names until its first release.
    Removed:
    - the role `#agent` of `offeredChoicesOf:` (`#runMode` is the role), a request's `useAgentChoice:` and
      `agentChoice` with the keys `#claude` and `#claudeThroughAcp` (`useRunModeChoice:` takes `#terminal`, `#acp`);
    - the argument `withGtWindow` of the MCP tool `launchWorkSession` (`window` takes `gtWindow`, `windowLater`,
      `headless`);
    - the names `agentFolder` and `plain` for Claude Code's None, and `agentFolder` for Codex's `codexHome`, in
      `useClaudeSetupChoice:`, `useCodexSetupChoice:`, the settings `claudeSignInTypes` and `codexSignInTypes`, and the
      setup records (`setupTypeAliases`, `otherSetupTypeNames`, `offerSettingName`, `currentSetupTypeNameOf:`,
      `currentSetupTypeNamesOf:`, the setups' `jsonTypeAliases`);
    - the deprecated forwarders `GtLWorkSession>>#lastResponse` and `#openWorld`, a request's `settings` and
      `claudeConfigDirectory:`, `GtLWorkbench>>#defaultClaudeConfigDirectory`, `GtLClaudeSetup>>#configDirectory`,
      `GtLWorkbenchSettings>>#signInTypesOf:`, `GtLWorkbenchActivation class>>#gateOf:` and
      `GtLLaunchWorkSessionTool>>#withGtWindowDescription`.
  - `settings.json` names the offered setup types by their form choice (`none`, `bedrock`; `plain`, `codexHome`). It is
    format 3: the step from format 2 renames `agentFolder` and `plain` of `claudeSignInTypes` to `none` and
    `agentFolder` of `codexSignInTypes` to `codexHome`, each type once.
  - The record type of None stays `agentFolder`: it is a type in `session.json`, not a name a user types, and renaming
    it would change the format of `session.json` and the configuration digest of every None record.
  - The generic mechanism of `GtLTypedRecord class>>#jsonTypeAliases` stays (DEC-14); the workbench's setups no longer
    use it.
- **Context:** nothing is released. The names were kept so that scripts, pages and files written before kept working,
  and the pages had to explain each one ("older name").
- **Reasoning:**
  - Each alias was code, examples and text that a new user meets without having anything of the earlier names.
  - The step of `settings.json` is kept because a root's settings list None as `agentFolder`: without the step that
    name would be kept and ignored, and the offer would lose None. The formats exist for this, and the step is data.
  - A step for setup records of type `plain` was rejected: a record of a type the workbench does not know already reads
    as an unresolved record that says why, and the type was removed before the rename of DEC-74 made every work
    session be created again.
- **Consequences:**
  - A script that uses a removed name is refused with a reason that names the current ones ("no Claude settings type
    is offered as plain: choose one of none, bedrock", "no choice role #agent: one of #agentKind, #runMode, …"); a
    removed selector is not understood.
  - A setup record of type `plain`, or a Codex one of type `agentFolder`, is unresolved.
  - A workbench image with earlier code that reads a `settings.json` of format 3 keeps `none` as a name it does not know.
  - DEC-50, DEC-57 and DEC-59 no longer keep their compatibility names.
- **In the code:** `GtLWorkbenchSettings class>>#jsonFormat`, `GtLSetupTypesSettingType>>#jsonOf:`,
  `GtLSetupTypesSettingType>>#namesOf:`, `GtLWorkbenchSettings>>#setupTypesOf:`,
  `GtLWorkSessionRequest>>#offeredChoicesOf:`, `GtLWorkSessionRequest>>#useClaudeSetupChoice:`,
  `GtLWorkSessionRequest>>#useCodexSetupChoice:`, `GtLLaunchWorkSessionTool>>#settingsEdits`,
  `GtLWorkbenchJsonFormatExamples>>#settingsOfFormatTwoNameTheOfferedSetupTypesByTheirChoice`,
  `GtLWorkbenchClaudeFolderExamples>>#noneIsTheChoiceNameOfTheOfferAndOfSettingsJson`,
  `GtLWorkSessionAgentKindExamples>>#runModeEditsAreNamedAfterTheRunMode`.

### DEC-80 The examples of each package are in its examples package (2026-12-25)

- **When:** 2026-12-25.
- **From:** the user (examples go in a package `Gt4Llm-Operations-Examples`, not in `Gt4Llm-Operations` with a tag
  `Examples`; the same for gt4llm's `Gt4Llm-AgentSessions`).
- **Decision:**
  - Every package of the baseline but the example client's has an examples package named after it, `<package>-Examples`:
    `Gt4Llm-Host-Examples`, `Gt4Llm-Operations-Examples`, `Gt4Llm-Operations-Beacon-Examples`,
    `Gt4Llm-Operations-Images-Examples`, `Gt4Llm-Workbench-AgentImage-Examples`, `Gt4Llm-Workbench-Examples` and
    `Gt4Llm-Workbench-Requirements-Examples`; gt4llm's `Gt4Llm-AgentSessions` has `Gt4Llm-AgentSessions-Examples`.
  - An examples package holds the example classes of its package and what only they use: fakes, fixtures, example
    actions, planners and signals, client-shaped examples and example-only choices (`GtLScriptAgentKind`,
    `GtLTimestampNamingPolicy`, `GtLExampleClientMcpDelivery`, the schedulers `GtLSynchronousScheduler` and
    `GtLSteppedScheduler`, `GtLFakePackageExporter`), and, as extension methods, the methods of production classes
    that only examples send (`GtLWorkbenchActivation class>>#useEnablement:during:`, `GtLWorkbenchEnablement`'s
    `defaultWorkbench:`, `codeLayout:`, `environmentVariables:`, `pretendANewSession`,
    `activation:sessionManager:homes:` and `setActivation:sessionManager:homes:`, `GtLWorkbenchToolsService>>#server:`,
    `GtLAcpSessionDriver>>#inheritedEnvironment:`, `GtLRequirementCatalog class>>#namespace:fromString:` and others).
    Its tags are the topics of its package, one per class by what it exercises (Host's `Files`, `Formats`, `Host`), and
    `Support` for the classes without examples.
  - The example client's writer of the agent configuration, `GtLExampleImageConfigurationWriter`, is image-side: it is
    in `Gt4Llm-Workbench-ExampleClient` with the example client's startup step, so a spec that names it brings that
    package into the agent image as it does for the step.
  - The baseline lists each examples package after the packages, requiring its package and the examples packages it
    uses, so each loads with only its requirements (the agent-image package's requires the examples of Host and
    Operations); the group `Examples` holds them, `default` adds it, `Core` stays without examples. In gt4llm,
    `Gt4Llm-AgentSessions-Examples` requires `Gt4Llm-AgentSessions`, and `Gt4Llm-ACP` requires it too, since its
    examples (in its tag `Examples`) build on the fixtures.
- **Context:** the examples, fakes and fixtures were in the tag `Examples` of each package, so `Core` loaded every
  example and fake into a workbench image, and an agent image loaded the agent-image package's.
- **Reasoning:**
  - The split follows upstream `Gt4LlmCore-Examples`, whose tags mirror the topics of `Gt4LlmCore`.
  - A class stays in its production package when production code names it in code or a client uses it, even if only
    examples do in this repository (the block strategies `GtLBlockImageSource`, `GtLBlockPreCopyHook` and
    `GtLBlockStartupAction`). A method stays when production code sends it to its class; one that only examples send
    moves, even when production sends the same selector to another class (`GtLWorkbenchEnablement>>#environmentVariables:`,
    which forwards to its activation's; `GtLWorkbenchToolsService>>#server:`, whose selector gt4llm's MCP servers send
    to others).
  - Moving the example client's writer to an examples package would make it a strategy that agent images do not load
    (a problem of the spec, request-9.1); the example client package is where client-shaped image-side code goes.
- **Consequences:**
  - A workbench image loaded with `Core` has no example and no fake. Agent images load no example.
  - The examples packages form no cycle. No other package names one of their classes in code, in a block too, or
    sends a selector that only they implement (`GtLWorkbenchRepositoryExamples>>#examplesAreInTheirOwnPackages`), and the generic packages' examples need only
    the generic packages below them (`GtLAgentImagePackageExamples>>#agentImagePackagesNeedNoOtherWorkbenchPackage`).
  - `GtLWorkbenchPackages packageNames`, the workbench's packages, includes the examples packages, so the code policy,
    the requirement coverage and the export cover them.
  - Only the example loggers of Operations-Beacon subclass `SignalLogger`, and they are in Operations-Beacon-Examples,
    so the startup script does not need it (`GtLWorkbenchPackages class>>#optionalAgentImagePackages`).
  - Loaded over a version with the tags, in one `MCMultiPackageLoader` or atomically by Metacello, every class keeps its
    identity and moves to its examples package.
- **In the code:** `BaselineOfGt4LlmWorkbench>>#baseline:`, `BaselineOfGt4Llm2>>#baseline:`,
  `GtLWorkbenchPackages class>>#optionalAgentImagePackages`,
  `GtLWorkbenchRepositoryExamples>>#examplesAreInTheirOwnPackages`,
  `GtLWorkbenchRepositoryExamples>>#workbenchBaselineListsOnlyItsOwnPackages`,
  `GtLAgentImagePackageExamples>>#gapsOfTheGenericPackages`,
  `GtLWorkbenchAgentImageConfigurationExamples>>#freshImageBootstrapsTheWriterPackage`.
