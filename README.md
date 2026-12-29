# gt4llm-workbench

The Agent Workbench is a [Glamorous Toolkit](https://gtoolkit.com) tool for working on several tasks in parallel, each
with its own GT image and its own coding agent (Claude Code or Codex), from one GT image that stays in control, the
workbench image. It creates, watches, stops, resumes and deletes these work sessions, and shows live what each agent does.

The workbench is off by default: loading it changes nothing until it is enabled in the image meant to be the workbench image.

## Requirements

- a Glamorous Toolkit whose gt4llm has `Gt4Llm-AgentSessions` (with `Gt4LlmCore` and `Gt4Llm-ACP`): the workbench reads
  agent sessions through gt4llm's session reading layer. On an older GT the workbench loads, and its activation refuses
  and names the release it needs (`GtLWorkbenchActivation class>>#requiredGtRelease`). Agent images, which the workbench starts, may run older GT releases (from v1.1.721). By default
  they load the workbench image's code; one that keeps its own workbench code (the choice Keep its own code) needs code
  version 7 or above: the number of the image-side protocol of the agent-image packages
  (`GtLAgentImageStartup class>>#codeVersion`). GT loads
  gt4llm itself, and this repository's baseline names no GT or gt4llm baseline, so loading it never fetches GT's or
  gt4llm's code.
- macOS or Linux, with Claude Code or Codex installed for the agents. Linux is checked on fakes only, and on Linux a
  profile names its terminal. On Windows the workbench refuses to enable, with the reason.

## Loading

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
