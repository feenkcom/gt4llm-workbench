"
I show the memory of Claude Code per work session ({{gtClass:GtLClaudeMemory}}): what a Terminal run and an ACP run pass, the refusal of an agent image that cannot pass it, a change before the next run, the setting Claude Code memory of new work sessions, the memory words in any case and the refused folders (a file, the root, ~), the shared memory folders and their users, a folder named through a link as one folder ({{gtClass:GtLMemoryFolder}}), the memory of a folder inside a git repository or a worktree, the MCP tool launchWorkSession, the New session form with its explicit choice and its summary, the header, and Codex memories on or off, on the fakes of {{gtClass:GtLWorkbenchAcpExamples}}.
"
Class {
	#name : 'GtLWorkbenchMemoryExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Agent',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Agent'
}

{ #category : 'examples' }
GtLWorkbenchMemoryExamples >> aChangedMemoryReachesTheNextTerminalRun [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.10 agent-workbench/request-6.7 the header''s next-run properties offer the memory (Claude''s default, off, the memory folders) and show it; a change goes into the spec and the next run passes it'>
	| aWorkSession theProperties anOption aRun aScript |
	aWorkSession := self aTerminalRunPassesItsSharedMemoryFolder.
	theProperties := GtLNextRunProperties workSession: aWorkSession.
	anOption := theProperties configOptions
			detect: [ :each | (each at: 'id') = 'memory' ].
	self
		assert: ((anOption at: 'options') collect: [ :each | each at: 'name' ])
		equals: #('Claude''s default (the agent folder''s)' 'Off' 'Shared: parser').
	theProperties setConfigOption: 'memory' value: 'off'.
	self assert: theProperties failureText isNil.
	self
		assert: aWorkSession descriptorFile onDisk spec agentKind settings memory isOff.
	self
		assert: ((GtLNextRunProperties workSession: aWorkSession) summaryPairs
				detect: [ :each | each key = #memory ]) nextValue
		equals: 'Off'.
	self assert: aWorkSession stopAgent isDone.
	self
		assert: (aWorkSession launch: (GtLAgentLaunch continueConversationWith: 'Go on')) isDone.
	aRun := aWorkSession agent currentRun.
	aScript := (aWorkSession fileNamed: 'launch-' , aRun launchId , '.sh') contents.
	self assert: (aScript includesSubstring: '"autoMemoryEnabled":false').
	self assert: (aScript includesSubstring: 'autoMemoryDirectory') not.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchMemoryExamples >> aLiveAcpSessionShowsItsMemory [
	<gtExample>
	<return: #GtLAcpSessionProperties>
	<gtLRequirement: 'agent-workbench/request-6.10 the header of a live ACP session shows the memory of the run as a row of its own, beside the language and the context size, since the adapter has no option for it'>
	| aWorkSession aProperties |
	aWorkSession := GtLWorkbenchAcpExamples new acpWaitingForYou.
	aProperties := aWorkSession agentSessionProperties.
	aProperties refreshThen: [ :theProperties | theProperties ].
	self
		assert: (aProperties readOnlyRows detect: [ :each | each key = #memory ]) value
		equals: 'Claude''s default (the agent folder''s)'.
	^ aProperties
]

{ #category : 'examples' }
GtLWorkbenchMemoryExamples >> aMemoryFolderIsAFolderOfItsOwn [
	<gtExample>
	<return: #GtLWorkSessionRequest>
	<gtLRequirement: 'agent-workbench/request-6.10 a shared memory folder is a folder: the root of the file system, a file, or a path with ~ (the workbench stores absolute paths) is refused with why; . and .. are taken away, so one folder has one path; a folder in the spec without an absolute path is a problem of the request'>
	| aWorkbench aLayout aFile aRequest |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aLayout := aWorkbench layout.
	self
		assert: (GtLClaudeMemory problemOfText: '/')
		equals: 'no memory folder ''/'': the root of the file system cannot be a memory folder'.
	self
		assert: (GtLClaudeMemory problemOfText: '~/memory')
		equals: 'no memory ''~/memory'': ~ is not expanded, the workbench stores absolute paths: write the folder''s absolute path'.
	self
		assert: (GtLClaudeMemory fromText: '/shared/parser/../team-memory/.' in: aLayout) path
		equals: '/shared/team-memory'.
	aFile := (aLayout root fileSystem / 'shared' / 'notes.md') ensureCreateFile.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	aRequest claudeMemory: aFile fullName.
	self
		assert: aRequest lastRefusal text
		equals: 'the shared memory folder /shared/notes.md is a file, not a folder: name a memory folder or give the path of a folder'.
	self assert: aRequest claudeMemory isClaudesDefault.
	aRequest claudeAgentKind settings
		memory: (GtLClaudeMemory folder: aFile fullName).
	self
		assert: (aRequest validate
				anySatisfy: [ :each | each text includesSubstring: 'is a file, not a folder' ]).
	aRequest claudeAgentKind settings
		memory: (GtLClaudeMemory folder: 'team-memory').
	self
		assert: (aRequest validate
				anySatisfy: [ :each | 
					each text
						includesSubstring: 'the shared memory folder ''team-memory'' is not an absolute path' ]).
	^ aRequest
]

{ #category : 'examples' }
GtLWorkbenchMemoryExamples >> aMemoryFolderNamedThroughALinkIsOneFolder [
	<gtExample>
	<return: #GtLClaudeMemory>
	<gtLRequirement: 'agent-workbench/request-6.10 a memory folder named by a path through a link is stored by its real path, so one folder has one path and is listed once; a folder of the root named through a link is still named by its name'>
	| aDirectory aWorkbench aLayout aReal aLink aMemory |
	aDirectory := (FileLocator temp / ('gtl-memory-' , UUID new asString36))
			asFileReference ensureCreateDirectory.
	[ aWorkbench := GtLWorkbenchAgentImageSourceExamples new
			diskWorkbenchIn: aDirectory.
	aLayout := aWorkbench layout.
	aReal := aLayout realFileOf: (aDirectory / 'team-memory') ensureCreateDirectory.
	aLink := aDirectory / 'team-link'.
	aDirectory fileSystem store gtlSymlink: aReal fullName at: aLink fullName.
	self assert: aLink isSymlink.
	aMemory := GtLClaudeMemory fromText: aLink fullName in: aLayout.
	self assert: aMemory path equals: aReal fullName.
	self
		assert: (GtLClaudeMemory fromText: (aLink / 'parser') fullName in: aLayout) path
		equals: (aReal / 'parser') fullName.
	(aLayout memoriesDirectory / 'parser') ensureCreateDirectory.
	aDirectory fileSystem store
		gtlSymlink: aLayout memoriesDirectory fullName
		at: (aDirectory / 'memories-link') fullName.
	self
		assert: ((GtLClaudeMemory folder: (aDirectory / 'memories-link' / 'parser') fullName)
				textIn: aLayout)
		equals: 'parser'.
	self
		assert: (GtLMemoryFolder
				directory: aDirectory / 'memories-link' / 'parser'
				workbench: aWorkbench) isNamed ]
		ensure: [ GtLSafeDeletion new deleteTree: aDirectory ].
	^ aMemory
]

{ #category : 'examples' }
GtLWorkbenchMemoryExamples >> aMemoryRecordThatCannotBeReadSaysWhy [
	<gtExample>
	<return: #GtLClaudeMemory>
	<gtLRequirement: 'agent-workbench/request-6.10 a memory record of a spec that is not a record, or names a folder without its path, is refused with what it should be, not with an internal error'>
	| theProblems |
	theProblems := {'parser'.
			{'place' -> 'folder'} asDictionary.
			{'place' -> 'shelf'} asDictionary}
			collect: [ :each | 
				[ GtLClaudeMemory fromSpecDictionary: each.
				nil ] on: Error do: [ :anError | anError messageText ] ].
	self
		assert: theProblems first
		equals: 'the memory record ''parser'' is not a record: {"place": "agentFolder"}, {"place": "off"} or {"place": "folder", "path": <an absolute path>}'.
	self
		assert: (theProblems second includesSubstring: 'names a folder without its path').
	self
		assert: (theProblems third
				includesSubstring: 'names no place: agentFolder, off or folder').
	self
		assert: (GtLClaudeMemory fromSpecDictionary: {'place' -> 'off'} asDictionary) isOff.
	self
		assert: (GtLClaudeMemory folder: nil) printString
		equals: 'Claude memory: a folder without its path'.
	^ GtLClaudeMemory fromSpecDictionary: nil
]

{ #category : 'examples' }
GtLWorkbenchMemoryExamples >> aProfilesMemoryStaysUnderTheSetting [
	<gtExample>
	<return: #GtLWorkSessionRequest>
	<gtLRequirement: 'agent-workbench/request-6.10 the setting Claude Code memory of new work sessions fills only a memory nobody chose: a profile that names a memory keeps it'>
	| aWorkbench aProfile aRequest |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkbench settings at: #memoryOfNewWorkSessions put: 'team'.
	aProfile := aWorkbench profileNamed: 'Fake installation + Claude'.
	aProfile template agentKind settings memory: GtLClaudeMemory off.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	self assert: aRequest claudeMemory isOff.
	^ aRequest
]

{ #category : 'examples' }
GtLWorkbenchMemoryExamples >> aTerminalRunPassesItsSharedMemoryFolder [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.10 a Claude Code work session in a Terminal whose memory names a memory folder passes it as autoMemoryDirectory in --settings, the absolute path of <root>/memories/<name>, which the first launch makes through the host; the spec records it, the Overview names it and listWorkSessions reports its name'>
	| aWorkbench aWorkSession aFolder aLine thePrepare |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkSession := self claudeWorkSessionWithMemory: 'parser' in: aWorkbench.
	aFolder := aWorkbench layout memoriesDirectory / 'parser'.
	aLine := GtLWorkbenchExamples new commandLineOf: aWorkSession.
	self
		assert: (self settingsOfCommandLine: aLine)
		equals: (STONJSON
				fromString: '{"autoMemoryDirectory":"' , aFolder fullName , '","language":"English"}').
	self assert: aFolder isDirectory.
	self
		assert: (aWorkbench system host changes
				anySatisfy: [ :each | 
					(each at: 'intent') = 'ensureFolder'
						and: [ ((each at: 'native') indexOfSubCollection: 'memories/parser') > 0 ] ]).
	thePrepare := aWorkSession submissions lastOperation steps
			detect: [ :each | each label = 'Prepare launch' ].
	self
		assert: (thePrepare message
				includesSubstring: 'made the memory folder ' , aFolder fullName).
	self
		assert: (aWorkSession spec agentKind settings asSpecDictionary at: 'memory')
		equals: (OrderedDictionary new
				at: 'place' put: 'folder';
				at: 'path' put: aFolder fullName;
				yourself).
	self
		assert: (aWorkSession agentOverviewRows detect: [ :each | each label = 'Memory' ]) text
		equals: aFolder fullName , ' (shared memory folder parser)'.
	self assert: (GtLWorkSessionSummary of: aWorkSession) memory equals: 'parser'.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchMemoryExamples >> aWorktreeSharesTheMemoryOfItsMainRepository [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.10 a git worktree (.git a file naming <main>/.git/worktrees/<name>) shares the memory of its main repository, as Claude Code keys it'>
	| aRoot aMain aWorktree |
	aRoot := FileSystem memory root.
	aMain := aRoot / 'main'.
	(aMain / '.git' / 'worktrees' / 'feature') ensureCreateDirectory.
	aWorktree := (aRoot / 'feature') ensureCreateDirectory.
	aWorktree / '.git'
		writeStreamDo: [ :aStream | aStream nextPutAll: 'gitdir: /main/.git/worktrees/feature' ].
	self
		assert: (GtLClaudeFolder gitRepositoryRootOf: aWorktree / 'src')
		equals: aMain.
	self assert: (GtLClaudeFolder gitRepositoryRootOf: aMain) equals: aMain.
	self assert: (GtLClaudeFolder gitRepositoryRootOf: aRoot / 'elsewhere') isNil.
	^ aWorktree
]

{ #category : 'examples' }
GtLWorkbenchMemoryExamples >> aWorktreeWithARelativeGitdirSharesTheMemoryOfItsMainRepository [
	<gtExample>
	<return: #FileReference>
	<gtLRequirement: 'agent-workbench/request-6.10 a git worktree whose .git file names its main repository by a relative path (git worktree add --relative-paths) shares the memory of that main repository'>
	| aRoot aMain aWorktree |
	aRoot := FileSystem memory root.
	aMain := aRoot / 'src' / 'main'.
	(aMain / '.git' / 'worktrees' / 'feature') ensureCreateDirectory.
	aWorktree := (aRoot / 'src' / 'feature') ensureCreateDirectory.
	aWorktree / '.git'
		writeStreamDo: [ :aStream | aStream nextPutAll: 'gitdir: ../main/.git/worktrees/feature' ].
	self
		assert: (GtLClaudeFolder gitRepositoryRootOf: aWorktree / 'src')
		equals: aMain.
	^ aWorktree
]

{ #category : 'support' }
GtLWorkbenchMemoryExamples >> acpWorkSessionWithMemory: aString passingOptions: aBoolean [
	"A Claude Code work session through ACP whose memory the request names; the fake agent image's gt4llm passes Claude Code options when aBoolean. Answers the create operation."

	| acp aWorkbench aRequest |
	acp := GtLWorkbenchAcpExamples new.
	aWorkbench := acp workbenchWithNpm: #installs.
	acp acpImageOf: aWorkbench.
	aBoolean
		ifTrue: [ aWorkbench system host processes
				answer: 'true'
				toEvaluationsIncluding: 'readsClaudeCodeOptions' ].
	aRequest := acp acpRequestIn: aWorkbench.
	aRequest claudeMemory: aString.
	self assert: aRequest lastRefusal isNil.
	^ aWorkbench create: aRequest
]

{ #category : 'examples' }
GtLWorkbenchMemoryExamples >> anAcpRunPassesItsMemoryInTheClaudeCodeOptions [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.10 through ACP the memory reaches Claude Code as the settings of the Claude Code options (claudeCodeOptions settings autoMemoryDirectory), beside strictMcpConfig, as a Terminal passes it in --settings; the language travels on its own'>
	| anOperation aWorkSession aJson theOptions aFolder |
	anOperation := self acpWorkSessionWithMemory: 'parser' passingOptions: true.
	self assert: anOperation isDone description: [ anOperation summary ].
	aWorkSession := anOperation workSession.
	aFolder := aWorkSession workbench layout memoriesDirectory / 'parser'.
	aJson := GtLWorkbenchCodexAcpExamples new requestJsonOf: aWorkSession.
	theOptions := aJson at: 'claudeCodeOptions'.
	self
		assert: (theOptions at: 'settings')
		equals: (Dictionary new
				at: 'autoMemoryDirectory' put: aFolder fullName;
				yourself).
	self assert: (theOptions at: 'strictMcpConfig').
	self assert: (aJson at: 'language') equals: 'English'.
	self assert: aFolder isDirectory.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchMemoryExamples >> anAcpRunWithClaudesDefaultMemorySendsNoSettings [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.10 through ACP Claude''s default memory adds nothing to the Claude Code options, so an agent image whose gt4llm cannot pass them still starts, not strict, with its note'>
	| anOperation aJson |
	anOperation := self
			acpWorkSessionWithMemory: 'agentFolder'
			passingOptions: false.
	self assert: anOperation isDone description: [ anOperation summary ].
	aJson := GtLWorkbenchCodexAcpExamples new
			requestJsonOf: anOperation workSession.
	self
		assert: ((aJson at: 'claudeCodeOptions' ifAbsent: [ Dictionary new ])
				includesKey: 'settings') not.
	^ anOperation
]

{ #category : 'examples' }
GtLWorkbenchMemoryExamples >> anImageThatCannotPassSettingsRefusesAMemoryThroughAcp [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.10 a memory other than Claude''s default cannot reach Claude Code through an agent image whose gt4llm passes no Claude Code options (older releases): the start fails with the reason and what to do, also through the workbench tools, rather than run with another memory'>
	| anOperation |
	anOperation := self acpWorkSessionWithMemory: 'off' passingOptions: false.
	self assert: anOperation isDone not.
	self
		assert: (anOperation summary asString
				includesSubstring: 'this agent image''s gt4llm cannot pass Claude Code settings through ACP, so the memory Off cannot reach Claude Code: choose the memory Claude''s default, or start the agent in Terminal; through the workbench tools, sendPrompt with runMode terminal, or deleteWorkSession and launchWorkSession with another memory').
	^ anOperation
]

{ #category : 'support' }
GtLWorkbenchMemoryExamples >> claudeWorkSessionWithMemory: aString in: aWorkbench [
	"A Claude Code work session in a Terminal, created with the fakes, whose memory the request names as a script does."

	| aRequest |
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	aRequest claudeMemory: aString.
	self assert: aRequest lastRefusal isNil.
	^ GtLWorkbenchClaudeSettingsExamples new create: aRequest
]

{ #category : 'examples' }
GtLWorkbenchMemoryExamples >> claudesDefaultMemoryPassesNothing [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.10 Claude''s default memory passes no memory setting and writes no memory key into the spec; the Overview names the memory of the agent folder''s project in the Claude folder, which the work sessions started in that folder share'>
	| aWorkbench aWorkSession aKind aClaudeFolder |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkSession := GtLWorkbenchClaudeSettingsExamples new
			create: (GtLWorkbenchExamples new requestIn: aWorkbench).
	aKind := aWorkSession spec agentKind.
	self assert: aKind settings memory equals: GtLClaudeMemory agentFolder.
	self
		assert: (self
				settingsOfCommandLine: (GtLWorkbenchExamples new commandLineOf: aWorkSession))
		equals: (STONJSON fromString: '{"language":"English"}').
	self assert: (aKind settings asSpecDictionary includesKey: 'memory') not.
	aClaudeFolder := aKind claudeFolderIn: aWorkSession.
	self
		assert: (aKind memoryDirectoryIn: aWorkSession)
		equals: aClaudeFolder / 'projects'
				/ (GtLClaudeFolder slugOf: aWorkSession agentFolder directory) / 'memory'.
	self
		assert: ((aWorkSession agentOverviewRows detect: [ :each | each label = 'Memory' ]) text
				endsWith: '(Claude''s default: the agent folder''s project)').
	self
		assert: (GtLWorkSessionSummary of: aWorkSession) memory
		equals: 'agentFolder'.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchMemoryExamples >> codexMemoriesPassEnableOrDisable [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 Codex memories are on or off per run, or the Codex home''s own setting (the default, which passes nothing): in a Terminal --enable memories or --disable memories, through ACP features.memories in CODEX_CONFIG, merged with the servers it turns off'>
	| aSettings aSetup cx aWorkbench aRequest anOperation aWorkSession aConfig |
	aSetup := GtLPlainCodexSetup new.
	aSettings := GtLCodexSettings new.
	self
		assert: ((aSettings commandLineArgumentsFor: aSetup) includes: 'memories') not.
	aSettings memories: 'on'.
	self
		assert: ((aSettings commandLineArgumentsFor: aSetup) copyFrom: 5 to: 6)
		equals: #('--enable' 'memories').
	aSettings memories: 'off'.
	self
		assert: ((aSettings commandLineArgumentsFor: aSetup) copyFrom: 5 to: 6)
		equals: #('--disable' 'memories').
	self
		assert: (GtLCodexSettings new
				readSpecParameters: aSettings asSpecDictionary;
				yourself) memories
		equals: 'off'.
	cx := GtLWorkbenchCodexAcpExamples new.
	aWorkbench := cx
			codexAcpWorkbenchListing: GtLWorkbenchCodexExamples new codexListing.
	aRequest := cx codexAcpRequestIn: aWorkbench.
	aRequest codexMemories: 'on'.
	anOperation := aWorkbench create: aRequest.
	self assert: anOperation isDone description: [ anOperation summary ].
	aWorkSession := anOperation workSession.
	aConfig := STONJSON
			fromString: ((aWorkSession spec runMode
					environmentFor: aWorkSession agent currentRun
					in: aWorkSession) at: 'CODEX_CONFIG').
	self assert: ((aConfig at: 'features') at: 'memories').
	self
		assert: (aConfig at: 'mcp_servers') keys asSortedCollection asArray
		equals: #('docs' 'files').
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchMemoryExamples >> codexMemoriesReachCodexThroughAcpWithEveryDelivery [
	<gtExample>
	<return: #Dictionary>
	<gtLRequirement: 'agent-workbench/request-12.1 through ACP Codex''s memories reach Codex in CODEX_CONFIG also when the run turns off no server of its own (MCP delivery into the Codex home''s config), and CODEX_CONFIG keeps the features it inherits'>
	| cx aWorkbench aRequest aWorkSession aConfig aMerged |
	cx := GtLWorkbenchCodexAcpExamples new.
	aWorkbench := cx
			codexAcpWorkbenchListing: GtLWorkbenchCodexExamples new codexListing.
	aRequest := cx codexAcpRequestIn: aWorkbench.
	aRequest
		useMcpDeliveryChoice: #codexConfig;
		codexMemories: 'off'.
	self
		assert: aRequest lastRefusal isNil
		description: [ aRequest lastRefusal text ].
	aWorkSession := GtLWorkbenchCodexExamples new createdWorkSessionOf: aRequest.
	aConfig := STONJSON
			fromString: ((aWorkSession spec runMode
					environmentFor: aWorkSession agent currentRun
					in: aWorkSession) at: 'CODEX_CONFIG').
	self assert: ((aConfig at: 'features') at: 'memories') equals: false.
	aMerged := STONJSON
			fromString: (aWorkSession spec agentKind
					codexConfigJson: '{"features":{"shell_tool":true},"model":"gpt-5.5"}'
					withMemories: true).
	self
		assert: (aMerged at: 'features')
		equals: {'shell_tool' -> true.
				'memories' -> true} asDictionary.
	self assert: (aMerged at: 'model') equals: 'gpt-5.5'.
	^ aConfig
]

{ #category : 'examples' }
GtLWorkbenchMemoryExamples >> deleteOfAWorkSessionNeverTouchesItsMemoryFolder [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.10 a Delete of a work session leaves its shared memory folder and what it holds: the workbench never deletes a memory folder'>
	| aMemoryFolder aWorkSession |
	aMemoryFolder := self memoryFoldersListTheirUsers.
	aWorkSession := aMemoryFolder workSessions first.
	self assert: aWorkSession stopAgent isDone.
	self assert: aWorkSession stopImage isDone.
	self assert: aWorkSession delete isDone.
	self assert: (aMemoryFolder directory / 'MEMORY.md') exists.
	self assert: aMemoryFolder workSessions isEmpty.
	^ aMemoryFolder
]

{ #category : 'examples' }
GtLWorkbenchMemoryExamples >> launchWorkSessionTakesAMemory [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 launchWorkSession takes memory (for Claude Code agentFolder, off, a memory folder''s name or an absolute path; for Codex codexHome, on or off) and listWorkSessions reports it; a memory the agent cannot take is refused with what it takes, and nothing is created'>
	| aWorkbench theTools aTool aRequest theRows |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	theTools := GtLWorkbenchMcpToolsExamples new.
	theTools
		call: (GtLLaunchWorkSessionTool new workbench: aWorkbench)
		with: {'prompt' -> 'Reply with the word READY and nothing else.'.
				'memory' -> 'parser'} asDictionary.
	self
		assert: aWorkbench workSessions first spec agentKind settings memory isShared.
	theRows := (theTools
			jsonOf: (theTools
					call: (GtLListWorkSessionsTool new workbench: aWorkbench)
					with: Dictionary new)) at: 'summaries'.
	self assert: (theRows first at: 'memory') equals: 'parser'.
	aTool := GtLLaunchWorkSessionTool new workbench: aWorkbench.
	aRequest := GtLWorkSessionRequest
			workbench: aWorkbench
			profile: aWorkbench quickStartProfile.
	self
		assert: (aTool applyEditsFrom: {'memory' -> 'a/b'} asDictionary to: aRequest)
				errorMessage
		equals: 'launch argument memory ''a/b'': '
				, (GtLClaudeMemory problemOfText: 'a/b').
	self
		assert: (aTool
				applyEditsFrom: {'agent' -> 'codex'.
						'memory' -> 'on'} asDictionary
				to: aRequest) isNil.
	self assert: aRequest codexAgentKind settings memories equals: 'on'.
	self
		assert: (aTool applyEditsFrom: {'memory' -> 'parser'} asDictionary to: aRequest)
				errorMessage
		equals: 'launch argument memory ''parser'': no Codex memories ''parser'': codexHome, on or off ('
				, GtLCodexSettings memoriesNote , ')'.
	^ theRows
]

{ #category : 'examples' }
GtLWorkbenchMemoryExamples >> memoryFoldersListTheirUsers [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.10 the workbench lists its memory folders: those of <root>/memories and any folder a work session names, each with the work sessions that use it, named by title and name, and its files, MEMORY.md first'>
	| aWorkbench aFirst aSecond theFolders aParser |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aFirst := self claudeWorkSessionWithMemory: 'parser' in: aWorkbench.
	aSecond := self
			claudeWorkSessionWithMemory: '/shared/team-memory'
			in: aWorkbench.
	(aWorkbench layout memoriesDirectory / 'unused') ensureCreateDirectory.
	aParser := aWorkbench layout memoriesDirectory / 'parser'.
	aParser / 'testing.md'
		writeStreamDo: [ :aStream | aStream nextPutAll: '# Testing' ].
	aParser / 'MEMORY.md'
		writeStreamDo: [ :aStream | aStream nextPutAll: '- [Testing](testing.md)' ].
	theFolders := aWorkbench memoryFolders.
	self
		assert: (theFolders collect: [ :each | each name ])
		equals: #('parser' 'unused' '/shared/team-memory').
	self
		assert: (theFolders first workSessions collect: [ :each | each id ]) asArray
		equals: {aFirst id}.
	self
		assert: (theFolders last workSessions collect: [ :each | each id ]) asArray
		equals: {aSecond id}.
	self assert: theFolders second usersText equals: 'no work session'.
	self
		assert: theFolders first usersText
		equals: aFirst title , ' (' , aFirst name , ')'.
	self
		assert: (theFolders first files collect: [ :each | each basename ])
		equals: #('MEMORY.md' 'testing.md').
	self assert: theFolders first filesText equals: '2 files'.
	^ theFolders first
]

{ #category : 'examples' }
GtLWorkbenchMemoryExamples >> memoryOffTurnsAutoMemoryOffForTheRun [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.10 a Claude Code work session whose memory is off passes autoMemoryEnabled false in --settings and makes no memory folder; the Overview says Claude Code keeps no memory'>
	| aWorkbench aWorkSession |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkSession := self claudeWorkSessionWithMemory: 'off' in: aWorkbench.
	self
		assert: (self
				settingsOfCommandLine: (GtLWorkbenchExamples new commandLineOf: aWorkSession))
		equals: (STONJSON
				fromString: '{"autoMemoryEnabled":false,"language":"English"}').
	self assert: aWorkbench layout memoriesDirectory exists not.
	self
		assert: (aWorkSession agentOverviewRows detect: [ :each | each label = 'Memory' ]) text
		equals: 'off: Claude Code keeps no memory (autoMemoryEnabled false)'.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchMemoryExamples >> memoryRoundTripsInTheSpec [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.10 the memory is a key of the Claude Code settings record, place and path, at format version 1: a shared folder and off read back equal, and a record without the key is Claude''s default'>
	| theMemories |
	theMemories := {GtLClaudeMemory folder: '/work/memories/parser'.
			GtLClaudeMemory off.
			GtLClaudeMemory agentFolder}.
	theMemories
		do: [ :aMemory | 
			| aSettings aCopy |
			aSettings := GtLClaudeCodeSettings new
					memory: aMemory;
					yourself.
			aCopy := GtLClaudeCodeSettings new
					readSpecParameters: aSettings asSpecDictionary;
					yourself.
			self assert: aCopy memory equals: aMemory ].
	self
		assert: (GtLClaudeCodeSettings new
				readSpecParameters: Dictionary new;
				yourself) memory isClaudesDefault.
	^ theMemories
]

{ #category : 'examples' }
GtLWorkbenchMemoryExamples >> memoryTextsNameAFolderAPathOrOff [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.10 the texts of a memory choice: empty or agentFolder is Claude''s default, off is off, a name is <root>/memories/<name>, an absolute path is that folder; another text is refused with what is expected; each reads back as it was named'>
	| aLayout aMemory |
	aLayout := GtLWorkbenchExamples new memoryWorkbench layout.
	self assert: (GtLClaudeMemory fromText: '' in: aLayout) isClaudesDefault.
	self
		assert: (GtLClaudeMemory fromText: 'agentFolder' in: aLayout) isClaudesDefault.
	self assert: (GtLClaudeMemory fromText: 'off' in: aLayout) isOff.
	aMemory := GtLClaudeMemory fromText: 'parser' in: aLayout.
	self
		assert: aMemory path
		equals: (aLayout memoriesDirectory / 'parser') fullName.
	self assert: (aMemory textIn: aLayout) equals: 'parser'.
	aMemory := GtLClaudeMemory fromText: '/shared/team-memory/' in: aLayout.
	self assert: aMemory path equals: '/shared/team-memory'.
	self assert: (aMemory textIn: aLayout) equals: '/shared/team-memory'.
	self
		assert: (GtLClaudeMemory problemOfText: 'team/parser')
		equals: 'no memory ''team/parser'': agentFolder (Claude''s default), off, the name of a memory folder (lower-case letters a-z, digits and -) or an absolute path'.
	self assert: (GtLClaudeMemory problemOfText: '.hidden') notNil.
	^ aMemory
]

{ #category : 'examples' }
GtLWorkbenchMemoryExamples >> memoryWordsIgnoreCaseAndNoFolderIsNamedLikeOne [
	<gtExample>
	<return: #GtLWorkbench>
	<gtLRequirement: 'agent-workbench/request-6.10 the words of a memory choice are read ignoring case, in a script, launchWorkSession, the form and the setting: Off is off and AgentFolder Claude''s default; a word of Codex''s memories (on, codexHome) or a value that is no text is refused for Claude Code with what it takes, so no near miss becomes a shared memory folder; Codex takes its words in any case'>
	| aWorkbench aLayout theTools aTool aRequest anAnswer |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aLayout := aWorkbench layout.
	self assert: (GtLClaudeMemory fromText: 'Off' in: aLayout) isOff.
	self
		assert: (GtLClaudeMemory fromText: ' AGENTFOLDER ' in: aLayout) isClaudesDefault.
	self
		assert: (GtLClaudeMemory problemOfText: 'On')
		equals: 'no memory ''On'': on is a choice of Codex''s memories, not of Claude Code''s memory, which takes agentFolder (Claude''s default), off, the name of a memory folder (lower-case letters a-z, digits and -) or an absolute path'.
	self assert: (GtLClaudeMemory problemOfText: 'codexhome') notNil.
	self
		assert: (GtLClaudeMemory problemOfFolderText: 'OFF')
		equals: 'no memory folder ''OFF'': off is a memory choice of its own, not the name of a folder'.
	self assert: (GtLMemorySettingType new valueFrom: 'Off') equals: 'off'.
	self
		assert: (GtLMemorySettingType new problemOfJson: 'on')
		equals: (GtLClaudeMemory problemOfText: 'on').
	aWorkbench settings at: #memoryOfNewWorkSessions put: 'OFF'.
	self
		assert: (GtLWorkbenchExamples new requestIn: aWorkbench) claudeMemory isOff.
	aWorkbench settings at: #memoryOfNewWorkSessions put: nil.
	theTools := GtLWorkbenchMcpToolsExamples new.
	aTool := GtLLaunchWorkSessionTool new workbench: aWorkbench.
	aRequest := GtLWorkSessionRequest
			workbench: aWorkbench
			profile: aWorkbench quickStartProfile.
	self
		assert: (aTool applyEditsFrom: {'memory' -> 'on'} asDictionary to: aRequest)
				errorMessage
		equals: 'launch argument memory ''on'': '
				, (GtLClaudeMemory problemOfText: 'on').
	self
		assert: (aTool applyEditsFrom: {'memory' -> 3} asDictionary to: aRequest) errorMessage
		equals: 'launch argument memory 3: no memory 3: a text is expected, agentFolder (Claude''s default), off, the name of a memory folder (lower-case letters a-z, digits and -) or an absolute path'.
	self
		assert: (aTool applyEditsFrom: {'memory' -> 'Off'} asDictionary to: aRequest) isNil.
	self assert: aRequest claudeMemory isOff.
	self
		assert: (aTool
				applyEditsFrom: {'agent' -> 'codex'.
						'memory' -> 'On'} asDictionary
				to: aRequest) isNil.
	self assert: aRequest codexAgentKind settings memories equals: 'on'.
	anAnswer := theTools
			jsonOf: (theTools
					call: (GtLLaunchWorkSessionTool new workbench: aWorkbench)
					with: {'prompt' -> 'Reply with the word READY and nothing else.'.
							'memory' -> 'codexHome'} asDictionary).
	self
		assert: ((anAnswer at: 'errorMessage')
				beginsWith: 'launch argument memory ''codexHome'': ').
	self assert: aWorkbench workSessions isEmpty.
	^ aWorkbench
]

{ #category : 'support' }
GtLWorkbenchMemoryExamples >> settingsOfCommandLine: aLine [
	"The JSON a Claude Code command line passes in --settings."

	| aStart aText |
	aStart := (aLine indexOfSubCollection: '--settings ''') + '--settings ''' size.
	aText := aLine copyFrom: aStart to: (aLine indexOf: $' startingAt: aStart) - 1.
	^ STONJSON fromString: aText
]

{ #category : 'examples' }
GtLWorkbenchMemoryExamples >> theCodexFormSaysMemoriesArePerCodexHome [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 the New session form''s Codex section offers Memories (the Codex home''s setting, on, off) and says that Codex keeps memories per Codex home'>
	| aRequest aScripter aForms |
	aRequest := GtLWorkbenchCodexExamples new codexRequest.
	aScripter := GtLWorkbenchRequestFormExamples new scripterOnFormOf: aRequest.
	aForms := GtLWorkbenchRequestFormExamples new.
	self
		assert: (aScripter element query // #'codex-memories-codexHome') anyOne isActivated.
	aForms click: #'codex-memories-on' in: aScripter.
	self assert: aRequest codexAgentKind settings memories equals: 'on'.
	self
		assert: ((aScripter element query // BrEditor) all
				anySatisfy: [ :each | each text asString = GtLCodexSettings memoriesNote ]).
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchMemoryExamples >> theDefaultMemoryOfAFolderInsideAGitRepositoryIsTheRepositorys [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.10 Claude''s default memory of an agent folder inside a git repository is the memory of the repository''s root, shared by all its folders: the Overview says so, and the form notes that Claude Code keeps the approvals in the repository''s .claude/settings.local.json'>
	| aWorkbench aRepository aFolder aRequest aWorkSession aKind |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aRepository := aWorkbench agentHome / 'repository'.
	(aRepository / '.git') ensureCreateDirectory.
	aFolder := (aRepository / 'agents' / 'parser') ensureCreateDirectory.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	aRequest useExistingAgentFolder: aFolder fullName.
	self
		assert: (aRequest notes
				anySatisfy: [ :each | 
					each
						= ('the agent folder is inside the git repository ' , aRepository fullName
								, ': Claude Code keeps the approvals you give (don''t ask again) in its .claude/settings.local.json, which Delete does not touch, and Claude''s default memory is the one of the whole repository') ]).
	aWorkSession := GtLWorkbenchClaudeSettingsExamples new create: aRequest.
	aKind := aWorkSession spec agentKind.
	self
		assert: (aKind memoryDirectoryIn: aWorkSession)
		equals: (aKind claudeFolderIn: aWorkSession) / 'projects'
				/ (GtLClaudeFolder slugOf: aRepository) / 'memory'.
	self
		assert: ((aWorkSession agentOverviewRows detect: [ :each | each label = 'Memory' ]) text
				includesSubstring: 'inside the git repository ' , aRepository fullName).
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchMemoryExamples >> theFormKeepsWhatIsTypedUnderShared [
	<gtExample>
	<return: #BlScripter>
	<gtLRequirement: 'agent-workbench/request-6.10 the form''s memory choice is explicit: the field under Shared takes a memory folder''s name or an absolute path, and a memory word typed there (off) is refused as a name and changes neither the choice nor the folder typed before'>
	| aRequest aScripter aForms |
	aRequest := GtLWorkbenchExamples new
			requestIn: GtLWorkbenchExamples new memoryWorkbench.
	aScripter := GtLWorkbenchRequestFormExamples new scripterOnFormOf: aRequest.
	aForms := GtLWorkbenchRequestFormExamples new.
	aForms click: #'claude-memory-shared' in: aScripter.
	aRequest claudeSharedMemory: 'team'.
	aScripter pulseUntilReady.
	self
		assert: (aRequest claudeMemory textIn: aRequest workbench layout)
		equals: 'team'.
	aRequest claudeSharedMemory: 'off'.
	aScripter pulseUntilReady.
	self assert: aRequest lastRefusal notNil.
	self assert: aRequest claudeMemory isShared.
	self
		assert: (aScripter element query // #'claude-memory-shared') anyOne isActivated.
	self
		assert: (aScripter element query // #'claude-memory-text') anyOne visibility isVisible.
	self
		assert: (aRequest claudeMemory textIn: aRequest workbench layout)
		equals: 'team'.
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchMemoryExamples >> theFormOffersTheMemory [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.10 the New session form''s Claude Code section has a Memory row: Claude''s default, Shared (the name shared first, then any name or absolute path typed, with the memory folders in use) and Off; each click changes the request'>
	| aRequest aScripter aForms |
	aRequest := GtLWorkbenchExamples new
			requestIn: GtLWorkbenchExamples new memoryWorkbench.
	aScripter := GtLWorkbenchRequestFormExamples new scripterOnFormOf: aRequest.
	aForms := GtLWorkbenchRequestFormExamples new.
	self
		assert: (aScripter element query // #'claude-memory-agentFolder') anyOne isActivated.
	self
		assert: (aScripter element query // #'claude-memory-text') anyOne visibility isVisible
				not.
	aForms click: #'claude-memory-shared' in: aScripter.
	self
		assert: aRequest claudeMemory
		equals: (GtLClaudeMemory fromText: 'shared' in: aRequest workbench layout).
	self
		assert: (aScripter element query // #'claude-memory-text') anyOne text asString
		equals: 'shared'.
	self
		assert: ((aScripter element query // #'claude-memory-note') anyOne text asString
				includesSubstring: 'no memory folder yet').
	aForms click: #'claude-memory-off' in: aScripter.
	self assert: aRequest claudeMemory isOff.
	self assert: aRequest validate isEmpty.
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchMemoryExamples >> theFormSumsUpTheMemoryInTheSectionOfItsRow [
	<gtExample>
	<return: #GtLWorkSessionRequest>
	<gtLRequirement: 'agent-workbench/request-6.10 the form sums up the memory in the section that holds its row, Claude Code''s or Codex''s, not in the Model section: a memory folder of the root by its name, another by its path, Claude''s default by nothing'>
	| aWorkbench aRequest aScripter aForm aPath |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	aScripter := GtLWorkbenchRequestFormExamples new scripterOnFormOf: aRequest.
	aForm := (aScripter element query // GtLWorkSessionRequestElement) anyOne.
	self assert: ((aForm summaryOf: #claude) includesSubstring: 'memory') not.
	aRequest claudeMemory: 'team'.
	aForm refresh.
	aScripter pulseUntilReady.
	self assert: ((aForm summaryOf: #claude) endsWith: ' · memory team').
	self assert: ((aForm summaryOf: #model) includesSubstring: 'memory') not.
	aPath := (aWorkbench layout root parent / 'team') fullName.
	aRequest claudeMemory: aPath.
	aForm refresh.
	aScripter pulseUntilReady.
	self assert: ((aForm summaryOf: #claude) endsWith: ' · memory ' , aPath).
	aRequest claudeMemory: 'off'.
	aForm refresh.
	aScripter pulseUntilReady.
	self assert: ((aForm summaryOf: #claude) endsWith: ' · memory off').
	aRequest
		useCodexInTerminal;
		codexMemories: 'on'.
	aForm refresh.
	aScripter pulseUntilReady.
	self assert: ((aForm summaryOf: #codex) endsWith: ' · memories on').
	self assert: ((aForm summaryOf: #model) includesSubstring: 'memories') not.
	^ aRequest
]

{ #category : 'examples' }
GtLWorkbenchMemoryExamples >> theGitRepositoryNoteNamesTheRepositorysMemoryOnlyForClaudesDefault [
	<gtExample>
	<return: #GtLWorkSessionRequest>
	<gtLRequirement: 'agent-workbench/request-6.10 the note of an agent folder inside a git repository says that Claude''s default memory is the repository''s only while the memory is Claude''s default'>
	| aWorkbench aRepository aFolder aRequest aNote |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aRepository := aWorkbench agentHome / 'repository'.
	(aRepository / '.git') ensureCreateDirectory.
	aFolder := (aRepository / 'agents' / 'parser') ensureCreateDirectory.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	aRequest
		useExistingAgentFolder: aFolder fullName;
		claudeMemory: 'off'.
	aNote := aRequest notes
			detect: [ :each | each beginsWith: 'the agent folder is inside the git repository' ].
	self
		assert: aNote
		equals: 'the agent folder is inside the git repository ' , aRepository fullName
				, ': Claude Code keeps the approvals you give (don''t ask again) in its .claude/settings.local.json, which Delete does not touch'.
	^ aRequest
]

{ #category : 'examples' }
GtLWorkbenchMemoryExamples >> theHeaderOffersEveryMemoryFolderAndShowsASharedOne [
	<gtExample>
	<return: #GtLWorkSession>
	<gtLRequirement: 'agent-workbench/request-6.10 the header''s Memory of a Claude Code work session offers Claude''s default, off and every memory folder of the workbench, and shows a shared memory also when the next run keeps it, and when the next run goes back to Claude''s default'>
	| aWorkSession theProperties anOption |
	aWorkSession := self aTerminalRunPassesItsSharedMemoryFolder.
	(aWorkSession workbench layout memoriesDirectory / 'team')
		ensureCreateDirectory.
	theProperties := GtLNextRunProperties workSession: aWorkSession.
	self
		assert: (theProperties summaryPairs detect: [ :each | each key = #memory ]) valueText
		equals: 'Shared: parser'.
	anOption := theProperties configOptions
			detect: [ :each | (each at: 'id') = 'memory' ].
	self
		assert: ((anOption at: 'options') collect: [ :each | each at: 'name' ])
		equals: #('Claude''s default (the agent folder''s)' 'Off' 'Shared: parser' 'Shared: team').
	theProperties setConfigOption: 'memory' value: 'agentFolder'.
	self
		assert: ((GtLNextRunProperties workSession: aWorkSession) summaryPairs
				detect: [ :each | each key = #memory ]) nextValue
		equals: 'Claude''s default (the agent folder''s)'.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchMemoryExamples >> theSettingFillsANewRequest [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.10 the workbench setting Claude Code memory of new work sessions fills the memory of a new request''s Claude Code (a profile''s and an agent chosen in the form), the request may change it, a refused text is refused by the setting, and the workbench agent keeps Claude''s default'>
	| aWorkbench aRequest aFolder |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aFolder := aWorkbench layout memoriesDirectory / 'team'.
	aWorkbench settings at: #memoryOfNewWorkSessions put: 'team'.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	self
		assert: aRequest claudeMemory
		equals: (GtLClaudeMemory folder: aFolder fullName).
	aRequest useCodexInTerminal.
	aRequest useClaudeInTerminal.
	self assert: aRequest claudeMemory isShared.
	aRequest claudeMemory: 'agentFolder'.
	self assert: aRequest claudeMemory isClaudesDefault.
	self
		assert: (aRequest spec agentKind settings asSpecDictionary includesKey: 'memory') not.
	self
		assert: aWorkbench workbenchAgent spec agentKind settings memory isClaudesDefault.
	self
		assert: (GtLMemorySettingType new problemOfJson: 'a/b')
		equals: (GtLClaudeMemory problemOfText: 'a/b').
	self assert: (GtLMemorySettingType new valueFrom: ' ') isNil.
	^ aRequest
]
