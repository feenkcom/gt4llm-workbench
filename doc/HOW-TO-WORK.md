# Agent Workbench: how to work on it

This file is for an agent, or a person, who changes the Agent Workbench. It says how to work on it and what must not
get lost. Read it with:
- [`PLAN.md`](PLAN.md): the map of the workbench as it is (purpose, concepts, architecture, the rules that span
  classes, extension points, constraints, open points), with class and method names as in the code;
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
10. [Working with subagents](#10-working-with-subagents)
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
4. **Make sure the code works.** The full run of the examples (all but the live ones) is green, the UI renders as GT hosts it, and a
   tiny live check confirms what fakes cannot.
5. **Keep track of compatibility.** Every change to what is persisted, or to what an agent image reads or does, is
   checked against older files, older workbench images and older agent images, and is either compatible or a recorded
   decision.

The code also keeps the rules of `PLAN.md` §4 *Rules and invariants*; a change that breaks one is a decision.

## 2. Where things live

**The repository.** The workbench has its own public repository, `gt4llm-workbench` (DEC-58):
- `src/`: the packages in Tonel, with the baseline `BaselineOfGt4LlmWorkbench` (groups `Core`, the six packages below,
  `Examples`, their examples packages and that of `Gt4Llm-Workbench-Requirements`, `ExampleClient`, and `default`, which
  adds `Gt4Llm-Workbench-Requirements`, `ExampleClient` and `Examples`). The baseline is the one list of the workbench's packages:
  the code (`GtLWorkbenchPackages`) and the tools read it, so a new package is added to the baseline only. The baseline names only its own packages: it is loaded
  into a GT whose gt4llm has `Gt4Llm-AgentSessions` and `Gt4Llm-AgentSessions-UI` with the shared chat of
  `GtLWorkbenchActivation>>#sessionLayerProtocol` (README, *Requirements*; `GtLWorkbenchActivation class>>#requiredGtRelease`),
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
gt4llm (`Gt4LlmCore`, `Gt4Llm-AgentSessions`, `Gt4Llm-AgentSessions-UI`, `Gt4Llm-ACP`); gt4llm never depends on it. Its `Gt4LlmCore` must have
`GtLAbstractLepiterContentExporter>>#visitInReadingOrder:` (README, *Requirements*; DEC-93): with an older one the
text of a nested page gets extra blank lines and the page examples fail. Its `Gt4Llm-AgentSessions-UI` must have
the shared chat of `GtLWorkbenchActivation>>#sessionLayerProtocol` (README, *Requirements*; DEC-94): the Chat is
gt4llm's chat element on the chat each transcript grows, and two classes of `Gt4Llm-Workbench` are subclasses of that
chat's, so without `Gt4Llm-AgentSessions-UI` the package cannot load; with a chat that lacks part of the list it loads
and the activation refuses, naming the first method missing.
gt4llm itself needs GT packages of the same GT release: its continue of a stored session (`Gt4Llm-ACP`) opens a
`GtPhlowPromiseExecution` of GT Phlow, and one example of `Gt4LlmCore-Examples` needs a Lepiter whose
`LePackageAnnotationNode>>#imageObject` answers nil for a missing package. A GT release ships them together; to load
gt4llm's main branch into an older GT, load GT Phlow and Lepiter of that branch's time first.
Every view of a conversation reads the turns of that chat with the run of its conversation (DEC-95): a view that
needs a turn, a tool call or an answer asks the chat (`GtLAgentConversation>>#chat`, `GtLWorkSession>>#toolCalls`),
never the activity, which keeps only facts (`GtLAgentActivity`).

**The packages** (`PLAN.md` §3.1 *Packages*):

| Package | Runs in | Rule |
|---|---|---|
| `Gt4Llm-Host` | the workbench image and every agent image | the host (the operating system, DEC-73), files, formats, process identity, step records and traces; generic: names no class of gt4llm or of a package above it |
| `Gt4Llm-Operations` | the workbench image and every agent image | the operation core and the typed records; generic: needs only Host, names no Beacon class; reaches processes and other files through its environment's host, and the journal writes its own files |
| `Gt4Llm-Operations-Beacon` | the workbench image, and an agent image that has GT's Beacon | Beacon signals of operations, steps, launches, MCP tool calls, monitor cycles, the lease, ports and host calls, the log file, the tolerant reader and the Log view; needs only Host, Operations and GT's Beacon; the startup script skips it in an image without every Beacon class its definitions name |
| `Gt4Llm-Operations-Images` | the workbench image | generic image and installation code; needs only Host and Operations; never loaded in agent images |
| `Gt4Llm-Workbench-AgentImage` | the workbench image and every agent image | with Host and Operations self-contained; must load and run in older GT releases (v1.1.721) |
| `Gt4Llm-Workbench` | the workbench image | the workbench, operations, monitor, UI, workbench MCP tools |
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
- Live checks are examples marked `<noTest>`, kept in classes whose names contain `Live` (`GtLWorkbenchLiveExamples`,
  `GtLWorkbenchAcpLiveExamples`, `GtLWorkbenchAgentImageSourceLiveExamples`, `GtLWorkbenchImageLiveExamples`). CI and
  the run tools leave out every `<noTest>` example.
- Client-shaped examples are the `GtLExample…` classes (`PLAN.md` §5 *Extension points*). They prove the extension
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
- [`runall.st`](tools/runall.st): runs every example of the baseline's loaded packages but the live ones
  (`<noTest>`) in a protected fork and writes the total, the wall time, the number of live examples left out and one
  line per failure to `{{OUT}}` (section 6 *Make sure the code works*);
- [`runlist.st`](tools/runlist.st): runs the examples listed in `{{LIST}}` (one `Class>>selector` per line,
  `Class class>>selector` for the class side) and writes one line each to `{{OUT}}`, an ERROR line for a name that is
  not there;
- [`export.st`](tools/export.st): writes a Tonel export of the baseline's packages and the baseline (`Gt4Llm-Workbench-Requirements` when it is loaded, and the loaded packages named in `{{EXTRA}}`, which may be
  left out) into the new folder `{{DIR}}`;
- [`build-workbench-image.st`](tools/build-workbench-image.st): builds a workbench image from an export (section 6 *Make sure
  the code works*).
- [`viewcheck.st`](tools/viewcheck.st): runs the view check (section 5 *Views*) in a protected fork and writes the
  number of problems, the wall time and each problem to `{{OUT}}`, or `view check: failed:` and the error when the
  check itself fails; `--var RENDER=all` renders every view on every object too;
- [`refs.py`](tools/refs.py) and [`refs-check.st`](tools/refs-check.st): check that the names of the documents
  resolve. `python3 -I doc/tools/refs.py <the folder of README.md> <file>` collects from README, `doc/*.md`,
  `requirements.ston` and the Lepiter pages (their texts and the code of their Pharo snippets) every
  `Class>>#selector`, the bare `` `#selector` `` items of a list after one, every workbench class name, and every
  keyword selector written alone between backticks; it leaves out symbol values. `refs-check.st`
  (`--var IN=<that file> --var OUT=<file>`) resolves them in an image with the code loaded (a class exists, a method is
  understood by its class, a keyword selector has an implementor), writes the unresolved ones to `{{OUT}}` and answers
  `'checked N unresolved M'`: M is 0 after a docs change. A unary selector alone is not checked: it is as often a JSON
  key or a value.
- [`requirements-check.st`](tools/requirements-check.st) (`--var FILE=<requirements.ston>`): reads the file as the
  requirements catalog does (`GtLRequirementCatalog>>#load`, with STON) and answers
  `'entries N problem P unknown M ids'`: after a change of `requirements.ston` or of a `gtLRequirement:` pragma, N is
  the number of entries, P is nil and M is 0 (every id an example names is in the file). A quote in a text is `\'`,
  as STON writes it, not the doubled quote of Smalltalk: a file that does not parse leaves the catalog empty.

`runall.st` and `export.st` read the packages from the loaded baseline and refuse without it; the build script loads
every package of the export, which must hold the baseline.

`runall.st`, `runlist.st`, `viewcheck.st`, `export.st`, `refs-check.st` and `requirements-check.st` are evaluated in a running image through its MCP server,
by a client that replaces `{{NAME}}` with a value first (`--var NAME=value`). The build script runs at the command line
of a GT installation, and `refs.py` with Python 3.

**What is not in the repository.** The tools of your own setup, which a new setup brings itself, and your work:
- an MCP client that evaluates code in an image copy and calls its tools, and scripts that make, start and stop copies
  of an image (a headless copy with its own HOME and its own MCP port);
- a work folder for each larger change, in a place of your choice outside the repository. It holds the user's request
  verbatim, the plan of the change (section 3.1 *The plan*), the briefs, one folder per agent with its `journal.md`,
  `report.md`, `changes.md` and `live.md` (section 10 *Working with subagents*), the diffs and review reports, one
  Tonel export per finished chunk, and a progress log: one line per step, with times, costs and incidents.

A new tool that later work needs goes into `tools/`, written without personal paths.

**A workbench root** at run time is `~/gt/workbench` by default (`PLAN.md` §3.3 *The files the images exchange*). The user's root is
live data.

## 3. Keep the plan and the documentation current

### 3.1 The plan

- **When.** In the same piece of work as the change. A chunk is not done while `PLAN.md` describes the old behaviour.
- **What.** The current reality only:
  - no history, and no decisions that were taken and later dropped (those belong, if anywhere, in the reasoning of a
    `DEC` entry);
  - names exactly as in the code (`Class`, `Class>>selector`), checked against the export with a script before you
    finish;
  - the sections that the change touches: the concept map (§2), the architecture: packages, images and files (§3), a
    rule that spans classes (§4), the extension points (§5), the constraints learned (§6), the open points and limits
    (§7);
  - no detail that a class comment or a page holds: link the class, the method or the page instead.
- **Pending work** is marked in place with a hidden comment, `<!-- pending: what will change -->`. Remove the comment
  when the work lands.
- **Open points.** What a chunk leaves undone, and what a review found but nobody fixed, goes into §7 *Open points and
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
- **Snippets.** A page is written in fine-grained snippets (DEC-93):
  - A heading is a text snippet that holds only the heading. The content of its section is the children of that
    snippet, and a sub-heading is nested under its heading the same way; an introduction before the first heading
    stays at the top level. A snippet added to a section is created as a child of its heading (`parentSnippetUid` of
    `createLepiterSnippets`; `getLepiterPageContents` with the format `structure` gives the ids).
  - A paragraph is one text snippet; a table is a text snippet with the table in Markdown.
  - A list whose items are each one line is one snippet. A list with an item of more than one sentence, a sub-list or
    a continuation paragraph is one snippet per item, siblings after their lead-in, each keeping its `- ` or `1.`
    marker; a sub-list or a continuation stays in the snippet of its item.
  - A lead-in of one sentence stays with its list. A lead-in of several sentences keeps only its last sentence with the
    list; the sentences before it are a paragraph snippet of their own.
  - A placeholder in angle brackets is written in backticks (`` `<name>` ``), or in italics where the page writes its
    placeholders so, because Markdown drops a bare `<name>` as an HTML tag.
  - `GtLWorkbenchRepositoryExamples>>#workbenchPagesNestEachSectionUnderItsHeading` fails on a page out of this layout;
    the Problems view of its `GtLPageLayoutCheck` names each snippet out of place and why. The check reads headings as
    Lepiter parses them, as a page created from a text does (`GtLInstructionsPage class>>#headingLevelOf:`), ignores the lines of a fenced code block, and finds a list with a sub-list or a continued item
    in one snippet; whether an item has more than one sentence is left to the reader. The text an agent reads from a
    page (`SKILL.md`, an instructions file) does not depend on the nesting: it is the snippets in reading order, one
    blank line between two of them at any depth (gt4llm's `GtLLepiterContentExporter`).
  - Links to other pages are `[[Agent Workbench: …]]`, by exact title. Classes and methods are Lepiter annotations,
    `{{gtClass:Name}}` and `{{gtMethod:Class>>#selector}}`, which a reader can open. Code has no annotations, and plain
    names in backticks stay code text.
  - Code is a Pharo snippet. The snippets of one page share their variables, as in a playground, so they are meant to
    run in order. The first comment line says what a snippet needs (`"Needs aWorkbench"`,
    `"Needs an enabled workbench"`, `"…; instead of the snippet above"`), or that it is not part of running the page
    (`"Only in the image meant to be the workbench image; not part of running the page"`: it enables the workbench or takes a
    root's lease). A snippet that changes nothing says so in that line (`"Needs aWorkbench; reads only"`). A snippet
    without such a comment runs as written in any image that has the code.
  - The skill page's snippets declare their variables (`| aWorkbench |`), because an agent evaluates each one on its own
    through a gt-image MCP server.
- **The reference** is one main page and four part pages, each of which starts with a link back to the main page. As one
  page it was too long to read in one scroll or to find a part in.
- **The skill page**, "Agent Workbench: controlling work sessions (skill)":
  - Its title is the default of the workbench setting `workbenchAgentSkillPages`. When the workbench MCP tools are served, the
    workbench agent's folder gets the page as the Claude Code skill
    `.claude/skills/agent-workbench-controlling-work-sessions-skill/SKILL.md` (`GtLLepiterSkillPart`), and each page it
    links to as a file next to `SKILL.md`. A renamed page drops the workbench agent's skill unless the setting changes with
    it; the workbench MCP tools service's Agent folder view then shows a note.
  - After a compaction of the agent's context only the first 5,000 tokens of the skill stay, so its rules stay at the
    top of the page.
  - Every agent uses it only when the user asks for the workbench: the workbench agent, as the skill above (its rules file
    tells it to control the workbench when the user asks, never on its own initiative); another agent of the workbench
    image, for example one attached through a gt-image MCP server, whose own instructions (its `CLAUDE.md`) name the
    page; the agent of a work session, through a `GtLLepiterSkillPart` for the page in its profile.
- **Checks**, before an edit and again after it:
  - every class and `Class>>#selector` a page names exists in the loaded code, and every message a Pharo snippet sends,
    or an expression a text quotes between backquotes sends, has an implementor
    (`GtLWorkbenchScriptingExamples>>#everyMessageTheWorkbenchPagesSendIsImplemented`, in the full run; a unary or
    binary send quoted in a text is not checked, and any implementor counts). It reads the pages from the checkout of
    the repository, else from a Lepiter database of the image: a copy for the full run gets the pages of its export as
    a database;
  - the page's snippets run in order on a memory workbench, the way a reader runs the page, except those marked "not
    part of running the page", which their examples check on a memory workbench. The skill page's snippets also run one
    by one, as separate evaluations. A snippet that needs an enabled workbench, a running agent image or an agent runs
    on a memory workbench with the fakes, as `GtLWorkbenchScriptingExamples` does; the page keeps the text for the real
    case;
  - every snippet of the scripting and skill pages marked "reads only" runs without an error on its own, against an
    example work session (`GtLWorkbenchScriptingExamples>>#theSnippetsThatReadOnlyRunOnAWorkSession`), which catches a
    message sent to the wrong object that the implementor check above lets pass;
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
behaviour. They go into the list of changes of the work (an agent's `changes.md`, section 10 *Working with subagents*)
and the commit message.

**The format of an entry** (as in `DECISIONS.md`):

```
### DEC-nn Short statement of the decision

- **Decision:** what holds, in a few sentences or bullets.
- **Reason:** why, against the main alternative where that explains it.
- **Consequences:** what follows for the code, the files, the user.
- **In the code:** the classes and methods that carry it, and an example that shows it.
```

- Number new entries after the last one, and add them to the index.
- An entry says what holds today. When a decision replaces an earlier one, change or remove the earlier entry; name
  the earlier choice only where it explains the reason. No dates, no history of how it came about: that stays in your
  work folder and the commit message.
- A question to the user goes with options and a recommendation; a verbatim answer stays in your work folder. When no
  answer comes, take the recommended default and say so in the reason.

## 5. Follow moldable development

**Look first.** Before designing, find how GT does something similar, read it, and name in your report what you reused
(for example the refactoring preview for operation plans, the ACP chat for the Chat view, coder headers for the work
session header).

**Objects.**
- A new concept is an object: a class with a comment, small methods, views and actions where they answer the user's
  questions.
- A class comment's first sentence says what the object is, in more words than its name; then come its intent and
  the rules a caller relies on, which its methods do not show. Keep it short (most are under 250 words): link the
  methods and classes that hold the details (`{{gtMethod:...}}`) instead of retelling them, and leave history (what
  the class was or was called) to DECISIONS. It stays true to the code, and its links resolve.
- No method comments, except for a hidden assumption.
- No `isKindOf:`; polymorphism instead. No swallowed errors: a failure becomes a state, a problem or a failed result
  that says why.
- A problem of a work session goes to its one problems object (`GtLWorkSession>>#problems`, `GtLWorkSessionProblems`):
  blocking when the work session cannot be used (Descriptor problem), a note when its state stays. An operation's
  problems reach it as notes at the operation's end; never add a list of problems of its own to a work session or to
  its facts.
- An intention-revealing API: what the form does, a script can do with the same messages (`GtLWorkSessionRequest`).
- One meaning per API name: a method and the MCP tool of the same name do the same, and one concept has one entry
  (`GtLWorkSession>>#launch:` for every launch, `GtLWorkbench>>#change:to:` for every change of a setting).
- Split an object when the part can be named in one sentence and a reader gains from finding, viewing and testing it
  alone (`GtLWorkSessionProbeLedger`, `GtLWorkSessionDescriptorFile`, `GtLWorkbenchBeaconLog`, `GtLAcpTabs`); callers
  then send to the part (`aWorkSession agent currentRun`, `aWorkSession imageController controlChannel`). The whole
  keeps a one-line delegation only for a message of its documented scripting API, what the scripting and skill pages
  and the workbench MCP tools send (`GtLWorkSession>>#lastAnswer`). A split that only forwards, or a part without state
  of its own that calls back into the whole for every rule, is not made (DEC-90).
- No test of an agent's or a format's name (`= #codex`): ask the agent kind, or the entry, what differs.

**Views.**
- Every `<gtView>` has a `question:` that says what it answers, and a priority that puts the important views first.
- Every view, `<gtView>` and `<gtClassView>`, opens without an error on every object the examples answer, and its
  rows, tree children, columns, texts, what a click sends and the announcers it updates on read without an error.
  The view check holds this (`GtLViewCheckExamples>>#checkEveryView`, the object `GtLViewCheck`). It is a development
  check, not an example: it takes about a minute, so the full run leaves it out. Run it with `tools/viewcheck.st`
  (`--var OUT=<absolute file>`) after a change of a view, a fixture or an object with views; it answers 0 problems.
  A view that reading cannot
  see (a stencil, a painting) is rendered on every object; the others on the first object of each class. A view empty
  on every object the fixtures give, and a class no fixture reaches, are listed there
  (`GtLViewCheckExamples>>#viewsEmptyOnEveryFixture`, `GtLViewCheckExamples>>#classesNoFixtureReaches`). The lists are
  exact, so the check fails when an entry is missing and when an entry is stale: give it an example that answers such
  an object, in the state that fills the view, or take out the entry whose gap closed.
- Before a release, render every view on every object too (about a quarter of an hour): `tools/viewcheck.st` with
  `--var RENDER=all` (`GtLViewCheckExamples>>#checkEveryViewRenderingEverything`, `GtLViewCheck>>#renderEverything`)
  answers 0 problems.
- A view that opens something opens an object with its own views, never a dead string.
- Answers that an agent reads (the workbench MCP tools' summaries) have LLM data views (`<gtLlmDataView>`).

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
- Run every example of the workbench packages but the live ones with `tools/runall.st` (`--var OUT=<absolute file>`).
  It runs in a protected fork, writes the total, the wall time and one line per failure, and refuses to start while another run is in
  progress or when the folder of OUT does not exist. Poll the file. `runlist.st` runs a list, read before it forks.
  Their handlers write to `Transcript`, never to the file the block writes (the fork rule, section 8 *Work safely*).
- Run it **alone, on a quiet image**: no other agent compiling or running examples in that image. Timing examples fail
  under load. When one fails, rerun it alone and report both runs.
- About 380 s for the 2079 non-live examples of the baseline's packages (2064 of the examples packages of the `Core`
  packages, 15 of `Gt4Llm-Workbench-Requirements-Examples`); the view check (about a minute) is not part of it. A run
  that got much slower is a finding: find out why.
- Keep every existing example green. Change an example only when the behaviour it pins changes on purpose, and list it
  in `changes.md`.
- Compare with a baseline from before the change, so existing failures are not counted as new.

**Waits.** The end of an operation is its promise (`GtLOperation>>#endPromise`, DEC-83), settled once
(`GtLOperation>>#isEndSettled`).
- React to an end with `whenEnded:`. In the UI, show that the operation runs, then its outcome from the block, passed
  back to the UI process (`enqueueTask:`), as the Settings view does (`GtLSettingEditorElement>>#showEndOf:`). A call
  the UI makes answers the operation at once and never waits for it; a script that may run in the UI process (a
  Lepiter snippet) forks a process of its own to wait, or asks a call that answers at once there
  (`GtLWorkbench>>#changeSettingAt:to:`).
- Block on an end only in a process of your own, never the UI process: `waitWithin:` for one operation, the
  environment's one timed wait for several (`GtLOperationEnvironment>>#waitForTheEndsOf:within:`), and a step's
  `GtLStepContext>>#waitFor:until:timeout:` with that condition, which is traced and stops on a cancel. Each is a
  condition, every end settled, that the environment's poller polls, so an example's fake poller takes no time. An example waits
  for an end with its fixture `GtLOperationExampleFixtures>>#waitForTheEndOf:`.
- A wait for something else than an end (a state, a file, a name) is a condition too: `waitUntil:timeout:` of the
  environment's poller, bounded by a setting.

**Processes and background work.** One scheduler per operation environment decides where work runs
(`GtLOperationScheduler`: `GtLInlineScheduler` in the caller, `GtLForkingScheduler` in a process of its own). Both
run an operation through `GtLOperationScheduler>>#run:`, so an error that escapes its run ends it failed with that
error; a scheduler of an example does the same.
- Never fork in the workbench or the core: background work that ends with a value is a promise of the scheduler
  (`GtLOperationScheduler>>#promiseOf:named:`; in the workbench `GtLWorkbench>>#inBackground:named:noting:then:`, whose errors
  are monitor errors). React with `then:`; a `then:` block that fails rejects the promise its `then:` answered, so chain
  `then:otherwise:` where its failure must be told. Work that must have a process (a probe the monitor stops) asks
  `backgroundProcessFor:named:`. Operations, their steps and the monitor's probes keep their own processes.
- An example says which scheduler it uses: the inline one by default; `scheduler: GtLForkingScheduler new` for real
  processes; `GtLSteppedScheduler` to hold operations and background work pending and run them one by one; the
  recording, deferring and error-recording schedulers of the examples for the rest.
- A process an action starts is owned through its step (`own:`, `own:leaving:`), never kept elsewhere: its operation's
  `GtLOwnedProcesses` TERMs it at a cancel, its undo stops it, the end stops what is left, and a commit point hands it
  over.
- Follow the events of operations by subscribing to the environment (`GtLOperationEnvironment>>#subscribe:`), not by
  wrapping the operation; a subscriber runs in the process that appended the event and must not block.

**Other operating systems.** There is no Linux or Windows machine on CI. A change to the operating system calls runs
its scenario on `GtLFakeHost on:` each of `GtLHost macOS`, `linux` and `windows`: each renders the intent as its own
command, and Windows refuses with its text. Linux's processes come from an in-memory `/proc`. A change to a lifecycle
operation runs on the host matrix too (`GtLWorkbenchHostMatrixExamples`: Create, Stop, Refresh and Delete on the macOS
and Linux fakes, refused on Windows); add the operation there when it asks the host for something new. What needs a real
machine is listed in `PLAN.md` sections 6 and 7; check it there before calling a system built.

**Programs.** A command names its program through the host, `self host programNamed: 'du' usually: '/usr/bin/du'`, never
by a fixed path: the one rule (`GtLProgramSearch`) takes the usual place while it is an executable file, then the
image's `PATH`, then the login shell's, else the usual place. An example never runs a login shell: on a fake host
programs are at their usual places unless the example gives a `PATH` (`GtLFakeHost>>#imagePath:`) or a login shell whose
output its processes fake (`loginShell:`, `GtLFakeProcesses>>#output:ofProgram:`); on the real host, an example checks a
program's name, never its folder, which depends on the machine.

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
- Run them on the release the task needs (`GtLWorkbenchLiveExamples class>>#release`, by default the release of the
  image the work runs in; section 7.5).
- Use a throw-away root (`GtLWorkbench root: … system: …`) with its own port range, a throw-away Claude folder
  (typed for the request, or the root's `claudeFolder`; never Claude's default `~/.claude`, which a request without a
  folder uses) or Codex home (or the user's, only when the user agreed, with a backup), the cached release zip
  instead of a new download.
- Stop everything you started, delete the sessions with their agent folders, and record PIDs in `live.md`.
- A new fact about Claude Code, Codex, an adapter, GT or macOS goes into `PLAN.md` §6 *Known constraints and upstream
  facts* with the version checked.

**Working on the second agent (Codex), or on any agent other than the one you are.** Develop it with the agent you work
with, and use the other agent only to check what fakes cannot prove: as little of the work on an agent as possible is
done with that agent, a handful of tiny prompts in one live check. Its way:
1. **Read before running.** The agent's documentation, its `--help`, and its binary (`strings` finds config keys,
   folder names and values, such as `.agents/skills` or the values of `default_tools_approval_mode`). Write what you
   expect into the brief of the live check.
2. **Zero-token checks first.** What needs no model: the files a launch writes, the command line, a resume refused or
   accepted, the hook review screen, what lands in the agent's home (`models_cache.json`, the rollouts' first records).
   A run that stops at a prompt of the agent (a hook review, a login) costs nothing; stop it there.
3. **Then tiny prompts**, one fact each: "Reply with the word READY and nothing else.", or one MCP tool call to the
   agent image (`3 + 4`). One Terminal run, its resume, one ACP run, and a start of the same conversation in the
   other run mode; no task work.
4. **The agent's home.** Use the user's home (`~/.codex`) only when the user agreed, else a throw-away home with its own
   login. Before the first run, back up its `config.toml` (a copy next to your work, never in the home). Trust entries
   only for throw-away agent folders under your own workbench root, and remove them after; check that the file equals
   the backup apart from what the agent itself added (Codex adds `[tui.…]` tables). Read only file names and the records
   you need of the home, never `auth.json`.
5. **Write each finding down with its version** (`live.md`, then `PLAN.md` §6 *Known constraints and upstream facts*),
   and turn each into a change with an example on the fakes: what the live check found must stay proven on CI without
   the agent.
6. Stop what you started (the agent's processes, its adapter, the agent images), delete the throw-away sessions and
   folders, and record the PIDs.

**In the user's hands.** The user checks the result in a new workbench image. Build it under a new name from the export
(see `tools/build-workbench-image.st`: forget the default workbench, load the packages and the baseline with one
`MCMultiPackageLoader`, add the Lepiter database `lepiter/` of a checkout with `GTL_WORKBENCH_LEPITER`, run the examples, enable the workbench from the next start with `GtLWorkbenchActivation enableAtNextStart`, save; run it with `--interactive`, or the saved image opens with no window). Never
rebuild the image the user has open. The build runs every example on the GT release the workbench image will run on: read its
failing examples (the lines `example failed …`) before calling the work done, since the development copy may have an older GT whose packages the code
also calls, and only the build shows a change there. A user who loads
a new export into a running workbench image instead loads it while no operation runs, and reopens an open Workbench tool after
loading (section 7.7 *Loading into a running workbench image*).

## 7. Backwards compatibility and migrations

The workbench is meant to be loadable into GT, off by default, and GT may load it one day (DEC-43, DEC-58). Users keep one workbench image for a long time and download newer releases as agent
images. So three things meet versions other than yours: **files** on disk, **agent images** with older or newer
workbench code, and **workbench images** that are older or newer than the root they open. Until the first release every format is 1
and nothing older is read (DEC-81): a file of a higher version is read-only, as "written by a newer or an unreleased
workbench". The code version is no format: it only grows, and it is 7; agent images run workbench code of code
version 7 or above, or are refused under Keep its own code.

### 7.1 Ask these questions for every change

1. Does it change what is written to a file? → 7.2.
2. Does it rename a persisted strategy class or change its record? → 7.3.
3. Does it change what an agent image reads, writes or runs, or what the workbench image evaluates in it? → 7.4.
4. Must it work in agent images of other GT releases (older ones down to v1.1.721, or the latest)? → 7.5.
5. Is it a deliberate break? → 7.6.
6. Does it add a slot to an object a running workbench image holds, or remove a message that running code may still send? →
   7.7.

### 7.2 File formats

Every versioned JSON file declares a `GtLFileFormat` on its class side with `<gtLJsonFormat: #durable|#record|#lenient>`
(DEC-12). The Formats view of the workbench lists them. `everyVersionedFileDeclaresItsFormat` guards it.

| Kind | Files | A newer file is |
|---|---|---|
| durable | `session.json`, `settings.json`, `categories.json`, the trash marker (`trash-entry.json`), `sent.json`, `.gtl-workbench.json`, `.gtl-image-configuration.json` | read, never written over |
| record | baselines, apply reports, `agent-<port>.json`, the ACP request, the folder marker (`.folder-marker.json`), the watchdog's `interrupt-request.json` and `interrupt-report.json`, each line of a journal (`GtLJournal class>>#lineFormat`) | left out by its readers, with a problem; a journal line that cannot be read is a problem of the reading, and the lines after it are kept |
| lenient | `startup-status.json`, hook records, the watchdog's `pulse.json` | read leniently, with a problem |

Every JSON text the workbench writes or reads is `GtLCanonicalJson`'s (DEC-85). Direct uses of STON and NeoJSON are
left only where no file is written:
- the values the control channel carries between the two images as STON text: the ACP driver's answers and requests
  (`GtLAcpSessionDriver>>#stateOf:`, `#startFromSton:`, `#answerQuestion:with:of:`, `#openToolsInMarkedWorldWithin:`,
  its Sessions view), read by `GtLAcpRunMode>>#livenessOf:in:`, `#polledStateOf:in:`, `#openTabOf:in:step:`,
  `#pendingRequestsFrom:of:then:`, `#startExpressionOf:`, `GtLAcpSessionProperties>>#propertiesAfter:`,
  `GtLImageToolCall>>#facts` and `GtLQuestionAnswer>>#driverSource`: the text of one evaluation, never kept;
- the sources an agent image evaluates, which must not depend on the workbench's classes being loaded or current
  there: the plain-value wrapper (`GtLWorkSessionImageController class>>#plainValueSourceOf:`, STONJSON) and the
  startup script's failure handler (`GtLStartupScript>>#failureHandlerTemplate`, NeoJSON);
- the requirements catalog of the docs (`GtLRequirementCatalog>>#readFrom:`, `doc/requirements.ston`), a STON file
  people edit.

Four of them show no problem for a newer file, since nobody acts on it: the folder marker of a newer format leaves its
folder unmarked (`GtLFolderMarker class>>#in:on:`), the watchdog's `interrupt-report.json` is left out
(`GtLInterruptedProcess class>>#readFromDirectory:`), its `interrupt-request.json` is deleted unanswered, and so is
one that cannot be read, which the next pulse notes (`GtLImageWatchdog>>#answerInterruptRequest`), and its
`pulse.json` is read leniently (`GtLImagePulse class>>#readFromDirectory:`).

Beacon files (`logs/beacon-*.jsonl`) are JSON lines in GT's Beacon format, read leniently line by line
(`GtLBeaconLogReader`): no version, and the workbench never deletes one. Locks, process, exit and part files and the
agents' own configuration files (`mcp-<launchId>.json`, `.mcp.json`, `.claude/*`) have no format either: they are no
JSON, or they are another program's files, which the workbench writes key by key (DEC-21).

Every JSON text is written through `GtLCanonicalJson` (DEC-85): sorted keys, symbols as strings, tabs for files,
one line for a journal line. Do not write JSON with `STONJSON` or `NeoJSONWriter` directly, and do not read a
file as if its keys came in an order: compare values, or their canonical text. The only direct uses are those listed
above, and the lines of Claude's transcripts. A file of another program keeps the order it was read in
(`writeInGivenOrder:toFile:`).

What to do, by kind of change:

| Change | What to do |
|---|---|
| A new key with a default | Additive. No version change. Readers that keep unknown keys preserve it. Read it with its default when absent |
| A change that a reader of the old version (which keeps unknown keys) would misread, or leave inconsistent when it writes the file back | Raise the version. Older readers then leave the file read-only |
| A key renamed, moved, split or given another meaning | Until the first release: change it in place, the version stays 1 (DEC-81). After it: raise the version by one and add, in the same commit, the reading of the older version. The model reads the current shape only |
| A new file | Declare its format at version 1 with the right kind, through `GtLJsonFile` for durable files |

- Durable files are written through `GtLJsonFile` only, which never writes over a newer file. Do not bypass it.
- Nothing marks a root. A root another workbench version wrote is told by its `settings.json` alone: a newer one is
  the workbench's one problem (`GtLWorkbench>>#rootProblem`), which refuses Create and every change of a setting or a
  category; everything else is decided file by file (DEC-81). Do not add a file that a root must keep to stay
  writable: a root this workbench writes must never refuse itself.
- The reading of an older version, once there is one, works on plain dictionaries, never on model objects, and gets an
  example on a fixture of the old shape, read and written back.
- The comment of `GtLFileFormat class>>named:version:` is the short version of this table.

### 7.3 Persisted strategies: types, not class names

A strategy record is `{"type": …, parameters}` (DEC-14). The type is per role (`jsonRole`), declared by each concrete
class (`jsonType`).

| Change | What to do |
|---|---|
| Rename a class | Nothing. The type stays |
| Rename a type | Until the first release, rename it and let earlier records read unresolved (DEC-79, DEC-81); after it, a rename is a format change of the files that hold the record |
| Change the record's shape | Until the first release, change it in place (`jsonTypeVersion` stays 1). After it, raise `jsonTypeVersion` and read the older version in the same commit (the record carries `typeVersion`); a newer record reads unresolved |
| A new persisted class | Declare its own `jsonType` in its role. A client uses `vendor.name` |

- A record that no class reads stays verbatim as a `GtLUnresolvedRecord` (an action as a `GtLUnresolvedAction` over
  it), so it survives a round trip.
- `everyTypedRecordHasAUniqueTypeInItsRole` guards the types. The Record types view lists them.
- The comment of `GtLTypedRecord class>>jsonType` is the short version of this table.

### 7.4 The agent image: code version and image contract

- **`GtLAgentImageStartup class>>codeVersion`** is the version of the code of the agent-image packages (`Gt4Llm-Host`, `Gt4Llm-Operations`,
  `Gt4Llm-Workbench-AgentImage`), as the image sees it: the descriptor
  it reads, the status and files it writes, the sources the workbench image evaluates through the channel. Raise it by one
  when one of those changes (DEC-28).
  - `GtLNewerCodePolicy` (Take it if newer), the default except in a copy of the workbench image
    (`GtLCopyInstallationImageSource>>#defaultCodePolicyIn:`), loads the workbench image's code only when the image's
    code version is older or missing, or is the same version loaded from a workbench image with another digest
    (`GtLNewerCodePolicy>>#undecidedOutcomeFor:`). The image's own code is never replaced by a lower version, nor by
    the same version of the same digest: no downgrade.
  - `GtLOwnCodePolicy` (Keep its own code) needs code version 7 or above (`oldestOwnCodeVersion`); code that names no
    code version counts as 0. Its refusal text is built in the image from plain code (`GtLCodePolicy>>#refusalTextSource`), so both
    sides say the same.
  - The code version and the oldest own code version are 7 (DEC-81, DEC-89). Code versions 1 to 5 are the code from before
    the formats started again at 1 and 6 the code whose startup class had another name, which no code policy keeps
    (`GtLCodePolicyExamples>>#codeOfTheVersionsBeforeSevenIsNeverKept`). A change of what the image writes that older
    readers would misread (how an identity reads, say) raises the code version and the oldest own code version
    together; the code version is never lowered or started again.
  - So a change that the workbench image relies on in the image, but that keeps the code version, does not reach images that
    already carry the workbench.
- **`GtLImageContract`** names the formats of the files each side writes for the other, plus the code version (DEC-35).
  A new file between the two sides gets a declared format and a contract part. A newer image changes the descriptor
  only additively.
- **Sources evaluated through the channel** run in images started by older code too, for example running images that a
  restarted workbench image adopts.
  - A message the workbench image sends to an object of the agent image is a class-side method of the class that
    answers it, in its protocol `remote`, built from a literal selector with `GtLRemoteSource class>>#to:send:with:`
    (`GtLAcpSessionDriver class>>#stateOfSource:`), whose receiver is source text or an expression and whose arguments
    are literals or expressions (`GtLRemoteSource class>>#expression:`); never concatenate a selector or write a source
    in the method that sends it. `GtLRemoteSourceExamples` fails on a global or a selector that only Gt4Llm-Workbench
    or an example package has (any implementor counts, so a message sent to the wrong object is not caught: run the
    source in a copy), and on a source an evaluation gets from anything but a remote method, as far as it can follow it: not through
    `perform:`, a slot, a parameter that no method passes, or a literal sent a message such as `value` whose
    implementors answer a slot (a guard for the shapes the code uses, not a proof).
  - Use clean blocks with literals only.
  - Send to the classes the agent image's code version has (the code policy refuses an image without them); a source
    that must answer in an image that may lack a class asks by name (`GtLAcpSessionDriver class>>#hasClassesNamedSource:`,
    `GtLWorldMarking class>>#markingSource:title:tint:`), so a missing class is an answer, not an error.
  - Remember that PharoLink remote errors are notifications: `on: Error` alone does not catch them
    (`GtLControlChannel` turns them into failed results).
  - A new source must not assume a selector that older agent-image code lacks (every agent image runs code version 7 or above, DEC-28, DEC-81), unless the code version gates it.
  - Otherwise a source sent to adopted older images (re-marking their worlds, say) opens debuggers in the user's
    workbench image.
- **The load decision** (`loadDecisionSourceWithDigest:`) and the refusal text (`refusalTextSource`) run in `startup.st`
  before any workbench code. They are plain code: the decision answers `#load`, `#keep` or `#refuse`. Keep them free of
  workbench classes.

### 7.5 Agent images of other releases

- Agent images can be as old as GT v1.1.721 (`GtLReleaseImageSource class>>#oldestSupportedTag`, which also refuses an
  older tag); the built-in profiles follow the setting GT release of new agent images, by default the latest release
  (DEC-96). Code of the agent-image packages (Host, Operations and the agent-image package), and
  everything `startup.st` runs, uses only APIs that v1.1.721 has.
- Check it live once per chunk that changes the agent-image packages: load the export into an agent image and start
  one session. Choose the release for the task: at least the release of the image the work runs in, the default of the
  live checks (`GtLWorkbenchLiveExamples class>>#release`; in a development build, the release it was built after), and
  the latest release (`GtLWorkbenchLiveExamples release: GtLReleaseChoice latest`, looked up before the checks create
  anything) when the change is about what new agent images get. The live checks name no tag and do not follow the
  setting GT release of new agent images. The APIs of v1.1.721 are kept by review; a change that relies on an API whose
  age is not known gets one run on that release too (`GtLReleaseChoice tag: GtLReleaseImageSource oldestSupportedTag`).
- Agent-image *code* below code version 7, or that names no code version, is refused under Keep its own code; the
  other two choices load the workbench image's code over it.
- Load the agent-image packages (Host, Operations and the agent-image package) with one `MCMultiPackageLoader`, so
  classes that moved between the packages never end half-moved. Then drop the pragmas of the classes the
  load made obsolete (section 7.7), when `Pragma` has `pragmaCache`: under Take the workbench image's code, an agent
  image loads over its older workbench code whenever the digest changed. `startup.st` does both
  (`GtLStartupScript>>#template`).
- A change of what agent images load (a package added to or moved between the agent-image packages) gets a real start
  of an agent image in a copy, not only the fake processes (`GtLFakeWorkbenchProcesses`), which record package names only: one under Take the
  workbench image's code from a release image, then one under Keep its own code from a copy of the image that start
  saved. Both reach ready, and the agent image has exactly the bootstrap packages.

### 7.6 When compatibility may break on purpose

- **Before the first release**, data exists only on development machines. Every format and type version is 1
  (the code version is 7 and only grows), and a change of them happens in place, with no reading of the older shape (DEC-81): a root written
  before is read-only, and the user chooses a new one.
- **After the release**, a break is the user's decision, never an agent's. Present it with what an older workbench image, an
  older agent image and an existing root would do, and how a user goes back.
- Record the decision as a `DEC` entry. Raise the versions (format, `typeVersion`, code version) so that old readers
  refuse instead of misreading. Update `PLAN.md` §3.3 *The files the images exchange* and the comments of
  `GtLFileFormat` and `GtLImageContract`.
- When in doubt, keep it additive.

### 7.7 Loading into a running workbench image

- New code reaches a running workbench image in one of two ways: a Tonel export loaded with one `MCMultiPackageLoader` (section
  7.5), or the baseline loaded with Metacello from a checkout (the README's expression for a local clone).
- A Metacello load never removes a package that left the baseline; a Tonel load with an empty snapshot
  (`MCSnapshot empty`) of that package in the same `MCMultiPackageLoader` does.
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
- Until the first release the code does not read such nil slots safely (DEC-81): a new slot is set when its object is
  made, and no example builds an object of an earlier shape. A removed or renamed message keeps no forwarder and no
  alias: change its senders, the examples and the pages with it (DEC-79).
- The objects a running workbench image holds keep their old slots after a load, so after loading a new version into a
  workbench image that runs work sessions, restart the workbench image. A load into an image whose workbench is disabled
  needs nothing, also when it was enabled before: a disabled workbench holds nothing that is not on disk, and enabling
  it reads again its settings, its work sessions with their conversations and journals, and its journal
  (`GtLWorkbench>>#forgetWhatWasReadFromDisk`). Elements a saved world keeps across the load (the Start card, an open
  work session tool) are not brought to the new code: close and open them again.
- Load while no operation runs, and reopen an open Workbench tool after loading (`PLAN.md` §3.4 *Activation and the
  root*).

## 8. Work safely

**Images.**
- Work in a copy of an image, never in the user's own images, and never in the user's workbench image.
- Talk to a headless copy through its own MCP server on its own port, with an MCP client. Do not use MCP tools that
  reach the user's image unless the user asks for it.
- Never save a copy, never stop or restart its MCP server.
- Never run `GtLWorkbench default`, `GtLWorkbenchActivation startUp:`, `GtLWorkbenchActivation enable` or
  `GtLWorkbenchActivation initialize` in a copy, and never activate its own workbench: a copy would take the lease of
  the user's root. Build your own workbench with `GtLWorkbench root: … system: …`, or run a script on a memory
  workbench as `GtLWorkbenchScriptingExamples` does.
- **Protect every forked block.** An unhandled error, a halt or a debugger in a fork quits a headless image and loses
  all unexported work. Every forked block handles `Error` and writes its outcome to a file.
- **The fork rule.** A fork writes to absolute paths only, and its `on: Error` handler never does what can fail the same
  way as the block. If the block writes a file, the handler writes to a `/tmp` file created before forking, or to
  `Transcript`. If the block sends a message to a holder, the handler does not send the same message: a fork that
  writes to a missing relative path with a handler that writes there too, or a handler that sends `value:` to a
  `ValueHolder` (which GT's `ValueHolder` does not understand) as its block did, quits the image. When you run code
  that someone else wrote (a documentation snippet, a reviewer's script), wrap each of its forks in a handler of your own.
- **Parse a hand-written probe before running it, and fork only through one protected wrapper.** A misplaced bracket
  can turn `… on: Error do: …` into part of another message, so that the fork runs with no handler. Have the image
  parse the code first (without running it) and check that every `fork` sits inside an `on: Error do:`,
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
   `BaselineOfGt4LlmWorkbench` from their Tonel folders), drop the obsolete classes'
   pragmas (section 7.7), and check that a new export of the loaded code equals it.
4. Check the copy's own workbench: disabled (`GtLWorkbenchActivation isEnabled` is false), no activation running, the
   startup handler doing nothing. Code on disk may have activated it in the copy's home at the restart: disable it
   there, never in the user's root.
5. Run the full example run alone and compare the count with the export's.
6. Replay the unexported work from the source files you kept (one file of method sources per batch, so a replay is one
   compile per batch), then run its examples again.
7. Write the incident and its cause into the progress log of your work folder, and add a rule to the agents' common
   brief (section 10 *Working with subagents*) if a rule would have prevented it.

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

## 10. Working with subagents

Larger work is done by an orchestrating agent and subagents, each with one image copy. This is how.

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
- [ ] Refused actions are disabled with a few words why and no icon. Allowed ones offer their preview (the label, the
      kind's description, a summary of the plan and its losses; Run, Run and inspect, Inspect plan, Help), and kinds
      that lose work show it first. The plan a menu item shows is the plan it runs (`GtLWorkSessionMenuItem>>#plan`).
- [ ] A header button is the item of a menu with the same label; a label is the kind's, wherever it is shown.
- [ ] A change of a view, a fixture or an object with views: the view check (`tools/viewcheck.st`) answers 0
      problems.
- [ ] Status colours stay reserved (`GtLStatusBadge`). Session colours do not take them.
- [ ] Views update live from the monitor's announcements (`updateWhen: GtLWorkSessionChanged`), not by polling. An
      element that follows an announcer holds a `GtLAnnouncementUpdater` (Brick's `BrElementUpdater`) with the
      selector it updates by and follows with `follow:on:`, so at most one update waits and a hidden element updates
      once shown; a part that costs much to build gets an updater of its own, on the announcements that change it.
- [ ] A part of the New session form is a field, a subclass of `GtLRequestFieldElement`: built with its builders,
      refreshed by `refreshFor:`, summed up by `summaryIn:`, editing the request only through its messages; a new
      section is a `GtLFormSection` in the form's one list (an agent's sections come from its kind). Captions, hints,
      notes, grey labels and the grey of a text grey only in part take their looks from `GtLTextStyles`
      (`hintColor`, `detailColor`), never a colour or size of their own, also when a helper picks the colour; only a
      background, a border, a chart's bar or a state's colour is the element's own.
- [ ] An element that shows a model holds the model, not its parts: a page of its own (the Requests page) is a model
      with its views (`GtLPendingAgentRequests`) and an element that follows it.
- [ ] Nothing in the UI process waits for an operation: it shows the operation's end with `whenEnded:` (section 6,
      *Waits*). A destructive or lossy plan is submitted with the digest of the plan shown, never confirmed by the code.
- [ ] An update or a view, which repeats, reads no file in the UI process (`GtLUiProcess class>>#isTheActiveProcess`):
      it shows what a check outside it read last, and that check announces a change. A person's submit (Create, a
      menu's Run) is one action and admits in place, reading the lease and the journal, so its refusal shows at once.
- [ ] Saved worlds: an element that holds the workbench rebinds on `GtLWorkbenchActivated`.
- [ ] The page "Agent Workbench: enabling, UI, extensions and testing (reference)" updated; `PLAN.md` only when a
      concept or a rule changes. A `DEC` entry only for a change of direction (DEC-41).

### A startup, activation or background change

- [ ] It respects the enable setting: while the workbench is disabled in an image (`GtLWorkbenchActivation isEnabled`
      false), a new startup action, card, menu entry, tool, process, scan or file write does nothing. It goes through
      the entry gate (`GtLWorkbenchActivation entryGateOf:`, `GtLWorkbenchActivation workbench`) instead of `GtLWorkbench default`.
- [ ] An example shows it on a disabled enablement, as `GtLWorkbenchEnablementExamples` do: nothing created on the
      memory file system, no command run, no port probed. Examples swap the enablement for their own process only
      (`useEnablement:during:`).
- [ ] A disabled workbench refuses with the reason (`readOnlyReason`), and open tools are told
      (`GtLWorkbenchDeactivated`, `GtLWorkbenchDeactivationLifted`).
- [ ] Nothing long runs in the UI process: the Coder toggle enables and disables as background work of the workbench's scheduler (`GtLWorkbenchEnablement>>#inBackground:named:then:`).
- [ ] New slots are set when their object is made; no nil-tolerant reader for objects of an earlier load (section 7.7 *Loading into a running workbench image*).
- [ ] `PLAN.md` §3.4 *Activation and the root* updated.
- [ ] A change of the agent image's startup: a new startup step is an action that `GtLStartupPlanner` plans from its
      record (a `GtLStartupAction` subclass with its own `jsonType`), its row of `startup-status.json` comes from the
      operation's events through `GtLStartupStatusWriter`, the duties of a start stay before the plan in their order
      (`GtLAgentImageStartup>>#run`) and the heartbeat and the watchdog after its end, and an example in
      `GtLAgentImageStartupExamples` shows it. The comment of `GtLAgentImageStartup` and the page "Agent Workbench:
      agent images (reference)" updated.
- [ ] Activation is not an operation: enabling, disabling and the startup handler of the workbench image run no plan
      and write no journal.

### A persisted-format change

- [ ] Classify it (section 7.2 *File formats*): additive key, a change in place (before the first release), a version
      raise with the reading of the older version (after it), new file.
- [ ] After the first release, a version raise: write the reading of the older version on dictionaries, with an example
      on a fixture of the old shape that reads and writes back.
- [ ] A newer file: an example that an older reader leaves it read-only.
- [ ] Unknown keys survive a round trip at every level.
- [ ] Strategy records: `jsonType` and `jsonTypeVersion` (section 7.3 *Persisted strategies: types, not
      class names*).
- [ ] If the agent image reads or writes the file: the contract part and the code version (section 7.4 *The agent
      image: code version and image contract*).
- [ ] Journal lines and action records are versioned too: a line format change raises `GtLJournal class>>#lineFormat`,
      an action record its `typeVersion`; a newer record reads back unresolved.
- [ ] `PLAN.md` §3.3 *The files the images exchange* updated. A `DEC` entry for a version raise or a break.

### An agent-image change

- [ ] The change is in an agent-image package (`Gt4Llm-Host`, `Gt4Llm-Operations`, `Gt4Llm-Workbench-AgentImage`, and
      `Gt4Llm-Operations-Beacon` where the image has Beacon), or a
      workbench-package extension. The agent-image packages still need nothing of the other workbench packages, and Host
      and Operations name no class of gt4llm (`agentImagePackagesNeedNoOtherWorkbenchPackage`).
- [ ] A change of what agent images load: a real agent-image start under Take the workbench image's code and one under
      Keep its own code (section 7.5).
- [ ] Only APIs that GT v1.1.721 has.
- [ ] Raise `GtLAgentImageStartup class>>codeVersion` if the workbench image relies on the change. Note what older images do without
      it.
- [ ] New sources evaluated through the channel: a class-side `remote` method of the class that answers them, a
      literal selector, clean blocks, literals, classes looked up by name, failures as failed results.
- [ ] A new startup step: fatal or best effort decided, its trace and status lines, its place in the order of steps.
- [ ] Examples run `GtLAgentImageStartup` in process with `GtLFakeAgentImageEnvironment` and memory file systems.
- [ ] One live check on the release the task needs (`GtLWorkbenchLiveExamples class>>#release`: at least this image's,
      the latest when the change is about new agent images): load the export, start one session, Claude READY.
- [ ] The comments of the changed classes and the page "Agent Workbench: agent images (reference)" updated;
      `PLAN.md` §3 when a package, a file or the contract changes.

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
- [ ] `PLAN.md` §5 *Extension points* updated. A `DEC` entry when the point changes what clients may rely on.

### A new operation kind or action

- [ ] A planner (a `GtLWorkSessionPlanner` subclass, or a `GtLWorkbenchPlanner` subclass for the workbench target) that
      plans from facts and changes nothing; a value that can change before the run is a fact of the basis
      (`GtLWorkSessionFactSource`, `<gtLWorkSessionFact>`), and a kind planned from what it was asked with says so
      (`plansFromItsArguments`), so Plan again refuses it.
- [ ] Typed actions (`GtLAction` subclasses) with their `type`, declared parameters and defaults, and the host intent
      each needs (`hostIntent`); no `GtLBlockAction`, which is for examples only.
- [ ] Each action's check (`checkIn:`): satisfied with the outputs it would give, needed or impossible; its undo
      (`undoActionIn:`), decided before it performs, with a check of its own, so an undo cut while it ran runs again
      only when needed (`GtLWorkbenchOperationExamples>>#everyProductionUndoIsOfAListedClassWithACheckOfItsOwn`: add a new undo class to its list).
- [ ] Destructive or lossy steps say so, so the plan needs its confirmation, which the runner's one rule checks for every
      caller (a planner allows a plan without one only through `refusalWithoutConfirmationOf:`); the commit point is
      marked.
- [ ] A rule of the kind that is not a fact of its plan is a rule of the admission (`GtLOperationAdmission`), with a
      name, in its place in the order; the workbench's are `GtLWorkbench>>#admissionRules`. Code names a rule by its
      class-side constant, and a refusal made before the submit names its rule too (`GtLOperation>>#endRefused:by:journaled:`).
      A refusal ends one way, journaled, told to the subscribers and settled (`GtLOperation>>#endRefusalJournaled:`);
      never build a refused operation by hand.
- [ ] An operation plans its steps once, before its admission (`GtLOperation>>#prepareToSubmit`), and runs only
      through a submit; a planner that fails ends it failed before the admission, or refused when an unlocked rule refuses
      it first, and nothing of it is journaled. The path of a submit is in the comment of `GtLOperationAdmission`.
- [ ] A child operation that loses work runs only under the confirmation its parent's plan showed
      (`GtLWorkSession>>#submitChild:of:losingAtMost:`). A step says what it loses as `GtLLoss` values
      (`GtLPlanStep>>#beLosing:`): what, of which work session and which process; losses are compared by those, never by
      their text. A planner names the work session of every loss; `GtLLoss class>>#text:` is for the examples and the
      invariant checker only.
- [ ] The kind has a label, a description of two or three sentences that says what it does for a person, as its
      planner really plans it (`description:`), and a menu group (`menuGroup:`), which decides its menu; a header
      button only through `beHeaderAction`, for a kind a user asks for often in that state
      (`GtLWorkbenchRegistryExamples>>#everyKindSaysWhatItDoesInTwoOrThreeSentences`,
      `GtLWorkbenchRegistryExamples>>#everyKindOfAWorkSessionMenuIsInAGroupOfOneMenu`).
- [ ] An example on the fake host of each system (`GtLWorkbenchHostMatrixExamples` when the host gains an intent), the
      preview, Help, Plan and Steps views looked at, and a revert check of the example.
- [ ] A change of a rule of the core (`PLAN.md` §4) runs the invariant checker on new seeds
      (`GtLInvariantChecker`), with chaos and calm.
- [ ] The comments of the changed classes and the page "Agent Workbench: workbench, work sessions and operations
      (reference)" updated, the kind in its list of kinds; `PLAN.md` §2 or §4 when a concept or a rule changes.
- [ ] A target keeps the id its plan gave it: a new kind of target gets its id when its first plan is made, never
      later (DEC-86). A concern of the core with state of its own is an object of its own beside the operation, as
      its pending undo (`GtLPendingUndo`) and a step's progress (`GtLStepProgress`), and a journal's part is its
      reader or its rotation (`GtLJournalParser`, `GtLJournalRotation`), not the journal.

### A new agent kind or run mode

- [ ] **The rule:** a new agent is a subclass of `GtLCodingAgentKind` (or of `GtLAgentKind` for an agent that is not a
      command-line program), and a new way to run one a subclass of `GtLAgentRunMode`. No code outside them tests
      which agent runs (DEC-33, DEC-50). Only the agent's own API names it: its request edits (as `codex…`), its
      profiles, `toolName` for the tools. The form, the monitor, the run modes and the views ask the kind. A search
      of the export for the new kind's class name outside its own classes, its examples, the request edits and the
      profiles is empty.
- [ ] The agent kind says its configuration files and hooks, command lines, identity mode, where its data is, how
      activity is read (`entryReaderFor:`: gt4llm's entry reader with a `GtLSessionDecoder` subclass in gt4llm, or an
      existing one), trust, continuable conversations (a
      `GtLAgentConversationStore` subclass), its ACP client and adapter, its form sections (a `GtLAgentFieldElement`
      subclass) and its setup types (`setupTypeRoot`, `setupTypesSettingKey`, `defaultSetupTypes`, and the nouns its
      texts use for them, `setupTypeNoun`, `setupTypesNoun`, `setupRowLabel`: "sign-in type" for Codex, "Claude
      settings type" for Claude Code; the setups share `GtLAgentSetup`, and each type class is named by its form
      choice, also in `settings.json`). The comment of `GtLCodingAgentKind` lists the methods; `GtLCodexAgentKind` is
      the model. Agent-specific objects stay on their kind.
- [ ] Its own settings (a `GtLAgentSettings` subclass) and its own request edits, refused for another agent with the
      reason. What two agents share stays in `GtLAgentSettings`; share no more.
- [ ] Its setup types are offered by its setting; a new type of an existing agent (a Bedrock type for Codex, a client's
      Claude settings written for a session) is one more subclass of its root, with a `formLabel`, and the setting
      offers it. For Claude Code the folder it runs with is not a type: it is the setup's `claudeFolder` (JSON key `configDirectory`), chosen
      apart (DEC-57).
- [ ] The run mode says its capabilities, launch steps, liveness, stop and abandon, and resume line, the phrase the
      start choices use (`GtLAgentRunMode>>#runsInPhrase`) and what keeps it from starting on this host
      (`GtLAgentRunMode>>#refusalToStartIn:`, and at run time `GtLAgentRunMode>>#hostRefusalToStartIn:`). A change to it and back keeps one conversation
      (`GtLWorkbenchRunModeExamples>>#aTerminalWorkSessionContinuesItsConversationThroughAcpAndBack`).
      `everyRunModeImplementsTheEndProtocol` passes.
- [ ] Testable without the real agent: a script kind like `GtLScriptAgentKind`, the fake processes, a fake
      channel. No real agent on CI.
- [ ] Secrets by name only. The agent's HOME from the user database (the host's `account`).
- [ ] The host seam: commands through `GtLHost`, its services and its shell dialect, not hard-coded POSIX; programs
      through `GtLHost>>#programNamed:usually:`. An effect a
      host has not built is an intent with a capability, refused with the host's text (`refusalFor:`), and its
      launch checks the agent's slug and trust key through the host's `agents`.
- [ ] Persisted with a `jsonType` in its role. A form choice with `formLabel`.
- [ ] One tiny live check with the real agent, the way of section 6 (*Working on the second agent*), then a line in
      `PLAN.md` §6 *Known constraints and upstream facts* with its version.
- [ ] The comments of the kind and its run mode, `PLAN.md` §2 and §5, the Lepiter page "Agent Workbench: agents
      (reference)", and a `DEC` entry.

## 12. Before you finish

- [ ] The full run (every example but the live ones) is green, alone on a quiet image, compared with the baseline. Wall time
      noted.
- [ ] Every change of behaviour has an example that failed without it (revert-checked).
- [ ] Changed examples are listed with the reason.
- [ ] Changed UI rendered as GT hosts it, PNGs looked at.
- [ ] A change of a view, a fixture or an object with views: the view check (`tools/viewcheck.st`, about a minute)
      answers 0 problems; before a release, with every view rendered on every object (`--var RENDER=all`) too
      (section 5, *Views*).
- [ ] A change of `requirements.ston` or of a `gtLRequirement:` pragma: `tools/requirements-check.st` answers the
      entries, no problem and 0 unknown ids.
- [ ] Live checks, if any, cleaned up: processes stopped, throw-away sessions and folders deleted, PIDs recorded.
- [ ] Compatibility checked (section 7.1 *Ask these questions for every change*). Versions raised where needed.
- [ ] Class comments of new and changed classes state the intent.
- [ ] `PLAN.md` describes the new reality, names checked against the code, placeholders of finished work removed, open
      points updated.
- [ ] The documentation pages and the skill page say what the code does (section 3.2 *The documentation pages*): the
      Lepiter pages edited with the Lepiter tools in a development image, their snippets rerun in order on a memory
      workbench, each scripting snippet doing what its example checks, the skill page's title equal to the default of
      `workbenchAgentSkillPages`, its rules at the top, every page in its layout of headings and sections.
- [ ] Important decisions are in `DECISIONS.md`. Minor fixes are not.
- [ ] No client name and no secret value anywhere in what you wrote. A search for both is empty.
- [ ] An export of the packages exists in your work folder, with a diff against the previous one.
- [ ] Your report says what was done, how it was checked, and what is not done.

## 13. Requirements (optional)

This section, the package `Gt4Llm-Workbench-Requirements`, the data file [`requirements.ston`](requirements.ston) and
its row in `PLAN.md` §3.1 are one optional layer. Nothing else in these documents or in the other workbench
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
  - `rule-<n>`: rules 1 to 27 of `PLAN.md` §4 *Rules and invariants*.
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
  only by a live example is never proven, because the full run leaves out the `<noTest>` examples.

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

**Removing it.** Unload the package, delete `requirements.ston`, this section and its row in `PLAN.md` §3.1, drop the
package from `BaselineOfGt4LlmWorkbench>>#baseline:` (its group
`default`); the tools and `GtLWorkbenchPackages` read the baseline, so they follow. The tags may stay (they are inert) or be removed with a rewrite of the pragma `<gtLRequirement: …>`.
