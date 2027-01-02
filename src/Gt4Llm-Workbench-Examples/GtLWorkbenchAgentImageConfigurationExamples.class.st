"
I test the agent configuration that the agent image writes into the agent folder at every start, and what the workbench image renders for it.

At each start the agent image runs the step that writes the agent configuration ({{gtClass:GtLWriteAgentConfigurationAction}}) with its writers: the workbench's own ({{gtClass:GtLWorkbenchConfigurationWriter}}, which writes what the workbench image rendered) and a client's ({{gtClass:GtLExampleImageConfigurationWriter}}). The examples make a Create in a memory workbench, then run the startup in this image on its descriptor with a {{gtClass:GtLFakeAgentImageEnvironment}}. They cover:
- the image writes the configuration at its startup, not Create, and runs a client's writer too ({{gtMethod:GtLWorkbenchAgentImageConfigurationExamples>>#imageWritesTheClientConfigurationAtStartup}})
- each writer owns what it wrote (a record of the folder's manifest), so two writers or two work sessions on one folder keep each other's files and keys ({{gtMethod:GtLWorkbenchAgentImageConfigurationExamples>>#twoWorkSessionsOnOneFolderKeepEachOthersFiles}})
- an edited file is kept by default or replaced with a backup when the step says so, and a file no writer gives any more is removed unless edited ({{gtMethod:GtLWorkbenchAgentImageConfigurationExamples>>#editedFileIsKeptByDefault}})
- a failed write still records what it wrote, and a failing built-in writer does not stop the image unless its step is fatal ({{gtMethod:GtLWorkbenchAgentImageConfigurationExamples>>#failedWriteStillRecordsWhatWasWritten}})
- Refresh configuration renders again and asks a running image to write at once, or a stopped one at its next start ({{gtMethod:GtLWorkbenchAgentImageConfigurationExamples>>#refreshConfigurationAsksTheRunningImage}})
- the bootstrap export of the agent-image packages is made once while the code is unchanged, and the startup script loads it with one loader ({{gtMethod:GtLWorkbenchAgentImageConfigurationExamples>>#bootstrapExportIsReusedWhileTheCodeIsUnchanged}})

{{gtExample:GtLWorkbenchAgentImageConfigurationExamples>>#imageWritesTheClientConfigurationAtStartup|codeExpanded=false|previewExpanded=true|previewHeight=250}}
"
Class {
	#name : 'GtLWorkbenchAgentImageConfigurationExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Image',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Image'
}

{ #category : 'examples' }
GtLWorkbenchAgentImageConfigurationExamples >> aFailedRewriteInTheAgentImageSignalsItsReason [
	"Refresh configuration of a running agent image that cannot write its agent folder (a file stands where the folder belongs) runs the writer as a single-step run of the image, which signals the step's reason, as a failed step always has: the workbench image shows it and never reads an empty answer as no rows. The writer's row in the image's status is failed with that reason, and the image stays ready."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.6 a single-step run that did not do its work signals its reason'>
	| aWorkSession aRun aFolder aReason aStatus aRow aLabel |
	aWorkSession := self startedClientSession.
	aRun := self
			startImageOf: aWorkSession
			failingOn: #()
			vmSession: 'vm-session-2'.
	aFolder := aWorkSession agentFolder directory.
	aFolder ensureDeleteAll.
	aFolder ensureCreateFile.
	aReason := [ aRun
			rewriteAgentConfigurationDryRun: false
			causedBy: 'workbench-vm-7-9#3'.
		nil ] on: Error do: [ :anError | anError return: anError messageText ].
	self assert: aReason notNil.
	aLabel := 'Write the agent configuration (the built-in configuration)'.
	aStatus := GtLStartupStatus readFromDirectory: aWorkSession directory.
	aRow := aStatus steps detect: [ :each | (each at: 'label') = aLabel ].
	self assert: (aRow at: 'state') equals: 'failed'.
	self assert: aStatus isReady.
	self
		assert: (aReason includesSubstring: (aRow at: 'message'))
		description: [ aReason ].
	^ aReason
]

{ #category : 'fixtures' }
GtLWorkbenchAgentImageConfigurationExamples >> agentImageRequestIn: aWorkbench [
	"A request of the fake profile: its spec gets the built-in writer's step, so the agent image writes the agent folder from the rendered configuration."

	^ GtLWorkbenchExamples new requestIn: aWorkbench
]

{ #category : 'examples' }
GtLWorkbenchAgentImageConfigurationExamples >> agentImageWritesTheWorkbenchConfiguration [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.18 Create writes none of the workbench''s configuration in the agent folder and the spec gets a step of the built-in writer after the steps that start its services (its agent-image package is bootstrapped, Gt4Llm-Workbench is not); at its start (the fake image writes as it starts, before the launch) the agent image writes the configuration the workbench image rendered: the instructions, the hooks, the setup''s keys, in the record of the work session and the built-in writer; the Claude settings view says the agent image wrote them'>
	| aWorkbench anOperation aWorkSession aFolder theStates theHooks |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	anOperation := aWorkbench create: (self agentImageRequestIn: aWorkbench).
	self assert: anOperation isDone description: [ anOperation summary ].
	aWorkSession := anOperation workSession.
	self
		assert: (anOperation steps detect: [ :each | each label = 'Prepare agent folder' ])
				message
		equals: 'created: the configuration is written at every start'.
	self assert: aWorkSession spec startupSteps last writesBuiltInConfiguration.
	self
		assert: (aWorkSession spec bootstrapPackages includes: 'Gt4Llm-Workbench-AgentImage').
	self
		assert: (aWorkSession spec bootstrapPackages includes: 'Gt4Llm-Workbench') not.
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
	self assert: theStates asSet equals: {'as the agent image wrote it'} asSet.
	self
		assert: aWorkSession configurationRecord writtenByText
		equals: 'the agent image (' , aWorkSession name , ', workbench)'.
	^ aFolder
]

{ #category : 'examples' }
GtLWorkbenchAgentImageConfigurationExamples >> anExportWhoseRenameFailsIsAnError [
	"An export is written into a temporary folder and renamed to its digest's name. A rename that fails while no export of that digest is there is an error, and the temporary folder goes; nothing is answered as exported."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-7 the workbench code an agent image loads is an immutable export named by its digest'>
	| aHost anExport aMessage theExports |
	aHost := GtLFakeHost on: GtLHost macOS.
	aHost failRenamesWith: 'the volume is full'.
	theExports := FileSystem memory / 'exports'.
	anExport := GtLBootstrapExport
			packageNames: #('Gt4Llm-Workbench-AgentImage')
			exportsDirectory: theExports
			exporter: GtLFakePackageExporter new
			host: aHost.
	aMessage := [ anExport ensureExported.
		nil ] on: Error do: [ :anError | anError messageText ].
	self assert: aMessage equals: 'the volume is full'.
	self assert: anExport directory exists not.
	self assert: theExports children isEmpty.
	^ anExport
]

{ #category : 'fixtures' }
GtLWorkbenchAgentImageConfigurationExamples >> answerRefreshesOf: aWorkSession by: aRun [
	"The image's control channel answers Refresh configuration as the startup of the agent image does, with the cause the workbench step sends."

	aWorkSession system host processes
		answer: [ :aSource | 
			aRun
				rewriteAgentConfigurationDryRun: (aSource includesSubstring: 'DryRun: true')
				causedBy: (aSource readStream
						upToAll: 'causedBy: ''';
						upTo: $') ]
		toEvaluationsIncluding: 'rewriteAgentConfigurationDryRun:'
]

{ #category : 'fixtures' }
GtLWorkbenchAgentImageConfigurationExamples >> answeringRefreshes: aWorkSession [
	"aWorkSession, whose agent image now runs in process and answers Refresh configuration as a real one does."

	self
		answerRefreshesOf: aWorkSession
		by: (self
				startImageOf: aWorkSession
				failingOn: #()
				vmSession: 'vm-session-2').
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchAgentImageConfigurationExamples >> bootstrapExportIsReusedWhileTheCodeIsUnchanged [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.17 the Tonel export of the bootstrap packages that a code policy loads is made once while their code is unchanged and written as files into each workbench that needs it, named by its digest; a code change of the image forgets it: the exporter''s subscription to the system''s code announcements takes a method announcement and forgets the exports; examples fake the exporter where the export is not their subject'>
	| aSaved anExporter aFirst anExport aSubscription |
	aSaved := GtLPackageExporter classVarNamed: #Exports.
	^ [ anExporter := GtLPackageExporter new.
	GtLPackageExporter forgetExports.
	self
		assert: (GtLPackageExporter isExported: #('Gt4Llm-Workbench-AgentImage')) not.
	aFirst := anExporter exportOf: #('Gt4Llm-Workbench-AgentImage').
	self assert: (GtLPackageExporter isExported: #('Gt4Llm-Workbench-AgentImage')).
	self assert: (anExporter exportOf: #('Gt4Llm-Workbench-AgentImage')) == aFirst.
	anExport := GtLBootstrapExport
			packageNames: #('Gt4Llm-Workbench-AgentImage')
			exportsDirectory: FileSystem memory / 'exports'
			exporter: anExporter
			host: (GtLFakeHost on: GtLHost macOS).
	anExport ensureExported.
	self assert: anExport digest equals: aFirst second.
	self
		assert: (anExport directory / 'Gt4Llm-Workbench-AgentImage'
				/ 'GtLAgentImageStartup.class.st') contents
		equals: (aFirst first
				at: 'Gt4Llm-Workbench-AgentImage/GtLAgentImageStartup.class.st').
	aSubscription := SystemAnnouncer uniqueInstance subscriptions subscriptions
			detect: [ :each | each subscriber == GtLPackageExporter ].
	self assert: (aSubscription handlesAnnouncement: MethodAdded new).
	aSubscription deliver: MethodAdded new.
	self
		assert: (GtLPackageExporter isExported: #('Gt4Llm-Workbench-AgentImage')) not.
	self
		assert: GtLWorkbenchExamples new memoryWorkbench system packageExporter class
		equals: GtLFakePackageExporter.
	anExport ] ensure: [ GtLPackageExporter classVarNamed: #Exports put: aSaved ]
]

{ #category : 'fixtures' }
GtLWorkbenchAgentImageConfigurationExamples >> clientWriter [
	^ GtLExampleImageConfigurationWriter scopes: #('parser' 'ui')
]

{ #category : 'fixtures' }
GtLWorkbenchAgentImageConfigurationExamples >> create: aRequest [
	^ GtLWorkbenchClaudeSettingsExamples new create: aRequest
]

{ #category : 'examples' }
GtLWorkbenchAgentImageConfigurationExamples >> deleteOfAScriptAgentSessionLeavesTheUsersFolder [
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
	aRequest draftSpec agent kind: GtLScriptAgentKind new.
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
		assert: (GtLCanonicalJson readFile: aFolder / '.claude' / 'settings.json')
		equals: theUsers.
	^ aDelete
]

{ #category : 'examples' }
GtLWorkbenchAgentImageConfigurationExamples >> deleteRemovesImageOwnedFilesFromAUsersFolder [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.1 the last Delete of a work session on a user''s own agent folder also takes out what the agent image wrote and the user did not change (files, keys, list elements, the image manifest); the folder''s own files and keys stay'>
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
	aSettings := GtLCanonicalJson readFile: aFolder / '.claude' / 'settings.json'.
	self
		assert: aSettings
		equals: {'permissions' -> {'allow' -> #('Bash(git status)')} asOrderedDictionary}
				asOrderedDictionary.
	^ aFolder
]

{ #category : 'examples' }
GtLWorkbenchAgentImageConfigurationExamples >> droppedScopeKeepsAnEditedFile [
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
GtLWorkbenchAgentImageConfigurationExamples >> droppedScopeRemovesItsUnchangedFile [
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
GtLWorkbenchAgentImageConfigurationExamples >> editedFileIsKeptByDefault [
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
GtLWorkbenchAgentImageConfigurationExamples >> editedFileIsReplacedWithABackupWhenTheStepSaysSo [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.1 decision 2: with editedFiles #replace, a file the image wrote and the user edited is backed up next to the agent folder and written again at the next start; the step''s record keeps the choice'>
	| aWorkSession aStep aRun aFile theBackups |
	aWorkSession := self startedClientSession.
	aStep := aWorkSession spec startupSteps
			detect: [ :each | each isAgentConfigurationStep and: [ each writesBuiltInConfiguration not ] ].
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
GtLWorkbenchAgentImageConfigurationExamples >> exporterSubscribesOnceToCodeChanges [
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
GtLWorkbenchAgentImageConfigurationExamples >> failedWriteKeepsItsErrorWhenTheRecordCannotBeSaved [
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
	GtLCanonicalJson
		write: (OrderedDictionary new
				at: 'records' put: OrderedDictionary new;
				yourself)
		toFile: aFolder directory / GtLImageAgentFolderRecord fileName.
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
GtLWorkbenchAgentImageConfigurationExamples >> failedWriteStillRecordsWhatWasWritten [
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
GtLWorkbenchAgentImageConfigurationExamples >> failingBuiltInWriterDoesNotStopTheImage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.18 a failure of the built-in writer (here the user''s .claude/settings.json is not valid JSON) shows in the image''s status and the step''s trace but does not stop the image, as the workbench image''s own configuration never blocks a start; a client''s writer stays fatal'>
	| aWorkbench aWorkSession aStep aRun anEntry aClient |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkSession := self create: (self agentImageRequestIn: aWorkbench).
	aStep := aWorkSession spec startupSteps last.
	self assert: aStep isFatal not.
	(GtLAtomicFile
		on: aWorkSession agentFolder directory / '.claude' / 'settings.json')
		write: '{ "hooks": { , }'.
	aRun := (GtLAgentImagePackageExamples new
			agentImageStartupOn: aWorkSession directory
			environment: (GtLFakeAgentImageEnvironment failingOn: #()))
			vmSessionId: 'vm-session-2';
			yourself.
	aRun runOnce.
	self assert: aRun status isReady.
	anEntry := aRun status steps
			detect: [ :each | (each at: 'label') = aStep label ].
	self assert: (anEntry at: 'state') equals: #failed.
	self assert: (anEntry at: 'fatal') not.
	self assert: ((anEntry at: 'message') includesSubstring: 'not valid JSON').
	aClient := GtLWriteAgentConfigurationAction writer: self clientWriter.
	self assert: aClient isFatal.
	^ anEntry
]

{ #category : 'fixtures' }
GtLWorkbenchAgentImageConfigurationExamples >> filesOf: aDirectory [
	"Relative path -> contents of every file of the folder but the manifests, which say who wrote what."

	^ (((aDirectory allFiles
		reject: [ :each | 
			{GtLAgentFolder manifestFileName.
				GtLImageAgentFolderRecord fileName} includes: each basename ])
		collect: [ :each | (each relativeTo: aDirectory) fullName -> each contents ])
		asSortedCollection: [ :a :b | a key <= b key ]) asArray
]

{ #category : 'examples' }
GtLWorkbenchAgentImageConfigurationExamples >> folderDeliveryKeepsTheServersTheImageWrote [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.18 agent-workbench/request-9.3 when the agent image writes the agent folder and the agents get their servers from the folder''s .mcp.json, the image writes its own MCP server with the port it bound and enables it; a launch leaves that entry to the image and the work session''s delivery group writes none of it'>
	| aWorkbench aRequest aWorkSession aPort aRun aBound anEntry |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aRequest := self agentImageRequestIn: aWorkbench.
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
		equals: (GtLAgentImageMcpServer
				claudeEntryAt: 'http://127.0.0.1:' , aBound printString , '/').
	self
		assert: ((self jsonOf: aWorkSession at: '.claude/settings.local.json')
				at: 'enabledMcpjsonServers') asArray
		equals: #('gtoolkit').
	self assert: aWorkSession stopAgent isDone.
	self
		assert: (aWorkSession launch: (GtLAgentLaunch newConversationWith: 'Next task')) isDone.
	self
		assert: ((GtLWorkbenchExamples new prepareLaunchMessageOf: aWorkSession)
				endsWith: 'gtoolkit (the agent image''s)').
	self
		assert: (((self jsonOf: aWorkSession at: '.mcp.json') at: 'mcpServers') at: 'gtoolkit')
		equals: anEntry.
	self
		assert: ((self folderOf: aWorkSession) groupNamed: 'mcpDelivery/' , aWorkSession name)
				settingsKeys isEmpty.
	^ aWorkSession
]

{ #category : 'fixtures' }
GtLWorkbenchAgentImageConfigurationExamples >> folderOf: aWorkSession [
	"The agent folder as the workbench image reads it from disk now."

	^ GtLAgentFolder directory: aWorkSession agentFolder directory
]

{ #category : 'fixtures' }
GtLWorkbenchAgentImageConfigurationExamples >> folderOfKind: anAgentKindOrNil [
	"A new agent folder of the fake profile with a settings part, written by the agent image at its start, for the Claude agent or anAgentKindOrNil."

	| aWorkbench aRequest |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	anAgentKindOrNil ifNotNil: [ :aKind | aRequest draftSpec agent kind: aKind ].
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
	^ self create: aRequest
]

{ #category : 'examples' }
GtLWorkbenchAgentImageConfigurationExamples >> freshImageBootstrapsTheWriterPackage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.1 the bootstrap packages of a fresh agent image are the agent-image packages of the baseline, never Gt4Llm-Workbench or Gt4Llm-Operations-Images, plus the client package that a step of the spec or its writer names (Gt4Llm-Workbench-ExampleClient holds the example client''s step and writer), once; the step and its writer round-trip through session.json by their types'>
	| aSpec aStep aReadBack |
	aSpec := GtLAgentImagePackageExamples new descriptor spec.
	aSpec startupSteps
		removeAll: (aSpec startupSteps
				reject: [ :each | each class package name = 'Gt4Llm-Workbench-AgentImage' ]).
	self
		assert: aSpec bootstrapPackages asArray
		equals: GtLWorkbenchPackages agentImagePackageNames.
	aStep := GtLWriteAgentConfigurationAction writer: self clientWriter.
	aSpec startupSteps add: aStep.
	self
		assert: aSpec bootstrapPackages asArray
		equals: GtLWorkbenchPackages agentImagePackageNames
				, #('Gt4Llm-Workbench-ExampleClient').
	aSpec startupSteps add: GtLExampleClientStartupAction new.
	self
		assert: aSpec bootstrapPackages asArray
		equals: GtLWorkbenchPackages agentImagePackageNames
				, #('Gt4Llm-Workbench-ExampleClient').
	self assert: (aSpec bootstrapPackages includes: 'Gt4Llm-Workbench') not.
	self assert: (aSpec bootstrapPackages includes: 'Gt4Llm-Operations-Images') not.
	self
		assert: aStep asSpecDictionary
		equals: {'type' -> 'writeAgentConfiguration'.
				'writer'
					-> {'type' -> 'example.renderedFolder'.
							'scopes' -> #('parser' 'ui')} asOrderedDictionary} asOrderedDictionary.
	aReadBack := GtLWorkSessionSpec
			fromDictionary: (GtLCanonicalJson read: aSpec jsonString).
	self
		assert: (aReadBack startupSteps detect: [ :each | each isAgentConfigurationStep ])
				writer scopes asArray
		equals: #('parser' 'ui').
	self
		assert: (aReadBack startupSteps detect: [ :each | each isAgentConfigurationStep ])
				editedFiles
		equals: #keep.
	^ aReadBack
]

{ #category : 'examples' }
GtLWorkbenchAgentImageConfigurationExamples >> hooksTheImageWritesReachTheWorkbenchImage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.18 the hook contract does not depend on who writes the hooks: the Stop hook the agent image wrote names the workbench image''s registry and the launch id variable GTL_WORKBENCH_LAUNCH_ID with the same command the workbench image writes, and a record written where that command writes it reaches the work session (its last answer)'>
	| aWorkbench aWorkSession aCommand aFile |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkSession := self create: (self agentImageRequestIn: aWorkbench).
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
					for: aWorkSession agent currentRun).
	self assert: aFile parent equals: aWorkbench layout registryDirectory.
	aFile parent ensureCreateDirectory.
	GtLCanonicalJson
		write: (Dictionary new
				at: 'last_assistant_message' put: 'READY';
				yourself)
		toFile: aFile.
	aWorkbench monitor tick.
	self assert: aWorkSession lastAnswer text equals: 'READY'.
	^ aWorkSession lastAnswer
]

{ #category : 'examples' }
GtLWorkbenchAgentImageConfigurationExamples >> identicalEntriesOfTwoAgentImagesAreOwnedByBoth [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.1 two work sessions whose agent images write one user''s folder the same (instructions file, Claude settings keys, hooks) both own what they write: the Delete of the first leaves all of it to the second, and the Delete of the second takes it out, leaving the user''s folder as it was'>
	| anExamples aWorkbench aFolder theSessions aSecondRecord aFirstDelete |
	anExamples := GtLWorkbenchExamples new.
	aWorkbench := anExamples memoryWorkbench.
	aFolder := anExamples usersFolderIn: aWorkbench files: OrderedDictionary new.
	theSessions := #('A' 'B')
			collect: [ :aTitle | 
				| aRequest |
				aRequest := self agentImageRequestIn: aWorkbench.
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
		equals: 'kept: ' , theSessions second titleAndName , ' uses the folder; '
				, theSessions second titleAndName
				, ' is named as the one that configured it'.
	self assert: (aFolder / 'CLAUDE.md') exists.
	self
		assert: (((GtLCanonicalJson readFile: aFolder / '.claude' / 'settings.local.json')
				at: 'env') includesKey: 'AWS_REGION').
	self
		assert: (((GtLCanonicalJson readFile: aFolder / '.claude' / 'settings.json') at: 'hooks')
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
GtLWorkbenchAgentImageConfigurationExamples >> imageConfigurationKeepsTheWorkbenchHooks [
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
GtLWorkbenchAgentImageConfigurationExamples >> imageRecordOf: aWorkSession [
	"The record the work session's first step that writes the agent configuration keeps in the image manifest, as the workbench image reads it from disk now."

	^ (self folderOf: aWorkSession)
		imageRecordFor: aWorkSession name
		writer: (self writerOf: aWorkSession) class jsonType
]

{ #category : 'examples' }
GtLWorkbenchAgentImageConfigurationExamples >> imageWritesTheClientConfigurationAtStartup [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.1 a client''s writer runs in the agent image at every start (GtLWriteAgentConfigurationAction) after its MCP service is bound: its .mcp.json names the port the image bound (here the allocated one is taken), its files are written and relocated from the scratch folder, a file the built-in writer wrote just before (CLAUDE.md) is kept as its own, and the image''s own manifest lists, in the record of this work session and writer, what it owns and who wrote it'>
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
		equals: 'http://127.0.0.1:' , aBound printString , '/'.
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
		equals: 'kept: written by the agent image (' , aWorkSession name , ', workbench)'.
	self assert: (aFolder configuration ownedFiles includesKey: 'CLAUDE.md') not.
	self assert: aRecord writer equals: 'Example client configuration'.
	self assert: aRecord vmSessionId equals: 'vm-session-1'.
	self assert: aRecord name equals: aWorkSession name , '/example.renderedFolder'.
	self assert: (aFolder directory / GtLImageAgentFolderRecord fileName) exists.
	self
		assert: (aFolder records collect: [ :each | each writtenByText ]) asArray
		equals: {'the workbench image'.
				'the agent image (' , aWorkSession name , ', example.renderedFolder)'.
				'the agent image (' , aWorkSession name , ', workbench)'}.
	self
		assert: (aRecord otherRecords collect: [ :each | each name ]) asArray
		equals: {'configuration'.
				aWorkSession name , '/workbench'}.
	^ aFolder
]

{ #category : 'examples' }
GtLWorkbenchAgentImageConfigurationExamples >> imageWritesTheServiceTheLaunchUses [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.18 agent-workbench/request-9.3 with the folder''s .mcp.json delivering the servers, the agent image writes the MCP service a launch gives the agents (the first they get, the workbench image''s rule too), not every MCP service of the image: an MCP service added later with the same server name does not take its key, and the launch keeps the image''s entry'>
	| aWorkbench aRequest aWorkSession aService aRun theRows anEntry |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aRequest := self agentImageRequestIn: aWorkbench.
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
		equals: 'http://127.0.0.1:' , (aRun status boundPorts at: 'mcp') printString , '/'.
	self assert: aWorkSession stopAgent isDone.
	self
		assert: (aWorkSession launch: (GtLAgentLaunch newConversationWith: 'Next task')) isDone.
	self
		assert: aWorkSession agent currentRun mcpServers serviceNames asArray
		equals: #('mcp').
	self
		assert: (((self jsonOf: aWorkSession at: '.mcp.json') at: 'mcpServers') at: 'gtoolkit')
		equals: anEntry.
	^ theRows
]

{ #category : 'fixtures' }
GtLWorkbenchAgentImageConfigurationExamples >> jsonOf: aWorkSession at: aRelativePath [
	^ GtLCanonicalJson
		readFile: (aWorkSession agentFolder directory resolveString: aRelativePath)
]

{ #category : 'examples' }
GtLWorkbenchAgentImageConfigurationExamples >> launchOnAnotherServiceIsRefusedWhenTheImageWritesTheFolder [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.18 agent-workbench/request-9.3 when the agent image writes the agent folder and the folder''s .mcp.json delivers the servers, the image''s entry is for the MCP service the agents get by default: a launch on another service (Launch on, the send-prompt tool''s mcpServiceName, a resume of a run on it) is refused with the reason and the suggestion to deliver through the run''s own file, before any run is recorded; the default service launches'>
	| aWorkbench aRequest aWorkSession aRun anOperation theRuns aToolCall |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aRequest := self agentImageRequestIn: aWorkbench.
	self assert: (aRequest useMcpDeliveryChoice: #agentFolder) lastRefusal isNil.
	aWorkSession := self create: aRequest.
	aWorkSession addMcpService.
	aRun := self
			startImageOf: aWorkSession
			failingOn: #()
			vmSession: 'vm-session-2'.
	self assert: aWorkSession stopAgent isDone.
	theRuns := aWorkSession agent currentConversation runs size.
	anOperation := aWorkSession
			launch: ((GtLAgentLaunch newConversationWith: 'Next task') onMcpServiceNamed: 'mcp-2').
	self assert: anOperation isDone not.
	self
		assert: (anOperation summary
				includesSubstring: 'the agent image writes the agent folder''s .mcp.json with its service mcp only').
	self assert: (anOperation summary includesSubstring: 'the run''s own file').
	self assert: aWorkSession agent currentConversation runs size equals: theRuns.
	aToolCall := GtLWorkbenchMcpToolsExamples new
			call: (GtLSendPromptTool new workbench: aWorkbench)
			with: {'workSessionId' -> aWorkSession id.
					'prompt' -> 'Next task'.
					'newConversation' -> true.
					'mcpServiceName' -> 'mcp-2'} asDictionary.
	self assert: aToolCall result isGtLlmErrorResult.
	self
		assert: (aToolCall result targetObject errorMessage
				includesSubstring: (aWorkSession spec agentKind mcpDelivery
						refusalOfImageServices: #('mcp-2')
						in: aWorkSession)).
	self assert: aWorkSession agent currentConversation runs size equals: theRuns.
	self
		assert: (aWorkSession
				launch: ((GtLAgentLaunch newConversationWith: 'Next task') onMcpServiceNamed: 'mcp'))
				isDone.
	self
		assert: aWorkSession agent currentRun mcpServers serviceNames asArray
		equals: #('mcp').
	^ anOperation
]

{ #category : 'examples' }
GtLWorkbenchAgentImageConfigurationExamples >> nextStartWritesWhatTheWriterGivesNow [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.1 the image writes at every start what its writer gives now, with the code and the descriptor it runs with (here the title changed in the workbench image): a file it wrote and nobody edited is written again, so the writer of the copy wins after an update'>
	| aWorkSession aRun aFile |
	aWorkSession := self startedClientSession.
	aFile := aWorkSession agentFolder directory / '.claude' / 'rules'
			/ 'session.md'.
	self assert: (aFile contents endsWith: 'Fix the debugger').
	self
		assert: ((aWorkSession rename: 'Fix the debugger, part two') waitWithin: 10 seconds)
				isDone.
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
GtLWorkbenchAgentImageConfigurationExamples >> pageEditsReachTheFolderTheImageWrites [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.18 agent-workbench/request-4.14 the workbench image reads the instructions page again at Start and at Refresh configuration and renders the parts so resolved into agent-configuration.json before the agent image writes: an edit of the page reaches CLAUDE.md, while the spec keeps its snapshot'>
	| aWorkbench aRequest aPage aWorkSession aRun anAction aPlan aDigest |
	aWorkbench := GtLWorkbenchInstructionsExamples new workbenchWithARulesPage.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	aPage := aRequest createInstructionsPage.
	aWorkSession := (aWorkbench create: aRequest) workSession.
	aDigest := aWorkSession spec folderConfigurationDigest.
	aRun := self
			startImageOf: aWorkSession
			failingOn: #()
			vmSession: 'vm-session-2'.
	self answerRefreshesOf: aWorkSession by: aRun.
	aPage page addSnippet: (LeTextSnippet string: 'Explain each change.').
	anAction := GtLWorkbenchExamples new refreshActionOf: aWorkSession.
	aPlan := anAction plan.
	anAction confirm: aPlan.
	self assert: aPlan isDone description: [ aPlan summary ].
	self
		assert: ((aPlan steps
				detect: [ :each | each label = 'Ask the agent image what it would write' ])
				message includesSubstring: 'CLAUDE.md').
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
	self assert: aWorkSession spec folderConfigurationDigest equals: aDigest.
	^ aWorkSession
]

{ #category : 'fixtures' }
GtLWorkbenchAgentImageConfigurationExamples >> planOf: aRun [
	"The plan of the run's last step that writes the agent configuration: a client's after the built-in one."

	^ (aRun keptObjects values
		select: [ :each | each class = GtLAgentConfigurationPlan ]) last
]

{ #category : 'fixtures' }
GtLWorkbenchAgentImageConfigurationExamples >> recordFileOf: anEvent named: aCommand for: aRun [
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
GtLWorkbenchAgentImageConfigurationExamples >> refreshConfigurationAskedAgainAfterARestartAnswersItsRows [
	"Refresh configuration asked again with the same cause after the agent image started again (a new VM session) answers the rows of the earlier run as the agent journal holds them, so a retried workbench step neither writes again nor fails."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.6 a single-step run of a running agent image answers a plain value, updates the status, and answers the earlier run to a request with the same cause'>
	| aWorkSession aFirst theRows aSecond theRowsAgain |
	aWorkSession := self startedClientSession.
	aFirst := self
			startImageOf: aWorkSession
			failingOn: #()
			vmSession: 'vm-session-2'.
	theRows := GtLCanonicalJson
			read: (aFirst rewriteAgentConfigurationDryRun: false causedBy: 'workbench-vm-7-4#3').
	self assert: theRows notEmpty.
	aSecond := self
			startImageOf: aWorkSession
			failingOn: #()
			vmSession: 'vm-session-3'.
	theRowsAgain := GtLCanonicalJson
			read: (aSecond rewriteAgentConfigurationDryRun: false causedBy: 'workbench-vm-7-4#3').
	self assert: theRowsAgain equals: theRows.
	self
		assert: ((aSecond target operations
				select: [ :each | each causeId = 'workbench-vm-7-4#3' ])
				collect: [ :each | each id ]) asArray
		equals: {aFirst operation id copyReplaceAll: '-startup' with: '-2'}.
	^ theRowsAgain
]

{ #category : 'examples' }
GtLWorkbenchAgentImageConfigurationExamples >> refreshConfigurationAsksTheRunningImage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.1 decision 4: Refresh configuration of a running work session renders the agent configuration again, then asks the image through the control channel: the dry run, a step of its own when the plan runs, says what the image would write (here a rule file the user deleted is written again), then the image writes, with its own code; the workbench image writes none of the image''s files; each request names the workbench step that asks as its cause'>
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
	self
		assert: (aPlan steps collect: [ :each | each label ]) asArray
		equals: #('Render the agent configuration' 'Ask the agent image what it would write' 'Rewrite in the agent image').
	self assert: aFile exists not.
	anAction confirm: aPlan.
	self assert: aPlan isDone description: [ aPlan summary ].
	aStep := aPlan steps
			detect: [ :each | each label = 'Ask the agent image what it would write' ].
	self
		assert: (aStep message
				includesSubstring: 'write .claude/rules/scope-ui.md: removed since the agent image wrote it').
	self assert: aFile contents equals: '# Scope ui'.
	self
		assert: ((aWorkSession imageController controlChannel evaluations
				select: [ :each | each includesSubstring: 'rewriteAgentConfigurationDryRun:' ])
				collect: [ :each | 
					{GtLAgentImageStartup
							rewriteAgentConfigurationDryRunSource: true
							causedBy: aPlan id , '#2'.
						GtLAgentImageStartup
							rewriteAgentConfigurationDryRunSource: false
							causedBy: aPlan id , '#3'}
						detect: [ :aSource | each includesSubstring: aSource ]
						ifNone: [ each ] ]) asArray
		equals: {GtLAgentImageStartup
					rewriteAgentConfigurationDryRunSource: true
					causedBy: aPlan id , '#2'.
				GtLAgentImageStartup
					rewriteAgentConfigurationDryRunSource: false
					causedBy: aPlan id , '#3'}.
	^ aPlan
]

{ #category : 'examples' }
GtLWorkbenchAgentImageConfigurationExamples >> refreshConfigurationKeepsTheWritersRowBestEffort [
	"The row of a step in the agent image's status says whether the step is fatal, as its record does: the built-in writer is best effort, at the start, after Refresh configuration runs it again as a single step, and after a Refresh configuration that failed. Only the plan of a single step is never best effort."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.6 the status rows keep the step states and fatal flags of the run, also after a single-step run'>
	| aWorkSession aRun aLabel aRowOf theRows aFolder |
	aWorkSession := self startedClientSession.
	aRun := self
			startImageOf: aWorkSession
			failingOn: #()
			vmSession: 'vm-session-2'.
	aLabel := 'Write the agent configuration (the built-in configuration)'.
	aRowOf := [ ((GtLStartupStatus readFromDirectory: aWorkSession directory) steps
			detect: [ :each | (each at: 'label') = aLabel ]) copy ].
	theRows := OrderedCollection with: aRowOf value.
	aRun rewriteAgentConfigurationDryRun: false causedBy: 'workbench-vm-7-4#3'.
	theRows add: aRowOf value.
	aFolder := aWorkSession agentFolder directory.
	aFolder ensureDeleteAll.
	aFolder ensureCreateFile.
	self
		assert: ([ aRun rewriteAgentConfigurationDryRun: false causedBy: 'workbench-vm-7-4#4'.
			false ] on: Error do: [ :anError | anError return: true ]).
	theRows add: aRowOf value.
	self
		assert: (theRows collect: [ :each | (each at: 'state') -> (each at: 'fatal') ]) asArray
		equals: {'done' -> false.
				'done' -> false.
				'failed' -> false}.
	^ theRows
]

{ #category : 'examples' }
GtLWorkbenchAgentImageConfigurationExamples >> refreshOfAStoppedImageWritesAtTheNextStart [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.1 agent-workbench/request-9.18 Refresh configuration of a stopped work session renders the agent configuration only and asks nothing: its step says the image writes it at its next start; that start writes again a file the user deleted, but not a hook the user removed'>
	| aWorkSession anInstructions hasStop anAction aPlan |
	aWorkSession := self
			create: (self agentImageRequestIn: GtLWorkbenchExamples new memoryWorkbench).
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
		equals: #('Render the agent configuration').
	anAction confirm: aPlan.
	self assert: aPlan isDone description: [ aPlan summary ].
	self
		assert: (aPlan stepRuns first message
				beginsWith: GtLRefreshConfigurationPlanner notRunningNote).
	self assert: anInstructions exists not.
	self restartImageOf: aWorkSession.
	self assert: anInstructions exists.
	self assert: hasStop value not.
	^ aPlan
]

{ #category : 'examples' }
GtLWorkbenchAgentImageConfigurationExamples >> refreshThroughTheImageRestoresARemovedHook [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.18 agent-workbench/request-9.1 Refresh configuration through the control channel writes again a workbench hook the user removed, and its dry run says so; a start of the image does not'>
	| aWorkbench aWorkSession aRun aJson hasStop anAction aPlan aStep |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkSession := self create: (self agentImageRequestIn: aWorkbench).
	hasStop := [ ((self jsonOf: aWorkSession at: '.claude/settings.json')
			at: 'hooks') includesKey: 'Stop' ].
	self assert: hasStop value.
	aJson := self jsonOf: aWorkSession at: '.claude/settings.json'.
	(aJson at: 'hooks') removeKey: 'Stop'.
	GtLCanonicalJson
		write: aJson
		toFile: aWorkSession agentFolder directory / '.claude' / 'settings.json'.
	aRun := self
			startImageOf: aWorkSession
			failingOn: #()
			vmSession: 'vm-session-2'.
	self assert: hasStop value not.
	self answerRefreshesOf: aWorkSession by: aRun.
	anAction := GtLWorkbenchExamples new refreshActionOf: aWorkSession.
	aPlan := anAction plan.
	anAction confirm: aPlan.
	self assert: aPlan isDone description: [ aPlan summary ].
	aStep := aPlan steps
			detect: [ :each | each label = 'Ask the agent image what it would write' ].
	self
		assert: aStep message
		equals: 'would write: write .claude/settings.json hooks.Stop: 1 removed since the agent image added it'.
	self assert: hasStop value.
	^ aPlan
]

{ #category : 'fixtures' }
GtLWorkbenchAgentImageConfigurationExamples >> removeTheStopHookOf: aWorkSession [
	"As the user does it: the Stop hook goes from the agent folder's .claude/settings.json."

	| aJson |
	aJson := self jsonOf: aWorkSession at: '.claude/settings.json'.
	(aJson at: 'hooks') removeKey: 'Stop'.
	GtLCanonicalJson
		write: aJson
		toFile: aWorkSession agentFolder directory / '.claude' / 'settings.json'
]

{ #category : 'fixtures' }
GtLWorkbenchAgentImageConfigurationExamples >> requestIn: aWorkbench writer: aWriter [
	"A request of the fake profile whose image writes the agent configuration with aWriter, after the step that starts its MCP service."

	| aRequest |
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	aRequest draftSpec startupSteps
		add: (GtLWriteAgentConfigurationAction writer: aWriter).
	^ aRequest
]

{ #category : 'fixtures' }
GtLWorkbenchAgentImageConfigurationExamples >> restartImageOf: aWorkSession [
	"The workbench image writes the descriptor of the changed spec, then the image starts again."

	aWorkSession writeDescriptor.
	^ self
		startImageOf: aWorkSession
		failingOn: #()
		vmSession: 'vm-session-2'
]

{ #category : 'fixtures' }
GtLWorkbenchAgentImageConfigurationExamples >> rowOf: aPath in: aRun [
	^ (self planOf: aRun) rows
		detect: [ :each | each path = aPath and: [ each keyText isNil ] ]
]

{ #category : 'fixtures' }
GtLWorkbenchAgentImageConfigurationExamples >> sessionOn: aFolder in: aWorkbench scopes: theScopes [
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
GtLWorkbenchAgentImageConfigurationExamples >> sharedEntryWrittenAnewBelongsToItsWriter [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.1 a file or key two agent image records wrote the same is shared (the second''s row says so); when one of them writes it otherwise, the other no longer owns it and keeps it as written by the first, as for entries that differ from the start: the first keeps them'>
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
		equals: 'kept: written by the agent image (session-1, example)'.
	^ theAgainRows
]

{ #category : 'fixtures' }
GtLWorkbenchAgentImageConfigurationExamples >> startImageOf: aWorkSession environment: anEnvironment vmSession: anId [
	"The agent image's start, in process, on the descriptor the workbench image wrote: its startup steps run on the memory file system."

	| aRun |
	aRun := (GtLAgentImagePackageExamples new
			agentImageStartupOn: aWorkSession directory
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
GtLWorkbenchAgentImageConfigurationExamples >> startImageOf: aWorkSession failingOn: thePorts vmSession: anId [
	^ self
		startImageOf: aWorkSession
		environment: (GtLFakeAgentImageEnvironment failingOn: thePorts)
		vmSession: anId
]

{ #category : 'examples' }
GtLWorkbenchAgentImageConfigurationExamples >> startMcpServerGoesBeforeTheWriter [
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
GtLWorkbenchAgentImageConfigurationExamples >> startWithAFailingBuiltInWriterIsDoneAndShowsTheStep [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.18 Start of a work session whose agent image writes the agent folder, once the user''s .claude/settings.json there is no longer valid JSON, starts the image as a real start does: the built-in writer''s step is not fatal, so Start is done, the image is ready and its status names the failed step with its reason'>
	| aWorkbench aWorkSession anOperation aStatus anEntry |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkSession := self create: (self agentImageRequestIn: aWorkbench).
	self assert: aWorkSession stopAgent isDone.
	self assert: aWorkSession stopImage isDone.
	(GtLAtomicFile
		on: aWorkSession agentFolder directory / '.claude' / 'settings.json')
		write: '{ "hooks": { , }'.
	anOperation := aWorkSession startImage.
	self assert: anOperation isDone description: [ anOperation summary ].
	aStatus := aWorkSession imageController readStartupStatus.
	self assert: aStatus isReady.
	anEntry := aStatus steps
			detect: [ :each | (each at: 'label') beginsWith: 'Write the agent configuration' ].
	self assert: (anEntry at: 'state') asSymbol equals: #failed.
	self assert: (anEntry at: 'fatal') not.
	self assert: ((anEntry at: 'message') includesSubstring: 'not valid JSON').
	^ anEntry
]

{ #category : 'fixtures' }
GtLWorkbenchAgentImageConfigurationExamples >> startedClientSession [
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
GtLWorkbenchAgentImageConfigurationExamples >> startupScriptLoadsThePackagesWithOneLoader [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.1 the startup script loads all bootstrap packages, the agent-image packages without Gt4Llm-Workbench, with one Monticello loader that knows definitions moving between them, so an image with other workbench code never ends with a moved class half-moved, and then drops the pragmas of the classes the load made obsolete; the script still parses'>
	| aWorkSession aScript aContents |
	aWorkSession := self
			create: (self agentImageRequestIn: GtLWorkbenchExamples new memoryWorkbench).
	aScript := GtLStartupScript workSession: aWorkSession.
	aScript write.
	aContents := aScript file contents.
	self
		assert: (aContents allRangesOfSubstring: 'MCMultiPackageLoader new') size
		equals: 1.
	self assert: (aContents includesSubstring: 'MCPackageLoader new') not.
	self
		assert: (aContents
				includesSubstring: '#(''Gt4Llm-Host'' ''Gt4Llm-Operations'' ''Gt4Llm-Operations-Beacon'' ''Gt4Llm-Workbench-AgentImage'') ]').
	self
		assert: (aContents
				includesSubstring: '(thePragmas select: [ :each | each methodClass instanceSide isObsolete ])').
	self assert: (RBParser parseExpression: aContents) notNil.
	^ aContents
]

{ #category : 'examples' }
GtLWorkbenchAgentImageConfigurationExamples >> stepWithoutWriterGivesAReason [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.1 a step that writes the agent configuration without a writer (a session.json without its writer key) is a problem with its reason in the New session form, and the questions about it answer without failing'>
	| aRequest aStep aReadBack theProblems |
	aRequest := GtLWorkbenchExamples new
			requestIn: GtLWorkbenchExamples new memoryWorkbench.
	aReadBack := GtLWorkSessionSpec
			fromDictionary: (GtLCanonicalJson read: aRequest spec jsonString).
	aStep := GtLStartupAction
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
	self
		assert: (aRequest spec startupSteps select: [ :each | each writesBuiltInConfiguration ])
				size
		equals: 1.
	^ theProblems
]

{ #category : 'examples' }
GtLWorkbenchAgentImageConfigurationExamples >> twoWorkSessionsOnOneFolderKeepEachOthersFiles [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.1 two work sessions whose agent images write one user''s folder each own their own record (work session and writer): the second keeps the first one''s files and shares the file both write the same, the Delete of the first takes out only what its image alone wrote and nobody changed, and the second''s next start finds its files as it wrote them'>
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
				collect: [ :each | each workSessionName ]) asSet asArray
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
GtLWorkbenchAgentImageConfigurationExamples >> twoWritersOfOneWorkSessionKeepEachOthersFiles [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.1 agent-workbench/request-9.18 a client''s writer and the built-in writer on one work session each plan with a record of their own: neither removes what the other wrote, a file both want stays the built-in writer''s, which writes first, and the second''s row says so, and the next start changes nothing'>
	| aWorkbench aRequest aWorkSession aSecond aFolder theRows |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aRequest := self requestIn: aWorkbench writer: self clientWriter.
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
		equals: 'kept: written by the agent image (' , aWorkSession name
				, ', workbench)'.
	^ aFolder
]

{ #category : 'examples' }
GtLWorkbenchAgentImageConfigurationExamples >> usersElementEqualToAContributedOneStaysTheUsers [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.18 a user''s own list element equal to one a settings part contributes stays the user''s when the agent image writes the folder: no writer ever owns it, so the last Delete of the user''s folder leaves it there'>
	| theUsers anExamples aWorkbench aFolder aRequest aWorkSession |
	theUsers := GtLWorkbenchSettingsListExamples new allow: #('Bash(make)').
	anExamples := GtLWorkbenchExamples new.
	aWorkbench := anExamples memoryWorkbench.
	aFolder := anExamples
			usersFolderIn: aWorkbench
			files: {'.claude/settings.json' -> theUsers} asOrderedDictionary.
	aRequest := anExamples requestIn: aWorkbench.
	aRequest useExistingAgentFolder: aFolder fullName.
	aRequest draftSpec configurationParts
		add: (GtLSettingsPart
				settings: (GtLWorkbenchSettingsListExamples new allow: #('Bash(make)'))).
	aWorkSession := self create: aRequest.
	self restartImageOf: aWorkSession.
	self assert: aWorkSession stopAgent isDone.
	self assert: aWorkSession stopImage isDone.
	self assert: aWorkSession delete isDone.
	self
		assert: (GtLCanonicalJson
				textOf: (GtLCanonicalJson readFile: aFolder / '.claude' / 'settings.json'))
		equals: (GtLCanonicalJson textOf: theUsers).
	^ aFolder
]

{ #category : 'examples' }
GtLWorkbenchAgentImageConfigurationExamples >> writerBeforeTheMcpServiceIsAProblem [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.1 a step that writes the agent configuration before the step that starts an MCP service of the image is refused by the New session form: its entries would not name the port the service binds'>
	| aRequest theProblems |
	aRequest := GtLWorkbenchExamples new
			requestIn: GtLWorkbenchExamples new memoryWorkbench.
	aRequest draftSpec startupSteps
		addFirst: (GtLWriteAgentConfigurationAction writer: self clientWriter).
	theProblems := aRequest validate
			select: [ :each | each source = 'Agent folder' ].
	self assert: theProblems size equals: 1.
	self
		assert: (theProblems first text
				beginsWith: 'Write the agent configuration (Example client configuration) runs before Start MCP server (mcp)').
	^ theProblems
]

{ #category : 'fixtures' }
GtLWorkbenchAgentImageConfigurationExamples >> writerOf: aWorkSession [
	"The writer of the work session's step that writes the agent configuration: a client's, else the built-in one."

	| theSteps |
	theSteps := aWorkSession spec startupSteps
			select: [ :each | each isAgentConfigurationStep ].
	^ (theSteps
		detect: [ :each | each writesBuiltInConfiguration not ]
		ifNone: [ theSteps first ]) writer
]

{ #category : 'examples' }
GtLWorkbenchAgentImageConfigurationExamples >> writerStepSaysWhetherItsFailureStopsTheImage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.1 whether a writer step''s failure stops the image is the step''s choice (fatal), kept in session.json: without it a client''s writer is fatal and the built-in writer is not, and the built-in writer''s step of a spec says so, for an agent image whose code does not know the writer; a built-in writer made fatal fails the Start at its step when the user''s .claude/settings.json is no longer valid JSON'>
	| aWorkbench aWorkSession aStep anOperation aStatus anEntry |
	self
		assert: (GtLWriteAgentConfigurationAction writer: GtLWorkbenchConfigurationWriter new)
				isFatal not.
	self
		assert: ((GtLWriteAgentConfigurationAction writer: GtLWorkbenchConfigurationWriter new)
				fatal: true;
				isFatal).
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkSession := self create: (self agentImageRequestIn: aWorkbench).
	self assert: aWorkSession stopAgent isDone.
	self assert: aWorkSession stopImage isDone.
	aStep := aWorkSession spec startupSteps
			detect: [ :each | each isAgentConfigurationStep ].
	self assert: (aStep asSpecDictionary at: 'fatal') equals: false.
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
	aStatus := aWorkSession imageController readStartupStatus.
	anEntry := aStatus steps
			detect: [ :each | (each at: 'label') beginsWith: 'Write the agent configuration' ].
	self assert: (anEntry at: 'state') asSymbol equals: #failed.
	self assert: (anEntry at: 'fatal').
	^ anEntry
]

{ #category : 'examples' }
GtLWorkbenchAgentImageConfigurationExamples >> writtenByNamesTheOwnerOfEachKey [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.18 the work session''s Claude settings view names, per key, the writer of the folder that owns it, as the folder''s own view does: the keys of the workbench''s configuration are the agent image''s, in its record of the work session and the built-in writer, and its next start finds them as it wrote them'>
	| aWorkbench aWorkSession aRun theWriters aRow |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkSession := self create: (GtLWorkbenchExamples new requestIn: aWorkbench).
	aRun := self
			startImageOf: aWorkSession
			failingOn: #()
			vmSession: 'vm-session-2'.
	theWriters := ((aWorkSession gtClaudeSettingsFor: GtPhlowEmptyView new)
			itemsProviderComputation value
			collect: [ :each | (aWorkSession settingsRecordOf: each) writtenByText ])
			asSet.
	self
		assert: theWriters
		equals: {'the agent image (' , aWorkSession name , ', workbench)'} asSet.
	aRow := (self planOf: aRun) keyRows
			detect: [ :each | each keyText beginsWith: 'env.' ].
	self assert: aRow decision equals: #unchanged.
	^ theWriters
]
