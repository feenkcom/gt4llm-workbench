"
I test how a Lepiter page becomes a skill of an agent folder ({{gtClass:GtLLepiterSkillPart}}), in a work session's folder and in the workbench agent's.

My examples cover:
- the SKILL.md a page renders: the frontmatter name made from the title and the description, the page's text, then its linked pages, each a file of the skill's folder or named as missing ({{gtMethod:GtLWorkbenchSkillPartExamples>>#partRendersTheSkillFileFromItsPage}});
- a page whose headings hold their sections as children gives one Markdown document, one blank line between two snippets at any depth ({{gtMethod:GtLWorkbenchSkillPartExamples>>#nestedSectionsWriteOneMarkdownDocument}});
- the files written into any agent folder as the workbench's, and the record that keeps the page's text for the agent image ({{gtMethod:GtLWorkbenchSkillPartExamples>>#partWritesItsSkillFolderIntoAnyAgentFolder}});
- a name or a description that the skill rules refuse, and a missing page, which writes nothing and gives a note ({{gtMethod:GtLWorkbenchSkillPartExamples>>#invalidSkillNameIsAProblem}});
- Refresh configuration, which writes the edits of a page and keeps a SKILL.md the user edited ({{gtMethod:GtLWorkbenchSkillPartExamples>>#refreshWritesThePagesEdits}});
- the workbench agent: it gets the workbench's skill page by default, keeps a skill the user edited, its rules say to use the workbench only when the user asks, and the setting workbenchAgentSkillPages reads back from settings.json ({{gtMethod:GtLWorkbenchSkillPartExamples>>#workbenchAgentFolderGetsTheWorkbenchSkillByDefault}}).

My Lepiter databases and workbenches are in memory ({{gtMethod:GtLWorkbenchSkillPartExamples>>#skillPageDatabase}}); Refresh runs against an agent image in process.

{{gtExample:GtLWorkbenchSkillPartExamples>>#partRendersTheSkillFileFromItsPage|codeExpanded=false|previewExpanded=true|previewHeight=250}}

{{gtExample:GtLWorkbenchSkillPartExamples>>#partWritesItsSkillFolderIntoAnyAgentFolder|codeExpanded=false|previewExpanded=true|previewHeight=180}}
"
Class {
	#name : 'GtLWorkbenchSkillPartExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Agent',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Agent'
}

{ #category : 'examples' }
GtLWorkbenchSkillPartExamples >> invalidSkillNameIsAProblem [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.15 a Lepiter skill part refuses a name Claude skills do not allow and a description longer than 1024 characters, with the reason; a page title without such letters needs a given name'>
	| aPart |
	aPart := (GtLLepiterSkillPart pageTitled: 'Workbench architecture')
			skillName: 'Workbench Skill'.
	self
		assert: aPart problems
		equals: {'the skill name ''Workbench Skill'' is not a skill name (1 to 64 lowercase letters, digits and single hyphens, not at either end): give the part a skillName'}.
	self assert: (GtLLepiterSkillPart pageTitled: '***') problems size equals: 1.
	aPart := (GtLLepiterSkillPart pageTitled: 'Workbench architecture')
			description: (String new: 1025 withAll: $a).
	self
		assert: (aPart problems first
				endsWith: 'has 1025 characters; a skill''s description has at most 1024').
	self
		assert: (GtLLepiterSkillPart pageTitled: 'Workbench architecture') problems isEmpty.
	^ aPart
]

{ #category : 'examples' }
GtLWorkbenchSkillPartExamples >> missingPageWritesNothingAndGivesANote [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.15 a Lepiter skill part whose page is not in the database writes nothing; the New session form tells it as a note, not as a problem, so Create is not refused'>
	| aWorkbench aRequest aPart aWorkSession |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	aPart := GtLLepiterSkillPart pageTitled: 'No such page'.
	aRequest addConfigurationPart: aPart.
	self
		assert: aRequest validate isEmpty
		description: [ aRequest validate printString ].
	self
		assert: (aRequest notes
				includes: 'the Lepiter page ''No such page'' is not in the Lepiter database: the skill no-such-page is not written').
	self
		assert: ((aPart resolvedIn: aWorkbench lepiterDatabase) writeTo: nil for: nil) isNil.
	aWorkSession := (aWorkbench create: aRequest) workSession.
	self
		assert: (aWorkSession agentFolder directory / '.claude' / 'skills') exists not.
	^ aRequest
]

{ #category : 'examples' }
GtLWorkbenchSkillPartExamples >> nestedSectionsWriteOneMarkdownDocument [
	"A page whose headings hold their sections as children, a sub-heading nested under its heading, gives SKILL.md the snippets in reading order, one blank line between two of them at any depth, as a Markdown document that a reader of the file cannot tell from one written flat."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.15 a Lepiter skill part renders its page as a Claude Code SKILL.md: the frontmatter name (made from the page title) and description, the page''s text, then the pages it links to, each a file of the skill''s folder or named as missing'>
	| aDatabase aPage aRules aWaiting aPart |
	aDatabase := LeDatabase new.
	aPage := LePage named: 'Workbench recipes'.
	aPage addSnippet: (LeTextSnippet string: 'This page teaches the workbench.').
	aRules := aPage addSnippet: (LeTextSnippet string: '# Rules').
	aRules addSnippet: (LeTextSnippet string: 'Ask before deleting.').
	aRules
		addSnippet: (LeTextSnippet
				string: (String lf join: #('Two more:' '- stop first' '- keep the folder'))).
	aWaiting := aRules addSnippet: (LeTextSnippet string: '## Waiting').
	aWaiting
		addSnippet: (LePharoSnippet code: 'aWorkSession waitUntilState: #running within: 1 minute').
	aWaiting
		addSnippet: (LeTextSnippet string: 'The wait answers the work session.').
	(aPage addSnippet: (LeTextSnippet string: '# More'))
		addSnippet: (LeTextSnippet string: 'Ask the user.').
	aDatabase addPage: aPage.
	aPart := (GtLLepiterSkillPart pageTitled: 'Workbench recipes')
			resolvedIn: aDatabase.
	self
		assert: aPart skillFileText
		equals: (String lf
				join: #('---' 'name: workbench-recipes' '---' '' 'This page teaches the workbench.' '' '# Rules' '' 'Ask before deleting.' '' 'Two more:' '- stop first' '- keep the folder' '' '## Waiting' '' '```pharo' 'aWorkSession waitUntilState: #running within: 1 minute' '```' '' 'The wait answers the work session.' '' '# More' '' 'Ask the user.' '')).
	^ aPart
]

{ #category : 'examples' }
GtLWorkbenchSkillPartExamples >> partRecordKeepsThePageTextForTheAgentImage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.15 a resolved Lepiter skill part''s record holds the page''s text and its linked pages, so an agent image that writes the agent folder from session.json writes the same skill without the workbench image''s Lepiter database'>
	| aPart aRecord aRead |
	aPart := self partRendersTheSkillFileFromItsPage.
	aRecord := aPart asSpecDictionary.
	self assert: (aRecord at: 'type') equals: 'lepiterSkill'.
	self assert: (aRecord includesKey: 'name') not.
	aRead := GtLAgentConfigurationPart
			fromSpecDictionary: (NeoJSONReader fromString: (NeoJSONWriter toString: aRecord)).
	self assert: aRead class equals: GtLLepiterSkillPart.
	self assert: aRead skillFileText equals: aPart skillFileText.
	self assert: aRead linkedPages equals: aPart linkedPages.
	^ aRead
]

{ #category : 'examples' }
GtLWorkbenchSkillPartExamples >> partRendersTheSkillFileFromItsPage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.15 a Lepiter skill part renders its page as a Claude Code SKILL.md: the frontmatter name (made from the page title) and description, the page''s text, then the pages it links to, each a file of the skill''s folder or named as missing'>
	| aPart |
	aPart := (GtLLepiterSkillPart
			pageTitled: GtLWorkbenchSettings defaultWorkbenchAgentSkillPageTitle
			description: 'Controls the workbench: use it only when "asked".')
			resolvedIn: self skillPageDatabase.
	self
		assert: aPart skillName
		equals: 'agent-workbench-controlling-work-sessions-skill'.
	self
		assert: aPart skillFileText
		equals: '---
name: agent-workbench-controlling-work-sessions-skill
description: "Controls the workbench: use it only when \"asked\"."
---

# Control work sessions with the workbench MCP tools

Launch with `launchWorkSession`, then wait with `waitUntilWorkSession`. See [[Workbench architecture]] and [[Workbench scripts]].

# Lepiter pages

The skill names Lepiter pages as [[Page title]]. Their text is in the files of this skill''s folder:

- [Workbench architecture](workbench-architecture.md)
- Workbench scripts: not in the Lepiter database when the skill was written
' withUnixLineEndings.
	self
		assert: aPart linkedPages associations asArray
		equals: {'Workbench architecture' -> 'One workbench image, one GT image per work session.'}.
	self assert: (aPart linkedFileNameOf: 'Skill') equals: 'skill-page.md'.
	^ aPart
]

{ #category : 'examples' }
GtLWorkbenchSkillPartExamples >> partWritesItsSkillFolderIntoAnyAgentFolder [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.15 a Lepiter skill part writes .claude/skills/<name>/SKILL.md and one file per linked page into any agent folder, as files the workbench owns'>
	| aPart aFolder aSkill |
	aPart := self partRendersTheSkillFileFromItsPage.
	aFolder := GtLAgentFolder
			directory: (FileSystem memory / 'agent') ensureCreateDirectory.
	aSkill := aPart writeTo: aFolder for: nil.
	self
		assert: aSkill
		equals: aFolder directory / '.claude' / 'skills' / aPart skillName.
	self assert: (aSkill / 'SKILL.md') contents equals: aPart skillFileText.
	self
		assert: (aSkill / 'workbench-architecture.md') contents
		equals: 'One workbench image, one GT image per work session.'.
	self
		assert: aFolder ownedFiles keys asSet
		equals: {aPart folderPath , '/SKILL.md'.
				aPart folderPath , '/workbench-architecture.md'} asSet.
	^ aFolder
]

{ #category : 'examples' }
GtLWorkbenchSkillPartExamples >> refreshKeepsASkillFileTheUserEdited [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.15 a SKILL.md the user edited is the user''s: Refresh configuration keeps it after the page changed'>
	| aWorkSession aPath aFile aPage anAction aPlan |
	aWorkSession := GtLWorkbenchAgentImageConfigurationExamples new
			answeringRefreshes: self workSessionGetsTheSkillOfItsProfile.
	aPath := '.claude/skills/agent-workbench-controlling-work-sessions-skill/SKILL.md'.
	aFile := aWorkSession agentFolder directory resolveString: aPath.
	(GtLAtomicFile on: aFile) write: '# My own way to use the workbench'.
	aPage := aWorkSession workbench lepiterDatabase
			pageNamed: GtLWorkbenchSettings defaultWorkbenchAgentSkillPageTitle
			ifAbsent: [ nil ].
	aPage
		addSnippet: (LeTextSnippet string: 'Ask each agent to end with its result.').
	anAction := GtLWorkbenchExamples new refreshActionOf: aWorkSession.
	aPlan := anAction plan.
	anAction confirm: aPlan.
	self assert: aPlan isDone description: [ aPlan summary ].
	self assert: aFile contents equals: '# My own way to use the workbench'.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchSkillPartExamples >> refreshWritesThePagesEdits [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.15 Refresh configuration reads a Lepiter skill part''s page again: after an edit of the page it renders the new SKILL.md, and the agent image writes it'>
	| aWorkSession aPage aPath anAction aPlan |
	aWorkSession := GtLWorkbenchAgentImageConfigurationExamples new
			answeringRefreshes: self workSessionGetsTheSkillOfItsProfile.
	aPath := '.claude/skills/agent-workbench-controlling-work-sessions-skill/SKILL.md'.
	aPage := aWorkSession workbench lepiterDatabase
			pageNamed: GtLWorkbenchSettings defaultWorkbenchAgentSkillPageTitle
			ifAbsent: [ nil ].
	aPage
		addSnippet: (LeTextSnippet string: 'Ask each agent to end with its result.').
	anAction := GtLWorkbenchExamples new refreshActionOf: aWorkSession.
	aPlan := anAction plan.
	anAction confirm: aPlan.
	self assert: aPlan isDone description: [ aPlan summary ].
	self assert: (aPlan steps first message beginsWith: 'rendered: ').
	self assert: (aPlan steps second message includesSubstring: aPath).
	self
		assert: ((aWorkSession agentFolder directory resolveString: aPath) contents
				includesSubstring: 'Ask each agent to end with its result.').
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchSkillPartExamples >> skillFileViewShowsTheRenderedFile [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.15 the SKILL.md view of a Lepiter skill part shows the file the agent reads, and says why there is none while the part has no page text'>
	| aPart aView |
	aPart := self partRendersTheSkillFileFromItsPage.
	aView := aPart gtSkillFileFor: GtPhlowEmptyView new.
	self assert: aView title asString equals: 'SKILL.md'.
	self assert: aView textBuilder value asString equals: aPart skillFileText.
	aView := (GtLLepiterSkillPart pageTitled: 'No such page')
			gtSkillFileFor: GtPhlowEmptyView new.
	self
		assert: (aView textBuilder value asString
				beginsWith: 'No SKILL.md: the part has no text of the page ''No such page''').
	^ aPart
]

{ #category : 'fixtures' }
GtLWorkbenchSkillPartExamples >> skillPageDatabase [
	"A memory Lepiter database with the workbench's skill page, a heading with its paragraph nested under it, which links to a page the database has and to one it has not."

	<gtExample>
	| aDatabase aPage aLinked |
	aDatabase := LeDatabase new.
	aPage := LePage named: GtLWorkbenchSettings defaultWorkbenchAgentSkillPageTitle.
	(aPage
		addSnippet: (LeTextSnippet string: '# Control work sessions with the workbench MCP tools'))
		addSnippet: (LeTextSnippet
				string: 'Launch with `launchWorkSession`, then wait with `waitUntilWorkSession`. See [[Workbench architecture]] and [[Workbench scripts]].').
	aDatabase addPage: aPage.
	aLinked := LePage named: 'Workbench architecture'.
	aLinked
		addSnippet: (LeTextSnippet string: 'One workbench image, one GT image per work session.').
	aDatabase addPage: aLinked.
	self assert: (aDatabase pageNamed: aPage title ifAbsent: [ nil ]) equals: aPage.
	^ aDatabase
]

{ #category : 'examples - workbench agent' }
GtLWorkbenchSkillPartExamples >> skillPagesSettingRoundTripsThroughSettingsJson [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.15 the workbench agent''s skill pages are a setting of settings.json, one title per line in the Settings view: a list of titles survives the write and the read, an empty text is no skill, and a value that is not a list of titles is refused with the default kept'>
	| aWorkbench aRead aSetting |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	self
		assert: (aWorkbench
				changeSettingAt: #workbenchAgentSkillPages
				to: 'Agent Workbench: controlling work sessions (skill)' , String cr
						, ' Workbench scripts ' , String cr) isNil.
	self
		assert: ((GtLCanonicalJson readFile: aWorkbench layout settingsFile)
				at: 'workbenchAgentSkillPages')
		equals: #('Agent Workbench: controlling work sessions (skill)' 'Workbench scripts').
	aRead := GtLWorkbench root: aWorkbench layout root system: aWorkbench system.
	self
		assert: aRead settings workbenchAgentSkillPages
		equals: #('Agent Workbench: controlling work sessions (skill)' 'Workbench scripts').
	self
		assert: (aWorkbench changeSettingAt: #workbenchAgentSkillPages to: '  ') isNil.
	self assert: aWorkbench settings workbenchAgentSkillPages equals: #().
	self
		assert: ((GtLCanonicalJson readFile: aWorkbench layout settingsFile)
				at: 'workbenchAgentSkillPages')
		equals: #().
	aSetting := GtLWorkbenchSettings
			named: #workbenchAgentSkillPages
			ifNone: [ nil ].
	self
		assert: aSetting defaultText
		equals: GtLWorkbenchSettings defaultWorkbenchAgentSkillPageTitle.
	aRead := GtLWorkbenchExamples new
			memoryWorkbenchWithSettings: (OrderedDictionary new
					at: 'workbenchAgentSkillPages' put: 'Workbench scripts';
					yourself).
	self
		assert: aRead settings workbenchAgentSkillPages
		equals: {GtLWorkbenchSettings defaultWorkbenchAgentSkillPageTitle}.
	self
		assert: ((aRead settingsFile refusedValueOf: #workbenchAgentSkillPages)
				includesSubstring: 'not a list of page titles').
	^ aWorkbench settings
]

{ #category : 'examples' }
GtLWorkbenchSkillPartExamples >> theSkillPagesSettingTakesOnlyAListOfTitles [
	"The setting workbenchAgentSkillPages takes a list of page titles, in its order: a Dictionary or a Set is not one, and neither is a single title or a list of other values."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-11.4 a setting refuses a value of the wrong type, with the reason'>
	| aWorkbench aProblemOf |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aProblemOf := [ :aValue | aWorkbench problemOfSettings: {#workbenchAgentSkillPages -> aValue} asDictionary ].
	self assert: (aProblemOf value: (OrderedCollection with: 'Page A')) isNil.
	self assert: (aProblemOf value: #('Page A' 'Page B')) isNil.
	{Dictionary new
			at: 1 put: 'Page A';
			yourself.
		Set with: 'Page A'.
		1 to: 3}
		do: [ :aValue | 
			self
				assert: (((aProblemOf value: aValue) ifNil: [ '' ]) asString
						includesSubstring: 'not a list of page titles')
				description: [ aValue printString ] ].
	^ aWorkbench
]

{ #category : 'examples' }
GtLWorkbenchSkillPartExamples >> workSessionGetsTheSkillOfItsProfile [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.15 a work session whose request has a Lepiter skill part gets the skill in its agent folder at Create, and its spec records the page''s text'>
	| aWorkbench aRequest aWorkSession aPart |
	aWorkbench := self workbenchWithTheSkillPage.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	aRequest
		addConfigurationPart: (GtLLepiterSkillPart
				pageTitled: GtLWorkbenchSettings defaultWorkbenchAgentSkillPageTitle).
	aWorkSession := (aWorkbench create: aRequest) workSession.
	aPart := aWorkSession spec configurationParts
			detect: [ :each | each class = GtLLepiterSkillPart ].
	self assert: (aPart text includesSubstring: 'launchWorkSession').
	self
		assert: (aWorkSession agentFolder directory
				resolveString: aPart folderPath , '/SKILL.md') contents
		equals: aPart skillFileText.
	^ aWorkSession
]

{ #category : 'examples - workbench agent' }
GtLWorkbenchSkillPartExamples >> workbenchAgentFolderGetsTheWorkbenchSkillByDefault [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.15 by default the workbench agent''s folder gets the workbench''s skill page as a Claude Code skill when the workbench MCP tools are served; its description says to use it only when the user explicitly asks to use the Agent Workbench; the workbench MCP tools service''s Agent folder view names it'>
	| aWorkbench aFolder aSkill aRow |
	aWorkbench := self workbenchWithTheSkillPage.
	self
		assert: aWorkbench settings workbenchAgentSkillPages
		equals: {GtLWorkbenchSettings defaultWorkbenchAgentSkillPageTitle}.
	aFolder := aWorkbench workbenchAgent prepareFolderForMcpPort: 8399.
	aSkill := aFolder directory / '.claude' / 'skills'
			/ 'agent-workbench-controlling-work-sessions-skill'.
	self
		assert: ((aSkill / 'SKILL.md') contents lines first: 3)
		equals: {'---'.
				'name: agent-workbench-controlling-work-sessions-skill'.
				'description: "' , GtLWorkbenchAgent skillDescription , '"'}.
	self
		assert: (GtLWorkbenchAgent skillDescription
				includesSubstring: 'Use it only when the user explicitly asks to use the Agent Workbench').
	self
		assert: ((aSkill / 'SKILL.md') contents
				includesSubstring: 'Launch with `launchWorkSession`').
	self assert: (aSkill / 'workbench-architecture.md') exists.
	self
		assert: (aFolder groupNamed: GtLWorkbenchAgent skillsGroupName) ownedFiles keys asSet
		equals: #('.claude/skills/agent-workbench-controlling-work-sessions-skill/SKILL.md' '.claude/skills/agent-workbench-controlling-work-sessions-skill/workbench-architecture.md')
				asSet.
	aRow := (aWorkbench workbenchMcpToolsService gtAgentFolderFor: GtPhlowEmptyView new)
			itemsProviderComputation value detect: [ :each | each key = 'Skills' ].
	self
		assert: aRow value
		equals: '.claude/skills/agent-workbench-controlling-work-sessions-skill from the page ''Agent Workbench: controlling work sessions (skill)'''.
	^ aWorkbench
]

{ #category : 'examples - workbench agent' }
GtLWorkbenchSkillPartExamples >> workbenchAgentKeepsAnEditedSkillAndDropsAnUnchangedOne [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.15 serving the workbench MCP tools again keeps a SKILL.md of the workbench agent that the user edited, and the Agent folder view says so; with no skill page in the setting, the files the user did not change go'>
	| aWorkbench aDirectory aSkill aNote |
	aWorkbench := self workbenchAgentFolderGetsTheWorkbenchSkillByDefault.
	aDirectory := aWorkbench workbenchAgentFolder.
	aSkill := aDirectory / '.claude' / 'skills'
			/ 'agent-workbench-controlling-work-sessions-skill'.
	(GtLAtomicFile on: aSkill / 'SKILL.md') write: '# My own workbench skill'.
	(aWorkbench lepiterDatabase
		pageNamed: GtLWorkbenchSettings defaultWorkbenchAgentSkillPageTitle
		ifAbsent: [ nil ])
		addSnippet: (LeTextSnippet string: 'Ask each agent to end with its result.').
	aWorkbench workbenchAgent prepareFolderForMcpPort: 8399.
	self assert: (aSkill / 'SKILL.md') contents equals: '# My own workbench skill'.
	aNote := aWorkbench workbenchAgent
			skillsNoteOf: (GtLAgentFolder directory: aDirectory).
	self
		assert: aNote
		equals: 'kept your edited .claude/skills/agent-workbench-controlling-work-sessions-skill: the page ''Agent Workbench: controlling work sessions (skill)'' is not updated there'.
	self assert: (aWorkbench changeSettingAt: #workbenchAgentSkillPages to: '') isNil.
	aWorkbench workbenchAgent prepareFolderForMcpPort: 8399.
	self assert: (aSkill / 'workbench-architecture.md') exists not.
	self assert: (aSkill / 'SKILL.md') contents equals: '# My own workbench skill'.
	self
		assert: (aWorkbench workbenchAgent skillsNoteOf: (GtLAgentFolder directory: aDirectory))
		equals: 'none: the setting workbenchAgentSkillPages names no page'.
	^ aWorkbench
]

{ #category : 'examples - workbench agent' }
GtLWorkbenchSkillPartExamples >> workbenchAgentRulesUseTheWorkbenchOnlyWhenTheUserAsks [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.15 the workbench agent''s rules file says to use the workbench MCP tools when the user asks for work sessions or subagents in their own images, or to inspect or debug them, and never to create work sessions on its own initiative, as the skill''s description says for the other agents; with skill pages it names the folder''s skills, without them it names none'>
	| aWorkbench aRules |
	aWorkbench := self workbenchAgentFolderGetsTheWorkbenchSkillByDefault.
	aRules := (aWorkbench workbenchAgentFolder / '.claude' / 'rules'
			/ 'workbench.md') contents.
	self
		assert: (aRules
				includesSubstring: 'You control the Agent Workbench through these tools when the user asks you to: to create work sessions or subagents in their own images, or to inspect or debug them. Do not create work sessions on your own initiative.').
	self assert: (aRules includesSubstring: 'every request of the user') not.
	self
		assert: (aRules
				includesSubstring: 'The skills of this folder (.claude/skills) teach how').
	self
		assert: (GtLWorkbenchAgent skillDescription
				includesSubstring: 'Use it only when the user explicitly asks to use the Agent Workbench').
	aWorkbench settings at: #workbenchAgentSkillPages put: #().
	self
		assert: (aWorkbench workbenchAgent instructions includesSubstring: '.claude/skills') not.
	^ aRules
]

{ #category : 'examples - workbench agent' }
GtLWorkbenchSkillPartExamples >> workbenchAgentWithoutTheSkillPageGetsNoSkillAndANote [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.15 agent-workbench/request-14.8 while the Lepiter database has no page of the workbench agent''s skill title, Serve writes no skill and the workbench MCP tools service''s Agent folder view says why, naming the expression that registers the workbench''s pages in every image that has the workbench'>
	| aWorkbench aFolder |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aFolder := aWorkbench workbenchAgent prepareFolderForMcpPort: 8399.
	self assert: (aFolder directory / '.claude' / 'rules' / 'workbench.md') exists.
	self assert: (aFolder directory / '.claude' / 'skills') exists not.
	self
		assert: (aWorkbench workbenchAgent skillsNoteOf: aFolder)
		equals: 'the Lepiter page ''Agent Workbench: controlling work sessions (skill)'' is not in the Lepiter database: the skill agent-workbench-controlling-work-sessions-skill is not written; the workbench''s pages come with its repository: GtLWorkbenchLepiterRegistration current register adds them'.
	^ aWorkbench
]

{ #category : 'fixtures' }
GtLWorkbenchSkillPartExamples >> workbenchWithTheSkillPage [
	<gtExample>
	| aWorkbench |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkbench lepiterDatabase: self skillPageDatabase.
	^ aWorkbench
]
