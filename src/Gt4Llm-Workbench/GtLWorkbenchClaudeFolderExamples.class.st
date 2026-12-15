"
I am the examples of the Claude folder of a work session and of the Claude settings the workbench writes for it: the folder is typed with ~, Claude's default is stored as none and sets no CLAUDE_CONFIG_DIR, it stays through a switch of the settings, the workbench setting claudeFolder is where requests and the manager agent start, and the Spotter searches it. None writes nothing, Bedrock writes its keys and reads nothing of the Claude folder; older plain records and offers read as None.
"
Class {
	#name : 'GtLWorkbenchClaudeFolderExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
}

{ #category : 'examples' }
GtLWorkbenchClaudeFolderExamples >> bedrockTakesNoValueFromTheClaudeFoldersSettings [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-14.3 Bedrock written for the session takes its values from the workbench''s Bedrock settings and the agent home''s AWS configuration, never from the user settings of the Claude folder; a region the Claude folder''s settings give still counts for the check that Claude Code has one'>
	| aWorkbench aSettingsFile aSetup aRequest |
	aWorkbench := GtLWorkbenchClaudeSettingsExamples new
			workbenchWithAwsConfiguration.
	aSettingsFile := (aWorkbench agentHome / '.claude') ensureCreateDirectory
			/ 'settings.json'.
	(GtLAtomicFile on: aSettingsFile)
		writeJson: (Dictionary new
				at: 'env'
					put: (Dictionary new
							at: 'AWS_PROFILE' put: 'prod';
							at: 'AWS_REGION' put: 'us-west-2';
							at: 'ANTHROPIC_DEFAULT_OPUS_MODEL' put: 'arn:aws:bedrock:opus';
							yourself);
				yourself).
	aSetup := (GtLWorkbenchExamples new requestIn: aWorkbench) claudeAgentKind
			setup.
	self assert: aSetup class equals: GtLBedrockClaudeSetup.
	self assert: aSetup awsProfile equals: 'gt-dev'.
	self assert: aSetup awsRegion equals: 'eu-central-1'.
	self
		assert: (aSetup modelIds at: 'opus')
		equals: 'eu.anthropic.claude-opus-5-5'.
	aWorkbench := self workbench.
	aWorkbench settings bedrockAwsRegion: nil.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	self assert: aRequest claudeAgentKind setup awsRegion isNil.
	self
		assert: (aRequest validate
				anySatisfy: [ :each | each text beginsWith: 'Claude Code through Bedrock needs an AWS region' ]).
	(GtLAtomicFile
		on: (aWorkbench agentHome / '.claude') ensureCreateDirectory / 'settings.json')
		writeJson: (Dictionary new
				at: 'env'
					put: (Dictionary new
							at: 'AWS_REGION' put: 'us-west-2';
							yourself);
				yourself).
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
		assert: (aRead settings refusedValueOf: #claudeFolder)
		equals: 'settings.json has "claude-custom", not an absolute path or ~/… inside the agent home: the default (empty) is used and written at the next save'.
	self assert: aRead defaultClaudeConfigDirectory isNil.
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
		assert: (theSettings detect: [ :each | each key = #claudeSignInTypes ]) label
		equals: 'Claude Code: Claude settings types offered'.
	self
		assert: (theSettings detect: [ :each | each key = #codexSignInTypes ]) label
		equals: 'Codex: sign-in types offered'.
	self
		assert: (aWorkbench changeSettingAt: #claudeSignInTypes to: 'unknown')
		equals: 'Claude Code: Claude settings types offered: no Claude settings type is named unknown: choose among none, bedrock'.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	self
		assert: (aRequest useClaudeSetupChoice: #bedrock) lastRefusal text
		equals: 'the Claude settings type Bedrock (#bedrock) is not offered by this workbench (the setting claudeSignInTypes): choose one of #none, or set it from a script with useClaudeSetup:'.
	aRequest useClaudeSetup: GtLBedrockClaudeSetup new.
	self
		assert: (aRequest notes
				includes: 'the Claude settings type Bedrock is not offered by this workbench (the setting claudeSignInTypes): Create still uses it').
	self
		assert: (aRequest notes , {aRequest agentKind summaryText}
				noneSatisfy: [ :each | each includesSubstring: 'sign-in' ]).
	^ aRequest
]

{ #category : 'examples' }
GtLWorkbenchClaudeFolderExamples >> conversationPartNamesTheClaudeFolderItSearches [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-14.2 the Conversation part names the Claude folder its Spotter searches, in its line and in the tooltip of Continue a conversation…; typing another folder under How Claude Code runs changes both, and the Spotter searches that folder only'>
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
		assert: aForm conversationSearchTooltip
		equals: 'Search the conversations of the Claude folder ~/.claude-custom by title, id or recorded folder, or paste an id'.
	self
		assert: aRequest continuableConversations configDirectory
		equals: aRequest workbench agentHome / '.claude-custom'.
	aRequest claudeConfigDirectory: '/Volumes/work/claude'.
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
	<gtLRequirement: 'agent-workbench/request-14.1 agent-workbench/request-14.3 a new request of a workbench with the default offer runs Claude Code with None on Claude''s default folder: the workbench writes no Claude settings for the session (no env key, no Bedrock switch) and sets or removes no Claude, AWS or Anthropic variable, so the folders'' own settings decide; Bedrock''s keys are pinned by bedrockSessionWritesItsSettingsIntoTheAgentFolder'>
	| aWorkbench aRequest aKind |
	aWorkbench := self defaultWorkbench.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	aKind := aRequest claudeAgentKind.
	self
		assert: ((aKind settingsFileEntriesFor: aRequest spec)
				noneSatisfy: [ :each | each keys first = 'env' ]).
	self assert: aKind setup removedVariableNames isEmpty.
	self assert: aKind setup literalEntries isEmpty.
	self
		assert: ((aWorkbench agentEnvironmentEntriesFor: aRequest spec)
				noneSatisfy: [ :each | 
					#('CLAUDE_' 'AWS_' 'ANTHROPIC_')
						anySatisfy: [ :aPrefix | each name beginsWith: aPrefix ] ]).
	^ aRequest
]

{ #category : 'fixtures' }
GtLWorkbenchClaudeFolderExamples >> defaultWorkbench [
	"A workbench with the offer every root starts with: None only."

	^ GtLWorkbenchSignInTypesExamples new defaultWorkbench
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
		claudeConfigDirectory: (aWorkbench agentHome / '.claude-custom') fullName.
	(aScripter element query // GtLWorkSessionRequestElement) anyOne refresh.
	self
		assert: (self textOf: #'claude-folder' in: aScripter)
		equals: '~/.claude-custom'.
	aRequest claudeConfigDirectory: '/Volumes/work/claude'.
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
		assert: aRequest claudeAgentKind setup configDirectory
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
	<gtLRequirement: 'agent-workbench/request-14.1 agent-workbench/request-14.3 a work session whose record now reads as None, as an older plain one does, loses at Refresh configuration the provider keys the workbench wrote for its earlier setup, such as plain''s Bedrock-off switch, and the manager''s own agent folder loses them when it is prepared again with None'>
	| aWorkbench aRequest aWorkSession aFile anAction aPlan aManagerWorkbench aManagerFile |
	aWorkbench := self workbench.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	aWorkSession := (aWorkbench create: aRequest) workSession.
	aFile := aWorkSession agentFolder directory / '.claude' / 'settings.local.json'.
	self
		assert: (((GtLAtomicFile on: aFile) readJson at: 'env')
				includesKey: 'CLAUDE_CODE_USE_BEDROCK').
	aWorkSession spec agentKind setup: GtLNoSettingsClaudeSetup new.
	anAction := GtLWorkbenchExamples new refreshActionOf: aWorkSession.
	aPlan := anAction plan.
	self
		assert: (aPlan steps first planText
				includesSubstring: 'settings.local.json: env.CLAUDE_CODE_USE_BEDROCK').
	anAction confirm: aPlan.
	self assert: aPlan isDone description: [ aPlan summary ].
	self assert: aFile exists not.
	aManagerWorkbench := GtLWorkbenchClaudeSettingsExamples new bedrockWorkbench.
	aManagerFile := (aManagerWorkbench prepareManagerAgentFolderForMcpPort: 8399)
			directory / '.claude' / 'settings.local.json'.
	self
		assert: (((GtLAtomicFile on: aManagerFile) readJson at: 'env')
				includesKey: 'CLAUDE_CODE_USE_BEDROCK').
	self
		assert: (aManagerWorkbench changeSettingAt: #claudeSignInTypes to: 'none') isNil.
	aManagerWorkbench prepareManagerAgentFolderForMcpPort: 8399.
	self assert: aManagerFile exists not.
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
		assert: aWorkbench environment processRunner commands last arguments asArray
		equals: {aRequest claudeLogin scriptFile fullName}.
	aScript := aRequest claudeLogin scriptFile contents.
	self
		assert: (aScript
				includesSubstring: 'exec env CLAUDE_CONFIG_DIR='
						, (GtLCommand shellQuoted: (aWorkbench agentHome / '.claude-custom') fullName)
						, ' HOME=' , (GtLCommand shellQuoted: aWorkbench agentHome fullName) , ' ''/opt/claude/bin/claude''').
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
		assert: (aDefaultLogin scriptFile contents includesSubstring: 'exec env HOME=' , (GtLCommand shellQuoted: aWorkbench agentHome fullName) , ' ''claude''').
	aRequest claudeConfigDirectory: '~/.claude-custom'.
	aLogin := aRequest claudeLogin open.
	self
		assert: (aLogin scriptFile contents
				includesSubstring: 'exec env CLAUDE_CONFIG_DIR='
						, (GtLCommand shellQuoted: (aWorkbench agentHome / '.claude-custom') fullName)
						, ' HOME=' , (GtLCommand shellQuoted: aWorkbench agentHome fullName) , ' ''claude''').
	self
		assert: aWorkbench environment processRunner commands last arguments asArray
		equals: {aLogin scriptFile fullName}.
	self assert: GtLBedrockClaudeSetup new offersLogin not.
	^ aLogin
]

{ #category : 'examples' }
GtLWorkbenchClaudeFolderExamples >> newClaudeFolderSaysToLogInFirst [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-14.1 a chosen Claude folder that does not exist yet, or has no .claude.json (no login, no onboarding), gives a note, not a problem, that names the folder as the editor shows it: log in first, or Claude Code stops at its first-run onboarding; Claude''s default folder and a folder logged in to give none'>
	| aWorkbench aRequest aFolder theNotes |
	aWorkbench := self defaultWorkbench.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	theNotes := [ aRequest notes
			select: [ :each | each beginsWith: 'the Claude folder ' ] ].
	self assert: theNotes value isEmpty.
	aRequest claudeConfigDirectory: '~/.claude-custom'.
	aFolder := aWorkbench agentHome / '.claude-custom'.
	self
		assert: theNotes value asArray
		equals: #('the Claude folder ~/.claude-custom does not exist yet: log in first (Log in…), or Claude Code stops at its first-run onboarding').
	self assert: aRequest validate isEmpty.
	aFolder ensureCreateDirectory.
	self assert: (theNotes value first includesSubstring: ' has no login yet: ').
	aFolder / '.claude.json' writeStreamDo: [ :aStream | aStream nextPutAll: '{}' ].
	self assert: theNotes value isEmpty.
	^ aRequest
]

{ #category : 'examples' }
GtLWorkbenchClaudeFolderExamples >> noneIsTheChoiceNameAndSettingsJsonKeepsAgentFolder [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-14.3 None is named none in the offer setting and in the choice edits, agentFolder and plain still mean it; settings.json keeps it as agentFolder, which an older manager reading the same root offers as None; a typed name no Claude settings for the session has is refused with the known names, while one that settings.json gives (from a newer workbench) is kept, also when a checkbox of the Settings view changes the offer'>
	| aWorkbench aRequest aNewer aScripter |
	aWorkbench := self defaultWorkbench.
	self
		assert: (aWorkbench changeSettingAt: #claudeSignInTypes to: 'none, bedrock') isNil.
	self
		assert: (aWorkbench settings signInTypesOf: GtLClaudeCodeAgentKind)
		equals: #(#none #bedrock).
	self
		assert: ((GtLAtomicFile on: aWorkbench layout settingsFile) readJson
				at: 'claudeSignInTypes') asArray
		equals: #('agentFolder' 'bedrock').
	self
		assert: (aWorkbench changeSettingAt: #claudeSignInTypes to: 'nonee, bedrock')
		equals: 'Claude Code: Claude settings types offered: no Claude settings type is named nonee: choose among none, bedrock'.
	self
		assert: (aWorkbench changeSettingAt: #codexSignInTypes to: 'plian')
		equals: 'Codex: sign-in types offered: no sign-in type is named plian: choose among plain, codexHome'.
	self
		assert: (aWorkbench settings signInTypesOf: GtLClaudeCodeAgentKind)
		equals: #(#none #bedrock).
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	#(#none #agentFolder #plain)
		do: [ :aChoice | 
			self assert: (aRequest useClaudeSetupChoice: #bedrock) lastRefusal isNil.
			self assert: (aRequest useClaudeSetupChoice: aChoice) lastRefusal isNil.
			self assert: aRequest claudeAgentKind setup formChoice equals: #none ].
	aNewer := GtLWorkbenchExamples new
			memoryWorkbenchWithSettings: (Dictionary new
					at: 'claudeSignInTypes' put: #('agentFolder' 'future');
					yourself).
	aScripter := GtLWorkbenchSignInTypesExamples new settingsScripterOn: aNewer.
	GtLWorkbenchScripterExamples new
		click: #'setting-claudeSignInTypes-bedrock'
		in: aScripter.
	self
		assert: (aNewer settings signInTypesOf: GtLClaudeCodeAgentKind)
		equals: #(#none #future #bedrock).
	self
		assert: (aScripter element query // #'refusal-claudeSignInTypes') anyOne text asString
		equals: ''.
	^ aWorkbench
]

{ #category : 'examples' }
GtLWorkbenchClaudeFolderExamples >> offerThatNamesPlainReadsAsNoneOnce [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-14.3 a settings.json whose claudeSignInTypes names plain, agentFolder and bedrock offers None and Bedrock, each once, and is written back with the current names; an older Codex name that means a type already offered counts once too'>
	| aWorkbench aJson |
	aWorkbench := GtLWorkbenchExamples new
			memoryWorkbenchWithSettings: (Dictionary new
					at: 'claudeSignInTypes' put: #('plain' 'agentFolder' 'bedrock');
					at: 'codexSignInTypes' put: #('agentFolder' 'codexHome');
					yourself).
	self
		assert: ((aWorkbench offeredSignInTypeChoicesOf: GtLClaudeCodeAgentKind)
				collect: [ :each | each key ]) asArray
		equals: #(#none #bedrock).
	self
		assert: (aWorkbench settings signInTypesOf: GtLCodexAgentKind)
		equals: #(#codexHome).
	self assert: (aWorkbench changeSettingAt: #maxRunningImages to: '3') isNil.
	aJson := (GtLAtomicFile on: aWorkbench layout root / 'settings.json') readJson.
	self
		assert: (aJson at: 'claudeSignInTypes') asArray
		equals: #('agentFolder' 'bedrock').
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
GtLWorkbenchClaudeFolderExamples >> olderPlainRecordReadsAsNoneWithItsFolder [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-14.1 the plain setup of earlier work sessions reads as None with its Claude folder: it writes no Bedrock-off key and removes no variable, and is written back as None; a new None record is the record an earlier workbench wrote for the same values, and the choice #plain of a script means None'>
	| aRecord aKind aSetup aNoneRecord aRequest |
	aRecord := '{"type":"claudeCode","executable":"claude","settings":{"model":"opus","contextSize":"modelDefault","effort":null,"ultracode":false,"permissionMode":"bypassPermissions","language":"English"},"setup":{"type":"plain","configDirectory":"/Users/someone/.claude-plain"}}'.
	aKind := GtLAgentKind fromSpecDictionary: (STONJSON fromString: aRecord).
	aSetup := aKind setup.
	self assert: aSetup class equals: GtLNoSettingsClaudeSetup.
	self assert: aSetup configDirectory equals: '/Users/someone/.claude-plain'.
	self assert: aSetup settingsEntries isEmpty.
	self assert: aSetup removedVariableNames isEmpty.
	self assert: (aSetup problemsFor: nil) isEmpty.
	aNoneRecord := aRecord
			copyReplaceAll: '"type":"plain"'
			with: '"type":"agentFolder"'.
	self assert: (STONJSON toString: aKind asSpecDictionary) equals: aNoneRecord.
	aRequest := GtLWorkbenchExamples new requestIn: self workbench.
	aRequest claudeConfigDirectory: '/Users/someone/.claude-plain'.
	self assert: (aRequest useClaudeSetupChoice: #plain) lastRefusal isNil.
	self assert: aRequest claudeAgentKind setup class equals: GtLNoSettingsClaudeSetup.
	self
		assert: (STONJSON toString: aRequest claudeAgentKind setup asSpecDictionary)
		equals: '{"type":"agentFolder","configDirectory":"/Users/someone/.claude-plain"}'.
	^ aKind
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
		equals: #('the Claude folder ~/.claude-custom does not exist yet: log in first (Log in…), or Claude Code stops at its first-run onboarding').
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchClaudeFolderExamples >> relativeFolderIsShownAsTyped [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-14.1 agent-workbench/request-14.2 a relative Claude folder, refused at Create, is shown as typed in the Conversation line and the folder text, not as a path under /'>
	| aRequest aScripter |
	aRequest := GtLWorkbenchExamples new requestIn: self workbench.
	aRequest claudeConfigDirectory: '../claude-rel'.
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
	aWorkbench exampleFormChoiceClasses: {GtLExampleGatewayClaudeSetup}.
	aWorkbench settings
		signInTypesOf: GtLClaudeCodeAgentKind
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
	aScripter := GtLWorkbenchSignInTypesExamples new settingsScripterOn: aWorkbench.
	theNone := #'setting-claudeSignInTypes-none'.
	theBedrock := #'setting-claudeSignInTypes-bedrock'.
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
		assert: (aWorkbench settings signInTypesOf: GtLClaudeCodeAgentKind)
		equals: #(#bedrock).
	self
		assert: anOrder value
		equals: {theBedrock.
				theNone}.
	GtLWorkbenchScripterExamples new click: theNone in: aScripter.
	self
		assert: (aWorkbench settings signInTypesOf: GtLClaudeCodeAgentKind)
		equals: #(#bedrock #none).
	self
		assert: anOrder value
		equals: {theBedrock.
				theNone}.
	self
		assert: (GtLClaudeCodeAgentKind signInTypesSettingDescription
				includesSubstring: 'the first checked is the choice of a new work session').
	self
		assert: (GtLClaudeCodeAgentKind signInTypesSettingDescription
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
	aRequest claudeConfigDirectory: '~/.claude-custom'.
	aFolder := (aWorkbench agentHome / '.claude-custom') fullName.
	self
		assert: aRequest continuableConversations configDirectory fullName
		equals: aFolder.
	self assert: (aRequest useClaudeSetupChoice: #bedrock) lastRefusal isNil.
	self assert: aRequest claudeAgentKind setup class equals: GtLBedrockClaudeSetup.
	self assert: aRequest claudeAgentKind setup configDirectory equals: aFolder.
	self assert: aRequest loadTheWorkbenchBedrockSettings isNil.
	self assert: aRequest claudeAgentKind setup configDirectory equals: aFolder.
	self assert: (aRequest useClaudeSetupChoice: #none) lastRefusal isNil.
	self assert: aRequest claudeAgentKind setup class equals: GtLNoSettingsClaudeSetup.
	self assert: aRequest claudeAgentKind setup configDirectory equals: aFolder.
	self
		assert: aRequest continuableConversations configDirectory fullName
		equals: aFolder.
	^ aRequest
]

{ #category : 'accessing' }
GtLWorkbenchClaudeFolderExamples >> textOf: anId in: aScripter [
	^ (aScripter element query // anId) anyOne text asString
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
			configDirectoryFor: aRequest spec
			in: aWorkbench) fullName ].
	aRequest claudeConfigDirectory: '/profile/home/.claude'.
	self assert: aSetup value configDirectory isNil.
	self assert: aUsed value equals: '/profile/home/.claude'.
	aRequest claudeConfigDirectory: '~/.claude-custom'.
	self assert: aSetup value configDirectory equals: '/profile/home/.claude-custom'.
	self assert: aUsed value equals: '/profile/home/.claude-custom'.
	aRequest claudeConfigDirectory: '/agents/home/.claude'.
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
			aRequest claudeConfigDirectory: each.
			self assert: aSetup value configDirectory equals: aHome fullName.
			self assert: (aRequest fileAtTypedPath: each) equals: aHome ].
	self assert: (aRequest fileAtTypedPath: '~//.aws') equals: aHome / '.aws'.
	#('~//.claude-custom' '~/.claude-custom')
		do: [ :each | 
			aRequest claudeConfigDirectory: each.
			self
				assert: aSetup value configDirectory
				equals: (aHome / '.claude-custom') fullName ].
	self
		assert: aSetup value literalEntries asArray
		equals: {'CLAUDE_CONFIG_DIR' -> (aHome / '.claude-custom') fullName}.
	aRequest claudeConfigDirectory: 'claude-custom'.
	self assert: aSetup value configDirectory equals: 'claude-custom'.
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
	self assert: aSetup value configDirectory isNil.
	{'~/.claude'.
		(aHome / '.claude') fullName , '/'.
		'~/x/../.claude'.
		'~/./.claude/'.
		(aHome / 'x' / '..' / '.claude') fullName}
		do: [ :each | 
			self assert: (aRequest claudeConfigDirectory: each) lastRefusal isNil.
			self assert: aSetup value configDirectory isNil ].
	self
		assert: ((aWorkbench resolvedAgentEnvironmentFor: aRequest spec)
				includesKey: 'CLAUDE_CONFIG_DIR') not.
	self
		assert: (aRequest claudeAgentKind configDirectoryFor: aRequest spec in: aWorkbench)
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
	aRequest claudeConfigDirectory: '~/.claude-custom'.
	aFolder := (aRequest workbench agentHome / '.claude-custom') fullName.
	self
		assert: (aRequest useClaudeSetup: GtLBedrockClaudeSetup new) lastRefusal isNil.
	self assert: aRequest claudeAgentKind setup configDirectory equals: aFolder.
	anImported := aRequest workbench layout root fileSystem / 'bedrock-project'.
	(anImported / '.claude') ensureCreateDirectory.
	(GtLAtomicFile on: anImported / '.claude' / 'settings.json')
		writeJson: (OrderedDictionary new
				at: 'env'
					put: (OrderedDictionary new
							at: 'CLAUDE_CODE_USE_BEDROCK' put: '1';
							at: 'AWS_PROFILE' put: 'gt-dev';
							at: 'AWS_REGION' put: 'eu-west-1';
							yourself);
				yourself).
	self assert: (aRequest importBedrockSettingsFrom: anImported fullName) isNil.
	self assert: aRequest claudeAgentKind setup awsRegion equals: 'eu-west-1'.
	self assert: aRequest claudeAgentKind setup configDirectory equals: aFolder.
	self
		assert: (aRequest
				useClaudeSetup: (GtLNoSettingsClaudeSetup new
						configDirectory: '/Volumes/work/claude';
						yourself)) lastRefusal isNil.
	self
		assert: aRequest claudeAgentKind setup configDirectory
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
	aRequest claudeConfigDirectory: '~/.claude-custom'.
	aGiven := GtLNoSettingsClaudeSetup new.
	aRequest useClaudeSetup: aGiven.
	self assert: aGiven configDirectory isNil.
	self
		assert: aRequest claudeAgentKind setup configDirectory
		equals: (aHome / '.claude-custom') fullName.
	aGiven configDirectory: (aHome / '.claude') fullName.
	aRequest useClaudeSetup: aGiven.
	self assert: aRequest claudeAgentKind setup configDirectory isNil.
	self assert: aRequest claudeAgentKind setup literalEntries isEmpty.
	aRequest
		useClaudeSetup: (GtLNoSettingsClaudeSetup new
				configDirectory: '~/.claude-y';
				yourself).
	self
		assert: aRequest claudeAgentKind setup configDirectory
		equals: (aHome / '.claude-y') fullName.
	self
		assert: (aRequest validate
				noneSatisfy: [ :each | each text includesSubstring: 'absolute path' ]).
	aRequest
		useClaudeSetup: (GtLNoSettingsClaudeSetup new
				configDirectory: 'claude-y';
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
	aRequest claudeConfigDirectory: '~/.claude-custom'.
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
GtLWorkbenchClaudeFolderExamples >> workbenchClaudeFolderIsWhereRequestsAndTheManagerAgentStart [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-14.4 the workbench setting claudeFolder (~ for the agent home) is the Claude folder a new request and the manager agent start from; it is applied once, so a request that chose Claude''s default keeps it through a switch of the Claude settings, and a profile that sets CLAUDE_CONFIG_DIR keeps its own folder'>
	| aWorkbench aFolder aRequest aProfile aSpec |
	aWorkbench := self workbench.
	self assert: aWorkbench defaultClaudeConfigDirectory isNil.
	self
		assert: (aWorkbench changeSettingAt: #claudeFolder to: '~/.claude-bedrock') isNil.
	aFolder := (aWorkbench agentHome / '.claude-bedrock') fullName.
	self assert: aWorkbench defaultClaudeConfigDirectory equals: aFolder.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	self assert: aRequest claudeAgentKind setup configDirectory equals: aFolder.
	self
		assert: aWorkbench managerAgent spec agentKind setup configDirectory
		equals: aFolder.
	aRequest claudeConfigDirectory: '~/.claude'.
	self assert: (aRequest useClaudeSetupChoice: #none) lastRefusal isNil.
	self assert: (aRequest useClaudeSetupChoice: #bedrock) lastRefusal isNil.
	self assert: aRequest claudeAgentKind setup configDirectory isNil.
	aProfile := GtLWorkbenchExamples new fakeProfile.
	aProfile template agentEnvironment
		at: 'CLAUDE_CONFIG_DIR'
		literal: '/elsewhere/.claude-own'.
	aSpec := aProfile specIn: aWorkbench.
	self assert: aSpec agentKind setup configDirectory isNil.
	self
		assert: (aSpec agentKind configDirectoryFor: aSpec in: aWorkbench) fullName
		equals: '/elsewhere/.claude-own'.
	self assert: (aWorkbench changeSettingAt: #claudeFolder to: '~/.claude') isNil.
	self assert: aWorkbench defaultClaudeConfigDirectory isNil.
	^ aWorkbench
]

{ #category : 'examples' }
GtLWorkbenchClaudeFolderExamples >> workbenchMenuHasNoLoginForABedrockManagerAgent [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.5 agent-workbench/request-14.4 a manager agent that runs with Bedrock has no Claude login, as in the New session form: the menu item is disabled and says why'>
	| aWorkbench anAction |
	aWorkbench := self workbench.
	aWorkbench changeSettingAt: #claudeSignInTypes to: 'bedrock, none'.
	anAction := GtLWorkbenchActionsExamples new
			menu: (GtLWorkbenchActionsExamples new
					menuOf: aWorkbench
					from: GtLWorkbenchActionTarget)
			at: #'workbench-log-in-manager-agent'.
	self assert: aWorkbench managerAgent spec agentKind setup class equals: GtLBedrockClaudeSetup.
	self assert: (GtLWorkbenchActionsExamples new isDisabled: anAction).
	self assert: aWorkbench managerAgent claudeLogin isNil.
	self
		assert: (GtLWorkbenchActionsExamples new previewOf: anAction)
		equals: 'the manager agent runs with Bedrock, which has no Claude login'.
	^ anAction

]

{ #category : 'examples' }
GtLWorkbenchClaudeFolderExamples >> workbenchMenuLogsTheManagerAgentIn [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-14.4 the workbench''s actions menu logs Claude Code in for the manager agent, into the Claude folder the manager agent runs with (the setting claudeFolder here), through the same login as the New session form'>
	| aWorkbench anAction aLogin |
	aWorkbench := self workbench.
	aWorkbench terminalApplication: GtLExampleTerminalApplication new.
	aWorkbench changeSettingAt: #claudeSignInTypes to: 'none, bedrock'.
	aWorkbench changeSettingAt: #claudeFolder to: '~/.claude-bedrock'.
	anAction := GtLWorkbenchActionsExamples new
			menu: (GtLWorkbenchActionsExamples new
					menuOf: aWorkbench
					from: GtLWorkbenchActionTarget)
			at: #'workbench-log-in-manager-agent'.
	self assert: (GtLWorkbenchActionsExamples new isDisabled: anAction) not.
	aLogin := aWorkbench managerAgent claudeLogin.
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
