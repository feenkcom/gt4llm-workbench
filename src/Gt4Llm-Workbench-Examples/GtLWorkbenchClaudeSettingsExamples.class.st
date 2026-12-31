"
I test how the workbench configures Claude Code through the Claude settings files of an agent folder, mostly for Bedrock.

My examples run on in-memory workbenches with fakes (no real Claude Code, an agent home and its ~/.aws/config in memory), and cover:
- what a Bedrock session writes into .claude/settings.local.json, or settings.json, and that no variable of the workbench image is passed ({{gtMethod:GtLWorkbenchClaudeSettingsExamples>>#bedrockSessionWritesItsSettingsIntoTheAgentFolder}})
- where Bedrock's values come from: the workbench's Bedrock settings, the agent home's AWS configuration ({{gtClass:GtLAwsConfiguration}}) and the region's model ids ({{gtMethod:GtLWorkbenchClaudeSettingsExamples>>#awsConfigurationGivesTheBedrockDefaults}})
- typed Bedrock values win, a region is needed, and Import reads the values from a folder
- the user's own folder: the workbench writes only keys the folder does not set, refuses a folder that contradicts the provider, records its keys in the manifest and removes only those the user left unchanged ({{gtMethod:GtLWorkbenchClaudeSettingsExamples>>#existingFolderKeepsItsOwnValuesAndLosesOnlyTheWorkbenchKeys}})
- None, which leaves the provider to the folder's settings, and the folder of the workbench agent
- the form's Claude Code and Model sections, and a script that makes the same request ({{gtMethod:GtLWorkbenchClaudeSettingsExamples>>#formAndScriptMakeTheSameRequest}})

{{gtExample:GtLWorkbenchClaudeSettingsExamples>>#awsConfigurationGivesTheBedrockDefaults|codeExpanded=false|previewExpanded=true|previewHeight=150}}

{{gtExample:GtLWorkbenchClaudeSettingsExamples>>#folderSettingsSayTheStateOfEachKey|codeExpanded=false|previewExpanded=true|previewHeight=200}}
"
Class {
	#name : 'GtLWorkbenchClaudeSettingsExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Agent',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Agent'
}

{ #category : 'private' }
GtLWorkbenchClaudeSettingsExamples >> assertBedrockEditsAreRefusedByNoneIn: aWorkbench [
	| aRequest |
	aRequest := (self requestIn: aWorkbench) useClaudeSetupChoice: #none.
	aRequest
		bedrockAwsProfile: 'x';
		bedrockModelIdsText: 'opus=x';
		bedrockAuthRefreshCommand: 'x'.
	self
		assert: (aRequest validate collect: [ :each | each source -> each edit ]) asArray
		equals: {'Claude Code' -> 'bedrockAwsProfile:'.
				'Claude Code' -> 'bedrockModelIdsText:'.
				'Claude Code' -> 'bedrockAuthRefreshCommand:'}.
	self assert: aRequest saveBedrockValuesAsTheWorkbenchSettings notNil
]

{ #category : 'examples' }
GtLWorkbenchClaudeSettingsExamples >> awsConfigurationGivesTheBedrockDefaults [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-7.7 with no Bedrock settings in the workbench, a Bedrock session takes the agent home''s AWS configuration: its only SSO profile, that profile''s region and its SSO login refresh, so it starts at once; a profile set in the workbench takes its own region from the configuration; without a configuration there are no values'>
	| aWorkbench aConfiguration aSetup aWorkSession anEnvironment |
	aWorkbench := self workbenchWithAwsConfiguration.
	aConfiguration := aWorkbench awsConfiguration.
	self assert: aConfiguration profileNames equals: #('gt-dev' 'other' 'default').
	self assert: aConfiguration defaultProfileName equals: 'gt-dev'.
	self assert: (aConfiguration isSsoProfile: 'other') not.
	self
		assert: (aConfiguration gtProfilesFor: GtPhlowEmptyView new) itemsProviderComputation
				value
		equals: aConfiguration profileNames.
	aSetup := aWorkbench bedrockSetup.
	self assert: aSetup awsProfile equals: 'gt-dev'.
	self assert: aSetup awsRegion equals: 'eu-central-1'.
	self assert: aSetup authRefreshCommand equals: 'aws sso login --profile gt-dev'.
	self assert: (self requestIn: aWorkbench) validate isEmpty.
	aWorkSession := self create: (self requestIn: aWorkbench).
	anEnvironment := (self localSettingsOf: aWorkSession) at: 'env'.
	self assert: (anEnvironment at: 'AWS_PROFILE') equals: 'gt-dev'.
	self
		assert: (anEnvironment at: 'ANTHROPIC_DEFAULT_HAIKU_MODEL')
		equals: 'eu.anthropic.claude-haiku-5-5'.
	self assert: (aWorkbench changeSettingAt: #bedrockAwsProfile to: 'other') isNil.
	aSetup := aWorkbench bedrockSetup.
	self assert: aSetup awsRegion equals: 'us-east-1'.
	self assert: aSetup authRefreshCommand isNil.
	self
		assert: (aSetup modelIds at: 'opus')
		equals: 'us.anthropic.claude-opus-5-5'.
	self
		assert: ((GtLAwsConfiguration in: FileSystem memory / 'nobody') bedrockSetupFor: nil)
				hasValues not.
	^ aConfiguration
]

{ #category : 'fixtures' }
GtLWorkbenchClaudeSettingsExamples >> awsConfigurationText [
	"An AWS configuration like a developer's: a default region, one profile that logs in through SSO, its SSO session."

	^ '# the AWS CLI''s file
[default]
region = eu-central-1

[profile gt-dev]
sso_session = gt
sso_account_id = 123456789012
sso_role_name = Developer
region = eu-central-1

[profile other]
region = us-east-1

[sso-session gt]
sso_start_url = https://example.awsapps.com/start
sso_region = eu-central-1
'
]

{ #category : 'examples' }
GtLWorkbenchClaudeSettingsExamples >> bedrockNeedsARegion [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-7.1 agent-workbench/request-7.7 Claude Code needs an AWS region for Bedrock: a request without one, neither set nor in an existing agent folder nor in the user settings of the agent''s Claude folder, is refused with what to do, and so is the workbench agent, whose folder then gets no Bedrock settings; a workbench agent folder that turns Bedrock off refuses it too; a missing profile is only a note'>
	| aWorkbench aRequest aUserSettings aFolder anExisting |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkbench settings at: #bedrockAwsRegion put: nil.
	aRequest := self requestIn: aWorkbench.
	self
		assert: (aRequest validate
				anySatisfy: [ :each | each text includesSubstring: 'needs an AWS region' ]).
	self
		assert: (aRequest notes anySatisfy: [ :each | each includesSubstring: 'no AWS profile' ]).
	aWorkbench workbenchMcpToolsService server: GtLExampleMcpServer new.
	aWorkbench workbenchMcpToolsService startOnPort: 8349.
	self
		assert: (aWorkbench workbenchAgent refusalReason
				includesSubstring: 'needs an AWS region').
	self
		assert: (aWorkbench workbenchAgentFolder / '.claude' / 'settings.local.json') exists not.
	aFolder := self
			folderWithLocalSettings: (self env: {'AWS_REGION' -> 'eu-west-1'})
			in: aWorkbench.
	anExisting := self requestIn: aWorkbench.
	anExisting useExistingAgentFolder: aFolder fullName.
	self assert: anExisting validate isEmpty.
	aUserSettings := (aWorkbench agentHome / '.claude') ensureCreateDirectory
			/ 'settings.json'.
	GtLCanonicalJson
		write: (self env: {'AWS_REGION' -> 'eu-west-1'})
		toFile: aUserSettings.
	self assert: aRequest validate isEmpty.
	self assert: aWorkbench workbenchAgent refusalReason isNil.
	GtLCanonicalJson
		write: (self env: {'CLAUDE_CODE_USE_BEDROCK' -> '0'})
		toFile: (aWorkbench workbenchAgentFolder / '.claude') ensureCreateDirectory
				/ 'settings.local.json'.
	self
		assert: (aWorkbench workbenchAgent refusalReason
				includesSubstring: 'sets env.CLAUDE_CODE_USE_BEDROCK to 0').
	^ aRequest
]

{ #category : 'examples' }
GtLWorkbenchClaudeSettingsExamples >> bedrockSessionWithAnotherClaudeFolder [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-7.6 a Bedrock session may use another Claude folder than ~/.claude: it comes as CLAUDE_CONFIG_DIR, the trust entry goes into that folder''s .claude.json, and the Bedrock settings still go into the agent folder'>
	| aRequest aWorkSession aFolderPath |
	aRequest := self requestIn: self bedrockWorkbench.
	aFolderPath := (aRequest workbench agentHome / '.claude-work') fullName.
	self assert: (aRequest claudeFolder: aFolderPath) lastRefusal isNil.
	aWorkSession := self create: aRequest.
	self
		assert: (aWorkSession resolvedAgentEnvironment at: 'CLAUDE_CONFIG_DIR')
		equals: aFolderPath.
	self
		assert: ((GtLClaudeTrustFile
				on: (aWorkSession workbench layout fileAt: aFolderPath) / '.claude.json')
				isTrusted: aWorkSession agentFolder directory).
	self assert: (aWorkSession agentHome / '.claude.json') exists not.
	self
		assert: (((self localSettingsOf: aWorkSession) at: 'env') at: 'CLAUDE_CODE_USE_BEDROCK')
		equals: '1'.
	self
		assert: (aWorkSession agent currentConversation transcriptFile fullName
				beginsWith: aFolderPath , '/projects/').
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchClaudeSettingsExamples >> bedrockSessionWritesItsSettingsIntoTheAgentFolder [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-7.1 agent-workbench/request-7.6 a Bedrock session gets its Bedrock settings in the agent folder''s .claude/settings.local.json (CLAUDE_CODE_USE_BEDROCK, AWS profile and region, model ids, awsAuthRefresh): none of the workbench image''s Bedrock variables is passed (the Environment view names them as read from the folder''s settings), nothing is unset, and Claude''s folder is the account''s ~/.claude with its trust file'>
	| aWorkbench aWorkSession aJson aSetup |
	aWorkbench := self bedrockWorkbench.
	aWorkbench system inheritedEnvironment
		at: 'CLAUDE_CODE_USE_BEDROCK' put: '1';
		at: 'AWS_REGION' put: 'us-east-1'.
	self
		assert: (aWorkbench system inheritedEnvironment includesKey: 'AWS_PROFILE').
	aWorkSession := self create: (self requestIn: aWorkbench).
	aJson := self localSettingsOf: aWorkSession.
	self
		assert: (aJson at: 'env') associations asArray
		equals: {'CLAUDE_CODE_USE_BEDROCK' -> '1'.
				'AWS_PROFILE' -> 'gt-dev'.
				'AWS_REGION' -> 'eu-central-1'.
				'ANTHROPIC_DEFAULT_OPUS_MODEL' -> 'eu.anthropic.claude-opus-5-5'.
				'ANTHROPIC_DEFAULT_SONNET_MODEL' -> 'eu.anthropic.claude-sonnet-5-5'.
				'ANTHROPIC_DEFAULT_HAIKU_MODEL' -> 'eu.anthropic.claude-haiku-5-5'.
				'ANTHROPIC_DEFAULT_FABLE_MODEL' -> 'global.anthropic.claude-fable-5-2'}.
	self
		assert: (aJson at: 'awsAuthRefresh')
		equals: 'aws sso login --profile gt-dev'.
	self
		assert: aWorkSession resolvedAgentEnvironment keys asArray
		equals: #('HOME').
	self
		assert: (aWorkSession agentEnvironmentEntries
				detect: [ :each | each name = 'CLAUDE_CODE_USE_BEDROCK' ]) valueText
		equals: 'from the agent folder''s Claude settings, not passed (see Claude settings)'.
	aSetup := aWorkSession spec agentKind setup.
	self assert: aSetup removedVariableNames isEmpty.
	self assert: (aSetup shellPrefixWith: #() in: GtLHost macOS shell) equals: ''.
	self
		assert: ((GtLClaudeTrustFile on: aWorkSession agentHome / '.claude.json')
				isTrusted: aWorkSession agentFolder directory).
	self
		assert: ((aWorkSession configurationRecord settingsKeys
				at: GtLClaudeSettingsEntry localFile) keys
				includesAll: #('env.CLAUDE_CODE_USE_BEDROCK' 'env.AWS_PROFILE' 'awsAuthRefresh')).
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchClaudeSettingsExamples >> bedrockSettingsAreImportedFromAClaudeFolder [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-7.7 the workbench takes its Bedrock settings from a folder Claude Code already runs through Bedrock in: the env names and awsAuthRefresh of its .claude/settings.json, the local file winning, given the folder, its .claude folder or one settings file; the other keys are not taken, and a missing folder, a folder without Bedrock settings, or one that turns Bedrock off, is refused and changes nothing'>
	| aWorkbench aFolder anEmpty |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aFolder := aWorkbench layout root fileSystem / 'Claude-8083'.
	(aFolder / '.claude') ensureCreateDirectory.
	GtLCanonicalJson
		write: (OrderedDictionary new
				at: 'env'
					put: (OrderedDictionary new
							at: 'CLAUDE_CODE_USE_BEDROCK' put: '1';
							at: 'AWS_PROFILE' put: 'gt-dev';
							at: 'AWS_REGION' put: 'eu-central-1';
							at: 'ANTHROPIC_DEFAULT_OPUS_MODEL' put: 'eu.anthropic.claude-opus-5-5';
							at: 'ENABLE_PROMPT_CACHING_1H' put: '1';
							yourself);
				at: 'awsAuthRefresh' put: 'aws sso login --profile gt-dev';
				at: 'model' put: 'eu.anthropic.claude-opus-5-5';
				yourself)
		toFile: aFolder / '.claude' / 'settings.json'.
	GtLCanonicalJson
		write: (OrderedDictionary new
				at: 'env'
					put: (OrderedDictionary new
							at: 'AWS_REGION' put: 'eu-west-1';
							yourself);
				at: 'effortLevel' put: 'high';
				yourself)
		toFile: aFolder / '.claude' / 'settings.local.json'.
	self assert: (aWorkbench importBedrockSettingsFrom: aFolder) isNil.
	self assert: aWorkbench settings bedrockAwsProfile equals: 'gt-dev'.
	self assert: aWorkbench settings bedrockAwsRegion equals: 'eu-west-1'.
	self
		assert: (GtLBedrockClaudeSetup textOfModelIds: aWorkbench settings bedrockModelIds)
		equals: 'opus=eu.anthropic.claude-opus-5-5'.
	self
		assert: aWorkbench settings bedrockAuthRefreshCommand
		equals: 'aws sso login --profile gt-dev'.
	self assert: (aWorkbench importBedrockSettingsFrom: aFolder / '.claude') isNil.
	self assert: aWorkbench settings bedrockAwsRegion equals: 'eu-west-1'.
	self
		assert: (aWorkbench importBedrockSettingsFrom: aFolder / '.claude' / 'settings.json')
				isNil.
	self assert: aWorkbench settings bedrockAwsRegion equals: 'eu-central-1'.
	self
		assert: ((aWorkbench importBedrockSettingsFrom: aFolder / 'missing')
				includesSubstring: 'does not exist').
	anEmpty := (aWorkbench layout root fileSystem / 'empty') ensureCreateDirectory.
	self
		assert: ((aWorkbench importBedrockSettingsFrom: anEmpty)
				includesSubstring: 'no Bedrock settings').
	GtLCanonicalJson
		write: (self env: {'CLAUDE_CODE_USE_BEDROCK' -> '0'})
		toFile: aFolder / '.claude' / 'settings.local.json'.
	self
		assert: ((aWorkbench importBedrockSettingsFrom: aFolder)
				includesSubstring: 'turn Bedrock off').
	self assert: aWorkbench settings bedrockAwsRegion equals: 'eu-central-1'.
	^ aWorkbench
]

{ #category : 'examples' }
GtLWorkbenchClaudeSettingsExamples >> bedrockSettingsCanGoIntoTheProjectFile [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-7.2 a Bedrock setup may write its settings into the folder''s shared .claude/settings.json instead of the personal file; any other file is refused'>
	| aRequest aSetup aWorkSession aJson |
	aRequest := self requestIn: self bedrockWorkbench.
	aSetup := aRequest claudeAgentKind setup.
	self
		assert: (aRequest bedrockSettingsFile: GtLClaudeSettingsEntry projectFile) lastRefusal
				isNil.
	self assert: aRequest validate isEmpty.
	aWorkSession := self create: aRequest.
	aJson := GtLCanonicalJson
			readFile: aWorkSession agentFolder directory / '.claude' / 'settings.json'.
	self assert: ((aJson at: 'env') at: 'AWS_PROFILE') equals: 'gt-dev'.
	self assert: (aJson includesKey: 'hooks').
	self
		assert: (aWorkSession agentFolder directory / '.claude' / 'settings.local.json') exists
				not.
	self
		assert: (aRequest bedrockSettingsFile: '.claude/other.json') lastRefusal isNil.
	self
		assert: (aRequest validate
				anySatisfy: [ :each | each text includesSubstring: 'the Bedrock settings go into one of' ]).
	^ aWorkSession
]

{ #category : 'fixtures' }
GtLWorkbenchClaudeSettingsExamples >> bedrockWorkbench [
	"A workbench whose Bedrock settings new sessions start from."

	| aWorkbench |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	{aWorkbench changeSettingAt: #bedrockAwsProfile to: 'gt-dev'.
		aWorkbench changeSettingAt: #bedrockAwsRegion to: 'eu-central-1'.
		aWorkbench
			changeSettingAt: #bedrockModelIds
			to: 'opus=eu.anthropic.claude-opus-5-5, sonnet=eu.anthropic.claude-sonnet-5-5'.
		aWorkbench
			changeSettingAt: #bedrockAuthRefreshCommand
			to: 'aws sso login --profile gt-dev'}
		do: [ :aReason | self assert: aReason isNil ].
	^ aWorkbench
]

{ #category : 'examples' }
GtLWorkbenchClaudeSettingsExamples >> claudeSettingsViewSaysWhatTheFolderHolds [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-7.2 the Claude settings views list the keys the agent image writes and owns (the folder''s view its hooks too, as list elements it owns), with file, value and origin, and say what the folder holds now; a key the user changed stays, and Refresh configuration writes a key the user removed again, and removes the workbench''s key once the folder sets it in its settings.json'>
	| aWorkSession aView anEntry aFile aJson theStates anAction aPlan anImageExamples |
	aWorkSession := self bedrockSessionWritesItsSettingsIntoTheAgentFolder.
	anImageExamples := GtLWorkbenchAgentImageConfigurationExamples new.
	anImageExamples
		answerRefreshesOf: aWorkSession
		by: (anImageExamples
				startImageOf: aWorkSession
				failingOn: #()
				vmSession: 'vm-session-2').
	aView := aWorkSession gtClaudeSettingsFor: GtPhlowEmptyView new.
	self assert: aView title equals: 'Claude settings'.
	anEntry := aView itemsProviderComputation value first.
	self assert: anEntry fileName equals: 'settings.local.json'.
	self assert: anEntry origin equals: 'Claude settings type (Bedrock)'.
	self
		assert: (self statesOf: aWorkSession) values asSet
		equals: {'as the agent image wrote it'} asSet.
	self
		assert: ((aWorkSession agentFolder gtClaudeSettingsFor: GtPhlowEmptyView new)
				itemsProviderComputation value collect: [ :each | each second ]) asSet
		equals: (self statesOf: aWorkSession) keys asSet
				, (aWorkSession spec agentKind installedHookEvents
						collect: [ :each | 'hooks.' , each , ' (list)' ]) asSet.
	aFile := aWorkSession agentFolder directory / '.claude' / 'settings.local.json'.
	aJson := GtLCanonicalJson readFile: aFile.
	(aJson at: 'env') at: 'AWS_REGION' put: 'us-east-1'.
	(aJson at: 'env') removeKey: 'AWS_PROFILE'.
	GtLCanonicalJson write: aJson toFile: aFile.
	theStates := self statesOf: aWorkSession.
	self
		assert: (theStates at: 'env.AWS_REGION')
		equals: 'kept: changed to us-east-1 since the agent image wrote it'.
	self
		assert: ((theStates at: 'env.AWS_PROFILE')
				beginsWith: 'missing: removed since the agent image wrote it').
	anAction := GtLWorkbenchExamples new refreshActionOf: aWorkSession.
	aPlan := anAction plan.
	self
		assert: (aPlan steps anySatisfy: [ :each | each label = 'Rewrite in the agent image' ]).
	anAction confirm: aPlan.
	self assert: aPlan isDone description: [ aPlan summary ].
	aJson := GtLCanonicalJson readFile: aFile.
	self assert: ((aJson at: 'env') at: 'AWS_PROFILE') equals: 'gt-dev'.
	self assert: ((aJson at: 'env') at: 'AWS_REGION') equals: 'us-east-1'.
	GtLCanonicalJson
		write: ((GtLCanonicalJson
				readFile: aWorkSession agentFolder directory / '.claude' / 'settings.json')
				at: 'env'
					put: (OrderedDictionary new
							at: 'AWS_PROFILE' put: 'team';
							yourself);
				yourself)
		toFile: aWorkSession agentFolder directory / '.claude' / 'settings.json'.
	aPlan := (GtLWorkbenchExamples new refreshActionOf: aWorkSession) plan.
	anAction confirm: aPlan.
	self assert: aPlan isDone description: [ aPlan summary ].
	self
		assert: (((GtLCanonicalJson readFile: aFile) at: 'env') includesKey: 'AWS_PROFILE') not.
	self
		assert: ((self statesOf: aWorkSession) at: 'env.AWS_PROFILE')
		equals: 'kept: the folder sets team in settings.json'.
	^ aView
]

{ #category : 'fixtures' }
GtLWorkbenchClaudeSettingsExamples >> create: aRequest [
	| anOperation |
	anOperation := aRequest workbench create: aRequest.
	self assert: anOperation isDone description: [ anOperation summary ].
	^ anOperation workSession
]

{ #category : 'examples' }
GtLWorkbenchClaudeSettingsExamples >> deleteGoesOnWhenASettingsFileIsBroken [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-7.2 Delete of the last work session on a user''s own folder goes on when the user broke its settings.local.json: that file keeps the workbench''s keys, and the rest, the manifest included, is cleaned up'>
	| aWorkbench aFolder aRequest aWorkSession aDelete |
	aWorkbench := self bedrockWorkbench.
	aFolder := self folderWithLocalSettings: OrderedDictionary new in: aWorkbench.
	aRequest := self requestIn: aWorkbench.
	aRequest useExistingAgentFolder: aFolder fullName.
	aWorkSession := self create: aRequest.
	(aFolder / '.claude' / 'settings.local.json') ensureDelete
		writeStreamDo: [ :aStream | aStream nextPutAll: '{ broken' ].
	self
		assert: ((self statesOf: aWorkSession) values
				allSatisfy: [ :each | each includesSubstring: 'is not valid JSON' ]).
	self assert: aWorkSession stopAgent isDone.
	self assert: aWorkSession stopImage isDone.
	aDelete := aWorkSession delete.
	self assert: aDelete isDone description: [ aDelete summary ].
	self assert: (aFolder / '.gtl-workbench.json') exists not.
	self
		assert: (aFolder / '.claude' / 'settings.local.json') contents
		equals: '{ broken'.
	^ aFolder
]

{ #category : 'fixtures' }
GtLWorkbenchClaudeSettingsExamples >> env: theAssociations [
	^ OrderedDictionary new
		at: 'env' put: (OrderedDictionary newFrom: theAssociations);
		yourself
]

{ #category : 'examples' }
GtLWorkbenchClaudeSettingsExamples >> existingFolderKeepsItsOwnValuesAndLosesOnlyTheWorkbenchKeys [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-7.2 in the user''s own agent folder the workbench writes only keys the folder does not set, in either settings file: the folder''s own AWS profile, in settings.json, wins and the form notes it; when the last work session is deleted the keys the workbench wrote and the user left unchanged go, a key the user changed stays, and so does the file'>
	| aWorkbench aFolder aRequest aWorkSession aJson aDelete |
	aWorkbench := self bedrockWorkbench.
	aFolder := self
			folderWithLocalSettings: (OrderedDictionary new
					at: 'effortLevel' put: 'high';
					yourself)
			in: aWorkbench.
	GtLCanonicalJson
		write: (self env: {'AWS_PROFILE' -> 'team'})
		toFile: aFolder / '.claude' / 'settings.json'.
	aRequest := self requestIn: aWorkbench.
	aRequest useExistingAgentFolder: aFolder fullName.
	self assert: aRequest validate isEmpty.
	self
		assert: (aRequest notes
				includes: 'the agent folder keeps its own env.AWS_PROFILE (team in settings.json)').
	aWorkSession := self create: aRequest.
	aJson := self localSettingsOf: aWorkSession.
	self assert: ((aJson at: 'env') includesKey: 'AWS_PROFILE') not.
	self assert: ((aJson at: 'env') at: 'CLAUDE_CODE_USE_BEDROCK') equals: '1'.
	self assert: (aJson at: 'effortLevel') equals: 'high'.
	self
		assert: ((self statesOf: aWorkSession) at: 'env.AWS_PROFILE')
		equals: 'kept: the folder sets team in settings.json'.
	(aJson at: 'env') at: 'AWS_REGION' put: 'eu-west-1'.
	GtLCanonicalJson
		write: aJson
		toFile: aFolder / '.claude' / 'settings.local.json'.
	self assert: aWorkSession stopAgent isDone.
	self assert: aWorkSession stopImage isDone.
	aDelete := aWorkSession delete.
	self assert: aDelete isDone description: [ aDelete summary ].
	self
		assert: (GtLCanonicalJson readFile: aFolder / '.claude' / 'settings.local.json')
		equals: (OrderedDictionary new
				at: 'effortLevel' put: 'high';
				at: 'env'
					put: (OrderedDictionary new
							at: 'AWS_REGION' put: 'eu-west-1';
							yourself);
				yourself).
	^ aFolder
]

{ #category : 'examples' }
GtLWorkbenchClaudeSettingsExamples >> folderSettingsSayTheStateOfEachKey [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-7.2 for each key the workbench wants, the folder''s Claude settings say whether it is not written yet, written, set by the folder already, kept as the folder''s own, or written for another configuration, and reading them changes nothing; when the folder later sets a key the workbench owns in another file, the workbench''s value goes, and the file it created goes with it once empty'>
	| aFolder aSettings aProfile aRegion aModel |
	aFolder := GtLAgentFolder
			directory: (FileSystem memory / 'agent') ensureCreateDirectory.
	aProfile := GtLClaudeSettingsEntry
			inFile: GtLClaudeSettingsEntry localFile
			keys: #('env' 'AWS_PROFILE')
			value: 'gt-dev'
			from: 'example'.
	aRegion := GtLClaudeSettingsEntry
			inFile: GtLClaudeSettingsEntry localFile
			keys: #('env' 'AWS_REGION')
			value: 'eu-central-1'
			from: 'example'.
	aModel := GtLClaudeSettingsEntry
			inFile: GtLClaudeSettingsEntry localFile
			keys: #('model')
			value: 'opus'
			from: 'example'.
	self assert: (aFolder stateOfSettingsEntry: aProfile) equals: 'not written yet'.
	self assert: (aFolder manifest includesKey: 'settingsKeys') not.
	GtLCanonicalJson
		write: (OrderedDictionary new
				at: 'env'
					put: (OrderedDictionary new
							at: 'AWS_REGION' put: 'eu-central-1';
							yourself);
				at: 'model' put: 'sonnet';
				yourself)
		toFile: (aFolder directory / '.claude') ensureCreateDirectory
				/ 'settings.json'.
	aFolder
		writeSettingsEntries: {aProfile.
				aRegion.
				aModel}.
	self
		assert: (aFolder stateOfSettingsEntry: aProfile)
		equals: 'as the workbench wrote it'.
	self
		assert: (aFolder stateOfSettingsEntry: aRegion)
		equals: 'set in the folder already, in settings.json'.
	self
		assert: (aFolder stateOfSettingsEntry: aModel)
		equals: 'kept: the folder sets sonnet in settings.json'.
	self
		assert: (aFolder
				stateOfSettingsEntry: (GtLClaudeSettingsEntry
						inFile: GtLClaudeSettingsEntry localFile
						keys: #('env' 'AWS_PROFILE')
						value: 'gt-prod'
						from: 'example'))
		equals: 'written by the workbench for another configuration'.
	aSettings := aFolder claudeSettings.
	self assert: (aSettings decisionFor: aModel) equals: #keep.
	GtLCanonicalJson
		write: (OrderedDictionary new
				at: 'env'
					put: (OrderedDictionary new
							at: 'AWS_REGION' put: 'eu-central-1';
							at: 'AWS_PROFILE' put: 'team';
							yourself);
				at: 'model' put: 'sonnet';
				yourself)
		toFile: aFolder directory / '.claude' / 'settings.json'.
	self
		assert: (aFolder stateOfSettingsEntry: aProfile)
		equals: 'the workbench''s value still wins over team in settings.json: Refresh configuration removes it'.
	aFolder
		writeSettingsEntries: {aProfile.
				aRegion.
				aModel}.
	self
		assert: (aFolder stateOfSettingsEntry: aProfile)
		equals: 'kept: the folder sets team in settings.json'.
	self assert: (aFolder directory / '.claude' / 'settings.local.json') exists not.
	self assert: (aFolder directory / '.claude' / 'settings.json') exists.
	^ aFolder
]

{ #category : 'examples' }
GtLWorkbenchClaudeSettingsExamples >> folderThatContradictsTheProviderIsRefused [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.8 an agent folder whose personal settings set CLAUDE_CODE_USE_BEDROCK otherwise than the setup needs is refused before Create for Bedrock, and not for None, which writes nothing (any spelling Claude Code reads alike, such as true, agrees), and so is a settings file, local or shared, that is not a JSON object; an empty one reads as no settings'>
	| aWorkbench aFolder aRequest theProblems |
	aWorkbench := self bedrockWorkbench.
	aFolder := self
			folderWithLocalSettings: (self env: {'CLAUDE_CODE_USE_BEDROCK' -> '1'})
			in: aWorkbench.
	aRequest := self requestIn: aWorkbench.
	aRequest useExistingAgentFolder: aFolder fullName.
	self assert: aRequest validate isEmpty.
	GtLCanonicalJson
		write: (self env: {'CLAUDE_CODE_USE_BEDROCK' -> 'true'})
		toFile: aFolder / '.claude' / 'settings.local.json'.
	self assert: aRequest validate isEmpty.
	GtLCanonicalJson
		write: (self env: {'CLAUDE_CODE_USE_BEDROCK' -> '0'})
		toFile: aFolder / '.claude' / 'settings.local.json'.
	theProblems := aRequest validate collect: [ :each | each text ].
	self
		assert: (theProblems
				anySatisfy: [ :each | each includesSubstring: 'sets env.CLAUDE_CODE_USE_BEDROCK to' ]).
	aRequest useClaudeSetupChoice: #none.
	self assert: aRequest validate isEmpty.
	aRequest useClaudeSetupChoice: #bedrock.
	self assert: aRequest validate notEmpty.
	(aFolder / '.claude' / 'settings.local.json') ensureDelete
		writeStreamDo: [ :aStream | aStream nextPutAll: '[]' ].
	self
		assert: (aRequest validate
				anySatisfy: [ :each | each text includesSubstring: 'is not a JSON object' ]).
	(aFolder / '.claude' / 'settings.local.json') ensureDelete ensureCreateFile.
	self assert: aRequest validate isEmpty.
	(aFolder / '.claude' / 'settings.json') ensureDelete
		writeStreamDo: [ :aStream | aStream nextPutAll: 'not json {' ].
	self
		assert: (aRequest validate
				anySatisfy: [ :each | each text includesSubstring: 'settings.json is not valid JSON' ]).
	^ aRequest
]

{ #category : 'fixtures' }
GtLWorkbenchClaudeSettingsExamples >> folderWithLocalSettings: aDictionary in: aWorkbench [
	"A user's own agent folder whose .claude/settings.local.json holds aDictionary."

	| aFolder |
	aFolder := aWorkbench layout root fileSystem / 'projects' / 'my-agent'.
	(aFolder / '.claude') ensureCreateDirectory.
	GtLCanonicalJson
		write: aDictionary
		toFile: aFolder / '.claude' / 'settings.local.json'.
	^ aFolder
]

{ #category : 'examples' }
GtLWorkbenchClaudeSettingsExamples >> formAndScriptMakeTheSameRequest [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.7 agent-workbench/request-6.5 agent-workbench/request-7.6 what the New session form sets in its Claude section (the setup, its Claude folder and Bedrock values, the model, context, effort, mode, ultracode and language) a script sets through the request''s edits, with the same resulting spec'>
	| aWorkbench aFormRequest aForms aScripter aScriptRequest aFolderPath |
	aWorkbench := self bedrockWorkbench.
	aFolderPath := (aWorkbench agentHome / '.claude-work') fullName.
	aFormRequest := self requestIn: aWorkbench.
	aForms := GtLWorkbenchRequestFormExamples new.
	aScripter := aForms scripterOnFormOf: aFormRequest.
	aForms click: #'claude-setup-none' in: aScripter.
	aForms click: #'claude-setup-bedrock' in: aScripter.
	self
		type: aFolderPath
		into: #'claude-folder'
		in: aScripter.
	self
		type: 'gt-test'
		into: #'claude-aws-profile'
		in: aScripter.
	self
		type: 'eu-west-1'
		into: #'claude-aws-region'
		in: aScripter.
	aForms click: #'claude-bedrock-more' in: aScripter.
	self
		type: 'opus=eu.anthropic.claude-opus-5-5'
		into: #'claude-bedrock-models'
		in: aScripter.
	self
		type: 'aws sso login --profile gt-test'
		into: #'claude-bedrock-auth-refresh'
		in: aScripter.
	#(#'claude-model-opus' #'claude-context-extended' #'claude-effort-high' #'claude-mode-plan' #'claude-ultracode' #'claude-language-German')
		do: [ :anId | aForms click: anId in: aScripter ].
	aScriptRequest := self requestIn: aWorkbench.
	aScriptRequest
		useClaudeSetupChoice: #bedrock;
		claudeFolder: aFolderPath;
		bedrockAwsProfile: 'gt-test';
		bedrockAwsRegion: 'eu-west-1';
		bedrockModelIds: (OrderedDictionary new
				at: 'opus' put: 'eu.anthropic.claude-opus-5-5';
				yourself);
		bedrockAuthRefreshCommand: 'aws sso login --profile gt-test';
		claudeModel: 'opus';
		claudeContextSize: #extended;
		claudeEffort: 'high';
		claudePermissionMode: GtLClaudePermissionMode plan;
		claudeUltracode: true;
		claudeLanguage: 'German'.
	self
		assert: aFormRequest spec asDictionary
		equals: aScriptRequest spec asDictionary.
	self
		assert: aFormRequest spec agentKind settings summaryText
		equals: 'opus · 1M · high · ultracode · Plan · German'.
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchClaudeSettingsExamples >> formMakesItsBedrockValuesTheWorkbenchSettings [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-7.7 the form shows the Bedrock values a new session starts from, says why a model ids text is refused while keeping the ids, and its button makes the values the workbench''s Bedrock settings, which the next request starts from; Import takes them from a folder Claude Code runs through Bedrock in, for the workbench and the request; without Bedrock those fields are gone'>
	| aWorkbench aRequest aForms aScripter aProblem aFolder |
	aWorkbench := self bedrockWorkbench.
	aRequest := self requestIn: aWorkbench.
	aForms := GtLWorkbenchRequestFormExamples new.
	aScripter := aForms scripterOnFormOf: aRequest.
	self
		assert: (aScripter element query // #'claude-aws-profile') anyOne text asString
		equals: 'gt-dev'.
	self
		assert: (aScripter element query // #'claude-bedrock-models') anyOne text asString
		equals: 'opus=eu.anthropic.claude-opus-5-5, sonnet=eu.anthropic.claude-sonnet-5-5, haiku=eu.anthropic.claude-haiku-5-5, fable=global.anthropic.claude-fable-5-2'.
	self
		type: 'gt-other'
		into: #'claude-aws-profile'
		in: aScripter.
	aForms click: #'claude-bedrock-more' in: aScripter.
	self
		type: 'opus'
		into: #'claude-bedrock-models'
		in: aScripter.
	aProblem := (aScripter element query // #'claude-bedrock-models-problem')
			anyOne text asString.
	self assert: (aProblem includesSubstring: 'family=id pairs').
	self
		assert: aRequest claudeAgentKind setup modelIds keys asArray
		equals: #('opus' 'sonnet' 'haiku' 'fable').
	self
		type: 'opus=eu.anthropic.claude-opus-5-6'
		into: #'claude-bedrock-models'
		in: aScripter.
	aForms click: #'claude-bedrock-save-as-workbench-settings' in: aScripter.
	self assert: aWorkbench settings bedrockAwsProfile equals: 'gt-other'.
	self
		assert: (aWorkbench bedrockSetup modelIds at: 'opus')
		equals: 'eu.anthropic.claude-opus-5-6'.
	self
		assert: ((aScripter element query // #'claude-bedrock-default-result') anyOne text
				asString beginsWith: 'saved').
	self
		assert: (self requestIn: aWorkbench) claudeAgentKind setup awsProfile
		equals: 'gt-other'.
	aFolder := aWorkbench layout root fileSystem / 'Claude-bedrock'.
	(aFolder / '.claude') ensureCreateDirectory.
	GtLCanonicalJson
		write: (self
				env: {'CLAUDE_CODE_USE_BEDROCK' -> '1'.
						'AWS_PROFILE' -> 'gt-imported'.
						'AWS_REGION' -> 'eu-north-1'})
		toFile: aFolder / '.claude' / 'settings.json'.
	self
		type: aFolder fullName
		into: #'claude-bedrock-import-path'
		in: aScripter.
	aForms click: #'claude-bedrock-import' in: aScripter.
	self assert: aWorkbench settings bedrockAwsProfile equals: 'gt-imported'.
	self assert: aRequest claudeAgentKind setup awsRegion equals: 'eu-north-1'.
	self
		assert: (aScripter element query // #'claude-aws-profile') anyOne text asString
		equals: 'gt-imported'.
	aForms click: #'claude-setup-none' in: aScripter.
	self assert: (aForms isShown: #'claude-bedrock-models' in: aScripter) not.
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchClaudeSettingsExamples >> formShowsTheValuesOfTheSetupAfterASwitch [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-7.7 after a switch of the Claude setup the form shows the values of the new setup: a model ids text half typed for the previous one goes with its note, so Use as the workbench''s Bedrock settings saves what the form shows'>
	| aWorkbench aRequest aForms aScripter |
	aWorkbench := self bedrockWorkbench.
	aRequest := self requestIn: aWorkbench.
	aForms := GtLWorkbenchRequestFormExamples new.
	aScripter := aForms scripterOnFormOf: aRequest.
	aForms click: #'claude-bedrock-more' in: aScripter.
	self
		type: 'opus'
		into: #'claude-bedrock-models'
		in: aScripter.
	self
		assert: (aScripter element query // #'claude-bedrock-models-problem') anyOne text
				asString notEmpty.
	aForms click: #'claude-setup-none' in: aScripter.
	aForms click: #'claude-setup-bedrock' in: aScripter.
	self
		assert: (aScripter element query // #'claude-bedrock-models') anyOne text asString
		equals: aRequest claudeAgentKind setup modelIdsText.
	self
		assert: (aScripter element query // #'claude-bedrock-models-problem') anyOne text
				asString
		equals: ''.
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchClaudeSettingsExamples >> formSplitsClaudeCodeFromTheModel [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.4 agent-workbench/request-6.8 agent-workbench/request-7.7 the form has a Claude Code section (the Claude folder, then Bedrock or None, with its values) and a Model section; Bedrock shows the profile and region it starts from, the rest behind More; Load puts the workbench''s values back into the form and Save keeps the form''s as the workbench''s, each saying what it did; None has no Bedrock fields and the same Model section'>
	| aWorkbench aRequest aForms aScripter aForm |
	aWorkbench := self workbenchWithAwsConfiguration.
	aRequest := self requestIn: aWorkbench.
	aForms := GtLWorkbenchRequestFormExamples new.
	aScripter := aForms scripterOnFormOf: aRequest.
	aForm := (aScripter element query // GtLWorkSessionRequestElement) anyOne.
	self
		assert: (aForm summaryOf: #claude)
		equals: '~/.claude · Bedrock · gt-dev · eu-central-1'.
	self assert: (aForm summaryOf: #model) equals: 'default model · Auto · English'.
	self
		assert: ((aScripter element query // #'section-content-model') anyOne query
				// #'claude-model-settings') all size
		equals: 1.
	self
		assert: ((aScripter element query // #'section-content-claude') anyOne query
				// #'claude-model-settings') all isEmpty.
	self
		assert: (aScripter element query // #'claude-setup-bedrock') anyOne label asString
		equals: 'Bedrock'.
	self
		assert: (aScripter element query // #'claude-setup-none') anyOne label asString
		equals: GtLNoSettingsClaudeSetup formLabel.
	self
		assert: (aScripter element query // #'claude-aws-profile') anyOne text asString
		equals: 'gt-dev'.
	self assert: (aForms isShown: #'claude-bedrock-models' in: aScripter) not.
	self
		assert: (aForms isShown: #'claude-bedrock-default-result' in: aScripter) not.
	aForms click: #'claude-bedrock-more' in: aScripter.
	self assert: (aForms isShown: #'claude-bedrock-models' in: aScripter).
	self
		assert: ((aScripter element query // #'claude-bedrock-models-in-use') anyOne text
				asString includesSubstring: 'opus=eu.anthropic.claude-opus-5-5').
	self
		type: 'someone-else'
		into: #'claude-aws-profile'
		in: aScripter.
	aForms click: #'claude-bedrock-load-workbench-settings' in: aScripter.
	self assert: aRequest claudeAgentKind setup awsProfile equals: 'gt-dev'.
	self
		assert: (aScripter element query // #'claude-aws-profile') anyOne text asString
		equals: 'gt-dev'.
	self
		assert: ((aScripter element query // #'claude-bedrock-default-result') anyOne text
				asString
				beginsWith: 'loaded profile gt-dev, region eu-central-1 (profile, region, login refresh from').
	self assert: (aForms isShown: #'claude-bedrock-default-result' in: aScripter).
	self
		type: 'eu-west-1'
		into: #'claude-aws-region'
		in: aScripter.
	aForms click: #'claude-bedrock-save-as-workbench-settings' in: aScripter.
	self assert: aWorkbench settings bedrockAwsRegion equals: 'eu-west-1'.
	self
		assert: ((aScripter element query // #'claude-bedrock-default-result') anyOne text
				asString beginsWith: 'saved').
	aForms click: #'claude-setup-none' in: aScripter.
	self assert: (aForms isShown: #'claude-aws-profile' in: aScripter) not.
	self assert: (aForms isShown: #'claude-model-settings' in: aScripter).
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchClaudeSettingsExamples >> imageSourceValueIsShownWithItsChoice [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.4 the value an image source needs is in a box under the image choices that names the choice (GT release: Release tag), apart from what every image takes; for the profile''s own image the box says what it is and asks for nothing'>
	| aRequest aForms aScripter aForm |
	aRequest := self requestIn: self bedrockWorkbench.
	aForms := GtLWorkbenchRequestFormExamples new.
	aScripter := aForms scripterOnFormOf: aRequest.
	aForm := (aScripter element query // GtLWorkSessionRequestElement) anyOne.
	self assert: aRequest draftSpec imageSource formChoice equals: #profile.
	self
		assert: (aForm imageField imageCaptionText beginsWith: 'The profile''s image: ').
	self assert: (aForms isShown: #imageValue in: aScripter) not.
	aForms click: #release in: aScripter.
	self assert: (aForms isShown: #imageSourcePane in: aScripter).
	self
		assert: aForm imageField imageCaptionText
		equals: 'GT release: Which release'.
	self assert: aForm imageField imageText equals: 'v1.1.721'.
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'fixtures' }
GtLWorkbenchClaudeSettingsExamples >> localSettingsOf: aWorkSession [
	^ GtLCanonicalJson
		readFile: aWorkSession agentFolder directory / '.claude' / 'settings.local.json'
]

{ #category : 'examples' }
GtLWorkbenchClaudeSettingsExamples >> modelIdsFollowTheRegion [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-7.7 each model family without an id of its own takes the cross-region id of the region (eu., us., us-gov., apac., else global.; Fable through global.), family by family; when the region changes, the ids that were the old region''s follow and ids set otherwise stay'>
	| aWorkbench aSetup |
	self
		assert: (GtLBedrockClaudeSetup modelIdsForRegion: 'eu-west-1') associations asArray
		equals: {'opus' -> 'eu.anthropic.claude-opus-5-5'.
				'sonnet' -> 'eu.anthropic.claude-sonnet-5-5'.
				'haiku' -> 'eu.anthropic.claude-haiku-5-5'.
				'fable' -> 'global.anthropic.claude-fable-5-2'}.
	self
		assert: ((GtLBedrockClaudeSetup modelIdsForRegion: 'ap-southeast-2') at: 'sonnet')
		equals: 'apac.anthropic.claude-sonnet-5-5'.
	self
		assert: ((GtLBedrockClaudeSetup modelIdsForRegion: 'us-gov-west-1') at: 'opus')
		equals: 'us-gov.anthropic.claude-opus-5-5'.
	self
		assert: ((GtLBedrockClaudeSetup modelIdsForRegion: 'ca-central-1') at: 'opus')
		equals: 'global.anthropic.claude-opus-5-5'.
	self assert: (GtLBedrockClaudeSetup modelIdsForRegion: nil) isEmpty.
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkbench settings at: #bedrockAwsRegion put: 'us-east-2'.
	aWorkbench settings
		at: #bedrockModelIds
		put: (Dictionary new
				at: 'opus' put: 'arn:aws:bedrock:opus';
				yourself).
	aSetup := aWorkbench bedrockSetup.
	self
		assert: aSetup modelIds associations asArray
		equals: {'opus' -> 'arn:aws:bedrock:opus'.
				'sonnet' -> 'us.anthropic.claude-sonnet-5-5'.
				'haiku' -> 'us.anthropic.claude-haiku-5-5'.
				'fable' -> 'global.anthropic.claude-fable-5-2'}.
	aSetup changeAwsRegionTo: 'eu-west-1' in: aWorkbench.
	self assert: (aSetup modelIds at: 'opus') equals: 'arn:aws:bedrock:opus'.
	self
		assert: (aSetup modelIds at: 'sonnet')
		equals: 'eu.anthropic.claude-sonnet-5-5'.
	self
		assert: (aSetup settingsEntries
				detect: [ :each | each keyText = 'env.ANTHROPIC_DEFAULT_HAIKU_MODEL' ])
				value
		equals: 'eu.anthropic.claude-haiku-5-5'.
	^ aSetup
]

{ #category : 'examples' }
GtLWorkbenchClaudeSettingsExamples >> noneLeavesTheProviderToTheFoldersSettings [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.8 agent-workbench/request-14.1 agent-workbench/request-14.3 None writes no Claude settings: an agent folder whose settings.json turns Bedrock on keeps it on, with a note that names the key, nothing is written into its personal settings, Claude''s default folder sets no CLAUDE_CONFIG_DIR, and the Bedrock edits are refused'>
	| aWorkbench aFolder aRequest aWorkSession |
	aWorkbench := self bedrockWorkbench.
	aFolder := self folderWithLocalSettings: OrderedDictionary new in: aWorkbench.
	GtLCanonicalJson
		write: (self env: {'CLAUDE_CODE_USE_BEDROCK' -> '1'})
		toFile: aFolder / '.claude' / 'settings.json'.
	aRequest := self requestIn: aWorkbench.
	aRequest useExistingAgentFolder: aFolder fullName.
	self assert: (aRequest useClaudeSetupChoice: #none) lastRefusal isNil.
	self assertBedrockEditsAreRefusedByNoneIn: aWorkbench.
	self assert: aRequest validate isEmpty.
	self
		assert: (aRequest notes
				anySatisfy: [ :each | 
					each
						beginsWith: 'the provider comes from the agent folder: env.CLAUDE_CODE_USE_BEDROCK' ]).
	self
		assert: (aRequest notes noneSatisfy: [ :each | each beginsWith: 'the workbench sets' ]).
	aWorkSession := self create: aRequest.
	self assert: ((self localSettingsOf: aWorkSession) includesKey: 'env') not.
	self
		assert: (aWorkSession resolvedAgentEnvironment includesKey: 'CLAUDE_CONFIG_DIR') not.
	^ aWorkSession
]

{ #category : 'fixtures' }
GtLWorkbenchClaudeSettingsExamples >> requestIn: aWorkbench [
	^ GtLWorkbenchExamples new requestIn: aWorkbench
]

{ #category : 'fixtures' }
GtLWorkbenchClaudeSettingsExamples >> statesOf: aWorkSession [
	"Key -> what the folder holds, as the Claude settings view says it."

	| aView |
	aView := aWorkSession gtClaudeSettingsFor: GtPhlowEmptyView new.
	^ OrderedDictionary
		newFrom: (aView itemsProviderComputation value
				collect: [ :each | each keyText -> (aWorkSession agentFolder stateOfSettingsEntry: each) ])
]

{ #category : 'fixtures' }
GtLWorkbenchClaudeSettingsExamples >> type: aString into: anId in: aScripter [
	GtLWorkbenchScripterExamples new
		type: aString
		into: anId
		in: aScripter
]

{ #category : 'examples' }
GtLWorkbenchClaudeSettingsExamples >> typedValuesWinOverTheDefaults [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-7.7 agent-workbench/request-14.3 the defaults never replace what the user typed: a profile typed in the form takes its own region and login refresh from the AWS configuration, but a region typed before stays; the user settings of the Claude folder are not read (GtLWorkbenchClaudeFolderExamples>>#bedrockTakesNoValueFromTheClaudeFoldersSettings)'>
	| aWorkbench aRequest aSetup |
	aWorkbench := self workbenchWithAwsConfiguration.
	aRequest := self requestIn: aWorkbench.
	self assert: (aRequest bedrockAwsProfile: 'other') lastRefusal isNil.
	aSetup := aRequest claudeAgentKind setup.
	self assert: aSetup awsRegion equals: 'us-east-1'.
	self assert: aSetup authRefreshCommand isNil.
	self
		assert: (aSetup modelIds at: 'opus')
		equals: 'us.anthropic.claude-opus-5-5'.
	self assert: (aRequest bedrockAwsRegion: 'eu-west-1') lastRefusal isNil.
	self assert: (aRequest bedrockAwsProfile: 'gt-dev') lastRefusal isNil.
	self assert: aSetup awsRegion equals: 'eu-west-1'.
	self assert: aSetup authRefreshCommand equals: 'aws sso login --profile gt-dev'.
	^ aSetup
]

{ #category : 'examples' }
GtLWorkbenchClaudeSettingsExamples >> workbenchAgentFolderGetsTheBedrockSettings [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-7.1 agent-workbench/request-7.2 the workbench agent folder gets the Bedrock settings when its tools are served and when its agent opens; written again after the workbench''s Bedrock settings changed, the keys it owns follow them (a family whose id the workbench no longer sets takes its region''s id), and a key the user changed or removed stays so'>
	| aWorkbench aFolder aFile anEnvironment aJson |
	aWorkbench := self bedrockWorkbench.
	aFolder := aWorkbench workbenchAgent prepareFolderForMcpPort: 8399.
	aFile := aFolder directory / '.claude' / 'settings.local.json'.
	aJson := GtLCanonicalJson readFile: aFile.
	anEnvironment := aJson at: 'env'.
	self assert: (anEnvironment at: 'AWS_PROFILE') equals: 'gt-dev'.
	self
		assert: (anEnvironment at: 'ANTHROPIC_DEFAULT_SONNET_MODEL')
		equals: 'eu.anthropic.claude-sonnet-5-5'.
	anEnvironment at: 'AWS_REGION' put: 'us-east-1'.
	aJson removeKey: 'awsAuthRefresh'.
	GtLCanonicalJson write: aJson toFile: aFile.
	self
		assert: (aWorkbench changeSettingAt: #bedrockAwsProfile to: 'gt-prod') isNil.
	self
		assert: (aWorkbench
				changeSettingAt: #bedrockModelIds
				to: 'opus=eu.anthropic.claude-opus-5-5') isNil.
	aWorkbench workbenchMcpToolsService server: GtLExampleMcpServer new.
	aWorkbench workbenchMcpToolsService startOnPort: 8399.
	aWorkbench workbenchAgent open.
	aJson := GtLCanonicalJson readFile: aFile.
	anEnvironment := aJson at: 'env'.
	self assert: (anEnvironment at: 'AWS_PROFILE') equals: 'gt-prod'.
	self
		assert: (anEnvironment at: 'ANTHROPIC_DEFAULT_SONNET_MODEL')
		equals: 'eu.anthropic.claude-sonnet-5-5'.
	self assert: (anEnvironment at: 'AWS_REGION') equals: 'us-east-1'.
	self assert: (aJson includesKey: 'awsAuthRefresh') not.
	self assert: (aFolder directory / '.mcp.json') exists.
	^ aFolder
]

{ #category : 'examples' }
GtLWorkbenchClaudeSettingsExamples >> workbenchBedrockSettingsAreWhereNewSessionsStart [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-7.7 the workbench''s Bedrock settings (AWS profile, region, model ids, login refresh) are one setup kept in settings.json and read back by the next workbench image; every new Bedrock setup of a request starts from them; edits are refused with the reason for a text that is not family=id pairs, an unknown family, setup choice or setting, or a read-only workbench image; one family''s id can be edited alone'>
	| aWorkbench aJson aSecond aRequest aSetup |
	aWorkbench := self bedrockWorkbench.
	aJson := GtLCanonicalJson readFile: aWorkbench layout settingsFile.
	self assert: (aJson at: 'bedrockAwsProfile') equals: 'gt-dev'.
	self
		assert: ((aJson at: 'bedrockModelIds') at: 'opus')
		equals: 'eu.anthropic.claude-opus-5-5'.
	self assert: aWorkbench lease acquire.
	aSecond := GtLWorkbench root: aWorkbench layout root system: aWorkbench system.
	self
		assert: aSecond bedrockSetup asSpecDictionary
		equals: aWorkbench bedrockSetup asSpecDictionary.
	self assert: (aSecond useBedrockSettingsOf: GtLBedrockClaudeSetup new) notNil.
	self
		assert: ((aWorkbench changeSettingAt: #bedrockModelIds to: 'opus')
				includesSubstring: 'family=id pairs').
	self
		assert: ((aWorkbench changeSettingAt: #bedrockColour to: 'blue')
				includesSubstring: 'no setting named').
	aRequest := self requestIn: aWorkbench.
	aSetup := aRequest claudeAgentKind setup.
	self assert: aSetup awsProfile equals: 'gt-dev'.
	self
		assert: aSetup modelIdsText
		equals: 'opus=eu.anthropic.claude-opus-5-5, sonnet=eu.anthropic.claude-sonnet-5-5, haiku=eu.anthropic.claude-haiku-5-5, fable=global.anthropic.claude-fable-5-2'.
	self assert: aSetup ~~ aRequest workbench settings bedrockSetup.
	self assert: (aRequest useClaudeSetupChoice: #none) lastRefusal isNil.
	self assert: (aRequest useClaudeSetupChoice: #bedrock) lastRefusal isNil.
	self assert: aRequest claudeAgentKind setup awsRegion equals: 'eu-central-1'.
	self assert: (aRequest bedrockModelIdsText: 'opus') lastRefusal notNil.
	self
		assert: ((aRequest useClaudeSetupChoice: #unknownSetup) lastRefusal text
				includesSubstring: 'no Claude settings type is offered').
	self assert: (aRequest bedrockModelId: 'x' for: 'gpt') lastRefusal notNil.
	self
		assert: ((aRequest
				bedrockModelIds: (Dictionary new
						at: 'gpt' put: 'x';
						yourself)) lastRefusal text includesSubstring: 'unknown model families').
	self assert: aRequest claudeAgentKind setup modelIds size equals: 4.
	self assert: (aRequest importBedrockSettingsFrom: '  ') notNil.
	self
		assert: (aRequest bedrockModelId: 'eu.anthropic.claude-haiku-5-5' for: 'haiku')
				lastRefusal isNil.
	self assert: (aRequest bedrockModelId: nil for: 'sonnet') lastRefusal isNil.
	self
		assert: aRequest claudeAgentKind setup modelIds keys asArray
		equals: #('opus' 'haiku' 'fable').
	self
		assert: aWorkbench bedrockSetup modelIds keys asArray
		equals: #('opus' 'sonnet' 'haiku' 'fable').
	self assert: (aRequest bedrockModelIds: nil) lastRefusal isNil.
	self assert: aRequest claudeAgentKind setup modelIds isEmpty.
	^ aWorkbench
]

{ #category : 'fixtures' }
GtLWorkbenchClaudeSettingsExamples >> workbenchWithAwsConfiguration [
	"A workbench without Bedrock settings, whose agent home has an AWS configuration."

	| aWorkbench |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkbench settings at: #bedrockAwsRegion put: nil.
	(aWorkbench agentHome / '.aws') ensureCreateDirectory / 'config'
		writeStreamDo: [ :aStream | aStream nextPutAll: self awsConfigurationText ].
	^ aWorkbench
]
