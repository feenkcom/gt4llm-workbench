# gt4llm-workbench

The Agent Workbench is a [Glamorous Toolkit](https://gtoolkit.com) tool for working on several tasks in parallel, each
with its own GT image and its own coding agent (Claude Code or Codex), from one GT image that stays in control, the
workbench image. It creates, watches, stops, resumes and deletes these work sessions, and shows live what each agent does.

The workbench is off by default: loading it changes nothing until it is enabled in the image meant to be the workbench image.

## Requirements

- a Glamorous Toolkit whose gt4llm has `Gt4Llm-AgentSessions` and `Gt4Llm-AgentSessions-UI` (with `Gt4LlmCore` and
  `Gt4Llm-ACP`) with the shared chat the Chat shows: the workbench reads agent sessions through gt4llm's session reading
  layer, and its Chat is gt4llm's chat element on the chat its transcript grows, with the run's facts (DEC-94). What it
  uses of that chat is one list, `GtLWorkbenchActivation>>#sessionLayerProtocol`; its
  `GtLSessionChatElement>>#stopReachingTheEnd` marks the chat that reaches its end on the rows' real heights. Two
  classes of `Gt4Llm-Workbench` are subclasses of gt4llm's chat (`GtLWorkSessionChatRun`,
  `GtLWorkSessionLiveChatElement`), so that package cannot load without `Gt4Llm-AgentSessions-UI`; on a gt4llm whose
  chat lacks part of the list it loads, and its activation refuses, naming the release it needs
  (`GtLWorkbenchActivation class>>#requiredGtRelease`) and the first method missing. Agent images, which the workbench
  starts, may run older GT releases (from v1.1.721, `GtLReleaseImageSource class>>#oldestSupportedTag`). A new agent
  image downloads the GT release of the setting GT release of new agent images: by default the latest release on
  GitHub, or the workbench image's own; a request can take another or a fixed tag (DEC-96). By default
  they load the workbench image's code; one that keeps its own workbench code (the choice Keep its own code) needs code
  version 7 or above: the number of the image-side protocol of the agent-image packages
  (`GtLAgentImageStartup class>>#codeVersion`). GT loads
  gt4llm itself, and this repository's baseline names no GT or gt4llm baseline, so loading it never fetches GT's or
  gt4llm's code.
- a `Gt4LlmCore` (gt4llm) whose `GtLAbstractLepiterContentExporter` has `visitInReadingOrder:`: the text an agent reads
  from a page (`SKILL.md`, an instructions file) is then one Markdown document, one blank line between two snippets at
  any depth. With an older `Gt4LlmCore` the workbench loads, but the text of a page whose sections are nested gets
  extra blank lines at the end of each section, and the examples that compare a page's text fail.
- macOS or Linux, with Claude Code or Codex installed for the agents. Linux is checked on fakes only. On Linux a launch
  opens the terminal that `TERMINAL` names (one program, by its path or its name), else the first installed one of
  xdg-terminal-exec, x-terminal-emulator, kitty, ghostty, gnome-terminal, ptyxis, kgx, konsole, xfce4-terminal and
  xterm; its output goes to `logs/terminal.log` of the work session. The programs the workbench runs by name (ps, git,
  cp, du, curl and the others) run from their usual places when they are there, else from the folders of the image's
  `PATH`, then of the login shell's; /bin/sh, /usr/bin/env, lsof, ditto and osascript have fixed paths. On Windows the
  workbench refuses to enable, with the reason.
- Claude Code logs in with the Claude folder's login, or with `CLAUDE_CODE_OAUTH_TOKEN` when the workbench image's
  environment has it, not empty: the None setup passes it to the agent by name, so the records name the variable and
  never hold its value, and then offers no login into the Claude folder.

## Loading

Load it into a GT whose gt4llm meets the requirements above, `Gt4LlmCore` with
`GtLAbstractLepiterContentExporter>>#visitInReadingOrder:` and the shared chat of
`GtLWorkbenchActivation>>#sessionLayerProtocol` included: the baseline names no gt4llm baseline, so it cannot load that
code for you.

From GitHub:

```smalltalk
Metacello new
	repository: 'github://feenkcom/gt4llm-workbench:main/src';
	baseline: 'Gt4LlmWorkbench';
	load
```

From a local clone (the path of the clone, followed by `/src`):

```smalltalk
Metacello new
	repository: 'gitlocal:///path/to/gt4llm-workbench/src';
	baseline: 'Gt4LlmWorkbench';
	load
```

### Groups

The group `Core` is every package a workbench image runs: `Gt4Llm-Host`, `Gt4Llm-Operations`,
`Gt4Llm-Operations-Beacon`, `Gt4Llm-Operations-Images`, `Gt4Llm-Workbench-AgentImage` and `Gt4Llm-Workbench`;
`load: 'Core'` loads them. The examples of each package, with the fakes and fixtures they use, are in its examples
package, named after it (`Gt4Llm-Host-Examples`, `Gt4Llm-Operations-Examples`, …, `Gt4Llm-Workbench-Examples`,
`Gt4Llm-Workbench-Requirements-Examples`): the group `Examples`. The last one requires the optional
`Gt4Llm-Workbench-Requirements`, so loading the group `Examples` loads that package too. `Core` loads no example; the workbench's examples use
the fixtures of gt4llm's `Gt4Llm-AgentSessions-Examples`. The group `ExampleClient` holds
`Gt4Llm-Workbench-ExampleClient`, the package of the example client's startup step and writer of the agent
configuration. The group `default` adds the optional `Gt4Llm-Workbench-Requirements`, `ExampleClient` and `Examples`.

### What an agent image loads

An agent image loads the agent-image packages `Gt4Llm-Host`, `Gt4Llm-Operations` and `Gt4Llm-Workbench-AgentImage`, plus
`Gt4Llm-Operations-Beacon` when the image has GT's Beacon, plus the client packages its work session names or its
startup steps come from. It never loads `Gt4Llm-Workbench`: the workbench image renders the agent configuration into
`agent-configuration.json` in the session folder, and the agent image writes the agent folder from that file with the
agent-image packages alone. A client's image-side strategy, such as a startup step, belongs in a package of its own:
one in a workbench package that agent images do not load, such as `Gt4Llm-Workbench`, is a problem of the work
session's spec. The workbench image exports these packages for it.

### The baseline and new versions

The workbench reads the names of its packages from the baseline, so a workbench image has the baseline too: a Tonel export of the workbench (`doc/tools/export.st`) holds it,
and in an image that has the packages without it the workbench refuses to activate and says to load it.

After loading a new version into a workbench image that runs work sessions, restart that image: the objects the running
image holds keep their old slots after a load. A Metacello load never removes a package that leaves the baseline; a
Tonel load with one `MCMultiPackageLoader` that holds an empty snapshot (`MCSnapshot empty`) of that package does. After
a Tonel load over loaded packages, drop the pragmas of the classes it made obsolete from
`Pragma pragmaCache`, as the build script does, or lists collected from pragmas (the file formats, the cards) hold the
old methods too. A first load, or a load into an image whose workbench is disabled, also
one where it was enabled before, needs nothing more: enabling it reads its settings and work sessions again from disk.
A Tonel load also leaves in `Undeclared` the names of the classes a version removed when nothing refers to them any
more; remove only those, after checking that no method refers to them (`SystemNavigation default allReferencesTo:`).

## The Chat

The Chat of a work session is gt4llm's chat of its transcript, the one the stored-session viewer shows, with what the
run adds (DEC-94):
- a header with the number of turns and tool calls, a Last turn button and, when a rewind or a retry left turns, a
  Left branches toggle; a retried answer is behind it;
- the turns are named "You", "You (while the agent worked)", and the agent by its kind ("Claude Code", "Codex"),
  where the Chat said "Agent";
- the layout is the viewer's: the agent's cards are on the left, at most 900 px wide, and the prompts are aligned to
  the right, so that in a wide pane the turns alternate between the two edges;
- a turn's caption gives the date to the minute, the duration and the output tokens, as gt4llm counts them, and
  "working…" or "waiting for your permission" while the agent works on it;
- the work of a turn is a line of badges with its latest step, the step's tool in a badge before its input; open, its
  first 100 steps, then Show all, which adds the other steps after them in the same rows, in their order, with the
  reader's place kept; a tool call's row shows the command of a Bash call (its description is in the call's own view) and the main argument of an
  MCP call; a call that started sub-agents has one Sub-agent button, which opens the sub-agent of an Agent or Task call and,
  for a Workflow call, the call's list of its agents (Sub-agents: 2); while the call runs, the button says how many
  sub-agents were found so far (Sub-agents: 2 so far) or that it runs (a background Agent call runs until its
  notification), and "file gone" only for a call that ended; the call's Sub-agents view names each sub-agent on one
  line, the first line of its title cut after 100 characters, else the call's task; a call of an MCP server the run did not give the
  agent is flagged, and a call of the agent image has an In the image button, at the right end of the row, the status just after the
  input; the parts of a row keep their natural
  width while the row has room; in a narrow pane the input shrinks first, down to a few characters, then the tool's
  name and the flags, the widest first, each ending with an ellipsis; a latest step that wraps to a line of its own
  has no dot before it;
- what the agent said before its calls, local and bash-mode commands, compactions, interrupted and rejected calls
  are shown;
- the Chat opens at its end; when content arrives while the end is in view, it shows the end again, as the ACP chat
  does, on the rows' real heights; a user who scrolled up, dragged the scrollbar or opened a section stays where they
  are; Last turn, a
  prompt sent from the composer and a resize that keeps the end in view show the end again;
- a turn that did not end says so ("did not end"), and a turn with an answer never says "no answer";
- a Chat asked for after the transcript was read in part is made in the background, never in the monitor's tick:
  until it is made, the Chat says that the file is read for it;
- the chat keeps of a pasted image or document its type, its media type and its size, not its data;
- the diagnostic tab of the Chat's run, which says what the run adds to the chat, is named "Chat run" (it was "Chat
  model").

The Condensed toggle shows the condensed chat: a bar per prompt and per answer, on the same turns as the Chat. The line
under each bar is the Chat's caption, part for part (one rule: the agent's name, the time, the duration, the output
tokens, interrupted, did not end, working…; "You (while the agent worked)" for a prompt typed while the agent worked),
then what only the condensed chat says, as it shows no text: the characters, the work, and what the Chat says in the
place of the answer (DEC-95).

### The other views of a conversation

The Timeline, the Last answer, the cards, the summaries, the status badge and the workbench MCP tools read the turns of
the Chat too:

- the last answer is everything the agent ended its latest ended turn with, its several answer messages together; an
  answer a retry left is not the last answer; while the transcript does not have the final message yet, the answer a
  Stop hook carried is the last answer, and the Chat says of the turn that it was answered and that the answer is not
  in the transcript yet;
- a turn a background task started (its notification, without a prompt) is a turn of its own in the Timeline, the
  Chat and the condensed chat; so is a local or bash-mode command, which never ends the agent's turn: the Stop hook
  after it does;
- a prompt cancelled in an ACP session is an interrupted turn in every view, although its transcript does not say so:
  the Chat, the condensed chat and the now text of the summaries and of the rows say interrupted ("no answer: the turn
  was interrupted (prompt: …)"),
  and the turn is not the last answer; a cancel seen while the chat is not made is kept until it is;
- while the agent works on a turn a background task started, the now text says "a background task finished";
- the Timeline draws a call that failed, or that the user rejected or interrupted, as a failed call, and a turn a
  background task started in a colour of its own;
- the Subagents card and the Timeline name a sub-agent by the description of its call, else by the first line of its
  prompt; they count one sub-agent for an Agent or Task call and each agent of a Workflow call, named by its title,
  else by the call's task, as the call's Sub-agents view names it; while a Workflow call runs, they count the agents
  of the runs that started after it whose files are there;
- the row, the cards, the Overview and the Timeline count and name sub-agents from the files the monitor read last:
  the monitor reads them again, outside the chat's lock, when the folders that hold them changed, so a refresh reads
  no file; a chat made again of a stored session (the viewer's Refresh) reads them again if they changed;
- a tool call opened from the Chat, the Timeline or a card is the chat's call, with the In the agent image view for a
  call of the agent image's MCP server; in the Chat such a call has an In the image button, which opens the call as the
  agent image ran it, also for a call that a rewind or a retry left (shown with Left branches);
- the Conversations view finds the last answer of an earlier conversation once, while its chat is there, and does not
  read its file again for it until more of the file is read.

## The documentation pages

The user documentation, and the workbench agent's skill page, are the Lepiter database "Agent Workbench" in
`lepiter/`. After loading, register it once in a Playground, as for other repositories:

```smalltalk
BaselineOfGt4LlmWorkbench loadLepiter
```

It does nothing when the database is there already, and its answer says what it found. The same is
`GtLWorkbenchLepiterRegistration current register`. Then open the page
"Agent Workbench: architecture" with Spotter, or inspect

```smalltalk
LeDatabasesRegistry defaultLogicalDatabase pageNamed: 'Agent Workbench: architecture'
```

## Enabling the workbench

In the image meant to be the workbench image, once:

```smalltalk
GtLWorkbenchActivation enable
```

The Work sessions card then appears in GT's Start section, and New session… opens the form.

The workbench keeps its work sessions in a folder, `~/gt/workbench` by default. To use another one, enable it there,
from the Workbench folder… dropdown beside the toggle in the Coder of `GtLWorkbenchActivation`, or in a Playground:

```smalltalk
GtLWorkbenchActivation enableIn: '/path/to/workbench'
```

The folder is made when missing, and an existing workbench there is read with its work sessions. Start from a new,
empty folder: a `~/gt/workbench` of an earlier version is not converted. Where its `settings.json` is newer than this
workbench reads, the workbench says "choose a new root folder" and refuses New session and every change of a setting
or a category there, while Stop and Delete still work, so that its work sessions can be stopped and cleared up. The
choice is saved
with the image; `GtLWorkbenchActivation root` answers the folder in use. Choosing another folder later switches: the
workbench is disabled on the current folder and enabled on the new one. The current folder keeps its work sessions
and their files; only its `lease.lock` is removed (a disk measurement started before may still finish writing its
files). The switch is refused while work sessions or operations of the current folder run; a switch that fails on the
new folder goes back to the current one. When the environment variable `GTL_WORKBENCH_ROOT` is set at an image start,
it names the folder for that start; it is checked like a typed folder, and when refused the chosen folder (or the
default) is used and the Folder row of the Enablement view and the dropdown say why. A workbench on another folder than `~/gt/workbench` has its
workbench agent folder beside it (`Claude-workbench-<folder name>`), unless the setting `workbenchAgentFolder` names one.

## For developers

`doc/` has the plan of the current application (`PLAN.md`), the decisions (`DECISIONS.md`), how to work on it
(`HOW-TO-WORK.md`), what was asked for (`PROMPT.md`), the requirements (`requirements.ston`) and the scripts that run
the examples, export the code and build a workbench image (`tools/`).

There is no CI job for this repository yet: run the examples with `doc/tools/runall.st`. Replace `{{OUT}}` in it with
the absolute path of a file in an existing folder (or pass it as `--var OUT=/absolute/path/runall.txt` to a tool that
substitutes `{{...}}`). It answers at once and runs in the background, about 7 minutes (434 s for the 2064 examples); the result is in that file:
the total and the failures, and `<file>.progress` names the example that runs. `doc/tools/export.st` takes
`--var DIR=<new absolute folder>` and, optionally, `--var EXTRA=<more package names>`.

## License

MIT, see [LICENSE](LICENSE).
