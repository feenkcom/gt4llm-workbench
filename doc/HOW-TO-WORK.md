# Agent Workbench: how to work on it

This file is for an agent, or a person, who changes the Agent Workbench after its first release. It says how the work
was done so far and what must not get lost. Read it with:
- [`PLAN.md`](PLAN.md): what the workbench is now, with class and method names as in the code;
- [`DECISIONS.md`](DECISIONS.md): why it is so (`DEC-n`);
- [`PROMPT.md`](PROMPT.md): what the user wanted, at a high level;
- the class comments of the workbench packages, and the user documentation: the Lepiter pages of `lepiter/` in this
  repository, starting with "Agent Workbench: architecture" (section 2 *Where things live*).

## Contents

1. [The five rules](#1-the-five-rules)
2. [Where things live](#2-where-things-live)
3. [Keep the plan and the documentation current](#3-keep-the-plan-and-the-documentation-current)
4. [Log the important decisions](#4-log-the-important-decisions)
5. [Follow moldable development](#5-follow-moldable-development)
6. [Make sure the code works](#6-make-sure-the-code-works)
7. [Backwards compatibility and migrations](#7-backwards-compatibility-and-migrations)
8. [Work safely](#8-work-safely)
9. [Privacy and client names](#9-privacy-and-client-names)
10. [Working with sub-agents](#10-working-with-sub-agents)
11. [Checklists per kind of change](#11-checklists-per-kind-of-change)
12. [Before you finish](#12-before-you-finish)
13. [Requirements (optional)](#13-requirements-optional)

---

## 1. The five rules

1. **Update the plan as decisions are taken.** `PLAN.md` describes the current reality. Change it in the same piece of
   work that changes the behaviour, not later.
2. **Log the important decisions** in `DECISIONS.md`, with their reasons. Minor bug fixes and small changes do not go
   there.
3. **Follow moldable development.** Examples at the user's level that fail without the change, views that answer a
   question, objects you inspect, class comments that state the intent.
4. **Make sure the code works.** The full run of the non-live examples is green, the UI renders as GT hosts it, and a
   tiny live check confirms what fakes cannot.
5. **Keep track of compatibility.** Every change to what is persisted, or to what an agent image reads or does, is
   checked against older files, older workbench images and older agent images, and is either compatible or a recorded
   decision.

The code also keeps the design rules of `PLAN.md` §10 *Design rules*; a change that breaks one is a decision.

## 2. Where things live

**The repository.** The workbench has its own public repository, `gt4llm-workbench` (DEC-58):
- `src/`: the packages in Tonel, with the baseline `BaselineOfGt4LlmWorkbench` (groups `Core`, the six packages below,
  `Examples`, their examples packages and that of `Gt4Llm-Workbench-Requirements`, `ExampleClient`, and `default`, which
  adds `Gt4Llm-Workbench-Requirements`, `ExampleClient` and `Examples`). The baseline is the one list of the workbench's packages:
  the code (`GtLWorkbenchPackages`) and the tools read it, so a new package is added to the baseline only. The baseline names only its own packages: it is loaded
  into a GT whose gt4llm has `Gt4Llm-AgentSessions`
  (`GtLWorkbenchActivation class>>#requiredGtRelease`; on an older GT the workbench loads and its activation refuses),
  and names no GT or gt4llm baseline.
- `doc/`: these documents and [`tools/`](tools/);
- `lepiter/`: the Lepiter database "Agent Workbench";
- `README.md`: how to load it and register its pages.

Load it into a development image with Metacello, from GitHub or from a local clone (the README has both expressions),
then register its pages once with `GtLWorkbenchLepiterRegistration current register` (the class is in
`Gt4Llm-Workbench`, so the expression works in every image that has the workbench). That
adds `lepiter/` of the checkout that Iceberg holds the package `Gt4Llm-Workbench` in to the image's logical database,
with a URL relative to the image directory when the checkout is inside it, and does nothing when the logical database
has the checkout's database already, by the uuid or name of its `lepiter.properties`. Nothing
registers it on its own. GT's baselines do not load the workbench: it is loaded on demand. The workbench depends on
gt4llm (`Gt4LlmCore`, `Gt4Llm-AgentSessions`, `Gt4Llm-ACP`); gt4llm never depends on it.

**The packages** (`PLAN.md` §3.1 *The packages*):

| Package | Runs in | Rule |
|---|---|---|
| `Gt4Llm-Host` | the workbench image and every agent image | the host (the operating system, DEC-73), files, formats, process identity, step records and traces; generic: names no class of gt4llm or of a package above it |
| `Gt4Llm-Operations` | the workbench image and every agent image | the operation core and the typed records; generic: needs only Host, names no Beacon class; reaches processes and other files through its environment's host, and the journal writes its own files |
| `Gt4Llm-Operations-Beacon` | the workbench image, and an agent image that has GT's Beacon | Beacon signals of operations, steps, launches, MCP tool calls, monitor cycles, the lease, ports and host calls, the log file, the tolerant reader and the Log view; needs only Host, Operations and GT's Beacon; the startup script skips it in an image without every Beacon class its definitions name |
| `Gt4Llm-Operations-Images` | the workbench image | generic image and installation code; needs only Host and Operations; never loaded in agent images |
| `Gt4Llm-Workbench-AgentImage` | the workbench image and every agent image | with Host and Operations self-contained; must load and run in older GT releases (v1.1.721) |
| `Gt4Llm-Workbench` | the workbench image | the workbench, operations, monitor, UI, workbench tools |
| `<package>-Examples` | the workbench image, with the group `Examples`; never an agent image | the examples of its package, tagged by topic as the package is, and the fakes and fixtures they use (tag `Support`); requires its package and the examples packages it uses; no other package names its classes in code |

- A method that needs a work session but belongs to a class of an agent-image package is a workbench-package extension of that class.
- An extension method moves with its class when the class moves down: a method of a lower package that sends it would
  otherwise need the package above.
- The example `agentImagePackagesNeedNoOtherWorkbenchPackage` guards both rules, and
  `agentImageExportHoldsEveryPackageItNeeds` the export an agent image loads.

**Examples.**
- Examples live in `*Examples` classes of the examples package of the package whose code they show
  (`Gt4Llm-Host-Examples` for `Gt4Llm-Host`), tagged by the topic they exercise as that package's classes are; the
  fakes, fixtures and example actions they use are in its tag `Support`. A class only examples use, or a method of a
  production class only examples send (an extension method), is in the examples package too, so `Core` loads and runs
  without them, and no other package names those classes in code or sends a selector that only an examples package implements (`GtLWorkbenchRepositoryExamples>>examplesAreInTheirOwnPackages`). gt4llm's `Gt4Llm-AgentSessions` has
  `Gt4Llm-AgentSessions-Examples` the same way; `Gt4Llm-ACP` keeps its examples in its tag `Examples`.
- Live checks are in classes whose names contain `Live` (`GtLWorkbenchLiveExamples`, `GtLWorkbenchAcpLiveExamples`,
  `GtLWorkbenchAgentImageSourceLiveExamples`, `GtLWorkbenchImageLiveExamples`), marked `<noTest>`. CI and the run tools
  leave them out.
- Client-shaped examples are the `GtLExample…` classes (`PLAN.md` §6 *Extension points*). They prove the extension
  points without client code.

**The documents** are in `doc/` of the repository:
- `PLAN.md`, `DECISIONS.md`, `HOW-TO-WORK.md` (this file), `PROMPT.md`;
- [`tools/`](tools/): the scripts this file names (below).

**The user documentation** is the Lepiter database `lepiter/` of the repository. Section 3.2 says how to change it.

| Page | Who reads it |
|---|---|
| Agent Workbench: architecture | everyone first: what the workbench is, its concepts, the life of a work session, the root folder, the main decisions and configurations |
| Agent Workbench: scripting | a person or an agent who drives the workbench from code |
| Agent Workbench: reference | the entry to the detailed parts: links to the four part pages, and the decisions with their reasons |
| Agent Workbench: workbench, work sessions and operations (reference) | the workbench, settings, work sessions, states, requests, specs, operations, ports, files and formats |
| Agent Workbench: agent images (reference) | image sources, the image start, code policy, the image contract, the control channel, windows |
| Agent Workbench: agents (reference) | Claude Code and Codex, their settings, how Claude Code runs (its Claude folder and the Claude settings written for a session) and Codex's sign-in types, MCP servers, the agent folder, hooks and the monitor, conversations, the workbench agent and its tools |
| Agent Workbench: enabling, UI, extensions and testing (reference) | enabling the workbench, the UI, the extension points, testing |
| Agent Workbench: controlling work sessions (skill) | an agent that controls the workbench when the user asks for it (section 3.2 *The documentation pages*) |

**Lepiter.**
- One database per tool: `lepiter/` holds the workbench's pages, and every title starts with the tool's name,
  "Agent Workbench". Pages link to each other by title only, `[[Agent Workbench: …]]`, never with a database-specific
  link, so that databases can be merged later.
- The default instructions of new work sessions come from the page "Agent Workbench session instructions" (DEC-40). It
  is the user's page, which the New session form can create from the default text; it is not part of `lepiter/`.

**The tools** ([`tools/`](tools/), next to these documents). They name no personal path:
- [`runall.st`](tools/runall.st): runs every non-live example of the baseline's packages (of `Gt4Llm-Workbench-Requirements` when it is loaded) in a protected fork and writes the total,
  the wall time and one line per failure to `{{OUT}}` (section 6 *Make sure the code works*);
- [`runlist.st`](tools/runlist.st): runs the examples listed in `{{LIST}}` (one `Class>selector` per line) and writes
  one line each to `{{OUT}}`;
- [`export.st`](tools/export.st): writes a Tonel export of the baseline's packages and the baseline (`Gt4Llm-Workbench-Requirements` when it is loaded, and the loaded packages named in `{{EXTRA}}`, which may be
  left out) into the new folder `{{DIR}}`;
- [`build-workbench-image.st`](tools/build-workbench-image.st): builds a workbench image from an export (section 6 *Make sure
  the code works*).
- [`refs.py`](tools/refs.py) and [`refs-check.st`](tools/refs-check.st): check that every method reference of the
  documents resolves. `python3 -I doc/tools/refs.py <the folder of README.md> <file>` collects the `Class>>#selector`
  references of README, `doc/*.md`, `requirements.ston` and the Lepiter pages, with the bare `` `#selector` `` items of
  a list after one; it leaves out symbol values and the rows of `DECISIONS.md` on removed methods. `refs-check.st`
  (`--var IN=<that file> --var OUT=<file>`) resolves them in an image with the code loaded, writes the unresolved ones
  to `{{OUT}}` and answers their count: 0 after a docs change.

`runall.st` and `export.st` read the packages from the loaded baseline and refuse without it; the build script loads
every package of the export, which must hold the baseline.

`runall.st`, `runlist.st`, `export.st` and `refs-check.st` are evaluated in a running image through its MCP server,
by a client that replaces `{{NAME}}` with a value first (`--var NAME=value`). The build script runs at the command line
of a GT installation, and `refs.py` with Python 3.

**What is not in the repository.** The tools of your own setup, which a new setup brings itself, and your work:
- an MCP client that evaluates code in an image copy and calls its tools, and scripts that make, start and stop copies
  of an image (a headless copy with its own HOME and its own MCP port);
- a work folder for each larger change, in a place of your choice outside the repository. It holds the user's request
  verbatim, the plan of the change (section 3.1 *The plan*), the briefs, one folder per agent with its `journal.md`,
  `report.md`, `changes.md` and `live.md` (section 10 *Working with sub-agents*), the diffs and review reports, one
  Tonel export per finished chunk, and a progress log: one line per step, with times, costs and incidents.

A new tool that later work needs goes into `tools/`, written without personal paths.

**A workbench root** at run time is `~/gt/workbench` by default (`PLAN.md` §3.3 *The root folder*). The user's root is
live data.

## 3. Keep the plan and the documentation current

### 3.1 The plan

- **When.** In the same piece of work as the change. A chunk is not done while `PLAN.md` describes the old behaviour.
- **What.** The current reality only:
  - no history, and no decisions that were taken and later dropped (those belong, if anywhere, in the reasoning of a
    `DEC` entry);
  - names exactly as in the code (`Class`, `Class>>selector`), checked against the export with a script before you
    finish;
  - the sections that the change touches: the object model (§4), the UI (§5), the extension points (§6), testing
    (§7), the constraints learned (§8), the open points and limits (§9).
- **Pending work** is marked in place with a hidden comment, `<!-- pending: what will change -->`. Remove the comment
  when the work lands.
- **Open points.** What a chunk leaves undone, and what a review found but nobody fixed, goes into §9 *Open points and
  known limits* with one line each. Remove a line when it is fixed.
- **Counts.** The first lines name the date of the code the plan describes and its class and example counts. Update
  them.
- **The plan of a change.** A larger change starts with a plan file in your work folder (section 2 *Where things live*):
  the request, the decisions to take, the chunks and their status. It is a working document; `PLAN.md` is the result.

### 3.2 The documentation pages

- **When.** A change that alters what a documentation page or the skill page says edits the page in the same piece of
  work.
- **Where.** In a development image where the database `lepiter/` of your checkout is registered
  (`GtLWorkbenchLepiterRegistration current register`) and writable. Never in someone's own working image or database without their consent.
- **How.** A documentation change is a page edit with the Lepiter tools of the image's MCP server: read the page first
  (`getLepiterPageContents`), then change it (`editLepiterSnippets`, `createLepiterSnippets`, `createLepiterPage`). A
  new page goes into `lepiter/`, gets a title that starts with "Agent Workbench:", and is linked from the
  pages that should lead to it.
- **Snippets.**
  - A paragraph is one text snippet; a list stays with the sentence before it; a table is a text snippet with the table
    in Markdown. A heading starts the text snippet of its part.
  - Links to other pages are `[[Agent Workbench: …]]`, by exact title. Classes and methods are Lepiter annotations,
    `{{gtClass:Name}}` and `{{gtMethod:Class>>#selector}}`, which a reader can open. Code has no annotations, and plain
    names in backticks stay code text.
  - Code is a Pharo snippet. The snippets of one page share their variables, as in a playground, so they are meant to
    run in order. The first comment line says what a snippet needs (`"Needs aWorkbench"`,
    `"Needs an enabled workbench"`, `"…; instead of the snippet above"`), or that it is not part of running the page
    (`"Only in the image meant to be the workbench image; not part of running the page"`: it enables the workbench or takes a
    root's lease). A snippet without such a comment runs as written in any image that has the code.
  - The skill page's snippets declare their variables (`| aWorkbench |`), because an agent evaluates each one on its own
    through a gt-image MCP server.
- **The reference** is one main page and four part pages, each of which starts with a link back to the main page. As one
  page it was too long to read in one scroll or to find a part in.
- **The skill page**, "Agent Workbench: controlling work sessions (skill)":
  - Its title is the default of the workbench setting `workbenchAgentSkillPages`. When the workbench tools are served, the
    workbench agent's folder gets the page as the Claude Code skill
    `.claude/skills/agent-workbench-controlling-work-sessions-skill/SKILL.md` (`GtLLepiterSkillPart`), and each page it
    links to as a file next to `SKILL.md`. A renamed page drops the workbench agent's skill unless the setting changes with
    it; the workbench tools service's Agent folder view then shows a note.
  - After a compaction of the agent's context only the first 5,000 tokens of the skill stay, so its rules stay at the
    top of the page.
  - Every agent uses it only when the user asks for the workbench: the workbench agent, as the skill above (its rules file
    tells it to control the workbench when the user asks, never on its own initiative); another agent of the workbench
    image, for example one attached through a gt-image MCP server, whose own instructions (its `CLAUDE.md`) name the
    page; the agent of a work session, through a `GtLLepiterSkillPart` for the page in its profile.
- **Checks**, before an edit and again after it:
  - every class and `Class>>#selector` a page names exists in the loaded code;
  - the page's snippets run in order on a memory workbench, the way a reader runs the page, except those marked "not
    part of running the page", which their examples check on a memory workbench. The skill page's snippets also run one
    by one, as separate evaluations. A snippet that needs an enabled workbench, a running agent image or an agent runs
    on a memory workbench with the fakes, as `GtLWorkbenchScriptingExamples` does; the page keeps the text for the real
    case;
  - each scripting snippet does what the `GtLWorkbenchScriptingExamples` example its section names checks; lines that
    only restore a setting are the page's own, and a snippet that changes a setting of a real workbench restores it;
  - no client name, no secret value and no tracking ids (of a plan, a review or a request) appear in a page.

## 4. Log the important decisions

**What counts as important:**
- a choice between real alternatives that shapes the design: an object model, a protocol between images, a default;
- anything persisted: a file format, a type name, a version raised, a compatibility break;
- a default the user will meet (a port range, the agent image code);
- a decision the user took or confirmed;
- a rule that later work must respect (for example "the agent image never writes `session.json`").

**What does not count:** bug fixes, renames inside one class, layout tweaks, new examples, refactorings that keep the
behaviour. They go into the list of changes of the work (an agent's `changes.md`, section 10 *Working with sub-agents*)
and the commit message.

**The format of an entry** (as in `DECISIONS.md`):

```
### DEC-nn Short statement of the decision

- **When:** the date.
- **Status:** how a later decision changed or narrowed it (only when one did).
- **From:** the user (what was asked, in a few words), the design, or a live check.
- **Decision:** what holds now, in a few bullets.
- **Context:** what made the decision necessary.
- **Reasoning:** the main alternatives and why they lost.
- **Consequences:** what follows for the code, the files, the user.
- **In the code:** the classes and methods that carry it.
```

- Number new entries after the last one, and add them to the index.
- When a decision replaces an earlier one, rewrite the entry so that it says what holds now. Name the earlier choice
  only where it explains the reason.
- A question to the user goes with options and a recommendation. Record the answer in **From**, in words; a verbatim
  quote stays in your work folder. When no answer comes, take the recommended default and say so in **From** (DEC-42 is
  such a case).

## 5. Follow moldable development

**Look first.** Before designing, find how GT does something similar, read it, and name in your report what you reused
(for example the refactoring preview for operation plans, the ACP chat for the Chat view, coder headers for the work
session header).

**Objects.**
- A new concept is an object: a class with a comment, small methods, views and actions where they answer the user's
  questions.
- Class comments say the intent first, then what the class does, in two to four sentences. They do not narrate the code.
- No method comments, except for a hidden assumption.
- No `isKindOf:`; polymorphism instead. No swallowed errors: a failure becomes a state, a problem or a failed result
  that says why.
- An intention-revealing API: what the form does, a script can do with the same messages (`GtLWorkSessionRequest`).

**Views.**
- Every `<gtView>` has a `question:` that says what it answers, and a priority that puts the important views first.
- A view that opens something opens an object with its own views, never a dead string.
- Answers that an agent reads (the workbench tools' summaries) have LLM data views (`<gtLlmDataView>`).

**Examples.**
- Every change of behaviour gets an example (`<gtExample>`) at the user's level: it builds a workbench with fakes, does
  what the user or a script does, and asserts what the user would see or rely on.
- **Revert check.** The example must fail without the change. Revert the change once, run the example, see it fail,
  put the change back.
- An example says what it shows in its selector, and in a short comment where the selector is not enough.
- Examples answer the object they build, so it can be inspected.
- Shared setup goes into helpers. No vacuous assertions: do not look for text that is there anyway, or assert on a fixture.
- Do not exaggerate. Cover what matters, edge cases included, not every line.

**Inspect.** Before and after a change, inspect the real objects (a workbench on a memory file system, a request, a
plan, a spec) and read their views. Many defects were found by looking at a view, not by an assertion.

## 6. Make sure the code works

**Compile.**
- Batches of at most about ten methods. A class you create is usable in the next call, not in the same one.
- Explicit protocols for new methods.
- Literal sources stored in the image have CR line ends. Text written to files gets `withUnixLineEndings`.
- Class renames, slot changes and superclass changes: edit the Tonel export and load it with Monticello, then export
  again and compare.

**The full run.**
- Run every non-live example of the workbench packages with `tools/runall.st` (`--var OUT=<absolute file>`). It runs in a
  protected fork, writes the total, the wall time and one line per failure, and refuses to start while another run is in
  progress or when the folder of OUT does not exist. Poll the file. `runlist.st` runs a list, read before it forks.
  Their handlers write to `Transcript`, never to the file the block writes (the fork rule, section 8 *Work safely*).
- Run it **alone, on a quiet image**: no other agent compiling or running examples in that image. Timing examples fail
  under load. When one fails, rerun it alone and report both runs.
- About 373 s for the 1935 non-live examples of the baseline's packages (1922 of the examples packages of the `Core`
  packages, 13 of `Gt4Llm-Workbench-Requirements-Examples`). A run that got much slower is a finding: find out why.
- Keep every existing example green. Change an example only when the behaviour it pins changes on purpose, and list it
  in `changes.md`.
- Compare with a baseline from before the change, so existing failures are not counted as new.

**Other operating systems.** There is no Linux or Windows machine on CI. A change to the operating system calls runs
its scenario on `GtLFakeHost on:` each of `GtLHost macOS`, `linux` and `windows`: each renders the intent as its own
command, and Windows refuses with its text. Linux's processes come from an in-memory `/proc`. A change to a lifecycle
operation runs on the host matrix too (`GtLWorkbenchHostMatrixExamples`: Create, Stop, Refresh and Delete on the macOS
and Linux fakes, refused on Windows); add the operation there when it asks the host for something new. What needs a real
machine is listed in `PLAN.md` section 4.16; check it there before calling a system built.

**UI.**
- Check every new or changed element **as GT hosts it**: in an inspector or pager, in a world, through a scripter
  (`GtLWorkbenchScripterExamples` and its neighbours, `assertNoRenderingErrorsIn:`).
- Export a PNG (`BlExporter png`) into your work folder and **look at it**. Clipped buttons, empty panes and
  duplicate menu items were found this way, not by assertions.
- Elements built on their own can pass while the hosted one fails: a form without its scroll aptitude was empty, a card
  that spawned without a pager did nothing.

**Live checks.** Fakes cannot prove what the outside does (Claude Code or Codex flags, the ACP adapters, a real GT
release).
- Keep them tiny: one session, the prompt "Reply with the word READY and nothing else." or one MCP tool call.
- Use a throw-away root (`GtLWorkbench root: … environment: …`) with its own port range, a throw-away Claude folder
  (typed for the request, or the root's `claudeFolder`; never Claude's default `~/.claude`, which a request without a
  folder uses) or Codex home (or the user's, only when the user agreed, with a backup), the cached release zip
  instead of a new download.
- Stop everything you started, delete the sessions with their agent folders, and record PIDs in `live.md`.
- A new fact about Claude Code, Codex, an adapter, GT or macOS goes into `PLAN.md` §8 *Known constraints and upstream
  facts* with the version checked.

**Working on the second agent (Codex), or on any agent other than the one you are.** Develop it with the agent you work
with, and use the other agent only to check what fakes cannot prove (the user asked that as little of the work on Codex
as possible be done with Codex). The Codex support was built with Claude Code, and Codex ran only in one live check of a
handful of tiny prompts. Its way:
1. **Read before running.** The agent's documentation, its `--help`, and its binary (`strings` finds config keys,
   folder names and values, such as `.agents/skills` or the values of `default_tools_approval_mode`). Write what you
   expect into the brief of the live check.
2. **Zero-token checks first.** What needs no model: the files a launch writes, the command line, a resume refused or
   accepted, the hook review screen, what lands in the agent's home (`models_cache.json`, the rollouts' first records).
   A run that stops at a prompt of the agent (a hook review, a login) costs nothing; stop it there.
3. **Then tiny prompts**, one fact each: "Reply with the word READY and nothing else.", or one MCP tool call to the
   agent image (`3 + 4`). One Terminal run, its resume, one ACP run; no task work.
4. **The agent's home.** Use the user's home (`~/.codex`) only when the user agreed, else a throw-away home with its own
   login. Before the first run, back up its `config.toml` (a copy next to your work, never in the home). Trust entries
   only for throw-away agent folders under your own workbench root, and remove them after; check that the file equals
   the backup apart from what the agent itself added (Codex adds `[tui.…]` tables). Read only file names and the records
   you need of the home, never `auth.json`.
5. **Write each finding down with its version** (`live.md`, then `PLAN.md` §8 *Known constraints and upstream facts*),
   and turn each into a change with an example on the fakes: what the live check found must stay proven on CI without
   the agent.
6. Stop what you started (the agent's processes, its adapter, the agent images), delete the throw-away sessions and
   folders, and record the PIDs.

**In the user's hands.** The user checks the result in a new workbench image. Build it under a new name from the export
(see `tools/build-workbench-image.st`: forget the default workbench, load the packages and the baseline with one
`MCMultiPackageLoader`, add the Lepiter database `lepiter/` of a checkout with `GTL_WORKBENCH_LEPITER`, run the examples, enable the workbench from the next start with `GtLWorkbenchActivation enableAtNextStart`, save; run it with `--interactive`, or the saved image opens with no window). Never
rebuild the image the user has open. The build runs every example on the GT release the workbench image will run on: read its
failing examples (the lines `example failed …`) before calling the work done, since the development copy may have an older GT whose packages the code
also calls (once, gt4llm's Codex session store had changed in the GT release of the build, and only the build showed it). A user who loads
a new export into a running workbench image instead loads it while no operation runs, and reopens the open workbench tools after
loading (section 7.7 *Loading into a running workbench image*).

## 7. Backwards compatibility and migrations

The workbench is meant to be loadable into GT, off by default, and GT may load it one day (DEC-43, DEC-58). Users keep one workbench image for a long time and download newer releases as agent
images. So three things meet versions other than yours: **files** on disk, **agent images** with older or newer
workbench code, and **workbench images** that are older or newer than the root they open. Until the first release the
workbench reads only the files it writes (an older `session.json` is refused with "recreate the work session", the
settings migrate from format 1 and 2), and agent images run workbench code at code version 5 or above, or are refused under Keep
its own code.

### 7.1 Ask these questions for every change

1. Does it change what is written to a file? → 7.2.
2. Does it rename a persisted strategy class or change its record? → 7.3.
3. Does it change what an agent image reads, writes or runs, or what the workbench image evaluates in it? → 7.4.
4. Must it work in an older agent image (v1.1.721)? → 7.5.
5. Is it a deliberate break? → 7.6.
6. Does it add a slot to an object a running workbench image holds, or remove a message that running code may still send? →
   7.7.

### 7.2 File formats

Every versioned JSON file declares a `GtLFileFormat` on its class side with `<gtLJsonFormat: #durable|#record|#lenient>`
(DEC-12). The Formats view of the workbench lists them. `everyVersionedFileDeclaresItsFormat` guards it.

| Kind | Files | A newer file is |
|---|---|---|
| durable | `session.json`, `settings.json`, `categories.json`, the trash marker, `sent.json`, `.gtl-workbench.json`, `.gtl-image-configuration.json` | read, not written over unless it declares `compatibleFormat` |
| record | baselines, apply reports, `agent-<port>.json`, the ACP request, each line of a journal (`GtLJournal class>>#lineFormat`) | left out by its readers, with a problem; a journal line that cannot be read is a problem of the reading, and the lines after it are kept |
| lenient | `startup-status.json`, hook records | read leniently, with a problem |

Beacon files (`logs/beacon-*.jsonl`) are JSON lines in GT's Beacon format, read leniently line by line
(`GtLBeaconLogReader`): no version, and the workbench never deletes one.

What to do, by kind of change:

| Change | What to do |
|---|---|
| A new key with a default | Additive. No version change. Readers that keep unknown keys preserve it. Read it with its default when absent |
| A change that a reader of the old version (which keeps unknown keys) would misread, or leave inconsistent when it writes the file back | Raise the version. Older readers then leave the file read-only |
| A new version whose changes older readers may still safely write over | Raise the version and set `compatibleVersion:` to the oldest such version. The file then says `compatibleFormat` |
| A key renamed, moved, split or given another meaning | Raise the version by one and add a migration step (`GtLFormatMigration`, or `GtLBlockFormatMigration` for a few lines) from the old version. The model reads the current shape only |
| A new file | Declare its format at version 1 with the right kind, through `GtLJsonFile` for durable files |

- Steps work on plain dictionaries, never on model objects.
- Before the first write of an older durable file, `GtLJsonFile` copies it once into
  `backups/format-migration-<stamp>/`. Do not bypass `GtLJsonFile`.
- Every migration step gets an example on a fixture of the old shape, read and written back.
- The comment of `GtLFileFormat class>>named:version:migrations:` is the short version of this table.

### 7.3 Persisted strategies: types, not class names

A strategy record is `{"type": …, parameters}` (DEC-14). The type is per role (`jsonRole`), declared by each concrete
class (`jsonType`).

| Change | What to do |
|---|---|
| Rename a class | Nothing. The type stays |
| Rename a type | Until the first release, rename it and let earlier records read unresolved (DEC-79); after it, keep the old name in `jsonTypeAliases` (a format change that refuses or migrates older files may drop it, DEC-74) |
| Change the record's shape | Raise `jsonTypeVersion` and add a step to `jsonTypeMigrations` (the record carries `typeVersion`). A key that moves to another object needs a step of the file's format instead |
| A new persisted class | Declare its own `jsonType` in its role. A client uses `vendor.name` |

- A record that no class reads stays verbatim as a `GtLUnresolvedRecord` (an action as a `GtLUnresolvedAction` over
  it), so it survives a round trip.
- `everyTypedRecordHasAUniqueTypeInItsRole` guards the types. The Record types view lists them.
- The comment of `GtLTypedRecord class>>jsonType` is the short version of this table.

### 7.4 The agent image: code version and image contract

- **`GtLStartupRun class>>codeVersion`** is the version of the code of the agent-image packages (`Gt4Llm-Host`, `Gt4Llm-Operations`,
  `Gt4Llm-Workbench-AgentImage`), as the image sees it: the descriptor
  it reads, the status and files it writes, the sources the workbench image evaluates through the channel. Raise it by one
  when one of those changes (DEC-28).
  - `GtLNewerCodePolicy` (Take it if newer), the default except in a copy of the workbench image
    (`GtLCopyInstallationImageSource>>#defaultCodePolicyIn:`), loads the workbench image's code only when the image's
    code version is older or missing, or is the same version loaded from a workbench image with another digest
    (`GtLNewerCodePolicy>>#undecidedOutcomeFor:`). The image's own code is never replaced by a lower version, nor by
    the same version of the same digest: no downgrade.
  - `GtLOwnCodePolicy` (Keep its own code) needs code version 5 or above (`oldestOwnCodeVersion`). Its refusal text is
    built in the image from plain code (`GtLCodePolicy>>#refusalTextSource`), so both sides say the same.
  - Code version 5 reads the start time of a process in UTC (`GtLPosixProcesses>>#inTheReadingLocale:`). Code of
    version 4 writes its image's identity in local time, which the workbench image never matches: the start would wait
    for a ready status that never names its process. A change of how an identity reads is a change of the status the
    image writes, so it raises the code version and the oldest own code version together.
  - So a change that the workbench image relies on in the image, but that keeps the code version, does not reach images that
    already carry the workbench.
- **`GtLImageContract`** names the formats of the files each side writes for the other, plus the code version (DEC-35).
  A new file between the two sides gets a declared format and a contract part. A newer image changes the descriptor
  only additively.
- **Sources evaluated through the channel** run in images started by older code too, for example running images that a
  restarted workbench image adopts.
  - Use clean blocks with literals only.
  - Look classes up by name so a missing class is a failed result, not an error.
  - Remember that PharoLink remote errors are notifications: `on: Error` alone does not catch them
    (`GtLControlChannel` turns them into failed results).
  - A new source must not assume a selector that older agent-image code lacks (every agent image runs code version 5 or above, DEC-28), unless the code version gates it.
  - This went wrong once: re-marking the worlds of adopted older images opened five debuggers in the user's workbench image.
- **The load decision** (`loadDecisionSourceWithDigest:`) and the refusal text (`refusalTextSource`) run in `startup.st`
  before any workbench code. They are plain code: the decision answers `#load`, `#keep` or `#refuse`. Keep them free of
  workbench classes.

### 7.5 Older agent images

- Agent images can be GT v1.1.721 (`GtLWorkbenchProfile class>>defaultReleaseTag`). Code of the agent-image packages (Host,
  Operations and the agent-image package), and everything `startup.st` runs, uses only APIs that release has.
- Check it live once per chunk that changes the agent-image packages: load the export into a v1.1.721 agent image and
  start one session.
- Agent-image *code* below code version 5 is refused under Keep its own code; the other two choices load the
  workbench image's code over it.
- Load the agent-image packages (Host, Operations and the agent-image package) with one `MCMultiPackageLoader`, so
  classes that moved between the packages never end half-moved. A former package the image has
  (`Gt4Llm-Workbench-Session`) gets an empty snapshot in the same loader. Then drop the pragmas of the classes the
  load made obsolete (section 7.7), when `Pragma` has `pragmaCache`: under Take the workbench image's code, an agent
  image loads over its older workbench code whenever the digest changed. `startup.st` does both
  (`GtLStartupScript>>#template`).
- A change of what agent images load (a package added to or moved between the agent-image packages) gets a real start
  of an agent image in a copy, not only the fake processes (`GtLFakeWorkbenchProcesses`), which record package names only: one under Take the
  workbench image's code from a release image, then one under Keep its own code from a copy of the image that start
  saved. Both reach ready, and the agent image has exactly the bootstrap packages.

### 7.6 When compatibility may break on purpose

- **Before the first release**, data existed only on development machines. The user then decided to reset every format
  to version 1 and drop the older readers and steps (DEC-13). The mechanism stayed.
- **After the release**, a break is the user's decision, never an agent's. Present it with what an older workbench image, an
  older agent image and an existing root would do, and how a user goes back (the backups).
- Record the decision as a `DEC` entry. Raise the versions (format, `typeVersion`, code version) so that old readers
  refuse instead of misreading. Update `PLAN.md` §4.13 *Files and formats* and §4.15 *Agent image code and the image contract*.
- When in doubt, keep it additive.

### 7.7 Loading into a running workbench image

- New code reaches a running workbench image in one of two ways: a Tonel export loaded with one `MCMultiPackageLoader` (section
  7.5), or the baseline loaded with Metacello from a checkout (the README's expression for a local clone).
- A former package present in the image (`Gt4Llm-Workbench-Session`, before the agent image rename) gets an empty
  snapshot (`MCSnapshot empty`) in the same `MCMultiPackageLoader`, so its classes and methods go in that load. A
  Metacello load never removes a package that left the baseline, so such an upgrade is the Tonel load.
- After a Tonel load over loaded packages, drop the pragmas of the classes the load made obsolete from
  `Pragma pragmaCache` (each value, the pragmas whose `methodClass instanceSide isObsolete`), as
  `tools/build-workbench-image.st` and an agent image's `startup.st` do. Otherwise the lists collected from pragmas
  (file formats, cards, kinds) hold the methods of the obsolete classes too, and show them twice.
- The load holds the baseline too: without it the workbench refuses to activate
  (`GtLWorkbenchActivation>>#missingBaselineReason`).
- The baseline's `project` answers an atomic project (`loadType: #atomic`, as `BaselineOfSpec2`). Metacello then loads
  the packages of the group with one `MCMultiPackageLoader` instead of one package after the other. Checked on two
  throw-away packages, a class moved from the first to the second with a subclass in the second: atomically, an
  instance made before the load still has the current class; linearly, the first package's load removes the class and
  that instance is left with an obsolete one.
- For a running workbench image the Tonel export with one `MCMultiPackageLoader` stays the safer way: it loads exactly the
  exported code, needs no Iceberg or Metacello registry, and is how `tools/build-workbench-image.st` and the startup
  script of agent images load. The atomic baseline makes the Metacello load just as safe for moved classes.
- Either way the rules below hold.
- A running workbench image holds objects made by the earlier code: the workbench, its work sessions and operations, the
  draft request, the enablement. After a load, the slots that the new code added to them are nil.
- So every new slot of such an object reads nil safely, with the earlier behaviour as its meaning (a lazy reader, or
  nil checked where it is read). An example builds an object of the earlier shape, its new slots nil, and uses it as
  the user would: a wait, a list row, the conversation Spotter, the form.
- Until the first release a removed or renamed message keeps no forwarder and no alias: change its senders, the
  examples and the pages with it (DEC-79).
- The objects a running workbench image holds keep their old slots after a load, so after loading a new version into a
  workbench image that runs work sessions, restart the workbench image. A load into an image whose workbench is disabled
  needs nothing, also when it was enabled before: a disabled workbench holds nothing that is not on disk, and enabling
  it reads again its settings, its work sessions with their conversations and journals, and its journal
  (`GtLWorkbench>>#forgetWhatWasReadFromDisk`). Elements a saved world keeps across the load (the home card, an open work session tool) do
  not fail on the next announcements: one subscribed with a selector the elements no longer use stops following
  (`TGtLUpdatesOnAnnouncements>>#onWorkSessionChanged:`), and one without a slot the load added gets it lazily.
- Load while no operation runs, and reopen the open workbench tools after loading (`PLAN.md` §3.4 *One workbench image per root,
  activation*).

## 8. Work safely

**Images.**
- Work in a copy of an image, never in the user's own images, and never in the user's workbench image.
- Talk to a headless copy through its own MCP server on its own port, with an MCP client. Do not use MCP tools that
  reach the user's image unless the user asks for it.
- Never save a copy, never stop or restart its MCP server.
- Never run `GtLWorkbench default`, `GtLWorkbenchActivation startUp:`, `GtLWorkbenchActivation enable` or
  `GtLWorkbenchActivation initialize` in a copy, and never activate its own workbench: a copy would take the lease of
  the user's root. Build your own workbench with `GtLWorkbench root: … environment: …`, or run a script on a memory
  workbench as `GtLWorkbenchScriptingExamples` does.
- **Protect every forked block.** An unhandled error, a halt or a debugger in a fork quits a headless image and loses
  all unexported work. This happened three times. Every forked block handles `Error` and writes its outcome to a file.
- **The fork rule.** A fork writes to absolute paths only, and its `on: Error` handler never does what can fail the same
  way as the block. If the block writes a file, the handler writes to a `/tmp` file created before forking, or to
  `Transcript`. If the block sends a message to a holder, the handler does not send the same message. A copy quit once
  because a fork wrote to a relative path and its handler wrote to the same missing path, and once because a handler
  sent `value:` to a `ValueHolder`, which GT's `ValueHolder` does not understand, like its block did. When you run code
  that someone else wrote (a documentation snippet, a reviewer's script), wrap each of its forks in a handler of your own.
- **Parse a hand-written probe before running it, and fork only through one protected wrapper.** A third quit came from a
  probe whose misplaced bracket turned `… on: Error do: …` into part of another message, so its fork ran with no handler.
  Have the image parse the code first (without running it) and check that every `fork` sits inside an `on: Error do:`,
  then send it.
- Work that takes over a minute: fork it, write progress to a file, poll the file.
- No full garbage collections. No `allInstances` scans in loops.
- Refactorings of the refactoring browser are image-wide: a rename can rewrite unrelated GT code. Use unique selectors,
  and check the changes (Epicea, the export diff) afterwards.
- Export after every finished chunk (`tools/export.st --var DIR=<new absolute folder>`, with `--var EXTRA=<package names>`
  only to add packages), so a lost copy costs little.

**When the copy quits.** Stop and tell the one who owns the copy; do not work around it. Then:
1. Find the cause in the copy's `PharoDebug.log` (the last unhandled error and its stack) and in its startup log.
2. Restart the copy headless, with its own HOME and its MCP port, and load nothing at startup.
3. Load the last export with one `MCMultiPackageLoader` (all the workbench packages and the baseline
   `BaselineOfGt4LlmWorkbench` from their Tonel folders, and an empty snapshot of the former package `Gt4Llm-Workbench-Session` when the image has it), drop the obsolete classes'
   pragmas (section 7.7), and check that a new export of the loaded code equals it.
4. Check the copy's own workbench: disabled (`GtLWorkbenchActivation isEnabled` is false), no activation running, the
   startup handler not registered. An older version of the code on disk may have activated it in the copy's home at
   the restart: disable it there, never in the user's root.
5. Run the full example run alone and compare the count with the export's.
6. Replay the unexported work from the source files you kept (one file of method sources per batch, so a replay is one
   compile per batch), then run its examples again.
7. Write the incident and its cause into the progress log of your work folder, and add a rule to the agents' common
   brief (section 10 *Working with sub-agents*) if a rule would have prevented it.

**The user's data.**
- The user's root (`~/gt/workbench`) is live. Never write there, never read its transcripts or values, never signal its
  agent images or ACP adapters.
- `~/.claude*` is read only. Never change global Claude settings. `~/.aws` is never read for values.
- `~/.codex*` (a Codex home): only file names and the records a task names; never `auth.json`. A live check that must
  write there (a trust entry) works on a backup first and removes exactly what it added.
- The user's Lepiter databases on disk are not touched.
- Kill only processes you started, and record their PIDs.
- No git commits or pushes unless the user asks.

## 9. Privacy and client names

- **No secrets printed or stored.** Environment variables are kept by name and source, never by value (DEC-34). Traces
  and journals keep names. MCP headers use `${NAME}` references. Do not paste a value into a report, a journal, an
  example or a chat.
- **No user data sent out.** Do not put the user's names, paths, transcripts or project details into requests to
  outside services.
- **No client names in the repository.** A client that extends the workbench is "a client" or "an extension". This holds
  for code, comments, examples, plans, decisions and documentation, and for the client's class prefixes too. Extension
  points are described generically (DEC-39).
- **No client mechanism details either.** The folder and file names of a client's own tool, its naming scheme, and what
  its current tool does are the client's. Plans and documents state a client's needs generically, as needs on the
  extension points, and examples use neutral names.
- Learn from a client's code when the user provides a report, but copy none of its private data or code.
- Material meant for a client's agent (a handoff) stays outside the repository material, and only there may it name
  the client.

## 10. Working with sub-agents

Larger work was done by an orchestrating agent and sub-agents, each with one image copy. This is how.

**Plan first.**
- For a large or unclear task, refine the plan by implementing it: two independent implementations, a review of each, a
  comparison, a refined plan, another implementation and review, then the final plan with the decisions left to the
  user. It costs hours: state the time and cost and ask before starting.
- For a larger change: start a work folder of your choice outside the repository (section 2 *Where things live*), copy
  the user's request into it verbatim, write the plan of the change with the decisions to take and the chunks, and
  present open questions with options and a recommendation.

**Briefs.** Each agent reads a common brief (the environment, the forbidden actions, how to work in the code, the
deliverables) and its own brief:
- read first: the files that matter, named;
- what to build, or what to review, with the focus;
- decisions already taken, so the agent does not reopen them;
- checks: revert checks, the full run, PNGs, the live check if allowed;
- deliverables: `journal.md` (one line per step, with times), `report.md` (what was done, how it was checked, what is
  not done), `changes.md` (new classes, changed definitions, each changed or removed `Class>>#selector` with one line
  why), `live.md` for live facts; the export and the diff;
- if the Write tool refuses `report.md`, the agent puts its text in its final message and does not work around it.

**The cycle of a chunk.**
1. One implementer in its own copy.
2. Two independent reviews: correctness and edge cases; design, clean code and examples. One review for a small chunk.
3. A fix pass with a brief that lists the decisions taken on each finding.
4. A re-review when the fixes were not trivial.
5. The orchestrator's own full run, an export of the finished chunk into the work folder, the plan's status.

**Independent reviews.**
- A reviewer gets the goal, the diff and where to run things. It does not get the implementer's report or your
  conclusions: an agent handed a hypothesis tends to confirm it.
- Reviewers read and reproduce (evaluated scripts on memory workbenches, single example runs). They do not compile
  into the copy, do not run the full suite, and start no real images.
- Reviewers report confirmed findings only, ranked by severity, each with its effect and a suggested fix. Doubts go
  apart.
- **Verify every finding yourself** before acting on it: reproduce it, or read the code that proves it. Drop what does
  not hold.
- Fix small, clearly right issues. Present design changes and trade-offs to the user, with options and a
  recommendation. Do not change working code only for the sake of change.
- Review again after fixing, with a fresh focus, until a review finds nothing severe. Close a larger change with two
  deep reviews of all its work.

**Limits.** Follow the user's limits on agents in parallel and on cost. One implementer per copy. A reviewer works on
its implementer's copy after the implementer ended. Report costs and times in the progress log of the work folder.

## 11. Checklists per kind of change

Each list adds to sections 5–7, which always apply.

### A UI change

- [ ] Find the GT element that does something similar (coder headers, ACP chat, refactoring previews, pinnable menus)
      and reuse its parts.
- [ ] The model has the view or action first. The element shows it, and a script can do what the element does.
- [ ] A scripter example drives the change as the user would (click, type, open the dropdown) and asserts the result,
      with `assertNoRenderingErrorsIn:`.
- [ ] Rendered as GT hosts it (inspector, pager, world, the Start card in GT's home), exported to a PNG, looked at.
- [ ] Refused actions are disabled with a few words why. Allowed ones offer their plan (Run, Run and inspect, Inspect
      plan), and kinds that lose work show it first.
- [ ] Status colours stay reserved (`GtLGlanceStatus`). Session colours do not take them.
- [ ] Views update live from the monitor's announcements (`updateWhen: GtLWorkSessionChanged`), not by polling.
- [ ] Saved worlds: an element that holds the workbench rebinds on `GtLWorkbenchActivated`.
- [ ] `PLAN.md` §5 *The user interface* updated. A `DEC` entry only for a change of direction (DEC-41).

### A startup, activation or background change

- [ ] It respects the enable setting: while the workbench is disabled in an image (`GtLWorkbenchActivation isEnabled`
      false), a new startup action, card, menu entry, tool, process, scan or file write does nothing. It goes through
      the entry gate (`GtLWorkbenchActivation entryGateOf:`, `GtLWorkbenchActivation workbench`) instead of `GtLWorkbench default`.
- [ ] An example shows it on a disabled enablement, as `GtLWorkbenchEnablementExamples` do: nothing created on the
      memory file system, no command run, no port probed. Examples swap the enablement for their own process only
      (`useEnablement:during:`).
- [ ] A disabled workbench refuses with the reason (`readOnlyReason`), and open tools are told
      (`GtLWorkbenchDeactivated`, `GtLWorkbenchDeactivationLifted`).
- [ ] An image that an earlier version enabled keeps working after the load (`migrateAnEarlierVersion`).
- [ ] Nothing long runs in the UI process: the Coder toggle enables and disables in a protected background process.
- [ ] New slots of objects a running workbench image holds read nil safely (section 7.7 *Loading into a running workbench image*).
- [ ] `PLAN.md` §3.4 *One workbench image per root, activation* updated.
- [ ] A change of the agent image's startup: a new startup step is an action that `GtLStartupPlanner` plans from its
      record (a `GtLStartupAction` subclass with its own `jsonType`), its row of `startup-status.json` comes from the
      operation's events through `GtLStartupStatusWriter`, the duties of a start stay before the plan in their order
      (`GtLStartupRun>>#run`) and the heartbeat and the watchdog after its end, and an example in
      `GtLAgentImageStartupExamples` shows it. `PLAN.md` §4.6 *Agent image start* updated.
- [ ] Activation is not an operation: enabling, disabling and the startup handler of the workbench image run no plan
      and write no journal.

### A persisted-format change

- [ ] Classify it (section 7.2 *File formats*): additive key, version raise, `compatibleVersion:`, migration step, new
      file.
- [ ] Write the step on dictionaries. Write an example on a fixture of the old shape that reads, migrates and writes
      back, and check the one-time backup.
- [ ] A newer file: an example that an older reader leaves it read-only, or reads and keeps it when it is compatible.
- [ ] Unknown keys survive a round trip at every level.
- [ ] Strategy records: `jsonType`, aliases, `jsonTypeVersion` and steps (section 7.3 *Persisted strategies: types, not
      class names*).
- [ ] If the agent image reads or writes the file: the contract part and the code version (section 7.4 *The agent
      image: code version and image contract*).
- [ ] Journal lines and action records are versioned too: a line format change raises `GtLJournal class>>#lineFormat`,
      an action record its `typeVersion`; a newer record reads back unresolved.
- [ ] `PLAN.md` §4.13 *Files and formats* updated. A `DEC` entry for a version raise or a break.

### An agent-image change

- [ ] The change is in an agent-image package (`Gt4Llm-Host`, `Gt4Llm-Operations`, `Gt4Llm-Workbench-AgentImage`, and
      `Gt4Llm-Operations-Beacon` where the image has Beacon), or a
      workbench-package extension. The agent-image packages still need nothing of the other workbench packages, and Host
      and Operations name no class of gt4llm (`agentImagePackagesNeedNoOtherWorkbenchPackage`).
- [ ] A change of what agent images load: a real agent-image start under Take the workbench image's code and one under
      Keep its own code (section 7.5).
- [ ] Only APIs that GT v1.1.721 has.
- [ ] Raise `GtLStartupRun class>>codeVersion` if the workbench image relies on the change. Note what older images do without
      it.
- [ ] New sources evaluated through the channel: clean blocks, literals, classes looked up by name, failures as failed
      results.
- [ ] A new startup step: fatal or best effort decided, its trace and status lines, its place in the order of steps.
- [ ] Examples run `GtLStartupRun` in process with `GtLFakeAgentImageEnvironment` and memory file systems.
- [ ] One live check on v1.1.721: load the export, start one session, Claude READY.
- [ ] `PLAN.md` §4.6 *Agent image start*, §4.15 *Agent image code and the image contract* or §4.18 *Inside the agent image*
      updated.

### A new extension point

- [ ] Generic: no client name, no client mechanism copied. The extension is a subclass or a pragma method
      (`<gtLWorkbenchProfile: n>`, `<gtLWorkbenchFormChoice: n>`, `<gtLWorkbenchOperationKind: n>`,
      `<gtLWorkSessionCard: n>`, `<gtLWorkbenchKnownMcpServer: n>`, `<gtLWorkbenchLayout: n>`).
- [ ] A client-shaped example class (`GtLExample…`) proves it end to end. Example-only form choices appear only on
      workbenches that name them (`exampleFormChoiceClasses:`).
- [ ] A persisted client strategy can declare a `vendor.name` type. A client subclass without one still reads back
      while it is loaded.
- [ ] If client code runs in the agent image, the spec bootstraps the client's package there.
- [ ] A new operation kind: its gate, its typed planner (`planner:`) and its flags (checklist *A new operation kind or
      action*). The registry examples (`everyKindIncludingCreateBuildsItsStepsThroughTheRegistry`,
      `everyStepOf…SaysWhatItDoes`) still pass.
- [ ] `PLAN.md` §6 *Extension points* updated. A `DEC` entry when the point changes what clients may rely on.

### A new operation kind or action

- [ ] A planner (a `GtLWorkSessionPlanner` subclass, or a `GtLWorkbenchPlanner` subclass for the workbench target) that
      plans from facts and changes nothing; a value that can change before the run is a fact of the basis
      (`GtLWorkSessionFactSource`, `<gtLWorkSessionFact>`), and a kind planned from what it was asked with says so
      (`plansFromItsArguments`), so Plan again refuses it.
- [ ] Typed actions (`GtLAction` subclasses) with their `type`, declared parameters and defaults, and the host intent
      each needs (`hostIntent`); no `GtLBlockAction`, which is for examples only.
- [ ] Each action's check (`checkIn:`): satisfied with the outputs it would give, needed or impossible; its undo
      (`compensationIn:`), decided before it performs, and safe to run twice, or not repeatable (`isRepeatable` false).
- [ ] Destructive or lossy steps say so, so the plan needs its confirmation; the commit point is marked.
- [ ] An example on the fake host of each system (`GtLWorkbenchHostMatrixExamples` when the host gains an intent), the
      Plan and Steps views looked at, and a revert check of the example.
- [ ] A change of a rule of the core (`PLAN.md` §4.3) runs the invariant checker on new seeds
      (`GtLInvariantChecker`), with chaos and calm.
- [ ] `PLAN.md` §4.3 *Operations, plans, steps, traces and the journal* updated, and the kind in its list of built-in
      kinds.

### A new agent kind or launch mode

- [ ] **The rule:** a new agent is a subclass of `GtLCodingAgentKind` (or of `GtLAgentKind` for an agent that is not a
      command-line program), and a new way to run one a subclass of `GtLAgentLaunchMode`. No code outside them tests
      which agent runs (DEC-33, DEC-50). Only the agent's own API names it: its request edits (as `codex…`), its
      profiles, `toolName` for the tools. The form, the monitor, the launch modes and the views ask the kind. A search
      of the export for the new kind's class name outside its own classes, its examples, the request edits and the
      profiles is empty.
- [ ] The agent kind says its configuration files and hooks, command lines, identity mode, where its data is, how
      activity is read (`entryReaderFor:`: gt4llm's entry reader with a `GtLSessionDecoder` subclass in gt4llm, or an
      existing one), trust, continuable conversations (a
      `GtLAgentConversationStore` subclass), its ACP client and adapter, its form sections (a `GtLAgentFieldElement`
      subclass) and its setup types (`setupTypeRoot`, `setupTypesSettingKey`, `defaultSetupTypes`, and the nouns its
      texts use for them, `setupTypeNoun`, `setupTypesNoun`, `setupRowLabel`: "sign-in type" for Codex, "Claude
      settings type" for Claude Code; the setups share `GtLAgentSetup`, and each type class is named by its form
      choice, also in `settings.json`). `PLAN.md` §6
      *Extension points* lists the methods; `GtLCodexAgentKind` is the model. Agent-specific objects stay on their kind.
- [ ] Its own settings (a `GtLAgentSettings` subclass) and its own request edits, refused for another agent with the
      reason. What two agents share stays in `GtLAgentSettings`; share no more.
- [ ] Its setup types are offered by its setting; a new type of an existing agent (a Bedrock type for Codex, a client's
      Claude settings written for a session) is one more subclass of its root, with a `formLabel`, and the setting
      offers it. For Claude Code the folder it runs with is not a type: it is the setup's `claudeFolder` (JSON key `configDirectory`), chosen
      apart (DEC-57).
- [ ] The launch mode says its capabilities, launch steps, liveness, stop and abandon, and resume line.
      `everyLaunchModeImplementsTheEndProtocol` passes.
- [ ] Testable without the real agent: a script kind like `GtLScriptAgentKind`, the fake processes, a fake
      channel. No real agent on CI.
- [ ] Secrets by name only. The agent's HOME from the user database (the host's `account`).
- [ ] The host seam: commands through `GtLHost`, its services and its shell dialect, not hard-coded POSIX. An effect a
      host has not built is an intent with a capability, refused with the host's text (`refusalFor:`), and its
      launch checks the agent's slug and trust key through the host's `agents`.
- [ ] Persisted with a `jsonType` in its role. A form choice with `formLabel`.
- [ ] One tiny live check with the real agent, the way of section 6 (*Working on the second agent*), then a line in
      `PLAN.md` §8 *Known constraints and upstream facts* with its version.
- [ ] `PLAN.md` §4.8 *Agents*, §4.9 *The agent folder, its writers and ownership records*, §4.10 *Hooks and the
      registry* and §6 *Extension points* updated, the Lepiter page "Agent Workbench: agents (reference)", and a `DEC`
      entry.

## 12. Before you finish

- [ ] The full run of the non-live examples is green, alone on a quiet image, compared with the baseline. Wall time
      noted.
- [ ] Every change of behaviour has an example that failed without it (revert-checked).
- [ ] Changed examples are listed with the reason.
- [ ] Changed UI rendered as GT hosts it, PNGs looked at.
- [ ] Live checks, if any, cleaned up: processes stopped, throw-away sessions and folders deleted, PIDs recorded.
- [ ] Compatibility checked (section 7.1 *Ask these questions for every change*). Versions raised where needed.
- [ ] Class comments of new and changed classes state the intent.
- [ ] `PLAN.md` describes the new reality, names checked against the code, placeholders of finished work removed, open
      points updated.
- [ ] The documentation pages and the skill page say what the code does (section 3.2 *The documentation pages*): the
      Lepiter pages edited with the Lepiter tools in a development image, their snippets rerun in order on a memory
      workbench, each scripting snippet doing what its example checks, the skill page's title equal to the default of
      `workbenchAgentSkillPages`, its rules at the top.
- [ ] Important decisions are in `DECISIONS.md`. Minor fixes are not.
- [ ] No client name and no secret value anywhere in what you wrote. A search for both is empty.
- [ ] An export of the packages exists in your work folder, with a diff against the previous one.
- [ ] Your report says what was done, how it was checked, and what is not done.

## 13. Requirements (optional)

This section, the package `Gt4Llm-Workbench-Requirements`, the data file [`requirements.ston`](requirements.ston) and
the subsection *Requirements (optional)* of `PLAN.md` §7 *Testing* are one optional layer. Nothing else in these documents or in the other workbench
packages but its examples package depends on it (`GtLRequirementCoverageExamples>>workbenchPackagesDoNotDependOnTheRequirementsPackage`).

**What it is.** An example may name the requirements it checks in a tag:

```smalltalk
<gtLRequirement: 'agent-workbench/request-12.1 agent-workbench/rule-4 what the example shows'>
```

- The tag starts with one or more ids; the words after them say what the example shows.
- An id is `<namespace>/<kind>-<number>`. The namespace `agent-workbench` is the workbench's catalog
  (`GtLRequirementCatalog class>>workbench`). The kinds are:
  - `request-<round>.<n>`: what the user asked, numbered by the round in which it was asked, so the order stays visible;
  - `client-<group>.<n>`: a client's needs, stated generically, in the client's own numbering;
  - `rule-<n>`: the design rules of `PLAN.md` §10 *Design rules*.
- An entry whose id, followed by a dot, starts the id of an entry one level below is a group (`client-6` of `client-6.1`…, `request-4.1` of
  `request-4.1.1`…); it counts through its members, and through its own examples when a tag names the group itself.
- The texts are only in `requirements.ston` (STON: `#id`, `#title`, `#text`, optional `#verdict` such as
  `'partly met: …'`). The code holds ids only. Without the file (no checkout of the workbench's repository) the package shows the ids the tags
  name, without texts. `GtLRequirementCatalog useDataFile: aFile forNamespace: 'agent-workbench'` reads another file.
- The tag is plain data: the workbench packages carry it without this package. Implementors of `gtLRequirement:` lead
  from a tag to `GtLRequirementCatalog class>>gtLRequirement:`, which explains it and, evaluated with a tag text,
  answers the requirements it names.

**How to use it.** `GtLRequirementCoverage current` (or the workbench's *Requirements coverage* action):
- *Requirements*: kinds with their counts → requirements → the examples that name them, with the last result; *Run
  examples* runs them. Proven means every example that names it ran and passed and the data file has no verdict.
- *Unproven*, *Without requirement*, *Unknown ids*, *Data file*.
- To find what checks a need: search the data file for the need, then the senders of `gtLRequirement:` whose tag names
  its id. To find what an example is for: its tag's ids in the data file.
- Use it for status questions: what is met only in part, what no example names, which examples a requirement has.
  Only the data file and the coverage hold these answers. For what the code does, why, and what a change affects, the
  code, its examples and these documents are enough; the layer adds little there.
- A tag is a claim. Before relying on it, read the assertions of the example. *Unproven* means that no tag names the
  requirement, not that nothing checks it: search the examples before saying a need is unchecked. A requirement named
  only by a Live example is never proven, because the full run skips Live examples.

**Keeping it in sync.**
- A new or changed example in the workbench packages names the existing ids it checks, when one fits. Never invent an
  id.
- A tag names only what the example's assertions check, and its sentence says only that, briefly. When you
  change the assertions of an example, read its tag again and fix it. A requirement the example checks only in part
  is named with the part in the sentence.
- New entries, new kinds and changed numbering only when the user asks for them. Agents working on other projects add
  no requirements and no tags unless instructed.
- A change of behaviour that changes what a requirement says changes its text in the data file in the same piece of
  work; a verdict changes only with the example that shows it.
- `everyWorkbenchExampleNamesARequirement` checks that every tagged example names an id and, when the data file is
  loaded, that every id is an entry.

**Removing it.** Unload the package, delete `requirements.ston`, this section and the subsection *Requirements
(optional)* of `PLAN.md` §7 *Testing*, drop the package from `BaselineOfGt4LlmWorkbench>>#baseline:` (its group
`default`); the tools and `GtLWorkbenchPackages` read the baseline, so they follow. The tags may stay (they are inert) or be removed with a rewrite of the pragma `<gtLRequirement: …>`.
