"
I test a work session that leaves the provider, the permission mode and the language to the agent folder's own Claude settings.

That is the case of a folder whose configuration someone else writes. I also test a settings part that writes the folder's personal settings file, .claude/settings.local.json.

My examples cover:
- the provider from the agent folder: the setup None ({{gtClass:GtLNoSettingsClaudeSetup}}) writes no key and passes no variable, and its notes name the provider keys the folder sets ({{gtMethod:GtLWorkbenchFromTheAgentFolderExamples>>#folderSetupWritesAndPassesNothing}});
- the permission mode and the language from the agent folder ({{gtClass:GtLClaudeCodeSettings}}): the record lists them in fromAgentFolder, and neither a run nor the ACP request passes them ({{gtMethod:GtLWorkbenchFromTheAgentFolderExamples>>#permissionModeAndLanguageFromTheFolderPassNothing}}); choosing one again takes it from the workbench;
- the New session form and the header's properties offering From the agent folder, and the next-run properties saying what the folder gives, also when its settings file cannot be read ({{gtMethod:GtLWorkbenchFromTheAgentFolderExamples>>#unreadableFolderSettingsSayWhy}});
- a {{gtClass:GtLSettingsPart}} whose file is local, which writes .claude/settings.local.json ({{gtMethod:GtLWorkbenchFromTheAgentFolderExamples>>#settingsPartWritesTheLocalFile}}).

They run on a memory workbench with a fake environment, and the user's folder is in memory too; no real agent runs. The example below ends by choosing the language again (German), so its settings show the permission mode from the agent folder and the language from the workbench.

{{gtExample:GtLWorkbenchFromTheAgentFolderExamples>>#permissionModeAndLanguageFromTheFolderPassNothing|codeExpanded=false|previewExpanded=true|previewShow=#gtSettingsFor:|previewHeight=200}}
"
Class {
	#name : 'GtLWorkbenchFromTheAgentFolderExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Agent',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Agent'
}

{ #category : 'fixtures' }
GtLWorkbenchFromTheAgentFolderExamples >> bedrockProjectSettings [
	^ OrderedDictionary new
		at: 'env'
			put: (OrderedDictionary new
					at: 'CLAUDE_CODE_USE_BEDROCK' put: '1';
					at: 'AWS_PROFILE' put: 'team';
					yourself);
		yourself
]

{ #category : 'fixtures' }
GtLWorkbenchFromTheAgentFolderExamples >> folderIn: aWorkbench project: aDictionary [
	"A user's own agent folder whose shared .claude/settings.json holds aDictionary."

	^ GtLWorkbenchExamples new
		usersFolderIn: aWorkbench
		files: {'.claude/settings.json' -> aDictionary} asOrderedDictionary
]

{ #category : 'examples' }
GtLWorkbenchFromTheAgentFolderExamples >> folderSetupWritesAndPassesNothing [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.8 the provider from the agent folder''s settings: the setup writes no key, sets and removes no variable, and its notes name the provider keys the folder sets (or that a new folder gets them later); the workbench''s Bedrock settings stay out of the folder'>
	| aWorkbench aFolder aRequest aWorkSession aSetup |
	aWorkbench := GtLWorkbenchClaudeSettingsExamples new bedrockWorkbench.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	self assert: (aRequest useClaudeSetupChoice: #none) lastRefusal isNil.
	self assert: aRequest notes isEmpty.

	aFolder := self folderIn: aWorkbench project: self bedrockProjectSettings.
	aRequest useExistingAgentFolder: aFolder fullName.
	self
		assert: (aRequest notes
				includes: 'the provider comes from the agent folder: env.CLAUDE_CODE_USE_BEDROCK (1 in settings.json), env.AWS_PROFILE (team in settings.json)').
	self assert: aRequest validate isEmpty.
	aWorkSession := GtLWorkbenchClaudeSettingsExamples new create: aRequest.
	aSetup := aWorkSession spec agentKind setup.
	self assert: aSetup settingsEntries isEmpty.
	self assert: aSetup removedVariableNames isEmpty.
	self assert: aSetup literalEntries isEmpty.
	self assert: (aSetup asSpecDictionary at: 'type') equals: 'none'.
	self assert: (aFolder / '.claude' / 'settings.local.json') exists not.
	self
		assert: ((GtLCanonicalJson readFile: aFolder / '.claude' / 'settings.json') at: 'env')
		equals: (self bedrockProjectSettings at: 'env').
	self
		assert: (aWorkSession resolvedAgentEnvironment includesKey: 'AWS_PROFILE') not.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchFromTheAgentFolderExamples >> formLeavesTheProviderModeAndLanguageToTheFolder [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.8 the New session form offers the provider from the agent folder''s settings among the setups, and From the agent folder among the permission modes and the languages; each click changes the request and the form shows the choice'>
	| aRequest aScripter aKind aForms |
	aRequest := GtLWorkbenchExamples new
			requestIn: GtLWorkbenchExamples new memoryWorkbench.
	aScripter := GtLWorkbenchRequestFormExamples new scripterOnFormOf: aRequest.
	aForms := GtLWorkbenchRequestFormExamples new.
	aForms click: #'claude-setup-none' in: aScripter.
	aForms click: #'claude-mode-fromAgentFolder' in: aScripter.
	aForms click: #'claude-language-fromAgentFolder' in: aScripter.
	aKind := aRequest claudeAgentKind.
	self assert: aKind setup class equals: GtLNoSettingsClaudeSetup.
	self
		assert: aKind settings fromAgentFolder asArray
		equals: #('permissionMode' 'language').
	#(#'claude-setup-none' #'claude-mode-fromAgentFolder' #'claude-language-fromAgentFolder')
		do: [ :anId | self assert: (aScripter element query // anId) anyOne isActivated ].
	self
		assert: (aScripter element query // #'claude-language-text') anyOne visibility isVisible
				not.
	aForms click: #'claude-mode-plan' in: aScripter.
	self assert: aKind settings fromAgentFolder asArray equals: #('language').
	self assert: aKind settings permissionMode equals: GtLClaudePermissionMode plan.
	self assert: aRequest validate isEmpty.
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchFromTheAgentFolderExamples >> fromTheAgentFolderIsAnAdditiveKeyOfTheRecord [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.8 the settings left to the agent folder are listed in fromAgentFolder, and their own keys are left out of the record: a workbench image without that key reads its defaults for them (auto, English) instead of a mode or a language it does not know; read back, the choice is the same'>
	| aSettings aRecord anOlderReading |
	aSettings := GtLClaudeCodeSettings new.
	aSettings
		leaveToAgentFolder: 'permissionMode';
		leaveToAgentFolder: 'language'.
	aRecord := aSettings asSpecDictionary.
	self
		assert: aRecord keys asArray
		equals: #('model' 'contextSize' 'effort' 'ultracode' 'fromAgentFolder').
	self
		assert: (aRecord at: 'fromAgentFolder') asArray
		equals: #('permissionMode' 'language').
	self
		assert: (GtLClaudeCodeSettings fromSpecDictionary: aRecord) fromAgentFolder asArray
		equals: #('permissionMode' 'language').
	anOlderReading := GtLClaudeCodeSettings
			fromSpecDictionary: (aRecord copy
					removeKey: 'fromAgentFolder';
					yourself).
	self assert: anOlderReading permissionMode equals: GtLClaudePermissionMode auto.
	self assert: anOlderReading language equals: 'English'.
	self assert: (anOlderReading problemsFor: nil) isEmpty.
	self
		assert: (GtLClaudeCodeSettings new asSpecDictionary includesKey: 'fromAgentFolder') not.
	^ aRecord
]

{ #category : 'examples' }
GtLWorkbenchFromTheAgentFolderExamples >> headerPropertiesOfferTheAgentFolderForModeAndLanguage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.8 the header''s properties form of a work session shows a mode and a language left to the agent folder as From the agent folder and offers it among the choices: choosing a mode takes it from the workbench for the next run, and choosing From the agent folder leaves it to the folder again'>
	| aWorkSession aScripter aProperties theOptions aMode |
	aWorkSession := self terminalRunOfAFolderSessionPassesOnlyWhatItChose.
	aScripter := GtLWorkbenchScripterExamples new toolOn: aWorkSession.
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Expand the agent properties';
				id: #'header-agent-properties' ].
	aProperties := (GtLWorkbenchScripterExamples new headerIn: aScripter)
			agentProperties.
	theOptions := aProperties sessionProperties configOptions.
	aMode := theOptions detect: [ :each | (each at: 'id') = 'mode' ].
	self assert: (aMode at: 'currentValue') equals: 'fromAgentFolder'.
	self
		assert: ((aMode at: 'options') collect: [ :each | each at: 'name' ]) asArray
		equals: #('Manual: ask before edits and commands' 'Accept edits' 'Auto' 'Plan' 'From the agent folder').
	self
		assert: ((theOptions detect: [ :each | (each at: 'id') = 'language' ])
				at: 'currentValue')
		equals: 'fromAgentFolder'.
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	GtLWorkbenchScripterExamples new
		accept: 'plan'
		for: 'mode'
		in: aProperties.
	self
		assert: aWorkSession spec agentKind settings permissionMode
		equals: GtLClaudePermissionMode plan.
	self
		assert: aWorkSession spec agentKind settings fromAgentFolder asArray
		equals: #('language').
	GtLWorkbenchScripterExamples new
		accept: 'fromAgentFolder'
		for: 'mode'
		in: aProperties.
	self
		assert: aWorkSession spec agentKind settings fromAgentFolder asArray
		equals: #('language' 'permissionMode').
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchFromTheAgentFolderExamples >> permissionModeAndLanguageFromTheFolderPassNothing [
	<gtExample>
	<return: #GtLClaudeCodeSettings>
	<gtLRequirement: 'agent-workbench/request-6.8 the permission mode and the language from the agent folder: no --permission-mode, no language in --settings, and no --settings at all when nothing else goes in it; through ACP neither is in the request, so the agent image applies neither; choosing a mode or a language again takes it from the workbench'>
	| aSettings aSetup theEntries |
	aSettings := GtLClaudeCodeSettings new.
	aSettings
		leaveToAgentFolder: 'permissionMode';
		leaveToAgentFolder: 'language'.
	aSetup := GtLNoSettingsClaudeSetup new.
	self assert: (aSettings commandLineArgumentsFor: aSetup) isEmpty.
	aSettings ultracode: true.
	self
		assert: (aSettings commandLineArgumentsFor: aSetup)
		equals: #('--settings' '{"ultracode":true}').
	theEntries := aSettings acpRequestEntriesFor: aSetup.
	self assert: (theEntries at: 'permissionMode') isNil.
	self assert: (theEntries at: 'language') isNil.
	self assert: (aSettings problemsFor: nil) isEmpty.
	self
		assert: aSettings summaryText
		equals: 'default model · ultracode · mode from the agent folder · language from the agent folder'.
	self
		assert: ((aSettings settingRows detect: [ :each | each first = 'Language' ]) first: 3)
		equals: #('Language' 'From the agent folder' 'nothing: the folder''s language').
	aSettings language: 'German'.
	self assert: aSettings fromAgentFolder asArray equals: #('permissionMode').
	self
		assert: (aSettings commandLineArgumentsFor: aSetup)
		equals: #('--settings' '{"language":"German","ultracode":true}').
	^ aSettings
]

{ #category : 'examples' }
GtLWorkbenchFromTheAgentFolderExamples >> settingsPartWritesTheLocalFile [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.8 a settings part writes the folder''s personal settings file when its file is local; its record says so, and a part of the shared file writes its record as before'>
	| aWorkbench aRequest aPart aWorkSession aDirectory |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	aPart := (GtLSettingsPart
			settings: (OrderedDictionary new
					at: 'effortLevel' put: 'high';
					yourself))
			file: #local;
			yourself.
	aRequest addConfigurationPart: aPart.
	self assert: (aPart asSpecDictionary at: 'file') equals: 'local'.
	self
		assert: ((GtLSettingsPart settings: OrderedDictionary new) asSpecDictionary
				includesKey: 'file') not.
	self
		assert: (GtLAgentConfigurationPart fromSpecDictionary: aPart asSpecDictionary) file
		equals: #local.
	aWorkSession := GtLWorkbenchClaudeSettingsExamples new create: aRequest.
	aDirectory := aWorkSession agentFolder directory.
	self
		assert: ((GtLCanonicalJson readFile: aDirectory / '.claude' / 'settings.local.json')
				at: 'effortLevel')
		equals: 'high'.
	self
		assert: ((GtLCanonicalJson readFile: aDirectory / '.claude' / 'settings.json')
				includesKey: 'effortLevel') not.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchFromTheAgentFolderExamples >> terminalRunOfAFolderSessionPassesOnlyWhatItChose [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.8 a Terminal run with everything from the agent folder starts claude with neither --permission-mode nor --settings, and its next-run properties say what the folder gives (the mode the folder''s settings set, a language it does not set)'>
	| aWorkbench aFolder aRequest aWorkSession aLine thePairs |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aFolder := self
			folderIn: aWorkbench
			project: (OrderedDictionary new
					at: 'permissions'
						put: (OrderedDictionary new
								at: 'defaultMode' put: 'acceptEdits';
								yourself);
					yourself).
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	aRequest
		useClaudeSetupChoice: #none;
		useExistingAgentFolder: aFolder fullName;
		leaveClaudeSettingToAgentFolder: 'permissionMode';
		leaveClaudeSettingToAgentFolder: 'language'.
	aWorkSession := GtLWorkbenchClaudeSettingsExamples new create: aRequest.
	aLine := GtLWorkbenchExamples new commandLineOf: aWorkSession.
	self assert: (aLine includesSubstring: '--permission-mode') not.
	self assert: (aLine includesSubstring: '--settings') not.
	thePairs := (GtLNextRunProperties workSession: aWorkSession) summaryPairs.
	self
		assert: (thePairs detect: [ :each | each key = #mode ]) valueText
		equals: 'from the agent folder (acceptEdits)'.
	self
		assert: (thePairs detect: [ :each | each key = #language ]) valueText
		equals: 'from the agent folder (not set)'.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchFromTheAgentFolderExamples >> unreadableFolderSettingsSayWhy [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.8 when the agent folder''s settings file cannot be read, the next-run properties of a setting left to the folder say so with the reason instead of not set'>
	| aWorkSession aFile aText |
	aWorkSession := self terminalRunOfAFolderSessionPassesOnlyWhatItChose.
	aFile := aWorkSession agentFolder directory / '.claude' / 'settings.json'.
	(GtLAtomicFile on: aFile) write: '{"permissions": '.
	aText := ((GtLNextRunProperties workSession: aWorkSession) summaryPairs
			detect: [ :each | each key = #mode ]) valueText.
	self
		assert: (aText
				beginsWith: 'from the agent folder (unreadable: the agent folder''s .claude/settings.json is not valid JSON').
	^ aWorkSession
]
