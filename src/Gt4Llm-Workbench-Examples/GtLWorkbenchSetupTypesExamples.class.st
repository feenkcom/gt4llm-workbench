"
I test which setup types a workbench offers for each agent kind, through the settings claudeSignInTypes and codexSignInTypes ({{gtClass:GtLSetupTypesSetting}}).

By default Claude Code is offered only None, so the New session form names no Bedrock anywhere. My examples run on in-memory workbenches and drive the form and the Settings view with a scripter. They cover:
- the default offer, a workbench that offers Bedrock again from the Settings view, and a Bedrock-only one, which has no Log in ({{gtMethod:GtLWorkbenchSetupTypesExamples>>#defaultWorkbenchOffersNoBedrockAnywhereInTheForm}})
- the setting itself: its round trip through settings.json, a name it does not know kept but ignored, and at least one type always kept ({{gtMethod:GtLWorkbenchSetupTypesExamples>>#setupTypesSettingRoundTripsThroughSettingsJson}})
- a request that keeps a type the workbench does not offer: it stays valid, Create works and the work session says so ({{gtMethod:GtLWorkbenchSetupTypesExamples>>#bedrockRequestInAWorkbenchWithoutBedrockStillCreates}})
- a choice of the Claude settings type or of the Codex sign-in type that is no name, refused with the offered names

{{gtExample:GtLWorkbenchSetupTypesExamples>>#defaultWorkbenchOffersNoBedrockAnywhereInTheForm|codeExpanded=false|previewExpanded=true|previewHeight=300}}
"
Class {
	#name : 'GtLWorkbenchSetupTypesExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Agent',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Agent'
}

{ #category : 'examples' }
GtLWorkbenchSetupTypesExamples >> bedrockOnlyWorkbenchHasNoLogin [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.5 a Bedrock-only workbench (claudeSignInTypes bedrock): a new request is Bedrock, the form shows, under the Claude folder, its line without a toggle and the Bedrock box at once and no Log in, and None is refused with the reason'>
	| aWorkbench aRequest aScripter |
	aWorkbench := self defaultWorkbench.
	self
		assert: (aWorkbench changeSettingAt: #claudeSignInTypes to: 'bedrock') isNil.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	self assert: aRequest agentKind setup class equals: GtLBedrockClaudeSetup.
	self assert: aRequest agentKind setup awsRegion equals: 'eu-central-1'.
	self
		assert: ((aRequest offeredChoicesOf: #claudeSetup) collect: [ :each | each key ])
				asArray
		equals: #(#bedrock).
	self
		assert: (aRequest useClaudeSetupChoice: #none) lastRefusal text
		equals: 'the Claude settings type ' , GtLNoSettingsClaudeSetup formLabel
				, ' (none) is not offered by this workbench (the setting claudeSignInTypes): choose one of bedrock, or set it from a script with useClaudeSetup:'.
	self assert: aRequest agentKind setup class equals: GtLBedrockClaudeSetup.
	aScripter := self formScripterOn: aRequest.
	self assert: (self isShown: #'claude-setup' in: aScripter) not.
	self assert: (self isShown: #'claude-setup-line' in: aScripter).
	self
		assert: (aScripter element query // #'claude-setup-line') anyOne text asString
		equals: 'Bedrock'.
	self assert: (self isShown: #'claude-login' in: aScripter) not.
	self assert: (self isShown: #'claude-bedrock-pane' in: aScripter).
	self
		assert: (self isShown: #'claude-bedrock-load-workbench-settings' in: aScripter).
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchSetupTypesExamples >> bedrockRequestInAWorkbenchWithoutBedrockStillCreates [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.5 a request that keeps a Claude settings type the workbench does not offer (a script, a profile, an older spec) stays valid: the form shows its line with not offered by this workbench, keeps its Bedrock values but not the workbench''s Load, Save and Import, Create works, and the work session''s overview says the type is not offered; the form''s choice of it is refused'>
	| aWorkbench aRequest aScripter aForm aWorkSession aRow |
	aWorkbench := self defaultWorkbench.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	self
		assert: (aRequest useClaudeSetup: GtLBedrockClaudeSetup new) lastRefusal isNil.
	self assert: aRequest validate isEmpty.
	self
		assert: (aRequest notes
				includes: 'the Claude settings type Bedrock is not offered by this workbench (the setting claudeSignInTypes): Create still uses it').
	aScripter := self formScripterOn: aRequest.
	aForm := (aScripter element query // GtLWorkSessionRequestElement) anyOne.
	self
		assert: (aScripter element query // #'claude-setup-line') anyOne text asString
		equals: 'Bedrock (not offered by this workbench)'.
	self assert: (self isShown: #'claude-setup-line' in: aScripter).
	self assert: (self isShown: #'claude-setup-none' in: aScripter).
	self assert: (self isShown: #'claude-bedrock-pane' in: aScripter).
	self
		assert: (self isShown: #'claude-bedrock-load-workbench-settings' in: aScripter) not.
	self
		assert: (self isShown: #'claude-bedrock-save-as-workbench-settings' in: aScripter) not.
	self
		assert: ((aForm summaryOf: #claude) endsWith: ' · not offered by this workbench').
	self assert: aForm isCreateEnabled.
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	aWorkSession := GtLWorkbenchClaudeSettingsExamples new create: aRequest.
	self
		assert: aWorkSession spec agentKind setup class
		equals: GtLBedrockClaudeSetup.
	aRow := aWorkSession overviewRows
			detect: [ :each | each label = 'How Claude Code runs' ].
	self
		assert: aRow text
		equals: '~/.claude · Bedrock · no AWS profile · eu-central-1 · not offered by this workbench'.
	self
		assert: ((GtLWorkbenchExamples new requestIn: aWorkbench) useClaudeSetupChoice: #bedrock)
				lastRefusal notNil.
	^ aWorkSession
]

{ #category : 'accessing' }
GtLWorkbenchSetupTypesExamples >> defaultWorkbench [
	"A workbench with the setup types every root starts with: GtLWorkbenchExamples>>memoryWorkbench offers Bedrock for the examples of Bedrock."

	| aWorkbench |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkbench settings setupTypesOf: GtLClaudeCodeAgentKind put: nil.
	^ aWorkbench
]

{ #category : 'examples' }
GtLWorkbenchSetupTypesExamples >> defaultWorkbenchOffersNoBedrockAnywhereInTheForm [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.5 a workbench offers the Claude settings types of its setting claudeSignInTypes, by default only None (none: no Claude settings written) in every root: its New session form names no Bedrock anywhere (no toggle, no box, no text), a new request is None on Claude''s default folder, and the Settings view has no Bedrock row'>
	| aWorkbench aRequest aScripter aForm theTexts |
	aWorkbench := self defaultWorkbench.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	self assert: aRequest agentKind setup class equals: GtLNoSettingsClaudeSetup.
	self assert: aRequest agentKind setup claudeFolder isNil.
	self
		assert: ((aRequest offeredChoicesOf: #claudeSetup) collect: [ :each | each key ])
				asArray
		equals: #(#none).
	aScripter := self formScripterOn: aRequest.
	aForm := (aScripter element query // GtLWorkSessionRequestElement) anyOne.
	self assert: (aScripter element query // #'claude-setup-bedrock') all isEmpty.
	self assert: (self isShown: #'claude-bedrock-pane' in: aScripter) not.
	theTexts := self shownTextsOf: aForm.
	self
		assert: (theTexts
				select: [ :each | (each includesSubstring: 'Bedrock') or: [ each includesSubstring: 'AWS' ] ])
				isEmpty.
	self
		assert: ((GtLWorkbenchSettings all select: [ :each | each isShownIn: aWorkbench ])
				select: [ :each | each key beginsWith: 'bedrock' ]) isEmpty.
	self assert: (aRequest spec agentKind asSpecDictionary at: 'setup') notNil.
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchSetupTypesExamples >> enablingBedrockInTheSettingsOffersItAgain [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.5 checking Bedrock in the Settings view (one checkbox per Claude settings type) offers it: the setting is saved, the Bedrock settings appear in the Settings view, and the form offers Bedrock with its box and the workbench''s Load and Save; the first offered type stays the default of a new request'>
	| aWorkbench aScripter aRequest aFormScripter |
	aWorkbench := self defaultWorkbench.
	aScripter := self settingsScripterOn: aWorkbench.
	self
		assert: (aScripter element query // #'setting-bedrockAwsRegion') all isEmpty.
	self
		assert: (aScripter element query // #'setting-claudeSignInTypes-bedrock') anyOne
				isChecked not.
	self
		assert: (aScripter element query // #'setting-claudeSignInTypes-none') anyOne
				isChecked.
	GtLWorkbenchScripterExamples new
		click: #'setting-claudeSignInTypes-bedrock'
		in: aScripter.
	self
		assert: (aWorkbench settings setupTypesOf: GtLClaudeCodeAgentKind)
		equals: #(#none #bedrock).
	self
		assert: (aWorkbench readSettings setupTypesOf: GtLClaudeCodeAgentKind)
		equals: #(#none #bedrock).
	self
		assert: (aScripter element query // #'setting-bedrockAwsRegion') all size
		equals: 1.
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	self assert: aRequest agentKind setup class equals: GtLNoSettingsClaudeSetup.
	aFormScripter := self formScripterOn: aRequest.
	self assert: (self isShown: #'claude-setup-bedrock' in: aFormScripter).
	GtLWorkbenchScripterExamples new
		click: #'claude-setup-bedrock'
		in: aFormScripter.
	self assert: aRequest agentKind setup class equals: GtLBedrockClaudeSetup.
	self assert: (self isShown: #'claude-bedrock-pane' in: aFormScripter).
	self
		assert: (self isShown: #'claude-bedrock-load-workbench-settings' in: aFormScripter).
	self
		assert: (self isShown: #'claude-bedrock-save-as-workbench-settings' in: aFormScripter).
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aFormScripter.
	^ aScripter
]

{ #category : 'accessing' }
GtLWorkbenchSetupTypesExamples >> formScripterOn: aRequest [
	^ GtLWorkbenchRequestFormExamples new scripterOnFormOf: aRequest
]

{ #category : 'accessing' }
GtLWorkbenchSetupTypesExamples >> isShown: anId in: aScripter [
	^ GtLWorkbenchRequestFormExamples new isShown: anId in: aScripter
]

{ #category : 'accessing' }
GtLWorkbenchSetupTypesExamples >> settingsScripterOn: aWorkbench [
	| aScripter |
	aScripter := GtLWorkbenchScripterExamples new
			scripterOn: aWorkbench gtDefaultInspectorTool
			model: aWorkbench
			extent: 1600 @ 3200.
	GtLWorkbenchScripterExamples new openTab: 'Settings' ofTheLastPageIn: aScripter.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchSetupTypesExamples >> setupChoiceThatIsNoNameIsRefused [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-14.3 a script that chooses the Claude settings written for the session, or the sign-in type of Codex, with nil or with something that is no name gets a refusal that names the offered choices, kept as a problem of the request, as for a name the workbench does not offer'>
	| aWorkbench aRequest aCodexRequest |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	self
		assert: (aRequest useClaudeSetupChoice: nil) lastRefusal text
		equals: 'no Claude settings type is offered as nil: choose one of bedrock, none'.
	self
		assert: (aRequest validate collect: [ :each | each text ]) asArray
		equals: {aRequest lastRefusal text}.
	self assert: (aRequest useClaudeSetupChoice: 3) lastRefusal notNil.
	self assert: aRequest claudeAgentKind setup class equals: GtLBedrockClaudeSetup.
	aCodexRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	aCodexRequest setAgentKind: GtLCodexAgentKind new.
	self
		assert: (aCodexRequest useCodexSetupChoice: nil) lastRefusal text
		equals: 'no Codex sign-in type is offered as nil: choose one of plain, codexHome'.
	^ aRequest
]

{ #category : 'examples' }
GtLWorkbenchSetupTypesExamples >> setupTypesSettingKeepsAtLeastOneType [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.5 the setting of the Claude settings types offered refuses a list without a type Claude Code knows (empty, or only unknown names) with the reason and keeps its value; in the Settings view the last checked type cannot be unchecked'>
	| aWorkbench aScripter |
	aWorkbench := self defaultWorkbench.
	self
		assert: (aWorkbench changeSettingAt: #claudeSignInTypes to: ' ')
		equals: 'Claude Code: Claude settings types offered: at least one Claude settings type of Claude Code: none, bedrock'.
	self
		assert: (aWorkbench settings setupTypesOf: GtLClaudeCodeAgentKind)
		equals: #(#none).
	aScripter := self settingsScripterOn: aWorkbench.
	GtLWorkbenchScripterExamples new
		click: #'setting-claudeSignInTypes-none'
		in: aScripter.
	self
		assert: (aWorkbench settings setupTypesOf: GtLClaudeCodeAgentKind)
		equals: #(#none).
	self
		assert: (aScripter element query // #'setting-claudeSignInTypes-none') anyOne
				isChecked.
	self
		assert: ((aScripter element query // #'refusal-claudeSignInTypes') anyOne text asString
				includesSubstring: 'at least one Claude settings type').
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchSetupTypesExamples >> setupTypesSettingRoundTripsThroughSettingsJson [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.5 claudeSignInTypes is a list of names in settings.json, in the order of the offer: it survives the write and the read, a name from settings.json this workbench does not know is kept but ignored, the first known type is the default of a new request, a root without the key offers only None, and a value that is not a list of known types is refused with the default kept'>
	| aWorkbench aRead aNewer anEmpty aWrong aMissing |
	aWorkbench := self defaultWorkbench.
	self
		assert: (aWorkbench changeSettingAt: #claudeSignInTypes to: 'none, bedrock') isNil.
	self
		assert: ((GtLAtomicFile on: aWorkbench layout settingsFile) readJson
				at: 'claudeSignInTypes')
		equals: #('none' 'bedrock').
	aRead := GtLWorkbench
			root: aWorkbench layout root
			environment: aWorkbench environment.
	self
		assert: (aRead settings setupTypesOf: GtLClaudeCodeAgentKind)
		equals: #(#none #bedrock).
	aNewer := GtLWorkbenchExamples new
			memoryWorkbenchWithSettings: (Dictionary new
					at: 'claudeSignInTypes' put: #('none' 'bedrock' 'future');
					yourself).
	self
		assert: (aNewer settings setupTypesOf: GtLClaudeCodeAgentKind)
		equals: #(#none #bedrock #future).
	self
		assert: (aNewer offeredSetupTypeClassesOf: GtLClaudeCodeAgentKind)
		equals: {GtLNoSettingsClaudeSetup.
				GtLBedrockClaudeSetup}.
	self
		assert: (GtLClaudeCodeAgentKind new
				completeIn: aNewer;
				yourself) setup class
		equals: GtLNoSettingsClaudeSetup.
	aMissing := GtLWorkbenchExamples new
			memoryWorkbenchWithSettings: Dictionary new.
	self
		assert: (aMissing offeredSetupTypeClassesOf: GtLClaudeCodeAgentKind)
		equals: {GtLNoSettingsClaudeSetup}.
	anEmpty := GtLWorkbenchExamples new
			memoryWorkbenchWithSettings: (Dictionary new
					at: 'claudeSignInTypes' put: #();
					yourself).
	self
		assert: (anEmpty settings setupTypesOf: GtLClaudeCodeAgentKind)
		equals: #(#none).
	self
		assert: ((anEmpty settings refusedValueOf: #claudeSignInTypes)
				includesSubstring: 'at least one Claude settings type').
	aWrong := GtLWorkbenchExamples new
			memoryWorkbenchWithSettings: (Dictionary new
					at: 'claudeSignInTypes' put: 'bedrock';
					yourself).
	self
		assert: ((aWrong settings refusedValueOf: #claudeSignInTypes)
				includesSubstring: 'not a list of Claude settings types').
	^ aNewer
]

{ #category : 'accessing' }
GtLWorkbenchSetupTypesExamples >> shownTextsOf: aForm [
	"Every text the form shows: labels, editors and toggles that are not gone, nor any of their parents."

	^ (((aForm query // BrLabel) all , (aForm query // BrEditor) all
		select: [ :each | aForm isShown: each ])
		collect: [ :each | each text asString ])
		, (((aForm query // BrToggle) all select: [ :each | aForm isShown: each ])
				collect: [ :each | each label asString ])
]
