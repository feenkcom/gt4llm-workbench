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
| [DEC-01](#dec-01-one-manager-per-root-held-by-a-lease) | One manager per root, held by a lease |
| [DEC-02](#dec-02-each-work-session-has-its-own-gt-image-and-folder) | Each work session has its own GT image and folder |
| [DEC-03](#dec-03-pharolink-is-the-control-channel) | PharoLink is the control channel |
| [DEC-04](#dec-04-one-mcp-server-per-session-image-mcp-servers-as-objects) | One MCP server per session image; MCP servers as objects |
| [DEC-05](#dec-05-the-transcript-is-the-source-of-activity) | The transcript is the source of activity |
| [DEC-06](#dec-06-hooks-drop-records-into-a-registry-folder) | Hooks drop records into a registry folder |
| [DEC-07](#dec-07-the-manager-image-is-never-saved-state-lives-in-files) | The manager image is never saved; state lives in files |
| [DEC-08](#dec-08-every-change-is-an-operation-of-a-registered-kind-the-plan-shown-is-the-plan-run) | Every change is an operation; the plan shown is the plan run |
| [DEC-09](#dec-09-only-the-monitor-probes-everything-else-reads-cached-facts) | Only the monitor probes |
| [DEC-10](#dec-10-a-spec-snapshot-profiles-only-pre-fill-a-request) | A spec snapshot; profiles only pre-fill a request |
| [DEC-11](#dec-11-session-images-carry-a-self-contained-session-package) | A self-contained session package |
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
| [DEC-24](#dec-24-the-agent-folder-is-written-by-the-manager-or-by-the-session-image) | The manager or the session image writes the agent folder |
| [DEC-25](#dec-25-folders-are-named-by-time-not-by-title) | Folders are named by time |
| [DEC-27](#dec-27-the-platform-is-a-seam-posix-only) | The platform seam, POSIX only |
| [DEC-28](#dec-28-code-sync-never-downgrades-a-session-image) | Code sync never downgrades |
| [DEC-29](#dec-29-no-claude-and-no-images-on-ci-fakes-of-the-outside-world) | No Claude and no images on CI |
| [DEC-30](#dec-30-one-window-choice-of-three-values) | One window choice of three values |
| [DEC-31](#dec-31-permissions-and-questions-can-be-answered-from-the-workbench) | Answer permissions from the workbench |
| [DEC-32](#dec-32-terminal-and-acp-are-both-launch-modes-of-one-api) | Terminal and ACP are both launch modes |
| [DEC-33](#dec-33-the-agent-is-not-hard-coded) | The agent is not hard-coded |
| [DEC-34](#dec-34-secrets-are-never-written-home-is-never-inherited) | Secrets are never written; HOME is never inherited |
| [DEC-35](#dec-35-the-image-and-the-manager-share-a-versioned-contract) | A versioned image contract |
| [DEC-36](#dec-36-destructive-actions-rename-to-trash-first-and-refuse-to-lose-work) | Destructive actions go through trash and refuse lost work |
| [DEC-37](#dec-37-work-sessions-keep-running-when-the-manager-quits) | Work sessions keep running when the manager quits |
| [DEC-38](#dec-38-manager-tools-read-cached-facts-and-never-lose-work) | Manager tools read cached facts and never lose work |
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

---

### DEC-01 One manager per root, held by a lease

- **When:** 2026-12-02/03.
- **From:** the user.
- **Decision:**
  - Only the holder of `<root>/manager.lock` writes under the root.
  - The holder is a random id plus the VM session id. It renews the lease once per monitor period in a process of its
    own, and a stale lease is taken over by a rename after a second read.
  - A second manager does not activate. It shows why it is read-only.
- **Context:** two managers on one root lost conversations, because each wrote the descriptors. A copy of the manager
  image would also renew a lease it did not own.
- **Reasoning:**
  - A read-only second-manager mode was rejected by the user.
  - A lease by pid only was rejected, because a copied image keeps the same objects. Adding the VM session id tells the
    copy apart.
  - Exclusive creation (link(2)) and take-over by rename avoid read-compare-write races.
- **Consequences:**
  - The workbench has one activation gate.
  - Every write checks `allowsWriting`.
  - Disabling the workbench withdraws its lease (DEC-43): a withdrawn lease is never acquired and allows no writing, so
    every check of this rule also refuses for a disabled workbench.
  - Concurrent writers inside one manager merge descriptors by key (`GtLPersistedMerge`).
  - Categories, settings and journals are written only by the holder.
- **In the code:** `GtLWorkbenchLease`, `GtLOwnedLock`, `GtLWorkbench>>activate`, `GtLWorkbench>>readOnlyReason`,
  `GtLPersistedMerge`.

### DEC-02 Each work session has its own GT image and folder

- **When:** 2026-12-01.
- **From:** the user (several agent sessions, each connected to its own GT image).
- **Decision:**
  - A work session is a folder `sessions/<name>/`, which is its identity.
  - The folder holds the descriptor, the installation (or a reference to one used in place) and the logs.
  - The image is a separate GT process, started by the manager.
- **Context:** parallel tasks need parallel live images. The agent of each must change its own image without disturbing
  the others or the manager.
- **Reasoning:**
  - Several sessions in one image would share one process scheduler and one class namespace, and one crash would end
    them all.
  - Folders as identity make a copied or renamed folder its own row. They make the state readable without the manager.
- **Consequences:**
  - Each session costs 0.2–1.7 GB of disk and one VM's memory (`maxRunningImages`).
  - Two questions must be kept apart: "may I spawn on this installation?" and "which VM is mine?".
  - Destructive steps check fresh state.
- **In the code:** `GtLWorkSession`, `GtLWorkSessionCatalog`, `GtLImageController`, `GtLImageInstallation`,
  `GtLInstallationLock`, `GtLImageCapacity`.

### DEC-03 PharoLink is the control channel

- **When:** 2026-12-01.
- **From:** the user (PharoLink for the control channel too).
- **Decision:**
  - The manager evaluates Smalltalk in the session image through its PharoLink server, and sends only literals and
    clean block sources.
  - Each call has a timeout and runs in a protected process.
  - It answers a `GtLRemoteResult`: a value, an error or a timeout. After connecting, the channel verifies the image
    directory and the VM session id.
- **Context:**
  - The first real start opened post-mortem debuggers in the manager. `PharoLinkRemoteError` is a Notification, so
    `on: Error` misses it.
  - Session images can run older session packages.
- **Reasoning:**
  - PharoLink is what GT uses between images, and it gives remote objects for inspection (tool calls, playground).
  - An MCP channel was considered as a second kind and left as a seam (`GtLControlChannelKind`).
  - Only literals cross, so an older image never meets a manager class.
- **Consequences:**
  - A failure is a row problem, never a debugger.
  - Driver sources that may name classes an older package lacks look them up with `Smalltalk at:`.
  - Fakes answer the channel in examples.
- **In the code:** `GtLControlChannel`, `GtLPharoLinkControlChannel`, `GtLPharoLinkChannelKind`,
  `GtLChannelConnector`, `GtLRemoteResult`, `GtLStartPharoLinkStep`.

### DEC-04 One MCP server per session image; MCP servers as objects

- **When:** 2026-12-01; the servers as objects 2026-12-07/08.
- **From:** the user (the same MCP server by default, with an option to start another; explicit, extensible objects that
  model the MCP server configurations).
- **Decision:**
  - Every agent image starts gt4llm's MCP server as a startup step. Start MCP server adds another at runtime.
  - A run gets one image server, chosen at launch, plus the enabled non-image servers.
  - Servers are `GtLMcpServerConfiguration` objects:
    - session-image servers are derived from the spec's services and never stored;
    - HTTP and stdio servers can also be configured;
    - known servers are declared by a pragma.
  - Secrets appear only as `${NAME}` references.
- **Context:** the agent works in its image through MCP tools. Clients configure their own servers.
- **Reasoning:**
  - Offering every server at every launch, with no choice at launch, was rejected.
  - Giving session agents the manager server was rejected, because a session agent with manager tools could stop other
    sessions.
  - Literal secrets in files were rejected.
- **Consequences:**
  - A per-run MCP file.
  - Ports are reported back by the image.
  - The MCP servers section of the form.
  - `GtLImageToolCall` can link transcript tool calls to the image's executed calls.
- **In the code:** `GtLStartMcpServerStep`, `GtLSessionMcpServer`, `GtLGuardedHttpServer`,
  `GtLMcpServerConfiguration`, `GtLSessionImageMcpServer`, `GtLHttpMcpServer`, `GtLStdioMcpServer`,
  `GtLServiceChangeStepBuilder`.

### DEC-05 The transcript is the source of activity

- **When:** 2026-12-02/03, refined 2026-12-07/08.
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
- **In the code:** `GtLClaudeTranscriptReader`, `GtLAgentActivity`, `GtLAgentTurn`, `GtLAgentToolCall`,
  `GtLContextUsage`, `GtLWorkbenchMonitor`.

### DEC-06 Hooks drop records into a registry folder

- **When:** 2026-12-02/03.
- **From:** the user, who said hooks are installed by default. The mechanism is from the design.
- **Decision:**
  - The agent kind's required hooks (SessionStart, UserPromptSubmit, Stop, Notification, SessionEnd) are list elements
    of the agent folder's Claude settings.
  - Each writes its input atomically to `<root>/registry/<launchId>.<event>.<epoch>-<pid>.json`.
  - Only the lease holder's monitor consumes them.
- **Context:** the workbench must know when an agent started, works, waits for the user or for a permission, and
  ended, without a connection to the agent.
- **Reasoning:**
  - A file drop needs nothing running on the manager side, survives a manager restart, and works for Terminal and ACP
    alike (the adapter loads the project settings).
  - A socket or HTTP callback would need the manager up and a port.
  - Polling the transcript alone cannot tell "needs permission".
  - Records are keyed by launch id, which is fixed per process: one run is one process.
- **Consequences:**
  - An ACP run uses its own adapter process.
  - Hook records are a lenient part of the image contract.
  - A record of a busy session waits for the next tick.
  - Hook elements are owned element by element (DEC-21).
- **In the code:** `GtLClaudeCodeAgentKind>>hookEntriesForRegistry:shell:`, `GtLClaudeCodeAgentKind>>eventKindOfHookNamed:data:`,
  `GtLShellDialect`, `GtLAgentEvent`, `GtLImageContract class>>hookRecordFormat`.

### DEC-07 The manager image is never saved; state lives in files

- **When:** 2026-12-01/03.
- **From:** the user (the current image is not saved, since things can be running in it).
- **Decision:**
  - Everything the manager needs after a restart is a file under the root or the session folders: descriptors,
    journals, categories, settings, the lease.
  - At start the manager resets what a snapshot brought back, scans, sweeps the trash and adopts running images.
- **Context:**
  - A saved image restores forked processes and class-side caches.
  - A copied manager image once renewed the lease on the user's root.
  - Saved worlds keep old UI objects.
- **Reasoning:**
  - Persisting in the image would lose state at every crash and tie it to one image.
  - Files can be read by another manager, a person, or an agent.
- **Consequences:**
  - In an image where the workbench is enabled, `GtLWorkbenchEnablement>>#resetAfterImageStart` runs at every start.
  - Home cards rebind on `GtLWorkbenchActivated`, and the activation at start rebuilds the homes.
  - Whether the workbench is enabled is the one state that is saved with the image (DEC-43). Since DEC-61 the
    folder chosen for the workbench is saved with it too.
  - The journal rebuilds operations for the views.
- **In the code:** `GtLWorkbenchEnablement>>#resetAfterImageStart`, `GtLWorkbenchActivated`,
  `GtLWorkSessionJournal`.

### DEC-08 Every change is an operation of a registered kind; the plan shown is the plan run

- **When:** 2026-12-02/07.
- **From:** the design, with the user's UI requests: plans previewed like refactorings, icons that say what a click
  does, a short refusal reason, inspectable actions.
- **Decision:**
  - Every lifecycle change is a `GtLWorkSessionOperation` of a kind in `GtLOperationRegistry`.
  - Kinds are pragma methods. Each has a gate made of states and conditions.
  - A queue admits one mutating operation per session: busy, then lease, then gate, then capacity.
  - A plan builds the steps once, with guards, a commit point and intents.
  - The plan a menu shows is the operation that runs, and a stale plan is refused.
  - A plan that loses work needs a person. Entry points without a person refuse it and say what would be lost.
  - Each step keeps a trace, and each session keeps a journal.
- **Context:** moldable development. The user should see and inspect what will happen, while it happens and
  afterwards.
- **Reasoning:**
  - Ad-hoc methods per action would spread gates and UI over many places.
  - One registry makes the toolbar, the menus, the Gates view (now the Actions view) and the MCP tools agree.
  - Rebuilding the plan at Run could run something other than what was shown.
- **Consequences:**
  - Clients add kinds by pragma.
  - Every refusal has a reason.
  - Operations own the processes they spawn, so a failure leaves no VM behind.
- **In the code:** `GtLOperationKind`, `GtLOperationRegistry`, `GtLOperationCondition`, `GtLOperationQueue`,
  `GtLOperationStepBuilder` and its subclasses, `GtLOperationStep`, `GtLStepRecord`, `GtLWorkSessionAction`,
  `GtLWorkSessionJournal`.

### DEC-09 Only the monitor probes; everything else reads cached facts

- **When:** 2026-12-02/03.
- **From:** the design.
- **Decision:**
  - One background worker per workbench probes ports, status files, identities, channels and pulses. It consumes hook
    records and reads transcripts, each probe in its own protected process at a background priority.
  - Views, gates and manager tools read only the immutable `GtLWorkSessionFacts` it cached.
  - Destructive steps check fresh state themselves.
- **Context:** probes can hang (a busy image, a dead port). The UI runs at priority 40 and MCP requests at 24.
- **Reasoning:** probing from views or tool requests would freeze the UI or the manager agent's calls. Several probing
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

### DEC-11 Session images carry a self-contained session package

- **When:** 2026-12-01; the agent-folder core moved on 2026-12-11.
- **From:** the user (a session package and a manager package). The move is from the design.
- **Decision:**
  - `Gt4Llm-Workbench-Session` holds everything that runs in a session image, and uses nothing of the manager package.
    That covers the descriptor, strategies, formats, startup run, agent-folder core, ACP driver, the replay of the
    session's own Epicea work and platform.
  - Methods that need a work session are manager extensions.
- **Context:** session images can be older GT releases (v1.1.721). They may run an older session package, or keep
  their own code.
- **Reasoning:**
  - One package for both sides would load UI and manager code into every image.
  - The agent-folder core lives where both writers can use it, so the manager and the image write with the same rules.
- **Consequences:**
  - The guard example `sessionPackageNeedsNoMethodOfTheManagerPackage`.
  - Session-side code must run on v1.1.721.
  - The bootstrap loads both packages with one `MCMultiPackageLoader`, because classes moved between them.
- **In the code:** `GtLStartupRun`, `GtLAgentFolder`, `GtLAcpSessionDriver`, `GtLStartupScript`,
  `GtLBootstrapExport`.

### DEC-12 Every durable JSON file has its own format and migrations

- **When:** 2026-12-10; `compatibleFormat` came on 2026-12-11.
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
    behaviour, for example a code sync key that protects against a downgrade.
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
- **Context:** nothing was released. The older formats existed only on the user's machine. The user moved
  `~/gt/workbench` aside and deleted the older manager images, so a first release can start clean.
- **Reasoning:** keeping pre-release migrations would carry dead code and examples into the first release, and would
  make the format numbers meaningless to new users.
- **Consequences:**
  - A manager from before the reset cannot read a root written now. Going back needs the backups.
  - Some format paths are reached by no example until a format gets its first step.
  - An existing agent folder whose manifest cannot be written is refused.
- **In the code:** every `jsonFormat` method (`version: 1 migrations: #()`), `GtLStartupRun class>>codeVersion`.

### DEC-14 Persisted strategies carry stable types, never class names

- **When:** 2026-12-10.
- **From:** the user (no class names hard-coded in files). The type design followed.
- **Decision:**
  - A strategy record is `{"type": …, parameters}`.
  - Types are per role (image source, agent kind, launch mode, code sync…), declared by each class (`jsonType`).
    Renames go through aliases.
  - A role with a single class writes no type.
  - A record can carry its own `typeVersion`.
  - Client types use a `vendor.name` namespace.
  - A record no class reads stays verbatim as a `GtLUnresolvedStrategy`.
- **Context:** `"class": "GtLServiceSpec"` in files meant that any rename broke every older descriptor.
- **Reasoning:**
  - Global type names were rejected: they are longer, and they cannot check that a record fits its slot.
  - Deriving the type from the class name would only move the problem.
  - Keeping unknown records verbatim means a newer or client record survives a round trip.
- **Consequences:**
  - Every new persisted class declares its type, which a guard example checks.
  - The Strategy types view.
  - A client subclass without a type keeps its class name and reads back only while loaded.
- **In the code:** `GtLWorkbenchStrategy`, `GtLStrategyTypes`, `GtLUnresolvedStrategy`.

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
  - The manager tools' port is never given to a session.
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
  - A manager restart re-reserves the ports of live images.
  - Conflict is a state, fixed by Reallocate ports.
  - The Ports view shows shared claims.
- **In the code:** `GtLPortAllocator`, `GtLPortClaim`, `GtLPortPlan`, `GtLStartupRun>>candidatePortsFor:`,
  `GtLSessionImageEnvironment`.

### DEC-17 Claude setups are strategies: Bedrock, None

- **When:** 2026-12-07/08; the folder setup 2026-12-11; plain removed 2026-12-15.
- **Status:** which setups the form offers, and the default, are DEC-51; the Claude folder as one explicit choice of
  every setup is DEC-57. The record type of None is still `agentFolder`, and records of the removed plain setup read as
  None.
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
  - The folder setup exists so that no manager key wins over a folder someone else writes.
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
- **From:** the user (the manager is started from the Dock, so there are no Bedrock variables to inherit; an explicit
  way to configure the settings in the Claude folder, `~/.claude` preferred for Bedrock; defaults so that a session
  starts at once).
- **Decision:**
  - `GtLBedrockClaudeSetup` writes `CLAUDE_CODE_USE_BEDROCK`, the AWS profile and region, the model id per family and
    `awsAuthRefresh` as owned keys of `.claude/settings.local.json`.
  - A missing value comes, in order, from the workbench's Bedrock settings, then `~/.aws/config`
    (`GtLAwsConfiguration`: the only profile, else the first SSO one, else default), then the model ids of the
    region. (Until DEC-57 the user settings of the Claude folder came second.)
  - The Claude folder is `~/.claude` unless one is chosen (DEC-57).
- **Context:** sessions inherited Bedrock from a terminal-started manager. A Dock-started manager has none of those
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
- **Status:** holds for Claude Code. Codex has one delivery, its folder's `.codex/config.toml` or the ACP request
  (`GtLCodexMcpDelivery`, DEC-52), the choice `#codexConfig` in both launch modes. A server a delivery cannot carry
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
  - Through ACP there is no strict, so the form offers one choice there.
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
  - The workbench writes structured files (`.claude/settings*.json`, `.mcp.json`) key by key, and list keys element by
    element. Whole files are recorded with their digest.
  - Each writer has its own record:
    - the folder's configuration;
    - manager groups;
    - one `GtLImageAgentFolderRecord` per session and image writer.
  - A key or file the user changed, or the folder sets itself, is kept.
  - Every write starts from the manifest on disk, and a stale save is refused.
- **Context:** agent folders are shared between sessions, edited by users, and written by the manager, the session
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
  `GtLClaudeSettingsFile`, `GtLClaudeSettingsListEntry`, `GtLAgentFolderRefresh`.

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
  `GtLConversationImportStepBuilder`, `GtLClaudeCodeAgentKind>>importConversation:into:`,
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

### DEC-24 The agent folder is written by the manager or by the session image

- **When:** 2026-12-11.
- **From:** the user (both are needed: the manager prepares the folder, or the started image does, the second as an
  option; the recommended design was taken).
- **Decision:**
  - `GtLAgentConfigurationSource` says who writes the workbench's own configuration:
    - the manager, at Create and Refresh configuration (the default);
    - the session image, at every start, through `GtLWriteAgentConfigurationStep` with the built-in
      `GtLWorkbenchAgentConfigurationWriter`.
  - Both go through one code path.
  - The choice is not persisted. It is derived from the startup steps.
  - Client writers add contributions in the image.
- **Context:**
  - A GT release that ships the workbench should write a configuration that matches its own code.
  - A client renders its whole Claude folder from inside its image.
- **Reasoning:**
  - A second, smaller writer in the session package would drift.
  - The manager computing the image's entries would need the image's code.
  - A persisted key next to the steps would be two sources of truth.
- **Consequences:**
  - Both writers give byte-identical folders, checked live.
  - The image needs workbench code for the image source.
  - Mixed writers and duplicate writer types are refused.
  - Refresh asks a running image through the channel.
- **In the code:** `GtLAgentConfigurationSource`, `GtLManagerAgentConfigurationSource`,
  `GtLSessionImageAgentConfigurationSource`, `GtLWriteAgentConfigurationStep`, `GtLImageAgentConfigurationWriter`,
  `GtLRenderedFolderConfigurationWriter`, `GtLAgentConfigurationPlan`, `GtLWorkSessionSpec>>agentConfigurationSource`.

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

### DEC-27 The platform is a seam, POSIX only

- **When:** 2026-12-11.
- **From:** the design. The user asked early for a separate prompt to make the setup work on Windows.
- **Decision:**
  - `GtLPlatform` answers process ids and start times, the startup script's pid expression, the shell dialect, the
    default terminal, the account's home, GT download names and Claude's trust keys.
  - `GtLPosixPlatform` with `GtLPosixShell` is the only real one.
  - A session image takes `GtLPlatform current`, which a client may set.
- **Context:** a client needs Windows, while the workbench targets macOS now.
- **Reasoning:**
  - Building Windows now would be untested.
  - Without a seam, the shell syntax would spread through the launch path.
  - A client-shaped second platform in the examples proves the launch path writes no POSIX script.
- **Consequences:** some POSIX calls remain off the launch path: the process runner, the monitor's `ps` and `du`, and
  the image sources' tools.
- **In the code:** `GtLPlatform`, `GtLPosixPlatform`, `GtLShellDialect`, `GtLPosixShell`, `GtLExampleOtherPlatform`,
  `GtLWorkbenchEnvironment>>platform:`.

### DEC-28 Code sync never downgrades a session image

- **When:** 2026-12-11.
- **From:** the user (no synchronization, or the workbench code sent from the current image, with not syncing as a
  typical future case; the recommendation taken). The design chose the defaults.
- **Decision:**
  - `GtLCodeSync` has three values: `push`, `pushWhenOlder` (the default) and `none`.
  - One load decision, plain code answering `#load`, `#keep` or `#refuse`, runs in `startup.st` before any workbench
    code. The manager evaluates the same rule for the form and for validation.
  - Images are compared by `GtLStartupRun class>>codeVersion`. The image's own code is never replaced by the same or
    a lower version.
  - A copy of the manager image pushes by default, so its unsaved changes reach the copy.
- **Context:** once GT ships the workbench, users keep one manager and download newer releases. Pushing the
  manager's older code would downgrade them.
- **Reasoning:**
  - `none` for releases, as first proposed, fails for an older release that cannot read what the manager writes.
  - A digest-only comparison cannot order versions.
  - An empty `firstReleaseWithWorkbench` must not mean "push".
- **Consequences:**
  - Keeping is per package, so client packages still load.
  - `none` is refused for an image known to have no workbench code.
  - Change workbench code for stopped sessions.
  - `GtLManagerGtBase` tells which releases carry no workbench code.
  - The texts say what the number is: "workbench code at code version 3", with an explanation in the image code's
    view and the form's tooltip. A bare "version 3" made users ask which version it was.
- **In the code:** `GtLCodeSync`, `GtLPushCodeSync`, `GtLPushWhenOlderCodeSync`, `GtLNoCodeSync`,
  `GtLSessionImageCode`, `GtLStartupScript`, `GtLCodeSyncChangeStepBuilder`.

### DEC-29 No Claude and no images on CI; fakes of the outside world

- **When:** from 2026-12-01, made explicit 2026-12-09.
- **From:** the user (model examples and scripter examples; testable in isolation, since CI has no Claude and should not
  start several images).
- **Decision:**
  - Every behaviour has an example at the user's level that runs the real code against `GtLWorkbenchEnvironment` fakes:
    a fake operating system, fake channels and ACP image, a fake clock and waiter, memory file systems, and a script
    agent.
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
- **In the code:** `GtLWorkbenchEnvironment`, `GtLFakeProcessRunner`, `GtLFakeAcpImage`, `GtLFakeChannelConnector`,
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
- **In the code:** `GtLWindowChoice`, `GtLImageWorldsStepBuilder`, `GtLAcpLaunchMode>>addOpenGtWindowStepsTo:for:`,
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
  - Allowing headless ACP only in modes that never ask was rejected as too restrictive, since the manager can always
    answer.
  - Every image the manager starts loads the session package, which can list the requests.
- **Consequences:** the manager agent has no MCP tool for this yet.
- **In the code:** `GtLPermissionsPage`, `GtLPendingPermission`, `GtLPendingQuestion`, `GtLPermissionAnswer`,
  `GtLQuestionAnswer`, `GtLAcpSessionDriver`.

### DEC-32 Terminal and ACP are both launch modes of one API

- **When:** 2026-12-01, ACP built 2026-12-02/03.
- **From:** the user (the command line or Gt4Llm-ACP: both are needed, with an API for either; Terminal.app is fine;
  check what works best for the conversation identity; the adapter download allowed as needed).
- **Decision:**
  - `GtLAgentLaunchMode` subclasses launch and control runs: Terminal, ACP inside the session image, detached, none.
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
  - The ACP driver lives in the session package.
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
  `GtLScriptAgentKind`, `GtLExampleManagerAgentKind`.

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
  - A copied or CI manager image has another HOME, and an agent with it stops at onboarding.
- **Reasoning:**
  - Writing values into the descriptor or the wrapper would leak them into the root.
  - Inheriting `$HOME` breaks headless and copied managers.
- **Consequences:**
  - The Environment view shows sources, never inherited values.
  - Leftover environment files are swept at activation.
  - A run through ACP sends the environment to the session image as a literal of the start call; the trace of a remote
    call keeps its source without string literals (2026-12-14: before, its first 160 characters, which could hold the
    start of the environment, reached the journal).
- **In the code:** `GtLAgentEnvironment`, `GtLAgentEnvironmentEntry`, `GtLAgentEnvironmentFile`,
  `GtLAgentWrapperScript`, `GtLUserAccount`, `GtLWorkbench>>privateDirectory`, `GtLTraceRemoteCall`.

### DEC-35 The image and the manager share a versioned contract

- **When:** 2026-12-11.
- **From:** the design (gaps found in the code sync), following the user's case of newer releases on an older manager.
- **Decision:**
  - The files a session image writes for the manager (status, hook records, image manifest, baselines, apply
    reports) and what it reads (`session.json`, the ACP request) form `GtLImageContract`. It has one part per declared
    format, plus the code version.
  - The status writes the contract.
  - A manager reads a newer status leniently. The driver refuses a newer ACP request. Delete refuses an incompatible
    newer image manifest.
- **Context:** the manager and a session image may run different workbench versions.
- **Reasoning:**
  - Reading by trial would hide incompatibilities.
  - One global version would force both sides to upgrade together.
- **Consequences:** additive changes need `compatibleFormat`. A newer image changes the descriptor only additively.
- **In the code:** `GtLImageContract`, `GtLImageContractPart`, `GtLImageStatus`, `GtLAcpSessionDriver class>>requestFormat`.

### DEC-36 Destructive actions rename to trash first and refuse to lose work

- **When:** 2026-12-02/04.
- **From:** the user (workbench files go after the last delete; people confirm the loss list, agents are refused). The
  rest is from the design.
- **Decision:**
  - Delete and Refresh check fresh state, then rename the folder into `trash/` with a marker. That rename is the commit
    point.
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
- **In the code:** `GtLWorkSessionDeletion`, `GtLTrashEntry`, `GtLSafeDeletion`, `GtLRepositoryWork`,
  `GtLDeleteUnusedElement`.

### DEC-37 Work sessions keep running when the manager quits

- **When:** 2026-12-01/03.
- **From:** the user (leave them running; a one-shot stop all at the next quit).
- **Decision:**
  - When the manager quits, running sessions stay running, and the next start adopts them.
  - The setting `stopSessionsOnQuit` or the one-shot `stopAllAtNextQuit` makes the quit run Stop all first.
- **Context:** agents may work for hours, and a manager restart should not interrupt them.
- **Reasoning:** stopping everything at every quit would lose running work and make restarts costly.
- **Consequences:**
  - Adoption by identity (pid plus start time) and VM session.
  - Reservations of live images are restored.
  - Stop all is one behaviour behind every entry point.
  - Disabling the workbench applies the same quit policy (DEC-43).
- **In the code:** `GtLWorkbenchActivation>>shutDown`, `GtLStopAll`, `GtLWorkbenchSettings`,
  `GtLWorkbench>>gtQuitPolicyFor:`.

### DEC-38 Manager tools read cached facts and never lose work

- **When:** 2026-12-02/03.
- **From:** the user (the full derived set of tools; the manager image has its own agent that controls other images).
  The tool shape and the loss rule are from the design.
- **Decision:**
  - The manager MCP server serves only workbench tools: list, launch, start, send a prompt, stop, wait, shut down,
    delete, update, stop the image.
  - Tools never call a session image. They answer from cached facts, and mutating tools only submit operations.
  - A plan that needs confirmation is refused with what it would lose.
  - The completion signal is `agentState` waitingForYou with `lastAnswer`.
- **Context:** the manager agent may control many sessions without a person watching each call.
- **Reasoning:**
  - One generic `submitOperation` tool was rejected for now: named tools are clearer to an agent.
  - An `acceptLoss` argument was rejected: the manager agent never throws work away.
- **Consequences:**
  - Tool errors are `GtLWorkbenchToolProblem`.
  - Summaries have LLM data views.
  - Answering permissions is not yet a tool.
  - The tools reach the workbench through the scripts' gated entry point (DEC-44), so they refuse with its reason while
    the workbench is disabled or another manager holds the root.
  - `waitUntilWorkSession` delegates to the work session's waits (DEC-46).
- **In the code:** `GtLManagerService`, `GtLWorkbenchTool` and its subclasses, `GtLWorkSessionOperationTool`,
  `GtLWorkSessionSummary`, `GtLManagerAgent`.

### DEC-39 Extension points are generic; client code stays in the client

- **When:** 2026-12-09/11.
- **From:** the user (support a client's configuration; learn from a client's code without copying its private data; do
  not hard-code how a client runs its sessions, but find the right ways to extend the infrastructure; never
  name the client).
- **Decision:**
  - A client extends the workbench through pragmas (profiles, layouts, operation kinds, cards, known MCP servers, form
    choices) and subclasses (image sources, Claude setups, writers, startup steps, manager hooks,
    naming, worker exports, platforms), with its own `vendor.name` types.
  - Since DEC-61 a client layout decides the root only while no folder is chosen in the image and `GTL_WORKBENCH_ROOT`
    is not set; its other names hold on any root.
  - Client-shaped examples prove each point without client code.
- **Context:** a client runs its sessions its own way, with its own Claude folder layout and platform needs.
- **Reasoning:**
  - Copying a client's mechanisms into the workbench would make it client-specific.
  - Changing the client's logic is a last resort, used only where the framework cannot be extended well.
- **Consequences:**
  - The form shows a choice by its `formLabel`, without editing the form.
  - Example-only choices appear only on workbenches that name them.
  - Some points are later: form fields for client writers.
  - A client's own New session UI is built on the request API (DEC-45). An example of one, a Tonel package
    that is not loaded into GT, and a brief for a client's agent, which adds the client's way of running sessions on these
    points after verifying every assumption in both images, stay outside the repository.
- **In the code:** `GtLFormChoices`, `GtLExampleImageConfigurationWriter`, `GtLExampleDaemonHook`,
  `GtLExampleSnapshotHook`, `GtLExampleGatewayClaudeSetup`, `GtLExampleOtherPlatform`,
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
- **In the code:** `GtLImageStopStepBuilder`, `GtLUnsavedWork`, `GtLCarriedWork`, `GtLSentChanges`, `GtLHeldChanges`.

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
  - An account that wants all its manager images enabled puts a guarded `enable` into a Pharo startup script; no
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
  - Per image fits the model: one manager image per root (DEC-01).
  - A bare flag was rejected: the enablement also holds the image's activation, the session manager it registers with
    and the homes it refreshes, so examples can build their own on a memory workbench.
  - `enable` in the build image was rejected: it would take the lease of the user's root before the save. The build
    uses `enableAtNextStart`, and the saved image activates at its next start.
  - Only a stop of the entry points was rejected: an operation admitted before the disable, or an open tool, could still
    act. Withdrawing the lease reuses every existing check of the one-writer rule.
  - A disable that waits for running operations was rejected: it runs in the UI process. It is refused with the
    operations named, or cancels them on request.
- **Consequences:**
  - The user's manager image enables the workbench explicitly, once.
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
    signals `GtLWorkbenchNotActivated` with the reason: disabled, enabled only from the next start, being disabled, a
    session image, or another live manager holds the root.
  - `GtLWorkbench class>>default` is the private maker, used only by the enablement.
  - A workbench on another root gets its lease and monitor from `GtLWorkbenchActivation activate:`, and gives them
    back with `deactivate:`. The image's own workbench is disabled, never deactivated.
  - The manager tools use the same entry point.
- **Context:** a script had no way in: the enablement's gate answered nil, and `GtLWorkbench default` was not gated,
  so a script could write under the root of a disabled workbench. A workbench on another root had no lease and no
  monitor, so its statuses never moved.
- **Reasoning:**
  - Answering nil was rejected: the script fails later with a message not understood, far from the reason.
  - Answering a workbench that another manager holds was rejected: it would refuse every write one by one.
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
    stale (`isStale`, `staleReason`).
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
  - The Permissions page and the Code sync page use `whenEnded:` too, so a refused answer no longer leaves them busy.
  - The manager tool `waitUntilWorkSession` delegates to the same waits.
  - The steps' own end hook is `addEndAction:`, private to them.
- **In the code:** `GtLWorkSessionOperation>>#whenEnded:`, `GtLWorkSessionOperation>>#waitWithin:`,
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

- **When:** 2026-12-12, including the final fix of the manager agent's rules file.
- **Status:** the skill goes into the agent kind's skills folder: `.claude/skills` for Claude Code, `.agents/skills`
  for Codex (DEC-52).
- **From:** the user (a Lepiter skill page that teaches an LLM agent in the manager image how to control the workbench
  and its sessions; the user must explicitly ask for the workbench, since this is not the common way sub-agents are
  created).
- **Decision:**
  - A configuration part, `GtLLepiterSkillPart`, renders a Lepiter page into `.claude/skills/<name>/SKILL.md` of any
    agent folder: frontmatter with a name and a description, then the page's text. Each page it links to is a file
    next to it.
  - The setting `managerAgentSkillPages` names the pages the manager agent gets, by default "Agent Workbench:
    controlling work sessions (skill)". Their description says to use them only when the user explicitly asks to use
    the Agent Workbench.
  - The page stays the one source for people (in GT) and for the agent (the skill).
  - Every reader uses the page only when the user asks for the workbench, the manager agent included: its rules file
    says it controls the workbench through its tools when the user asks (to create work sessions or sub-agents in
    their own images, or to inspect or debug them), and never creates work sessions on its own initiative.
  - Another agent of the manager image reads the page in Lepiter, named in that agent's own `CLAUDE.md`. The agent of
    a work session gets it through a `GtLLepiterSkillPart` in its profile.
- **Context:**
  - Claude Code lists only a skill's name and description, and loads its text when the description fits the request.
  - The manager agent runs with the strict MCP delivery, so it sees only the workbench server: it cannot read a
    Lepiter page through a gt-image server.
- **Reasoning:**
  - Putting the text into the always-loaded rules file was rejected: it would load in every conversation, and the
    rules file already lists the tools.
  - Naming the linked pages "to read with getLepiterPageContents", as the instructions part does (DEC-40), was rejected
    here: the manager agent has no server to read them with. Files next to SKILL.md are Claude Code's way.
  - Names follow the Agent Skills form, which is stricter than Claude Code's.
  - A rules file saying that every request in the manager agent's folder is a workbench request was rejected in the
    final review: it contradicted the skill's description and the user's rule, and would have turned any request for
    sub-agents into new GT images.
  - Writing the skill into the folder of any other agent was left open (`PLAN.md`, Open points and known limits): it
    would put a manifest into a folder the workbench does not own.
- **Consequences:**
  - A missing page writes nothing and is a note, not a problem, so Create is not refused.
  - The files are owned (DEC-21): Refresh writes a new page text into an unchanged file and keeps an edited one.
  - The record keeps the resolved text, so a session image writes the skill from `session.json` without the
    manager's Lepiter database.
- **In the code:** `GtLLepiterSkillPart`, `GtLManagerAgent>>#skillParts`, `GtLManagerAgent>>#writeSkillsIn:`,
  `GtLManagerAgent class>>#skillDescription`, `GtLManagerAgent>>#purposeInstructions`, `GtLPageTitlesSettingType`.

### DEC-49 The conversation to continue is found with a Spotter

- **When:** 2026-12-13.
- **Status:** since Codex came (DEC-52) the searches are those of `GtLAgentConversationStore`, over the chosen agent's store
  (a Claude folder, `GtLClaudeFolderConversations`, or a Codex home, `GtLCodexHomeConversations`), and the Conversation
  block follows the agent block (DEC-56). Since DEC-57 the searched Claude folder is the one the session runs with,
  named by the block's line and the button's tooltip, and no other folder is searched.
- **From:** the user (find the conversation to continue with a Spotter search, pasting an id as an alternative, sorted
  as `GtLACPExternalSessionStore` sorts its sessions).
- **Decision:**
  - `GtLClaudeFolderConversations` has `<gtSearch>` methods: by title (shown on an empty query, 20 rows), by id, by
    recorded folder (its state too, so "deleted" finds the conversations whose folder is gone), a pasted id that a
    transcript has but the list does not, and the read problems.
  - Its order is the store's (`GtLACPExternalSessionStore>>#sessions`): the update time descending, then the id.
  - The form's Conversation block is a line saying what the request does, Continue a conversation… (a
    `GtSpotterDropdownButtonStencil` on those searches) and Clear. The New conversation | Continue toggle and the
    inline chooser (`GtLConversationChooserElement`) are gone.
  - The Start card's Continue and the workbench action open the form with the Spotter already open. The
    Conversations view is a columned list; the inspector's Spotter action (`Object>>#gtActionSearchFor:`) gives the
    same searches there.
  - A conversation that some work session has is listed with "continue it in <name>"; choosing it opens that work
    session.
- **Context:**
  - GT's Spotter is the common way to find an object; `GtLACPClaudeCodeSessionStore` already offers it for the
    sessions of `~/.claude`.
  - A Spotter nested in the form's dropdown was tried first: Escape closes only the Spotter, and choosing leaves the
    form open with the conversation filled in. DEC-47 rejected a popup in the dropdown for these focus and closing
    problems; they did not occur.
- **Reasoning:**
  - The store's own Spotter was not reused: the store keeps one file per id (the last one read), while Create needs
    the latest copy and the other copies (DEC-22, DEC-23). The workbench reader stays; only the searches and the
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
  - The run-mode keys are `#terminal` and `#acp`. The older edit names and keys forward: `useAgentChoice:` with
    `#claude` / `#claudeThroughAcp`, `useClaudeInTerminal`, `useClaudeThroughAcp`, role `#agent`.
  - The MCP tool `launchWorkSession` takes `agent` (`claude`, `codex`) and `runMode` (`terminal`, `acp`), applied after
    the profile.
- **Context:** before, the form's one agent choice was the launch mode with Claude in its name (`#claude`,
  `#claudeThroughAcp`); a second agent would have doubled every choice.
- **Reasoning:**
  - One choice per combination (Claude in Terminal, Codex through ACP, …) was rejected: it grows with every agent and
    every mode, and the agents differ in their files and flags, not in what a work session is.
  - Renaming the old keys away was rejected: scripts, specs and the tools written before keep working.
- **Consequences:**
  - Each agent has its own edits of the request (`claude…`, `codex…`), refused for the other agent with the reason.
  - The request keeps a replaced agent's kind per class until another profile or No agent, so switching back and
    forth loses no edit.
- **In the code:** `GtLWorkSessionRequest>>#useAgentKindChoice:`, `GtLWorkSessionRequest>>#useRunModeChoice:`,
  `GtLWorkSessionRequest>>#useAgentKind:`, `GtLWorkSessionRequest>>#useLaunchMode:`,
  `GtLWorkSessionRequest>>#kindToChoose:`, `GtLWorkSessionRequest>>#useAgentChoice:`,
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
    (default `none`, None only, stored as `agentFolder` in `settings.json`) and `codexSignInTypes` (default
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
    `bedrock, none` (stored as `bedrock, agentFolder`), so the Bedrock examples kept their assertions.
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
- **Context:** the agent kind was a seam from the start (DEC-33), but the base class still assumed Claude in its MCP
  file, its settings keys and its form.
- **Reasoning:**
  - One shared configuration object for both agents was rejected: their options differ (permission mode against
    approvals and sandbox, effort levels, context sizes), and a shared object would fill with fields one agent ignores.
  - A workbench Codex home with its own login (`~/.codex-workbench`) was the design's recommendation; the user chose
    `~/.codex`, which is logged in already. Another home stays choosable.
- **Consequences:**
  - The workbench edits one more file of the user's (`$CODEX_HOME/config.toml`), by appended text only.
  - Not for Codex now: the manager's own agent, the agent colour, Bedrock, sub-agents.
- **In the code:** `GtLCodingAgentKind`, `GtLCodexAgentKind`, `GtLCodexSettings`, `GtLCodexSetup`,
  `GtLPlainCodexSetup`, `GtLCodexHomeConfigSetup`, `GtLCodexMcpDelivery`, `GtLCodexTrustFile`, `GtLTomlWriter`,
  `GtLCodexLogin`, `GtLCodexAgentKind>>#prepareAgentFolderFor:in:`,
  `GtLCodexAgentKind>>#commandLineContinuing:conversationId:folder:prompt:shell:`,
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
  - The setting is recorded per work session because the session image also writes the agent folder and has no
    workbench settings, and because a changed setting must not change a running session.
- **Consequences:** without hooks the state is a few seconds late, and permission prompts are not seen in Terminal.
  With hooks the user reviews them once in `/hooks`, for every folder. Through ACP the adapter gives the id and the
  state, as for Claude.
- **In the code:** `GtLCodexAgentKind>>#capturedIdentityOf:in:`, `GtLCodexHome>>#sessionStartedIn:since:until:excluding:`,
  `GtLWorkbenchMonitor>>#captureIdentities`, `GtLWorkbenchMonitor>>#takesTheLastIdentityScanOf:`,
  `GtLCodexAgentKind>>#liveness:of:in:`, `GtLCodexTranscriptReader`, `GtLCodexSettings>>#completeHooksIn:`, `GtLAgentKind>>#recordWorkbenchSettingsIn:`,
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
  process writes the conversation ("already has an active writer").
- **Reasoning:** copying the rollout, as Claude's transcript is copied (DEC-22), was rejected: Codex finds a
  conversation by id in its home from any folder, and a copy would be a second conversation with the same id.
- **Consequences:** the conversation's rollout stays where it is; the new work session's conversation records it
  (origin `inPlace`). The Spotter over a Codex home works as over a Claude folder (DEC-49).
- **In the code:** `GtLCodexAgentKind>>#importConversation:into:`, `GtLCodexConversationToContinue`,
  `GtLCodexHomeConversations`, `GtLConversationToContinue>>#problemsFor:`,
  `GtLCodexAgentKind>>#commandLineContinuing:conversationId:folder:prompt:shell:`.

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
    the name `plain` in the setting or in `useClaudeSetupChoice:` read as None, with the folder they stored; so does
    `agentFolder`, None's record type and its earlier choice name.
  - Bedrock's missing values come from the workbench's Bedrock settings, then `~/.aws/config` of the agent home, then
    the region's model ids, no longer from the Claude folder's `settings.json`; the region check still counts a
    region given there, since Claude Code reads it.
  - Log in… is offered for None, on any folder, Claude's default included; it opens Claude Code on the folder and
    with the HOME a work session of the request would use. Bedrock has none: a workbench that offers only Bedrock shows no Log in….
    The manager agent has the same login in the workbench's actions menu (Log in Claude Code for the manager agent),
    on the folder it runs with and on the same terms: none when it runs with Bedrock.
  - A typed Claude's default (`~/.claude`) does not override a `CLAUDE_CONFIG_DIR` that the agent's environment sets
    (a profile's): Claude Code runs with the environment's folder, and the note under the editor says so ("~/.claude
    is Claude's default, but this profile sets CLAUDE_CONFIG_DIR=…, which Claude Code uses: type another folder, or
    use a profile without it").
  - The settings key `claudeSignInTypes`, the record types `agentFolder` and `bedrock` and their shapes are kept, and
    `settings.json` keeps None in `claudeSignInTypes` as `agentFolder`.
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
    the agent kind would change the configuration digest and break older session images.
  - Keeping plain as one more choice was rejected: its own folder and its forced Bedrock-off are what the explicit
    folder and None now say, and a second way to get a folder would bring back the confusion the user reported.
  - The choice is named `none` in the form, the setting and scripts, while records and `settings.json` keep
    `agentFolder`: the name says what the choice does now, and older managers and session images still read what is
    written.
  - The settings key was kept because settings keys have no alias mechanism, and older managers and documented
    scripts use `claudeSignInTypes`; only its label and description changed. The record types were kept so that older
    session images read new records and the configuration digest of a None or Bedrock record is unchanged.
  - Login was kept for None only so that a workbench that offers only Bedrock still has no Log in… button (DEC-51).
  - Removing an inherited `CLAUDE_CONFIG_DIR` when Claude's default is typed on purpose was rejected for now: Claude's
    default is stored as no folder, so it would need a flag in the request and its records; the note names the folder
    Claude Code uses and the two ways to choose another.
  - Codex stays as it is until the same question is asked for it (an open point).
- **Consequences:**
  - The manager agent's setup is the first offered choice on the folder of `claudeFolder`: by default None on
    `~/.claude`, so it uses that folder's login and trust, where it used plain on `~/.claude-plain` before.
  - An older plain work session reads as None on its stored folder. The Bedrock-off key it wrote is an owned key:
    the manager drops it at Refresh configuration or Delete, a session image when newer code reaches it. A new work
    session cannot share an agent folder that a plain one configured (its configuration digest differs).
  - A script that sends `useClaudeSetupChoice: #plain` gets None on the request's folder: Bedrock is no longer forced
    off and `~/.claude-plain` is no longer chosen; it types `claudeFolder: '~/.claude-plain'` for that folder.
  - A `settings.json` with `plain, agentFolder, bedrock` offers None and Bedrock, once each, and is written back as
    `agentFolder, bedrock`.
  - Bedrock chosen for a session is written into `settings.local.json`, which Claude Code reads before the Claude
    folder's settings: on a folder that has its own Bedrock settings it replaces their profile, region and model ids.
    Such a folder is run with None.
  - A client's code that named `GtLPlainClaudeSetup` must use `GtLNoSettingsClaudeSetup` and a folder; one that named
    `GtLFolderClaudeSetup` uses its new name `GtLNoSettingsClaudeSetup`.
  - A change of `claudeFolder` reaches the next new request, not a draft already open.
  - A setup a script gives with `useClaudeSetup:` is copied, and its own folder follows the rules of a typed folder: a
    full path of the HOME's `.claude` sets no `CLAUDE_CONFIG_DIR`, `~/…` is inside the agent's HOME, and a relative
    folder is a problem of `validate`.
- **In the code:** `GtLClaudeSetup`, `GtLNoSettingsClaudeSetup class>>#jsonTypeAliases`,
  `GtLNoSettingsClaudeSetup class>>#offerSettingName`, `GtLAgentSetup class>>#setupTypeAliases`,
  `GtLClaudeFolder class>>#storedPathOf:home:`, `GtLClaudeFolder class>>#fileAtTypedPath:home:ifNotInHome:`,
  `GtLClaudeSetup>>#claudeFolderNotesForHome:`, `GtLWorkSessionRequest>>#claudeLogin`, `GtLClaudeLogin`,
  `GtLManagerAgent>>#claudeLogin`, `GtLManagerAgent>>#claudeLoginRefusal`, `GtLWorkbench>>#gtLogInManagerAgentActionFor:`,
  `GtLClaudeCodeAgentKind>>#folderInUseNoteFor:in:typed:`, `GtLWorkSessionRequest>>#useClaudeSetup:`,
  `GtLBedrockClaudeSetup>>#completeIn:`, `GtLWorkbench>>#defaultClaudeFolder`, `GtLHomePathSettingType`,
  `GtLClaudeCodeAgentKind>>#newSetupIn:environment:`, `GtLClaudeCodeAgentKind>>#claudeFolderFor:in:`,
  `GtLWorkSessionRequest>>#claudeFolder:`, `GtLWorkSessionRequest>>#claudeFolderOf:`,
  `GtLWorkSessionRequest>>#useClaudeSetupChoice:`, `GtLAgentKind class>>#currentSetupTypeNamesOf:`,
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
  - `BaselineOfGt4LlmWorkbench` lists only its packages, with the groups `Core` (Session, Workbench) and `default`
    (adds Requirements). It names no baseline of GT or gt4llm. It is loaded with Metacello, on demand, into a GT that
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
    baseline loaded that is always true, and the manager would have stopped knowing that the releases up to its own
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
  - Wrong answers of that rule are safe: true by mistake makes the releases unknown; false by mistake pushes the
    manager's code, and the image-side load decision still never downgrades (DEC-28).
- **Consequences:**
  - No GT release carries workbench code, so every release session image gets the manager's code pushed (the default
    `GtLPushWhenOlderCodeSync` already does that).
  - A user loads the repository with Metacello (from GitHub or from a local clone), then registers the pages once.
  - Without the database registered, the manager agent gets no skill, and the note says how to register it.
  - No CI runs the examples of the repository yet (PLAN.md §9).
  - Parts that are more generic than the workbench move to gt4llm later, each with a decision of its own.
- **In the code:** `BaselineOfGt4LlmWorkbench`, `BaselineOfGt4LlmWorkbench>>#project`,
  `GtLWorkbenchLepiterRegistration`, `GtLManagerGtBase class>>#currentGtShipsTheWorkbench`,
  `GtLManagerGtBase class>>#gtShipsTheWorkbenchFrom:listing:`, `GtLManagerGtBase class>>#namesListedByBaselineOf:`,
  `GtLManagerGtBase class>>#namesListedBy:`,
  `GtLRequirementCatalog class>>#workbench`, `GtLRequirementCatalog>>#repositoryLocationIn:`,
  `GtLLepiterSkillPart>>#registrationHint`, `GtLWorkbenchRepositoryExamples`.

### DEC-59 One name per concept, responsibilities in the owning objects, a clearer UI (2026-12-15)

- **When:** 2026-12-15.
- **Status:** since DEC-62 the changes selection and the code transfers are removed; they are archived outside this
  repository.
- **From:** the user, after a deep review of the code, the documents and the UI (clear, well-defined code; a good
  object-oriented domain model; intention-revealing names, the same name for the same concept everywhere; comments and
  documents in sync; only changes that improve the system).
- **Decision:**
  - One name per concept, in the code, the UI and the documents: setup type (`GtLSetupTypesSetting`,
    `setupType…`; Claude Code's are Claude settings types, Codex's sign-in types), last answer (`lastAnswer`,
    `GtLAgentAnswer`, the view Last answer), step builder (`GtLOperationStepBuilder` and its subclasses; a plan is an
    operation shown before it runs), Claude folder (`claudeFolder…`), continue (`continueConversationWith:`,
    `#canContinue`), entry gate (`entryGateOf:`), session image environment (`GtLSessionImageEnvironment`), changes
    selection, the code transfers by what they send at start, conversation store (`GtLAgentConversationStore`),
    requirement kind (`GtLRequirementKind`), existing installation (`GtLExistingInstallationImageSource`).
  - Responsibilities move to the object that owns the data: the manager agent's folder to `GtLManagerAgent`, the Claude
    transcript files to `GtLClaudeFolder`, the Codex MCP configuration to `GtLCodexMcpDelivery`, the shared setup
    protocol to `GtLAgentSetup`, the agent-specific questions to the agent kind (no type tests), the workbench journal
    to `GtLWorkbenchJournal`, which reports unreadable lines instead of dropping them.
  - A conversation is shown live from its files through objects of their own: `GtLTranscript`, the reader of the
    agent's format, the activity's turns, `GtLConversationChat` with its source, `GtLTurnState`, and elements that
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
  - Selectors that scripts and the pages used keep a deprecated forwarder (`lastResponse`, `resumeAgent:`, `openWorld`,
    `settings` of a request, `claudeConfigDirectory:`, `defaultClaudeConfigDirectory`, `configDirectory`,
    `signInTypesOf:`, `gateOf:`).
- **Consequences:**
  - Extension hooks were renamed, and a client subclass that overrides an old one is no longer called: `signInTypeRoot`
    -> `setupTypeRoot`, `signInTypesSettingKey` -> `setupTypesSettingKey`, `defaultSignInTypes` -> `defaultSetupTypes`,
    `signInTypeNoun` -> `setupTypeNoun`, `signInTypesNoun` -> `setupTypesNoun`, `signInTypesSettingLabel` ->
    `setupTypesSettingLabel`, `signInTypesSettingDescription` -> `setupTypesSettingDescription`, `signInTypeAliases` ->
    `setupTypeAliases` (now on `GtLAgentSetup class`, fed by `otherSetupTypeNames`), `activityReaderFor:` ->
    `transcriptReaderFor:`, `commandLineFor:conversation:in:resume:typing:` ->
    `commandLineFor:conversation:in:continuing:typing:`, `terminalCommandLineFor:conversation:in:resume:` ->
    `terminalCommandLineFor:conversation:in:continuing:`, `mcpDeliveryChoicesFor:in:` -> `mcpDeliveryChoicesIn:`,
    `GtLClaudeCodeAgentKind>>#configDirectoryFor:in:` -> `claudeFolderFor:in:`, `GtLClaudeSetup>>#configDirectory:` and
    `configDirectoryIn:home:` -> `claudeFolder:` and `claudeFolderIn:home:`, `signInTypeTextIn:` -> `setupTypeTextIn:`,
    `signInTypeClasses` -> `setupTypeClasses`, `currentSignInTypeNameOf:` and `currentSignInTypeNamesOf:` ->
    `currentSetupTypeNameOf:` and `currentSetupTypeNamesOf:`, `signInTypeIsOfferedIn:` -> `setupTypeIsOfferedIn:`,
    `describe:from:` -> `fillEvent:fromRecord:`, the capability `#canResume` -> `#canContinue`, `problemsOfMcpServers:`
    -> `problemsOfMcpServers:in:`, `acpRefusalReason` -> `acpRefusalReasonFor:`, a kind's `useMcpDeliveryChoice:` ->
    `useMcpDeliveryChoice:among:in:`, and the Codex setups' `loginIn:` -> `loginFor:in:` and `shellPrefix` ->
    `shellPrefixWith:` (now on `GtLAgentSetup`); `acceptsClaudeSettings` and `acceptsCodexSettings` are gone. The
    workbench query `offersSignInTypeClass:` is now `offersSetupTypeClass:`.
  - Removed classes and methods a client may have called: `GtLStartWorkSessionTool` and `GtLStopAgentTool` (now
    `GtLWorkSessionOperationTool class>>#startWorkSession` and `#stopAgent`), the manager folder methods of
    `GtLWorkbench` (now on `GtLManagerAgent`), `GtLClaudeCodeAgentKind`'s `slugOf:`, `stampOf:`, `slugOfPath:`,
    `copyTranscript:of:to:`, `setAsideTranscriptsOf:besides:in:at:` and `supersededFileFor:at:` (now on `GtLClaudeFolder`
    and its class: `copyTranscript:of:into:` and `setAsideTranscriptsOf:besides:at:` on a Claude folder),
    `GtLImageRefresh` (now `GtLImageRefreshStepBuilder`, a step builder), and the home card's own handler
    `GtLWorkbenchHomeCardElement>>#onWorkSessionChanged:` (now `onWorkbenchStateChanged:`, as the header's;
    `onWorkSessionChanged:` is only the stale handler of `TGtLUpdatesOnAnnouncements`).
  - Which conversation is current is a fact of the runs, not a place in the list: a run in `session.json` has the new
    key `wentOnAt` (when it went on in its conversation after the agent was in another, `/clear` or `/resume`); a file
    without it reads as the run's start, and the conversations stay in the order they first started.
  - A manager image that runs work sessions is restarted after a new version is loaded into it: the objects the
    running image holds keep their old slots after a load. A fresh load into an image whose workbench is not enabled
    needs nothing.
- **In the code:** `GtLSetupTypesSetting`, `GtLAgentSetup`, `GtLAgentAnswer`, `GtLOperationStepBuilder`,
  `GtLSessionImageEnvironment`, `GtLManagerAgent`, `GtLWorkbenchJournal`, `GtLTranscript`, `GtLConversationChat`,
  `GtLTurnState`, `TGtLUpdatesOnAnnouncements`, `GtLGlanceStatus`, `GtLWorkSession>>#gtActionsFor:`,
  `GtLWorkbenchActivation class>>#entryGateOf:`, `GtLWorkSessionAgent>>#currentConversation`,
  `GtLAgentRun>>#latestStartTime`, `GtLImageRefreshStepBuilder`.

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
  - Enabled on another folder, `enableIn:` is a switch: the workbench is disabled there (`disable`: the manager
    service stops keeping its port, the quit policy, the monitor stops, the lease is withdrawn), then a new
    `GtLWorkbench` is made on the new root with the same environment, it becomes the image's (`GtLWorkbench`'s
    `Default`, the enablement's activation through `GtLWorkbenchActivation>>#forWorkbench:`), and `enable` activates
    it: its lease, a scan that reads the work sessions there, its monitor, and its own manager service from its own
    settings. No file moves: the old folder keeps its work sessions and their files; the withdrawal of its lease removes
    its `manager.lock`, and a disk measurement its monitor started before (a detached `du`) may still finish writing
    `du.out` and `du.exit`. It can be chosen again, which makes a new workbench on it that reads it as usual. Once the
    switch succeeded, the replaced workbench is deactivated again with a reason that names the new folder ("the
    image's workbench moved to /second (chosen in this image): GtLWorkbenchActivation enableIn: '/workbench' switches
    back"), which its open tools and its Layout view's "Root decided by" row show; a tool that fails on that
    announcement does not undo the switch (`GtLWorkbenchEnablement>>#deactivateReplaced:`).
  - After the disabling, the choice, the new workbench becoming the image's (`replaceWorkbenchBy:`) and `enable` are
    one protected step (`GtLWorkbenchEnablement>>#failureOfSwitchingTo:choosing:`). When it fails (a step raises, or
    another manager took the new folder's lease between the check and the acquire), the old choice and the old
    workbench come back, enabled again when they were, and a workbench that was disabled keeps its reason ("the
    workbench is disabled in this image…"); the dropped new workbench is stopped (manager service, monitor, lease)
    and names no move; with no workbench made before the switch, none is the image's again
    (`GtLWorkbenchEnablement>>#switchBackFrom:to:choice:enabled:`). The switch is refused with the reason.
  - Refused with the reason (`GtLWorkbenchRootRefused`), with nothing changed (nothing chosen, nothing made, the
    workbench enabled and active where it was): a relative path, a file, a folder inside the `sessions/` or `agents/`
    of a workbench (`GtLWorkbenchRootChoice>>#refusalOf:`); while `GTL_WORKBENCH_ROOT` decides (the variable is
    judged the same way: a refused one is not used, the chosen folder or the default decides, and the Folder row and
    the dropdown say why); while operations run;
    while work sessions of the current folder live (`GtLStopAll>>#liveWorkSessions`: they keep absolute paths of that
    folder); while another live manager holds the new folder's lease (its usual `readOnlyReason`).
  - At every image start (`GtLWorkbenchEnablement>>#resetAfterImageStart`: the activation is reset first, so the
    saved monitor stops and the lease is a new one) and at an `enable` of a disabled workbench, the workbench follows
    the folder decided now (`followTheRootChoice`): a start with `GTL_WORKBENCH_ROOT` moves to its folder, a later
    start without it goes back to the chosen one; the workbench it replaces is deactivated (`useWorkbench:`: its
    monitor, lease renewal and manager service stop), so a saved workbench never keeps writing in its old folder.
  - The environment variables have one holder, the enablement (`GtLWorkbenchEnablement>>#environmentVariables`, nil
    in the image: those of the VM session); every activation, also one for a workbench on another root, gets them
    from it (`newActivationOn:`) and has none of its own.
  - A start also makes the workbench's environment read the machine again (`GtLWorkbenchEnvironment>>#resetAfterImageStart`):
    what it read of the saving machine (the inherited environment variables such as `HOME` and `PATH`, the account's
    home, the image's folder, the temp folder, the platform; `fromThisMachine:read:`) is forgotten, so a copied
    manager image gives its agents and session images this start's values. Values an example or a client gives
    (`inheritedEnvironment:`, `agentHome:`, `managerDirectory:`, `privateDirectory:`, `platform:`) are kept apart in
    `givenState` (`given:put:`, `givenAt:orRead:`) and stay. The five slots that cached these readings before are
    gone, so loading this version into a manager image saved with them drops the saved readings (a Monticello load
    migrates the other slots by name) and its next start reads the machine. This is older than the folder choice:
    before it, a saved workbench kept the saving image's variables.
  - The UI: the brief asked for the folder in "the home card's Enable", but there is none: while disabled the Start
    section shows no card (DEC-43). So the form is a dropdown beside the enable toggle in the Coder of
    `GtLWorkbenchActivation`, "Workbench folder…" (`GtLWorkbenchRootFormElement`): the folder in use and what decided
    it, a field with that folder, what a typed folder holds ("a workbench with 3 work sessions", "a new folder…") or
    why it is refused, and Enable, or Switch while enabled, whose note says that a switch disables the workbench on
    the current folder and is refused while its work sessions or operations run. The toggle stays as it was and never
    asks for a folder: it enables on the folder in use.
  - **The manager agent folder.** A layout moved to another root (`withRoot:`) has its manager agent folder beside
    that root, `<parent>/Claude-manager-<root name>`; the root of the code's layout keeps `~/gt/Claude-manager`, and
    the setting `managerAgentFolder` (per root) still decides when set.
- **Context:**
  - The root was chosen in code only, by the layout pragma; `settings.json` is inside the root, so the choice cannot
    live there.
  - The manager agent folder was `~/gt/Claude-manager` for every root. Serving writes the entry `workbench` of its
    `.mcp.json` with the serving manager's port (`GtLManagerAgent>>#prepareFolderForMcpPort:`): two manager images on
    two roots with that default rewrote one entry, the last one served won, and the manager agent of the other talked
    to the wrong manager. A probe with two workbenches sharing one manager agent folder, served on 8301 and 8302, left
    one `.mcp.json` naming 8302 only.
- **Reasoning:**
  - In the image, not in a file: a file outside every root would be read by every image of the account; the choice
    belongs to the one manager image, as the enablement does (DEC-43). The environment variable serves scripts and
    builds without saving the image.
  - Switch rather than move: installations and running session images hold absolute paths of their folder.
  - Refusing while work sessions live, rather than leaving them behind: the next manager of the old folder would find
    them, but this one would no longer manage them.
  - The manager agent folder: a refusal when the folder names another manager's port was rejected (the user would
    have to set a path first); a folder inside the root was rejected (the root's folders are the workbench's, swept and
    listed). Beside the root is the simplest default
    that differs per root and keeps today's folder for today's root.
  - `GtLWorkbenchRootChoice` is an object so that the precedence, the folder judgement and the texts the UI shows
    have one owner, with a view.
- **Consequences:**
  - It changes DEC-07: whether the workbench is enabled is no longer the only state saved with the image; the chosen
    folder is saved too. It extends DEC-43 (the enablement owns the choice) and DEC-39 (a client layout decides the
    root only when nothing is chosen and the variable is not set).
  - A manager image built for another root needs no change of the build: start it with `GTL_WORKBENCH_ROOT`, or call
    `enableIn:` once in it.
  - A workbench on a chosen folder starts a manager agent folder of its own: the user's edits of
    `~/gt/Claude-manager` stay with the default root.
- **In the code:** `GtLWorkbenchRootChoice`, `GtLWorkbenchRootRefused`, `GtLWorkbenchEnablement>>#enableIn:`,
  `#refusalToMoveTo:`, `#failureOfSwitchingTo:choosing:`, `#switchBackFrom:to:choice:enabled:`, `#useWorkbench:`,
  `#followTheRootChoice`, `GtLWorkbenchEnvironment>>#resetAfterImageStart`, `GtLWorkbenchActivation class>>#enableIn:`,
  `#root`, `#gtWorkbenchFolderFor:`, `GtLWorkbenchLayout>>#withRoot:`, `GtLWorkbenchRootFormElement`.
- **Examples:** `GtLWorkbenchRootChoiceExamples` (all sixteen),
  `GtLWorkbenchRegistryExamples>>#aClientLayoutIsTheLayoutTheManagerStartsWith`.

### DEC-62 No code moves between images; a session's own Epicea work stays in its image (2026-12-17)

- **When:** 2026-12-17.
- **From:** the user ("we do not need that part where epicea changes are gathered from the session image and brought
  back to the current workbench image"; "we still need to keep all the parts related to each individual image"; the
  New session form's choice to send changes at start goes too; the design is archived, as a starting point if the
  exchange is needed again; the archive is kept outside the repository).
- **Decision:**
  - No code moves between images. Each session image commits and pushes from its own repositories.
  - The manager sends no Epicea changes to a session image (at start or later) and gathers none back: no checkpoints,
    no Sync, no Gather, no Apply, no Code changes card, no code transfer role in the spec.
  - The session's own Epicea work stays in its image: Stop without saving, a Stop that cannot save and Kill keep it for
    the next start (`GtLUnsavedWork`), Refresh and Update carry it into the new image (`GtLCarriedWork`), and Delete
    counts it as lost.
- **Context:** the first version of the workbench manages several session images; bringing their changes back into
  the manager is not needed now, and the exchange made the form, the menus and the model larger.
- **Reasoning:**
  - Keeping the exchange behind a default of "nothing" kept its cost (a spec role, a form section, three operation
    kinds, two tools, a card and a file in the root) for a feature not used.
  - Removing the per-image part too would lose a session's work at Stop without saving, Kill, Refresh and Update.
- **Consequences:**
  - It replaces DEC-26 (Code moves only on request, through Epicea files), which is archived outside this repository
    with the design, the removed code and the passages of these documents.
  - The record `changes/sent.json` and the step `GtLApplySentChangesStep` (type `applySentChanges`) keep their names;
    they now hold only the session's own work.
  - The status file no longer writes the Epicea head: the baseline files hold it.
- **In the code:** `GtLWorkSessionEpiceaStores`, `GtLUnsavedWork`, `GtLCarriedWork`, `GtLSentChanges`,
  `GtLApplySentChangesStep`, `GtLEpiceaBaseline`, `GtLWorkSessionDeletion>>#ownChangesText`.
- **Examples:** `GtLOwnWorkReplaySessionExamples`, `GtLWorkbenchLifecycleExamples>>#updateCarriesTheSessionsOwnWorkIntoTheNewImage`,
  `GtLWorkbenchDeleteExamples>>#deleteOfASessionWithOwnChangesListsThem`.

### DEC-63 Stop saves when it can; stopping without saving is an action, not a setting of the session (2026-12-17)

- **When:** 2026-12-17.
- **From:** the user ("ideally we do not need any option for that"; the lifecycle actions should say what happens when
  the image exits), who chose a Lifecycle action Stop without saving and kept the label Stop image.
- **Decision:**
  - The New session form has no "When the image stops" choice, and the spec no `saveOnStop`.
  - Stop image, Shut down and Stop all save when the image can (DEC-42), else quit keeping the own work.
  - Lifecycle › Image has Stop without saving (`#stopImageWithoutSaving`), after Stop image: the manager hooks' steps
    before a stop, then a quit without saving that keeps the own work; its menu item shows its plan first.
  - The MCP tool `stopImage` saves when it can; there is no tool that stops without saving.
- **Context:** the choice was set per session at Create, but whether to save is decided at each stop; no profile set it
  to false.
- **Reasoning:**
  - A workbench setting instead was rejected: the user asked for no option.
  - Without a new action only Kill would stop without saving, abruptly.
  - A Shut down without saving is Stop agent, then Stop without saving; no third kind is needed.
- **Consequences:** a session image that quits by itself without saving keeps its own work only in its Epicea stores;
  this is an open point of PLAN section 9.
- **In the code:** `GtLOperationKind class>>#stopImageWithoutSaving`, `GtLImageStopStepBuilder>>#addStopWithoutSavingStepsTo:`,
  `#addQuitKeepingTheWorkStepsTo:labelled:`, `#quitWithoutSavingLabel`, `GtLWorkSession>>#stopImageWithoutSaving`.
- **Examples:** `GtLWorkbenchLifecycleExamples>>#stopWithoutSavingIsALifecycleActionWithItsPlan`,
  `#stopWithoutSavingCountsTheKeptChanges`, `#everyStopRunsTheManagerHooksBeforeItQuitsTheImage`,
  `#quitWithoutSavingKeepsTheWorkForTheNextStart`, `#stopSavesTheImageThroughTheControlChannel`.
