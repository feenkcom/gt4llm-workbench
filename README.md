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

From a local clone (the path of the clone, followed by `/src`; Iceberg names the repository after the clone's
folder, which is harmless):

```smalltalk
Metacello new
	repository: 'gitlocal:///path/to/gt4llm-workbench/src';
	baseline: 'Gt4LlmWorkbench';
	load
```

The group `default` loads the packages `Gt4Llm-Workbench-Session`, `Gt4Llm-Workbench` and the optional
`Gt4Llm-Workbench-Requirements`; `load: 'Core'` loads the first two only. The baseline loads its packages atomically,
in one load, so loading it again into a running image moves classes between the packages without losing their
instances.

## The documentation pages

The user documentation and the skill page of the manager agent are the Lepiter database "Agent Workbench" in
`lepiter/`. Register it once in the image:

```smalltalk
GtLWorkbenchLepiterRegistration current register
```

Evaluate it after the load, on its own, in a Playground: the class comes with the package `Gt4Llm-Workbench`, so it works in every
image that has the workbench, also one built from a Tonel export without the baseline. It adds `lepiter/` of the clone
that Iceberg holds the workbench package in to the image's Lepiter databases, and does nothing when the image has that
database already (by its uuid or name, from wherever it was loaded). Its outcome, and its Facts view, say what it did
and which database it found. Start with the page "Agent Workbench: architecture": find it with Spotter by its
title, or inspect

```smalltalk
LeDatabasesRegistry defaultLogicalDatabase pageNamed: 'Agent Workbench: architecture'
```

## Enabling the workbench

In the image meant to be the manager, once:

```smalltalk
GtLWorkbenchActivation enable
```

The Work sessions card then appears in GT's Start section, and New session opens the form.

## For developers

`doc/` has the plan of the current application (`PLAN.md`), the decisions (`DECISIONS.md`), how to work on it
(`HOW-TO-WORK.md`), what was asked for (`PROMPT.md`), the requirements (`requirements.ston`) and the scripts that run
the examples, export the code and build a manager image (`tools/`).

There is no CI job for this repository yet: run the examples with `doc/tools/runall.st`. Replace `{{OUT}}` in it with
the absolute path of a file in an existing folder (or pass it as `--var OUT=/absolute/path/runall.txt` to a tool that
substitutes `{{...}}`). It answers at once and runs in the background, about 4 minutes; the result is in that file:
the total and the failures, and `<file>.progress` names the example that runs.

## License

MIT, see [LICENSE](LICENSE).
