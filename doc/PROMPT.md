# Agent Workbench: the prompt

A high-level prompt, drawn from the user's instructions across the development, that would recreate a similar
application. It gives the direction, the main decisions and the qualities the user insisted on. The details are in
`PLAN.md`, the reasons in `DECISIONS.md`, and how to work on the workbench in `HOW-TO-WORK.md`.

---

## The goal

Build, in Glamorous Toolkit, an **Agent Workbench**: a tool that lets one person work on several tasks in parallel,
each task in its own **work session** made of its own GT image and its own coding agent connected to that image. One
**manager image** creates, starts, stops, resumes and deletes the work sessions, and shows live what each one does. The
user gets a task, starts a session for it, and stays in control of every session at every moment.

## What the workbench must do

- **Create a work session** in one step:
  - an agent folder, prepared with instructions, skills, settings and MCP configuration;
  - a GT image, from a choice of sources: a fresh download of a GT release, a new local build as GT's own install
    script does, a copy of an installation, or an existing installation used in place;
  - the image started with its MCP server and a control channel on known ports, then the agent started on that MCP
    server.
  Show live feedback of every step. Make each source and each step a strategy, and let profiles pre-fill a set of
  choices that the user can still change.
- **Run the agent in more than one way.** Claude Code or Codex, each in a terminal window or through ACP inside the
  session image's own GT tab. The agent and where it runs are two choices of one API, and profiles combine them with
  an image source (a GT release or a local build, with Claude Code or Codex, in a terminal or through ACP). The
  session image may have a GT window, no window yet (open one later), or none at all.
- **Show the sessions** in a list with their state, current work, context use, agents and tool calls, all updated
  live. Open a session to see its chat, with Markdown, collapsible tool calls and a composer to answer, its overview,
  timeline and cards. Inspect any of it down to the objects, including the tool call the image's MCP server ran.
- **Manage the lifecycle.** Start, stop, kill, resume and delete sessions. Continue a conversation, including one whose
  folders are gone but which the agent's own store still keeps. The form says where it searches: for Claude Code the
  one Claude folder the session runs with, no other. Recover from crashed, stuck or unresponsive images.
- **No code moves between images.** Each image has its own repositories, and commits and pushes from them. The
  workbench keeps each image's own changes across its stops and updates. Sending the manager's changes to session images
  and gathering theirs back is not needed for now; its design is archived outside this repository.
- **Configure each agent explicitly, with its own interface.** Each agent has its own settings object, sharing little
  with the other: for Claude Code model, context size, effort, ultracode, permission mode and language (English by
  default); for Codex model, reasoning effort, approvals, sandbox and web search. How an agent runs is a strategy.
  Claude Code runs with one explicit Claude folder: `~/.claude` by default, or another the user keeps for another
  setup (`~/.claude-bedrock`, `~/.claude-custom`, …), whose own settings decide the provider; a workbench setting gives
  the default folder. Apart from the folder, the workbench may write Claude settings into the session's agent folder:
  none by default, or the Bedrock settings, with room for other such settings later. Which of them a workbench offers
  is a setting: plain GT users never see Bedrock or that choice at all, and a workbench that offers only Bedrock shows no Log in…: Bedrock signs in through AWS.
  Codex has its own login in a Codex home, or leaves the model to that home's configuration; it has no Bedrock type
  yet. Every choice has a default, so a session starts without filling anything in.
- **Model the MCP servers as objects.** Each session image serves its own MCP server, and another can be started
  later. A run uses one image server plus the other servers the user selects, and the set is extensible.
- **Give the manager image its own agent**, in a fixed folder, with MCP tools to control the workbench and a skill,
  written from a Lepiter page, that teaches it how. Other agents of the manager image may read that page too, but
  using workbench sessions as sub-agents is for when the user explicitly asks for it.
- **Make everything scriptable.** What the New session form does, a script does with the same request object, in
  clear, object-oriented scripts: create a request, configure each part, validate, preview, create, send prompts, wait,
  stop and delete. Another UI, such as a client's, can be built on that API for just the parts it needs; an example of
  one is kept outside the loaded code.
- **Ship inside GT without being active.** A setting enables the workbench. When it is off there is no Start card, no
  startup work, no files and no processes. A utility switches it and refreshes the open worlds.

## The main decisions

- The state lives in files, in one folder per work session. The manager image is never saved.
- The control channel is PharoLink. The agent reaches its image through the image's MCP server.
- Name session folders by time (`session-<date>-<time>-<4 chars>`), not by title, with an option to give the folder name.
- Give MCP and control ports separate ranges. A session keeps its ports until it is deleted, and a new session avoids
  every port another session holds.
- Persisted JSON never names a class. Every file has its own format version and migration steps, keeps keys it does
  not know, and stays readable by older and newer code.
- How the workbench code reaches a session image is a choice: none, push the manager's code, or push only when the
  image's code is older. Who writes the agent folder is a choice too: the manager or the session image. A newer session
  image is never downgraded.
- Session instructions come from a Lepiter page that the user edits and links from.
- Do not hard-code the agent. The agent kind and the launch mode are seams: Claude Code and Codex are built on them,
  and another agent is one more kind. Develop a new agent with the agent you work with, and use the new agent only for
  the few live checks that prove what fakes cannot.
- Support a client's own setup through generic extension points: its own image sources, Claude settings written for
  a session, Codex sign-in types, MCP servers,
  agent folder writers, startup steps, profiles and UI. Do not copy its mechanisms into the workbench, and change the
  client's side only when the framework cannot be extended well.

## The user interface

- A card in GT's Start section, beside the Chat card: the sessions and New session, with no prompt field.
- A workbench tool with a narrow Sessions list, where several sessions can be opened side by side. Sessions are grouped
  into categories that can be dragged into, added and collapsed.
- A work session tool with a header like GT's coders: a colour bar, the title, a status badge in reserved colours, the
  context in percent, a Lifecycle menu and an Actions menu. Actions that cannot run now are disabled with a very short
  reason. Actions with steps show their plan, as refactorings do (their menu items end with "…"), and the plan can be
  inspected or run.
- A New session dropdown that is large, resizable and pinnable. Choosing an existing conversation to continue is easy
  to find. The creation plan can be inspected before it runs.

## Qualities the user insisted on

- **Moldable development.** A rich object model in which every concept is an object with views and actions that help
  the user understand and navigate the domain. Readable code, small methods, class comments that state the intent.
- **Examples at the user's level**, and scripter examples for the UI. Everything testable in isolation: there is no
  Claude on CI and no room for many images.
- **Reliability over speed.** The tool and its plan should be "as good and reliable as possible". Probe resilience
  against crashes and stuck images.
- **The user is always in control** and sees what happens, live.
- **Backwards compatibility** of files and images, as the workbench evolves inside GT.

## Never

- Never save the manager image, and never change global settings.
- Never synchronise code automatically.
- Never write secrets into files, traces or journals.
- Never name a private client in the repository, the plan or the documents.

## Scope of the first release

macOS, Terminal.app, Claude Code (Terminal and ACP), GT releases from GitHub and local builds. Windows and other agents
come later: keep the seams (platform, agent kind) in place. Codex (Terminal and ACP) came later, on the agent kind.
The workbench then moved to a public repository of its own, gt4llm-workbench (code, documents
and Lepiter pages), apart from gt4llm, where it started: it may depend on gt4llm's ACP, never the other way round, and
what is more generic than the workbench moves to gt4llm later. Still to come: a list of Claude folders to search or
choose from (today one folder), and Codex aligned with Claude Code's explicit folder.

Also deliver: a plan of the current application, a decisions file, a how-to-work file, documentation pages in Lepiter
(architecture, scripting, the detailed parts) in a database of their own (`lepiter/` of the repository),
and a skill page that teaches an agent in the manager image to use the workbench, only when the user explicitly asks.
Class comments are short and say the intent, not only what the code does.

## How we worked

- **Plan refinement by implementations.** At the start, the plan was implemented independently twice in image copies,
  each implementation reviewed, the plans compared and refined, implemented again and reviewed, before the user got
  the final plan and its open decisions.
- **Chunks with independent reviews.** Each larger change was split into chunks. Each chunk had one implementer, then
  two independent deep reviews (correctness; design, clean code and examples), a fix pass and a re-review, the full
  example run and an export. Every larger change ended with deep reviews of all its work and an update of the plan.
  Changes of what the user sees got deep planning and deep reviews of the code and of the documentation alike, and
  then went into the code and the Lepiter pages the user's own image uses.
- **Handoffs for a client.** What a client adds on its own extension points (such as its own way of running sessions) is
  prepared as a handoff for an agent in the client's image. That agent first checks every hypothesis against both
  images, since both change in the meantime.
- **Live checks.** Tiny real runs (one session, a one-word answer from the agent) on throw-away roots confirmed what
  fakes cannot. The user then tried each result in a newly built manager image and reported what failed.
