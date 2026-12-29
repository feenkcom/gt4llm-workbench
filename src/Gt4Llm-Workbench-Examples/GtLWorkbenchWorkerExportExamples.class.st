"
I test how a worker orchestrator tells the controlling agent about its ready workers, and what Serve writes into the workbench agent's folder from its profile.

My orchestrators launch three workers from a worker profile on a memory workbench whose running limit is two ({{gtMethod:GtLWorkbenchWorkerExportExamples>>#readyOrchestrator}}). My examples cover:
- the JSON export, the default: `agent-<port>.json` per ready worker under the workbench's exports ({{gtMethod:GtLWorkbenchWorkerExportExamples>>#jsonExportIsTheDefault}})
- the Claude subagent export: it writes one subagent per ready worker, with its server inline and its tools allowed ({{gtMethod:GtLWorkbenchWorkerExportExamples>>#subAgentExportWritesOneFilePerReadyWorker}}), and a client's export changes the subagent's text
- exporting again drops the workers that are gone and keeps the files the user changed and the folder's own rules; workers that share one server name are refused
- an export the controlling agent cannot use, because its MCP delivery is strict: a problem in the Export view, and the launch is refused before any worker starts ({{gtMethod:GtLWorkbenchWorkerExportExamples>>#orchestratorRefusesAnExportItsControllingAgentCannotUse}})
- the workbench agent's folder: it gets the configuration parts of its profile but not the profile's instructions, keeps a part the user changed and drops one removed from the profile ({{gtMethod:GtLWorkbenchWorkerExportExamples>>#workbenchAgentFolderGetsTheProfilesParts}})
- it enables its server when the profile reads the servers from the folder's .mcp.json

{{gtExample:GtLWorkbenchWorkerExportExamples>>#subAgentExportWritesOneFilePerReadyWorker|codeExpanded=false|previewExpanded=true|previewHeight=180}}
"
Class {
	#name : 'GtLWorkbenchWorkerExportExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-McpTools',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'McpTools'
}

{ #category : 'fixtures' }
GtLWorkbenchWorkerExportExamples >> allowedIn: anAgentFolder [
	| aFile |
	aFile := anAgentFolder directory / '.claude' / 'settings.local.json'.
	aFile exists ifFalse: [ ^ #() ].
	^ (((GtLCanonicalJson readFile: aFile)
		at: 'permissions'
		ifAbsent: [ Dictionary new ]) at: 'allow' ifAbsent: [ #() ]) asArray
]

{ #category : 'examples' }
GtLWorkbenchWorkerExportExamples >> clientSubAgentExportNamesToolsAndModel [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.5 a client''s worker export changes the subagent''s text (here its tools and model) by overriding frontmatterFieldsFor: and keeps the inline server and the permission'>
	| anOrchestrator anExport aText |
	anOrchestrator := self readyOrchestrator.
	anExport := GtLExampleWorkerSubAgentExport
			folder: (self controllingFolderOf: anOrchestrator)
			agentKind: (GtLClaudeCodeAgentKind new
					mcpDelivery: GtLFolderMcpDelivery new;
					yourself).
	anOrchestrator export: anExport.
	anOrchestrator writeExport.
	aText := (anExport agentFolder directory / '.claude' / 'agents'
			/ 'worker_8301.md') contents lines.
	self assert: (aText includes: 'tools: "Read, Grep, Glob, mcp__worker_8301__*"').
	self assert: (aText includes: 'model: "sonnet"').
	self assert: (aText includes: '      url: "http://127.0.0.1:8301/"').
	^ anExport agentFolder
]

{ #category : 'fixtures' }
GtLWorkbenchWorkerExportExamples >> controllingFolderOf: anOrchestrator [
	^ GtLAgentFolder
		directory: (anOrchestrator readyWorkers first workbench layout root fileSystem
				/ 'controller') ensureCreateDirectory
]

{ #category : 'examples' }
GtLWorkbenchWorkerExportExamples >> jsonExportIsTheDefault [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.5 the orchestrator''s export is a strategy; without one it writes agent-<port>.json per ready worker under the workbench''s exports'>
	| anOrchestrator theFiles |
	anOrchestrator := self readyOrchestrator.
	self assert: anOrchestrator export class equals: GtLWorkerJsonExport.
	theFiles := anOrchestrator writeExport.
	self
		assert: (theFiles collect: [ :each | each basename ]) asArray
		equals: #('agent-8300.json' 'agent-8301.json').
	self
		assert: theFiles first parent
		equals: anOrchestrator readyWorkers first workbench layout exportsDirectory / 'workers'.
	^ anOrchestrator
]

{ #category : 'examples' }
GtLWorkbenchWorkerExportExamples >> orchestratorRefusesAnExportItsControllingAgentCannotUse [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.5 Claude Code skips the inline servers of subagents under --strict-mcp-config (checked live with claude 2.1.345): a subagent export into the workbench agent''s folder, whose agent runs strict by default, is a problem the orchestrator''s Export view shows, and launching or exporting is refused with it before any worker starts; with the run file without strict for the workbench agent it is fine'>
	| aWorkbench anOrchestrator anError aProblem |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	anOrchestrator := GtLWorkerOrchestrator
			workbench: aWorkbench
			profile: (GtLWorkbenchProfile
					name: 'Fake worker'
					description: 'For examples'
					template: (GtLWorkbenchProfile
							workerTemplateFrom: GtLWorkbenchExamples new fakeInstallationSource))
			count: 2.
	anOrchestrator
		export: (GtLClaudeSubAgentWorkerExport forWorkbenchAgentOf: aWorkbench).
	aProblem := 'the agent of ' , aWorkbench workbenchAgentFolder fullName
			, ' does not load the MCP servers of the worker subagents: it needs Claude Code with an MCP delivery other than "only the run''s servers (strict)", which hides them'.
	self assert: (anOrchestrator exportRows includes: 'Problem' -> aProblem).
	anError := [ anOrchestrator launch.
		nil ] on: Error do: [ :each | each ].
	self
		assert: anError messageText
		equals: 'the worker export cannot be used: ' , aProblem.
	self assert: aWorkbench workSessions isEmpty.
	self
		assert: ([ anOrchestrator writeExport.
			nil ] on: Error do: [ :each | each messageText ])
		equals: 'the worker export cannot be used: ' , aProblem.
	aWorkbench workbenchAgent profile template agentKind
		mcpDelivery: GtLRunMcpDelivery new.
	anOrchestrator
		export: (GtLClaudeSubAgentWorkerExport forWorkbenchAgentOf: aWorkbench).
	self assert: anOrchestrator export problems isEmpty.
	self
		assert: (GtLClaudeSubAgentWorkerExport
				folder: anOrchestrator export agentFolder
				agentKind: GtLScriptAgentKind new) problems size
		equals: 1.
	^ anOrchestrator
]

{ #category : 'fixtures' }
GtLWorkbenchWorkerExportExamples >> readyOrchestrator [
	"Two ready workers of three, the third refused over the running limit."

	| aWorkbench aProfile anOrchestrator |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkbench settings at: #maxRunningImages put: 2.
	aProfile := GtLWorkbenchProfile
			name: 'Fake worker'
			description: 'For examples'
			template: (GtLWorkbenchProfile
					workerTemplateFrom: GtLWorkbenchExamples new fakeInstallationSource).
	anOrchestrator := GtLWorkerOrchestrator
			workbench: aWorkbench
			profile: aProfile
			count: 3.
	anOrchestrator launch.
	self assert: anOrchestrator waitUntilReady.
	self assert: anOrchestrator readyWorkers size equals: 2.
	^ anOrchestrator
]

{ #category : 'examples' }
GtLWorkbenchWorkerExportExamples >> subAgentExportKeepsAFileTheUserChanged [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.5 a subagent file the user changed is kept as it is when its worker is exported again, and the orchestrator''s Export view says so; another export into the same folder under another group name keeps its own subagents apart'>
	| anOrchestrator anExport aFolder aFile anEdited aSecond |
	anOrchestrator := self subAgentExportWritesOneFilePerReadyWorker.
	anExport := anOrchestrator export.
	aFolder := anExport agentFolder.
	aFile := aFolder directory / '.claude' / 'agents' / 'worker_8300.md'.
	anEdited := aFile contents , 'Answer in German.' , String lf.
	(GtLAtomicFile on: aFile) write: anEdited.
	anOrchestrator writeExport.
	self assert: aFile contents equals: anEdited.
	self
		assert: (anOrchestrator exportRows
				includes: 'Note'
						-> 'kept .claude/agents/worker_8300.md: changed since the workbench wrote it').
	anExport writeWorkers: {anOrchestrator readyWorkers first}.
	aSecond := (GtLClaudeSubAgentWorkerExport
			folder: aFolder
			agentKind: anExport agentKind)
			groupName: 'reviewers';
			yourself.
	aSecond writeWorkers: {anOrchestrator readyWorkers last}.
	anExport writeWorkers: {anOrchestrator readyWorkers first}.
	self
		assert: (aFolder directory / '.claude' / 'agents' / 'worker_8301.md') exists.
	self
		assert: (GtLAgentFolder directory: aFolder directory) groupNames asSet
		equals: #('workers' 'reviewers') asSet.
	^ anOrchestrator
]

{ #category : 'fixtures' }
GtLWorkbenchWorkerExportExamples >> subAgentExportOf: anOrchestrator [
	"Into a controlling folder whose agent is Claude Code with the run file without strict, so it loads the subagents' inline servers."

	^ GtLClaudeSubAgentWorkerExport
		folder: (self controllingFolderOf: anOrchestrator)
		agentKind: (GtLClaudeCodeAgentKind new
				mcpDelivery: GtLRunMcpDelivery new;
				yourself)
]

{ #category : 'examples' }
GtLWorkbenchWorkerExportExamples >> subAgentExportRemovesGoneWorkers [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.5 exporting again replaces the earlier export: a worker that is gone loses its subagent and its permission, a subagent the user changed is kept as the user''s, and the folder''s own rules stay: its rules file and its own settings'>
	| anOrchestrator anExport aFolder theWorkers aFile aRules anOwnSettings |
	anOrchestrator := self readyOrchestrator.
	anExport := self subAgentExportOf: anOrchestrator.
	aFolder := anExport agentFolder.
	aRules := self writeOwnRulesInto: aFolder.
	anOwnSettings := (aFolder directory / '.claude' / 'settings.json') contents.
	anOrchestrator export: anExport.
	anOrchestrator writeExport.
	theWorkers := anOrchestrator readyWorkers.
	self
		assert: (self allowedIn: aFolder) asSet
		equals: #('mcp__worker_8300__*' 'mcp__worker_8301__*') asSet.
	anExport writeWorkers: {theWorkers first}.
	self
		assert: (aFolder directory / '.claude' / 'agents' / 'worker_8301.md') exists not.
	self assert: (self allowedIn: aFolder) equals: #('mcp__worker_8300__*').
	aFile := aFolder directory / '.claude' / 'agents' / 'worker_8300.md'.
	(GtLAtomicFile on: aFile)
		write: aFile contents , 'Answer in German.' , String lf.
	anExport writeWorkers: #().
	self assert: aFile exists.
	self assert: (self allowedIn: aFolder) isEmpty.
	self assert: aRules contents equals: '# Project rules'.
	self
		assert: (aFolder directory / '.claude' / 'settings.json') contents
		equals: anOwnSettings.
	self assert: (GtLAgentFolder directory: aFolder directory) groupNames isEmpty.
	^ aFolder
]

{ #category : 'examples' }
GtLWorkbenchWorkerExportExamples >> subAgentExportWritesOneFilePerReadyWorker [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.5 the Claude subagent export writes one subagent per ready worker into an agent folder, with the worker''s MCP server inline at its URL as a list (the form Claude Code reads), and allows its tools in settings.local.json, as list elements of the folder''s group workers'>
	| anOrchestrator anExport aFolder theFiles aText |
	anOrchestrator := self readyOrchestrator.
	anExport := self subAgentExportOf: anOrchestrator.
	aFolder := anExport agentFolder.
	anOrchestrator export: anExport.
	theFiles := anOrchestrator writeExport.
	self
		assert: (theFiles collect: [ :each | each basename ]) asArray
		equals: #('worker_8300.md' 'worker_8301.md').
	aText := (aFolder directory / '.claude' / 'agents' / 'worker_8300.md') contents.
	self
		assert: aText lines asArray
		equals: {'---'.
				'name: "worker_8300"'.
				'description: "Works in the GT image of the workbench worker Worker 1 through the tools of its MCP server worker_8300."'.
				'mcpServers:'.
				'  - "worker_8300":'.
				'      type: "http"'.
				'      url: "http://127.0.0.1:8300/"'.
				'---'.
				'You work in the Glamorous Toolkit image of the workbench worker Worker 1. Use the tools of the MCP server worker_8300 for everything you do in that image.'}.
	self
		assert: (self allowedIn: aFolder)
		equals: #('mcp__worker_8300__*' 'mcp__worker_8301__*').
	self assert: (aFolder groupNames includes: 'workers').
	^ anOrchestrator
]

{ #category : 'examples' }
GtLWorkbenchWorkerExportExamples >> workbenchAgentFolderGetsTheProfilesParts [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.5 the workbench agent''s folder gets the configuration parts of its profile (subagents, rules, a client''s part), with the Claude settings as before, but not the profile''s instructions: the workbench agent keeps its own rules file'>
	| aWorkbench aSources aTemplate aFolder aDirectory |
	aWorkbench := GtLWorkbenchClaudeSettingsExamples new bedrockWorkbench.
	aSources := (aWorkbench layout root fileSystem / 'sources')
			ensureCreateDirectory.
	(aSources / 'reviewer.md') ensureCreateFile
		writeStreamDo: [ :aStream | aStream nextPutAll: '# Reviewer' ].
	aTemplate := aWorkbench workbenchAgent profile template.
	aTemplate configurationParts
		add: (GtLInstructionsPart text: 'You work in an agent image.');
		add: (GtLSubAgentsPart sources: {(aSources / 'reviewer.md') fullName});
		add: GtLExampleClientPart new.
	aFolder := aWorkbench workbenchAgent prepareFolderForMcpPort: 8399.
	aDirectory := aFolder directory.
	self
		assert: (aDirectory / '.claude' / 'agents' / 'reviewer.md') contents
		equals: '# Reviewer'.
	self assert: (aDirectory / '.claude' / 'client-scope.md') exists.
	self assert: (aDirectory / 'CLAUDE.md') exists not.
	self assert: (aDirectory / '.claude' / 'rules' / 'workbench.md') exists.
	self
		assert: (((GtLCanonicalJson readFile: aDirectory / '.claude' / 'settings.local.json')
				at: 'env') at: 'AWS_PROFILE')
		equals: 'gt-dev'.
	self
		assert: ((aFolder groupNamed: GtLWorkbenchAgent partsGroupName) ownedFiles keys asSet
				includesAll: #('.claude/agents/reviewer.md' '.claude/client-scope.md')).
	^ aWorkbench
]

{ #category : 'examples' }
GtLWorkbenchWorkerExportExamples >> workbenchAgentFolderKeepsEditedPartsAndDropsRemovedOnes [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.5 serving the workbench MCP tools again keeps a part''s file of the workbench agent''s folder that the user changed, and the workbench MCP tools service''s Agent folder view says so; the file of a part dropped from the profile goes when it is as the workbench wrote it'>
	| aWorkbench aDirectory anEdited aTemplate aNote |
	aWorkbench := self workbenchAgentFolderGetsTheProfilesParts.
	aDirectory := aWorkbench workbenchAgentFolder.
	anEdited := '# Reviewer, edited by the user'.
	(GtLAtomicFile on: aDirectory / '.claude' / 'agents' / 'reviewer.md')
		write: anEdited.
	aTemplate := aWorkbench workbenchAgent profile template.
	aTemplate configurationParts removeLast.
	aWorkbench workbenchAgent prepareFolderForMcpPort: 8399.
	self
		assert: (aDirectory / '.claude' / 'agents' / 'reviewer.md') contents
		equals: anEdited.
	self assert: (aDirectory / '.claude' / 'client-scope.md') exists not.
	aNote := aWorkbench
			workbenchAgent instructionsNoteOf: (GtLAgentFolder directory: aDirectory).
	self
		assert: (aNote
				endsWith: 'kept your edited .claude/agents/reviewer.md: the profile''s parts are not updated there').
	^ aWorkbench
]

{ #category : 'examples' }
GtLWorkbenchWorkerExportExamples >> workbenchAgentWithTheFolderDeliveryEnablesItsServer [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.3 agent-workbench/request-9.5 a workbench agent whose profile reads the MCP servers from the agent folder''s .mcp.json gets its workbench server enabled there (enabledMcpjsonServers), so that Claude in Terminal does not ask to approve it, and its command line has no MCP flag; with the strict default nothing is enabled'>
	| aWorkbench aDirectory aLocal |
	aWorkbench := GtLWorkbenchClaudeSettingsExamples new bedrockWorkbench.
	aWorkbench workbenchAgent prepareFolderForMcpPort: 8399.
	aDirectory := aWorkbench workbenchAgentFolder.
	aLocal := aDirectory / '.claude' / 'settings.local.json'.
	self
		assert: ((GtLCanonicalJson readFile: aLocal) includesKey: 'enabledMcpjsonServers') not.
	aWorkbench workbenchAgent profile template agentKind
		mcpDelivery: GtLFolderMcpDelivery new.
	aWorkbench workbenchAgent prepareFolderForMcpPort: 8399.
	self
		assert: ((GtLCanonicalJson readFile: aLocal) at: 'enabledMcpjsonServers') asArray
		equals: #('workbench').
	self
		assert: ((aWorkbench workbenchAgent
				wrapperOf: aWorkbench workbenchAgent spec
				withPrompt: false) includesSubstring: '--mcp-config') not.
	^ aWorkbench
]

{ #category : 'examples' }
GtLWorkbenchWorkerExportExamples >> workersWithOneServerNameAreRefused [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.5 workers whose MCP servers have one name (a worker profile without <port> in its serverName) would share one subagent file: the subagent export refuses them with the reason and writes nothing'>
	| aWorkbench aTemplate anOrchestrator anExport anError |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkbench settings at: #maxRunningImages put: 2.
	aTemplate := GtLWorkbenchProfile
			workerTemplateFrom: GtLWorkbenchExamples new fakeInstallationSource.
	(aTemplate services detect: [ :each | each isMcp ]) options
		at: 'serverName'
		put: 'worker'.
	anOrchestrator := GtLWorkerOrchestrator
			workbench: aWorkbench
			profile: (GtLWorkbenchProfile
					name: 'Fake worker'
					description: 'For examples'
					template: aTemplate)
			count: 2.
	anOrchestrator launch.
	self assert: anOrchestrator waitUntilReady.
	anExport := self subAgentExportOf: anOrchestrator.
	anError := [ anExport writeWorkers: anOrchestrator readyWorkers.
		nil ] on: Error do: [ :each | each ].
	self
		assert: anError messageText
		equals: 'the workers'' MCP servers share the name worker: give the worker profile a server name with <port> (serverName), so each worker gets its own subagent'.
	self assert: (anExport agentFolder directory / '.claude' / 'agents') exists not.
	^ anOrchestrator
]

{ #category : 'fixtures' }
GtLWorkbenchWorkerExportExamples >> writeOwnRulesInto: anAgentFolder [
	"The folder's own rules, there before any export: a rules file and settings of its own."

	| aRules |
	aRules := (anAgentFolder directory / '.claude' / 'rules') ensureCreateDirectory
			/ 'project.md'.
	(GtLAtomicFile on: aRules) write: '# Project rules'.
	GtLCanonicalJson
		write: (OrderedDictionary new
				at: 'permissions'
					put: (OrderedDictionary new
							at: 'allow' put: #('Bash(git status)');
							yourself);
				yourself)
		toFile: anAgentFolder directory / '.claude' / 'settings.json'.
	^ aRules
]
