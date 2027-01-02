"
I test the Claude folder of a work session, and that it is chosen apart from the Claude settings the workbench writes for the session.

My examples run on in-memory workbenches with fake processes and a fake terminal (no real Claude Code, no real HOME); many drive the New session form with a scripter. They cover:
- typing the folder: ~ is the agent's HOME, also in a profile, and Claude's default, however it is typed, is stored as none and sets no CLAUDE_CONFIG_DIR ({{gtMethod:GtLWorkbenchClaudeFolderExamples>>#typedClaudeFolderIsStoredAsAnAbsolutePath}}); another folder is stored as an absolute path, and a relative one is shown as typed and refused
- where the folder comes from: the request, a profile's CLAUDE_CONFIG_DIR or HOME, or the workbench setting claudeFolder ({{gtMethod:GtLWorkbenchClaudeFolderExamples>>#workbenchClaudeFolderIsWhereRequestsAndTheWorkbenchAgentStart}}); a switch of the Claude settings type keeps it, and the Conversation part searches it
- None and Bedrock: None writes nothing and removes no variable, Bedrock takes nothing from the Claude folder's settings, and the keys of an earlier setup go at the next write ({{gtMethod:GtLWorkbenchClaudeFolderExamples>>#defaultRequestWritesNoClaudeSettingsAndRemovesNoVariable}})
- the login ({{gtClass:GtLClaudeLogin}}): it is offered only for None, from the form and from the workbench's menu, and runs on the folder and HOME the agent runs with ({{gtMethod:GtLWorkbenchClaudeFolderExamples>>#loginRunsClaudeOnTheChosenFolderOnlyForNone}})
- what the form, the Overview and the Setup view of a work session ({{gtClass:GtLResolvedClaudeSetup}}) say about the folder

{{gtExample:GtLWorkbenchClaudeFolderExamples>>#workSessionSetupViewNamesTheFolderItRunsWith|codeExpanded=false|previewExpanded=true|previewHeight=200}}
"
Class {
	#name : 'GtLWorkbenchClaudeFolderExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Agent',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Agent'
}

{ #category : 'examples' }
GtLWorkbenchClaudeFolderExamples >> anEmptyLoginTokenIsNone [
	"An empty CLAUDE_CODE_OAUTH_TOKEN in the workbench image's environment logs nothing in: None offers the login into the Claude folder, names no token and passes none."

	<gtExample>
	<return: #GtLAgentEnvironmentResolution>
	<gtLRequirement: 'agent-workbench/request-6.8 an empty CLAUDE_CODE_OAUTH_TOKEN of the workbench image counts as not set: it is not passed and Log in is offered'>
	| aWorkbench aRequest aSetup aName aResolution |
	aName := GtLNoSettingsClaudeSetup loginTokenVariableName.
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	self assert: (aRequest useClaudeSetupChoice: #none) lastRefusal isNil.
	aSetup := aRequest claudeAgentKind setup.
	aWorkbench system inheritedEnvironment at: aName put: ''.
	self assert: (aSetup offersLoginIn: aWorkbench).
	self
		assert: ((aSetup notesIn: aWorkbench folder: nil)
				noneSatisfy: [ :each | each includesSubstring: aName ]).
	aResolution := GtLAgentEnvironmentResolution
			spec: (GtLAgentEnvironmentResolutionExamples new
					specWithNoneSetupAnd: GtLAgentEnvironmentVariables new)
			inherited: {aName -> ''} asDictionary
			agentHome: GtLAgentEnvironmentResolutionExamples new agentHome.
	self assert: (aResolution entries noneSatisfy: [ :each | each name = aName ]).
	^ aResolution
]

{ #category : 'examples' }
GtLWorkbenchClaudeFolderExamples >> bedrockTakesNoValueFromTheClaudeFoldersSettings [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-14.3 Bedrock written for the session takes its values from the workbench''s Bedrock settings and the agent home''s AWS configuration, never from the user settings of the Claude folder; a region the Claude folder''s settings give still counts for the check that Claude Code has one'>
	| aWorkbench aSettingsFile aSetup aRequest |
	aWorkbench := GtLWorkbenchClaudeSettingsExamples new
			workbenchWithAwsConfiguration.
	aSettingsFile := (aWorkbench agentHome / '.claude') ensureCreateDirectory
			/ 'settings.json'.
	GtLCanonicalJson
		write: (Dictionary new
				at: 'env'
					put: (Dictionary new
							at: 'AWS_PROFILE' put: 'prod';
							at: 'AWS_REGION' put: 'us-west-2';
							at: 'ANTHROPIC_DEFAULT_OPUS_MODEL' put: 'arn:aws:bedrock:opus';
							yourself);
				yourself)
		toFile: aSettingsFile.
	aSetup := (GtLWorkbenchExamples new requestIn: aWorkbench) claudeAgentKind
			setup.
	self assert: aSetup class equals: GtLBedrockClaudeSetup.
	self assert: aSetup awsProfile equals: 'gt-dev'.
	self assert: aSetup awsRegion equals: 'eu-central-1'.
	self
		assert: (aSetup modelIds at: 'opus')
		equals: 'eu.anthropic.claude-opus-5-5'.
	aWorkbench := self workbench.
	aWorkbench settings at: #bedrockAwsRegion put: nil.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	self assert: aRequest claudeAgentKind setup awsRegion isNil.
	self
		assert: (aRequest validate
				anySatisfy: [ :each | each text beginsWith: 'Claude Code through Bedrock needs an AWS region' ]).
	GtLCanonicalJson
		write: (Dictionary new
				at: 'env'
					put: (Dictionary new
							at: 'AWS_REGION' put: 'us-west-2';
							yourself);
				yourself)
		toFile: (aWorkbench agentHome / '.claude') ensureCreateDirectory
				/ 'settings.json'.
	self assert: aRequest validate isEmpty.
	^ aSetup
]

{ #category : 'examples' }
GtLWorkbenchClaudeFolderExamples >> claudeFolderSettingIsAnAbsolutePathOrInsideTheAgentHome [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-14.4 the workbench setting claudeFolder takes an absolute path, or ~ and ~/… for the agent home: a relative path is refused when it is typed, with a reason that names the setting, and when settings.json has one the default is used and the Settings view says why'>
	| aWorkbench aLabel aRead |
	aWorkbench := self defaultWorkbench.
	aLabel := (GtLWorkbenchSettings named: #claudeFolder ifNone: [ nil ]) label.
	#('claude-custom' '~someone/.claude' 'C:\claude')
		do: [ :each | 
			self
				assert: (aWorkbench changeSettingAt: #claudeFolder to: each)
				equals: aLabel , ': an absolute path, or ~/… inside the agent home, not ' , each.
			self assert: aWorkbench settings claudeFolder isNil ].
	#('~' '~/.claude-custom' '/agents/.claude-custom')
		do: [ :each | 
			self assert: (aWorkbench changeSettingAt: #claudeFolder to: each) isNil.
			self assert: aWorkbench settings claudeFolder equals: each ].
	aRead := GtLWorkbenchExamples new
			memoryWorkbenchWithSettings: (OrderedDictionary new
					at: 'claudeFolder' put: 'claude-custom';
					yourself).
	self assert: aRead settings claudeFolder isNil.
	self
		assert: (aRead settingsFile refusedValueOf: #claudeFolder)
		equals: 'settings.json has "claude-custom", not an absolute path or ~/… inside the agent home: the default (empty) is used and written at the next save'.
	self assert: aRead defaultClaudeFolder isNil.
	^ aRead settings
]

{ #category : 'examples' }
GtLWorkbenchClaudeFolderExamples >> claudeLoginWithoutClaudeCodeIsNil [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-14.1 a request without Claude Code, with Codex or without an agent, has no Claude login, as it has no Claude folder text'>
	| aRequest |
	aRequest := GtLWorkbenchExamples new requestIn: self workbench.
	self assert: aRequest claudeLogin notNil.
	aRequest useAgentKindChoice: #codex.
	self assert: aRequest claudeLogin isNil.
	self assert: aRequest claudeFolderText isNil.
	aRequest useNoAgent.
	self assert: aRequest claudeLogin isNil.
	^ aRequest
]

{ #category : 'examples' }
GtLWorkbenchClaudeFolderExamples >> claudeTextsNameTheClaudeSettingsAndCodexKeepsSignInTypes [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-14.3 the texts of Claude Code name its setup types as the Claude settings the workbench can write for a session, never sign-in types: the Settings row, its refusal, the note of a choice no longer offered and the refused choice; Codex keeps its sign-in types'>
	| aWorkbench aRequest theSettings |
	aWorkbench := self defaultWorkbench.
	theSettings := GtLWorkbenchSettings all.
	self
		assert: (theSettings detect: [ :each | each key = #claudeSetupTypes ]) label
		equals: 'Claude Code: Claude settings types offered'.
	self
		assert: (theSettings detect: [ :each | each key = #codexSetupTypes ]) label
		equals: 'Codex: sign-in types offered'.
	self
		assert: (aWorkbench changeSettingAt: #claudeSetupTypes to: 'unknown')
		equals: 'Claude Code: Claude settings types offered: no Claude settings type is named unknown: choose among none, bedrock'.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	self
		assert: (aRequest useClaudeSetupChoice: #bedrock) lastRefusal text
		equals: 'the Claude settings type Bedrock (bedrock) is not offered by this workbench (the setting claudeSetupTypes): choose one of none, or set it from a script with useClaudeSetup:'.
	aRequest useClaudeSetup: GtLBedrockClaudeSetup new.
	self
		assert: (aRequest notes
				includes: 'the Claude settings type Bedrock is not offered by this workbench (the setting claudeSetupTypes): Create still uses it').
	self
		assert: (aRequest notes , {aRequest agentKind summaryText}
				noneSatisfy: [ :each | each includesSubstring: 'sign-in' ]).
	^ aRequest
]

{ #category : 'examples' }
GtLWorkbenchClaudeFolderExamples >> conversationPartNamesTheClaudeFolderItSearches [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-14.2 the Conversation part names the Claude folder its Spotter searches, in its line and in the tooltip of Continue in a new work session…; typing another folder under How Claude Code runs changes both, and the Spotter searches that folder only'>
	| aRequest aScripter aForm |
	aRequest := GtLWorkbenchExamples new requestIn: self defaultWorkbench.
	aScripter := GtLWorkbenchRequestFormExamples new scripterOnFormOf: aRequest.
	aForm := (aScripter element query // GtLWorkSessionRequestElement) anyOne.
	GtLWorkbenchScripterExamples new
		type: '~/.claude-custom'
		into: #'claude-folder'
		in: aScripter.
	self
		assert: (self textOf: #conversationSearchFolder in: aScripter)
		equals: 'Searches the conversations of the Claude folder ~/.claude-custom (set under Claude Code)'.
	self
		assert: aForm conversationField searchTooltip
		equals: 'Search the conversations of the Claude folder ~/.claude-custom by title, id or recorded folder, or paste an id'.
	self
		assert: aRequest continuableConversations claudeFolder
		equals: aRequest workbench agentHome / '.claude-custom'.
	aRequest claudeFolder: '/Volumes/work/claude'.
	aForm refresh.
	self
		assert: (self textOf: #conversationSearchFolder in: aScripter)
		equals: 'Searches the conversations of the Claude folder /Volumes/work/claude (set under Claude Code)'.
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchClaudeFolderExamples >> defaultFormShowsOnlyTheClaudeFolder [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-14.3 agent-workbench/request-14.2 with the default offer (None only) the New session form shows how Claude Code runs as the Claude folder alone, with Log in…: no Claude settings to choose, no setup line and no note; the section sums it up as ~/.claude · no settings written, and the Conversation part names the folder it searches'>
	| aRequest aScripter aForm |
	aRequest := GtLWorkbenchExamples new requestIn: self defaultWorkbench.
	aScripter := GtLWorkbenchRequestFormExamples new scripterOnFormOf: aRequest.
	aForm := (aScripter element query // GtLWorkSessionRequestElement) anyOne.
	self assert: (self isShown: #'claude-folder' in: aScripter).
	self assert: (self isShown: #'claude-login' in: aScripter).
	self assert: (self isShown: #'claude-session-settings' in: aScripter) not.
	self assert: (self isShown: #'claude-setup-line' in: aScripter) not.
	self assert: aRequest notes isEmpty.
	self
		assert: (aForm summaryOf: #claude)
		equals: '~/.claude · no settings written'.
	self
		assert: (self textOf: #conversationSearchFolder in: aScripter)
		equals: 'Searches the conversations of the Claude folder ~/.claude (set under Claude Code)'.
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchClaudeFolderExamples >> defaultRequestWritesNoClaudeSettingsAndRemovesNoVariable [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-14.1 agent-workbench/request-14.3 a new request of a workbench with the default offer runs Claude Code with None on Claude''s default folder: the workbench writes no Claude settings for the session (no env key, no Bedrock switch) and sets or removes no Claude, AWS or Anthropic variable, so the folders'' own settings decide; the one it inherits is the workbench image''s Claude login token, when the image has it; Bedrock''s keys are pinned by bedrockSessionWritesItsSettingsIntoTheAgentFolder'>
	| aWorkbench aRequest aKind theClaudeEntries |
	aWorkbench := self defaultWorkbench.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	aKind := aRequest claudeAgentKind.
	self
		assert: ((aKind settingsFileEntriesFor: aRequest spec)
				noneSatisfy: [ :each | each keys first = 'env' ]).
	self assert: aKind setup removedVariableNames isEmpty.
	self assert: aKind setup literalEntries isEmpty.
	theClaudeEntries := (aWorkbench agentEnvironmentEntriesFor: aRequest spec)
			select: [ :each | 
				#('CLAUDE_' 'AWS_' 'ANTHROPIC_')
					anySatisfy: [ :aPrefix | each name beginsWith: aPrefix ] ].
	self assert: theClaudeEntries isEmpty.
	aWorkbench system inheritedEnvironment
		at: GtLNoSettingsClaudeSetup loginTokenVariableName
		put: 'example-login-4711'.
	theClaudeEntries := (aWorkbench agentEnvironmentEntriesFor: aRequest spec)
			select: [ :each | 
				#('CLAUDE_' 'AWS_' 'ANTHROPIC_')
					anySatisfy: [ :aPrefix | each name beginsWith: aPrefix ] ].
	self
		assert: (theClaudeEntries collect: [ :each | each name -> each source ]) asArray
		equals: {GtLNoSettingsClaudeSetup loginTokenVariableName -> #inherited}.
	^ aRequest
]

{ #category : 'fixtures' }
GtLWorkbenchClaudeFolderExamples >> defaultWorkbench [
	"A workbench with the offer every root starts with: None only."

	^ GtLWorkbenchSetupTypesExamples new defaultWorkbench
]

{ #category : 'examples' }
GtLWorkbenchClaudeFolderExamples >> editorShowsAFolderNotTypedInsideTheHomeAsTyped [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-14.1 agent-workbench/request-14.4 the Claude folder editor shows a folder that was not typed in it, one a script or the setting claudeFolder gave, as ~/… inside the agent''s HOME, the way the summaries name it'>
	| aWorkbench aRequest aScripter |
	aWorkbench := self defaultWorkbench.
	self
		assert: (aWorkbench changeSettingAt: #claudeFolder to: '~/.claude-bedrock') isNil.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	aScripter := GtLWorkbenchRequestFormExamples new scripterOnFormOf: aRequest.
	self
		assert: (self textOf: #'claude-folder' in: aScripter)
		equals: '~/.claude-bedrock'.
	aRequest
		claudeFolder: (aWorkbench agentHome / '.claude-custom') fullName.
	(aScripter element query // GtLWorkSessionRequestElement) anyOne refresh.
	self
		assert: (self textOf: #'claude-folder' in: aScripter)
		equals: '~/.claude-custom'.
	aRequest claudeFolder: '/Volumes/work/claude'.
	(aScripter element query // GtLWorkSessionRequestElement) anyOne refresh.
	self
		assert: (self textOf: #'claude-folder' in: aScripter)
		equals: '/Volumes/work/claude'.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchClaudeFolderExamples >> formKeepsTheClaudeFolderAsItIsTyped [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-14.1 the form''s Claude folder keeps the text as it is typed, character by character, though ~/.claude on the way is Claude''s default, stored as none'>
	| aRequest aScripter |
	aRequest := GtLWorkbenchExamples new requestIn: self defaultWorkbench.
	aScripter := GtLWorkbenchRequestFormExamples new scripterOnFormOf: aRequest.
	GtLWorkbenchScripterExamples new
		type: '~/.claude-bedrock'
		into: #'claude-folder'
		in: aScripter.
	self
		assert: (aScripter element query // #'claude-folder') anyOne text asString
		equals: '~/.claude-bedrock'.
	self
		assert: aRequest claudeAgentKind setup claudeFolder
		equals: (aRequest workbench agentHome / '.claude-bedrock') fullName.
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchClaudeFolderExamples >> formNamesTheFolderAProfileSets [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-14.1 agent-workbench/request-14.2 when the request chooses no Claude folder and its profile''s environment sets CLAUDE_CONFIG_DIR, the form names that folder under the empty editor, the Conversation part searches it, and Log in logs into it with the agent''s HOME'>
	| aWorkbench aProfile aRequest aScripter aScript |
	aWorkbench := self defaultWorkbench.
	aWorkbench terminalApplication: GtLExampleTerminalApplication new.
	aWorkbench changeSettingAt: #agentHome to: '/agents/home'.
	aProfile := GtLWorkbenchExamples new fakeProfile.
	aProfile template agentEnvironment
		at: 'CLAUDE_CONFIG_DIR'
		literal: '/agents/home/.claude-own'.
	aRequest := GtLWorkSessionRequest workbench: aWorkbench profile: aProfile.
	aScripter := GtLWorkbenchRequestFormExamples new scripterOnFormOf: aRequest.
	self assert: (self textOf: #'claude-folder' in: aScripter) equals: ''.
	self
		assert: (self textOf: #'claude-folder-in-use' in: aScripter)
		equals: 'empty: Claude Code runs with ~/.claude-own, the CLAUDE_CONFIG_DIR of the agent''s environment (its profile); type a folder to choose another'.
	self
		assert: (self textOf: #conversationSearchFolder in: aScripter)
		equals: 'Searches the conversations of the Claude folder ~/.claude-own (set under Claude Code)'.
	aScript := (aRequest claudeLogin) scriptText.
	self
		assert: (aScript
				includesSubstring: 'exec env HOME=''/agents/home'' CLAUDE_CONFIG_DIR=''/agents/home/.claude-own'' ').
	GtLWorkbenchScripterExamples new
		type: '~/.claude-custom'
		into: #'claude-folder'
		in: aScripter.
	self assert: (self isShown: #'claude-folder-in-use' in: aScripter) not.
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'accessing' }
GtLWorkbenchClaudeFolderExamples >> isShown: anId in: aScripter [
	^ GtLWorkbenchRequestFormExamples new isShown: anId in: aScripter
]

{ #category : 'examples' }
GtLWorkbenchClaudeFolderExamples >> keysOfAnEarlierSetupGoAtTheNextWrite [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-14.1 agent-workbench/request-14.3 a work session whose setup becomes None loses at Refresh configuration the provider keys the agent image wrote for its earlier setup, as its dry run says, such as Bedrock''s CLAUDE_CODE_USE_BEDROCK, and the workbench agent folder loses them when it is prepared again with None'>
	| aWorkbench aRequest aWorkSession aFile anAction aPlan aWorkbenchImageWorkbench aWorkbenchImageFile anImageExamples |
	aWorkbench := self workbench.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	aWorkSession := (aWorkbench create: aRequest) workSession.
	anImageExamples := GtLWorkbenchAgentImageConfigurationExamples new.
	anImageExamples
		answerRefreshesOf: aWorkSession
		by: (anImageExamples
				startImageOf: aWorkSession
				failingOn: #()
				vmSession: 'vm-session-2').
	aFile := aWorkSession agentFolder directory / '.claude' / 'settings.local.json'.
	self
		assert: (((GtLCanonicalJson readFile: aFile) at: 'env')
				includesKey: 'CLAUDE_CODE_USE_BEDROCK').
	aWorkSession spec agentKind setup: GtLNoSettingsClaudeSetup new.
	anAction := GtLWorkbenchExamples new refreshActionOf: aWorkSession.
	aPlan := anAction plan.
	anAction confirm: aPlan.
	self assert: aPlan isDone description: [ aPlan summary ].
	self
		assert: ((aPlan steps
				detect: [ :each | each label = 'Ask the agent image what it would write' ])
				message includesSubstring: 'env.CLAUDE_CODE_USE_BEDROCK').
	self assert: aFile exists not.
	aWorkbenchImageWorkbench := GtLWorkbenchClaudeSettingsExamples new
			bedrockWorkbench.
	aWorkbenchImageFile := (aWorkbenchImageWorkbench workbenchAgent
			prepareFolderForMcpPort: 8399) directory / '.claude' / 'settings.local.json'.
	self
		assert: (((GtLCanonicalJson readFile: aWorkbenchImageFile) at: 'env')
				includesKey: 'CLAUDE_CODE_USE_BEDROCK').
	self
		assert: (aWorkbenchImageWorkbench changeSettingAt: #claudeSetupTypes to: 'none') isNil.
	aWorkbenchImageWorkbench workbenchAgent prepareFolderForMcpPort: 8399.
	self assert: aWorkbenchImageFile exists not.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchClaudeFolderExamples >> loginFromTheFormRunsTheClaudeCodeOfTheRequest [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-14.1 Log in… of the form runs the Claude Code of the request, its own executable included, on the request''s Claude folder'>
	| aWorkbench aRequest aScripter aScript |
	aWorkbench := self defaultWorkbench.
	aWorkbench terminalApplication: GtLExampleTerminalApplication new.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	aRequest claudeAgentKind executable: '/opt/claude/bin/claude'.
	aScripter := GtLWorkbenchRequestFormExamples new scripterOnFormOf: aRequest.
	GtLWorkbenchScripterExamples new
		type: '~/.claude-custom'
		into: #'claude-folder'
		in: aScripter.
	GtLWorkbenchRequestFormExamples new click: #'claude-login' in: aScripter.
	self
		assert: aWorkbench system host processes commands last arguments asArray
		equals: {aRequest claudeLogin scriptFile fullName}.
	aScript := aRequest claudeLogin scriptFile contents.
	self
		assert: (aScript
				includesSubstring: 'exec env CLAUDE_CONFIG_DIR='
						, (GtLCommand shellQuoted: (aWorkbench agentHome / '.claude-custom') fullName)
						, ' HOME=' , (GtLCommand shellQuoted: aWorkbench agentHome fullName)
						, ' ''/opt/claude/bin/claude''').
	^ aScript
]

{ #category : 'examples' }
GtLWorkbenchClaudeFolderExamples >> loginOnClaudesDefaultFolderUsesTheAgentHome [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-14.1 Log in on Claude''s default folder runs Claude Code with the HOME its work sessions get, so the login lands in ~/.claude of the agent home, not of the terminal''s own HOME'>
	| aWorkbench aRequest aLogin |
	aWorkbench := self defaultWorkbench.
	aWorkbench terminalApplication: GtLExampleTerminalApplication new.
	aWorkbench changeSettingAt: #agentHome to: '/agents/home'.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	aLogin := aRequest claudeLogin.
	self assert: aLogin folderName equals: '/agents/home/.claude'.
	self
		assert: (aLogin scriptText lines includes: 'exec env HOME=''/agents/home'' ''claude''').
	^ aLogin
]

{ #category : 'examples' }
GtLWorkbenchClaudeFolderExamples >> loginRunsClaudeOnTheChosenFolderOnlyForNone [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-14.1 Log in opens a terminal running Claude Code on the request''s Claude folder for None, on any folder: with CLAUDE_CONFIG_DIR for a chosen folder, without it for Claude''s default, which it names by its path; Bedrock offers no login'>
	| aWorkbench aRequest aDefaultLogin aLogin |
	aWorkbench := self defaultWorkbench.
	aWorkbench terminalApplication: GtLExampleTerminalApplication new.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	self assert: aRequest claudeAgentKind setup offersLogin.
	aDefaultLogin := aRequest claudeLogin open.
	self
		assert: aDefaultLogin folderName
		equals: (aWorkbench agentHome / '.claude') fullName.
	self
		assert: (aDefaultLogin scriptFile contents includesSubstring: 'CLAUDE_CONFIG_DIR') not.
	self
		assert: (aDefaultLogin scriptFile contents
				includesSubstring: 'exec env HOME=' , (GtLCommand shellQuoted: aWorkbench agentHome fullName)
						, ' ''claude''').
	aRequest claudeFolder: '~/.claude-custom'.
	aLogin := aRequest claudeLogin open.
	self
		assert: (aLogin scriptFile contents
				includesSubstring: 'exec env CLAUDE_CONFIG_DIR='
						, (GtLCommand shellQuoted: (aWorkbench agentHome / '.claude-custom') fullName)
						, ' HOME=' , (GtLCommand shellQuoted: aWorkbench agentHome fullName)
						, ' ''claude''').
	self
		assert: aWorkbench system host processes commands last arguments asArray
		equals: {aLogin scriptFile fullName}.
	self assert: GtLBedrockClaudeSetup new offersLogin not.
	^ aLogin
]

{ #category : 'examples' }
GtLWorkbenchClaudeFolderExamples >> newClaudeFolderSaysToLogInFirst [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-14.1 a chosen Claude folder that does not exist yet, has no .claude.json (no login) or one without hasCompletedOnboarding (a run through ACP writes one), gives a note, not a problem, that names the folder as the editor shows it: log in first, or Claude Code in a Terminal stops at its first-run onboarding; Claude''s default folder and a folder logged in to give none'>
	| aWorkbench aRequest aFolder theNotes |
	aWorkbench := self defaultWorkbench.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	theNotes := [ aRequest notes
			select: [ :each | each beginsWith: 'the Claude folder ' ] ].
	self assert: theNotes value isEmpty.
	aRequest claudeFolder: '~/.claude-custom'.
	aFolder := aWorkbench agentHome / '.claude-custom'.
	self
		assert: theNotes value asArray
		equals: #('the Claude folder ~/.claude-custom does not exist yet: log in first (Log in…), or Claude Code in a Terminal stops at its first-run onboarding').
	self assert: aRequest validate isEmpty.
	aFolder ensureCreateDirectory.
	self assert: (theNotes value first includesSubstring: ' has no login yet: ').
	aFolder / '.claude.json' writeStreamDo: [ :aStream | aStream nextPutAll: '{}' ].
	self
		assert: (theNotes value first
				includesSubstring: ' has not been through Claude Code''s first-run onboarding yet: ').
	(aFolder / '.claude.json') ensureDelete
		writeStreamDo: [ :aStream | aStream nextPutAll: '{"hasCompletedOnboarding": true}' ].
	self assert: theNotes value isEmpty.
	^ aRequest
]

{ #category : 'examples' }
GtLWorkbenchClaudeFolderExamples >> noneIsTheChoiceNameOfTheOfferAndOfSettingsJson [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-14.3 None is named none in the offer setting, in settings.json and in the choice edits, and agentFolder and plain are no names of it; a typed name no Claude settings for the session has is refused with the known names, while one that settings.json gives (from a newer workbench) is kept, also when a checkbox of the Settings view changes the offer'>
	| aWorkbench aRequest aNewer aScripter |
	aWorkbench := self defaultWorkbench.
	self
		assert: (aWorkbench changeSettingAt: #claudeSetupTypes to: 'none, bedrock') isNil.
	self
		assert: (aWorkbench settings setupTypesOf: GtLClaudeCodeAgentKind)
		equals: #(#none #bedrock).
	self
		assert: ((GtLCanonicalJson readFile: aWorkbench layout settingsFile)
				at: 'claudeSetupTypes') asArray
		equals: #('none' 'bedrock').
	self
		assert: (aWorkbench changeSettingAt: #claudeSetupTypes to: 'nonee, bedrock')
		equals: 'Claude Code: Claude settings types offered: no Claude settings type is named nonee: choose among none, bedrock'.
	self
		assert: (aWorkbench changeSettingAt: #claudeSetupTypes to: 'agentFolder, bedrock')
		equals: 'Claude Code: Claude settings types offered: no Claude settings type is named agentFolder: choose among none, bedrock'.
	self
		assert: (aWorkbench changeSettingAt: #codexSetupTypes to: 'plian')
		equals: 'Codex: sign-in types offered: no sign-in type is named plian: choose among plain, codexHome'.
	self
		assert: (aWorkbench settings setupTypesOf: GtLClaudeCodeAgentKind)
		equals: #(#none #bedrock).
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	self assert: (aRequest useClaudeSetupChoice: #bedrock) lastRefusal isNil.
	self assert: (aRequest useClaudeSetupChoice: #none) lastRefusal isNil.
	self assert: aRequest claudeAgentKind setup formChoice equals: #none.
	#(#agentFolder #plain)
		do: [ :aChoice | 
			self
				assert: (aRequest useClaudeSetupChoice: aChoice) lastRefusal text
				equals: 'no Claude settings type is offered as ' , aChoice
						, ': choose one of none, bedrock' ].
	self assert: aRequest claudeAgentKind setup formChoice equals: #none.
	aNewer := GtLWorkbenchExamples new
			memoryWorkbenchWithSettings: (Dictionary new
					at: 'claudeSetupTypes' put: #('none' 'future');
					yourself).
	aScripter := GtLWorkbenchSetupTypesExamples new settingsScripterOn: aNewer.
	GtLWorkbenchScripterExamples new
		click: #'setting-claudeSetupTypes-bedrock'
		in: aScripter.
	self
		assert: (aNewer settings setupTypesOf: GtLClaudeCodeAgentKind)
		equals: #(#none #future #bedrock).
	self
		assert: (aScripter element query // #'refusal-claudeSetupTypes') anyOne text asString
		equals: ''.
	^ aWorkbench
]

{ #category : 'examples' }
GtLWorkbenchClaudeFolderExamples >> offeredBedrockIsAChoiceUnderTheClaudeFolder [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-14.3 a workbench that offers Bedrock besides None shows, under the Claude folder, the choice Claude settings written for this session: None (the no settings written) with no box, Bedrock with its box; the section sums up the folder and the choice, such as ~/.claude-bedrock · Bedrock · <profile> · <region>'>
	| aRequest aScripter aForm theChildren |
	aRequest := GtLWorkbenchExamples new requestIn: self workbench.
	aRequest useClaudeSetupChoice: #none.
	aScripter := GtLWorkbenchRequestFormExamples new scripterOnFormOf: aRequest.
	aForm := (aScripter element query // GtLWorkSessionRequestElement) anyOne.
	theChildren := (aScripter element query // #'claude-settings') anyOne children
			asArray.
	self
		assert: (theChildren
				findFirst: [ :each | (each query // #'claude-folder') all notEmpty ])
				< (theChildren
						findFirst: [ :each | each id asSymbol = #'claude-session-settings' ]).
	self assert: (self isShown: #'claude-session-settings' in: aScripter).
	self
		assert: (((aScripter element query // #'claude-setup') anyOne query // BrToggle) all
				asArray collect: [ :each | each label asString ])
		equals: #('Bedrock' 'None: the Claude folder''s and the project''s own settings').
	self assert: (self isShown: #'claude-setup-line' in: aScripter) not.
	self assert: (self isShown: #'claude-bedrock-pane' in: aScripter) not.
	self
		assert: (aForm summaryOf: #claude)
		equals: '~/.claude · no settings written'.
	GtLWorkbenchScripterExamples new
		type: '~/.claude-bedrock'
		into: #'claude-folder'
		in: aScripter.
	GtLWorkbenchRequestFormExamples new
		click: #'claude-setup-bedrock'
		in: aScripter.
	self assert: aRequest claudeAgentKind setup class equals: GtLBedrockClaudeSetup.
	self assert: (self isShown: #'claude-bedrock-pane' in: aScripter).
	self
		assert: (aForm summaryOf: #claude)
		equals: '~/.claude-bedrock · Bedrock · '
				, (aRequest claudeAgentKind setup awsProfile ifNil: [ 'no AWS profile' ])
				, ' · ' , aRequest claudeAgentKind setup awsRegion.
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchClaudeFolderExamples >> profileHomeIsTheHomeOfTheClaudeFolderTexts [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-14.1 agent-workbench/request-14.2 when the request''s profile sets HOME, the form names the folder Claude Code then runs with, the .claude of that HOME, without claiming a CLAUDE_CONFIG_DIR, and the summary, the Conversation line and the note of a new folder write ~ for that HOME'>
	| aWorkbench aProfile aRequest aScripter aForm |
	aWorkbench := self defaultWorkbench.
	aWorkbench changeSettingAt: #agentHome to: '/agents/home'.
	aProfile := GtLWorkbenchExamples new fakeProfile.
	aProfile template agentEnvironment at: 'HOME' literal: '/profile/home'.
	aRequest := GtLWorkSessionRequest workbench: aWorkbench profile: aProfile.
	aScripter := GtLWorkbenchRequestFormExamples new scripterOnFormOf: aRequest.
	aForm := (aScripter element query // GtLWorkSessionRequestElement) anyOne.
	self
		assert: (self textOf: #'claude-folder-in-use' in: aScripter)
		equals: 'empty: Claude Code runs with ~/.claude, the .claude of its HOME /profile/home (its profile); type a folder to choose another'.
	self
		assert: (aForm summaryOf: #claude)
		equals: '~/.claude · no settings written'.
	GtLWorkbenchScripterExamples new
		type: '~/.claude-custom'
		into: #'claude-folder'
		in: aScripter.
	self assert: (self isShown: #'claude-folder-in-use' in: aScripter) not.
	self
		assert: (aForm summaryOf: #claude)
		equals: '~/.claude-custom · no settings written'.
	self
		assert: (self textOf: #conversationSearchFolder in: aScripter)
		equals: 'Searches the conversations of the Claude folder ~/.claude-custom (set under Claude Code)'.
	self
		assert: (aRequest notes select: [ :each | each beginsWith: 'the Claude folder ' ])
				asArray
		equals: #('the Claude folder ~/.claude-custom does not exist yet: log in first (Log in…), or Claude Code in a Terminal stops at its first-run onboarding').
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchClaudeFolderExamples >> relativeFolderIsShownAsTyped [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-14.1 agent-workbench/request-14.2 a relative Claude folder, refused at Create, is shown as typed in the Conversation line and the folder text, not as a path under /'>
	| aRequest aScripter |
	aRequest := GtLWorkbenchExamples new requestIn: self workbench.
	aRequest claudeFolder: '../claude-rel'.
	self assert: aRequest claudeFolderText equals: '../claude-rel'.
	aScripter := GtLWorkbenchRequestFormExamples new scripterOnFormOf: aRequest.
	self
		assert: (self textOf: #conversationSearchFolder in: aScripter)
		equals: 'Searches the conversations of the Claude folder ../claude-rel (set under Claude Code)'.
	self
		assert: (aRequest validate
				anySatisfy: [ :each | each text = 'the Claude folder must be an absolute path: ../claude-rel' ]).
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchClaudeFolderExamples >> sessionSettingsShowWhenTheOnlyOfferedOneWritesSomething [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-14.3 the form hides the Claude settings for the session only when the one the workbench offers writes nothing and has nothing to fill in (None); a client''s that is offered alone shows its line'>
	| aWorkbench aRequest aScripter |
	aWorkbench := self defaultWorkbench.
	aWorkbench system exampleFormChoiceClasses: {GtLExampleGatewayClaudeSetup}.
	aWorkbench settings
		at: GtLClaudeCodeAgentKind setupTypesSettingKey
		put: #(#exampleGateway).
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	self
		assert: aRequest claudeAgentKind setup class
		equals: GtLExampleGatewayClaudeSetup.
	aScripter := GtLWorkbenchRequestFormExamples new scripterOnFormOf: aRequest.
	self assert: (self isShown: #'claude-session-settings' in: aScripter).
	self
		assert: (self textOf: #'claude-setup-line' in: aScripter)
		equals: GtLExampleGatewayClaudeSetup formLabel.
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchClaudeFolderExamples >> settingsCheckboxesFollowTheOfferOrder [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-14.3 the Settings view shows the Claude settings types checked first, in the order they are offered, so the first checked is visibly the choice of a new work session; an unchecked one goes after the checked ones, and checking it puts it last of them; the description says so'>
	| aWorkbench aScripter anOrder theNone theBedrock |
	aWorkbench := self defaultWorkbench.
	aScripter := GtLWorkbenchSetupTypesExamples new settingsScripterOn: aWorkbench.
	theNone := #'setting-claudeSetupTypes-none'.
	theBedrock := #'setting-claudeSetupTypes-bedrock'.
	anOrder := [ ({theNone.
			theBedrock}
			sorted: [ :a :b | 
				| aRow aRowB |
				aRow := (aScripter element query // a) anyOne parent.
				aRowB := (aScripter element query // b) anyOne parent.
				(aRow parent childIndexOf: aRow) <= (aRowB parent childIndexOf: aRowB) ])
			asArray ].
	self
		assert: anOrder value
		equals: {theNone.
				theBedrock}.
	GtLWorkbenchScripterExamples new click: theBedrock in: aScripter.
	GtLWorkbenchScripterExamples new click: theNone in: aScripter.
	self
		assert: (aWorkbench settings setupTypesOf: GtLClaudeCodeAgentKind)
		equals: #(#bedrock).
	self
		assert: anOrder value
		equals: {theBedrock.
				theNone}.
	GtLWorkbenchScripterExamples new click: theNone in: aScripter.
	self
		assert: (aWorkbench settings setupTypesOf: GtLClaudeCodeAgentKind)
		equals: #(#bedrock #none).
	self
		assert: anOrder value
		equals: {theBedrock.
				theNone}.
	self
		assert: (GtLClaudeCodeAgentKind setupTypesSettingDescription
				includesSubstring: 'the first checked is the choice of a new work session').
	self
		assert: (GtLClaudeCodeAgentKind setupTypesSettingDescription
				includesSubstring: 'a type no longer offered').
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchClaudeFolderExamples >> setupViewNamesTheTypeAndWhichHomeTildeIs [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-14.1 agent-workbench/request-14.3 the Setup view of a work session names its Claude settings type (None, Bedrock), for a folder inside the HOME which HOME ~ is, also one its profile sets, and none for an empty part'>
	| aWorkbench aProfile aHome aRequest aWorkSession theRows |
	aWorkbench := self workbench.
	aHome := aWorkbench layout root / 'profile-home'.
	aProfile := GtLWorkbenchExamples new fakeProfile.
	aProfile template agentEnvironment at: 'HOME' literal: aHome fullName.
	aRequest := GtLWorkSessionRequest workbench: aWorkbench profile: aProfile.
	aRequest useClaudeSetupChoice: #none.
	aWorkSession := GtLWorkbenchClaudeSettingsExamples new create: aRequest.
	theRows := (aWorkSession overviewRows
			detect: [ :each | each label = 'How Claude Code runs' ]) object setupRows.
	self
		assert: ((theRows first: 2) collect: [ :each | each allButLast ]) asArray
		equals: {#('Claude settings type' 'None').
				{'Claude folder'.
					'~/.claude (Claude''s default; ~ is ' , aHome fullName , ')'}}.
	self
		assert: (theRows detect: [ :each | each first = 'Variables set' ]) second
		equals: 'none'.
	self
		assert: (GtLBedrockClaudeSetup new setupRowsIn: nil home: nil) first second
		equals: 'Bedrock'.
	^ theRows
]

{ #category : 'examples' }
GtLWorkbenchClaudeFolderExamples >> switchingTheClaudeSettingsKeepsTheFolderTheConversationsComeFrom [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-14.1 agent-workbench/request-14.2 agent-workbench/request-14.3 the Claude folder is chosen apart from the Claude settings written for the session: switching None, Bedrock and None again, or loading the workbench''s Bedrock settings, keeps the folder, and the conversations a request can continue are those of that folder'>
	| aWorkbench aRequest aFolder |
	aWorkbench := self workbench.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	self assert: (aRequest useClaudeSetupChoice: #none) lastRefusal isNil.
	aRequest claudeFolder: '~/.claude-custom'.
	aFolder := (aWorkbench agentHome / '.claude-custom') fullName.
	self
		assert: aRequest continuableConversations claudeFolder fullName
		equals: aFolder.
	self assert: (aRequest useClaudeSetupChoice: #bedrock) lastRefusal isNil.
	self assert: aRequest claudeAgentKind setup class equals: GtLBedrockClaudeSetup.
	self assert: aRequest claudeAgentKind setup claudeFolder equals: aFolder.
	self assert: aRequest loadTheWorkbenchBedrockSettings isNil.
	self assert: aRequest claudeAgentKind setup claudeFolder equals: aFolder.
	self assert: (aRequest useClaudeSetupChoice: #none) lastRefusal isNil.
	self assert: aRequest claudeAgentKind setup class equals: GtLNoSettingsClaudeSetup.
	self assert: aRequest claudeAgentKind setup claudeFolder equals: aFolder.
	self
		assert: aRequest continuableConversations claudeFolder fullName
		equals: aFolder.
	^ aRequest
]

{ #category : 'accessing' }
GtLWorkbenchClaudeFolderExamples >> textOf: anId in: aScripter [
	^ (aScripter element query // anId) anyOne text asString
]

{ #category : 'examples' }
GtLWorkbenchClaudeFolderExamples >> theLoginTokenOfTheWorkbenchImageDecidesTheLogin [
	"With the login token in the workbench image's environment, None says that it logs Claude Code in, by its name only, and offers no login into the Claude folder: the form hides Log in, the folder's note asks for none and the workbench agent says why."

	<gtExample>
	<return: #GtLWorkSessionRequest>
	<gtLRequirement: 'agent-workbench/request-6.8 while the workbench image''s CLAUDE_CODE_OAUTH_TOKEN logs Claude Code in, None names it, never its value, and offers no Claude login'>
	| aWorkbench aRequest aSetup aName theNotes |
	aName := GtLNoSettingsClaudeSetup loginTokenVariableName.
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	self assert: (aRequest useClaudeSetupChoice: #none) lastRefusal isNil.
	aSetup := aRequest claudeAgentKind setup.
	self assert: (aSetup offersLoginIn: aWorkbench).
	self
		assert: ((aSetup notesIn: aWorkbench folder: nil)
				noneSatisfy: [ :each | each includesSubstring: aName ]).
	aWorkbench system inheritedEnvironment at: aName put: 'example-login-4711'.
	self assert: (aSetup offersLoginIn: aWorkbench) not.
	self assert: aSetup offersLogin.
	theNotes := aSetup notesIn: aWorkbench folder: nil.
	self assert: theNotes size equals: 1.
	self
		assert: (theNotes first
				beginsWith: aName , ' of the workbench image''s environment logs Claude Code in').
	self assert: (theNotes first includesSubstring: 'example-login-4711') not.
	^ aRequest
]

{ #category : 'examples' }
GtLWorkbenchClaudeFolderExamples >> typedClaudeFolderIsJudgedAgainstTheHomeOfTheAgent [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-14.1 when the request''s profile sets HOME, ~ in the typed Claude folder and Claude''s default are those of that HOME, the one Claude Code runs with: its .claude is stored as none, ~/rest is inside it, and the folder the session and the Conversation part use is the one typed'>
	| aWorkbench aProfile aRequest aSetup aUsed |
	aWorkbench := self defaultWorkbench.
	aWorkbench changeSettingAt: #agentHome to: '/agents/home'.
	aProfile := GtLWorkbenchExamples new fakeProfile.
	aProfile template agentEnvironment at: 'HOME' literal: '/profile/home'.
	aRequest := GtLWorkSessionRequest workbench: aWorkbench profile: aProfile.
	aSetup := [ aRequest claudeAgentKind setup ].
	aUsed := [ (aRequest claudeAgentKind
			claudeFolderFor: aRequest spec
			in: aWorkbench) fullName ].
	aRequest claudeFolder: '/profile/home/.claude'.
	self assert: aSetup value claudeFolder isNil.
	self assert: aUsed value equals: '/profile/home/.claude'.
	aRequest claudeFolder: '~/.claude-custom'.
	self assert: aSetup value claudeFolder equals: '/profile/home/.claude-custom'.
	self assert: aUsed value equals: '/profile/home/.claude-custom'.
	aRequest claudeFolder: '/agents/home/.claude'.
	self assert: aUsed value equals: '/agents/home/.claude'.
	^ aRequest
]

{ #category : 'examples' }
GtLWorkbenchClaudeFolderExamples >> typedClaudeFolderIsStoredAsAnAbsolutePath [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-14.1 the Claude folder is typed with ~ for the agent home: ~ and ~/ are the agent home itself and ~/rest is rest inside it, also when rest starts with a slash, as for the folder Import reads; another folder than Claude''s default is stored as its absolute path and passed as CLAUDE_CONFIG_DIR; a relative path stays a problem'>
	| aWorkbench aRequest aSetup aHome |
	aWorkbench := self defaultWorkbench.
	aHome := aWorkbench agentHome.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	aSetup := [ aRequest claudeAgentKind setup ].
	#('~' '~/')
		do: [ :each | 
			aRequest claudeFolder: each.
			self assert: aSetup value claudeFolder equals: aHome fullName.
			self assert: (aRequest fileAtTypedPath: each) equals: aHome ].
	self assert: (aRequest fileAtTypedPath: '~//.aws') equals: aHome / '.aws'.
	#('~//.claude-custom' '~/.claude-custom')
		do: [ :each | 
			aRequest claudeFolder: each.
			self
				assert: aSetup value claudeFolder
				equals: (aHome / '.claude-custom') fullName ].
	self
		assert: aSetup value literalEntries asArray
		equals: {'CLAUDE_CONFIG_DIR' -> (aHome / '.claude-custom') fullName}.
	aRequest claudeFolder: 'claude-custom'.
	self assert: aSetup value claudeFolder equals: 'claude-custom'.
	self
		assert: (aRequest validate
				anySatisfy: [ :each | each text = 'the Claude folder must be an absolute path: claude-custom' ]).
	^ aRequest
]

{ #category : 'examples' }
GtLWorkbenchClaudeFolderExamples >> typedDefaultClaudeFolderStoresNothingAndSetsNoVariable [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-14.1 Claude''s default folder, typed as ~/.claude, as its full path or as a path to it with .. or ., is stored as none and sets no CLAUDE_CONFIG_DIR, so Claude Code keeps its .claude.json in the home'>
	| aWorkbench aRequest aSetup aHome |
	aWorkbench := self defaultWorkbench.
	aHome := aWorkbench agentHome.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	aSetup := [ aRequest claudeAgentKind setup ].
	self assert: aSetup value claudeFolder isNil.
	{'~/.claude'.
		(aHome / '.claude') fullName , '/'.
		'~/x/../.claude'.
		'~/./.claude/'.
		(aHome / 'x' / '..' / '.claude') fullName}
		do: [ :each | 
			self assert: (aRequest claudeFolder: each) lastRefusal isNil.
			self assert: aSetup value claudeFolder isNil ].
	self
		assert: ((aWorkbench resolvedAgentEnvironmentFor: aRequest spec)
				includesKey: 'CLAUDE_CONFIG_DIR') not.
	self
		assert: (aRequest claudeAgentKind claudeFolderFor: aRequest spec in: aWorkbench)
		equals: aHome / '.claude'.
	self
		assert: (aSetup value
				trustFileIn: (aWorkbench resolvedAgentEnvironmentFor: aRequest spec)
				home: aHome)
		equals: aHome / '.claude.json'.
	^ aRequest
]

{ #category : 'examples' }
GtLWorkbenchClaudeFolderExamples >> typedDefaultFolderNamesTheProfileHome [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-14.1 when ~/.claude is typed while the profile sets its own HOME, the note says which HOME ~ is, without claiming the editor is empty'>
	| aWorkbench aProfile aRequest aScripter |
	aWorkbench := self defaultWorkbench.
	aWorkbench changeSettingAt: #agentHome to: '/agents/home'.
	aProfile := GtLWorkbenchExamples new fakeProfile.
	aProfile template agentEnvironment at: 'HOME' literal: '/profile/home'.
	aRequest := GtLWorkSessionRequest workbench: aWorkbench profile: aProfile.
	aScripter := GtLWorkbenchRequestFormExamples new scripterOnFormOf: aRequest.
	GtLWorkbenchScripterExamples new
		type: '~/.claude'
		into: #'claude-folder'
		in: aScripter.
	self assert: (self textOf: #'claude-folder' in: aScripter) equals: '~/.claude'.
	self
		assert: (self textOf: #'claude-folder-in-use' in: aScripter)
		equals: '~/.claude is the .claude of the agent''s HOME /profile/home (its profile)'.
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchClaudeFolderExamples >> typedDefaultFolderSaysTheProfileFolderWins [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-14.1 when ~/.claude is typed while the profile sets its own CLAUDE_CONFIG_DIR, the editor keeps ~/.claude and the note says plainly that the profile''s folder is the one Claude Code uses, never that the editor is empty'>
	| aWorkbench aProfile aRequest aScripter |
	aWorkbench := self defaultWorkbench.
	aWorkbench changeSettingAt: #agentHome to: '/agents/home'.
	aProfile := GtLWorkbenchExamples new fakeProfile.
	aProfile template agentEnvironment
		at: 'CLAUDE_CONFIG_DIR'
		literal: '/agents/home/.claude-own'.
	aRequest := GtLWorkSessionRequest workbench: aWorkbench profile: aProfile.
	aScripter := GtLWorkbenchRequestFormExamples new scripterOnFormOf: aRequest.
	GtLWorkbenchScripterExamples new
		type: '~/.claude'
		into: #'claude-folder'
		in: aScripter.
	self assert: (self textOf: #'claude-folder' in: aScripter) equals: '~/.claude'.
	self
		assert: (self textOf: #'claude-folder-in-use' in: aScripter)
		equals: '~/.claude is Claude''s default, but this profile sets CLAUDE_CONFIG_DIR=~/.claude-own, which Claude Code uses: type another folder, or use a profile without it'.
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchClaudeFolderExamples >> useClaudeSetupKeepsTheFolderOfTheRequest [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-14.1 a setup a script gives with useClaudeSetup: keeps the request''s Claude folder unless it has a folder of its own, and Import of the Bedrock settings keeps it too'>
	| aRequest aFolder anImported |
	aRequest := GtLWorkbenchExamples new requestIn: self workbench.
	aRequest claudeFolder: '~/.claude-custom'.
	aFolder := (aRequest workbench agentHome / '.claude-custom') fullName.
	self
		assert: (aRequest useClaudeSetup: GtLBedrockClaudeSetup new) lastRefusal isNil.
	self assert: aRequest claudeAgentKind setup claudeFolder equals: aFolder.
	anImported := aRequest workbench layout root fileSystem / 'bedrock-project'.
	(anImported / '.claude') ensureCreateDirectory.
	GtLCanonicalJson
		write: (OrderedDictionary new
				at: 'env'
					put: (OrderedDictionary new
							at: 'CLAUDE_CODE_USE_BEDROCK' put: '1';
							at: 'AWS_PROFILE' put: 'gt-dev';
							at: 'AWS_REGION' put: 'eu-west-1';
							yourself);
				yourself)
		toFile: anImported / '.claude' / 'settings.json'.
	self assert: (aRequest importBedrockSettingsFrom: anImported fullName) isNil.
	self assert: aRequest claudeAgentKind setup awsRegion equals: 'eu-west-1'.
	self assert: aRequest claudeAgentKind setup claudeFolder equals: aFolder.
	self
		assert: (aRequest
				useClaudeSetup: (GtLNoSettingsClaudeSetup new
						claudeFolder: '/Volumes/work/claude';
						yourself)) lastRefusal isNil.
	self
		assert: aRequest claudeAgentKind setup claudeFolder
		equals: '/Volumes/work/claude'.
	^ aRequest
]

{ #category : 'examples' }
GtLWorkbenchClaudeFolderExamples >> useClaudeSetupPassesItsFolderThroughTheFolderRules [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-14.1 a setup a script gives with useClaudeSetup: is not changed: the request gets a copy, whose folder follows the rules of a typed one (~ is the agent''s HOME, the HOME''s .claude is Claude''s default and sets no CLAUDE_CONFIG_DIR), and a relative folder stays a problem'>
	| aRequest aHome aGiven |
	aRequest := GtLWorkbenchExamples new requestIn: self workbench.
	aHome := aRequest agentHome.
	aRequest claudeFolder: '~/.claude-custom'.
	aGiven := GtLNoSettingsClaudeSetup new.
	aRequest useClaudeSetup: aGiven.
	self assert: aGiven claudeFolder isNil.
	self
		assert: aRequest claudeAgentKind setup claudeFolder
		equals: (aHome / '.claude-custom') fullName.
	aGiven claudeFolder: (aHome / '.claude') fullName.
	aRequest useClaudeSetup: aGiven.
	self assert: aRequest claudeAgentKind setup claudeFolder isNil.
	self assert: aRequest claudeAgentKind setup literalEntries isEmpty.
	aRequest
		useClaudeSetup: (GtLNoSettingsClaudeSetup new
				claudeFolder: '~/.claude-y';
				yourself).
	self
		assert: aRequest claudeAgentKind setup claudeFolder
		equals: (aHome / '.claude-y') fullName.
	self
		assert: (aRequest validate
				noneSatisfy: [ :each | each text includesSubstring: 'absolute path' ]).
	aRequest
		useClaudeSetup: (GtLNoSettingsClaudeSetup new
				claudeFolder: 'claude-y';
				yourself).
	self
		assert: (aRequest validate
				anySatisfy: [ :each | each text = 'the Claude folder must be an absolute path: claude-y' ]).
	^ aRequest
]

{ #category : 'examples' }
GtLWorkbenchClaudeFolderExamples >> workSessionSaysHowClaudeCodeRuns [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-14.1 agent-workbench/request-14.3 a work session''s Overview and header say how Claude Code runs, as the form sums it up: the Claude folder, then the Claude settings written for the session; its Setup view names that choice, the folder and that inherited variables still reach Claude Code'>
	| aRequest aWorkSession aRow aSetupRows theProperties |
	aRequest := GtLWorkbenchExamples new requestIn: self workbench.
	aRequest useClaudeSetupChoice: #none.
	aRequest claudeFolder: '~/.claude-custom'.
	aWorkSession := GtLWorkbenchClaudeSettingsExamples new create: aRequest.
	aRow := aWorkSession overviewRows
			detect: [ :each | each label = 'How Claude Code runs' ].
	self assert: aRow text equals: '~/.claude-custom · no settings written'.
	theProperties := (GtLNextRunProperties workSession: aWorkSession) summaryPairs.
	self
		assert: (theProperties detect: [ :each | each key = #setup ]) valueText
		equals: '~/.claude-custom · no settings written'.
	aSetupRows := aRow object setupRows.
	self
		assert: aSetupRows first allButLast
		equals: #('Claude settings type' 'None').
	self
		assert: ((aSetupRows detect: [ :each | each first = 'Removed' ]) second
				includesSubstring: 'still reach it').
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchClaudeFolderExamples >> workSessionSetupViewNamesTheFolderItRunsWith [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-14.1 the Setup view a work session''s Overview opens names the Claude folder and trust file its Claude Code runs with, also a folder its profile sets as CLAUDE_CONFIG_DIR; the setup alone names only what it sets itself'>
	| aWorkbench aProfile aRequest aWorkSession aRow theRows |
	aWorkbench := self workbench.
	aProfile := GtLWorkbenchExamples new fakeProfile.
	aProfile template agentEnvironment
		at: 'CLAUDE_CONFIG_DIR'
		literal: (aWorkbench agentHome / '.claude-own') fullName.
	aRequest := GtLWorkSessionRequest workbench: aWorkbench profile: aProfile.
	aRequest useClaudeSetupChoice: #none.
	aWorkSession := GtLWorkbenchClaudeSettingsExamples new create: aRequest.
	aRow := aWorkSession overviewRows
			detect: [ :each | each label = 'How Claude Code runs' ].
	self assert: aRow text equals: '~/.claude-own · no settings written'.
	theRows := aRow object setupRows.
	self
		assert: (theRows detect: [ :each | each first = 'Claude folder' ]) second
		equals: '~/.claude-own (the profile''s; ~ is ' , aWorkbench agentHome fullName , ')'.
	self
		assert: (theRows detect: [ :each | each first = 'Trust file' ]) second
		equals: '~/.claude-own/.claude.json'.
	self
		assert: ((aWorkSession spec agentKind setup setupRowsIn: nil home: nil)
				detect: [ :each | each first = 'Claude folder' ]) second
		equals: '~/.claude (Claude''s default)'.
	^ aRow object
]

{ #category : 'fixtures' }
GtLWorkbenchClaudeFolderExamples >> workbench [
	"The memory workbench of the examples, which offers None and Bedrock."

	^ GtLWorkbenchExamples new memoryWorkbench
]

{ #category : 'examples' }
GtLWorkbenchClaudeFolderExamples >> workbenchClaudeFolderIsWhereRequestsAndTheWorkbenchAgentStart [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-14.4 the workbench setting claudeFolder (~ for the agent home) is the Claude folder a new request and the workbench agent start from; it is applied once, so a request that chose Claude''s default keeps it through a switch of the Claude settings, and a profile that sets CLAUDE_CONFIG_DIR keeps its own folder'>
	| aWorkbench aFolder aRequest aProfile aSpec |
	aWorkbench := self workbench.
	self assert: aWorkbench defaultClaudeFolder isNil.
	self
		assert: (aWorkbench changeSettingAt: #claudeFolder to: '~/.claude-bedrock') isNil.
	aFolder := (aWorkbench agentHome / '.claude-bedrock') fullName.
	self assert: aWorkbench defaultClaudeFolder equals: aFolder.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	self assert: aRequest claudeAgentKind setup claudeFolder equals: aFolder.
	self
		assert: aWorkbench workbenchAgent spec agentKind setup claudeFolder
		equals: aFolder.
	aRequest claudeFolder: '~/.claude'.
	self assert: (aRequest useClaudeSetupChoice: #none) lastRefusal isNil.
	self assert: (aRequest useClaudeSetupChoice: #bedrock) lastRefusal isNil.
	self assert: aRequest claudeAgentKind setup claudeFolder isNil.
	aProfile := GtLWorkbenchExamples new fakeProfile.
	aProfile template agentEnvironment
		at: 'CLAUDE_CONFIG_DIR'
		literal: '/elsewhere/.claude-own'.
	aSpec := aProfile specIn: aWorkbench.
	self assert: aSpec agentKind setup claudeFolder isNil.
	self
		assert: (aSpec agentKind claudeFolderFor: aSpec in: aWorkbench) fullName
		equals: '/elsewhere/.claude-own'.
	self assert: (aWorkbench changeSettingAt: #claudeFolder to: '~/.claude') isNil.
	self assert: aWorkbench defaultClaudeFolder isNil.
	^ aWorkbench
]

{ #category : 'examples' }
GtLWorkbenchClaudeFolderExamples >> workbenchMenuHasNoLoginForABedrockWorkbenchAgent [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.5 agent-workbench/request-14.4 a workbench agent that runs with Bedrock has no Claude login, as in the New session form: the menu item is disabled and says why'>
	| aWorkbench anAction |
	aWorkbench := self workbench.
	aWorkbench changeSettingAt: #claudeSetupTypes to: 'bedrock, none'.
	anAction := GtLWorkbenchActionsExamples new
			menu: (GtLWorkbenchActionsExamples new
					menuOf: aWorkbench
					from: GtLWorkbenchActionTarget)
			at: #'workbench-log-in-workbench-agent'.
	self
		assert: aWorkbench workbenchAgent spec agentKind setup class
		equals: GtLBedrockClaudeSetup.
	self assert: (GtLWorkbenchActionsExamples new isDisabled: anAction).
	self assert: aWorkbench workbenchAgent claudeLogin isNil.
	self
		assert: aWorkbench workbenchAgent claudeLoginRefusal
		equals: 'no Claude login: the workbench agent runs with Bedrock'.
	self
		assert: (GtLWorkbenchActionsExamples new previewOf: anAction)
		equals: 'no Claude login'.
	^ anAction
]

{ #category : 'examples' }
GtLWorkbenchClaudeFolderExamples >> workbenchMenuLogsTheWorkbenchAgentIn [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-14.4 the workbench''s actions menu logs Claude Code in for the workbench agent, into the Claude folder the workbench agent runs with (the setting claudeFolder here), through the same login as the New session form'>
	| aWorkbench anAction aLogin |
	aWorkbench := self workbench.
	aWorkbench terminalApplication: GtLExampleTerminalApplication new.
	aWorkbench changeSettingAt: #claudeSetupTypes to: 'none, bedrock'.
	aWorkbench changeSettingAt: #claudeFolder to: '~/.claude-bedrock'.
	anAction := GtLWorkbenchActionsExamples new
			menu: (GtLWorkbenchActionsExamples new
					menuOf: aWorkbench
					from: GtLWorkbenchActionTarget)
			at: #'workbench-log-in-workbench-agent'.
	self assert: (GtLWorkbenchActionsExamples new isDisabled: anAction) not.
	aLogin := aWorkbench workbenchAgent claudeLogin.
	self
		assert: aLogin folderName
		equals: (aWorkbench agentHome / '.claude-bedrock') fullName.
	self
		assert: (GtLWorkbenchActionsExamples new previewOf: anAction)
		equals: 'Terminal with /login into the Claude folder ' , aLogin folderName.
	self
		assert: (aLogin scriptText
				includesSubstring: 'CLAUDE_CONFIG_DIR=''' , aLogin folderName , '''').
	^ aLogin
]
