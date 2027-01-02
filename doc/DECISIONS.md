# Agent Workbench: decisions

The decisions that shape the workbench, each with its reason and what it means for the code today. `PLAN.md`
describes the result, `PROMPT.md` the direction and `HOW-TO-WORK.md` how to work on the workbench. A decision that a
later one replaced is not listed; an entry names another only where that explains it. Each entry gives:
- **Decision**: what holds;
- **Reason**: why, against the main alternative where that explains it;
- **Consequences**: what follows for the code and its users;
- **In the code**: the classes and methods that hold it, and an example that shows it.

A change that breaks a decision is a new decision: add an entry, and change or remove the entries it replaces.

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
| [DEC-09](#dec-09-only-the-monitor-probes-everything-else-reads-cached-facts) | Only the monitor probes; everything else reads cached facts |
| [DEC-10](#dec-10-a-spec-snapshot-profiles-only-pre-fill-a-request) | A spec snapshot; profiles only pre-fill a request |
| [DEC-11](#dec-11-agent-images-carry-self-contained-agent-image-packages) | Agent images carry self-contained agent-image packages |
| [DEC-12](#dec-12-every-durable-json-file-has-its-own-format) | Every durable JSON file has its own format |
| [DEC-14](#dec-14-persisted-strategies-carry-stable-types-never-class-names) | Persisted strategies carry stable types, never class names |
| [DEC-15](#dec-15-three-port-ranges-one-per-service-kind) | Three port ranges, one per service kind |
| [DEC-16](#dec-16-ports-are-claimed-by-every-work-session-until-delete) | Ports are claimed by every work session until Delete |
| [DEC-17](#dec-17-claude-setups-are-strategies-none-bedrock) | Claude setups are strategies: None, Bedrock |
| [DEC-18](#dec-18-bedrock-is-written-into-the-agent-folder-defaults-come-from-the-workbench-and-awsconfig) | Bedrock is written into the agent folder; defaults come from the workbench and `~/.aws/config` |
| [DEC-19](#dec-19-claude-settings-are-one-explicit-object) | Claude settings are one explicit object |
| [DEC-20](#dec-20-mcp-delivery-is-a-choice-strict-by-default) | MCP delivery is a choice, strict by default |
| [DEC-21](#dec-21-the-agent-folder-is-written-key-by-key-with-ownership-records) | The agent folder is written key by key, with ownership records |
| [DEC-22](#dec-22-a-claude-code-conversation-is-continued-by-copying-its-transcript) | A Claude Code conversation is continued by copying its transcript |
| [DEC-23](#dec-23-for-acp-other-copies-are-set-aside-never-deleted) | For ACP, other copies are set aside, never deleted |
| [DEC-25](#dec-25-folders-are-named-by-time-not-by-title) | Folders are named by time, not by title |
| [DEC-28](#dec-28-the-agent-image-code-policy) | The agent image code policy |
| [DEC-29](#dec-29-no-claude-and-no-images-on-ci-fakes-of-the-outside-world) | No Claude and no images on CI; fakes of the outside world |
| [DEC-30](#dec-30-one-window-choice-of-three-values) | One window choice of three values |
| [DEC-31](#dec-31-permissions-and-questions-can-be-answered-from-the-workbench) | Permissions and questions can be answered from the workbench |
| [DEC-32](#dec-32-terminal-and-acp-are-both-run-modes-of-one-api) | Terminal and ACP are both run modes of one API |
| [DEC-33](#dec-33-the-agent-is-not-hard-coded) | The agent is not hard-coded |
| [DEC-34](#dec-34-secrets-are-never-written-home-is-never-inherited) | Secrets are never written; HOME is never inherited |
| [DEC-35](#dec-35-the-image-and-the-workbench-image-share-a-versioned-contract) | The image and the workbench image share a versioned contract |
| [DEC-36](#dec-36-destructive-actions-rename-to-trash-first-and-refuse-to-lose-work) | Destructive actions rename to trash first and refuse to lose work |
| [DEC-37](#dec-37-work-sessions-keep-running-when-the-workbench-image-quits) | Work sessions keep running when the workbench image quits |
| [DEC-38](#dec-38-workbench-mcp-tools-read-cached-facts-and-never-lose-work) | Workbench MCP tools read cached facts and never lose work |
| [DEC-39](#dec-39-extension-points-are-generic-client-code-stays-in-the-client) | Extension points are generic; client code stays in the client |
| [DEC-40](#dec-40-instructions-come-from-a-lepiter-page) | Instructions come from a Lepiter page |
| [DEC-41](#dec-41-a-start-card-and-a-model-first-ui) | A Start card and a model-first UI |
| [DEC-42](#dec-42-stop-saves-only-through-a-verified-channel-unsaved-work-is-kept) | Stop saves only through a verified channel; unsaved work is kept |
| [DEC-43](#dec-43-the-workbench-is-enabled-per-image-by-a-setting-saved-with-the-image-off-by-default) | The workbench is enabled per image, by a setting saved with the image, off by default |
| [DEC-44](#dec-44-scripts-reach-the-images-workbench-through-one-gated-entry-point) | Scripts reach the image's workbench through one gated entry point |
| [DEC-45](#dec-45-every-edit-answers-the-request-a-refused-edit-is-kept-on-the-request) | Every edit answers the request; a refused edit is kept on the request |
| [DEC-46](#dec-46-reactions-and-waits-come-after-the-probe-that-follows-the-end) | Reactions and waits come after the probe that follows the end |
| [DEC-47](#dec-47-the-conversation-block-comes-right-after-the-agent-the-folder-name-goes-last) | The Conversation block comes right after the agent; the folder name goes last |
| [DEC-48](#dec-48-a-lepiter-page-becomes-a-skill-agents-use-it-only-when-the-user-asks) | A Lepiter page becomes a skill; agents use it only when the user asks |
| [DEC-49](#dec-49-the-conversation-to-continue-is-found-with-a-spotter) | The conversation to continue is found with a Spotter |
| [DEC-50](#dec-50-the-agent-and-how-it-runs-are-two-choices) | The agent and how it runs are two choices |
| [DEC-51](#dec-51-the-setup-types-offered-are-a-workbench-setting-per-agent-bedrock-is-hidden-unless-offered) | The setup types offered are a workbench setting per agent; Bedrock is hidden unless offered |
| [DEC-52](#dec-52-codex-is-a-second-agent-kind-with-its-own-files-and-settings) | Codex is a second agent kind with its own files and settings |
| [DEC-53](#dec-53-a-codex-runs-id-and-state-come-from-its-rollout-hooks-only-when-chosen) | A Codex run's id and state come from its rollout; hooks only when chosen |
| [DEC-54](#dec-54-codexs-mcp-tools-are-approved-when-the-run-acts-without-asking) | Codex's MCP tools are approved when the run acts without asking |
| [DEC-55](#dec-55-continuing-a-codex-conversation-resumes-it-by-id) | Continuing a Codex conversation resumes it by id |
| [DEC-56](#dec-56-the-new-session-form-starts-with-the-agent) | The New session form starts with the agent |
| [DEC-57](#dec-57-claude-code-runs-with-one-explicit-claude-folder-the-workbench-writes-claude-settings-only-when-chosen) | Claude Code runs with one explicit Claude folder; the workbench writes Claude settings only when chosen |
| [DEC-58](#dec-58-the-workbench-has-its-own-repository-loaded-on-demand-its-lepiter-database-registered-explicitly) | The workbench has its own repository, loaded on demand; its Lepiter database registered explicitly |
| [DEC-59](#dec-59-responsibilities-in-the-owning-objects-one-status-in-the-same-words) | Responsibilities in the owning objects; one status in the same words |
| [DEC-60](#dec-60-the-timeline-draws-each-lane-in-one-element) | The Timeline draws each lane in one element |
| [DEC-61](#dec-61-the-user-chooses-the-workbench-folder-it-is-saved-with-the-image) | The user chooses the workbench folder; it is saved with the image |
| [DEC-62](#dec-62-no-code-moves-between-images-a-sessions-own-epicea-work-stays-in-its-image) | No code moves between images; a session's own Epicea work stays in its image |
| [DEC-63](#dec-63-stop-saves-when-it-can-stopping-without-saving-is-an-action) | Stop saves when it can; stopping without saving is an action |
| [DEC-64](#dec-64-an-operation-runs-a-plan-of-typed-actions) | An operation runs a plan of typed actions |
| [DEC-65](#dec-65-a-plan-is-stale-when-an-operation-was-admitted-since-or-a-fact-it-read-changed) | A plan is stale when an operation was admitted since, or a fact it read changed |
| [DEC-66](#dec-66-the-undo-is-journaled-before-each-step-undo-plan-again-retry-and-accept-as-is-are-the-repairs) | The undo is journaled before each step; Undo, Plan again, Retry and Accept as is are the repairs |
| [DEC-67](#dec-67-the-journal-is-the-required-record-of-a-target) | The journal is the required record of a target |
| [DEC-68](#dec-68-the-plan-id-is-the-idempotency-key-no-request-keys) | The plan id is the idempotency key; no request keys |
| [DEC-69](#dec-69-the-workbench-image-renders-the-agent-configuration-the-agent-image-writes-it) | The workbench image renders the agent configuration; the agent image writes it |
| [DEC-70](#dec-70-beacon-files-are-on-by-default-the-journal-is-always-written-and-no-beacon-file-is-deleted) | Beacon files are on by default, the journal is always written, and no Beacon file is deleted |
| [DEC-71](#dec-71-the-agent-image-startup-is-an-operation-behind-gtlagentimagestartup) | The agent-image startup is an operation behind GtLAgentImageStartup |
| [DEC-72](#dec-72-lifecycle-hooks-answer-actions) | Lifecycle hooks answer actions |
| [DEC-73](#dec-73-a-host-seam-macos-and-linux-windows-refuses-through-it) | A host seam: macOS and Linux; Windows refuses through it |
| [DEC-74](#dec-74-renames-are-done-on-the-tonel-files) | Renames are done on the Tonel files |
| [DEC-75](#dec-75-stored-sessions-are-read-by-gt4llms-shared-layer-which-stops-at-entries) | Stored sessions are read by gt4llm's shared layer, which stops at entries |
| [DEC-76](#dec-76-all-branches-are-read-entries-say-which-are-on-the-latest-side-chains-are-the-subagents-content) | All branches are read; entries say which are on the latest; side chains are the subagent's content |
| [DEC-77](#dec-77-listing-and-viewing-stored-sessions-never-build-an-acp-session) | Listing and viewing stored sessions never build an ACP session |
| [DEC-78](#dec-78-the-installation-changes-at-the-swap-one-operation-protocol-an-atomic-folder-step) | The installation changes at the swap; one operation protocol; an atomic folder step |
| [DEC-79](#dec-79-no-compatibility-names-before-the-first-release) | No compatibility names before the first release |
| [DEC-80](#dec-80-the-examples-of-each-package-are-in-its-examples-package) | The examples of each package are in its examples package |
| [DEC-81](#dec-81-the-format-reset-formats-start-at-1-from-a-new-root-folder) | The format reset: formats start at 1, from a new root folder |
| [DEC-82](#dec-82-a-plan-is-admitted-only-in-the-lease-tenure-it-was-made-in) | A plan is admitted only in the lease tenure it was made in |
| [DEC-83](#dec-83-one-confirmation-one-admission-one-end) | One confirmation, one admission, one end |
| [DEC-84](#dec-84-one-scheduler-one-owner-of-processes-one-problems-list-announcements) | One scheduler, one owner of processes, one problems list, announcements |
| [DEC-85](#dec-85-one-json-checksums-in-the-image-a-smaller-host) | One JSON, checksums in the image, a smaller host |
| [DEC-86](#dec-86-fixed-work-session-ids-the-journal-the-pending-undo-and-the-step-in-their-own-objects) | Fixed work session ids; the journal, the pending undo and the step in their own objects |
| [DEC-87](#dec-87-the-workbench-model-in-parts-one-meaning-per-api-name-the-remote-protocol-in-one-place) | The workbench model in parts; one meaning per API name; the remote protocol in one place |
| [DEC-88](#dec-88-the-ui-in-parts-fields-of-one-protocol-bricks-updater-pages-as-models-one-place-for-text-looks) | The UI in parts: fields of one protocol, Brick's updater, pages as models, one place for text looks |
| [DEC-89](#dec-89-names-for-humans) | Names for humans |
| [DEC-90](#dec-90-the-largest-objects-split-where-a-part-has-a-name-of-its-own) | The largest objects: split where a part has a name of its own |
| [DEC-91](#dec-91-a-kind-carries-its-label-description-and-menu-group-one-plan-per-menu-item-help-on-that-plan) | A kind carries its label, description and menu group; one plan per menu item; Help on that plan |
| [DEC-92](#dec-92-the-work-session-button-in-the-world-toolbar) | The work session button in the world toolbar |
| [DEC-93](#dec-93-the-pages-in-fine-grained-snippets-each-section-under-its-heading) | The pages in fine-grained snippets, each section under its heading |
| [DEC-94](#dec-94-one-chat-in-gt4llm-agentsessions-ui-the-live-part-in-the-workbench) | One chat in Gt4Llm-AgentSessions-UI; the live part in the workbench |
| [DEC-95](#dec-95-one-model-of-turns-the-chat-with-its-run-the-activity-keeps-facts) | One model of turns: the chat with its run; the activity keeps facts |
| [DEC-96](#dec-96-the-gt-release-of-a-new-agent-image-is-a-rule-the-latest-this-images-or-a-tag) | The GT release of a new agent image is a rule: the latest, this image's or a tag |
| [DEC-97](#dec-97-one-rule-of-the-host-finds-the-programs-it-runs) | One rule of the host finds the programs it runs |
| [DEC-98](#dec-98-where-the-agent-runs-is-chosen-at-each-start-and-kept) | Where the agent runs is chosen at each start and kept |
| [DEC-99](#dec-99-a-change-of-run-mode-is-one-operation-refused-under-a-live-run) | A change of run mode is one operation, refused under a live run |
| [DEC-100](#dec-100-the-spec-keeps-the-record-of-every-run-mode-it-used) | The spec keeps the record of every run mode it used |
| [DEC-101](#dec-101-a-profile-names-no-run-mode-the-preferred-run-mode-chooses-it) | A profile names no run mode; the Preferred run mode chooses it |
| [DEC-102](#dec-102-the-language-reaches-claude-code-as-a-setting-in-both-run-modes) | The language reaches Claude Code as a setting in both run modes |
| [DEC-103](#dec-103-a-spec-records-no-profile) | A spec records no profile |
| [DEC-104](#dec-104-claude-codes-memory-is-a-choice-of-each-work-session-passed-as-settings-in-both-run-modes) | Claude Code's memory is a choice of each work session, passed as settings in both run modes |
| [DEC-105](#dec-105-a-shared-memory-folder-is-a-folder-the-workbench-lists-and-never-deletes) | A shared memory folder is a folder the workbench lists and never deletes |
| [DEC-106](#dec-106-the-setting-claude-code-memory-of-new-work-sessions-fills-a-request) | The setting Claude Code memory of new work sessions fills a request |
| [DEC-107](#dec-107-codex-memories-are-on-or-off-per-run-and-kept-per-codex-home) | Codex memories are on or off per run and kept per Codex home |
| [DEC-108](#dec-108-an-agent-folder-holds-one-folder-configuration-the-run-choices-are-each-work-sessions) | An agent folder holds one folder configuration; the run choices are each work session's |
| [DEC-109](#dec-109-a-shared-agent-folder-lives-under-agents-shared-and-no-delete-deletes-it) | A shared agent folder lives under agents-shared and no Delete deletes it |
| [DEC-110](#dec-110-a-shared-or-existing-folder-is-written-once-refresh-configuration-writes-it-again) | A shared or existing folder is written once; Refresh configuration writes it again |
| [DEC-111](#dec-111-codex-in-a-terminal-gets-the-runs-mcp-servers-on-its-command-line) | Codex in a Terminal gets the run's MCP servers on its command line |
| [DEC-112](#dec-112-a-codex-terminal-launch-is-refused-until-another-run-in-its-folder-told-its-id) | A Codex Terminal launch is refused until another run in its folder told its id |

---

### DEC-01 One workbench image per root, held by a lease

- **Decision:** only the holder of `<root>/lease.lock` writes under the root and runs operations. The holder is a
  random id plus the VM session id; it renews the lease in a process of its own, and a stale lease is taken over by a
  rename after a second read. A second workbench image does not activate and shows why it is read-only. The lease is
  the write policy of every journal of the root (DEC-67).
- **Reason:** two writers on one root lose conversations. A pid alone does not tell a copied image apart; the VM
  session id does. Exclusive creation and take-over by rename avoid read-compare-write races.
- **Consequences:** one activation gate; every write checks `allowsWriting`; disabling the workbench withdraws the
  lease (DEC-43), so every check refuses for a disabled workbench; writers inside one image merge descriptors by key.
  The renewal reads the lock, then writes it: a rival that takes a lease it read as stale between the two is written
  over. That window is bounded: the rival writes no line meanwhile, since its `allowsWriting` answers the holder it
  last read outside the UI process, and its next renewal finds the holder's lock and makes it read-only. A renewal
  that leaves the lock missing for a moment would let a newcomer create it, so the renewal keeps it in place. A lock
  taken aside for a check is put back with `link(2)`, which never replaces a lock created meanwhile.
- **In the code:** `GtLWorkbenchLease`, `GtLLockFile`, `GtLLockFile>>#renew:with:`, `GtLLockFile>>#putBack:`,
  `GtLWorkbench>>activate`, `GtLWorkbench>>readOnlyReason`, `GtLPersistedMerge`;
  `GtLAtomicFileExamples>>#aLockPutBackNeverReplacesALockCreatedMeanwhile`.

### DEC-02 Each work session has its own GT image and folder

- **Decision:** a work session is a folder `sessions/<name>/`, which is its identity. It holds the descriptor, the
  installation (or a reference to one used in place) and the logs. The image is a separate GT process the workbench
  image starts.
- **Reason:** parallel tasks need parallel live images; sessions in one image would share one scheduler and one
  namespace, and one crash would end them all. A folder as identity makes the state readable without the workbench
  image.
- **Consequences:** each session costs disk and one VM's memory (`maxRunningImages`); "may I spawn on this
  installation?" and "which VM is mine?" are two questions; destructive steps check fresh state.
- **In the code:** `GtLWorkSession`, `GtLWorkSessionCatalog`, `GtLWorkSessionImageController`, `GtLImageInstallation`,
  `GtLInstallationLock`, `GtLRunningLimit`.

### DEC-03 PharoLink is the control channel

- **Decision:** the workbench image evaluates Smalltalk in the agent image through its PharoLink server, sending only
  literals and clean block sources. Each call has a timeout, runs in a protected process and answers a
  `GtLRemoteResult` (a value, an error or a timeout). After connecting, the channel verifies the image directory and
  the VM session id. The server listens on 127.0.0.1 only.
- **Reason:** PharoLink is what GT uses between images and gives remote objects to inspect. Only literals cross, so an
  older image never meets a workbench class. `PharoLinkRemoteError` is a notification, so `on: Error` alone misses it.
- **Consequences:** a failure is a row problem, never a debugger; driver sources look up classes an older package may
  lack with `Smalltalk at:`; fakes answer the channel in examples; another channel kind is a seam
  (`GtLControlChannelKind`).
- **In the code:** `GtLControlChannel`, `GtLPharoLinkControlChannel`, `GtLPharoLinkChannelKind`,
  `GtLChannelConnector`, `GtLRemoteResult`, `GtLStartPharoLinkAction`, `GtLLoopbackPharoLinkServer`.

### DEC-04 One MCP server per agent image; MCP servers as objects

- **Decision:** every agent image starts gt4llm's MCP server as a startup step; Start MCP server adds another at
  runtime. A run gets one image server, chosen at launch, plus the enabled non-image servers. Servers are
  `GtLMcpServerConfiguration` objects: image servers are derived from the spec's services and never stored, HTTP and
  stdio servers are configured, known servers are declared by a pragma. Secrets appear only as `${NAME}` references.
- **Reason:** a session agent must not get every server, nor the workbench MCP tools (it could stop other sessions),
  nor a literal secret in a file.
- **Consequences:** a per-run MCP file; the image reports its ports back; `GtLImageToolCall` links transcript tool
  calls to the calls the image ran.
- **In the code:** `GtLStartMcpServerAction`, `GtLWorkSessionMcpServer`, `GtLGuardedHttpServer`,
  `GtLMcpServerConfiguration`, `GtLAgentImageMcpServer`, `GtLHttpMcpServer`, `GtLStdioMcpServer`,
  `GtLStartMcpServerPlanner`.

### DEC-05 The transcript is the source of activity

- **Decision:** the monitor reads the agent's transcript incrementally, through gt4llm's session reading layer
  (DEC-75), and builds from its entries the activity, the chat turns, the tool calls, the tokens and the context size.
  For Terminal the context usage is estimated; ACP reports it exactly.
- **Reason:** the transcript is the only complete record for Terminal and ACP alike, and after a restart. A statusLine
  command would replace the user's own; terminal output cannot be parsed. Unknown record types are ignored, because the
  agents add types freely.
- **Consequences:** the reader resets on truncation; an activity snapshot is persisted so a row is right after a
  restart; the agent version is recorded per run.
- **In the code:** `GtLAgentActivityBuilder`, `GtLTranscript`, `GtLAgentActivity`, `GtLContextUsage`,
  `GtLWorkbenchMonitor`.
- **Status:** the same batches grow the chat of the transcript, gt4llm's `GtLSessionChat`, whose turns and tool calls every view reads (DEC-94, DEC-95); the activity keeps only facts: title, tokens, context size, the running tool, the first prompt, counts.

### DEC-06 Hooks drop records into a registry folder

- **Decision:** the agent kind's required hooks (SessionStart, UserPromptSubmit, Stop, Notification, SessionEnd) are
  list elements of the agent folder's Claude settings. Each writes its input atomically to
  `<root>/registry/<launchId>.<event>.<epoch>-<pid>.json`, with the command of the host's shell dialect (DEC-73). Only
  the lease holder's monitor consumes them.
- **Reason:** a file drop needs nothing running on the workbench side, survives a workbench restart and works for
  Terminal and ACP alike; a callback would need the workbench image up and a port; the transcript alone cannot tell
  "needs permission".
- **Consequences:** records are keyed by launch id, one per process, so an ACP run uses its own adapter process; hook
  records are a lenient part of the image contract; hook elements are owned element by element (DEC-21).
- **In the code:** `GtLClaudeCodeAgentKind>>hookEntriesForRegistry:shell:`,
  `GtLClaudeCodeAgentKind>>eventKindOfHookNamed:data:`, `GtLShellDialect`, `GtLAgentEvent`,
  `GtLImageContract class>>hookRecordFormat`.

### DEC-07 The workbench image is never saved; state lives in files

- **Decision:** everything the workbench image needs after a restart is a file under the root or a session folder:
  descriptors, journals, categories, settings, the lease. At start it resets what a snapshot brought back, scans, sweeps
  the trash and adopts running images.
- **Reason:** state in the image is lost at a crash and tied to one image; files can be read by another image, a person
  or an agent.
- **Consequences:** where the workbench is enabled, `GtLWorkbenchEnablement>>#resetAfterImageStart` runs at every
  start; Start cards rebind on `GtLWorkbenchActivated`; only the enablement and the chosen folder are saved with the
  image (DEC-43, DEC-61); the journal rebuilds the operations for the views.
- **In the code:** `GtLWorkbenchEnablement>>#resetAfterImageStart`, `GtLWorkbenchActivated`,
  `GtLWorkSessionOperationTarget>>#operations`.

### DEC-09 Only the monitor probes; everything else reads cached facts

- **Decision:** one background worker per workbench probes ports, status files, identities, channels and pulses,
  consumes hook records and reads transcripts, each probe in a protected process at a background priority. Views,
  gates and the workbench MCP tools read only the immutable `GtLWorkSessionProbe` it cached; the facts of a plan are
  lazy reads of it (DEC-65). Destructive steps check fresh state themselves.
- **Reason:** probing from views or tool requests would freeze the UI or the workbench agent's calls; several probing
  processes would race on the same files.
- **Consequences:** the status can be a few seconds old; the background priority stays below the UI's; the monitor
  announces only real changes.
- **In the code:** `GtLWorkbenchMonitor`, `GtLWorkSessionProbe`, `GtLWorkSessionStatus`.

### DEC-10 A spec snapshot; profiles only pre-fill a request

- **Decision:** a request copies a profile's template once and the user edits the copy. Create resolves it into a
  `GtLWorkSessionSpec`, saved in `session.json` and never rebuilt from the profile. The New session form and
  `launchWorkSession` without a profile name start from one profile, the quick-start one: the first that is fast to
  provision and has no problems (a release), else the first profile. `listProfiles` marks it with `isQuickStart`.
- **Reason:** a stored profile name would change or break old sessions when the profile changes; fixed profiles are
  too rigid. One default for the person and the agent means one answer to "which profile do I get"; a local build
  takes minutes and a gigabyte, so it is chosen on purpose.
- **Consequences:** every form field is a request edit, so a script can make the same request; the spec carries every
  strategy as data (DEC-14). The Create plan of a request with problems is refused at once with the reason Create
  gives, offers no Run, and `launchWorkSession` refuses the same request with that reason
  (`GtLWorkSessionCreatePlan>>#setRequest:operation:`).
- **In the code:** `GtLWorkbenchProfile`, `GtLWorkSessionRequest`, `GtLWorkSessionSpec`, `GtLWorkSessionCreatePlan`,
  `GtLWorkbench>>#quickStartProfile`; `GtLWorkbenchMcpToolsExamples>>#launchWithoutAProfileNameUsesTheQuickStartProfile`.
- **Status:** a spec holds no profile name or digest (DEC-103), and a profile names no run mode: the request takes the Preferred run mode setting (DEC-101).

### DEC-11 Agent images carry self-contained agent-image packages

- **Decision:** `Gt4Llm-Workbench-AgentImage`, with `Gt4Llm-Host` and `Gt4Llm-Operations` below it, holds everything
  that runs in an agent image (descriptor, strategies, session file formats, startup, agent-folder core, ACP driver, the
  replay of the session's own Epicea work) and uses nothing of the other workbench packages. Host and Operations name
  no class of gt4llm. Methods that need a work session are workbench-package extensions.
- **Reason:** one package for both sides would load UI and workbench code into every image. With the agent-folder core
  in the agent-image package, the agent image writes the configuration the workbench renders (DEC-69) alone.
- **Consequences:** the guard examples `agentImagePackagesNeedNoOtherWorkbenchPackage` and
  `agentImageExportHoldsEveryPackageItNeeds`; agent-image code runs on v1.1.721; the bootstrap loads the agent-image
  packages (read from the baseline by `GtLWorkbenchPackages`) and the spec's client packages with one
  `MCMultiPackageLoader`.
- **In the code:** `GtLAgentImageStartup`, `GtLAgentFolder`, `GtLAcpSessionDriver`, `GtLStartupScript`,
  `GtLBootstrapExport`, `GtLWorkbenchPackages`.

### DEC-12 Every durable JSON file has its own format

- **Decision:** every versioned file declares a `GtLFileFormat` with `<gtLJsonFormat: #durable|#record|#lenient>` and
  an integer version. Durable files go through `GtLJsonFile`: unknown keys are kept at every level, and a newer file is
  read-only. Status files and hook records are read leniently. A journal line is a record of its own format
  (`GtLJournal class>>#lineFormat`). Beacon files have no version (DEC-70).
- **Reason:** STON raises on unknown keys and NeoJSON drops them; LeJsonV4 has one global type namespace and ties the
  files to Lepiter; files evolve separately; an older reader cannot tell a harmless new key from one whose loss changes
  behaviour, so a newer file is never written over.
- **Consequences:** the model reads the current format only; the Formats view lists every file; a guard example
  requires every `formatVersion` writer to take its version from a declared format. Every format is at version 1
  (DEC-81).
- **In the code:** `GtLFileFormat`, `GtLJsonFile`, `GtLFormatReading`, `GtLUnknownKeys`, `TGtLKeepsUnknownKeys`,
  `GtLWorkbench>>gtFormatsFor:`.

### DEC-14 Persisted strategies carry stable types, never class names

- **Decision:** a strategy record is `{"type": …, parameters}`. Types are per role (image source, agent kind, run mode,
  code policy, action…), declared by each class (`jsonType`); a role with a single class writes no type; a record can
  carry its own `typeVersion`. Client types use a `vendor.name` namespace. A record no class reads stays verbatim as a
  `GtLUnresolvedRecord`; an action, as a `GtLUnresolvedAction`. No type has aliases.
- **Reason:** global type names are long and cannot check that a record fits its slot; a type derived from the class
  name only moves the problem; a verbatim unknown record survives a round trip.
- **Consequences:** every persisted class declares its type, which a guard example checks; the Record types view; a
  client subclass without a type keeps its class name and reads back only while loaded.
- **In the code:** `GtLTypedRecord`, `GtLRecordTypes`, `GtLUnresolvedRecord`, `GtLUnresolvedAction`.

### DEC-15 Three port ranges, one per service kind

- **Decision:** `mcpPortRange` (8300–8349), `controlPortRange` (9300–9349) and `otherPortRange` (9400–9449, client
  daemons and other services); one table maps kind to range (`portRangesByKind`); the monitor probes every range.
- **Reason:** one dictionary setting does not fit the settings editor; larger ranges make the monitor probe more.
- **Consequences:** a typed port stays where it was typed, even outside its range; the workbench MCP tools' port is
  never given to a session (rule 37).
- **In the code:** `GtLWorkbenchSettings>>portRangesByKind`, `GtLPortAllocator`, `GtLPortRangeSettingType`.

### DEC-16 Ports are claimed by every work session until Delete

- **Decision:** a new port skips the ports of every work session: reserved, bound, or recorded in a stopped or
  read-only descriptor. At Start a session keeps its recorded ports unless another live session holds one; Delete frees
  them. A port plan in `session.json` gives the image a fallback within its range.
- **Reason:** moving ports at each start breaks agent configurations that name a port; releasing them at Stop leads to
  collisions at the next Start.
- **Consequences:** a workbench restart re-reserves the ports of live images; a conflict is a state, fixed by
  Reallocate ports; the Ports view shows shared claims.
- **In the code:** `GtLPortAllocator`, `GtLPortClaim`, `GtLPortPlan`, `GtLAgentImageStartup>>candidatePortsFor:`,
  `GtLAgentImageEnvironment`.

### DEC-17 Claude setups are strategies: None, Bedrock

- **Decision:** `GtLClaudeSetup` is a strategy: its `claudeFolder` is the Claude folder (DEC-57) and its class is the
  Claude settings written for the session: None (`GtLNoSettingsClaudeSetup`, the default, writes nothing; the provider
  is the Claude folder's and the agent folder's own) or Bedrock (`GtLBedrockClaudeSetup`). It decides the keys written,
  the variables set and removed, and the trust file. Clients add subclasses.
- **Reason:** a boolean "Bedrock or not" leaves no room for gateways or other providers; with None no workbench key
  wins over a folder someone else writes.
- **Consequences:** transcripts and trust follow the setup's Claude folder; a setup does not change on an existing
  session; the form offers the setups the setting `claudeSignInTypes` lists (DEC-51); Log in is offered for None.
- **In the code:** `GtLClaudeSetup`, `GtLBedrockClaudeSetup`, `GtLAbstractBedrockClaudeSetup`,
  `GtLNoSettingsClaudeSetup`, `GtLClaudeLogin`.

### DEC-18 Bedrock is written into the agent folder; defaults come from the workbench and `~/.aws/config`

- **Decision:** `GtLBedrockClaudeSetup` writes `CLAUDE_CODE_USE_BEDROCK`, the AWS profile and region, the model id per
  family and `awsAuthRefresh` as owned keys of `.claude/settings.local.json`, only when the request chooses Bedrock. A
  missing value comes from the workbench's Bedrock settings, then `~/.aws/config` (`GtLAwsConfiguration`: the only
  profile, else the first SSO one, else default), then the model ids of the region.
- **Reason:** the process environment does not have the values in the normal case; the local settings file wins over
  `settings.json` and personal values belong in it; owned keys can be removed again; defaults let a session start at
  once.
- **Consequences:** Claude Code started by hand in the folder reaches Bedrock too; a folder that turns Bedrock off is a
  conflict the request refuses; the form can make a request's values the workbench's Bedrock settings.
- **In the code:** `GtLBedrockClaudeSetup`, `GtLAwsConfiguration`, `GtLClaudeFolderSettings`,
  `GtLClaudeSettingsEntry`, `GtLWorkbenchSettings>>bedrockSetup`, `GtLWorkbench>>useBedrockSettingsOf:`.

### DEC-19 Claude settings are one explicit object

- **Decision:** `GtLClaudeCodeSettings` holds the model, the context size (default, 1M or 200K), effort, ultracode,
  permission mode and language, and turns them into Terminal flags and `--settings`, ACP request entries and options,
  and environment entries. Defaults are not passed, except language and permission mode unless left to the agent
  folder. A Terminal change applies at the next run; a live ACP change is sent to the session and kept for the next run.
- **Reason:** two context values cannot ask for 200K; the adapter has no option for the language, so the ACP language
  is a Claude Code setting of the launch; a model the adapter rejects fails the start, since a session silently on
  another model is easy to miss.
- **Consequences:** the header's properties expander; the transcript records effort and mode.
- **In the code:** `GtLClaudeCodeSettings`, `GtLClaudePermissionMode`, `GtLClaudeModelChoice`,
  `GtLAcpSessionProperties`, `GtLNextRunProperties`.
- **Status:** the language reaches Claude Code as a setting in both run modes (DEC-102).

### DEC-20 MCP delivery is a choice, strict by default

- **Decision:** `GtLMcpDelivery` of Claude Code has three values: the run's file with `--strict-mcp-config` (the
  default), the run's file without strict, and the agent folder's `.mcp.json`, rewritten before each launch in a
  per-session group. Through ACP strict is a Claude Code option of the request (an agent image whose gt4llm cannot pass
  it runs not strict, with a note). Codex has two deliveries: only the run's servers, with Codex's own turned off for the
  run (the default), or the run's and Codex's own (DEC-52). HTTP servers may name a `headersHelper`.
- **Reason:** only strict would block some setups; only `.mcp.json` would let user-scope servers in and break shared
  folders.
- **Consequences:** a server a delivery cannot carry is refused with that delivery's remedy; a request refuses a
  delivery its agent does not offer in its run mode; a shared folder with folder delivery is refused unless server
  names differ.
- **In the code:** `GtLMcpDelivery`, `GtLStrictRunMcpDelivery`, `GtLRunMcpDelivery`, `GtLFolderMcpDelivery`,
  `GtLCodexTurnsOffItsOwnMcpDelivery`, `GtLCodexMcpDelivery`, `GtLMcpDelivery>>#headersHelperRemedy`,
  `GtLAgentKind>>#useMcpDeliveryChoice:among:in:`.

### DEC-21 The agent folder is written key by key, with ownership records

- **Decision:** structured files (`.claude/settings*.json`, `.mcp.json`) are written key by key, list keys element by
  element; whole files are recorded with their digest. Each writer has its own record: the folder's configuration, the
  workbench groups (what a launch writes), one `GtLImageAgentFolderRecord` per session and image writer. A key or file
  the user changed, or the folder sets itself, is kept. Every write starts from the manifest on disk; a stale save is
  refused.
- **Reason:** whole-file writes destroy user edits and other writers' keys; one record per writer keeps one writer per
  record.
- **Consequences:** Refresh configuration tells stale from edited; Delete removes only what its records own; two
  records writing the same entry co-own it (rule 33).
- **In the code:** `GtLAgentFolder`, `GtLAgentFolderManifest`, `GtLAgentFolderRecord`, `GtLImageAgentFolderRecord`,
  `GtLClaudeSettingsFile`, `GtLClaudeSettingsListEntry`, `GtLAgentConfigurationPlan`, `GtLRefreshConfigurationPlanner`.

### DEC-22 A Claude Code conversation is continued by copying its transcript

- **Decision:** at Create, before any process starts, the latest `<id>.jsonl` and its sidecar folder are copied into
  the new agent folder's project in the session's Claude folder (DEC-57), the only folder searched. The conversation
  records its `origin`. Terminal resumes with `--resume`; ACP loads the id. A Codex conversation is resumed by id
  instead (DEC-55).
- **Reason:** resuming in place across folders gives wrong paths; moving the file takes it from its folder; with a copy
  the computed path, the hook path and the writes agree.
- **Consequences:** a failed copy starts nothing and Retry copies again; Delete keeps the copy; a conversation a work
  session owns is refused, since it is continued there.
- **In the code:** `GtLClaudeFolderConversations`, `GtLClaudeFolder`, `GtLClaudeConversationToContinue`,
  `GtLImportConversationAction`, `GtLClaudeCodeAgentKind>>importConversation:into:`,
  `GtLWorkSessionRequest>>continueConversation:`.

### DEC-23 For ACP, other copies are set aside, never deleted

- **Decision:** an ACP continue renames the other copies of the conversation to
  `<id>.superseded-<yyyymmdd-hhmm>.jsonl`, a pattern gt4llm and Claude skip; `keepsOriginalTranscript` leaves them.
  Terminal only copies.
- **Reason:** the adapter replays the first copy it finds; deleting would delete the user's files, and renaming the
  project folder would affect other conversations.
- **Consequences:** copies no work session owns are renamed too (section 7 of `PLAN.md`).
- **In the code:** `GtLClaudeConversationToContinue`, `GtLWorkSessionRequest>>keepsOriginalTranscript:`,
  `GtLWorkSessionRequest>>setsAsideOtherTranscripts`.
- **Status:** a change of run mode to ACP, and a start through ACP in another run mode, set the other copies aside by the same rule (DEC-99).

### DEC-25 Folders are named by time, not by title

- **Decision:** session and agent folders are `session-<yyyymmdd>-<hhmm>-<4 base-36>`, whatever the title; the title
  (or the agent's own) is shown. An explicit folder name (`[a-z0-9-]`, at most 64) uses `GtLExplicitNamingPolicy`, is
  compared case-folded and in Claude's slug form, and is refused when it exists. Folders are created exclusively.
- **Reason:** slugs of titles collide and change meaning with the title; a time stamp sorts and tells when a session
  began.
- **Consequences:** naming policies are not persisted, so they have no type; the folder name is the form's last
  section (DEC-47).
- **In the code:** `GtLWorkSessionNamingPolicy`, `GtLExplicitNamingPolicy`, `GtLClaudeFolder class>>#slugOfPath:`,
  `GtLWorkSessionRequest>>folderName:`.

### DEC-28 The agent image code policy

- **Decision:** the field Agent image code, `GtLCodePolicy`, has three values: Take the workbench image's code
  (`workbenchImage`), Take it if newer (`newer`, the default) and Keep its own code (`own`). One load decision, plain
  code answering `#load`, `#keep` or `#refuse`, runs in `startup.st` before any workbench code; the workbench image
  evaluates the same rule for the form and for validation. Images are compared by
  `GtLAgentImageStartup class>>codeVersion`; Take it if newer never replaces the image's code by the same or a lower
  version. Keep its own code keeps only code of `GtLOwnCodePolicy class>>#oldestOwnCodeVersion` (7) or above and
  refuses the rest with one text built in the image (`GtLCodePolicy>>#refusalTextSource`). Take the workbench image's
  code loads over newer code too, on purpose. A copy of the workbench image takes the workbench image's code by
  default, so its unsaved changes reach the copy.
- **Reason:** an older release cannot read what the workbench image writes, so keeping its code cannot be the default;
  a digest cannot order versions; a refusal built in the image can name the image's version, so the startup failure
  and the validation say the same sentence. The labels say what happens to the agent image.
- **Consequences:** keeping is per package, so client packages still load; Keep its own code is refused before the
  start for an image known to have no or older code; Change agent image code works on stopped sessions;
  `GtLWorkbenchImageGtBase` tells which releases carry no workbench code; kept code is supported only from the same
  build. The code version is the number of the image-side protocol of the agent-image packages (what the workbench
  image relies on in the image: the descriptor it reads, the status and files it writes, the sources evaluated
  through the channel), raised by one when that changes. It is 7, and 7 is also the oldest own code version:
  versions 1 to 5 name code that reads files of the formats before the reset (DEC-81), and 6 code whose startup class
  has another name (DEC-89); neither reads what this code writes.
- **In the code:** `GtLCodePolicy`, `GtLWorkbenchImageCodePolicy`, `GtLNewerCodePolicy`, `GtLOwnCodePolicy`,
  `GtLAgentImageCode`, `GtLStartupScript>>#codePolicySource`, `GtLChangeCodePolicyPlanner`;
  `GtLCodePolicyExamples>>#codePoliciesSayWhatTheyDoWithTheImagesCode`,
  `GtLWorkbenchCodePolicyExamples>>#ownCodeBelowTheOldestOwnVersionIsRefusedWithItsVersion`.

### DEC-29 No Claude and no images on CI; fakes of the outside world

- **Decision:** every behaviour has an example at the user's level that runs the real code against
  `GtLWorkbenchSystem` fakes: a fake operating system (`GtLFakeHost` on each system's host, with
  `GtLFakeWorkbenchProcesses`), fake channels and ACP image, a fake clock and poller, memory file systems and a script
  agent. Live checks are `<noTest>` examples, run by hand on a throw-away root.
- **Reason:** the fakes model the OS contract (pid, status and exit files, ports), so the strategies' real command
  lines run; mocks of single methods would not; live-only tests leave CI blind.
- **Consequences:** the seams are injected per workbench; the fakes must behave like the real code; tab reopen and ACP
  replay are covered live only; examples never enable the image's own workbench but put an enablement of their own in
  place for their own process (`GtLWorkbenchEnablementVariable`); every script of the documentation is an example
  (`GtLWorkbenchScriptingExamples`).
- **In the code:** `GtLWorkbenchSystem`, `GtLFakeWorkbenchProcesses`, `GtLFakeAcpImage`, `GtLFakeChannelConnector`,
  `GtLScriptAgentKind`.

### DEC-30 One window choice of three values

- **Decision:** `GtLWindowChoice` has three values over the spec's `vmMode` and `initialWorlds`: a GT window, no window
  (interactive, open one later) and headless. Open a GT window opens a marked world, and the ACP tab through a step of
  the run mode. A stopped headless session gets Start with a GT window.
- **Reason:** an explicit step is testable, unlike a world watcher that opens the tab; a closed catalogue fits two spec
  fields no client extends.
- **Consequences:** ACP runs without a world (DEC-31); the launch tool takes a `window` argument.
- **In the code:** `GtLWindowChoice`, `GtLOpenAGtWindowPlanner`, `GtLAcpRunMode>>addOpenGtWindowActionsTo:host:`,
  `GtLOpenAcpTabAction`, `GtLOperationKind class>>startWithAGtWindow`.

### DEC-31 Permissions and questions can be answered from the workbench

- **Decision:** while no ACP tab shows them, the live run's pending permission requests, subagent requests and
  questions are listed through the channel and answered from the Requests page with the Answer the agent operation,
  each to the run that asked. Headless ACP is allowed in every permission mode; a form note says when prompts will
  wait.
- **Reason:** the workbench image can always answer, since every agent image loads the agent-image package, which
  lists the requests.
- **Consequences:** the workbench agent has no MCP tool for this yet.
- **In the code:** `GtLPendingAgentRequests`, `GtLPendingAgentRequestsElement`, `GtLPendingPermission`,
  `GtLPendingQuestion`, `GtLPermissionAnswer`, `GtLQuestionAnswer`, `GtLAcpSessionDriver`.

### DEC-32 Terminal and ACP are both run modes of one API

- **Decision:** `GtLAgentRunMode` subclasses launch and control runs: Terminal, ACP inside the agent image, detached,
  none. Terminal pre-assigns the conversation id; ACP captures the adapter's. Liveness is alive, gone or unknown, and
  only gone ends a run. The ACP adapter is pinned and installed once per version, with its bundled agent. ACP Continue
  is a new adapter run that loads the conversation, refused while the agent works.
- **Reason:** the adapter overrides a pre-assigned id; treating unknown as ended would end runs during a slow probe;
  the user's installed CLI through ACP would couple versions.
- **Consequences:** capabilities (`canContinue`, `canSendInput`, `hasProcess`) feed the gates; the ACP driver lives in
  the agent-image package.
- **In the code:** `GtLAgentRunMode`, `GtLTerminalRunMode`, `GtLAcpRunMode`, `GtLDetachedRunMode`,
  `GtLNoAgentRunMode`, `GtLAcpAdapter`, `GtLAcpSessionDriver`, `GtLAgentLiveness`.
- **Status:** the run mode is chosen at each start and kept (DEC-98); a change of run mode is refused while a run is alive or of unknown liveness (DEC-99); the spec keeps the ACP adapter pin across changes (DEC-100); the language reaches Claude Code as a setting in both run modes (DEC-102).

### DEC-33 The agent is not hard-coded

- **Decision:** `GtLAgentKind` is a strategy: configuration files, command lines, identity mode, data location,
  activity reader, trust, continuable conversations, ACP client and adapter, setup types and form sections.
  `GtLCodingAgentKind` holds what a coding agent's command-line program has: its own settings and its setup. Claude
  Code and Codex are the real kinds; a script kind runs the whole path in examples. A new agent is a new subclass; no
  code outside the kinds tests which agent runs.
- **Reason:** a kind seam with a second, script implementation keeps the core honest, so a second agent needs a new
  kind, not a new core.
- **Consequences:** agent-specific objects (settings, setup types, MCP deliveries, transcript readers, conversation
  stores) and the nouns their shared texts use (`setupTypeNoun`) live on their kind; the form asks the kind for its
  sections (DEC-56).
- **In the code:** `GtLAgentKind`, `GtLCodingAgentKind`, `GtLClaudeCodeAgentKind`, `GtLCodexAgentKind`,
  `GtLScriptAgentKind`, `GtLExampleWorkbenchAgentKind`.

### DEC-34 Secrets are never written; HOME is never inherited

- **Decision:** the spec stores environment variables by name and source. Values are resolved at launch into a 0600
  file in a 0700 private folder per root, which the agent's wrapper reads and deletes before the agent starts. Traces
  and journals keep names only; MCP secrets are `${NAME}` references; the trace of a remote call keeps its source
  without string literals. The agent's HOME is the account's home from the user database, or the `agentHome` setting.
- **Reason:** values in the descriptor or the wrapper would leak into the root; an inherited `$HOME` breaks headless
  and copied workbench images.
- **Consequences:** the Environment view shows sources, never values; leftover environment files are swept at
  activation; a run through ACP sends the environment to the agent image as a literal of the start call. An agent
  inherits none of the variables Claude Code sets for the processes it starts, when the workbench image runs under
  Claude Code (`GtLCommand class>>#harnessVariablesIn:`): `CLAUDECODE`, `AI_AGENT`, `CLAUDE_PID` and the names
  beginning with `CLAUDE_CODE_` or `CLAUDE_AGENT_SDK`, and the session's choices `CLAUDE_EFFORT` and
  `ENABLE_PROMPT_CACHING_1H` only when the image runs under a Claude Code session (one of the variables that name
  Claude Code is set, `GtLCommand class>>#harnessMarkerNames`, also `CLAUDE_AGENT_SDK_VERSION` of the Claude Agent
  SDK; `AI_AGENT` alone says only that some agent runs it), since a person may export them; a variable a person sets to configure Claude Code,
  such as `CLAUDE_CONFIG_DIR`, is kept.
- **In the code:** `GtLAgentEnvironmentVariables`, `GtLResolvedEnvironmentVariable`, `GtLAgentEnvironmentFile`,
  `GtLAgentWrapperScript`, `GtLAccountService`, `GtLWorkbench>>privateDirectory`, `GtLTraceRemoteCall`.

### DEC-35 The image and the workbench image share a versioned contract

- **Decision:** the files an agent image writes for the workbench image (status, hook records, image manifest, pulse,
  interrupt report, baselines, apply reports) and those it reads (`session.json`, the ACP request,
  `agent-configuration.json`, `changes/sent.json`, the interrupt request) form `GtLImageContract`, one part per declared
  format plus the code version. The status writes the contract. A workbench image reads a newer status leniently; the
  driver refuses a newer ACP request; Delete refuses a newer image manifest.
- **Reason:** reading by trial hides incompatibilities; one global version would force both sides to upgrade together.
- **Consequences:** a newer file is read-only (DEC-12); code below code version 7 has no contract, so Keep its own code
  refuses it and the other choices load the workbench image's code over it.
- **In the code:** `GtLImageContract`, `GtLImageContractPart`, `GtLStartupStatus`,
  `GtLAcpSessionDriver class>>requestFormat`.

### DEC-36 Destructive actions rename to trash first and refuse to lose work

- **Decision:** Delete and Refresh check fresh state, then rename the folder into `trash/` with a marker; that rename is
  the commit point. Then they finish, removing links as links. Work that exists nowhere else (uncommitted or unpushed
  git work, the image's own Epicea work) refuses the operation, or a person confirms the plan with the list (DEC-83).
  The lease holder's sweep finishes interrupted deletes. Kill never saves and says what it loses.
- **Reason:** deleting in place leaves half-deleted rows after a crash; people confirm and agents and scripts are
  refused, so no separate "Delete and discard" is needed.
- **Consequences:** the row leaves the scan at once; an agent folder another session uses is never touched, nor a
  shared agent folder (DEC-109); Delete
  unused is one operation whose children are the Deletes of the previewed plans, each checking again that its work
  session was not used since.
- **In the code:** `GtLDeletePlanner`, `GtLDeleteFinishPlanner`, `GtLMoveSessionToTrashAction`,
  `GtLKeepBeaconFilesAction`, `GtLWorkSessionDeletion`, `GtLTrashEntry`, `GtLSafeDeletion`, `GtLRepositoryWork`,
  `GtLDeleteUnusedElement`.

### DEC-37 Work sessions keep running when the workbench image quits

- **Decision:** when the workbench image quits, running sessions keep running and the next start adopts them. The
  setting `stopWorkSessionsOnQuit` or the one-shot `stopAllAtNextQuit` makes the quit run Stop all first. The
  one-shot is turned off only once Stop all has run, so a quit cut during its Stop all keeps it for the next quit.
- **Reason:** stopping everything at every quit loses running work and makes restarts costly.
- **Consequences:** adoption by identity and VM session; reservations of live images are restored; Stop all is one
  behaviour behind every entry point; disabling applies the same quit policy (DEC-43).
- **In the code:** `GtLWorkbenchActivation>>shutDown`, `GtLWorkbenchActivation>>#applyQuitPolicy`, `GtLStopAll`,
  `GtLWorkbenchSettings`, `GtLWorkbench>>gtQuitPolicyFor:`;
  `GtLWorkbenchActivationExamples>>#aQuitCutDuringItsStopAllKeepsTheOneShotOverride`.

### DEC-38 Workbench MCP tools read cached facts and never lose work

- **Decision:** the workbench MCP tools server serves only the workbench tools: list, launch, start, send a prompt,
  stop, wait, shut down, delete, update, stop the image. They never call an agent image; they answer from cached facts,
  and mutating tools only submit operations. A plan that needs confirmation is refused with what it would lose. The
  completion signal is `agentState` waitingForYou with `lastAnswer`.
- **Reason:** named tools are clearer to an agent than one generic tool; the workbench agent never throws work away, so
  there is no argument that accepts a loss and no tool that confirms a plan.
- **Consequences:** a refusal answers the reason the runner gives ("busy with …", "… needs a confirmation: …",
  "already submitted: …", "the plan is stale: …"); an unknown work session id or profile name answers an error with
  that key (`workSessionId`, `profileName`) and where the known ones are listed; arguments that exclude each other
  (`releaseTag` with `existingInstallation`, `noAgent` with `agent`) are refused, and `prompt` is needed only for a
  work session with an agent. The tool that starts a stopped work session's image is `startImage`, as in the UI and
  beside `stopImage`; neither starts nor stops the agent. Summaries have LLM data views; the tools reach the workbench
  through the gated entry point (DEC-44); `waitUntilWorkSession` uses the work session's waits (DEC-46).
- **In the code:** `GtLWorkbenchMcpToolsService`, `GtLWorkbenchMcpTool`, `GtLWorkSessionOperationTool`,
  `GtLWorkSessionSummary`, `GtLWorkbenchAgent`.

### DEC-39 Extension points are generic; client code stays in the client

- **Decision:** a client extends the workbench through pragmas (profiles, layouts, operation kinds, cards, known MCP
  servers, form choices) and subclasses (image sources, Claude setups, writers, startup steps, lifecycle hooks, naming,
  worker exports, hosts), with its own `vendor.name` types. A lifecycle hook answers typed actions at the points of a
  plan (DEC-72); a type two classes of a role name is refused. A client layout decides the root only while no folder is
  chosen and `GTL_WORKBENCH_ROOT` is not set (DEC-61). Client-shaped examples prove each point.
- **Reason:** copying a client's mechanisms into the workbench would make it client-specific.
- **Consequences:** the form shows a choice by its `formLabel`; example-only choices appear only on workbenches that
  name them; client writers have no form fields; a client's own New session UI is built on the request API (DEC-45),
  and the client's material stays outside the repository.
- **In the code:** `GtLFormChoices`, `GtLExampleImageConfigurationWriter`, `GtLExampleDaemonHook`,
  `GtLExampleSnapshotHook`, `GtLExampleEveryPointHook`, `GtLExampleGatewayClaudeSetup`, `GtLExampleOtherHost`,
  `GtLWorkbenchSystem>>exampleFormChoiceClasses:`.

### DEC-40 Instructions come from a Lepiter page

- **Decision:** the instructions part takes its text from a Lepiter page found by title, by default "Agent Workbench
  session instructions". The text becomes the agent's rules file; the pages it links to as `[[Page title]]` are named
  there for the agent to read in the image. The form can create the page from the default text.
- **Reason:** a free-text field would duplicate the pages and drift; copying the linked pages makes two copies.
- **Consequences:** the part keeps the text as the fallback the page is created from; the spec keeps the text
  resolved at Create.
- **In the code:** `GtLInstructionsPart`, `GtLInstructionsPage`, `GtLWorkbenchProfile class>>defaultInstructionsPageTitle`.

### DEC-41 A Start card and a model-first UI

- **Decision:** every object has views that answer its questions, and actions where they help. The entry points are
  the Start card (`gtLWorkbenchCard`), the Workbench tool with a narrow Sessions list, and the work session tool with a
  tinted header (title, badge, context %, header buttons, Lifecycle, Actions), Details and Properties expanders, and
  the Chat tab first. Status badges use reserved colours no session colour uses.
- **Reason:** the user reads a session at a glance and acts from where they look; a pinned menu keeps the item states
  it opened with, so the gate is checked again at click.
- **Consequences:** UI choices are pinned by scripter examples; clients add cards by pragma; the Start card exists only
  while the workbench is enabled (DEC-43); answers are shown as Markdown; a trace command has a Command line view.
- **In the code:** `GtHomeMultiCardGetStartedSection>>gtLWorkbenchCard`, `GtLStartCardElement`,
  `GtLWorkbenchPhlowTool`, `GtLWorkSessionTool`, `GtLWorkSessionHeaderElement`, `GtLStatusBadge`, `GtLPinnableMenu`.
- **Status:** the header's buttons and the two menus follow DEC-91.

### DEC-42 Stop saves only through a verified channel; unsaved work is kept

- **Decision:** Stop image saves the image only when it is ready behind a verified control channel; otherwise it quits
  without saving and keeps the session's own Epicea work of that VM session for the next start. Stop without saving is
  its own action (DEC-63). Kill keeps what Epicea wrote, and its plan says so.
- **Reason:** never saving loses in-image state such as open tools; always saving can hang on a stuck image.
- **Consequences:** carried and unsaved changes are replayed at start, once per file; an image that saves is never
  killed (rule 30).
- **In the code:** `GtLStopImagePlanner`, `GtLKillImagePlanner`, `GtLKeepUnsavedWorkAction`, `GtLUnsavedWork`,
  `GtLCarriedWork`, `GtLSentChanges`, `GtLHeldChanges`.

### DEC-43 The workbench is enabled per image, by a setting saved with the image, off by default

- **Decision:** the setting is an object of the image, `GtLWorkbenchEnablement`, kept by
  `GtLWorkbenchActivation class>>#enablement` and saved with the image; it is off in every image that loads the code
  and also owns the folder chosen for the workbench (DEC-61). The class side of `GtLWorkbenchActivation` is the
  utility: `isEnabled`, `enable`, `enableIn:`, `enableAtNextStart` (builds), `disable`, `disableStoppingOperations`;
  `enable` and `disable` refresh the home of every open world; the Coder has a toggle that disables in the background.
  Disabled means no startup handler, no Start card (`GtLAbsentStartCard`), a gate that answers nil before any workbench
  is made, and tools that refuse with the reason; a workbench that was active has its lease withdrawn. An account that
  wants all its workbench images enabled puts a guarded `enable` into a Pharo startup script.
- **Reason:** a preference file would need a handler that reads it at every start of every image, which is what
  disabled must not do; per image fits one workbench image per root (DEC-01); `enable` in a build image would take the
  user's lease before the save; withdrawing the lease reuses every check of the one-writer rule; a disable runs in the
  UI process, so it refuses with the running operations named, or cancels them on request.
- **Consequences:** the user enables the workbench explicitly, once; while a disabling runs, `enable` and a second
  `disable` are refused (`GtLWorkbenchEnablementBusy`) and only the quit policy's shutdowns are admitted; examples swap
  the enablement for their own process only (`GtLWorkbenchEnablementVariable`).
- **In the code:** `GtLWorkbenchEnablement`, `GtLWorkbenchActivation class>>#enable`,
  `GtLWorkbenchActivation class>>#disable`, `GtLAbsentStartCard`, `GtLWorkbenchLease>>#withdrawBecause:`,
  `GtLWorkbenchDeactivated`, `GtLWorkbenchDisabling`, `GtHomeMultiCardGetStartedSection>>#gtLWorkbenchCard`.

### DEC-44 Scripts reach the image's workbench through one gated entry point

- **Decision:** `GtLWorkbenchActivation workbench` answers the image's workbench, activated as the Start card
  activates it, or signals `GtLWorkbenchNotActivated` with the reason: disabled, enabled only from the next start,
  being disabled, an agent image, or another live workbench image holds the root. `GtLWorkbench class>>default` is the
  private maker the enablement uses. A workbench on another root gets its lease and monitor from
  `GtLWorkbenchActivation activate:` and gives them back with `deactivate:`. The workbench MCP tools use the same entry.
- **Reason:** a nil fails later, far from the reason; a workbench another image holds would refuse every write one by
  one.
- **Consequences:** scripts and documentation start with `GtLWorkbenchActivation workbench`; a script that sends
  `activate:` must send `deactivate:`, or the lease goes stale at quit.
- **In the code:** `GtLWorkbenchActivation class>>#workbench`, `GtLWorkbenchActivation class>>#activate:`,
  `GtLWorkbenchActivation class>>#deactivate:`, `GtLWorkbenchNotActivated`, `GtLWorkbench>>#notActivatedReason`,
  `GtLWorkbenchMcpTool>>#workbench`.

### DEC-45 Every edit answers the request; a refused edit is kept on the request

- **Decision:** every edit of `GtLWorkSessionRequest` answers the request, so edits cascade. An edit that cannot apply
  changes nothing and becomes a `GtLRequestProblem` of the part it concerns, which refuses Create until that part is
  edited again, replaced or removed. `offeredChoicesOf:` lists what each choice edit takes. A work session without an
  agent has one null run mode, `GtLNoAgentRunMode`, whose every agent call says so.
- **Reason:** a UI that edits on every keystroke cannot wrap each edit in a handler, and a half-typed value is normal;
  answering the refusal breaks cascades; a problem keyed by its part is cleared by a corrected edit or by removing the
  part. The Bedrock actions answer a reason, since they change the workbench's settings.
- **Consequences:** a client's UI shows the request's problems with no error handling of its own; the form shows a
  refused edit as "Part: why".
- **In the code:** `GtLWorkSessionRequest`, `GtLRequestProblem`, `GtLWorkSessionRequest>>#lastRefusal`,
  `GtLWorkSessionRequest>>#forgetRefusals`, `GtLWorkSessionRequest>>#offeredChoicesOf:`, `GtLNoAgentRunMode`,
  `GtLWorkSessionSpec>>#runModeOrNoAgent`.

### DEC-46 Reactions and waits come after the probe that follows the end

- **Decision:** `GtLWorkSessionOperation>>#whenEnded:` runs a block once, however the operation ends, refusals
  included, after the probe that follows the end; when that probe fails or does not come within `endHookTimeout`, the
  block runs and the status is noted stale. Waits have one shape, `within:`: `waitWithin:` answers the outcome, the
  state waits answer the status; a timeout signals `GtLWaitTimedOut`, a target that cannot come signals `GtLWaitFailed`
  at once. Waits refuse the UI process. A state wait follows the operation in flight or the last one submitted, never an
  earlier one. A failing block is one of the operation's problems, never re-signalled.
- **Reason:** a plain `wait` would be bounded only by every queued step's timeout; `whenEnded:` and `waitWithin:` over
  the core's one promise (DEC-83) are the only two ways to follow an end; a re-signalled failure in a step's or probe's
  process would open a debugger in a headless image.
- **Consequences:** the Requests page and the Agent image code page use `whenEnded:`; `waitUntilWorkSession` delegates
  to the same waits; the steps' own end hook `addEndAction:` is private to them.
- **In the code:** `GtLOperation>>#whenEnded:`, `GtLOperation>>#waitWithin:`,
  `GtLWorkSession>>#waitUntilState:agentState:within:`, `GtLWorkSession>>#followedOperation`, `GtLWaitTimedOut`,
  `GtLWaitFailed`, `GtLWorkSessionStatus>>#isStale`.

### DEC-47 The Conversation block comes right after the agent; the folder name goes last

- **Decision:** a bordered Conversation block right after the Agent block says whether the session starts a new
  conversation or continues one of the chosen agent, chosen with the Spotter of DEC-49. The folder name is the last
  section. The Start card's Continue, the workbench action and the Conversations view open the form to continue a
  conversation.
- **Reason:** choosing a conversation decides more than the folder name, which nearly everyone keeps.
- **Consequences:** the Continue entry points open the shared draft with its Spotter open; a pasted id is looked up on
  disk, in the UI process, only when it is shaped like an id and matches nothing listed.
- **In the code:** `GtLConversationFieldElement>>#initialize`,
  `GtLWorkSessionRequestElement class>>#continuingDropdownOn:menu:`,
  `GtLAgentConversationStore>>#conversationWithPastedId:`, `GtLConversationToContinue>>#matches:`.

### DEC-48 A Lepiter page becomes a skill; agents use it only when the user asks

- **Decision:** `GtLLepiterSkillPart` renders a Lepiter page into `<skills folder>/<name>/SKILL.md` of any agent folder
  (the kind's skills folder: `.claude/skills` for Claude Code, `.agents/skills` for Codex): frontmatter with a name and
  a description, then the page's text, and each linked page as a file next to it. The setting
  `workbenchAgentSkillPages` names the workbench agent's pages, by default "Agent Workbench: controlling work sessions
  (skill)", whose description says to use them only when the user explicitly asks for the Agent Workbench. The workbench
  agent's rules file says it controls the workbench when the user asks and never creates work sessions on its own
  initiative.
- **Reason:** the page stays the one source for people and agents; text in the always-loaded rules file would load in
  every conversation; files next to SKILL.md are the skills' own way to link; names follow the stricter Agent Skills
  form.
- **Consequences:** a missing page writes nothing and is a note, not a problem; the files are owned (DEC-21); the
  workbench image renders the text into `agent-configuration.json` (DEC-69), so the agent image needs no Lepiter
  database of the workbench.
- **In the code:** `GtLLepiterSkillPart`, `GtLWorkbenchAgent>>#skillParts`, `GtLWorkbenchAgent>>#writeSkillsIn:`,
  `GtLWorkbenchAgent class>>#skillDescription`, `GtLWorkbenchAgent>>#purposeInstructions`, `GtLPageTitlesSettingType`.

### DEC-49 The conversation to continue is found with a Spotter

- **Decision:** the chosen agent's conversation store (`GtLAgentConversationStore`: a Claude folder,
  `GtLClaudeFolderConversations`, or a Codex home, `GtLCodexHomeConversations`) has `<gtSearch>` methods: by title
  (shown on an empty query), by id, by recorded folder and its state, a pasted id that a transcript has but the list
  does not, and the read problems. Its order is the store's: update time descending, then id. The form's Conversation
  block is a line saying what the request does, Continue a conversation… (a Spotter dropdown on those searches) and
  Clear. A conversation some work session has is listed with "continue it in <name>". Only the Claude folder the
  session runs with is searched (DEC-57).
- **Reason:** Create needs the latest copy and the other copies (DEC-22, DEC-23) and the list says per conversation
  whether a work session has it, so the workbench keeps its reader and follows only the store's searches and order;
  Continue is reached by the search and Clear goes back, so no New | Continue toggle is needed.
- **Consequences:** the Spotter reads the folder in the background; the inspector's Spotter action gives the same
  searches.
- **In the code:** `GtLAgentConversationStore>>#gtSearchByTitleFor:`,
  `GtLAgentConversationStore>>#gtSearchByPastedIdFor:`, `GtLAgentConversationStore>>#conversationsToSearch`,
  `GtLConversationFieldElement>>#newSearchButton`, `GtLConversationFieldElement>>#chooseConversationFrom:in:`,
  `GtLConversationFieldElement>>#openConversationSearch`.

### DEC-50 The agent and how it runs are two choices

- **Decision:** a request chooses the agent (role `#agentKind`: Claude Code, Codex, No agent) and, when there is one,
  where it runs (role `#runMode`: `#terminal` or `#acp`). The kind says what it can run in; a mode it cannot run in is
  refused with the reason. Changing the agent keeps the parts no agent owns and gives the new agent the workbench's
  defaults or its earlier edits in this request. Profiles are agent × image source
  (`GtLWorkbenchProfile class>>#templateFrom:agent:`). The MCP tool `launchWorkSession` takes `agent` and
  `runMode`, applied after the profile.
- **Reason:** one choice per combination grows with every agent and every mode, and the agents differ in their files
  and flags, not in what a work session is.
- **Consequences:** each agent has its own request edits (`claude…`, `codex…`), refused for the other agent; the
  request keeps a replaced agent's kind, so switching back and forth loses no edit.
- **In the code:** `GtLWorkSessionRequest>>#useAgentKindChoice:`, `GtLWorkSessionRequest>>#useRunModeChoice:`,
  `GtLWorkSessionRequest>>#useAgentKind:`, `GtLWorkSessionRequest>>#useRunMode:`,
  `GtLWorkSessionRequest>>#kindToChoose:`, `GtLAgentRunMode>>#refusalToRun:`,
  `GtLWorkbenchProfile class>>#templateFrom:agent:`, `GtLWorkbenchProfile class>>#addAgent:to:`,
  `GtLLaunchWorkSessionTool>>#settingsEdits`.
- **Status:** the run mode a request chooses is where the first start runs the agent; a start in another run mode changes it (DEC-98), and a profile names no run mode: the Preferred run mode setting, Terminal by default, is the request's when the agent can run in it (DEC-101).

### DEC-51 The setup types offered are a workbench setting per agent; Bedrock is hidden unless offered

- **Decision:** each coding agent kind has a setting with the setup types the workbench offers, in order:
  `claudeSetupTypes` (default `none`: None only; for Claude Code they are the Claude settings types, DEC-57) and
  `codexSetupTypes` (default `plain`, `codexHome`: the sign-in types). The first offered type is the type of a new
  request. The form, the Settings view and the tools show only offered types; with one type the form shows no choice.
  Bedrock's fields, its workbench actions and its settings appear only while Bedrock is offered, and a workbench that
  offers only Bedrock shows no Log in…. A spec or work session with a type no longer offered stays valid and runs,
  shown "not offered by this workbench"; a choice edit refuses it, and `useClaudeSetup:` / `useCodexSetup:` set it
  from a script.
- **Reason:** a list of offered types removes the login for a user who only uses Bedrock, hides Bedrock from those who
  never use it, and offers a client's own type the same way.
- **Consequences:** a root starts without Bedrock offered (the examples' memory workbench offers `bedrock, none`); a
  list without a known type is refused; an unknown name read from `settings.json` is kept and ignored, one typed is
  refused; a Codex Bedrock would be one more `GtLCodexSetup` subclass.
- **In the code:** `GtLSetupTypesSetting`, `GtLSetupTypesSettingType`, `GtLSetupTypesEditorElement>>#showChecked`,
  `GtLWorkbenchSettings>>#setupTypesOf:`, `GtLWorkbench>>#offeredSetupTypeClassesOf:`,
  `GtLAgentKind class>>#setupTypesSettingKey`, `GtLAgentKind class>>#defaultSetupTypes`,
  `GtLCodingAgentKind>>#completeIn:environment:`, `GtLCodingAgentKind>>#setupTypeTextIn:`,
  `GtLWorkSessionRequest>>#refusalOfSetupTypeChoice:`.

### DEC-52 Codex is a second agent kind with its own files and settings

- **Decision:** `GtLCodexAgentKind` is a `GtLCodingAgentKind` next to `GtLClaudeCodeAgentKind`. They share only
  `GtLAgentSettings` and the offered setup types (DEC-51); Codex has its own settings (`GtLCodexSettings`: model,
  reasoning effort, approvals, sandbox, web search), sign-in types (`GtLPlainCodexSetup`, `GtLCodexHomeConfigSetup`),
  form field and edits. Codex uses `~/.codex` by default; another Codex home can be chosen. The agent folder has
  `AGENTS.md`, skills in `.agents/skills` and no subagents; the run's MCP servers are on the command line (DEC-111).
  Codex reads `.codex/` (the hooks, when chosen) only in a trusted folder, so a Terminal launch appends a trust table
  for the agent folder to the Codex home's `config.toml` and Delete removes exactly that text. Command lines are
  `codex [resume <id>] -C <folder> -c mcp_servers={…} … -- <prompt>` with `CODEX_HOME` always set. Through ACP the workbench runs the
  pinned Codex ACP adapter; approvals and sandbox map to the nearest mode, never a freer one, and an image without the
  Codex client is refused before launch. Codex's own MCP servers are turned off for the run by default (DEC-20); one
  named like a run's server is refused with the remedies.
- **Reason:** the two agents' options differ (permission mode against approvals and sandbox, effort levels, context
  sizes), so a shared configuration object would fill with fields one agent ignores; `~/.codex` is logged in already.
- **Consequences:** the workbench edits one more file of the user's, by appended text only; the workbench agent, the
  agent colour, Bedrock and subagents are not built for Codex.
- **In the code:** `GtLCodexAgentKind`, `GtLCodexSettings`, `GtLCodexSetup`, `GtLPlainCodexSetup`,
  `GtLCodexHomeConfigSetup`, `GtLCodexMcpDelivery`, `GtLCodexTrustFile`, `GtLTomlWriter`, `GtLCodexLogin`,
  `GtLCodexAgentKind>>#commandLineContinuing:conversationId:folder:prompt:shell:mcpServers:`,
  `GtLCodexAgentKind>>#mcpServersArgumentFor:in:`, `GtLCodexMcpDelivery>>#mcpServersTableFor:in:`,
  `GtLCodexSettings>>#acpModeId`, `GtLAcpAdapter class>>#codexAcp`, `GtLAcpRunMode>>#checkImageCanDriveAcpIn:`.
- **Status:** the workbench writes no `.codex/config.toml`: a Terminal run's servers are one `-c mcp_servers` table
  of its command line, so work sessions can share a Codex folder (DEC-111).

### DEC-53 A Codex run's id and state come from its rollout; hooks only when chosen

- **Decision:** by default the workbench writes no Codex hooks. The monitor finds the run's rollout in
  `$CODEX_HOME/sessions` (the oldest top-level session whose `cwd` is the agent folder, started since the launch, of an
  id no other conversation has) and takes its id; the state follows the rollout. The setting `codexWritesHooks` (off)
  makes new Terminal runs write the workbench's hooks into `.codex/hooks.json`; `codexBypassesHookTrust` (off) adds
  `--dangerously-bypass-hook-trust`. The work session records both when it is created.
- **Reason:** a run starts without a step the user did not ask for and never runs a hook the user did not trust; the
  bypass flag would skip the review of every other hook; the agent image has no workbench settings, and a changed
  setting must not change a running session.
- **Consequences:** without hooks the state is a few seconds late and Terminal permission prompts are not seen; with
  hooks the user reviews them once; through ACP the adapter gives the id and the state.
- **In the code:** `GtLCodexAgentKind>>#capturedIdentityOf:in:`,
  `GtLCodexHome>>#sessionStartedIn:since:until:excluding:`, `GtLWorkbenchMonitor>>#captureIdentities`,
  `GtLCodexAgentKind>>#liveness:of:in:`, `GtLCodexSettings>>#completeHooksIn:`,
  `GtLAgentKind>>#recordWorkbenchSettingsIn:`, `GtLPosixShell>>#registryHookCommandFromEnvironmentFor:`.
- **Status:** the hooks follow the run mode of each launch (DEC-99), and a Codex Terminal launch is refused while
  another run in its folder and Codex home has not told its id (DEC-112).

### DEC-54 Codex's MCP tools are approved when the run acts without asking

- **Decision:** with the approval policy `never`, each MCP server of the run gets
  `default_tools_approval_mode = "approve"`, in the `-c mcp_servers` table of a Terminal run (DEC-111). With `on-request` Codex asks as usual; through ACP the workbench answers.
- **Reason:** "acts without asking" means the same for both agents: Claude's permission mode covers MCP tools too.
- **Consequences:** only the run's servers get it; the Codex home's own servers are untouched.
- **In the code:** `GtLCodexMcpDelivery>>#mcpServersTableFor:in:`, `GtLCodexSettings>>#actsWithoutAsking`.

### DEC-55 Continuing a Codex conversation resumes it by id

- **Decision:** continuing a Codex conversation in a new work session copies nothing: the first run is
  `codex resume <id> -C <new folder>`, and Codex appends to the same rollout. Continuing a conversation whose run is
  alive is refused with the reason.
- **Reason:** Codex finds a conversation by id from any folder, and a copy would be a second conversation with the
  same id.
- **Consequences:** the rollout stays where it is; the new conversation records origin `inPlace`; the Spotter works
  as over a Claude folder (DEC-49).
- **In the code:** `GtLCodexAgentKind>>#importConversation:into:`, `GtLCodexConversationToContinue`,
  `GtLCodexHomeConversations>>#conversationWithId:`, `GtLConversationToContinue>>#problemsFor:`,
  `GtLAcpSessionDriver>>#continue:with:in:`, `GtLAcpRunMode>>#imageResumesAcpSessionsIn:`.

### DEC-56 The New session form starts with the agent

- **Decision:** the form's right column starts with the agent block (Claude Code | Codex | No agent, then Runs in
  Terminal | ACP, a mode the agent cannot run in disabled with its reason), then the Conversation block, the title and
  prompt, Image, the kind's own sections (`GtLAgentKind>>#formSectionsFor:`), Agent folder, MCP servers,
  Instructions and Folder name. The form names no agent class: each kind gives its sections and field element.
- **Reason:** the agent decides which other fields exist, so it comes first.
- **Consequences:** another agent adds its sections in its kind; the form, scripts and the MCP tools make the same
  request (DEC-45).
- **In the code:** `GtLWorkSessionRequestElement>>#initializeAgentBlock`,
  `GtLWorkSessionRequestElement>>#showSectionsOf:`, `GtLFormSection`, `GtLAgentFieldElement`,
  `GtLClaudeFieldElement`, `GtLCodexFieldElement`, `GtLCodexAgentKind>>#formSectionsFor:`,
  `GtLAgentKind>>#mcpDeliveryNoteIn:`.

### DEC-57 Claude Code runs with one explicit Claude folder; the workbench writes Claude settings only when chosen

- **Decision:** how Claude Code runs (`GtLClaudeSetup`) is two things. First, one Claude folder: Claude's default,
  `~/.claude` of the agent home, unless the request, a profile's `CLAUDE_CONFIG_DIR` or the workbench setting
  `claudeFolder` names another, in that order; a typed `~` is the agent's HOME; Claude's default is stored as no folder
  and sets no `CLAUDE_CONFIG_DIR`. The provider and everything else come from that folder's settings and the agent
  folder's own. Second, by the setup's class, the Claude settings the workbench writes for the session into
  `.claude/settings.local.json`: None (`none`, the default, writes nothing) or Bedrock (`bedrock`); a client adds its
  own subclass. One choice per session. The Conversation part searches only that folder. Log in… is offered for None on
  any folder, with the HOME a work session of the request would use; the workbench agent has the same login in the
  workbench's actions menu.
- **Reason:** which folder Claude Code runs with and what the workbench writes are two questions: a folder with Bedrock
  in its own settings needs no workbench Bedrock, and a session for which the workbench writes Bedrock needs no special
  folder. Reading Bedrock values from the Claude folder would make the user's default folder a hidden source; one choice
  keeps the form and the ownership of the written keys simple.
- **Consequences:** the workbench agent runs with the first offered setup on `claudeFolder`, by default None on
  `~/.claude`; Bedrock chosen for a session replaces a folder's own Bedrock values, so such a folder is run with None; a
  change of `claudeFolder` reaches the next new request; a typed `~/.claude` does not override a `CLAUDE_CONFIG_DIR` a
  profile sets, and the note under the editor says so; a relative folder is a problem of `validate`. A chosen folder
  whose `.claude.json` lacks `hasCompletedOnboarding` (a run through ACP writes one without it) is a note for a start
  in a Terminal and for a change to a Terminal, where Claude Code stops at its first-run onboarding, also in the
  `notes` of the answer of `sendPrompt` and `launchWorkSession`; a request through ACP gets none.
- **In the code:** `GtLClaudeSetup`, `GtLClaudeFolder class>>#storedPathOf:home:`,
  `GtLClaudeFolder>>#hasCompletedOnboarding`, `GtLClaudeSetup>>#onboardingNoteForHome:in:`,
  `GtLCheckRunModeAction>>#performIn:`, `GtLSendPromptTool>>#withTheOnboardingNoteOf:in:`,
  `GtLClaudeFolder class>>#fileAtTypedPath:home:ifNotInHome:`, `GtLClaudeSetup>>#claudeFolderNotesForHome:in:`,
  `GtLWorkSessionRequest>>#claudeLogin`, `GtLClaudeLogin`, `GtLWorkbenchAgent>>#claudeLogin`,
  `GtLWorkbench>>#gtLogInWorkbenchAgentActionFor:`, `GtLClaudeCodeAgentKind>>#folderInUseNoteFor:in:typed:`,
  `GtLWorkSessionRequest>>#useClaudeSetup:`, `GtLBedrockClaudeSetup>>#completeIn:`,
  `GtLWorkbench>>#defaultClaudeFolder`, `GtLHomePathSettingType`, `GtLClaudeCodeAgentKind>>#claudeFolderFor:in:`,
  `GtLWorkSessionRequest>>#claudeFolder:`, `GtLWorkSessionRequest>>#useClaudeSetupChoice:`, `GtLResolvedClaudeSetup`,
  `GtLWorkbenchClaudeFolderExamples`.

### DEC-58 The workbench has its own repository, loaded on demand; its Lepiter database registered explicitly

- **Decision:** the repository gt4llm-workbench holds the packages (`src/`, Tonel), the documents (`doc/`) and the
  Lepiter database "Agent Workbench" (`lepiter/`). `BaselineOfGt4LlmWorkbench` lists only its packages, with the groups
  `Core`, `Examples`, `ExampleClient` and `default`; it names no baseline of GT or gt4llm and is loaded with Metacello,
  on demand, into a GT that has gt4llm; its project is atomic, so a class moved between packages keeps its instances.
  GT ships the workbench only when GT's own baselines name it (`GtLWorkbenchImageGtBase`). The Lepiter database is
  registered explicitly with `GtLWorkbenchLepiterRegistration current register` (also answered by
  `BaselineOfGt4LlmWorkbench class>>#loadLepiter`): the checkout is the one Iceberg holds `Gt4Llm-Workbench` in, a URL
  relative to the image directory when the checkout is inside it, nothing when the database is there already, no
  reload, no popup. The repository's files are found through the package (the requirements catalog reads
  `doc/requirements.ston`).
- **Reason:** GT's maintainers decide whether GT loads it, and nothing needs it; a baseline naming gt4llm's would fetch
  its main branch over the release's; a hidden registration from a background lookup could reload the user's databases
  or pop up; an absolute URL would make a copied installation open the original's pages; a folder name does not find a
  clone of another name.
- **Consequences:** no GT release carries workbench code, so release agent images take the workbench image's code
  (DEC-28); a user loads the repository, then registers the pages once; without them the workbench agent gets no skill,
  and the note says how to register.
- **In the code:** `BaselineOfGt4LlmWorkbench`, `BaselineOfGt4LlmWorkbench>>#project`,
  `GtLWorkbenchLepiterRegistration`, `GtLWorkbenchImageGtBase class>>#currentGtShipsTheWorkbench`,
  `GtLWorkbenchImageGtBase class>>#gtShipsTheWorkbenchFrom:listing:`, `GtLRequirementCatalog class>>#workbench`,
  `GtLRequirementCatalog>>#repositoryLocationIn:`, `GtLLepiterSkillPart>>#registrationHint`,
  `GtLWorkbenchRepositoryExamples`.

### DEC-59 Responsibilities in the owning objects; one status in the same words

- **Decision:** responsibilities sit with the object that owns the data: the workbench agent's folder on
  `GtLWorkbenchAgent`, the Claude transcript files on `GtLClaudeFolder`, the Codex MCP configuration on
  `GtLCodexMcpDelivery`, the shared setup protocol on `GtLAgentSetup`, agent-specific questions on the agent kind, the
  journal on `GtLJournal`, which reports unreadable lines instead of dropping them. A conversation is shown live from its
  files through objects of its own (`GtLTranscript`, gt4llm's entry reader and chat, `GtLWorkSessionChatRun`) and
  elements that update through `GtLAnnouncementUpdater`. The UI says one status in the same words everywhere, orders
  the views by use with the diagnostic ones last, and says why a menu item is refused ("needs Stopped"). The continues
  are told apart: Continue the conversation (a running image), Start and continue (a stopped one), Continue in a new
  work session…, Resume after a self-update, and the Resume lines of a terminal. A work session whose Delete passed its
  commit point is Deleted, a state of its own: it offers no action, and the MCP tools answer `"state":"deleted"`. The names themselves follow DEC-89.
- **Reason:** behaviour next to its data needs no type tests; one status word in every place is read the same way.
- **Consequences:** which conversation is current is a fact of the runs (`wentOnAt` in `session.json`), not a place in
  a list; a workbench image that runs work sessions is restarted after a new version is loaded into it, because the
  objects it holds keep their old slots.
- **In the code:** `GtLAgentSetup`, `GtLAgentAnswer`, `GtLWorkbenchAgent`, `GtLJournal`, `GtLTranscript`,
  `GtLWorkSessionChatRun`, `GtLAnnouncementUpdater`, `GtLStatusBadge`, `GtLWorkSession>>#gtMenuItemsFor:`,
  `GtLWorkbenchActivation class>>#entryGateOf:`, `GtLWorkSessionAgent>>#currentConversation`,
  `GtLAgentRun>>#latestStartTime`.
- **Status:** the Chat, the condensed chat, the Timeline and the Last answer show gt4llm's chat (`GtLSessionChat`) with the run of the work session (DEC-94, DEC-95).

### DEC-60 The Timeline draws each lane in one element

- **Decision:** a lane's track (`GtLTimelineTrackElement`) draws the lane's spans itself, without an element per bar.
  A span (`GtLTimelineSpan`) covers the bars of one kind that overlap or touch, each at least three pixels wide
  (`GtLWorkSessionTimeline>>#spansOf:width:`). The kinds are drawn in one order, `GtLTimelineBarKind class>>#all`,
  which the legend shows. The pointer means the bars whose real time touches its pixel column, of the topmost kind that
  has some, else the nearest bar of the topmost span drawn there; one bar gives its tooltip and object, several a
  tooltip that counts them and a click that opens their list. Labels are computed when first asked. The tooltip keeps
  GT's delays and follows a lane built again under the pointer.
- **Reason:** a lane's cost is bounded by its width, not by its number of bars, so a long session's tab opens in about
  0.1 s; spans cover the bars' pixels, so a dense stretch shows no false gap; the real time decides, not the widened
  drawing.
- **Consequences:** a lane element answers its `track`, which answers its `spans`, `spanAt:`, `barsAt:` and
  `boundsOf:`.
- **In the code:** `GtLTimelineSpan`, `GtLTimelineTrackElement`, `GtLWorkSessionTimeline>>#spansOf:width:`,
  `GtLTimelineBarKind class>>#all`, `GtLTimelineBar class>>#tooltipTextOf:`, `GtLTimelineBar>>#label`,
  `GtLWorkSessionViewsExamples>>#timelineOfALongSessionDrawsEachLaneInOneElement`,
  `GtLWorkSessionViewsExamples>>#timelineDenseLaneTellsTheTurnUnderThePointer`.

### DEC-61 The user chooses the workbench folder; it is saved with the image

- **Decision:** the root of the image's workbench is decided in one place, `GtLWorkbenchRootChoice>>#layout`, in this
  order: the folder `GTL_WORKBENCH_ROOT` names at this image start; the folder chosen in this image
  (`GtLWorkbenchEnablement>>#chosenRoot`, saved with the image); the root of the code's layout (`~/gt/workbench`, or a
  client layout's). The other names of the code's layout stay (`GtLWorkbenchLayout>>#withRoot:`).
  `GtLWorkbenchActivation enableIn:` enables on a folder, made when missing, and keeps it as the choice; `root` answers
  the folder in use and `rootChoice` what decided it. Enabled on another folder, `enableIn:` is a switch: the workbench
  is disabled there, a new `GtLWorkbench` is made on the new root and enabled; no file moves. The switch is one
  protected step: when it fails, the old choice and workbench come back. It is refused, with nothing changed, for a
  relative path, a file, a folder inside a workbench's `sessions/` or `agents/`, while `GTL_WORKBENCH_ROOT` decides,
  while operations run, while work sessions of the current folder live, or while another workbench image holds the
  new folder's lease. At every image start the workbench follows the folder decided now, and the workbench system
  reads the machine again (environment, account home, image and temp folders, host), keeping only the values an example
  or a client gave. The UI is the Workbench folder… dropdown beside the toggle in the Coder of `GtLWorkbenchActivation`.
  A root other than the code's has its workbench agent folder beside it, `<parent>/Claude-workbench-<root name>`.
- **Reason:** the choice belongs to the one workbench image, as the enablement does; a file outside every root would
  be read by every image of the account; the variable serves scripts and builds without saving; installations and
  running images hold absolute paths of their folder, so a switch never moves them, and a workbench that left live work
  sessions behind would no longer manage them.
- **Consequences:** the enablement and the chosen folder are the state saved with the image; a workbench image built
  for another root starts with `GTL_WORKBENCH_ROOT` or calls `enableIn:` once; a disk measurement started before a
  switch may still finish in the old folder.
- **In the code:** `GtLWorkbenchRootChoice`, `GtLWorkbenchRootRefused`, `GtLWorkbenchEnablement>>#enableIn:`,
  `GtLWorkbenchEnablement>>#failureOfSwitchingTo:choosing:`, `GtLWorkbenchEnablement>>#followTheRootChoice`,
  `GtLWorkbenchSystem>>#resetAfterImageStart`, `GtLWorkbenchActivation class>>#enableIn:`,
  `GtLWorkbenchLayout>>#withRoot:`, `GtLWorkbenchRootFormElement`; `GtLWorkbenchRootChoiceExamples`.

### DEC-62 No code moves between images; a session's own Epicea work stays in its image

- **Decision:** no changes of the user's code move between images; only the workbench packages and the spec's client
  packages load, per the code policy (DEC-28), and each agent image commits and pushes from its own repositories. The
  workbench image sends no Epicea changes to an agent image and gathers none back. The session's own Epicea work stays
  in its image: Stop without saving, a Stop that cannot save and Kill keep it for the next start (`GtLUnsavedWork`),
  Refresh and Update carry it into the new image (`GtLCarriedWork`), and Delete counts it as lost.
- **Reason:** an exchange nobody used cost a spec role, a form section, operation kinds, tools, a card and a file;
  without the per-image part a session would lose its work at Stop without saving, Kill, Refresh and Update.
- **Consequences:** `changes/sent.json` and the startup step `applySentChanges` hold only the session's own work; the
  baseline files hold the Epicea head; a store that begins at a baseline's head counts whole, so an earlier start's work
  stays own work.
- **In the code:** `GtLWorkSessionEpiceaStores`, `GtLUnsavedWork`, `GtLCarriedWork`, `GtLSentChanges`,
  `GtLApplySentChangesAction`, `GtLEpiceaBaseline`, `GtLWorkSessionDeletion>>#ownChangesText`;
  `GtLWorkbenchLifecycleExamples>>#updateCarriesTheSessionsOwnWorkIntoTheNewImage`.

### DEC-63 Stop saves when it can; stopping without saving is an action

- **Decision:** the spec has no "save on stop". Stop image, Shut down and Stop all save when the image can (DEC-42),
  else quit keeping the own work. Lifecycle › Stop has Stop without saving (`#stopWithoutSaving`): the lifecycle
  hooks' actions at `#beforeStop`, then a quit without saving that keeps the own work; its menu item shows its plan
  first. A hook that cannot answer adds nothing and is a problem of the session, so a hook never refuses a stop. The MCP
  tool `stopImage` saves when it can; no tool stops without saving.
- **Reason:** the user asked for no option; without the action only Kill would stop without saving, abruptly.
- **Consequences:** an agent image that quits by itself without saving keeps its own work only in its Epicea stores
  (`PLAN.md` section 7).
- **In the code:** `GtLOperationKind class>>#stopWithoutSaving`, `GtLStopWithoutSavingPlanner`,
  `GtLEndImagePlanner>>#addQuitKeepingTheWorkTo:because:for:from:`, `GtLWorkSession>>#stopImageWithoutSaving`;
  `GtLWorkbenchLifecycleExamples>>#stopWithoutSavingIsALifecycleActionWithItsPlan`.
- **Status:** its menu group is Stop, with every other stop of the image and of the agent (DEC-91).

### DEC-64 An operation runs a plan of typed actions

- **Decision:** a plan (`GtLPlan`) is data: a target, a kind, the basis of the facts its planner read, and steps
  (`GtLPlanStep`), each a typed action (`GtLAction`, DEC-14) and its role; its undo is decided when it runs. A running
  step is a `GtLStepContext`: it hands its action the host, the waits, the outputs of earlier steps and the processes it
  owns, and keeps the trace. Planning changes nothing; the plan shown is the plan that runs, and a stale plan is refused
  (DEC-65). The runner admits a plan through its admission (DEC-83); every refusal has a reason and none is sticky. Each
  step is checked first (satisfied, needed or impossible), its undo is journaled, then it runs (DEC-66). A destructive or
  lossy plan runs only with a person's confirmation of its digest. An operation owns the processes it starts; a cancel
  stops them at once, and a terminate goes once through `GtLOperation>>#terminate`. Installations are made with the
  generic actions of `Gt4Llm-Operations-Images` (room check, download, unpack, copy of a tree, move to a trash folder),
  under the marker rule (rule 15); the workbench's own installation actions are subclasses that only find their places
  and texts.
- **Reason:** steps as blocks cannot be journaled, shown or read back; run logic per kind spreads gates and journaling
  over many places; planning again at Run could run something other than what was shown.
- **Consequences:** `Gt4Llm-Operations` is plain Pharo with Phlow views and names no gt4llm, workbench or Beacon class;
  an action of an unknown type or version reads back unresolved and never runs; a `GtLWorkSessionOperation` is a
  `GtLOperation` that its submissions submit to the workbench's runner; `GtLBlockAction` is for examples only; a step
  has one model, its `GtLStepRun`, derived from the events; a check over the code flags every terminate that does not go
  through `GtLProcessTerminator class>>#terminate:`.
- **In the code:** `GtLPlan`, `GtLPlanStep`, `GtLAction`, `GtLStepContext`, `GtLPlanner`, `GtLOperation`,
  `GtLOperationRunner`, `GtLOperationEnvironment`, `GtLOperationTarget`, `GtLOperationKind`, `GtLOperationRegistry`,
  `GtLWorkSessionSubmissions`, `GtLWorkSessionOperation`, `GtLWorkSessionPlanner`, `GtLWorkbenchOperationEnvironment`,
  `GtLWorkSessionOperationTarget`; `GtLInstallReleaseExamples>>#installPlanIsDataAndPlanningChangesNothing`.

### DEC-65 A plan is stale when an operation was admitted since, or a fact it read changed

- **Decision:** facts (`GtLPlanFacts`) are lazy, memoised reads of a fact source, which answers what the monitor
  cached; a planner never probes. A plan keeps its target's epoch and the facts it read (its basis). It is refused as
  stale when an operation of its target was admitted or ended since (epoch), when a fact of its basis reads differently
  now, when a cached fact changed while the plan was judged (facts generation), or when it was made in an earlier lease
  tenure or VM session (DEC-82). The refusal names what changed. A value that crosses operations is a fact, never a slot
  of an earlier plan.
- **Reason:** facts alone miss what an operation in between changed that no fact reads; the epoch alone misses changes
  made outside the workbench; planning again at Run could run another plan than the one shown.
- **Consequences:** a user who waits too long sees "the plan is stale" with the reason and shows the plan again.
  *Is the plan stale?* is one question asked by four rules of the admission, basis (unlocked), tenure, epoch and facts
  generation (locked), which the Rules view marks (`GtLOperationAdmission class>>#stalePlanRuleNames`).
- **In the code:** `GtLPlanFacts`, `GtLFactSource`, `GtLPlan>>#basis`, `GtLOperationTarget>>#knownEpoch`,
  `GtLOperationAdmission>>#basisRefusalOf:`, `GtLOperationAdmission>>#epochRefusalOf:`,
  `GtLOperationAdmission>>#factsGenerationRefusalOf:`; `GtLInstallReleaseExamples>>#aPlanIsStaleWhenAFactItReadChanged`.

### DEC-66 The undo is journaled before each step; Undo, Plan again, Retry and Accept as is are the repairs

- **Decision:** before a step runs its undo is journaled; a step whose start or undo cannot be journaled does not run.
  A commit point drops the undo of the steps before it. An operation that fails undoes its own uncommitted steps; an
  Undo records no undo of its own. An operation that did not end done offers its repairs: Undo (every pending undo,
  newest first), Plan again (its kind planned again from fresh facts), Retry (a kind of its own that repairs a failed
  Create) and Accept as is (ends what is left). They are exclusive, and a repair names an operation that is not itself
  a repair. Every undo checks whether its step ran, and never touches what it did not make. An operation interrupted by
  a quit or a lease change waits for the user: nothing is undone at the next start.
- **Reason:** undo kept in memory is lost at a quit; an automatic undo at start takes the choice from the user while the
  world may have changed; two open repairs of one operation could undo each other.
- **Consequences:** the operation views show the pending undo (`GtLPendingUndo`), read back after a restart; a work
  session's operation offers its repairs as actions and in the Operations views, each shown with its plan; the MCP tools
  offer none; a repair of a work session's operation is an operation of that work session; an operation that still owns
  a running process is repaired only by its Undo, unless its target holds the process as its own (an agent image the
  work session adopts); a repair is labelled after what it repairs; the invariant checker (`GtLInvariantChecker`) checks
  write-ahead undo, own undo, complete Undo and exclusive repairs over random sequences.
- **In the code:** `GtLPendingUndo>>#actions`, `GtLPendingUndo>>#liveProcessesOn:`, `GtLOperation>>#planUndoOn:`,
  `GtLOperation>>#planAgainOn:`, `GtLOperation>>#planAcceptAsIsOn:`, `GtLUndoPlanner`, `GtLAcceptAsIsPlanner`,
  `GtLRetryPlanner`, `GtLOperationRunner>>#repairRefusalOf:on:`, `GtLWorkSessionOperation>>#isRepairable`,
  `GtLWorkSessionOperationTarget>>#nameOfHeldProcessStoppedBy:`;
  `GtLOperationRepairExamples>>#anUndoRunsEveryUndoAndAcceptAsIsEndsWhatIsLeft`.

### DEC-67 The journal is the required record of a target

- **Decision:** every target has a journal (`GtLJournal`) of JSON lines: an operation is admitted only when its started
  line can be written, and each event is a line. Only the lease holder writes journals (DEC-01); taking the lease is not
  an operation. A journal never creates its folder: an operation that creates its target journals in the parent's
  journal until the folder exists. The journal rotates by groups, keeping every operation whose group is still open. The
  reader is tolerant: torn, orphan, duplicated or ill-typed lines and operations that cannot be read back are problems
  of the reader, never errors, and a journal that cannot be read refuses operations until it reads. A line is a record
  of a declared format (`GtLJournal class>>#lineFormat`); a line of no operation records what happened outside them (a
  state change, a baseline, a crash, the lease taken). The monitor notes the lease in each cycle; another holder noted
  stops this image's operations at once without undo; an image start makes the saved image's operations inert, with no
  signal and no undo.
  Two journal objects of one image may write one file, so a rotation loses no line of another writer: an append
  checks, after its write, that the file it wrote is still the one at the path (the inode of its descriptor against
  the path's), and appends again when a rotation renamed it away meanwhile; the rotation carries what it read into the
  rotated file, and the reader drops a line it already read (identical bytes).
- **Reason:** an operation without a record cannot be repaired after a quit; two writers would interleave lines; a
  rotation by size could drop an operation still running or waiting for repair. Appending again is the smallest
  change that loses nothing: keeping the set-aside file until the next rotation would need a third file name and a
  carry of its tail; the reader drops a line repeated with identical bytes, so a line written twice is read once.
- **Consequences:** an image that lost the lease leaves the undo to the new holder; a target keeps the id its plan
  gives it (DEC-86), so an interrupted Create is found and repaired by any image; the ended line comes before the end
  actions, so what they fail at is not journaled.
- **In the code:** `GtLJournal`, `GtLJournal class>>#lineFormat`, `GtLJournalParser>>#kindOfLine:noting:`,
  `GtLLeaseReading`, `GtLOperationEnvironment>>#holdsLease`, `GtLOperationEnvironment>>#noteLease:`,
  `GtLWorkbench>>#noteLease`, `GtLWorkbench>>#journalOn:`;
  `GtLOperationJournalExamples>>#aTargetsJournalIsRequiredAndNeverRecreatesItsFolder`,
  `GtLOperationJournalExamples>>#aLineAppendedWhileAnotherWriterRotatesIsKept`.

### DEC-68 The plan id is the idempotency key; no request keys

- **Decision:** each plan has an id, made when it is planned. A plan runs at most once: submitted again, also after a
  restart, it answers a refused record of its own ("already submitted"). Callers pass no request keys.
- **Reason:** caller keys need a rule per caller and can collide; two plans with the same steps may both be meant.
- **Consequences:** a refused plan submitted again is judged again; a refusal does not stick.
- **In the code:** `GtLOperationIds`, `GtLPlan>>#id`, `GtLOperationRunner>>#submit:confirmed:requester:cause:parent:`;
  `GtLInstallReleaseExamples>>#afterARestartTheSamePlanIsNotRunAgain`.

### DEC-69 The workbench image renders the agent configuration; the agent image writes it

- **Decision:** at every start, a Create's start included, and at Refresh configuration, the workbench image renders
  the agent configuration into `agent-configuration.json`: the agent kind's contributions (hooks, the setup's keys, the
  parts, read again from their pages) and, for the folder delivery, the agent image's MCP server as a shape with
  `{name}` and `{url}`. The agent image writes the agent folder from that file at every start with the built-in
  `GtLWorkbenchConfigurationWriter` and fills the placeholders with the ports it bound. Every spec with an agent has
  that writer's step, once. A failed write does not stop the image; it is a problem of the work session until a write
  succeeds. With the folder delivery the image's server in `.mcp.json` is the image's alone. Refresh configuration of a
  running image renders, asks the image what it would write (a dry run, as a step), then has it write.
- **Reason:** the code that knows the configuration stays in one place, and the agent image needs only the agent-image
  packages; one writer per folder and work session; the dry run as a step keeps planning free of side effects.
- **Consequences:** Create writes no configuration itself; an image-side strategy in a package agent images do not
  load is a problem of the spec; `agent-configuration.json` is a declared record format and the image contract's part
  `agentConfigurationRead`.
- **In the code:** `GtLAgentConfigurationRenderer`, `GtLRenderAgentConfigurationAction`,
  `GtLRenderedAgentConfiguration`, `GtLWorkbenchConfigurationWriter`, `GtLScratchFolderContributions`,
  `GtLRefreshConfigurationPlanner`, `GtLWorkSessionRequest>>#addAgentConfigurationStepTo:`,
  `GtLWorkSession>>#agentConfigurationProblem`, `GtLFolderMcpDelivery>>#imageServerProblemIn:`.
- **Status:** a shared or existing agent folder keeps its render at a start, so it is written once and again only by
  Refresh configuration (DEC-110).

### DEC-70 Beacon files are on by default, the journal is always written, and no Beacon file is deleted

- **Decision:** the journal is the required record (DEC-67); Beacon is a second record, for observability: every
  operation event, host call (inside the host's gate), MCP tool call, monitor cycle, lease and port change and agent
  launch is a Beacon signal, delivered in the emitting process and never inside a mutex of the workbench. While it holds
  the lease, the workbench image appends its signals to `logs/beacon-workbench-<VM session>-<instance>.jsonl`, one file
  per start of the image and workbench. The setting `writesBeaconLogs` off writes no file. The Log view lists and reads
  the files. The workbench deletes no Beacon file: a work session's files move to `logs/sessions/<name>/` before its
  folder goes. An agent image loads `Gt4Llm-Operations-Beacon` only when it has GT's Beacon.
- **Reason:** a failing or missing logger must not lose what the undo and the restart need, so a failing logger is a
  problem of the emitter and an operation runs the same with Beacon on, off or absent; the user keeps every file and
  cleans `logs/` by hand; a file per workbench keeps the examples' signals out of the real workbench's file.
- **Consequences:** the files grow, one per start; Host names no Beacon class (it finds the signal class by name).
- **In the code:** `GtLBeaconEmitter`, `GtLBeaconLogFile`, `GtLBeaconLogReader`, `GtLEventsGrouper`,
  `GtLWorkbenchBeaconLog>>#applySetting`, `GtLWorkbenchBeaconLog>>#keepFilesOf:`, `GtLWorkbench>>#gtBeaconLogFor:`,
  `GtLWorkbenchSettings>>#writesBeaconLogs`, `GtLHostService class>>#callSignals`,
  `GtLStartupScript>>#optionalPackagesSource`; `GtLBeaconExamples>>#beaconOnOffOrAbsentGivesTheSameOperation`.

### DEC-71 The agent-image startup is an operation behind GtLAgentImageStartup

- **Decision:** `GtLAgentImageStartup` is the entry point of `startup.st` and the façade the workbench image reaches
  through the control channel. Behind it the startup is an operation of the agent image: each start makes a new
  operation environment from the image's VM session id, on the target `GtLAgentImageOperationTarget`, journaled in
  `logs/agent-image-journal.jsonl`, and `GtLStartupPlanner` plans one action per startup step of the spec, the writer
  step included. A step of a type the image does not read is unresolved and fails the startup. A startup runs once per
  VM session and session folder; a refused one writes a failed status that says why. `GtLStartupStatusWriter` writes
  the status with its `cause` and `operation`. The workbench image's single steps (Start MCP server, Refresh
  configuration) run as one-step operations caused by the workbench step that asks (`runSingle:causedBy:`): asked
  again, the image answers its earlier run.
- **Reason:** on the core the startup has what every operation has: a plan, a journal, typed actions and the
  idempotency of a cause; a new environment per start, because a saved agent image starts again in a new VM session
  and a restart must never read as the same operation; a single step is never best effort, since the workbench asked
  for it.
- **Consequences:** the startup's operations are in the session folder's `logs/`; the fake processes run the real
  startup for every example that starts an image, each with a scope of its own (`GtLStartupScope`).
- **In the code:** `GtLAgentImageStartup>>#run`, `GtLAgentImageStartup>>#runOnce`,
  `GtLAgentImageStartup>>#runSingle:causedBy:`, `GtLAgentImageOperationTarget`, `GtLStartupPlanner`,
  `GtLStartupStatusWriter`, `GtLStartupScope`, `GtLStartupAction>>#performIn:`,
  `GtLWorkSessionImageController>>#waitUntilReady:causedBy:`; `GtLAgentImageStartupExamples`.

### DEC-72 Lifecycle hooks answer actions

- **Decision:** a lifecycle hook (`GtLLifecycleHook`) is a typed record of the spec that answers typed actions at a
  point: `actionsAt: aPoint for: aWorkSession`, the points being `GtLLifecycleHook class>>#points` (`#beforeCopy`,
  `#afterAgentLaunch`, `#afterImageReady`, `#beforeEveryStart`, `#beforeStop`, `#resumeAfterSelfUpdate`). The plan reads
  the hooks as a fact and adds their actions in the spec's order, so a plan shown before a hook changed is stale. A hook
  never refuses an operation: one that cannot be read or signals adds nothing and is a problem of the work session.
  A hook action that fails at `#beforeStop` is recorded and the Stop goes on; at another point it fails its operation.
  `actionsAt:for:` only answers actions, possibly more than once, in the process that asks for the plan. A value an
  action makes reaches a later operation as a fact the action persisted (`setupResult` in `session.json`, a daemon's
  port in the services), never as an output reference. A pre-copy hook (`GtLPreCopyHook`) answers at `#beforeCopy`.
  Client actions have `vendor.name` types.
- **Reason:** actions show in the plan, unlike steps a hook adds; one method with the point keeps a new point to one
  symbol; a persisted fact can be shown, read and checked for staleness, an output of another operation cannot.
- **Consequences:** the planners ask the hooks when they plan (`GtLWorkSessionPlanner>>#lifecycleHookActionsAt:from:`);
  `imageArgumentsFor:` and `promptFor:given:` stay values a hook answers; every prompt goes through each hook (rule 36).
- **In the code:** `GtLLifecycleHook`, `GtLSetupThenPromptHook`, `GtLRunSetupAction`, `GtLPreCopyHook`,
  `GtLBlockPreCopyHook`, `GtLWorkSessionFactSource`, `GtLWorkSession>>#persistSetupResult:`,
  `GtLWorkSessionAgent>>#promptFor:`, `GtLWorkSessionProblems>>#hookProblems`, `GtLLifecycleHookProblem`,
  `GtLWorkSessionPlanner class>>#bestEffortPoints`, `GtLRecordTypes>>#classesOfType:in:`;
  `GtLLifecycleHookExamples>>#aLifecycleHookAnswersActionsThatThePlanRuns`.

### DEC-73 A host seam: macOS and Linux; Windows refuses through it

- **Decision:** `GtLHost` is the operating system as both images use it, one object per system: `GtLMacHost`,
  `GtLLinuxHost`, and under `GtLUnbuiltHost` `GtLWindowsHost` and `GtLUnknownHost`. A host is made of services:
  processes, files, shell, layout and account. Steps ask the host for intents, never for native commands; macOS uses
  `ps`, `lsof`, `ditto`, `cp -c`; Linux reads `/proc` and uses `bsdtar` and `cp --reflink=auto`. One rule refuses what
  a system has not built: every intent needs a capability, and a host without it answers "<intent> is not built for
  <system> yet: it needs <capability>"; Windows and an unknown system have none, so enabling and the lifecycle
  operations are refused, at planning time (`GtLAction class>>#hostIntent`, `GtLPlan>>#add:`), so the preview says why.
  Every change goes through one gate (`change:do:`, rule 28); `asReadOnly` answers a host that refuses every change, for
  planning and checks. The workbench image's system takes a client's host (`host:`); an agent image takes
  `GtLHost current` (`current:`). Which paths are absolute is the host's rule (`isAbsolutePath:`, rule 39).
- **Reason:** one object per system keeps its knowledge in one place and services keep each part small; intents let a
  plan say what a step does and let examples run one scenario on fake hosts of all three systems; a refusal with the
  reason beats a step that fails half-way; a process that only holds an image file open (Spotlight) is no image.
- **Consequences:** Linux is checked on fakes only and Windows refuses until it runs on a real machine (`PLAN.md`
  section 7); a client host subclasses `GtLHost` and gives its own services (`GtLExampleOtherHost`).
- **In the code:** `GtLHost`, `GtLPosixHost`, `GtLMacHost`, `GtLLinuxHost`, `GtLUnbuiltHost`, `GtLWindowsHost`,
  `GtLUnknownHost`, `GtLProcessService`, `GtLPosixProcesses`, `GtLLinuxProcesses`, `GtLFileService`, `GtLShellDialect`,
  `GtLInstallationLayout`, `GtLFakeHost`, `GtLWorkbenchSystem>>host:`; `GtLHostExamples`,
  `GtLWorkbenchHostMatrixExamples`.

### DEC-74 Renames are done on the Tonel files

- **Decision:** a rename across the packages is one identifier map applied to the Tonel files and the documents as
  whole-token replacement: classes, selectors, slots, temporaries, JSON keys, symbols, protocols, comments and the
  documents with their annotations; phrase rules only for prose. It is checked by tools (no old word left, no made-up
  identifier, a method-by-method comparison with the base), then by a load and the full example run. Persisted names
  change with no aliases (DEC-79).
- **Reason:** a rename refactoring is image-wide: it rewrites senders in GT of selectors the workbench shares; renaming
  by hand misses texts, documents and keys and cannot be checked.
- **Consequences:** the persisted Lepiter page title "Agent Workbench session instructions" stays; a rename of a
  persisted name starts from a new root (DEC-81).
- **In the code:** `GtLFileFormat class>>#declaredFormats`, `GtLStartupScript>>#template`;
  `GtLWorkbenchRepositoryExamples>>#workbenchBaselineListsOnlyItsOwnPackages`.

### DEC-75 Stored sessions are read by gt4llm's shared layer, which stops at entries

- **Decision:** the workbench reads Claude Code transcripts and Codex rollouts only through gt4llm's session reading
  layer, `Gt4Llm-AgentSessions`: its stores for the conversations to continue and the lookups by id, its entry reader
  (`GtLSessionEntryReader`, a decoder per format) for the activity. The layer stops at entries; the workbench builds
  its own model with `GtLAgentActivityBuilder`. `GtLTranscript` keeps the file, the entry reader the agent kind makes
  (`entryReaderFor:`), the activity, the snapshot, the lock between the monitor and a Chat, and the announcement; each
  chunk is decoded outside the lock and applied under it. The workbench requires the GT release that ships the layer
  and the shared chat (`GtLWorkbenchActivation class>>#requiredGtRelease`, README *Requirements*): two classes of
  `Gt4Llm-Workbench` are subclasses of gt4llm's chat, so that package needs `Gt4Llm-AgentSessions-UI` to load; on a
  gt4llm whose chat lacks part of `GtLWorkbenchActivation>>#sessionLayerProtocol` it loads and every activation refuses
  there. The activity's rules: a prompt queued while the agent works starts its
  own turn, `turn_duration` ends a Claude Code turn, a task notification ends its call, and subagents' tokens are kept
  apart from the main conversation's, as Claude Code reports them. What only the whole file tells is read when a view
  asks, never on a monitor tick.
- **Reason:** one reader per format in gt4llm is the one place where the formats are known, while each consumer builds
  its own model; reading outside the lock keeps a Chat from waiting; a baseline cannot enforce a GT release, the
  activation can and says what to load.
- **Consequences:** a new agent kind needs a `GtLSessionDecoder` in gt4llm; the Claude folder and the Codex home
  delegate their lookups to the layer's stores, while copying a transcript and setting copies aside stay the
  workbench's.
- **In the code:** `GtLAgentActivityBuilder`, `GtLTranscript>>#readWith:maxChunks:`,
  `GtLTranscript>>#tokensByModelWithSubagents`, `GtLAgentKind>>#entryReaderFor:`,
  `GtLWorkbenchActivation class>>#requiredGtRelease`, `GtLWorkbenchActivation>>#missingSessionLayerReason`,
  `GtLClaudeFolder>>#transcriptsOf:`, `GtLCodexHome>>#sessionStore`;
  `GtLWorkbenchActivationExamples>>#olderGlamorousToolkitRefusesTheActivation`.
- **Status:** the layer goes on past entries for the Chat: gt4llm's chat of a stored session (`GtLSessionChat`) grows with the transcript's batches and is the full Chat of a work session (DEC-94).

### DEC-76 All branches are read; entries say which are on the latest; side chains are the subagent's content

- **Decision:** the layer reads every branch of a Claude Code transcript (a rewind or a retried answer leaves the
  earlier branch in the file). Each entry carries its `uuid` and `parentUuid`, and the entries say which are on the
  latest branch (`isOnLatestBranch:`), as Claude Code follows it; a compaction links over its logical parent; parallel
  tool calls are no fork. A subagent's records, from its own file or inline side chains, are its content, attached to
  the call that started it, never prompts of the conversation.
- **Reason:** marking rather than dropping lets each consumer choose (ACP replays the latest branch only); a
  subagent's task is not a prompt of the user.
- **Consequences:** the chat shows the latest branch and keeps what a rewind or a retry left behind Left branches; an
  Agent, Task or Workflow call opens its subagents' chats, and its Sub-agent entries say which subagent wrote each entry;
  a Workflow call that runs and has no result yet has the agents of the runs that no link names and that started
  after it, as its files show them.
- **In the code:** `GtLSessionEntries>>#isOnLatestBranch:`, `GtLSessionEntries>>#subagentEntriesOfCall:`,
  `GtLClaudeCodeDecoder`, `GtLSessionChat>>#subagentsOfCall:`, `GtLSessionChatToolCall>>#subagentEntries`;
  `GtLTranscriptExamples>>#aRewoundTurnIsLeftOffTheLatestBranch`,
  `GtLTranscriptExamples>>#aWorkflowCallShowsWhichSubagentWroteEachEntry`,
  `GtLSessionChatExamples>>#aRunningWorkflowCallHasTheAgentsFoundSoFar`,
  `GtLSessionChatExamples>>#aWorkflowAgentWithoutATitleYetIsNamedByTheCallsTask`,
  `GtLSessionChatExamples>>#aRunningWorkflowHasOnlyTheRunsThatStartedAfterIt`.

### DEC-77 Listing and viewing stored sessions never build an ACP session

- **Decision:** gt4llm's stores list stored sessions, and a stored session shows plain views of its file, without
  starting an agent or building an ACP session. Continue, an action of the stored session, starts the adapter in a
  process of its own and resumes the session (Claude Code only: else loads it by replay); the Spotter's selection opens
  the plain view.
- **Reason:** a look must cost a file read; an adapter starts only when the user asks to go on.
- **Consequences:** it concerns gt4llm's views; the workbench's own Spotter (DEC-49) is unchanged.
- **In the code:** `GtLFileStoredSession>>#gtEntriesFor:`, `GtLStoredSession>>#gtContinueFor:`,
  `GtLStoredSession>>#acpSessionOrContinueExecution`, `GtLConversationOverview>>#openStoredSession:from:`.
- **Status:** Continue opens at once a pane that shows the execution which continues the session, then its chat; the
  Spotter's selection continues a session that can continue the same way, and opens one that cannot (a sub-agent, one
  without a project folder) on the stored session's viewer.

### DEC-78 The installation changes at the swap; one operation protocol; an atomic folder step

- **Decision:** a work session's installation changes only at the swap: Refresh image and Update image keep the new
  installation for their own steps (`GtLWorkSession>>#installationIn:`) until the swap commits it. The operations a
  work session lists, a core Undo among them, answer one protocol defined in the core (`requestedBy`, `label`,
  `startedAt`, `kindKey`, `state`, `summary`). The folder step is atomic: the folder is made in the root's `creating/`,
  gets its ports and `session.json` there, then is renamed into `sessions/`; a folder of its name made meanwhile fails
  the rename and is kept. The carry of the session's own work writes a file named by its operation and skips what an
  earlier carried file holds; the Undo of a Refresh or Update is refused once a later one swapped in a newer image.
- **Reason:** what a restart reads must be what the journal says happened, not what an end action may restore; one
  protocol keeps every view and tool working for every operation a target lists; a rename is the only atomic step a
  file system gives, and `creating/` is never scanned.
- **Consequences:** a cut Create whose folder never reached `sessions/` has no row; the next activation removes its
  folder; an earlier cut Refresh that cannot be undone ends with Accept as is.
- **In the code:** `GtLWorkSession>>#installationIn:`, `GtLWorkSession>>#commitReplacementBy:`,
  `GtLImageRefresh>>#discardUnlessSwapped`, `GtLForgetCarriedWorkAction`, `GtLCarriedWork class>>#fileNameOf:`,
  `GtLOperationTarget>>#refusalToUndo:`, `GtLRemoveImageNewAction`, `GtLWorkSession>>#createFolderIn:`,
  `GtLWorkbench>>#sweepCreatingFolders`, `GtLOperationTarget>>#plan:repairsTheLastOperationOfKind:`;
  `GtLWorkbenchBridgeExamples>>#aRefreshCutAtItsSwapLeavesTheSessionOnItsImageAfterARestart`.

### DEC-79 No compatibility names before the first release

- **Decision:** until its first release the workbench keeps no alias, no reader of an earlier name and no forwarder of
  its own names. `settings.json` names the offered setup types by their form choice (`none`, `bedrock`; `plain`,
  `codexHome`).
- **Reason:** each alias is code, examples and text that a new user meets without having anything of the earlier names.
- **Consequences:** a script that uses a removed name is refused with a reason that names the current ones, or a
  removed selector is not understood; a record of a removed type reads unresolved (DEC-14).
- **In the code:** `GtLSetupTypesSettingType>>#jsonOf:`, `GtLSetupTypesSettingType>>#namesOf:`,
  `GtLWorkSessionRequest>>#offeredChoicesOf:`, `GtLWorkSessionRequest>>#useClaudeSetupChoice:`,
  `GtLWorkSessionRequest>>#useCodexSetupChoice:`;
  `GtLWorkbenchClaudeFolderExamples>>#noneIsTheChoiceNameOfTheOfferAndOfSettingsJson`.

### DEC-80 The examples of each package are in its examples package

- **Decision:** every package of the baseline but the example client's has an examples package `<package>-Examples`,
  holding its example classes and what only they use (fakes, fixtures, example actions, planners and signals,
  client-shaped examples, example-only choices) and, as extension methods, the methods of production classes only
  examples send. Its tags are the topics of its package, and `Support` for classes without examples. The example
  client's writer of the agent configuration is image-side, so it is in `Gt4Llm-Workbench-ExampleClient`. The baseline
  lists each examples package after its package; the group `Examples` holds them and `Core` has none.
- **Reason:** the split follows gt4llm's `Gt4LlmCore-Examples`; a class stays in production when production code or a
  client names it (the block strategies), and a method when production sends it to its class.
- **Consequences:** a `Core` load has no example or fake, and agent images load none; no other package names an
  examples class or sends a selector only they implement
  (`GtLWorkbenchRepositoryExamples>>#examplesAreInTheirOwnPackages`); `GtLWorkbenchPackages packageNames` includes the
  examples packages, so the code policy, the requirement coverage and the export cover them.
- **In the code:** `BaselineOfGt4LlmWorkbench>>#baseline:`, `GtLWorkbenchPackages class>>#optionalAgentImagePackages`,
  `GtLAgentImagePackageExamples>>#gapsOfTheGenericPackages`.

### DEC-81 The format reset: formats start at 1, from a new root folder

- **Decision:** every format is version 1, in its current shape; until the first release a change of a format or of
  the image contract is made in place, at version 1. What stays: `GtLFileFormat` with its version, kind (`#durable`,
  `#record`, `#lenient`) and version key; `GtLJsonFile`, which keeps unknown keys at every level and leaves a newer
  file read-only; the `typeVersion` of records and the unresolved record; the image contract. There are no migration
  steps, no backups, no compatible-format declarations and no type aliases. The code version
  (`GtLAgentImageStartup class>>#codeVersion`) is no file format: it compares the code of two images, so it only grows;
  it is 7, and so is `GtLOwnCodePolicy class>>#oldestOwnCodeVersion`, so code from before the reset is never kept (code
  that names no version counts as 0). A root whose `settings.json` is of a newer format was written by another
  workbench version: that is one problem of the workbench (`GtLWorkbench>>#rootProblem`: "choose a new root folder"),
  which refuses Create and every change of a setting or a category; the rest is decided file by file, and Stop, Kill,
  Delete and the quit policy's shutdowns still run. Nothing marks a root, and `GtLWorkbench>>#mayWrite` writes
  nothing. After the first release, a change of a durable format raises its version by one and adds, in the same
  commit, the reading of the older version with an example on a fixture of the old shape.
- **Reason:** versions, kinds and the read-only newer file are what a first release needs; version numbers above 1
  with no reader of the lower ones would mean nothing; the code version must keep growing, because existing
  installations used in place and developer images carry older code that cannot read today's files; a root marker
  would be one more file to keep, and a root this workbench writes can never refuse itself.
- **Consequences:** the user starts from a new root folder; an old root with a newer `settings.json` shows the problem
  while Stop and Delete still clear it up; an agent image with older code gets the workbench image's code under Take it
  if newer and Take the workbench image's code, and Keep its own code refuses it.
- **In the code:** `GtLFileFormat`, `GtLJsonFile`, `GtLFormatReading`, `GtLTrashEntry>>#writeMarker:`,
  `GtLAgentImageStartup class>>#codeVersion`, `GtLOwnCodePolicy class>>#oldestOwnCodeVersion`,
  `GtLWorkbench>>#rootProblem`, `GtLWorkbench>>#createRefusal`, `GtLOperationCondition class>>#needsWritableDescriptor`;
  `GtLCodePolicyExamples>>#codeOfTheVersionsBeforeSevenIsNeverKept`,
  `GtLWorkbenchRootOfAnotherVersionExamples>>#stopAndDeleteStillRunInARootOfAnotherVersion`.

### DEC-82 A plan is admitted only in the lease tenure it was made in

- **Decision:** a lease tenure is one VM session holding the lease without interruption. It begins when the image
  starts and each time the image comes to hold the lease other than by renewing its own lock
  (`GtLOperationIds>>#beginNextTenure`): an exclusive create of `lease.lock` (also of a lock that vanished while held),
  a take-over of a stale lock, its own lock found while it was not held; each also makes every target read its
  journals again. Every plan id names its tenure (`GtLOperationIds>>#tenure`, `GtLOperationIds>>#next`), and the runner
  admits a plan only in its tenure (`GtLOperationIds>>#isOfMyTenure:`); a read-only plan is never stale. The epoch rule
  stays for operations within one tenure.
- **Reason:** a VM-session test admits a plan made before a lease change; a count kept in the plan would be the same
  rule with a second number, while the id already names where the plan was made.
- **Consequences:** a plan shown before a restart or before another image held the lease is shown again; plan ids
  come from the environment's ids, so a client that makes them by hand is refused as stale.
- **In the code:** `GtLOperationIds`, `GtLOperationEnvironment>>#noteLease:`, `GtLOperationEnvironment>>#noteLeaseTaken:`,
  `GtLWorkbenchLease>>#beTakenFrom:`, `GtLWorkbench>>#noteLeaseTakenFrom:`, `GtLOperationAdmission>>#tenureRefusalOf:`;
  `GtLOperationLeaseExamples>>#aPlanShownBeforeAnotherImageHeldTheLeaseIsStale`.

### DEC-83 One confirmation, one admission, one end

- **Decision:**
  - **One confirmation.** A kind's destructiveness reaches its plan, so the journaled plan of a Kill or a Delete says
    `destructive`. A submit carries the digest of the plan a person was shown and confirmed, or nil: the Run of a plan
    shown and a menu that shows its plan first pass the digest; a click that runs at once, a script, an MCP tool and an
    agent image pass nil. One rule refuses a destructive or lossy plan without the matching digest, unless the planner
    of its kind allows it (`GtLPlanner>>#refusalWithoutConfirmationOf:`: a Delete that loses no work).
  - **Children run under the parent's confirmation of what they lose.** A loss is a value (`GtLLoss`: what, of which
    work session and process). A child is submitted with the digest of its fresh plan only when that plan loses no more
    than its parent's step showed, and is refused with the difference otherwise
    (`GtLWorkSession>>#submitChild:of:losingAtMost:`). The quit policy is the person's standing choice and confirms its
    own plan on the quit path only (`GtLStopAll>>#beConfirmedByTheQuitPolicy`); a script's `stopAllBlocking` and the
    workbench agent cannot confirm.
  - **One admission.** The runner owns one `GtLOperationAdmission`: named rules (`GtLAdmissionRule`) in a fixed order,
    each in its phase, judging one attempt (`GtLAdmissionAttempt`). Unlocked: target, already submitted, busy, the
    client's rules, plan refusal, repair rule, basis, confirmation. Locked, inside the runner's mutex: already submitted
    and busy again, lease, restored, running elsewhere, tenure, epoch, facts generation, running limit. The workbench
    adds its rules after busy (`GtLWorkbench>>#admissionRules`). A preview asks the unlocked rules but the confirmation,
    again only when what they read changed. Every refusal names its rule and ends one way; the Rules view and an
    operation's Admission view show them. A work session's operation plans its steps once, before its admission.
  - **One end.** An operation's end is one GT promise (`GtLOperation>>#endPromise`), settled once with the outcome, also
    when it cannot be computed. `whenEnded:` subscribes through it; a failing block is one of the operation's problems.
    An error that escapes `run`, under every scheduler, ends the operation failed. Every wait polls through the
    environment's poller (`GtLOperationEnvironment>>#waitForTheEndsOf:within:`, `GtLStepContext>>#waitFor:until:timeout:`).
  - **No wait in the UI process.** `GtLWorkbench>>#change:to:` and `GtLWorkSession>>#rename:` answer the operation at
    once and the views show its outcome; `GtLWorkbench>>#changeSettingAt:to:` waits for it in a process of its own and
    answers at once in the UI process.
- **Reason:** a confirmation the code supplies is none: only the digest of the plan shown says a person saw it; a
  child planned when its step runs may lose more than was shown; one ordered list of named rules is what a refusal can
  name and a view can show; busy is asked first for a quick answer and again in the mutex to be atomic; a GT promise
  settles once and runs a late subscriber at once; a UI that waits freezes.
- **Consequences:** a script that means to run a destructive or lossy plan makes it, reads it and submits it with its
  digest (`GtLWorkSessionSubmissions>>#submit:confirmed:`); the refusal names each step that loses work; a plan made
  from the menu keeps its journaled request, so its digest is the one submitted.
- **In the code:** `GtLOperationAdmission`, `GtLAdmissionRule`, `GtLAdmissionAttempt`, `GtLLoss`,
  `GtLOperationRunner>>#submitOperation:confirmed:`, `GtLOperation>>#endPromise`, `GtLOperation>>#settleEnd`,
  `GtLOperation>>#whenEnded:`, `GtLOperation>>#waitWithin:`, `GtLWorkbench>>#admissionRules`, `GtLStopAll`,
  `GtLWorkSessionOperation>>#kindStateRefusalIn:`, `GtLWorkSessionOperation>>#judgePreview`,
  `GtLSettingEditorElement>>#showEndOf:`, `GtLQuitPolicyToggleElement`;
  `GtLOperationRunnerExamples>>#theAdmissionAsksItsRulesInOneNamedOrder`,
  `GtLWorkbenchStopAllExamples>>#aChildThatWouldLoseMoreThanItsParentShowedIsRefused`.

### DEC-84 One scheduler, one owner of processes, one problems list, announcements

- **Decision:**
  - **One scheduler.** Each operation environment has one `GtLOperationScheduler`: `GtLInlineScheduler` (the default)
    runs operations and background work in the caller, `GtLForkingScheduler` each in a process of its own at its
    priority (the workbench's, at its background priority). The examples' schedulers subclass the core's
    (`GtLSteppedScheduler`). An admitted operation is pending until its scheduler runs it.
  - **Background work is a GT promise** of the scheduler (`GtLOperationScheduler>>#promiseOf:named:`): image
    evaluations, the read of the continuable conversations, an enabling or disabling, the settle of an end after its
    probe, Stop all's pass, through `GtLWorkbench>>#inBackground:named:noting:then:`, whose errors are monitor errors
    with the caller's text. The control channel's time-out keeps its own process (`GtLControlChannel>>#within:`).
  - **One owner of processes.** An operation's OS processes are one `GtLOwnedProcesses`: the commit point's hand-over,
    the TERM of every tree at a cancel, a lost lease or a terminate, and at an end that is not done the stop of what is
    left after the undo. A process that survives the end is a note of its work session until it is gone.
  - **One problems list per work session.** `GtLWorkSessionProblems` holds blocking problems (the state Descriptor
    problem) and notes; its Problems view lists both, and a probe keeps a snapshot.
  - **Announcements.** The environment announces one `GtLOperationEventAppended` per event, in the appending process,
    outside every lock; `GtLOperationEnvironment>>#subscribe:` guards each subscriber. The order among subscribers is
    not guaranteed.
  - A second submit of one operation while the first plans is refused as already submitted
    (`GtLWorkSessionSubmissions>>#resubmissionOf:`). A rotation keeps its lock file and its set-aside file.
- **Reason:** one seam for where work runs keeps examples deterministic and the workbench responsive with the same
  code; a promise tells its end and its error, so a caller never waits and never forks; one object stops an
  operation's processes knowing what each leaves; `valueWithin:onTimeout:` would cut the caller's own process and its
  time-out notification can be swallowed; without the rotation lock two images rotate one journal at once.
- **Consequences:** an example that drives concurrency gives its environment a scheduler (`scheduler:`); the core
  stops at its end what an abandoned operation still owns.
- **In the code:** `GtLOperationScheduler`, `GtLInlineScheduler`, `GtLForkingScheduler`,
  `GtLOperationScheduler>>#promiseOf:named:`, `GtLWorkbench>>#inBackground:named:noting:then:`, `GtLOwnedProcesses`,
  `GtLOperation>>#state`, `GtLWorkSessionProblems`, `GtLOperationEventAppended`,
  `GtLOperationEnvironment>>#subscribe:`, `GtLWorkSessionSubmissions>>#resubmissionOf:`;
  `GtLOperationRunnerExamples>>#backgroundWorkIsAPromiseOfTheScheduler`.

### DEC-85 One JSON, checksums in the image, a smaller host

- **Decision:**
  - **One JSON.** `GtLCanonicalJson` (`Gt4Llm-Host`, on NeoJSON) is how the workbench writes and reads JSON: keys
    sorted at every level, symbols as strings, other collections as arrays, no infinite or NaN number; files printed
    with tabs, journal lines on one line. Its digest is the first 16 hex characters of the SHA-256 of the canonical
    line. Files of other programs (Claude's settings and trust files) are written in the order they were read. Only the
    sources an agent image evaluates, the STON values the control channel carries, `doc/requirements.ston` and the
    transcripts use NeoJSON or STON directly (HOW-TO-WORK §7.2).
  - **Every JSON file of the workbench names its format.** The folder marker, the pulse, the interrupt request and the
    interrupt report declare a `GtLFileFormat`; a marker of a newer format leaves its folder unmarked, a newer report
    is left out, a newer or torn request is deleted unanswered.
  - **Checksums in the image.** `GtLFileService>>#sha256Of:` reads a regular file in chunks into `LcEvpSHA256` on every
    system.
  - **Downloads stay on curl** (or wget on Linux); a switch to Zn waits for one check on Linux (`PLAN.md` section 7).
  - **A smaller host.** The host holds what differs between systems and what a scenario fakes: processes, files, the
    shell's lines, the layout, the account. Trust keys belong to the agent kinds (`GtLAgentKind>>#trustKeyOf:in:`) and
    the terminal to the workbench (`GtLTerminalApplication class>>#defaultOn:`). The fake host's processes service
    fakes the process calls.
  - **Image operations.** `GtLImageController` is the one class the image actions act on. A make-once's lock names its
    owner by process identity, a token and the subject; an owner whose process is not alive is gone.
- **Reason:** equal values written as equal text make digests and diffs independent of construction order; a checksum
  in the image is the same everywhere and needs no tool; Zn's defaults accept self-signed certificates and fail on long
  headers; a host that holds only what differs is the seam a new system implements.
- **Consequences:** digests over JSON are of the canonical text; readers get keys sorted.
- **In the code:** `GtLCanonicalJson`, `GtLAtomicFile`, `GtLFileFormat>>#write:toFile:`,
  `GtLFolderMarker class>>#jsonFormat`, `GtLImagePulse class>>#jsonFormat`,
  `GtLImageWatchdog class>>#interruptRequestFormat`, `GtLFileService>>#sha256Of:`, `GtLDownloadAction`,
  `GtLAgentKind>>#trustKeyOf:in:`, `GtLTerminalApplication class>>#defaultOn:`,
  `GtLProcessService>>#hostProcessOf:name:on:`, `GtLImageController`, `GtLImageProcessAction`, `GtLMakeOnce`;
  `GtLHostExamples>>#theSha256OfAFileIsComputedInTheImageOnEverySystem`.

### DEC-86 Fixed work session ids; the journal, the pending undo and the step in their own objects

- **Decision:**
  - **A work session's id is fixed when its Create is planned.** The plan chooses the name
    (`GtLWorkSessionRequest>>#sessionNameNoting:`) that no folder and no work session has; it is the work session's and
    its target's id from Create's first line on. Run asks again and adds the row in one critical section
    (`GtLWorkbench>>#create:previewed:`), so a name taken since refuses the Run before any line. No target changes its
    id. A work session's target keeps its journal in the session folder.
  - **A work session's operations are those of its own life**, which starts at its latest Create
    (`GtLWorkSessionOperationTarget>>#ownLifeOf:`); every reader reads that life only, and a repair of an earlier life
    is refused as such (`GtLOperationTarget>>#operationsOfEveryLife`).
  - **The journal in three parts:** `GtLJournal` (what callers use), `GtLJournalParser` (bytes to lines, events and
    operations, with no file and no lock) and `GtLJournalRotation` (the files, rotated under a lock).
  - **The pending undo is an object** (`GtLPendingUndo`): the undo recorded before each change, its run on a failure
    or cancel, what an Undo runs, and the processes it would reach. The event log stays in the operation.
  - **A step's progress is a value** (`GtLStepProgress`).
- **Reason:** an id known from the first line needs no rename and no memory of ids; a parser with no file and no lock
  is shared by the rotation and the reads; the undo is a concept a person uses; the event log moves with the lease and
  the end, so it stays in one object.
- **Consequences:** a preview and its Run use one name; a Create of a name taken between the plan and the Run is
  refused and shown again.
- **In the code:** `GtLWorkSessionRequest>>#sessionNameNoting:`, `GtLWorkbench>>#isSessionNameTaken:`,
  `GtLWorkbench>>#create:previewed:`, `GtLOperationTarget>>#isRegistered`, `GtLJournal`, `GtLJournalParser`,
  `GtLJournalRotation`, `GtLPendingUndo`, `GtLStepProgress`, `GtLWorkSessionOperation>>#previewKey`,
  `GtLWorkSessionOperationTarget>>#ownLifeOf:`, `GtLOperationTarget>>#operationsOfEveryLife`;
  `GtLWorkbenchNamingExamples>>#theTargetOfACreateKeepsTheIdItsPlanGaveIt`.

### DEC-87 The workbench model in parts; one meaning per API name; the remote protocol in one place

- **Decision:**
  - **Settings.** A setting's declaration (`GtLWorkbenchSetting`) holds its group and default; the settings hold the
    values set, keyed by setting (`GtLWorkbenchSettings>>#at:`, `#at:put:`), with one-line getters; the file, its read,
    the values it refused and why it cannot be written are `GtLWorkbenchSettingsFile`'s. A default that follows another
    setting is written as `null` while it has no value of its own, so it keeps following after a save.
  - **The spec in two halves** that mirror its record: `GtLAgentImageSpec` (`image`) and `GtLAgentSpec` (`agent`); the
    spec forwards only readers, and what edits a spec sets the half it changes.
  - **Parts with a name:** `GtLWorkSessionProbeLedger` (what the monitor last saw and the ends waiting for its next
    probe), `GtLWorkSessionAgent` (the agent behaviour of a work session), `GtLWorkSessionChatSource`,
    `GtLWorkbenchUiMemory` (the New session draft, the form's size, the folded categories),
    `GtLAgentEnvironmentResolution` (the rules of an agent's environment), `GtLRunMcpServers` (a run's MCP servers,
    key `mcpServers`, keeping unknown keys).
  - **One meaning per API name.** `GtLWorkSession>>#sendPrompt:` and the MCP tool sendPrompt mean the same: a stopped
    image is started first to continue the current conversation; a new conversation needs a running image. Every other
    launch is `GtLWorkSession>>#launch:` with a `GtLAgentLaunch`; a setting changes through `GtLWorkbench>>#change:to:`,
    or `changeSettingAt:to:` for a script; a work session is created by `create:` or a plan's `run`.
  - **The remote protocol in one place.** Each message the workbench image sends to an object of an agent image is a
    class-side method of the class that answers it, in its protocol `remote`, built from a literal selector
    (`GtLRemoteSource class>>#to:send:with:`); an argument is a literal or an expression that makes the value in the
    agent image (`GtLRemoteSource class>>#expression:`). `GtLRemoteSourceExamples` checks that each global a remote
    source names and each selector it sends is in a package an agent image loads; it is a guard for the shapes the code
    uses, not a proof (it does not see `perform:` or a source held in a slot).
  - **No format tests.** The activity builder knows no format; the agent kind makes the stored session of a transcript
    (`GtLAgentKind>>#storedSessionOn:`) and says whether its ACP sessions continue by resume.
  - **Writes of a setting outside the Settings view** (Bedrock values saved from a request, the workbench MCP tools'
    port, the quit flag reset) go through one method, `GtLWorkbench>>#writeSettings:`, which checks the value by its
    type, changes memory only once the file is written, and answers a refused write with the reason.
- **Reason:** an object a reader can name in one sentence is found, viewed and tested on its own, and a split that only
  forwards is not made; a script and a tool that say the same do the same; a literal selector makes the remote protocol
  visible to senders, implementors and refactorings; polymorphism of the kinds and entries lets another agent fit
  without a branch; the direct setting writes record what a process did at its start or quit.
- **Consequences:** an MCP sendPrompt to a stopped work session starts it and continues; a `settings.json` written by
  this workbench has `"saveTimeoutSeconds": null` while the save timeout follows the start timeout.
- **In the code:** `GtLWorkbenchSettings`, `GtLWorkbenchSetting`, `GtLWorkbenchSettingsFile`, `GtLWorkSessionSpec`,
  `GtLAgentImageSpec`, `GtLAgentSpec`, `GtLWorkSessionProbeLedger`, `GtLWorkSessionAgent`, `GtLWorkSessionChatSource`,
  `GtLWorkbenchUiMemory`, `GtLAgentEnvironmentResolution`, `GtLRunMcpServers`, `GtLRemoteSource`, `GtLSendPromptTool`,
  `GtLWorkbench>>#writeSettings:`, `GtLWorkSessionImageController class>>#textSourceOf:`;
  `GtLRemoteSourceExamples>>#everyRemoteSourceNamesOnlyWhatAnAgentImageHas`.

### DEC-88 The UI in parts: fields of one protocol, Brick's updater, pages as models, one place for text looks

- **Decision:**
  - **Fields of one protocol.** Each part of the New session form is a field (`GtLRequestFieldElement`): made on the
    form (`on:`), refreshed from the request after each change (`refreshFor:`), summed up in its section's line
    (`summaryIn:`). The form keeps one list of sections (`GtLFormSection`), its own and those the agent kind gives. A
    Claude setup type answers the element of its values (`GtLClaudeSetup>>#newFormElementOn:`), and agent folder
    policies are form choices.
  - **Brick's updater.** An element that follows an announcer holds a `GtLAnnouncementUpdater`, a `BrElementUpdater`
    that follows one announcer at a time; the Start card's list updates only when the work sessions change.
  - **No file read in the UI process for what repeats.** Updates and views read no file in the UI process
    (`GtLUiProcess class>>#isTheActiveProcess`): the cards show the lease's holder as last read, and the monitor's check
    announces a change of what the holder lets this image do (`GtLWorkbenchLeaseChanged`). A person's submit admits in
    place, so its refusal shows at once.
  - **A page is a model and an element**: `GtLPendingAgentRequests` and `GtLPendingAgentRequestsElement`.
  - **One place for text looks.** `GtLTextStyles` gives the captions, hints, notes and labels of the workbench
    package; the packages below it keep their own. The note of the Workbench tool and the Start card is
    `GtLWorkbench>>#stateNote`.
- **Reason:** a field that refreshes itself is read, viewed and tested alone, and a new part does not touch the form;
  Brick's updater already keeps at most one update waiting and postpones it for a hidden element; a model with views is
  what a script and an inspector use.
- **Consequences:** the element ids stay, so the scripter examples drive the form and the cards; a client's agent kind
  adds its sections and a client's setup type its box.
- **In the code:** `GtLRequestFieldElement`, `GtLFormSection`, `GtLWorkSessionRequestElement>>#showSectionsOf:`,
  `GtLBedrockSettingsElement`, `GtLClaudeSetup>>#newFormElementOn:`, `GtLAnnouncementUpdater`,
  `GtLPendingAgentRequests`, `GtLPendingAgentRequestsElement`, `GtLTextStyles`, `GtLWorkbench>>#stateNote`,
  `GtLUiProcess`, `GtLWorkbenchLease>>#noteHolder:`;
  `GtLWorkbenchRepositoryExamples>>#theWorkbenchTextsTakeTheirGreyFromTheTextStyles`.

### DEC-89 Names for humans

- **Decision:**
  - **A class says what it is.** `GtLStepContext` (what an action's check, undo and change get while the step runs),
    `GtLOperationTarget` and its family (`GtLImageOperationTarget`, `GtLWorkSessionOperationTarget`,
    `GtLWorkbenchOperationTarget`, `GtLAgentImageOperationTarget`), `GtLPlanFacts`, `GtLCheckResult` (the answer of
    `checkIn:`), `GtLActionParameter`, `GtLStepTrace`, `GtLReadOnlyHostRefusal`, `GtLCommandResult`, `GtLUnknownKeys`,
    `GtLLockFile`, `GtLBeaconSignal`, `GtLConditionPoller`, `GtLRunningLimit`, `GtLMakeOnce`,
    `GtLWorkSessionSubmissions` (it never queues), `GtLWorkbenchSystem` (the machine as the workbench sees it: host,
    clock, ports, poller, scheduler), `GtLAgentEnvironmentVariables`, `GtLWorkbenchMcpTool` (one MCP tool; the
    Workbench tool is the UI tab), `GtLWorkSessionProbe`, `GtLStatusBadge`, `GtLStartCardElement`, `GtLAgentImageStartup`,
    `GtLStartupStatus`, `GtLImageController`.
  - **Actions are named verb first**, as planners are (`GtLStartImageAction`, `GtLQuitImageAction`,
    `GtLWaitForImageExitAction`, `GtLCheckNoLiveImageAction`); their types (`image.start`, …) stay.
  - **Run modes** everywhere (`GtLAgentRunMode` and its subclasses, `runMode`, the role `#runMode`).
  - **Undo everywhere:** `undoActionIn:`, `addUndo:`, `planUndoOn:`, `planAgainOn:`, `planAcceptAsIsOn:`, `newUndoOf:`,
    and the journal events `undoRecorded`, `undoStarted`, `undoEnded`.
  - **A selector says its receiver's concept**, receiver by receiver: `GtLStepRun>>#stepContext`, `own:`/`disown:` of a
    process, `GtLWorkSession>>#submissions`, `system` of the workbench (the operation environment, the agent image
    environment and the environment variables keep `environment`), the condition poller's `poller`.
  - **Kind keys equal their labels and planners**: `newConversation`, `continueConversation`, `startAndContinue`,
    `openAGtWindow`, `startWithAGtWindow`, `stopWithoutSaving`, `answerAgent`; a few are shorter (`interruptImage`,
    `closeWorlds`, `changeCodePolicy`, `rename`).
  - **No name a newcomer would misread**: `GtLBeaconEmitter`, `GtLWorkSessionProbeLedger`, `GtLJournalParser`
    (`GtLJournalReading` is one read), `GtLResolvedEnvironmentVariable`, `GtLLeaseReading`, the image controller of an
    image target (`GtLImageOperationTarget>>#imageController`), the workbench MCP tools (`GtLWorkbenchMcpToolsService`,
    the setting `workbenchMcpToolsPort`).
  - **Kept**, each questioned: the core's words (`GtLOperation`, `GtLPlan`, `GtLAction`, `GtLJournal`), `GtLStepRun`,
    the environments that are what something runs in, `checkIn:` and `performIn:`, the action types, `GtLWaitFailed`,
    the ACP driver's permission selectors (ACP's own term).
  - **One name per concept** in UI labels, MCP descriptions and documents:

    | Concept | Name | Not |
    |---|---|---|
    | a GT image with its agent, made by the workbench | work session (short buttons and tabs: New session…, Sessions) | session; gt4llm's ACP session and Claude's session id are other things |
    | a new work session that goes on with an old conversation | Continue in a new work session… | Continue a conversation… |
    | a command line that continues a conversation in a terminal | Resume lines (the tab), Resume in a terminal (its column) | Restore |
    | where a work session's Claude Code gets its settings | Claude settings type (the code: `GtLClaudeSetup`) | Claude setup in a text a user reads |
    | an agent that another agent starts for a task | subagent | sub-agent |
    | the start of a stopped work session's image only | Start image, the MCP tool `startImage` | start work session |
    | a work session whose Delete passed its commit point | Deleted | Stopped |

- **Reason:** a reader who meets a name for the first time should know what the object is without its history.
- **Consequences:** the startup script and the remote sources name `GtLAgentImageStartup`, so code that names the
  startup class otherwise answers none of them: the code version and the oldest own code version are 7; persisted
  names changed in place at version 1 (DEC-81), so the user starts from a new root folder.
- **In the code:** the names above; `GtLAgentImageStartup class>>#codeVersion`,
  `GtLOwnCodePolicy class>>#oldestOwnCodeVersion`; `GtLCodePolicyExamples>>#codeOfTheVersionsBeforeSevenIsNeverKept`.

### DEC-90 The largest objects: split where a part has a name of its own

- **Decision:** a part is made when it can be named in one sentence, holds state of its own or one rule a reader looks
  for, and has a view; callers then send to the part (`aWorkSession agent currentRun`, `aWorkbench beaconLog file`,
  `aDriver tabs markedWorld`). The whole keeps a one-line delegation only for its documented scripting API (what the
  scripting page, the skill page and the MCP tools send: `GtLWorkSession>>#lastAnswer`, `GtLWorkSession>>#latestProbe`,
  `GtLWorkSession>>#submit:`, `GtLWorkbench>>#workSessions`). Made: `GtLWorkSessionDescriptorFile` (`session.json` of
  one work session as last read or written, with the read-modify-write that never writes over a newer or unreadable
  file), `GtLWorkbenchBeaconLog` (the Beacon log of a workbench), `GtLAcpTabs` (the ACP tabs of an agent image); the
  runs and conversations are asked of `GtLWorkSession>>#agent`. Declined: the agent kinds' request edits as parts (no
  state of their own, a back pointer for every rule), a third object around `GtLWorkSessionCategories`, the read-back
  side of `GtLOperation`, the restored processes and heartbeat of the startup, the turn tracking of `GtLAgentRun` (keys
  of the run's own record).
- **Reason:** an object a reader can name finds, views and tests its rule alone; a part that only holds methods over
  another object's state, or only forwards, adds a hop without a place a reader would look.
- **Consequences:** no persisted format changes; scripts ask a work session's agent for its runs and conversations.
- **In the code:** `GtLWorkSessionDescriptorFile`, `GtLWorkSession>>#descriptorFile`,
  `GtLWorkSessionDescriptorFile>>#writeUnlessReadOnly`, `GtLWorkbenchBeaconLog`, `GtLWorkbench>>#beaconLog`,
  `GtLAcpTabs`, `GtLAcpSessionDriver>>#tabs`, `GtLWorkSession>>#agent`, `GtLWorkSessionStatus>>#probe`.

### DEC-91 A kind carries its label, description and menu group; one plan per menu item; Help on that plan

- **Decision:**
  - **One label per kind.** Every menu item, header button, preview, Help and the workbench menu show the kind's
    label; a planner that names its plan uses the same label (Delete unused work sessions).
  - **A description per kind.** Each kind says in two or three sentences what it does, for a person
    (`GtLOperationKind>>#description:`). The previews, Help, the Plan view of its operations, the Kinds view of the
    registry show that text. The MCP tool that runs it is read by the calling agent: it takes only the description's
    first sentence (`GtLOperationKind>>#leadSentence`), then says what the tool does further and answers, naming only
    tools and states that exist and no menu label.
  - **The kind names its menu group** (`GtLOperationKind>>#menuGroup:`), and the group decides the menu
    (`GtLWorkSessionMenuItem class>>#menuGroups`): Lifecycle holds Start (Start and continue, Start image, Start with
    a GT window, Retry), Stop (Stop agent, Shut down, Stop image, Stop without saving, Kill image), Processes,
    Installation and Removal; Actions holds Inspection, Operation, Agent, Worlds and Problems. A kind is in one menu
    only, and each menu's tooltip names its groups.
  - **Header buttons are menu items.** A header action (`GtLOperationKind>>#beHeaderAction`) also has a button in the
    work session header while its state allows it: an item of the same kind, made for the header, with the same label
    as in its menu. A stopped work session with a conversation shows Start and continue and Start image; one without,
    Start image.
  - **One plan per menu item, kept while it is current.** An item keeps its plan (`GtLWorkSessionMenuItem>>#plan`);
    that plan decides its "…" and its click, and its preview, Help and Run use it. Once the plan was submitted, or the
    target's epoch or facts moved on (the admission would refuse it as stale), the item plans again and its click
    follows that plan, so a pinned menu's click and a header button never submit a submitted or stale plan.
  - **The preview is short; Help explains.** The preview shows the label, the description, a summary line in grey
    (steps, after which step it is not undone, and for a plan that loses work that you confirm it), one line per loss or the refusal, and the
    buttons Run, Run and inspect, Inspect plan and Help. Help (`GtLOperationHelp`) opens on the same plan: what the
    kind does, where it is allowed, whether it is allowed now, the summary, the losses and the numbered steps, with
    Inspect plan. Inspect plan opens the operation on its Plan view (description, the same summary, numbered steps); the table
    is Plan details. One element draws the steps for both (`GtLPlanStepsElement`).
  - A refused item shows no icon of a click.
- **Reason:** a person reads the same words for an operation wherever it is offered, finds every start and stop in
  one place, and reads what a click will do before it runs; one plan per item makes the plan shown the plan run.
  The toolbar and lifecycle flags and the key lists of the menu groups said the same thing in three places.
- **Consequences:** a client kind names its group and its description, and says `beHeaderAction` for a header
  button; a kind without a group, other than Create and the workbench's kinds, is in the Actions menu, in the group
  Other. Resume in a terminal keeps its own place.
- **In the code:** `GtLOperationKind>>#description`, `GtLOperationKind>>#menuGroup`,
  `GtLOperationKind>>#isHeaderAction`, `GtLWorkSessionMenuItem class>>#menuGroups`,
  `GtLWorkSessionMenuItem class>>#tooltipOfMenu:`, `GtLWorkSessionMenuItem>>#plan`,
  `GtLWorkSession>>#headerMenuItems`, `GtLWorkSession>>#lifecycleMenuItems`, `GtLWorkSession>>#actionsMenuItems`,
  `GtLWorkSessionActionPlanElement`, `GtLOperationHelp`, `GtLPlanStepsElement`,
  `GtLWorkSessionOperation>>#gtPlanFor:`, `GtLWorkSessionOperationTool>>#description`;
  `GtLWorkbenchActionsExamples>>#everyHeaderButtonIsAnItemOfOneMenuWithTheSameLabel`,
  `GtLWorkbenchActionsExamples>>#aMenuItemKeepsItsPlanWhileItIsCurrent`,
  `GtLWorkbenchActionsExamples>>#aPinnedMenuOpensANewPlanOnASecondClick`,
  `GtLWorkbenchActionsExamples>>#aPinnedMenuItemRunsAfterAnotherOperation`,
  `GtLWorkbenchActionsExamples>>#aHeaderButtonClickedAfterAChangeRunsANewPlan`,
  `GtLWorkbenchMcpToolsExamples>>#operationToolDescriptionsNameOnlyToolsAndStatesThatExist`,
  `GtLWorkbenchRegistryExamples>>#everyKindSaysWhatItDoesInTwoOrThreeSentences`,
  `GtLWorkbenchScripterExamples>>#helpExplainsThePlanThePreviewShowsAndInspectsIt`.

### DEC-92 The work session button in the world toolbar

- **Decision:** an agent image shows its work session as a button at the right end of each world's toolbar, through
  a world action (`<gtWorldAction>`, an extension method of `GtWorldElement`). Its label is the title, else the id,
  cut at 28 characters; its tooltip says the title and the id whole; a click opens the dropdown with what the image
  knows of its work session and its actions. Its colour is the work session's marker colour darkened until white text
  on it has a contrast of at least 4.5 to 1, darker still while hovered or pressed. The dropdown's Title row says
  what the button says. Marking a world removes the label that earlier agent-image code put at
  the top of the world, also in a saved world.
- **Reason:** a label laid over the middle of the top bar is apart from what GT shows for the whole world, and white
  text on a light marker colour does not read; the world toolbar is where GT puts what belongs to the whole world, and a
  world action needs no element of GT to be replaced.
- **Consequences:** the button needs only what GT's world toolbar offers from v1.1.721 on (world actions and the
  toolbar's update). It is built in the agent image from what the image has: each marking, at startup and when the
  workbench marks the worlds again after a rename or a change of colour, reads the colour from the descriptor's
  appearance in the session folder (`GtLWorldMarking>>#title:tint:`), so the remote source stays the one message it
  is and the code version does not depend on it.
- **In the code:** `GtWorldElement>>#gtLWorkSessionButtonActionFor:`, `GtLWorldMarking>>#newWorkSessionButton`,
  `GtLWorldMarking>>#showButtonIn:`, `GtLWorldMarking>>#removeEarlierLabelIn:`,
  `GtLWorkSessionAppearance class>>#colorForWhiteText:`;
  `GtLAgentImagePackageExamples>>#markedWorldShowsTheWorkSessionButtonLastInItsToolbar`,
  `GtLAgentImagePackageExamples>>#workSessionButtonTextReadsOnEveryMarkerColour`,
  `GtLAgentImagePackageExamples>>#workSessionButtonFollowsANewTitleAndColour`.

### DEC-93 The pages in fine-grained snippets, each section under its heading

- **Decision:** the pages of the workbench's Lepiter database are written in fine-grained snippets. A heading is a text
  snippet that holds only the heading; the content of its section is the children of that snippet, and a sub-heading
  is nested under its heading the same way. A paragraph, a list or a code is a snippet of its own; an introduction
  before the first heading stays at the top level. A list whose items are each one line is one snippet; a list with an
  item of more than one sentence, a sub-list or a continuation paragraph is one snippet per item, siblings after their
  lead-in, each keeping its marker. A lead-in of one sentence stays with its list; of a longer lead-in only the last
  sentence does, and the sentences before it are a paragraph snippet. A placeholder in angle brackets is written so that
  it renders (in backticks). A page the
  workbench creates from a text (an instructions page) is written the same way. The text an agent reads from a page
  (`SKILL.md`, the instructions file) is one Markdown document: the snippets in reading order, one blank line between
  two of them at any depth and none after the last; gt4llm's exporter writes it so for every page it exports.
- **Reason:** in Lepiter a heading that holds its section folds it and moves it as one, and a page whose sections are
  nested shows its outline; a snippet per paragraph, and per item of a list of long items, is what a reader edits,
  links to and moves, while a list of one-line items reads best as one block. An export that wrote extra blank lines at
  the end of each nested section would leave artefacts of the nesting, which an agent reading the raw file sees.
- **Consequences:** a snippet added to a section is created as a child of its heading (`parentSnippetUid` of
  `createLepiterSnippets`); a guard example fails on a page out of that layout and names each snippet out of place.
  The text of a page does not depend on its nesting, so the skill page gives the same `SKILL.md` written flat or
  nested. The workbench requires a `Gt4LlmCore` whose `GtLAbstractLepiterContentExporter` has `visitInReadingOrder:`
  (README, *Requirements*); with an older one the text of a nested page gets extra blank lines at the end of each
  section.
- **In the code:** gt4llm's `GtLAbstractLepiterContentExporter>>#visitInReadingOrder:`; `GtLInstructionsPage>>#text`,
  `GtLInstructionsPage>>#createWithText:`, `GtLInstructionsPage>>#paragraphsOf:`,
  `GtLInstructionsPage class>>#headingLevelOf:` (the one rule of headings, as Lepiter parses them); `GtLPageLayoutCheck`,
  `GtLWorkbenchRepositoryExamples>>#workbenchPagesNestEachSectionUnderItsHeading`,
  `GtLWorkbenchRepositoryExamples>>#aFlatPageNamesEachMisplacedSnippetAndWhy`,
  `GtLWorkbenchSkillPartExamples>>#nestedSectionsWriteOneMarkdownDocument`,
  `GtLWorkbenchInstructionsExamples>>#aPageCreatedFromATextNestsEachSectionUnderItsHeading`,
  `GtLWorkbenchInstructionsExamples>>#aFencedBlockOfTheTextStaysOneSnippet`,
  `GtLWorkbenchInstructionsExamples>>#aHeadingFollowedByItsTextIsASnippetOfItsOwn`,
  `GtLWorkbenchInstructionsExamples>>#aLineLepiterReadsAsAHeadingIsAHeadingOfThePage`;
  `GtLLepiterContentExporterExamples>>#nestedSnippetsAreSeparatedOnceAtAnyDepth`,
  `GtLLepiterContentExporterExamples>>#pagesGivenOneByOneAreSeparatedOnce`.

### DEC-94 One chat in Gt4Llm-AgentSessions-UI; the live part in the workbench

- **Decision:** the full Chat of a work session is gt4llm's chat element (`GtLSessionChatElement`) on gt4llm's chat of
  the transcript (`GtLSessionChat`), the one the stored-session viewer shows. What it shows follows the viewer's rules:
  local and bash-mode commands and background-task continuations are turns, what a rewind or a retry left is hidden
  behind Left branches, what the agent said before its calls is shown, interrupted and rejected calls say so, the agent
  is named by its kind. The live part stays in the workbench: `GtLTranscript` grows the chat with each batch it reads,
  under its own lock, which is the chat's (`GtLTranscript>>#chat`); the chat's life is one holder's
  (`GtLTranscriptChat`): the transcript of the current conversation keeps its chat, the others hold theirs weakly, so
  that an earlier conversation's chat lives while a view shows it.
  `GtLWorkSessionChatRun`, the chat's run, says what the file does not: the turn the agent works on, waiting for
  permission, a turn that did not end or that a Stop hook or an ACP end of turn ended, the prompt the transcript does
  not show yet, the outside-server flag and the In the image button of a call; a click on a call in any view opens the
  chat's call, and the button the call as the agent image ran it, made when it is clicked and found by its tool use id
  in the chat of the moment, so that nothing keeps a chat for it (`GtLWorkSession>>#imageToolCallFor:`).
  `GtLWorkSessionLiveChatElement` follows the work session and sends the element `update`, or `chat:` when the current
  conversation changed. Following is decided when content arrives, as in the ACP chat: when the end was in view just
  before an update (to within a point, `GtLSessionChatElement class>>#endTolerance`), the element shows the end again
  (`GtLSessionChatElement>>#showTheEnd`) and keeps it in view on the rows' real heights through the next layouts, also
  when a row grows a frame later, until the user scrolls up or presses the mouse in the list, its scrollbar too
  (`GtLSessionChatElement>>#stopReachingTheEnd`); a series of scrolls that never reaches the end stops after
  `GtLSessionChatElement class>>#endScrollsInARowLimit`. Last turn, a prompt sent from the composer and a
  resize that keeps the end in view show the end. Each conversation's chat has a run of its own
  (`GtLWorkSession>>#chatRunOf:`): an earlier conversation's chat shows only what its runs reported, never the current
  prompt. A Codex chat grows on the agent kind's entry reader (`GtLSessionChat class>>#growingWith:`), named by the
  kind; a chat made after part of the file was read catches up (`GtLSessionChat>>#readUpTo:`). The extras of a tool
  call are data (`GtLSessionChatToolCallExtra`), which the element renders.
- **Reason:** what the workbench shows is the stored session with what the run adds; one implementation means one set
  of rules for both chats, and the viewer's rules are the right ones for a file. Growing the chat with the activity's
  batches reads the file once; the chat's lock being the transcript's means a view waits for one batch at most.
- **Consequences:** a live chat keeps the entries of its file in memory, without the data of a pasted image or
  document (`GtLSessionPrompt>>#forgetAttachmentData`): between 1.3 and 1.9 times the file's size
  (measured on generated real-shaped files of 29 and 33 MB, the larger share for files whose tool results are long),
  and the activity only its facts (DEC-95: 1.5 MB for a 29 MB file); only the current conversation's is kept. A chat asked for after part
  of the file was read catches up in a background process below the monitor's priority
  (`GtLTranscriptChat>>#buildInTheBackground`), never in the UI process nor in the monitor's tick, one build at a
  time (the tick asks no chat: while the current conversation's chat is not made, the Last answer's signature says so,
  `GtLWorkSessionChatSource>>#lastAnswerSignature`, and the views hear it once it is made,
  `GtLTranscript>>#announceChatMade`): it reads the file without the transcript's reading mutex (`GtLTranscriptChat>>#catchUp:`) and takes the mutex,
  at the monitor's priority, only for what the transcript read meanwhile; a chat asked for in another process is made
  there the same way (`GtLTranscriptChat>>#make`). Until it is made, an empty chat with the run stands for it and says
  that the file is read for it; a build that fails says why and is tried at most
  `GtLTranscriptChat class>>#buildFailuresLimit` times until the file is read again. The chat made is held until it
  is asked for, or until its conversation stops being the current one (`GtLTranscriptChat>>#keepsChat:`), then the next
  read or the announcement of a read shows it; a chat made for an earlier conversation is held, over the monitor's
  ticks, until the view that asked for it has it, so it is made once, but for
  `GtLTranscriptChat class>>#madeChatTicksLimit` ticks at most, so that a view closed before it was made leaves nothing
  held (`GtLWorkSessionChatExamples>>#aChatMadeForAnEarlierConversationNobodyAsksForIsLetGo`); the transcript announces
  a chat only when one was made. The Conversations view's Last answer column finds an earlier conversation's answer
  once, while its chat is there (`GtLAgentConversation>>#answerText`), and does not read its file again for it. The Chat, the condensed chat, the Timeline, the Last answer, the cards,
  the summaries, the status badge and the workbench MCP tools read the same turns with the same run (DEC-95), so Full
  and Condensed show the same answers, tokens, states, agent name and times
  (`GtLWorkSessionChatExamples>>#condensedAndFullAgreeOnEveryFixture`): the condensed line is the Chat's caption part
  for part (`GtLSessionChatTurn>>#agentCaptionPartsWith:`, `GtLSessionChatTurn>>#promptCaptionParts`), then what only
  it says, as it shows no text (the characters, the work, what the Chat says in the place of the answer). A last turn
  that did not end says "did not end", and an answered turn never says "no answer".
- **In the code:** `GtLTranscript>>#chat`, `GtLTranscript>>#keepsChat:`, `GtLTranscriptChat`,
  `GtLWorkSession>>#sessionChat`, `GtLWorkSession>>#chatRun`, `GtLWorkSessionChatRun`, `GtLWorkSessionLiveChatElement`,
  `GtLWorkSession>>#chatRunOf:`, `GtLSessionChatElement>>#showTheEnd`;
  `GtLWorkSessionChatExamples>>#theTranscriptsChatEqualsTheChatOfTheWholeFile`,
  `GtLWorkSessionChatExamples>>#theOutsideServerFlagFollowsTheRunAfterAnUpdate`,
  `GtLWorkSessionChatExamples>>#theCurrentConversationKeepsItsChatAndANewOneGetsANewChat`,
  `GtLWorkSessionChatExamples>>#theChatFollowsTheAgentThroughLongAnswers`,
  `GtLWorkSessionChatExamples>>#theChatOfAnEarlierConversationKeepsItsOwnRun`,
  `GtLWorkSessionChatExamples>>#aTurnABackgroundTaskStartedEndsWithItsStopHook`,
  `GtLWorkSessionChatExamples>>#aTurnEndedWithoutAnAnswerAfterAnAnsweredOneHasNoAnswer`,
  `GtLTranscriptExamples>>#aChatAskedForAfterAReadIsMadeInTheBackground`,
  `GtLWorkSessionChatExamples>>#aLastAnswerViewMakesNoChatInTheMonitorsTick`,
  `GtLWorkSessionChatExamples>>#aChatMadeForAnEarlierConversationLivesUntilAViewAsksForIt`,
  `GtLImageToolCallExamples>>#anImageToolCallKeepsNoChatOfAnEarlierConversation`,
  `GtLTranscriptExamples>>#aPastedImageIsNotKeptByTheChat`, `GtLSessionChatExamples>>#aGrowingChatKeepsNoPastedImage`.

### DEC-95 One model of turns: the chat with its run; the activity keeps facts

- **Decision:** every view of a work session reads one model of its turns: the chat of the transcript (gt4llm's
  `GtLSessionChat`, its turns and tool calls) with the run of its conversation (`GtLWorkSessionChatRun`). The Chat,
  the condensed chat (`GtLCondensedChatElement`), the Timeline (`GtLWorkSessionTimeline`), the Last answer
  (`GtLAgentConversation>>#lastAnswer`), the cards, the summaries (`GtLWorkSessionSummary`), the status badge and the
  workbench MCP tools take the same turns, the same states (`GtLSessionChat>>#stateOf:`) and the same answers. The
  live rules are one set, on the conversation and its runs: why a turn ended (`GtLAgentConversation>>#endReasonOf:`: a
  later turn of the agent, the file's turn end, the run's next prompt before the file shows it, a run's Stop hook or
  ACP end of turn; the Chat's states and the Last answer both ask it), whether the user interrupted it
  (`GtLAgentConversation>>#isInterrupted:`), which turn is the agent's last (`GtLAgentConversation>>#lastAgentTurnIn:`:
  a local command is no turn of the agent), whether a turn answers a run's latest prompt
  (`GtLAgentRun>>#isTurnOfLatestPrompt:`); the run of the chat says the rest (the working turn, the prompt the file
  does not show yet, the answer a Stop hook carried before the file has it). An ACP cancel is a fact of the run
  (`GtLAgentRun>>#noteCancelOf:`), since the transcript of an ACP session does not say it; a cancel the monitor sees
  while the chat is not made is kept by the run until the chat is made (`GtLAgentRun>>#notePendingCancel`). The turn
  is interrupted in every view: the captions of the Chat and the condensed chat say so
  (`GtLSessionChatTurnState>>#isInterrupted`, part of `GtLWorkbenchActivation>>#sessionLayerProtocol`), and so does the
  now text, with what started the turn: the state's text, gt4llm's
  (`GtLSessionChatTurnState class>>#interruptedText`), then the prompt or "a background task finished"
  (`GtLWorkSessionChatRun>>#startTextOf:`). The activity (`GtLAgentActivity`) keeps only facts of the records it reads: the title, the tokens by
  model, the context size and its samples, the running tool, the first prompt, message and record counts, malformed
  lines, the agent version; no turn, no tool call, no record. A call of the agent image's MCP server opens as the image
  ran it (`GtLImageToolCall` on the chat's `GtLSessionChatToolCall`, made when it is asked for:
  `GtLWorkSession>>#imageToolCallFor:`); a click on a call in any view opens the chat's call.
  The Last answer view is told when the last answer is another (`GtLLastAnswerChanged`, from
  `GtLWorkSessionChatSource>>#announcer`). The row, the Subagents card, the Overview and the Timeline count one
  sub-agent per Agent or Task call and each agent of a Workflow call (`GtLSessionChatToolCall>>#subagentTasks`), each
  named as the call's Sub-agents view names it (`GtLSessionChatToolCall>>#taskLineOfSubagent:`). They find them among
  the files the monitor read last (`GtLClaudeCodeStoredSession>>#knownSubagentSessions`): after each read of the
  transcript, outside the chat's lock, the monitor has them read again when the folders that hold them changed
  (`GtLSessionChat>>#refreshSubagentSessions`, from `GtLTranscript>>#refreshSubagentsOfChat`;
  `GtLClaudeCodeStoredSession>>#subagentFilesSignature`: the times of the subagents folder, its workflows folder and
  each run's folder, which change when a file is added or removed, and the sizes of the files that had no title or
  record yet), and announces the activity when they changed; a refresh of a view reads no file. The rule asks the
  folders, not which call still runs: a background Agent call has its result at once (async_launched) and writes its
  file later, a nested sub-agent's file comes from a call of another sub-agent, a Workflow's agents come before its
  result; each writes into one of those folders, so one rule finds them all, for about 0.5 ms a tick with 350
  sidecars. A folder changed in the last two seconds is read again at each tick, since its time is kept to the second.
  A chat made of a stored session reads them again if they changed (`GtLSessionChat class>>#on:includingLeftBranches:`),
  so the stored-session viewer's Refresh finds them as they are.
- **Reason:** two models of the same file disagreed: the condensed chat, the Timeline and the Last answer took a
  retried answer, merged a background task's turn into the one before, kept only the last of several answers, named
  the agent and the times their own way. One model means one set of rules and views that agree.
- **Consequences:** a conversation's turns are its chat's: the current conversation's is kept, an earlier one's is
  made when a view asks and held weakly (DEC-94), so a Timeline of several conversations may read their files. Local
  commands and background-task turns are turns in every view. A cancel is kept in memory only: a workbench image
  restarted after it shows the turn as not ended, and once the next prompt comes, as ended by that prompt; then a turn
  whose text was not followed by a call shows as answered, and its text can be the last answer while the next turn
  works. The memory of an open conversation is its chat: 1.9 times the size of
  a generated real-shaped 29 MB file, with 1.5 MB for the activity's facts.
- **In the code:** `GtLAgentConversation>>#endReasonOf:`, `GtLAgentConversation>>#lastAnswer`,
  `GtLAgentConversation>>#lastAgentTurnIn:`, `GtLAgentRun>>#noteCancelOf:`, `GtLWorkbenchMonitor>>#noteCancelOf:in:`,
  `GtLWorkSessionChatRun>>#stateOf:in:`, `GtLWorkSessionChatRun>>#imageToolCallOf:`, `GtLWorkSession>>#toolCalls`,
  `GtLWorkSession>>#turnsOf:`, `GtLCondensedChatElement`, `GtLAgentActivity`;
  `GtLWorkSessionChatExamples>>#condensedAndFullAgreeOnEveryFixture`,
  `GtLWorkSessionChatExamples>>#aRetriedAnswerIsNotTheLastAnswer`,
  `GtLWorkSessionChatExamples>>#severalAnswersAreTheLastAnswerTogether`,
  `GtLWorkSessionChatExamples>>#aBackgroundTasksTurnIsATurnOfItsOwnInTheTimeline`,
  `GtLWorkSessionChatExamples>>#aStopHookEndsTheTurnBeforeABashCommand`,
  `GtLWorkSessionChatExamples>>#anAcpCancelIsInterruptedEverywhere`,
  `GtLWorkSessionChatExamples>>#anAcpCancelWhileTheChatIsNotMadeIsKept`,
  `GtLWorkSessionChatExamples>>#aTurnTheNextPromptEndsHasEndedForTheLastAnswerToo`,
  `GtLWorkSessionChatExamples>>#rejectedAndInterruptedCallsAreFailedInTheTimeline`,
  `GtLWorkSessionGlanceExamples>>#aSubagentCallSaysWhatItGaveItsSubagent`,
  `GtLWorkSessionGlanceExamples>>#aWorkflowsSubagentsAreCountedAndNamedOnTheCardAndTheTimeline`,
  `GtLWorkSessionGlanceExamples>>#aRunningWorkflowIsCountedAsItsAgentsFilesShow`,
  `GtLWorkSessionGlanceExamples>>#aBackgroundAgentIsFoundWhenItsFileIsWritten`,
  `GtLSessionChatExamples>>#aChatMadeAgainFindsTheSubagentsAsTheyAre`,
  `GtLSessionChatExamples>>#aCallsSubagentsAreFoundAmongTheFilesLastRead`,
  `GtLTranscriptExamples>>#theRunningToolStaysWhileAnotherCallsResultComes`,
  `GtLWorkSessionChatExamples>>#aStopHooksAnswerBeforeTheFileHasItIsTheSameInEveryView`,
  `GtLWorkSessionChatExamples>>#aFirstTurnAfterClearTheNextPromptEndedIsAnsweredEverywhere`,
  `GtLTranscriptExamples>>#theActivityKeepsNoContentOfTheRecords`.

### DEC-96 The GT release of a new agent image is a rule: the latest, this image's or a tag

- **Decision:** a release image source holds a release choice (`GtLReleaseChoice`): the latest GT release, this
  workbench image's release, a fixed tag, or the workbench setting GT release of new agent images
  (`GtLWorkbenchSettings>>#releaseOfNewImages`, default latest). The built-in profiles follow the setting and name no
  tag. The choice is resolved to a tag only in the spec of Create (`GtLWorkSessionRequest>>#spec`), which records the
  tag, the rule that gave it (`follows`: latest, workbenchImage or tag) and where the tag was known from (`knownFrom`,
  `GtLReleaseImageSource>>#origin`: github, workbenchImage, setting, typed in the form, accepted when the form's
  Fixed tag kept the tag it showed, named by the profile, a script or launchWorkSession, or spec for a spec that
  recorded none). Each kind of rule is a class of its own with its key, labels and rule
  (`GtLReleaseChoice class>>#kinds`); the form asks them. The setting never follows itself: empty is latest.
  `GtLLatestGtRelease` looks the latest release up on GitHub through the host's files service, with curl or, on a
  Linux without it, wget, as the downloads do, in the background, when a New session form is shown and when
  `launchWorkSession` or `listProfiles` runs, at most once an hour (five minutes after a failure); none of them waits
  for it. While it is not known, latest takes this workbench image's release, with a note that says why (being looked
  up, the failure, or not looked up yet), so Create works offline; the source's label names it as this image's
  release. This image's release is the one of its GT
  (`GtLWorkbenchImageGtBase`): a development build gives the release it was built after and says so, a GT that knows
  no release (0.0.0) gives none. A tag older than the oldest supported release
  (`GtLReleaseImageSource class>>#oldestSupportedTag`) or not of the shape v1.2.3 is a problem of the request and is
  refused by the setting. A disabled or read-only workbench and an agent image look nothing up.
- **Reason:** a tag in the code grows old unnoticed, and a tag copied into a profile or a kept draft grows old the same
  way; a rule that is resolved at Create never does. Some users want the newest fixes, others an agent image that runs
  the GT of the workbench image, offline and from the cache: both are one choice, for all new images or for one. A form
  must never wait for the network, nor undo what the user typed.
- **Consequences:** profiles never change when a release is found, so a form, a request or a client holding a profile
  holds the one offered. Two sessions made from one profile may run different releases; each spec records its own tag
  and why. With latest, each new release is a new download into the release cache, and earlier zips stay there. A
  spec without `follows` names a fixed tag, and a release source that names no rule follows the setting. The New
  session form lists a rule other than the profile's as a change since the profile; choosing the profile again starts
  from it afresh. A script gets the release known when it creates: the look-up never waits. A request handed to
  Create stays created in its form until the user edits it, also when a look-up ends.
- **In the code:** `GtLReleaseChoice`, `GtLReleaseChoice>>#resolveIn:do:`, `GtLReleaseImageSource>>#resolveIn:`,
  `GtLReleaseChoiceSettingType`, `GtLLatestGtRelease`, `GtLWorkbench>>#refreshLatestGtRelease`,
  `GtLImageFieldElement>>#chooseRelease:`, `GtLLinuxFiles>>#wgetWhereCurlIsMissingFor:`; `GtLReleaseChoiceExamples`,
  `GtLNewSessionReleaseExamples`, `GtLLatestGtReleaseExamples`.
- **Status:** in force for every release source: the profiles, a kept draft, `launchWorkSession`, `listProfiles` and
  the setting name the rule; only the spec of Create names a tag.

### DEC-97 One rule of the host finds the programs it runs

- **Decision:** the programs the workbench and the agent images run by name (ps, git, kill, du, cp, df, ln, chmod,
  curl, wget, bsdtar, unzip, the Linux terminals) are found by `GtLHost>>#programNamed:usually:` (`GtLProgramSearch`):
  the usual place the caller names while it is an executable file, else the first executable file of that name in a
  folder of the image's `PATH`, then of the login shell's `PATH`, else the usual place. /bin/sh, /usr/bin/env and the
  macOS-only lsof, ditto and osascript keep fixed paths; claude and codex are found by the launch wrapper's shell. The
  login shell is run only when a program is neither at its usual place nor in a folder of the image's `PATH`, by one
  caller at a time, through the host's processes service, once per image start; a read that failed (no `PATH`
  printed, or none within 10 seconds) is tried again after five minutes
  (`GtLProgramSearch>>#timeToRetryAfterAFailure`). The shell prints its `PATH` after a marker, and only that line is
  read. csh and tcsh run without `-l`. A read-only host runs no shell.
- **Reason:** a fixed path fails on systems that keep programs elsewhere (NixOS and its sandboxes), and a `which` in a
  login shell takes whatever the profile prints, an alias or a shell function for a program. One rule in the host is
  traced, faked in examples and gated like every other command.
- **Consequences:** on macOS and the usual Linux distributions the programs run from their usual places, with
  the flags their commands pass, whatever the image's `PATH` puts first (GNU coreutils of Homebrew, a Nix profile, a
  conda environment). NixOS, which has no /bin/cp or /usr/bin/du, finds them through the `PATH`. A desktop that starts
  the image with a short `PATH` finds a program the login shell knows. Examples on fake hosts find programs at their
  usual places unless they give a `PATH` or a login shell with its output; no example runs the login shell of the
  machine.
- **In the code:** `GtLProgramSearch`, `GtLHost>>#programNamed:usually:`, `GtLHost>>#hasProgram:`,
  `GtLFakeHost>>#imagePath:`, `GtLFakeHost>>#loginShell:`; `GtLHostExamples>>#aLoginProfileThatPrintsIsNoProgram`,
  `GtLHostExamples>>#aProgramIsFoundOnThePathElseAtItsUsualPlace`,
  `GtLHostExamples>>#aMacWithOtherToolsFirstOnThePathRunsItsOwn`,
  `GtLHostExamples>>#aFailedLoginShellReadIsTriedAgainLater`.

### DEC-98 Where the agent runs is chosen at each start and kept

- **Decision:** a work session's run mode is the one it was last started in or set to. Every start of the agent (Start
  and continue, New conversation, Continue the conversation) can name a run mode; a start in the other run mode
  changes the run mode first, in the same plan, and the work session keeps it for its next starts. There is no
  one-off run mode. The starts say where they start the agent ("Start and continue in Terminal", "… through ACP"),
  and so do their operations, also a plain start, which names the work session's run mode; Change where the agent
  runs says to where ("… to ACP"). Start and continue, the only start with a header button, has a dropdown with the
  other run mode beside it; when the buttons and menus leave the title too little room, they go to a line under it. New
  conversation and Continue the conversation in both run modes are in the Actions menu's Agent group; the Chat
  composer shows the starts in the work session's run mode beside Send and those in the other run mode in one dropdown
  after them, in the order of those (the kind of Send's start first), a refused one disabled with the reason in a few words ("no terminal", "not through ACP for Codex"). The preview and Help of a start in the other run mode begin by
  saying that it first changes where the agent runs and that the work session keeps it. The next-run properties have a
  Runs in row, read only while an agent run is alive or its liveness is unknown, with the short comment "after this
  run" and the reason as its tooltip, so that the value stays whole in a narrow tool, rebuilt whenever the run mode
  changes;
  a run mode the agent cannot run in is labelled refused, with the reason as the row's comment. The Overview has a
  Runs in row too, Terminal or ACP, where the next start runs the agent.
  No menu has an entry of its own for the change. The MCP tool `sendPrompt` takes `runMode`; when it is refused it
  names it as the cause and says what to do: stop the agent and wait for its end, or send without `runMode`; `listWorkSessions` reports the run mode of the next start. Resume in a terminal of a work session
  that runs its agent elsewhere picks the start that first changes it to Terminal.
- **Reason:** the same conversation can go on in either run mode (one id, one transcript or rollout, both ways, for
  Claude Code and Codex), so a person chooses where to watch it at the start, not at Create. A one-off run mode would
  leave a work session whose Runs in row says one thing while its last run was another.
- **Consequences:** a start's plan shows the change as its first steps; a Terminal start of a session created through
  ACP and the reverse need nothing else from the user. The live run is judged by the run mode it started in: `GtLWorkSessionAgent>>#isRunAlive` reads the
  work session's current run mode, which is the run's own because the run mode never changes while a run is alive or
  of unknown liveness (`GtLWorkSessionStatus>>#noAgentRunRefusal`); the next start reads the spec. Where the model does not offer the auto
  permission mode, Claude Code falls back to manual in Terminal and to accept edits through ACP, so the effective
  permission mode can differ after a change.
- **In the code:** `GtLAgentLaunch>>#runningIn:`, `GtLAgentLaunch>>#runModeChoice`, `GtLWorkSession>>#runModeChoices`,
  `GtLWorkSession>>#sendPrompt:runningIn:`, `GtLWorkSession>>#otherRunModeMenuItemsOf:`,
  `GtLWorkSessionRunModeChoicesTarget`, `GtLNextRunProperties>>#runsInOption`, `GtLSendPromptTool`;
  `GtLWorkbenchRunModeExamples>>#aTerminalWorkSessionContinuesItsConversationThroughAcpAndBack`,
  `GtLWorkbenchRunModeExamples>>#aPlainStartUsesTheRunModeOfTheLastStart`,
  `GtLAgentComposerElement>>#updateChoices`, `GtLAgentSessionPropertiesExpander>>#onWorkSessionChanged:`,
  `GtLWorkSessionMenuItem>>#description`, `GtLResumeCommand>>#chooseAction`;
  `GtLWorkbenchRunModeExamples>>#theHeaderOffersTheOtherRunModeAndTheRunsInRow`,
  `GtLWorkbenchRunModeExamples>>#everyStartOfTheComposerLiesInsideItAtTheDefaultToolWidth`,
  `GtLWorkbenchRunModeExamples>>#theRunsInRowFollowsAChangeMadeElsewhere`,
  `GtLWorkbenchRunModeExamples>>#resumeInATerminalChangesAnAcpWorkSessionToTerminal`,
  `GtLWorkbenchRunModeExamples>>#sendPromptToolTakesARunMode`,
  `GtLWorkbenchRunModeExamples>>#sendPromptToolStartsInItsRunModeOnARunningImage`,
  `GtLWorkbenchRunModeExamples>>#sendPromptToolSaysWhatToDoWhenARunModeIsRefused`,
  `GtLWorkbenchRunModeExamples>>#theHeaderKeepsTheTitleWholeInANarrowTool`; `GtLOperationKind>>#labelOfArguments:`,
  `GtLWorkSession>>#argumentsNamingTheRunMode:of:`, `GtLWorkSession>>#runModeRefusalOf:`,
  `GtLWorkSessionHeaderElement>>#placeTheTools`.

### DEC-99 A change of run mode is one operation, refused under a live run

- **Decision:** the operation Change where the agent runs (`#changeRunMode`) has a guard (the agent can run in that
  run mode: its kind, the MCP servers the run mode carries, a terminal application where the host has none; when it
  runs it asks again, and on Linux it looks the terminal program up) and a
  change step that writes the run mode into `session.json`, whose undo writes the former one back. A start in another
  run mode begins with the same steps; Start and continue puts them right after the check that no image of the
  installation runs, before the agent configuration is rendered. The change is refused, with the reason in words,
  while an agent run is alive or its liveness is unknown. A change to ACP, or a start through ACP that continues the
  conversation, of a work session that continues a Claude conversation brought in from another project sets the other
  copies aside, as Create through ACP does (DEC-23), unless the request kept them; a new conversation sets nothing
  aside, and the undo of the step renames them back. For Codex with hooks each launch in the running image refreshes
  the configuration first when `.codex/hooks.json` does not fit the run mode it runs in, so the change itself renders
  nothing; a hooks file the workbench did not write, or one edited since, never makes a launch render again.
- **Reason:** one operation gives the header, the properties, the start choices, scripts and MCP the same gate,
  plan and Help. Through ACP the adapter replays the first copy of a transcript it finds while the agent continues the
  copy of its own folder, so a stale copy would show another history. A run whose liveness is unknown may still be
  running in its run mode.
- **Consequences:** a start in another run mode that fails after its commit point keeps the run mode it changed to,
  as Start with a GT window keeps its window choice; Change where the agent runs goes back. A change to the run mode
  the work session has is a plan whose change step is already satisfied.
- **In the code:** `GtLOperationKind class>>#changeRunMode`, `GtLChangeRunModePlanner`, `GtLCheckRunModeAction`,
  `GtLChangeRunModeAction`, `GtLSetAsideOtherTranscriptsAction`, `GtLWorkSession>>#refusalToRunIn:`,
  `GtLWorkSessionStatus>>#noAgentRunRefusal`, `GtLClaudeCodeAgentKind>>#setsAsideOtherTranscriptsAtAChangeTo:in:`,
  `GtLRestoreOtherTranscriptsAction`, `GtLCodexAgentKind>>#configurationIsStaleFor:in:`,
  `GtLTerminalRunMode>>#hostRefusalToStartIn:`;
  `GtLWorkbenchRunModeExamples>>#aChangeIsRefusedWhileAnAgentRunIsAlive`,
  `GtLWorkbenchRunModeExamples>>#aStartInTerminalIsRefusedUnderAWaitingAcpRun`,
  `GtLWorkbenchRunModeExamples>>#aStartThroughAcpIsRefusedForAnMcpServerAcpCannotCarry`,
  `GtLWorkbenchRunModeExamples>>#theGuardRefusesARunModeRefusedSinceThePlan`,
  `GtLWorkbenchRunModeExamples>>#theGuardFindsNoTerminalOnALinuxHostWithoutOne`,
  `GtLWorkbenchRunModeExamples>>#aChangeToAcpKeepsTheCopiesARequestKept`,
  `GtLWorkbenchRunModeExamples>>#aNewConversationThroughAcpSetsAsideNothingAndAFailedContinueRenamesBack`,
  `GtLWorkbenchRunModeExamples>>#aChangeIsRefusedWhileTheLivenessOfTheRunIsUnknown`,
  `GtLWorkbenchRunModeExamples>>#theStartInAnotherRunModeBeginsWithTheChange`,
  `GtLWorkbenchRunModeExamples>>#aFailedStartInAnotherRunModeKeepsTheNewRunMode`,
  `GtLWorkbenchRunModeExamples>>#aChangeToAcpSetsAsideTheOtherCopiesOfAContinuedConversation`,
  `GtLWorkbenchRunModeExamples>>#codexHooksFollowAChangeOfRunMode`,
  `GtLWorkbenchRunModeExamples>>#aHooksFileOfTheUserNeverMakesACodexLaunchRenderAgain`,
  `GtLWorkbenchRunModeExamples>>#anEditedHooksFileOfTheWorkbenchStaysThroughAcp`,
  `GtLWorkbenchRunModeExamples>>#theGuardRefusesATerminalTheHostNoLongerFinds`.

### DEC-100 The spec keeps the record of every run mode it used

- **Decision:** the agent of a spec has one current run mode (`runMode`) and the records of the other run modes the
  work session used (`keptRunModes`), each with its parameters, such as the ACP adapter pin. A change takes the kept
  record of that run mode, or a record with the workbench's defaults, and keeps the one it replaces. Only the run mode
  changes: the agent kind, its Claude folder or Codex home, the settings type, the agent folder and the image source
  stay as Create wrote them.
- **Reason:** a change back must run the adapter version the work session was pinned to, not whatever is installed.
- **Consequences:** `keptRunModes` is written only when it is not empty, in format version 1; a spec without it
  has no kept run modes.
- **In the code:** `GtLAgentSpec>>#keptRunModes`, `GtLAgentSpec>>#useRunMode:`, `GtLAgentSpec>>#runModeOfType:`,
  `GtLWorkSession>>#runModeFor:`; `GtLWorkbenchRunModeExamples>>#aSpecKeepsTheRecordsOfTheRunModesItUsed`,
  `GtLWorkbenchRunModeExamples>>#aChangeOfRunModeLeavesTheRestOfTheSpec`.

### DEC-101 A profile names no run mode; the Preferred run mode chooses it

- **Decision:** a profile is an image source and an agent, not where the agent runs: its template has no run mode, and
  each built-in profile exists once ("GT release + Claude", "GT local build + Codex" …). The workbench setting
  Preferred run mode (group Agents) is always Terminal (the default) or ACP, and the Settings view offers the two
  choices, Terminal and ACP; a settings file without the key, or an empty value, keeps the default. A request's agent runs in it when the
  agent can, else in the first run mode the agent can run in; the form says that the run mode is the preferred one,
  and its notes say why another one is chosen; so does an agent added to a request of a profile without one. A run mode chosen in the form
  or given to `launchWorkSession` wins, and the form lists it as a change from the starting point. `listProfiles`
  reports, as `launchRunMode`, where a launch with each profile runs its agent now.
- **Reason:** with the run mode chosen at each start (DEC-98) and a preference for the person's sessions, a profile
  that fixes a run mode makes no sense, and two profiles that differ only in it are one profile twice. One value
  always set leaves no third state to explain.
- **Consequences:** an example or a live check that needs a run mode chooses it on the request (`useRunModeChoice:`)
  or sets the preference; the workbench agent runs in a terminal whatever the preference (`GtLWorkbenchAgent>>#spec`).
- **In the code:** `GtLWorkbenchProfile>>#specIn:`, `GtLWorkbenchProfile class>>#addAgent:to:`,
  `GtLWorkbenchSettings>>#runModeFor:`, `GtLWorkbenchSettings class>>#runModeSettings`, `GtLRunModeSettingType`,
  `GtLChoiceSettingEditorElement`, `GtLWorkSessionRequest>>#startingRunModeChoice`,
  `GtLWorkSessionRequest>>#preferredRunModeNotes`, `GtLWorkSessionRequest>>#runModeForANewAgent:`,
  `GtLProfileSummary>>#launchRunModeDescription`; `GtLWorkbenchRunModeExamples>>#thePreferredRunModeFillsANewRequest`,
  `GtLWorkbenchRunModeExamples>>#thePreferredRunModeKeepsTheRunModeOfAnAgentThatCannotRunInIt`,
  `GtLWorkbenchRunModeExamples>>#thePreferredRunModeAppliesToAnAgentAddedToAProfileWithoutOne`,
  `GtLWorkbenchRunModeExamples>>#theSettingsViewOffersThePreferredRunModeAsChoices`,
  `GtLWorkbenchRunModeExamples>>#theFormSaysThatTheRunModeIsThePreferredOne`,
  `GtLWorkbenchSettingsExamples>>#aSettingsFileWithoutTheNewerKeysRefusesNothing`.

### DEC-102 The language reaches Claude Code as a setting in both run modes

- **Decision:** the agent image passes the language of Claude Code through ACP as its `language` setting in the Claude
  Code options (`_meta.claudeCode.options.settings`), as a Terminal passes it in `--settings`. A client whose
  configuration takes no SDK options gets the language as an appended system prompt, and the launch notes it.
- **Reason:** a conversation keeps the system prompt of its first request, so a language appended to the system
  prompt through ACP is lost once the conversation began in a Terminal, and Claude Code then tells the agent that the
  language preference was cleared.
- **Consequences:** a change of run mode changes nothing the agent sees of the language. The driver asks the client
  configuration (`respondsTo: #sdkOptions:`), an API every supported release has, so an agent image of an older release
  whose gt4llm has no SDK options keeps the appended system prompt.
- **In the code:** `GtLAcpSessionDriver>>#clientFor:`, `GtLAcpSessionDriver>>#languageAsSystemPromptNote`;
  `GtLAcpSessionDriverExamples>>#acpDriverAppliesTheSettingsOnceTheSessionExists`,
  `GtLAcpSessionDriverExamples>>#aClientWithoutClaudeCodeSettingsGetsTheLanguageAsASystemPrompt`.

### DEC-103 A spec records no profile

- **Decision:** `session.json` holds no profile name or digest, and the Overview has no Profile row. A profile is only
  where a request starts from (DEC-10).
- **Reason:** a spec never looks a profile up again, and a run mode chosen at a start, or any other edit, makes the
  profile's name describe something the work session is not.
- **Consequences:** nothing reads or writes the profile of a work session; a script that wants it keeps it itself.
- **In the code:** `GtLWorkSessionSpec`, `GtLWorkSessionRequest>>#spec`, `GtLWorkSession>>#overviewRows`;
  `GtLWorkbenchRunModeExamples>>#theSpecRecordsNoProfile`.

### DEC-104 Claude Code's memory is a choice of each work session, passed as settings in both run modes

- **Decision:** the memory of a Claude Code work session is one of Claude's default (the memory Claude Code keys on the
  agent folder), a shared memory folder, or Off. It is a Claude Code setting of the spec (`memory` in its parameters,
  left out for Claude's default) that applies from the next run: the header changes it at any time, also while a run
  in a Terminal is alive, and not under a live ACP run, like the other run settings. A
  Terminal run passes it in `--settings` (`autoMemoryDirectory`, `autoMemoryEnabled: false`), an ACP run in the
  settings of the Claude Code options; Claude's default passes nothing.
- **Reason:** Claude Code reads both keys from these two places and from user settings only; a project file that
  chooses the folder is ignored under some permission settings, and writing the Claude folder's settings would change
  every other session of that folder. A choice per run, like the language (DEC-102), keeps the agent's memory the
  same whichever run mode starts it.
- **Consequences:** a change of the memory never rewrites files; the next launch carries it. An agent image whose
  gt4llm cannot pass the Claude Code options, or an adapter other than claude-agent-acp, cannot carry the memory, so
  such a start is refused with the reason and what to do instead of running with another memory: the header changes
  the memory, and a client of the workbench tools, which change no memory, sends the prompt with `runMode` `terminal`
  or deletes the work session and launches again. The Overview says which folder the memory is, and that it is the
  repository root's when the agent folder is inside a git repository. The form and the header sum up the memory in
  the section of its row, a memory folder of the root by its name and another by its path. The workbench agent keeps
  Claude's default.
- **In the code:** `GtLClaudeMemory`, `GtLClaudeCodeSettings>>#memory`, `GtLClaudeCodeSettings>>#settingsDictionary`,
  `GtLClaudeCodeAgentKind>>#claudeCodeSettingsThroughAcp`, `GtLAcpRunMode>>#claudeCodeOptionsFor:`,
  `GtLAcpRunMode>>#start:in:`, `GtLClaudeCodeAgentKind>>#memoryOverviewRowsIn:`;
  `GtLWorkbenchMemoryExamples>>#aTerminalRunPassesItsSharedMemoryFolder`,
  `GtLWorkbenchMemoryExamples>>#anAcpRunPassesItsMemoryInTheClaudeCodeOptions`,
  `GtLWorkbenchMemoryExamples>>#anImageThatCannotPassSettingsRefusesAMemoryThroughAcp`,
  `GtLWorkbenchMemoryExamples>>#aChangedMemoryReachesTheNextTerminalRun`,
  `GtLWorkbenchMemoryExamples>>#theFormSumsUpTheMemoryInTheSectionOfItsRow`.

### DEC-105 A shared memory folder is a folder the workbench lists and never deletes

- **Decision:** a shared memory folder is named by a name, which is `memories/<name>` under the root, or by an absolute
  path. The spec keeps the absolute path; the launch that first uses it makes the folder. The Memories view of the
  workbench lists the root's memory folders and every other one a work session names, with the files Claude Code kept
  and the work sessions that use it.
- **Reason:** a memory is worth more than one work session: it is what several agents on one project learnt. A folder
  is what Claude Code reads and what a person can look at and edit; a registry of memories would be one more file to
  keep in step with the folders.
- **Consequences:** Delete of a work session never touches its memory folder, and nothing else of the workbench deletes
  one: the person deletes it by hand. Two agents that run at once write the same memory files. A path is stored with
  its links resolved (`GtLWorkbenchLayout>>#realFileOf:`), so one folder has one path and is listed once; no name is
  a memory word (agentFolder, off, or Codex's on and codexHome, in any case), and a file, the root or a path with `~`
  is refused with the reason. The Memories view and the form name the work sessions that use a folder by title and
  name (`GtLWorkSession>>#titleAndName`), so two with one title are told apart.
- **In the code:** `GtLMemoryFolder`, `GtLWorkbench>>#memoryFolders`, `GtLWorkbenchLayout>>#memoriesDirectory`,
  `GtLClaudeCodeAgentKind>>#prepareAgentFolderFor:in:`;
  `GtLWorkbenchMemoryExamples>>#memoryFoldersListTheirUsers`,
  `GtLWorkbenchMemoryExamples>>#deleteOfAWorkSessionNeverTouchesItsMemoryFolder`,
  `GtLWorkbenchMemoryExamples>>#aMemoryFolderNamedThroughALinkIsOneFolder`,
  `GtLWorkbenchMemoryExamples>>#memoryWordsIgnoreCaseAndNoFolderIsNamedLikeOne`.

### DEC-106 The setting Claude Code memory of new work sessions fills a request

- **Decision:** the workbench setting Claude Code memory of new work sessions takes what a request takes: empty or agentFolder
  (Claude's default), off, the name of a shared memory folder or an absolute path, the words in any case. A request
  for Claude Code whose profile names no memory takes it, and the New session form shows it where the person can
  change it; a profile that names a memory keeps it. The workbench agent always keeps Claude's default.
- **Reason:** a person who keeps one memory for a project's agents should not choose it at each Create; a profile
  that names a memory was made for it, so the setting fills only a memory nobody chose.
- **Consequences:** a change of the setting changes no existing work session. A script sees the memory of its request
  (`GtLWorkSessionRequest>>#claudeMemory`) and changes it (`claudeMemory:`, `useMemory:`).
- **In the code:** `GtLWorkbenchSettings class>>#memorySettings`, `GtLMemorySettingType`,
  `GtLClaudeCodeAgentKind>>#completeIn:environment:`, `GtLWorkSessionRequest>>#useMemory:`;
  `GtLWorkbenchMemoryExamples>>#theSettingFillsANewRequest`, `GtLWorkbenchMemoryExamples>>#theFormOffersTheMemory`,
  `GtLWorkbenchMemoryExamples>>#aProfilesMemoryStaysUnderTheSetting`.

### DEC-107 Codex memories are on or off per run and kept per Codex home

- **Decision:** a Codex work session says whether Codex's memories are on or off, or leaves it to its Codex home. A
  Terminal run passes `--enable memories` or `--disable memories`, an ACP run `features.memories` in `CODEX_CONFIG`.
  The form says that Codex keeps memories per Codex home.
- **Reason:** Codex keeps its memories in the Codex home, with no folder of their own, so the only way to share them
  is to share a Codex home, and the only choice per run is whether they are used.
- **Consequences:** the Codex work sessions of one Codex home share one memory; a shared memory folder is a Claude
  Code choice only.
- **In the code:** `GtLCodexSettings>>#memories`, `GtLCodexSettings>>#commandLineArgumentsFor:`,
  `GtLCodexAgentKind>>#launchVariablesFor:in:`; `GtLWorkbenchMemoryExamples>>#codexMemoriesPassEnableOrDisable`,
  `GtLWorkbenchMemoryExamples>>#theCodexFormSaysMemoriesArePerCodexHome`.

### DEC-108 An agent folder holds one folder configuration; the run choices are each work session's

- **Decision:** the work sessions that start their agent in one folder must agree on what configures the folder: the
  agent, the sign-in type and the keys it writes into the folder, an MCP delivery that writes into the folder, and the
  configuration parts (instructions, skills, subagents, rules, settings). The folder's manifest records, for the work
  session that configured it first, its name, the digest of its folder configuration and a record of it that keeps
  the names of the parts and keys with a digest of each value and text, never a value or the instructions
  (`configurationOwner`, scheme 2), so that the manifest holds nothing a person would not keep under version control;
  a request whose digest differs is refused with a reason that names that work session and the parts that differ (the
  agent, the sign-in type, the names of the sign-in keys whose values differ, the MCP delivery into the folder, the
  Codex hooks, the types of the configuration parts that differ), with no digest and no value, and says to choose the
  same or another folder. A Delete of that work session names a work session that stays on the folder as the one that
  configured it, so that no refusal names a deleted work session. The model, the effort, the permission mode, the language, the
  memory, the Claude folder or Codex home and the run mode are each work session's: a run passes them on its own.
  Another Claude folder or Codex home than that of a work session on the folder is a note of the form, not a refusal.
- **Reason:** the folder holds one set of files, so two configurations would overwrite each other's; what a run passes
  on its command line or in its ACP request never reaches the folder, so refusing a second model or run mode would
  only keep people from sharing a folder, which is what they share it for (Claude Code's memory, transcripts and
  approvals of the folder, a CLAUDE.md kept by hand). Two Claude Code runs in one folder work (checked live).
- **Consequences:** a second work session with another model or in another run mode shares the folder; one with other
  instructions is refused and chooses another folder. Work sessions with another Claude folder or Codex home share the
  files but not what the agent keeps of the folder, which the note says. A key the folder keeps of its own is a note
  only for a value other than the one the request writes, so the keys the first work session wrote are no note for
  the next. A change of the workbench's Bedrock settings makes the sign-in keys of later requests differ from those of
  a folder configured before it: the refusal says to choose the sign-in values the folder was made with, since
  Refresh configuration writes a work session's own values again and does not change them.
- **In the code:** `GtLAgentSpec>>#folderConfiguration`, `GtLAgentSpec>>#folderConfigurationDigest`,
  `GtLAgentSpec>>#folderConfigurationRecord`, `GtLAgentKind>>#folderRecord`, `GtLAgentFolder>>#isConfiguredLike:`,
  `GtLAgentFolder>>#passConfigurationOwnerTo:`,
  `GtLAgentFolder>>#configurationDifferencesFrom:`, `GtLWorkSessionRequest>>#agentFolderProblemsFor:`,
  `GtLWorkSessionRequest>>#agentFolderConfigurationRefusalOf:for:`, `GtLClaudeFolderSettings>>#keptValueNotesFor:`,
  `GtLAgentKind>>#sharedAgentFolderNotesFor:with:in:`;
  `GtLWorkbenchSharedAgentFolderExamples>>#anotherBedrockRegionIsAnotherFolderConfiguration`,
  `GtLWorkbenchSharedAgentFolderExamples>>#theFolderKeepsDigestsAndARefusalNamesOnlyThePartsThatDiffer`,
  `GtLWorkbenchSharedAgentFolderExamples>>#aDeleteOfTheConfiguringWorkSessionPassesTheFolderOnAndTheLastLeavesNoEmptyClaudeFolder`,
  `GtLWorkbenchSharedAgentFolderExamples>>#theSecondWorkSessionOnAFolderIsToldOnlyOfValuesThatDiffer`,
  `GtLWorkbenchSharedAgentFolderExamples>>#anExistingFolderTakesAnotherModelButNotOtherInstructions`,
  `GtLWorkbenchSharedAgentFolderExamples>>#twoWorkSessionsShareAFolderWithOtherModelsAndRunModes`,
  `GtLWorkbenchSharedAgentFolderExamples>>#anotherClaudeFolderThanTheOtherUsersIsANote`.

### DEC-109 A shared agent folder lives under agents-shared and no Delete deletes it

- **Decision:** a request chooses its agent folder among a new folder of its own (`agents/<session>`), a folder inside
  the work session, a shared folder `<root>/agents-shared/<name>` (made at the first start that uses it; the name
  `default` by default) and an existing folder by its path. A shared folder's name follows the rule of the names of
  new folders (lower-case letters a-z, digits and -), so that no two names are one folder on a case-insensitive volume
  or one project of Claude Code; a name the rule refuses, such as one with `..`, names no path at all, and resolving
  a path takes its `.` and `..` away first. An existing folder is stored by its real path, with every link resolved, as Claude
  Code names it, and so is the path of the setting Default shared agent folder. That setting (a name, an absolute
  path, or empty for none) is the agent folder of a new request when the folder fits it: nobody configured the
  folder, or a work session with the request's folder configuration did (DEC-108); otherwise the request gets a new
  folder of its own, with a note that names the folder, that work session and what differs, which
  `launchWorkSession`'s answer carries in its `notes`. The fit is judged when the request is made, again after each
  edit of its folder configuration (the agent, the instructions and other configuration parts, the sign-in type and
  keys, the MCP delivery into the folder, Codex hooks) while no folder was chosen, and in `launchWorkSession` once all
  its arguments are applied. A plan of the request made before such an edit is stale
  (`GtLWorkSessionCreatePlan>>#isStale`: its digest holds the spec, and so the folder), so its Run is refused and
  never makes another folder than it showed; a change of the folder itself with no edit, such as another work
  session configuring it, is a refusal. `launchWorkSession`'s
  `newAgentFolder` asks for a new folder of its own. The New session form lists the agent folders other work
  sessions with the request's agent use, with their titles and names, to choose one. No Delete deletes a folder
  under `agents-shared`, whichever choice reached it, nor one another work session uses; the last work session on a
  shared folder removes what its agent image alone wrote and nobody changed, the folder's configuration owner and a
  `.claude` or `.codex` folder left empty, so that the next one configures it again. The trust entry of a folder is one per Claude folder or Codex home: the
  manifest records the trust files the workbench added one to, by their real paths (`trustsAdded`), and a Delete removes only those, once
  no other work session on the folder keeps its trust in that file; a shared folder keeps them, and an entry the user
  had stays. A new
  folder of its own whose name's Claude project holds transcripts is refused, since the new folder would continue
  with them, unless the request continues a conversation, which finds its transcript there or brings it in.
- **Reason:** a shared folder is what a person shares for its memory, conversations and approvals, which Claude Code
  keys on the folder's path; a folder the workbench names and keeps is easier to choose again than a path, and
  deleting it with one of its work sessions would lose what the others rely on.
- **Consequences:** the intent of Delete says that the folder stays and that the conversations stay in the Claude
  folder with Claude Code's memory of the folder. `launchWorkSession` takes `sharedAgentFolder` and
  `newAgentFolder`, and `listWorkSessions` reports `sharedAgentFolder` and `agentFolderSharedWith`, empty for a work
  session without an agent folder.
- **In the code:** `GtLSharedAgentFolderPolicy`, `GtLWorkbenchLayout>>#sharedAgentsDirectory`,
  `GtLWorkbenchLayout>>#realPathOf:`, `GtLWorkbenchLayout>>#isInSharedAgentsDirectory:`,
  `GtLExplicitNamingPolicy class>>#problemsOfFolderName:`, `GtLWorkbench>>#defaultSharedAgentFolderPolicy`,
  `GtLWorkSessionRequest>>#fitTheDefaultAgentFolder`, `GtLWorkbench>>#agentFoldersInUseBy:`,
  `GtLAgentFolderFieldElement>>#refreshFoldersInUseFor:`, `GtLWorkSessionDeletion>>#keepsTheSharedFolder`,
  `GtLWorkSessionDeletion>>#otherUsersOfTrustFile`, `GtLAgentFolder>>#trustsAdded`,
  `GtLWorkSession>>#otherWorkSessionsUsingAgentFolder`,
  `GtLAgentFolder>>#forgetConfigurationOwner`, `GtLAgentFolder>>#removeEmptyAgentDirectoriesFor:`,
  `GtLWorkbenchLayout>>#realFileOf:`, `GtLNewAgentFolderPolicy>>#problemsFor:`;
  `GtLWorkbenchSharedAgentFolderExamples>>#theDefaultSharedAgentFolderIsTakenOnlyWhenItFits`,
  `GtLWorkbenchSharedAgentFolderExamples>>#aRequestWhoseProfileDoesNotFitTheDefaultSharedAgentFolderGetsANewFolder`,
  `GtLWorkbenchSharedAgentFolderExamples>>#aPlanOfARefusedRequestIsRefusedAtOnce`,
  `GtLWorkbenchSharedAgentFolderExamples>>#anAgentFolderNamedThroughALinkIsStoredByItsRealPath`,
  `GtLWorkbenchSharedAgentFolderExamples>>#aSharedFolderAndAClaudeFolderReachedThroughLinksHaveOneRealPath`,
  `GtLWorkbenchSharedAgentFolderExamples>>#sharedFolderNamesFollowTheRuleOfNewFolderNames`,
  `GtLWorkbenchSharedAgentFolderExamples>>#aSharedFolderNameWithDotDotIsRefusedBeforeAnyPathIsResolved`,
  `GtLWorkbenchSharedAgentFolderExamples>>#deleteKeepsAFolderOfAgentsSharedAlsoChosenByItsPath`,
  `GtLWorkbenchSharedAgentFolderExamples>>#deleteRemovesOnlyTheTrustEntriesTheWorkbenchAddedPerClaudeFolder`,
  `GtLWorkbenchSharedAgentFolderExamples>>#aWorkSessionWithoutAnAgentBesideOneWithAnAgentHasASummary`,
  `GtLWorkbenchSharedAgentFolderExamples>>#deleteNeverDeletesASharedFolder`,
  `GtLWorkbenchSharedAgentFolderExamples>>#theFormListsTheFoldersInUseAndAClickSharesOne`,
  `GtLWorkbenchSharedAgentFolderExamples>>#theDefaultSharedAgentFolderSettingPreselectsTheFolder`,
  `GtLWorkbenchSharedAgentFolderExamples>>#aNewFolderNameWhoseClaudeProjectHoldsConversationsIsRefused`,
  `GtLWorkbenchSharedAgentFolderExamples>>#launchWorkSessionTakesASharedAgentFolder`.

### DEC-110 A shared or existing folder is written once; Refresh configuration writes it again

- **Decision:** a new folder of its own, or one inside the work session, gets the rendered configuration at every
  start (DEC-69). A shared or an existing folder gets it at the first start of the work session; a later start keeps
  the render it has (`GtLRenderAgentConfigurationAction class>>#atStart`), so the agent image writes from the same
  render: only a workbench file a person deleted is written again. Refresh configuration renders and writes on
  request. The first work session on a folder writes its configuration; the next finds it written and writes none of
  it, and adds only its own record to the folder's `.gtl-image-configuration.json`, the files and keys its agent image
  owns there, which its Delete removes. When one work session writes a file again at Refresh configuration, the other
  records no longer own the file as it was, so none takes it for the user's edit. A Codex launch through ACP renders
  again for a workbench hooks file only when its own record owns it and no other work session's does (DEC-99). The
  Overview's Agent configuration row says which.
- **Reason:** a folder several work sessions share, or one the person keeps, should not change under the others at
  each start of one of them; the choice is made in the workbench image alone, so agent images of older releases,
  which keep their own code (HOW-TO-WORK 7.4), write as before from an unchanged render.
- **Consequences:** a page or skill changed since reaches a shared folder at Refresh configuration, not at a start.
- **In the code:** `GtLAgentFolderPolicy>>#writesConfigurationAtEveryStart`,
  `GtLRenderAgentConfigurationAction>>#checkIn:`, `GtLStartImagePlanner>>#addStartStepsAfterTheGuardTo:from:`,
  `GtLAgentFolder>>#prepareFor:`;
  `GtLWorkbenchSharedAgentFolderExamples>>#theSecondWorkSessionWritesNothingTheFirstWrote`,
  `GtLWorkbenchSharedAgentFolderExamples>>#aStartKeepsTheSharedFolderAndRefreshConfigurationWritesIt`,
  `GtLWorkbenchSharedAgentFolderExamples>>#aStartKeepsTheRenderOfAnExistingFolder`,
  `GtLWorkbenchSharedAgentFolderExamples>>#afterOneUsersRefreshTheOtherUsersRecordsStayRight`,
  `GtLWorkbenchSharedAgentFolderExamples>>#aCodexHooksFileOfAnotherWorkSessionMakesNoLaunchThroughAcpRenderAgain`.

### DEC-111 Codex in a Terminal gets the run's MCP servers on its command line

- **Decision:** a Codex run in a Terminal passes its MCP servers, the run's and Codex's own turned off, in one
  `-c mcp_servers={…}` inline table of its command line, with `default_tools_approval_mode` where the run acts without
  asking (DEC-54). The workbench writes no `.codex/config.toml`.
- **Reason:** the `-c` table merges per server over the folder's and the home's files and wins over them, so two work
  sessions in one folder each get their own image's server; a `config.toml` in the folder would hold one session's
  servers for every run there (checked live).
- **Consequences:** Codex started by hand in the folder gets no workbench server. Through ACP the servers come with
  `session/new` as before; codex-acp skips a requested server whose name the Codex configuration defines, which the
  collision refusal prevents. A folder's `.codex/config.toml` that an earlier workbench wrote, recorded in the manifest
  as its own and unedited, goes at the next launch, before Codex's servers are read; one edited since stays, and a
  server of the work session's name in it is refused with a text that says an earlier workbench wrote the file.
- **In the code:** `GtLCodexAgentKind>>#mcpServersArgumentFor:in:`, `GtLCodexMcpDelivery>>#mcpServersTableFor:in:`,
  `GtLTomlWriter class>>#inline:`, `GtLCodexAgentKind>>#releaseEarlierFilesIn:`,
  `GtLCodexAgentKind>>#collisionProblemOf:in:`;
  `GtLWorkbenchCodexExamples>>#aProjectConfigurationAnEarlierWorkbenchWroteGoesAtTheNextLaunch`,
  `GtLWorkbenchCodexExamples>>#codexCommandLines`,
  `GtLWorkbenchCodexExamples>>#codexServersArgumentNamesSecretsOnlyByName`,
  `GtLWorkbenchSharedAgentFolderExamples>>#codexWorkSessionsInASharedFolderPassTheirServersOnTheCommandLine`.

### DEC-112 A Codex Terminal launch is refused until another run in its folder told its id

- **Decision:** a Codex run in a Terminal takes the id of its new conversation from the session Codex started in the
  agent folder since the launch (DEC-53). While a live Codex Terminal run of another work session in the same folder
  and the same Codex home, where Codex keeps its sessions, has not told its id, a launch of a new conversation there
  is refused at Prepare launch with the reason.
- **Reason:** two runs started in one folder within the same moments could each take the other's session; launching
  again a few seconds later is cheaper than a conversation read as another's.
- **Consequences:** a second Create in the folder starts its image and fails its launch; the person or script
  launches again once the other run told its id. A launch through ACP, one that resumes a known id, one with another
  Codex home and one beside a run that ended are not refused.
- **In the code:** `GtLCodexAgentKind>>#launchRefusalIn:continuing:for:`, `GtLPrepareLaunchAction>>#performIn:`;
  `GtLWorkbenchSharedAgentFolderExamples>>#aCodexLaunchIsRefusedUntilTheOtherRunInTheFolderToldItsId`.
