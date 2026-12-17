# gt4llm-workbench

The Agent Workbench is a [Glamorous Toolkit](https://gtoolkit.com) tool for working on several tasks in parallel, each
with its own GT image and its own coding agent (Claude Code or Codex), from one GT image that stays in control, the
manager image. It creates, watches, stops, resumes and deletes these work sessions, and shows live what each agent does.

The workbench is off by default: loading it changes nothing until it is enabled in the image meant to be the manager.

## Requirements

- GT v1.1.722 or newer (with gt4llm v0.7.386 or newer, `Gt4LlmCore` and `Gt4Llm-ACP`): some examples use gt4llm
  messages that older releases lack. Session images, which the workbench starts, may be older releases. GT loads
  gt4llm itself, and this repository's baseline names no GT or gt4llm baseline, so loading it never fetches GT's or
  gt4llm's code.
- macOS, with Claude Code or Codex installed for the agents.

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

The group `default` loads the packages `Gt4Llm-Workbench-Session`, `Gt4Llm-Workbench` and the optional
`Gt4Llm-Workbench-Requirements`; `load: 'Core'` loads the first two only.

After loading a new version into a manager image that runs work sessions, restart that image: the objects the running
image holds keep their old slots after a load. A first load, or a load into an image whose workbench is disabled, also
one where it was enabled before, needs nothing more: enabling it reads its settings and work sessions again from disk.

## The documentation pages

The user documentation, and the manager agent's skill page, are the Lepiter database "Agent Workbench" in
`lepiter/`. After loading, register it once in a Playground, as for other repositories:

```smalltalk
BaselineOfGt4LlmWorkbench loadLepiter
```

It does nothing when the database is there already, and its answer says what it found. In an image without the
baseline (one built from a Tonel export) the same is `GtLWorkbenchLepiterRegistration current register`. Then open the page
"Agent Workbench: architecture" with Spotter, or inspect

```smalltalk
LeDatabasesRegistry defaultLogicalDatabase pageNamed: 'Agent Workbench: architecture'
```

## Enabling the workbench

In the image meant to be the manager, once:

```smalltalk
GtLWorkbenchActivation enable
```

The Work sessions card then appears in GT's Start section, and New session… opens the form.

## For developers

`doc/` has the plan of the current application (`PLAN.md`), the decisions (`DECISIONS.md`), how to work on it
(`HOW-TO-WORK.md`), what was asked for (`PROMPT.md`), the requirements (`requirements.ston`) and the scripts that run
the examples, export the code and build a manager image (`tools/`).

There is no CI job for this repository yet: run the examples with `doc/tools/runall.st`. Replace `{{OUT}}` in it with
the absolute path of a file in an existing folder (or pass it as `--var OUT=/absolute/path/runall.txt` to a tool that
substitutes `{{...}}`). It answers at once and runs in the background, about 4 minutes; the result is in that file:
the total and the failures, and `<file>.progress` names the example that runs. `doc/tools/export.st` takes
`--var DIR=<new absolute folder>` and, optionally, `--var EXTRA=<more package names>`.

## License

MIT, see [LICENSE](LICENSE).
