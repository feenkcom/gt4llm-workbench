"
I am the examples of the agent configuration written in the session image at every start (GtLWriteAgentConfigurationStep): a client's writer (GtLExampleImageConfigurationWriter) and the workbench's own (GtLWorkbenchAgentConfigurationWriter, when the session image writes the agent folder), next to what the manager writes, with fakes: a Create in a memory workbench, then the startup run in process on the created descriptor with a GtLFakeServiceBinder.
"
Class {
	#name : 'GtLWorkbenchImageConfigurationExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
}

{ #category : 'fixtures' }
GtLWorkbenchImageConfigurationExamples >> answerRefreshesOf: aWorkSession by: aRun [
	"The image's control channel answers Refresh configuration as the startup run of the session image does."

	aWorkSession environment processRunner
		answer: [ :aSource | 
			aRun
				rewriteAgentConfigurationDryRun: (aSource includesSubstring: 'DryRun: true') ]
		toEvaluationsIncluding: 'rewriteAgentConfigurationDryRun:'
]

{ #category : 'examples' }
GtLWorkbenchImageConfigurationExamples >> bootstrapExportIsReusedWhileTheCodeIsUnchanged [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.17 the Tonel export of the bootstrap packages that a code sync pushes is made once while their code is unchanged and written as files into each workbench that needs it, named by its digest; a code change of the image forgets it: the exporter''s subscription to the system''s code announcements takes a method announcement and forgets the exports; examples fake the exporter where the export is not their subject'>
	| aSaved anExporter aFirst anExport aSubscription |
	aSaved := GtLPackageExporter classVarNamed: #Exports.
	^ [ anExporter := GtLPackageExporter new.
	GtLPackageExporter forgetExports.
	self assert: (GtLPackageExporter isExported: #('Gt4Llm-Workbench-Session')) not.
	aFirst := anExporter exportOf: #('Gt4Llm-Workbench-Session').
	self assert: (GtLPackageExporter isExported: #('Gt4Llm-Workbench-Session')).
	self assert: (anExporter exportOf: #('Gt4Llm-Workbench-Session')) == aFirst.
	anExport := GtLBootstrapExport
			packageNames: #('Gt4Llm-Workbench-Session')
			exportsDirectory: FileSystem memory / 'exports'
			exporter: anExporter.
	anExport ensureExported.
	self assert: anExport digest equals: aFirst second.
	self
		assert: (anExport directory / 'Gt4Llm-Workbench-Session' / 'GtLStartupRun.class.st')
				contents
		equals: (aFirst first at: 'Gt4Llm-Workbench-Session/GtLStartupRun.class.st').
	aSubscription := SystemAnnouncer uniqueInstance subscriptions subscriptions
			detect: [ :each | each subscriber == GtLPackageExporter ].
	self assert: (aSubscription handlesAnnouncement: MethodAdded new).
	aSubscription deliver: MethodAdded new.
	self assert: (GtLPackageExporter isExported: #('Gt4Llm-Workbench-Session')) not.
	self
		assert: GtLWorkbenchExamples new memoryWorkbench environment packageExporter class
		equals: GtLFakePackageExporter.
	anExport ] ensure: [ GtLPackageExporter classVarNamed: #Exports put: aSaved ]
]

{ #category : 'examples' }
GtLWorkbenchImageConfigurationExamples >> bothWritersWriteTheSameFolder [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.18 the manager and the session image write the workbench''s configuration with one code path, the built-in writer''s contributions applied as a plan of a record of the folder: a folder the manager writes at Create and one the session image writes at its start get the same files with the same contents, for the Claude agent with a settings part (a list, a leaf and a Stop hook of its own, which joins the workbench''s in one list) and for the script agent; the manager owns the hooks as list elements, as the image does'>
	| theManager theImage aManagerSession |
	{nil.
		GtLScriptAgentKind new}
		do: [ :aKind | 
			aManagerSession := self folderWrittenBy: #manager kind: aKind.
			theManager := self filesOf: aManagerSession agentFolder directory.
			theImage := self
					filesOf: (self folderWrittenBy: #sessionImage kind: aKind) agentFolder directory.
			self assert: theManager notEmpty.
			self assert: theImage equals: theManager ].
	aManagerSession := self folderWrittenBy: #manager kind: nil.
	self
		assert: (((self jsonOf: aManagerSession at: '.claude/settings.json') at: 'hooks')
				at: 'Stop') size
		equals: 2.
	self
		assert: (((self folderOf: aManagerSession) configuration listElements
				at: '.claude/settings.json') keys
				includesAll: #('hooks.Stop' 'hooks.SessionStart' 'permissions.allow')).
	self assert: (self folderOf: aManagerSession) imageRecords isEmpty.
	^ theManager
]

{ #category : 'fixtures' }
GtLWorkbenchImageConfigurationExamples >> clientWriter [
	^ GtLExampleImageConfigurationWriter scopes: #('parser' 'ui')
]

{ #category : 'fixtures' }
GtLWorkbenchImageConfigurationExamples >> create: aRequest [
	^ GtLWorkbenchClaudeSettingsExamples new create: aRequest
]

{ #category : 'examples' }
GtLWorkbenchImageConfigurationExamples >> deleteOfAScriptAgentSessionLeavesTheUsersFolder [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.18 the last Delete of a script agent''s work session on a user''s folder takes out what the workbench wrote and keeps the user''s settings: the kind''s file contributions never reach the code of Claude settings keys'>
	| anExamples aWorkbench theUsers aFolder aRequest aWorkSession aDelete aMessage |
	anExamples := GtLWorkbenchExamples new.
	aWorkbench := anExamples memoryWorkbench.
	theUsers := GtLWorkbenchSettingsListExamples new allow: #('Bash(make)').
	aFolder := anExamples
			usersFolderIn: aWorkbench
			files: {'.claude/settings.json' -> theUsers} asOrderedDictionary.
	aRequest := anExamples requestIn: aWorkbench.
	aRequest draftSpec agentKind: GtLScriptAgentKind new.
	aRequest useExistingAgentFolder: aFolder fullName.
	aWorkSession := self create: aRequest.
	self assert: (aFolder / 'AGENTS.md') exists.
	aWorkSession stopAgent.
	aWorkSession stopImage.
	aDelete := aWorkSession delete.
	self assert: aDelete isDone.
	aMessage := (aDelete steps detect: [ :each | each label = 'Agent folder' ])
			message.
	self
		assert: (aMessage
				beginsWith: 'kept the user''s folder; removed what the workbench wrote: ').
	self
		assert: (#('script-agent.sh' 'AGENTS.md' '.gtl-workbench.json')
				allSatisfy: [ :each | aMessage includesSubstring: each ]).
	self
		assert: (aFolder allFiles collect: [ :each | (each relativeTo: aFolder) fullName ])
				asArray
		equals: #('.claude/settings.json').
	self
		assert: (GtLAtomicFile on: aFolder / '.claude' / 'settings.json') readJson
		equals: theUsers.
	^ aDelete
]

{ #category : 'examples' }
GtLWorkbenchImageConfigurationExamples >> deleteRemovesImageOwnedFilesFromAUsersFolder [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.1 the last Delete of a work session on a user''s own agent folder also takes out what the session image wrote and the user did not change (files, keys, list elements, the image manifest); the folder''s own files and keys stay'>
	| anExamples aWorkbench aFolder aRequest aWorkSession aSettings |
	anExamples := GtLWorkbenchExamples new.
	aWorkbench := anExamples memoryWorkbench.
	aFolder := anExamples
			usersFolderIn: aWorkbench
			files: {'.claude/settings.json'
						-> {'permissions' -> {'allow' -> #('Bash(git status)')} asOrderedDictionary}
								asOrderedDictionary} asOrderedDictionary.
	aRequest := self requestIn: aWorkbench writer: self clientWriter.
	aRequest useExistingAgentFolder: aFolder fullName.
	aWorkSession := self create: aRequest.
	self
		startImageOf: aWorkSession
		failingOn: #()
		vmSession: 'vm-session-1'.
	self assert: (aFolder / '.claude' / 'rules' / 'scope-ui.md') exists.
	self assert: aWorkSession stopAgent isDone.
	self assert: aWorkSession stopImage isDone.
	self assert: aWorkSession delete isDone.
	self assert: (aFolder / '.claude' / 'rules' / 'scope-ui.md') exists not.
	self assert: (aFolder / '.claude' / 'hooks' / 'client.sh') exists not.
	self assert: (aFolder / '.mcp.json') exists not.
	self assert: (aFolder / GtLImageAgentFolderRecord fileName) exists not.
	self assert: (aFolder / GtLAgentFolder manifestFileName) exists not.
	aSettings := (GtLAtomicFile on: aFolder / '.claude' / 'settings.json') readJson.
	self
		assert: aSettings
		equals: {'permissions' -> {'allow' -> #('Bash(git status)')} asOrderedDictionary}
				asOrderedDictionary.
	^ aFolder
]

{ #category : 'examples' }
GtLWorkbenchImageConfigurationExamples >> droppedScopeKeepsAnEditedFile [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.1 a file the writer no longer contributes that the user edited since the image wrote it stays, the row says why, and the image no longer owns it: it is the user''s'>
	| aWorkSession aRun aFile aRow |
	aWorkSession := self startedClientSession.
	aFile := aWorkSession agentFolder directory / '.claude' / 'rules'
			/ 'scope-ui.md'.
	(GtLAtomicFile on: aFile) write: '# Scope ui' , String lf , 'My own note'.
	(self writerOf: aWorkSession) scopes: #('parser').
	aRun := self restartImageOf: aWorkSession.
	aRow := self rowOf: '.claude/rules/scope-ui.md' in: aRun.
	self assert: aRow decision equals: #keep.
	self assert: (aRow reason includesSubstring: 'edited').
	self assert: (aFile contents includesSubstring: 'My own note').
	self
		assert: ((self imageRecordOf: aWorkSession) ownedFiles
				includesKey: '.claude/rules/scope-ui.md') not.
	^ aRow
]

{ #category : 'examples' }
GtLWorkbenchImageConfigurationExamples >> droppedScopeRemovesItsUnchangedFile [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.1 a file the writer no longer contributes (a scope dropped from the step''s writer) is removed at the next start when it is still as the image wrote it, and the image manifest forgets it: this replaces a client''s own clean-up of its scopes'>
	| aWorkSession aRun aFile |
	aWorkSession := self startedClientSession.
	aFile := aWorkSession agentFolder directory / '.claude' / 'rules'
			/ 'scope-ui.md'.
	self assert: aFile exists.
	(self writerOf: aWorkSession) scopes: #('parser').
	aRun := self restartImageOf: aWorkSession.
	self
		assert: (self rowOf: '.claude/rules/scope-ui.md' in: aRun) decision
		equals: #remove.
	self assert: aFile exists not.
	self
		assert: ((self imageRecordOf: aWorkSession) ownedFiles
				includesKey: '.claude/rules/scope-ui.md') not.
	^ self planOf: aRun
]

{ #category : 'examples' }
GtLWorkbenchImageConfigurationExamples >> editedFileIsKeptByDefault [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.1 decision 2: a file the image wrote and the user edited is kept at the next start by default (editedFiles #keep), and the row says so'>
	| aWorkSession aRun aFile |
	aWorkSession := self startedClientSession.
	aFile := aWorkSession agentFolder directory / '.claude' / 'rules'
			/ 'scope-parser.md'.
	(GtLAtomicFile on: aFile) write: '# Scope parser, my way'.
	aRun := self restartImageOf: aWorkSession.
	self
		assert: (self rowOf: '.claude/rules/scope-parser.md' in: aRun) decision
		equals: #keep.
	self assert: aFile contents equals: '# Scope parser, my way'.
	^ self planOf: aRun
]

{ #category : 'examples' }
GtLWorkbenchImageConfigurationExamples >> editedFileIsReplacedWithABackupWhenTheStepSaysSo [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.1 decision 2: with editedFiles #replace, a file the image wrote and the user edited is backed up next to the agent folder and written again at the next start; the step''s record keeps the choice'>
	| aWorkSession aStep aRun aFile theBackups |
	aWorkSession := self startedClientSession.
	aStep := aWorkSession spec startupSteps
			detect: [ :each | each isAgentConfigurationStep ].
	aStep editedFiles: #replace.
	self assert: (aStep asSpecDictionary at: 'editedFiles') equals: #replace.
	aFile := aWorkSession agentFolder directory / '.claude' / 'rules'
			/ 'scope-parser.md'.
	(GtLAtomicFile on: aFile) write: '# Scope parser, my way'.
	aRun := self restartImageOf: aWorkSession.
	self
		assert: (self rowOf: '.claude/rules/scope-parser.md' in: aRun) decision
		equals: #replace.
	self assert: aFile contents equals: '# Scope parser'.
	theBackups := aWorkSession agentFolder backupFiles
			select: [ :each | each basename = 'scope-parser.md' ].
	self assert: theBackups size equals: 1.
	self assert: theBackups first contents equals: '# Scope parser, my way'.
	^ theBackups first
]

{ #category : 'examples' }
GtLWorkbenchImageConfigurationExamples >> exporterSubscribesOnceToCodeChanges [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.17 the bootstrap exporter listens to the system''s code announcements once: forgetting its exports and exporting again does not add a subscription'>
	| aSaved theCounts aCount |
	aSaved := GtLPackageExporter classVarNamed: #Exports.
	aCount := [ (SystemAnnouncer uniqueInstance subscriptions subscriptions
			select: [ :each | each subscriber == GtLPackageExporter ]) size ].
	^ [ SystemAnnouncer uniqueInstance unsubscribe: GtLPackageExporter.
	GtLPackageExporter forgetExports.
	GtLPackageExporter exports.
	theCounts := OrderedCollection with: aCount value.
	2
		timesRepeat: [ GtLPackageExporter forgetExports.
			GtLPackageExporter exports.
			theCounts add: aCount value ].
	self assert: theCounts asArray equals: #(1 1 1).
	theCounts ] ensure: [ GtLPackageExporter classVarNamed: #Exports put: aSaved ]
]

{ #category : 'examples' }
GtLWorkbenchImageConfigurationExamples >> failedWriteKeepsItsErrorWhenTheRecordCannotBeSaved [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.1 when applying a plan fails halfway and saving the record fails too (the image manifest changed on disk since it was read), the error raised is the one of the write, and its text says that the record was not saved'>
	| aFileSystem aFolder aPlan anError |
	aFileSystem := FileSystem memory.
	aFolder := GtLAgentFolder
			directory: (aFileSystem / 'agent') ensureCreateDirectory.
	aFolder directory / 'blocked'
		writeStreamDo: [ :aStream | aStream nextPutAll: 'a file' ].
	aPlan := GtLAgentConfigurationPlan
			of: {GtLAgentFileContribution
						path: 'blocked/second.md'
						contents: '# Second'
						from: 'example'}
			for: (aFolder imageRecordFor: 'session-1' writer: 'example')
			editedFiles: #keep.
	aPlan rows.
	(GtLAtomicFile on: aFolder directory / GtLImageAgentFolderRecord fileName)
		writeJson: (OrderedDictionary new
				at: 'records' put: OrderedDictionary new;
				yourself).
	anError := [ aPlan applyAs: 'Example' vmSession: 'vm-1'.
		nil ] on: Error do: [ :each | each ].
	self assert: anError notNil.
	self
		assert: (anError messageText
				includesSubstring: '(the record of what was written was not saved: the manifest ').
	self assert: (anError messageText beginsWith: 'the manifest') not.
	^ anError
]

{ #category : 'examples' }
GtLWorkbenchImageConfigurationExamples >> failedWriteStillRecordsWhatWasWritten [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.1 when applying a plan fails halfway (here a contribution''s folder is a file), the image manifest is saved before the error goes on: the files already written stay the record''s, so the next start and Delete still know them'>
	| aFileSystem aFolder aPlan anError aRecord |
	aFileSystem := FileSystem memory.
	aFolder := GtLAgentFolder
			directory: (aFileSystem / 'agent') ensureCreateDirectory.
	aFolder directory / 'blocked'
		writeStreamDo: [ :aStream | aStream nextPutAll: 'a file' ].
	aPlan := GtLAgentConfigurationPlan
			of: {GtLAgentFileContribution
						path: 'first.md'
						contents: '# First'
						from: 'example'.
					GtLAgentFileContribution
						path: 'blocked/second.md'
						contents: '# Second'
						from: 'example'}
			for: (aFolder imageRecordFor: 'session-1' writer: 'example')
			editedFiles: #keep.
	anError := [ aPlan applyAs: 'Example' vmSession: 'vm-1'.
		nil ] on: Error do: [ :each | each ].
	self assert: anError notNil.
	aRecord := (GtLAgentFolder directory: aFolder directory)
			imageRecordFor: 'session-1'
			writer: 'example'.
	self assert: (aRecord ownsFile: 'first.md').
	self assert: (aRecord ownsFile: 'blocked/second.md') not.
	self assert: aRecord vmSessionId equals: 'vm-1'.
	^ aRecord
]

{ #category : 'examples' }
GtLWorkbenchImageConfigurationExamples >> failingBuiltInWriterDoesNotStopTheImage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.18 a failure of the built-in writer (here the user''s .claude/settings.json is not valid JSON) shows in the image''s status and the step''s trace but does not stop the image, as the manager''s own configuration never blocks a start; a client''s writer stays fatal'>
	| aWorkbench aWorkSession aStep aRun anEntry aClient |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkSession := self create: (self sessionImageRequestIn: aWorkbench).
	aStep := aWorkSession spec startupSteps last.
	self assert: aStep isFatal not.
	(GtLAtomicFile
		on: aWorkSession agentFolder directory / '.claude' / 'settings.json')
		write: '{ "hooks": { , }'.
	aRun := (GtLWorkbenchSessionExamples new
			startupRunOn: aWorkSession directory
			environment: (GtLFakeSessionImageEnvironment failingOn: #()))
			vmSessionId: 'vm-session-2';
			yourself.
	aRun runOnce.
	self assert: aRun status isReady.
	anEntry := aRun status steps
			detect: [ :each | (each at: 'label') = aStep label ].
	self assert: (anEntry at: 'state') equals: #failed.
	self assert: (anEntry at: 'fatal') not.
	self assert: ((anEntry at: 'message') includesSubstring: 'not valid JSON').
	aClient := GtLWriteAgentConfigurationStep writer: self clientWriter.
	self assert: aClient isFatal.
	^ anEntry
]

{ #category : 'fixtures' }
GtLWorkbenchImageConfigurationExamples >> filesOf: aDirectory [
	"Relative path -> contents of every file of the folder but the manifests, which say who wrote what."

	^ (((aDirectory allFiles
		reject: [ :each | 
			{GtLAgentFolder manifestFileName.
				GtLImageAgentFolderRecord fileName} includes: each basename ])
		collect: [ :each | (each relativeTo: aDirectory) fullName -> each contents ])
		asSortedCollection: [ :a :b | a key <= b key ]) asArray
]

{ #category : 'examples' }
GtLWorkbenchImageConfigurationExamples >> folderDeliveryKeepsTheServersTheImageWrote [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.18 agent-workbench/request-9.3 when the session image writes the agent folder and the agents get their servers from the folder''s .mcp.json, the image writes its own MCP server with the port it bound and enables it; a launch keeps that entry as the folder''s own and the work session''s delivery group writes none of it'>
	| aWorkbench aRequest aWorkSession aPort aRun aBound anEntry |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aRequest := self sessionImageRequestIn: aWorkbench.
	self assert: (aRequest useMcpDeliveryChoice: #agentFolder) lastRefusal isNil.
	aWorkSession := self create: aRequest.
	aPort := (aWorkSession spec serviceNamed: 'mcp') port.
	aRun := self
			startImageOf: aWorkSession
			failingOn: {aPort}
			vmSession: 'vm-session-1'.
	aBound := aRun status boundPorts at: 'mcp'.
	anEntry := ((self jsonOf: aWorkSession at: '.mcp.json') at: 'mcpServers')
			at: 'gtoolkit'.
	self
		assert: anEntry
		equals: (GtLSessionImageMcpServer
				claudeEntryAt: 'http://localhost:' , aBound printString , '/').
	self
		assert: ((self jsonOf: aWorkSession at: '.claude/settings.local.json')
				at: 'enabledMcpjsonServers') asArray
		equals: #('gtoolkit').
	self assert: aWorkSession stopAgent isDone.
	self assert: (aWorkSession launchAgent: 'Next task') isDone.
	self
		assert: ((GtLWorkbenchExamples new prepareLaunchMessageOf: aWorkSession)
				endsWith: 'gtoolkit (the folder''s own, kept)').
	self
		assert: (((self jsonOf: aWorkSession at: '.mcp.json') at: 'mcpServers') at: 'gtoolkit')
		equals: anEntry.
	self
		assert: ((self folderOf: aWorkSession) groupNamed: 'mcpDelivery/' , aWorkSession name)
				settingsKeys isEmpty.
	^ aWorkSession
]

{ #category : 'fixtures' }
GtLWorkbenchImageConfigurationExamples >> folderOf: aWorkSession [
	"The agent folder as the manager reads it from disk now."

	^ GtLAgentFolder directory: aWorkSession agentFolder directory
]

{ #category : 'fixtures' }
GtLWorkbenchImageConfigurationExamples >> folderWrittenBy: aChoice kind: anAgentKindOrNil [
	"The files of a new agent folder of the fake profile with a settings part, written by the manager at Create or by the session image at its start, for the Claude agent or anAgentKindOrNil."

	| aWorkbench aRequest aWorkSession |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	anAgentKindOrNil ifNotNil: [ :aKind | aRequest draftSpec agentKind: aKind ].
	aRequest draftSpec configurationParts
		add: (GtLSettingsPart
				settings: (OrderedDictionary new
						at: 'permissions'
							put: (OrderedDictionary new
									at: 'allow' put: #('Bash(git status)');
									yourself);
						at: 'includeCoAuthoredBy' put: false;
						at: 'hooks'
							put: (OrderedDictionary new
									at: 'Stop'
										put: {OrderedDictionary new
													at: 'hooks'
														put: {OrderedDictionary new
																	at: 'type' put: 'command';
																	at: 'command' put: 'echo the part''s own Stop hook';
																	yourself};
													yourself};
									yourself);
						yourself)).
	self assert: (aRequest useAgentConfigurationSourceChoice: aChoice) lastRefusal isNil.
	aWorkSession := self create: aRequest.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchImageConfigurationExamples >> freshImageBootstrapsTheWriterPackage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.1 the bootstrap packages of a fresh session image include the package of a step''s writer (a sub-strategy of a session-package step), and the step and its writer round-trip through session.json by their types'>
	| aSpec aStep aReadBack |
	aSpec := GtLWorkbenchSessionExamples new descriptor spec.
	aSpec startupSteps
		removeAll: (aSpec startupSteps
				reject: [ :each | each class package name = 'Gt4Llm-Workbench-Session' ]).
	self assert: (aSpec bootstrapPackages includes: 'Gt4Llm-Workbench') not.
	aStep := GtLWriteAgentConfigurationStep writer: self clientWriter.
	aSpec startupSteps add: aStep.
	self assert: (aSpec bootstrapPackages includes: 'Gt4Llm-Workbench').
	self
		assert: aStep asSpecDictionary
		equals: {'type' -> 'writeAgentConfiguration'.
				'writer'
					-> {'type' -> 'example.renderedFolder'.
							'scopes' -> #('parser' 'ui')} asOrderedDictionary} asOrderedDictionary.
	aReadBack := GtLWorkSessionSpec
			fromDictionary: (GtLAtomicFile jsonFromString: aSpec jsonString).
	self
		assert: aReadBack startupSteps last writer scopes asArray
		equals: #('parser' 'ui').
	self assert: aReadBack startupSteps last editedFiles equals: #keep.
	^ aReadBack
]

{ #category : 'examples' }
GtLWorkbenchImageConfigurationExamples >> hooksTheImageWritesReachTheManager [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.18 the hook contract does not depend on who writes the hooks: the Stop hook the session image wrote names the manager''s registry and the launch id variable GTL_WORKBENCH_LAUNCH_ID with the same command the manager writes, and a record written where that command writes it reaches the work session (its last answer)'>
	| aWorkbench aWorkSession aCommand aFile |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkSession := self create: (self sessionImageRequestIn: aWorkbench).
	self
		startImageOf: aWorkSession
		failingOn: #()
		vmSession: 'vm-session-1'.
	aCommand := ((((self jsonOf: aWorkSession at: '.claude/settings.json')
			at: 'hooks') at: 'Stop') first at: 'hooks') first at: 'command'.
	self
		assert: aCommand
		equals: (aWorkSession spec agentKind hookCommandFor: 'stop' in: aWorkSession).
	aFile := aWorkbench layout root fileSystem
			referenceTo: (self
					recordFileOf: 'stop'
					named: aCommand
					for: aWorkSession currentRun).
	self assert: aFile parent equals: aWorkbench layout registryDirectory.
	aFile parent ensureCreateDirectory.
	(GtLAtomicFile on: aFile)
		writeJson: (Dictionary new
				at: 'last_assistant_message' put: 'READY';
				yourself).
	aWorkbench monitor tick.
	self assert: aWorkSession lastAnswer text equals: 'READY'.
	^ aWorkSession lastAnswer
]

{ #category : 'examples' }
GtLWorkbenchImageConfigurationExamples >> identicalEntriesOfTwoSessionImagesAreOwnedByBoth [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.1 two work sessions whose session images write one user''s folder the same (instructions file, Claude settings keys, hooks) both own what they write: the Delete of the first leaves all of it to the second, and the Delete of the second takes it out, leaving the user''s folder as it was'>
	| anExamples aWorkbench aFolder theSessions aSecondRecord aFirstDelete |
	anExamples := GtLWorkbenchExamples new.
	aWorkbench := anExamples memoryWorkbench.
	aFolder := anExamples usersFolderIn: aWorkbench files: OrderedDictionary new.
	theSessions := #('A' 'B')
			collect: [ :aTitle | 
				| aRequest |
				aRequest := self sessionImageRequestIn: aWorkbench.
				aRequest title: aTitle.
				aRequest useExistingAgentFolder: aFolder fullName.
				self
					assert: aRequest validate isEmpty
					description: [ aRequest validate printString ].
				self create: aRequest ].
	aSecondRecord := [ (GtLAgentFolder directory: aFolder)
			imageRecordFor: theSessions second name
			writer: 'workbench' ].
	self assert: (aSecondRecord value ownsFile: 'CLAUDE.md').
	self
		assert: (aSecondRecord value ownsKey: 'env.AWS_REGION' in: '.claude/settings.local.json').
	theSessions first stopAgent.
	theSessions first stopImage.
	aFirstDelete := theSessions first delete.
	self assert: aFirstDelete isDone.
	self
		assert: (aFirstDelete steps detect: [ :each | each label = 'Agent folder' ]) message
		equals: 'kept: ' , theSessions second name , ' uses the folder'.
	self assert: (aFolder / 'CLAUDE.md') exists.
	self
		assert: (((GtLAtomicFile on: aFolder / '.claude' / 'settings.local.json') readJson
				at: 'env') includesKey: 'AWS_REGION').
	self
		assert: (((GtLAtomicFile on: aFolder / '.claude' / 'settings.json') readJson at: 'hooks')
				includesKey: 'Stop').
	self
		assert: ((GtLAgentFolder directory: aFolder) imageRecords
				collect: [ :each | each workSessionName ]) asArray
		equals: {theSessions second name}.
	theSessions second stopAgent.
	theSessions second stopImage.
	self assert: theSessions second delete isDone.
	self
		assert: aFolder allFiles isEmpty
		description: [ aFolder allFiles printString ].
	^ aFolder
]

{ #category : 'examples' }
GtLWorkbenchImageConfigurationExamples >> imageConfigurationKeepsTheWorkbenchHooks [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.1 agent-workbench/request-7.2 the client''s SessionStart hook joins the workbench''s in .claude/settings.json (each writer owns its own element of the list), and the next start in another VM session, on the same ports, changes nothing: every row of its plan is unchanged or kept'>
	| aWorkbench aWorkSession aPort aSecond theHooks |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkSession := self
			create: (self requestIn: aWorkbench writer: self clientWriter).
	aPort := (aWorkSession spec serviceNamed: 'mcp') port.
	self
		startImageOf: aWorkSession
		failingOn: {aPort}
		vmSession: 'vm-session-1'.
	theHooks := ((self jsonOf: aWorkSession at: '.claude/settings.json')
			at: 'hooks') at: 'SessionStart'.
	self assert: theHooks size equals: 2.
	self
		assert: theHooks first
		equals: (aWorkSession spec agentKind
				hookElementFor: 'SessionStart'
				registry: aWorkbench layout registryDirectory fullName
				shell: GtLPosixShell new).
	self
		assert: (((theHooks last at: 'hooks') first at: 'command')
				endsWith: '/.claude/hooks/client.sh').
	aSecond := self
			startImageOf: aWorkSession
			failingOn: {aPort}
			vmSession: 'vm-session-2'.
	self assert: (self planOf: aSecond) changedRows isEmpty.
	self
		assert: ((self planOf: aSecond) rows collect: [ :each | each decision ]) asSet
		equals: #(#unchanged #keep) asSet.
	self
		assert: (((self jsonOf: aWorkSession at: '.claude/settings.json') at: 'hooks')
				at: 'SessionStart') size
		equals: 2.
	^ self planOf: aSecond
]

{ #category : 'fixtures' }
GtLWorkbenchImageConfigurationExamples >> imageRecordOf: aWorkSession [
	"The record the work session's first step that writes the agent configuration keeps in the image manifest, as the manager reads it from disk now."

	^ (self folderOf: aWorkSession)
		imageRecordFor: aWorkSession name
		writer: (self writerOf: aWorkSession) class jsonType
]

{ #category : 'examples' }
GtLWorkbenchImageConfigurationExamples >> imageWritesTheClientConfigurationAtStartup [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.1 a client''s writer runs in the session image at every start (GtLWriteAgentConfigurationStep) after its MCP service is bound: its .mcp.json names the port the image bound (here the allocated one is taken), its files are written and relocated from the scratch folder, a file the manager wrote at Create (CLAUDE.md) is kept as the manager''s, and the image''s own manifest lists, in the record of this work session and writer, what it owns and who wrote it'>
	| aWorkbench aWorkSession aPort aRun aBound aFolder aRecord |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkSession := self
			create: (self requestIn: aWorkbench writer: self clientWriter).
	aPort := (aWorkSession spec serviceNamed: 'mcp') port.
	aRun := self
			startImageOf: aWorkSession
			failingOn: {aPort}
			vmSession: 'vm-session-1'.
	aBound := aRun status boundPorts at: 'mcp'.
	self assert: aBound ~= aPort.
	self
		assert: ((((self jsonOf: aWorkSession at: '.mcp.json') at: 'mcpServers') at: 'gt-image')
				at: 'url')
		equals: 'http://localhost:' , aBound printString , '/'.
	aFolder := self folderOf: aWorkSession.
	aRecord := self imageRecordOf: aWorkSession.
	self
		assert: aRecord ownedFiles keys asSet
		equals: #('.claude/rules/session.md' '.claude/rules/scope-parser.md' '.claude/rules/scope-ui.md' '.claude/hooks/client.sh' '.mcp.json' '.claude/settings.json' '.claude/settings.local.json')
				asSet.
	self
		assert: ((aFolder directory / '.claude' / 'hooks' / 'client.sh') contents
				includesSubstring: (aFolder directory / '.claude' / 'hooks' / 'client.log') fullName).
	self assert: (self rowOf: 'CLAUDE.md' in: aRun) decision equals: #keep.
	self
		assert: (self rowOf: 'CLAUDE.md' in: aRun) reason
		equals: 'kept: written by the manager'.
	self assert: (aFolder configuration ownedFiles at: 'CLAUDE.md') ~= 'merged'.
	self assert: aRecord writer equals: 'Example client configuration'.
	self assert: aRecord vmSessionId equals: 'vm-session-1'.
	self assert: aRecord name equals: aWorkSession name , '/example.renderedFolder'.
	self assert: (aFolder directory / GtLImageAgentFolderRecord fileName) exists.
	self
		assert: (aFolder records collect: [ :each | each writtenByText ]) asArray
		equals: {'the manager'.
				'the session image (' , aWorkSession name , ', example.renderedFolder)'}.
	self
		assert: (aRecord otherRecords collect: [ :each | each name ]) asArray
		equals: #('configuration').
	^ aFolder
]

{ #category : 'examples' }
GtLWorkbenchImageConfigurationExamples >> imageWritesTheServiceTheLaunchUses [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.18 agent-workbench/request-9.3 with the folder''s .mcp.json delivering the servers, the session image writes the MCP service a launch gives the agents (the first they get, the manager''s rule too), not every MCP service of the image: an MCP service added later with the same server name does not take its key, and the launch keeps the image''s entry'>
	| aWorkbench aRequest aWorkSession aService aRun theRows anEntry |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aRequest := self sessionImageRequestIn: aWorkbench.
	self assert: (aRequest useMcpDeliveryChoice: #agentFolder) lastRefusal isNil.
	aWorkSession := self create: aRequest.
	aService := aWorkSession addMcpService.
	self
		assert: (aService spec serverNameFor: aService spec port)
		equals: 'gtoolkit'.
	aRun := self
			startImageOf: aWorkSession
			failingOn: #()
			vmSession: 'vm-session-2'.
	theRows := (self planOf: aRun) rows select: [ :each | each path = '.mcp.json' ].
	self
		assert: (theRows collect: [ :each | each keyText ]) asArray
		equals: #('mcpServers.gtoolkit').
	anEntry := ((self jsonOf: aWorkSession at: '.mcp.json') at: 'mcpServers')
			at: 'gtoolkit'.
	self
		assert: (anEntry at: 'url')
		equals: 'http://localhost:' , (aRun status boundPorts at: 'mcp') printString , '/'.
	self assert: aWorkSession stopAgent isDone.
	self assert: (aWorkSession launchAgent: 'Next task') isDone.
	self assert: aWorkSession currentRun mcpServiceNames asArray equals: #('mcp').
	self
		assert: (((self jsonOf: aWorkSession at: '.mcp.json') at: 'mcpServers') at: 'gtoolkit')
		equals: anEntry.
	^ theRows
]

{ #category : 'fixtures' }
GtLWorkbenchImageConfigurationExamples >> jsonOf: aWorkSession at: aRelativePath [
	^ (GtLAtomicFile
		on: (aWorkSession agentFolder directory resolveString: aRelativePath))
		readJson
]

{ #category : 'examples' }
GtLWorkbenchImageConfigurationExamples >> launchOnAnotherServiceIsRefusedWhenTheImageWritesTheFolder [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.18 agent-workbench/request-9.3 when the session image writes the agent folder and the folder''s .mcp.json delivers the servers, the image''s entry is for the MCP service the agents get by default: a launch on another service (Launch on, the send-prompt tool''s mcpServiceName, a resume of a run on it) is refused with the reason and the suggestion to deliver through the run''s own file, before any run is recorded; the default service launches'>
	| aWorkbench aRequest aWorkSession aRun anOperation theRuns aToolLaunch |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aRequest := self sessionImageRequestIn: aWorkbench.
	self assert: (aRequest useMcpDeliveryChoice: #agentFolder) lastRefusal isNil.
	aWorkSession := self create: aRequest.
	aWorkSession addMcpService.
	aRun := self
			startImageOf: aWorkSession
			failingOn: #()
			vmSession: 'vm-session-2'.
	self assert: aWorkSession stopAgent isDone.
	theRuns := aWorkSession currentConversation runs size.
	anOperation := aWorkSession launchAgent: 'Next task' onMcpServiceNamed: 'mcp-2'.
	self assert: anOperation isDone not.
	self
		assert: (anOperation summary
				includesSubstring: 'the session image writes the agent folder''s .mcp.json with its service mcp only').
	self assert: (anOperation summary includesSubstring: 'the run''s own file').
	self assert: aWorkSession currentConversation runs size equals: theRuns.
	aToolLaunch := GtLSendPromptTool new
			launchFrom: {'prompt' -> 'Next task'.
					'newConversation' -> true.
					'mcpServiceName' -> 'mcp-2'} asDictionary.
	self
		assert: ([ aToolLaunch mcpServiceNamesIn: aWorkSession.
			nil ] on: Error do: [ :anError | anError messageText ])
		equals: (aWorkSession spec agentKind mcpDelivery
				refusalOfImageServices: #('mcp-2')
				in: aWorkSession).
	self
		assert: (aWorkSession launchAgent: 'Next task' onMcpServiceNamed: 'mcp') isDone.
	self assert: aWorkSession currentRun mcpServiceNames asArray equals: #('mcp').
	^ anOperation
]

{ #category : 'examples' }
GtLWorkbenchImageConfigurationExamples >> mixedWritersOnOneFolderAreRefused [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.18 one agent folder has one writer of the workbench''s configuration: a work session whose manager writes a folder that another work session''s session image writes is refused by the New session form, with the reason, and so is the reverse'>
	| anExamples aWorkbench aFolder aRequest theProblems |
	anExamples := GtLWorkbenchExamples new.
	aWorkbench := anExamples memoryWorkbench.
	aFolder := anExamples usersFolderIn: aWorkbench files: OrderedDictionary new.
	aRequest := self sessionImageRequestIn: aWorkbench.
	aRequest useExistingAgentFolder: aFolder fullName.
	self create: aRequest.
	aRequest := anExamples requestIn: aWorkbench.
	aRequest useExistingAgentFolder: aFolder fullName.
	theProblems := aRequest validate
			select: [ :each | each source = 'Agent folder' ].
	self assert: theProblems size equals: 1.
	self
		assert: (theProblems first text
				includesSubstring: 'with its configuration written by the session image, at every start').
	self assert: (aRequest useAgentConfigurationSourceChoice: #sessionImage) lastRefusal isNil.
	self
		assert: (aRequest validate select: [ :each | each source = 'Agent folder' ]) isEmpty.
	^ theProblems
]

{ #category : 'examples' }
GtLWorkbenchImageConfigurationExamples >> nextStartWritesWhatTheWriterGivesNow [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.1 the image writes at every start what its writer gives now, with the code and the descriptor it runs with (here the title changed in the manager): a file it wrote and nobody edited is written again, so the writer of the copy wins after an update'>
	| aWorkSession aRun aFile |
	aWorkSession := self startedClientSession.
	aFile := aWorkSession agentFolder directory / '.claude' / 'rules'
			/ 'session.md'.
	self assert: (aFile contents endsWith: 'Fix the debugger').
	self assert: (aWorkSession rename: 'Fix the debugger, part two') isNil.
	aRun := self restartImageOf: aWorkSession.
	self
		assert: (self rowOf: '.claude/rules/session.md' in: aRun) decision
		equals: #write.
	self assert: (aFile contents endsWith: 'Fix the debugger, part two').
	self
		assert: ((self planOf: aRun) changedRows collect: [ :each | each path ]) asArray
		equals: #('.claude/rules/session.md').
	^ self planOf: aRun
]

{ #category : 'examples' }
GtLWorkbenchImageConfigurationExamples >> pageEditsReachTheFolderTheImageWrites [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.18 agent-workbench/request-4.14 when the session image writes the agent folder, the manager reads the instructions page again at Start and at Refresh configuration and writes the parts so resolved into session.json before the image writes: an edit of the page reaches CLAUDE.md, while the spec keeps its snapshot'>
	| aWorkbench aRequest aPage aWorkSession aRun anAction aPlan aDigest |
	aWorkbench := GtLWorkbenchInstructionsExamples new workbenchWithARulesPage.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	self assert: (aRequest useAgentConfigurationSourceChoice: #sessionImage) lastRefusal isNil.
	aPage := aRequest createInstructionsPage.
	aWorkSession := (aWorkbench create: aRequest) workSession.
	aDigest := aWorkSession spec configurationDigest.
	aRun := self
			startImageOf: aWorkSession
			failingOn: #()
			vmSession: 'vm-session-2'.
	self answerRefreshesOf: aWorkSession by: aRun.
	aPage page addSnippet: (LeTextSnippet string: 'Explain each change.').
	anAction := GtLWorkbenchExamples new refreshActionOf: aWorkSession.
	aPlan := anAction plan.
	self
		assert: ((aPlan steps detect: [ :each | each label = 'Rewrite in the session image' ])
				intent includesSubstring: 'CLAUDE.md').
	anAction confirm: aPlan.
	self assert: aPlan isDone description: [ aPlan summary ].
	self
		assert: ((aWorkSession agentFolder directory / 'CLAUDE.md') contents
				includesSubstring: 'Explain each change.').
	aPage page addSnippet: (LeTextSnippet string: 'Run the examples first.').
	self assert: aWorkSession stopAgent isDone.
	self assert: aWorkSession stopImage isDone.
	self
		assert: aWorkSession startImage isDone
		description: [ aWorkSession lastOutcome printString ].
	self
		assert: ((aWorkSession agentFolder directory / 'CLAUDE.md') contents
				includesSubstring: 'Run the examples first.').
	self assert: aWorkSession spec configurationDigest equals: aDigest.
	^ aWorkSession
]

{ #category : 'fixtures' }
GtLWorkbenchImageConfigurationExamples >> planOf: aRun [
	"The plan of the run's step that writes the agent configuration."

	^ aRun keptObjects detect: [ :each | each class = GtLAgentConfigurationPlan ]
]

{ #category : 'fixtures' }
GtLWorkbenchImageConfigurationExamples >> recordFileOf: anEvent named: aCommand for: aRun [
	"The file the hook command writes for a run of the launch, as /bin/sh would expand it: the registry folder it names, the launch id from GTL_WORKBENCH_LAUNCH_ID, the event, a time and a pid."

	| aPattern |
	aPattern := ((aCommand copyAfter: $") copyUpTo: $")
			copyUpToSubstring: '.$(date'.
	self
		assert: (aPattern includesSubstring: '${GTL_WORKBENCH_LAUNCH_ID:-none}.' , anEvent).
	^ (aPattern
		copyReplaceAll: '${GTL_WORKBENCH_LAUNCH_ID:-none}'
		with: aRun launchId) , '.1765400000-42.json'
]

{ #category : 'examples' }
GtLWorkbenchImageConfigurationExamples >> refreshConfigurationAsksTheRunningImage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.1 decision 4: Refresh configuration of a running work session whose image writes the agent configuration asks the image through the control channel: the dry run''s rows are the intent of the step "Rewrite in the session image" (here a rule file the user deleted is written again), then the image writes, with its own code; the manager writes none of the image''s files'>
	| aWorkSession aRun aFile anAction aPlan aStep |
	aWorkSession := self startedClientSession.
	aRun := self
			startImageOf: aWorkSession
			failingOn: #()
			vmSession: 'vm-session-2'.
	self answerRefreshesOf: aWorkSession by: aRun.
	aFile := aWorkSession agentFolder directory / '.claude' / 'rules'
			/ 'scope-ui.md'.
	aFile delete.
	anAction := GtLWorkbenchExamples new refreshActionOf: aWorkSession.
	aPlan := anAction plan.
	aStep := aPlan steps
			detect: [ :each | each label = 'Rewrite in the session image' ].
	self
		assert: (aStep intent
				includesSubstring: 'write .claude/rules/scope-ui.md: removed since the session image wrote it').
	self assert: aFile exists not.
	anAction confirm: aPlan.
	self assert: aPlan isDone description: [ aPlan summary ].
	self assert: aFile contents equals: '# Scope ui'.
	self
		assert: (aWorkSession controlChannel evaluations
				select: [ :each | each includesSubstring: 'rewriteAgentConfigurationDryRun:' ])
				asArray
		equals: {GtLStartupRun sourceToRewriteAgentConfigurationDryRun: true.
				GtLStartupRun sourceToRewriteAgentConfigurationDryRun: false}.
	^ aPlan
]

{ #category : 'examples' }
GtLWorkbenchImageConfigurationExamples >> refreshLeavesTheSessionImagesConfigurationToTheImage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.18 Refresh configuration of a work session whose session image writes the agent folder has no step of the manager''s: the session image writes it again'>
	| aWorkSession aPlan |
	aWorkSession := self
			create: (self sessionImageRequestIn: GtLWorkbenchExamples new memoryWorkbench).
	self
		startImageOf: aWorkSession
		failingOn: #()
		vmSession: 'vm-session-1'.
	self assert: aWorkSession stopAgent isDone.
	self assert: aWorkSession stopImage isDone.
	aPlan := (GtLWorkbenchExamples new refreshActionOf: aWorkSession) plan.
	self
		assert: (aPlan steps collect: [ :each | each label ]) asArray
		equals: #('Rewrite in the session image').
	^ aPlan
]

{ #category : 'examples' }
GtLWorkbenchImageConfigurationExamples >> refreshOfAStoppedImageWritesAtTheNextStart [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.1 agent-workbench/request-9.18 Refresh configuration of a stopped work session whose image writes the agent configuration asks nothing: its step says the image writes it at its next start; that start writes again a file the user deleted, but not a hook the user removed'>
	| aWorkSession anInstructions hasStop anAction aPlan |
	aWorkSession := self
			create: (self sessionImageRequestIn: GtLWorkbenchExamples new memoryWorkbench).
	self assert: aWorkSession stopAgent isDone.
	self assert: aWorkSession stopImage isDone.
	anInstructions := aWorkSession agentFolder directory / 'CLAUDE.md'.
	anInstructions delete.
	hasStop := [ ((self jsonOf: aWorkSession at: '.claude/settings.json')
			at: 'hooks') includesKey: 'Stop' ].
	self removeTheStopHookOf: aWorkSession.
	anAction := GtLWorkbenchExamples new refreshActionOf: aWorkSession.
	aPlan := anAction plan.
	self
		assert: (aPlan steps collect: [ :each | each label ]) asArray
		equals: #('Rewrite in the session image').
	self
		assert: aPlan steps first intent
		equals: 'the session image is not running: it writes the agent configuration at its next start, without writing again the keys and list elements the user removed'.
	anAction confirm: aPlan.
	self assert: aPlan isDone description: [ aPlan summary ].
	self
		assert: aPlan steps first message
		equals: 'the session image writes it at its next start'.
	self assert: anInstructions exists not.
	self restartImageOf: aWorkSession.
	self assert: anInstructions exists.
	self assert: hasStop value not.
	^ aPlan
]

{ #category : 'examples' }
GtLWorkbenchImageConfigurationExamples >> refreshThroughTheImageRestoresARemovedHook [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.18 agent-workbench/request-9.1 when the session image writes the agent folder, Refresh configuration through the control channel writes again a workbench hook the user removed, as the manager''s Refresh does, and its intent says so; a start of the image does not, as the manager''s Create does not'>
	| aWorkbench aWorkSession aRun aJson hasStop anAction aPlan aStep |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkSession := self create: (self sessionImageRequestIn: aWorkbench).
	hasStop := [ ((self jsonOf: aWorkSession at: '.claude/settings.json')
			at: 'hooks') includesKey: 'Stop' ].
	self assert: hasStop value.
	aJson := self jsonOf: aWorkSession at: '.claude/settings.json'.
	(aJson at: 'hooks') removeKey: 'Stop'.
	(GtLAtomicFile
		on: aWorkSession agentFolder directory / '.claude' / 'settings.json')
		writeJson: aJson.
	aRun := self
			startImageOf: aWorkSession
			failingOn: #()
			vmSession: 'vm-session-2'.
	self assert: hasStop value not.
	self answerRefreshesOf: aWorkSession by: aRun.
	anAction := GtLWorkbenchExamples new refreshActionOf: aWorkSession.
	aPlan := anAction plan.
	aStep := aPlan steps
			detect: [ :each | each label = 'Rewrite in the session image' ].
	self
		assert: aStep intent
		equals: 'the session image writes its configuration again, also the keys and list elements the user removed since it wrote them: write .claude/settings.json hooks.Stop: 1 removed since the session image added it'.
	anAction confirm: aPlan.
	self assert: aPlan isDone description: [ aPlan summary ].
	self assert: hasStop value.
	^ aPlan
]

{ #category : 'fixtures' }
GtLWorkbenchImageConfigurationExamples >> removeTheStopHookOf: aWorkSession [
	"As the user does it: the Stop hook goes from the agent folder's .claude/settings.json."

	| aJson |
	aJson := self jsonOf: aWorkSession at: '.claude/settings.json'.
	(aJson at: 'hooks') removeKey: 'Stop'.
	(GtLAtomicFile
		on: aWorkSession agentFolder directory / '.claude' / 'settings.json')
		writeJson: aJson
]

{ #category : 'fixtures' }
GtLWorkbenchImageConfigurationExamples >> requestIn: aWorkbench writer: aWriter [
	"A request of the fake profile whose image writes the agent configuration with aWriter, after the step that starts its MCP service."

	| aRequest |
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	aRequest draftSpec startupSteps
		add: (GtLWriteAgentConfigurationStep writer: aWriter).
	^ aRequest
]

{ #category : 'fixtures' }
GtLWorkbenchImageConfigurationExamples >> restartImageOf: aWorkSession [
	"The manager writes the descriptor of the changed spec, then the image starts again."

	aWorkSession writeDescriptor.
	^ self
		startImageOf: aWorkSession
		failingOn: #()
		vmSession: 'vm-session-2'
]

{ #category : 'fixtures' }
GtLWorkbenchImageConfigurationExamples >> rowOf: aPath in: aRun [
	^ (self planOf: aRun) rows
		detect: [ :each | each path = aPath and: [ each keyText isNil ] ]
]

{ #category : 'fixtures' }
GtLWorkbenchImageConfigurationExamples >> sessionImageRequestIn: aWorkbench [
	"A request of the fake profile whose session image writes the workbench's own configuration."

	| aRequest |
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	self assert: (aRequest useAgentConfigurationSourceChoice: #sessionImage) lastRefusal isNil.
	^ aRequest
]

{ #category : 'examples' }
GtLWorkbenchImageConfigurationExamples >> sessionImageWritesTheWorkbenchConfiguration [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.18 when the session image writes the agent folder, Create writes none of the workbench''s configuration and the spec gets a step of the built-in writer after the steps that start its services (its package is bootstrapped); at its start (the fake image writes as it starts, before the launch) the image writes what the manager would have written: the instructions, the hooks, the setup''s keys, in the record of the work session and the built-in writer; the Claude settings view says the session image wrote them'>
	| aWorkbench anOperation aWorkSession aFolder theStates theHooks |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	anOperation := aWorkbench create: (self sessionImageRequestIn: aWorkbench).
	self assert: anOperation isDone description: [ anOperation summary ].
	aWorkSession := anOperation workSession.
	self
		assert: (anOperation steps detect: [ :each | each label = 'Prepare agent folder' ])
				message
		equals: 'created: the session image writes the configuration at every start'.
	self assert: aWorkSession spec startupSteps last writesBuiltInConfiguration.
	self assert: (aWorkSession spec bootstrapPackages includes: 'Gt4Llm-Workbench').
	self assert: aWorkSession spec agentConfigurationProblems isEmpty.
	aFolder := self folderOf: aWorkSession.
	self assert: aFolder configuration isEmpty.
	self
		assert: (self imageRecordOf: aWorkSession) writer
		equals: 'the built-in configuration'.
	self
		assert: ((self imageRecordOf: aWorkSession) ownedFiles includesKey: 'CLAUDE.md').
	self
		assert: (aFolder directory / 'CLAUDE.md') contents
		equals: (aWorkSession spec configurationParts
				detect: [ :each | each class = GtLInstructionsPart ]) fileText
				withUnixLineEndings.
	theHooks := (self jsonOf: aWorkSession at: '.claude/settings.json') at: 'hooks'.
	self
		assert: theHooks keys asArray
		equals: aWorkSession spec agentKind installedHookEvents asArray.
	aWorkSession spec agentKind installedHookEvents
		do: [ :anEvent | 
			self
				assert: (theHooks at: anEvent) asArray
				equals: {aWorkSession spec agentKind
							hookElementFor: anEvent
							registry: aWorkbench layout registryDirectory fullName
							shell: GtLPosixShell new} ].
	theStates := (aWorkSession gtClaudeSettingsFor: GtPhlowEmptyView new)
			itemsProviderComputation value
			collect: [ :each | (aWorkSession settingsRecordOf: each) stateOfSettingsEntry: each ].
	self assert: theStates asSet equals: {'as the session image wrote it'} asSet.
	self
		assert: aWorkSession configurationRecord writtenByText
		equals: 'the session image (' , aWorkSession name , ', workbench)'.
	^ aFolder
]

{ #category : 'fixtures' }
GtLWorkbenchImageConfigurationExamples >> sessionOn: aFolder in: aWorkbench scopes: theScopes [
	| aRequest |
	aRequest := self
			requestIn: aWorkbench
			writer: (GtLExampleImageConfigurationWriter scopes: theScopes).
	aRequest useExistingAgentFolder: aFolder fullName.
	self
		assert: aRequest validate isEmpty
		description: [ aRequest validate printString ].
	^ self create: aRequest
]

{ #category : 'examples' }
GtLWorkbenchImageConfigurationExamples >> sharedEntryWrittenAnewBelongsToItsWriter [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.1 a file or key two session image records wrote the same is shared (the second''s row says so); when one of them writes it otherwise, the other no longer owns it and keeps it as written by the first, as for entries that differ from the start: the first keeps them'>
	| aFolder aFirst aSecond aPlanOf theSecondRows theAgainRows |
	aFolder := GtLAgentFolder
			directory: (FileSystem memory / 'agent') ensureCreateDirectory.
	aPlanOf := [ :aRecord :aText | 
		GtLAgentConfigurationPlan
			of: {GtLAgentFileContribution
						path: 'notes.md'
						contents: aText
						from: 'example'.
					GtLClaudeSettingsEntry
						inFile: '.claude/settings.local.json'
						keys: #('env' 'NOTES')
						value: aText
						from: 'example'}
			for: aRecord
			editedFiles: #keep ].
	aFirst := aFolder imageRecordFor: 'session-1' writer: 'example'.
	aSecond := aFolder imageRecordFor: 'session-2' writer: 'example'.
	(aPlanOf value: aFirst value: '# Notes') applyAs: 'Example' vmSession: 'vm-1'.
	aFolder rereadManifest.
	theSecondRows := ((aPlanOf value: aSecond value: '# Notes')
			applyAs: 'Example'
			vmSession: 'vm-2') collect: [ :each | each decision ].
	self assert: theSecondRows asArray equals: #(#share #share).
	self assert: (aSecond ownsFile: 'notes.md').
	self assert: (aSecond ownsKey: 'env.NOTES' in: '.claude/settings.local.json').
	aFolder rereadManifest.
	(aPlanOf value: aFirst value: '# Other notes')
		applyAs: 'Example'
		vmSession: 'vm-1'.
	aFolder rereadManifest.
	self assert: (aSecond ownsFile: 'notes.md') not.
	self
		assert: (aSecond ownsKey: 'env.NOTES' in: '.claude/settings.local.json') not.
	theAgainRows := (aPlanOf value: aSecond value: '# Notes') rows.
	self
		assert: (theAgainRows collect: [ :each | each decision ]) asArray
		equals: #(#keep #keep).
	self
		assert: theAgainRows first reason
		equals: 'kept: written by the session image (session-1, example)'.
	^ theAgainRows
]

{ #category : 'fixtures' }
GtLWorkbenchImageConfigurationExamples >> startImageOf: aWorkSession environment: anEnvironment vmSession: anId [
	"The session image's start, in process, on the descriptor the manager wrote: its startup steps run on the memory file system."

	| aRun |
	aRun := (GtLWorkbenchSessionExamples new
			startupRunOn: aWorkSession directory
			environment: anEnvironment)
			vmSessionId: anId;
			yourself.
	aRun runOnce.
	self
		assert: aRun status isReady
		description: [ ', ' join: (aRun logLines last: (5 min: aRun logLines size)) ].
	^ aRun
]

{ #category : 'fixtures' }
GtLWorkbenchImageConfigurationExamples >> startImageOf: aWorkSession failingOn: thePorts vmSession: anId [
	^ self
		startImageOf: aWorkSession
		environment: (GtLFakeSessionImageEnvironment failingOn: thePorts)
		vmSession: anId
]

{ #category : 'examples' }
GtLWorkbenchImageConfigurationExamples >> startMcpServerGoesBeforeTheWriter [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.1 Start MCP server adds its startup step before the first step that writes the agent configuration, so the order the New session form asks for still holds and a writer names the port the new service binds'>
	| aWorkSession aService theLabels |
	aWorkSession := self startedClientSession.
	aService := aWorkSession addMcpService.
	theLabels := (aWorkSession spec startupSteps collect: [ :each | each label ])
			asArray.
	self
		assert: (theLabels indexOf: 'Start MCP server (' , aService name , ')')
				< (theLabels
						indexOf: 'Write the agent configuration (Example client configuration)').
	self assert: aWorkSession spec agentConfigurationProblems isEmpty.
	^ theLabels
]

{ #category : 'examples' }
GtLWorkbenchImageConfigurationExamples >> startWithAFailingBuiltInWriterIsDoneAndShowsTheStep [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.18 Start of a work session whose session image writes the agent folder, once the user''s .claude/settings.json there is no longer valid JSON, starts the image as a real start does: the built-in writer''s step is not fatal, so Start is done, the image is ready and its status names the failed step with its reason'>
	| aWorkbench aWorkSession anOperation aStatus anEntry |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkSession := self create: (self sessionImageRequestIn: aWorkbench).
	self assert: aWorkSession stopAgent isDone.
	self assert: aWorkSession stopImage isDone.
	(GtLAtomicFile
		on: aWorkSession agentFolder directory / '.claude' / 'settings.json')
		write: '{ "hooks": { , }'.
	anOperation := aWorkSession startImage.
	self assert: anOperation isDone description: [ anOperation summary ].
	aStatus := aWorkSession imageController readImageStatus.
	self assert: aStatus isReady.
	anEntry := aStatus steps
			detect: [ :each | (each at: 'label') beginsWith: 'Write the agent configuration' ].
	self assert: (anEntry at: 'state') asSymbol equals: #failed.
	self assert: (anEntry at: 'fatal') not.
	self assert: ((anEntry at: 'message') includesSubstring: 'not valid JSON').
	^ anEntry
]

{ #category : 'fixtures' }
GtLWorkbenchImageConfigurationExamples >> startedClientSession [
	"A work session whose image wrote the client's configuration once, on the port it was given."

	| aWorkSession |
	aWorkSession := self
			create: (self
					requestIn: GtLWorkbenchExamples new memoryWorkbench
					writer: self clientWriter).
	self
		startImageOf: aWorkSession
		failingOn: #()
		vmSession: 'vm-session-1'.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchImageConfigurationExamples >> startupScriptLoadsThePackagesWithOneLoader [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.1 the startup script loads all bootstrap packages with one Monticello loader that knows definitions moving between them, so an image with an older manager package never ends with a moved class half-moved; the script still parses'>
	| aWorkSession aScript aContents |
	aWorkSession := self
			create: (self sessionImageRequestIn: GtLWorkbenchExamples new memoryWorkbench).
	aScript := GtLStartupScript workSession: aWorkSession.
	aScript write.
	aContents := aScript file contents.
	self
		assert: (aContents allRangesOfSubstring: 'MCMultiPackageLoader new') size
		equals: 1.
	self assert: (aContents includesSubstring: 'MCPackageLoader new') not.
	self
		assert: (aContents
				includesSubstring: '#(''Gt4Llm-Workbench-Session'' ''Gt4Llm-Workbench'') ]').
	self assert: (RBParser parseExpression: aContents) notNil.
	^ aContents
]

{ #category : 'examples' }
GtLWorkbenchImageConfigurationExamples >> stepWithoutWriterGivesAReason [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.1 a step that writes the agent configuration without a writer (a session.json without its writer key) is a problem with its reason in the New session form, and the questions about it answer without failing'>
	| aRequest aStep aReadBack theProblems |
	aRequest := GtLWorkbenchExamples new
			requestIn: GtLWorkbenchExamples new memoryWorkbench.
	aReadBack := GtLWorkSessionSpec
			fromDictionary: (GtLAtomicFile jsonFromString: aRequest spec jsonString).
	aStep := GtLStartupStep
			fromSpecDictionary: {'type' -> 'writeAgentConfiguration'} asOrderedDictionary.
	self assert: aStep writer isNil.
	self assert: aStep writesBuiltInConfiguration not.
	self assert: aStep isFatal.
	aRequest draftSpec startupSteps add: aStep.
	theProblems := aRequest validate select: [ :each | each source = aStep label ].
	self
		assert: (theProblems collect: [ :each | each text ]) asArray
		equals: #('the step names no writer: give it the writer of the agent configuration (its writer key)').
	self assert: aRequest spec agentConfigurationProblems isEmpty.
	self assert: aRequest spec writesBuiltInConfigurationInTheImage not.
	^ theProblems
]

{ #category : 'examples' }
GtLWorkbenchImageConfigurationExamples >> twoWorkSessionsOnOneFolderKeepEachOthersFiles [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.1 two work sessions whose session images write one user''s folder each own their own record (work session and writer): the second keeps the first one''s files and shares the file both write the same, the Delete of the first takes out only what its image alone wrote and nobody changed, and the second''s next start finds its files as it wrote them'>
	| anExamples aWorkbench aFolder aFirst aSecond theRules aRun |
	anExamples := GtLWorkbenchExamples new.
	aWorkbench := anExamples memoryWorkbench.
	aFolder := anExamples usersFolderIn: aWorkbench files: OrderedDictionary new.
	theRules := [ ((aFolder / '.claude' / 'rules') allFiles
			collect: [ :each | each basename ]) asSortedCollection asArray ].
	aFirst := self
			sessionOn: aFolder
			in: aWorkbench
			scopes: #('parser').
	aSecond := self
			sessionOn: aFolder
			in: aWorkbench
			scopes: #('ui').
	self
		assert: theRules value
		equals: #('scope-parser.md' 'scope-ui.md' 'session.md').
	self
		assert: (((GtLAgentFolder directory: aFolder)
				imageRecordFor: aFirst name
				writer: 'example.renderedFolder') ownsFile: '.claude/rules/session.md').
	self
		assert: (((GtLAgentFolder directory: aFolder)
				imageRecordFor: aSecond name
				writer: 'example.renderedFolder') ownsFile: '.claude/rules/session.md').
	self
		assert: (((GtLAgentFolder directory: aFolder)
				imageRecordFor: aSecond name
				writer: 'example.renderedFolder') ownsFile: '.claude/rules/scope-parser.md')
				not.
	self assert: aFirst stopAgent isDone.
	self assert: aFirst stopImage isDone.
	self assert: aFirst delete isDone.
	self assert: theRules value equals: #('scope-ui.md' 'session.md').
	self
		assert: ((GtLAgentFolder directory: aFolder) imageRecords
				collect: [ :each | each workSessionName ]) asArray
		equals: {aSecond name}.
	aRun := self
			startImageOf: aSecond
			failingOn: #()
			vmSession: 'vm-session-2'.
	self
		assert: (self rowOf: '.claude/rules/session.md' in: aRun) decision
		equals: #unchanged.
	self assert: theRules value equals: #('scope-ui.md' 'session.md').
	^ aFolder
]

{ #category : 'examples' }
GtLWorkbenchImageConfigurationExamples >> twoWritersOfOneWorkSessionKeepEachOthersFiles [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.1 agent-workbench/request-9.18 a client''s writer and the built-in writer on one work session each plan with a record of their own: neither removes what the other wrote, a file both want stays the first one''s and the second''s row says so, and the next start changes nothing'>
	| aWorkbench aRequest aWorkSession aSecond aFolder theRows |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aRequest := self requestIn: aWorkbench writer: self clientWriter.
	self assert: (aRequest useAgentConfigurationSourceChoice: #sessionImage) lastRefusal isNil.
	self assert: aRequest validate isEmpty.
	aWorkSession := self create: aRequest.
	aSecond := self
			startImageOf: aWorkSession
			failingOn: #()
			vmSession: 'vm-session-2'.
	aFolder := self folderOf: aWorkSession.
	self
		assert: ((aFolder imageRecordsOf: aWorkSession name)
				collect: [ :each | each writerType ]) asSet
		equals: #('example.renderedFolder' 'workbench') asSet.
	self assert: (aFolder directory / '.claude' / 'hooks' / 'client.sh') exists.
	self assert: (aFolder directory / '.claude' / 'rules' / 'scope-ui.md') exists.
	self
		assert: (((self jsonOf: aWorkSession at: '.claude/settings.json') at: 'hooks')
				at: 'Stop') size
		equals: 1.
	self
		assert: (((self jsonOf: aWorkSession at: '.mcp.json') at: 'mcpServers')
				includesKey: 'gt-image').
	theRows := (aSecond keptObjects values
			select: [ :each | each class = GtLAgentConfigurationPlan ])
			flatCollect: [ :each | each rows ].
	self assert: theRows notEmpty.
	self
		assert: (theRows allSatisfy: [ :each | #(#unchanged #keep) includes: each decision ]).
	self
		assert: (theRows
				detect: [ :each | each path = 'CLAUDE.md' and: [ each decision = #keep ] ])
				reason
		equals: 'kept: written by the session image (' , aWorkSession name
				, ', example.renderedFolder)'.
	^ aFolder
]

{ #category : 'examples' }
GtLWorkbenchImageConfigurationExamples >> usersElementEqualToAContributedOneStaysTheUsers [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.18 a user''s own list element equal to one a settings part contributes stays the user''s, whether the manager or the session image writes the folder: no writer ever owns it, so the last Delete of the user''s folder leaves it there'>
	| theUsers theLeft |
	theUsers := GtLWorkbenchSettingsListExamples new allow: #('Bash(make)').
	theLeft := #(#manager #sessionImage)
			collect: [ :aChoice | 
				| anExamples aWorkbench aFolder aRequest aWorkSession |
				anExamples := GtLWorkbenchExamples new.
				aWorkbench := anExamples memoryWorkbench.
				aFolder := anExamples
						usersFolderIn: aWorkbench
						files: {'.claude/settings.json' -> theUsers} asOrderedDictionary.
				aRequest := anExamples requestIn: aWorkbench.
				aRequest useExistingAgentFolder: aFolder fullName.
				self assert: (aRequest useAgentConfigurationSourceChoice: aChoice) lastRefusal isNil.
				aRequest draftSpec configurationParts
					add: (GtLSettingsPart
							settings: (GtLWorkbenchSettingsListExamples new allow: #('Bash(make)'))).
				aWorkSession := self create: aRequest.
				aChoice = #sessionImage ifTrue: [ self restartImageOf: aWorkSession ].
				self assert: aWorkSession stopAgent isDone.
				self assert: aWorkSession stopImage isDone.
				self assert: aWorkSession delete isDone.
				GtLAtomicFile
					jsonStringOf: (GtLAtomicFile on: aFolder / '.claude' / 'settings.json') readJson ].
	self
		assert: theLeft asArray
		equals: {GtLAtomicFile jsonStringOf: theUsers.
				GtLAtomicFile jsonStringOf: theUsers}.
	^ theLeft
]

{ #category : 'examples' }
GtLWorkbenchImageConfigurationExamples >> writerBeforeTheMcpServiceIsAProblem [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.1 a step that writes the agent configuration before the step that starts an MCP service of the image is refused by the New session form: its entries would not name the port the service binds'>
	| aRequest theProblems |
	aRequest := GtLWorkbenchExamples new
			requestIn: GtLWorkbenchExamples new memoryWorkbench.
	aRequest draftSpec startupSteps
		addFirst: (GtLWriteAgentConfigurationStep writer: self clientWriter).
	theProblems := aRequest validate
			select: [ :each | each source = 'Agent folder' ].
	self assert: theProblems size equals: 1.
	self
		assert: (theProblems first text
				beginsWith: 'Write the agent configuration (Example client configuration) runs before Start MCP server (mcp)').
	^ theProblems
]

{ #category : 'fixtures' }
GtLWorkbenchImageConfigurationExamples >> writerOf: aWorkSession [
	^ (aWorkSession spec startupSteps
		detect: [ :each | each isAgentConfigurationStep ]) writer
]

{ #category : 'examples' }
GtLWorkbenchImageConfigurationExamples >> writerOfTheAgentFolderIsAChoiceOfTheForm [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.18 the Agent folder section of the New session form chooses who writes the agent folder, the manager at Create (active by default) or the session image at every start; a click changes the request, its spec gets the built-in writer''s step and the section''s summary names the session image'>
	| aRequest aScripter aForm |
	aRequest := GtLWorkbenchExamples new
			requestIn: GtLWorkbenchExamples new memoryWorkbench.
	aScripter := GtLWorkbenchRequestFormExamples new scripterOnFormOf: aRequest.
	aForm := (aScripter element query // GtLWorkSessionRequestElement) anyOne.
	self
		assert: ((aScripter element query // #'configuration-source' // BrToggle) all
				collect: [ :each | each id asSymbol ]) asArray
		equals: #(#'configuration-source-manager' #'configuration-source-sessionImage').
	self
		assert: (aScripter element query // #'configuration-source-manager') anyOne isActivated.
	GtLWorkbenchRequestFormExamples new
		click: #'configuration-source-sessionImage'
		in: aScripter.
	self assert: aRequest agentConfigurationSource writesInTheSessionImage.
	self
		assert: (aScripter element query // #'configuration-source-sessionImage') anyOne
				isActivated.
	self assert: aRequest spec startupSteps last writesBuiltInConfiguration.
	self
		assert: ((aForm summaryOf: #agentFolder)
				includesSubstring: 'written by the session image, at every start').
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchImageConfigurationExamples >> writerOfTheAgentFolderIsTheStep [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.18 who writes the agent folder is stored once, as the startup steps: a spec without a step of the built-in writer is written by the manager, and nothing else is persisted for the choice; the request''s choice adds that step or takes it out, also from settings that had it, and a spec read back from session.json says the session image by its step alone'>
	| aRequest aSpec aReadBack |
	aRequest := GtLWorkbenchExamples new
			requestIn: GtLWorkbenchExamples new memoryWorkbench.
	aSpec := aRequest spec.
	self assert: aSpec agentConfigurationSource writesInTheSessionImage not.
	self assert: (aRequest useAgentConfigurationSourceChoice: #sessionImage) lastRefusal isNil.
	aSpec := aRequest spec.
	self
		assert: (aSpec startupSteps select: [ :each | each writesBuiltInConfiguration ]) size
		equals: 1.
	self
		assert: ((aSpec asDictionary at: 'agent') keys
				includesAny: #('configurationSource' 'agentConfigurationSource')) not.
	aReadBack := GtLWorkSessionSpec
			fromDictionary: (GtLAtomicFile jsonFromString: aSpec jsonString).
	self assert: aReadBack agentConfigurationSource writesInTheSessionImage.
	aRequest := GtLWorkbenchExamples new
			requestIn: GtLWorkbenchExamples new memoryWorkbench.
	aRequest draftSpec startupSteps
		add: (GtLWriteAgentConfigurationStep writer: GtLWorkbenchAgentConfigurationWriter new).
	self assert: aRequest agentConfigurationSource writesInTheSessionImage.
	self assert: (aRequest useAgentConfigurationSourceChoice: #manager) lastRefusal isNil.
	self assert: aRequest spec writesBuiltInConfigurationInTheImage not.
	self assert: aRequest spec agentConfigurationSource writesInTheSessionImage not.
	self assert: (aRequest useAgentConfigurationSourceChoice: #elsewhere) lastRefusal notNil.
	^ aReadBack
]

{ #category : 'examples' }
GtLWorkbenchImageConfigurationExamples >> writerStepSaysWhetherItsFailureStopsTheImage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.1 whether a writer step''s failure stops the image is the step''s choice (fatal), kept in session.json: without it a client''s writer is fatal and the built-in writer is not; a built-in writer made fatal fails the Start at its step when the user''s .claude/settings.json is no longer valid JSON'>
	| aWorkbench aWorkSession aStep anOperation aStatus anEntry |
	self
		assert: (GtLWriteAgentConfigurationStep writer: GtLWorkbenchAgentConfigurationWriter new)
				isFatal not.
	self
		assert: ((GtLWriteAgentConfigurationStep
				writer: GtLWorkbenchAgentConfigurationWriter new)
				fatal: true;
				isFatal).
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkSession := self create: (self sessionImageRequestIn: aWorkbench).
	self assert: aWorkSession stopAgent isDone.
	self assert: aWorkSession stopImage isDone.
	aStep := aWorkSession spec startupSteps
			detect: [ :each | each isAgentConfigurationStep ].
	self assert: (aStep asSpecDictionary includesKey: 'fatal') not.
	aStep fatal: true.
	aWorkSession writeDescriptor.
	self
		assert: ((GtLWorkSessionDescriptor readFromDirectory: aWorkSession directory) spec
				startupSteps detect: [ :each | each isAgentConfigurationStep ]) isFatal.
	(GtLAtomicFile
		on: aWorkSession agentFolder directory / '.claude' / 'settings.json')
		write: '{ "hooks": { , }'.
	anOperation := aWorkSession startImage.
	self assert: anOperation isDone not.
	aStatus := aWorkSession imageController readImageStatus.
	anEntry := aStatus steps
			detect: [ :each | (each at: 'label') beginsWith: 'Write the agent configuration' ].
	self assert: (anEntry at: 'state') asSymbol equals: #failed.
	self assert: (anEntry at: 'fatal').
	^ anEntry
]

{ #category : 'examples' }
GtLWorkbenchImageConfigurationExamples >> writtenByNamesTheOwnerOfEachKey [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.18 the work session''s Claude settings view names, per key, the writer of the folder that owns it, as the folder''s own view does: keys the manager wrote at Create stay the manager''s after the work session''s image started writing the folder, and the image''s rows say it kept them'>
	| aWorkbench aWorkSession aRun theWriters aRow |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkSession := self create: (GtLWorkbenchExamples new requestIn: aWorkbench).
	aWorkSession spec startupSteps
		add: (GtLWriteAgentConfigurationStep writer: GtLWorkbenchAgentConfigurationWriter new).
	aWorkSession writeDescriptor.
	aRun := self
			startImageOf: aWorkSession
			failingOn: #()
			vmSession: 'vm-session-2'.
	theWriters := ((aWorkSession gtClaudeSettingsFor: GtPhlowEmptyView new)
			itemsProviderComputation value
			collect: [ :each | (aWorkSession settingsRecordOf: each) writtenByText ])
			asSet.
	self assert: theWriters equals: {'the manager'} asSet.
	aRow := (self planOf: aRun) keyRows
			detect: [ :each | each keyText beginsWith: 'env.' ].
	self assert: aRow decision equals: #keep.
	self assert: aRow reason equals: 'kept: written by the manager'.
	^ theWriters
]
