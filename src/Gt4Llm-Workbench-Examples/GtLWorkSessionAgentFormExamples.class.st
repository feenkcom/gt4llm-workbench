"
I test the agent part of the New session form, scripted as a user meets it.

They cover:
- the agent block (Claude Code, Codex or No agent, then Terminal or ACP) switches the agent and the sections of its own settings, and keeps what no agent owns; without an agent there is no agent section and no run mode
- the Codex sections edit the request (sign-in type, Codex home, model, reasoning effort, approvals, sandbox, web search), and a sign-in type that leaves the model to the Codex home greys the model fields
- Codex through ACP gets the run's MCP servers in the ACP request
- a run mode the agent cannot run in is disabled, its tooltip says why, and the request refuses it with that reason
- the launchWorkSession tool makes the same requests from its agent and runMode arguments, named as the tools name them ({{gtMethod:GtLAgentKind class>>#toolName}})

{{gtExample:GtLWorkSessionAgentFormExamples>>#agentBlockSwitchesTheAgentsSectionsAndKeepsWhatNoAgentOwns|codeExpanded=false|previewExpanded=true|previewHeight=400}}
"
Class {
	#name : 'GtLWorkSessionAgentFormExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Agent',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Agent'
}

{ #category : 'examples' }
GtLWorkSessionAgentFormExamples >> agentBlockSwitchesTheAgentsSectionsAndKeepsWhatNoAgentOwns [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.4 the New session form starts with the agent block (Claude Code | Codex | No agent, then Terminal | ACP); each agent shows the sections of its own settings, Codex its Codex and Model sections, Claude Code its Claude Code and Model sections, no agent none; title, prompt, image, instructions, agent folder, skill folders and MCP servers stay through Claude Code, Codex, No agent and back'>
	| aRequest aScripter aForm theNeutral |
	aRequest := self editedRequest.
	theNeutral := self neutralFieldsOf: aRequest.
	aScripter := self form scripterOnFormOf: aRequest.
	aForm := self formIn: aScripter.
	self
		assert: (aScripter element query // #agentBlock) anyOne boundsInSpace bottom
				<= (aScripter element query // #conversationBlock) anyOne boundsInSpace top.
	self assert: aForm agentKindChoice equals: #claudeCode.
	self assert: aForm agentChoice equals: #terminal.
	self assert: aForm agentFormSectionIds asArray equals: #(#claude #model).
	self form click: #'agent-kind-codex' in: aScripter.
	self assert: aRequest codexAgentKind notNil.
	self assert: aForm agentKindChoice equals: #codex.
	self assert: aForm agentFormSectionIds asArray equals: #(#codex #model).
	self assert: (self form isShown: #'codex-model-settings' in: aScripter).
	self assert: (aScripter element query // #'claude-settings') all isEmpty.
	self assert: (aForm summaryOf: #codex) equals: 'Codex login · /home/.codex'.
	self
		assert: (aForm summaryOf: #model)
		equals: 'default model · on-request · workspace-write'.
	self
		assert: ((aScripter element query // #'mcp-delivery' // BrToggle) all
				collect: [ :each | each id asSymbol ]) asArray
		equals: #(#'mcp-delivery-codexRunOnly' #'mcp-delivery-codexConfig').
	self
		assert: (aScripter element query // #skillFoldersCaption) anyOne text asString
		equals: 'Skill folders to copy into .agents/skills (one path per line)'.
	self assert: (self neutralFieldsOf: aRequest) equals: theNeutral.
	self form click: #'agent-kind-noAgent' in: aScripter.
	self assert: aRequest hasAgent not.
	self assert: aForm agentFormSectionIds isEmpty.
	self assert: (self form isShown: #'run-mode-row' in: aScripter) not.
	self assert: (self form isShown: #'section-agentFolder' in: aScripter) not.
	self assert: (self form isShown: #conversationBlock in: aScripter) not.
	self form click: #'agent-kind-claudeCode' in: aScripter.
	self assert: aRequest claudeAgentKind notNil.
	self assert: aForm agentFormSectionIds asArray equals: #(#claude #model).
	self assert: (aForm isSectionExpanded: #claude) not.
	self form click: #'section-header-claude' in: aScripter.
	self assert: (self form isShown: #'claude-settings' in: aScripter).
	self assert: (self neutralFieldsOf: aRequest) equals: theNeutral.
	self assert: aForm isCreateEnabled.
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkSessionAgentFormExamples >> codexSectionsEditTheRequest [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 agent-workbench/request-12.4 the Codex sections of the New session form edit the request through its Codex edits: the sign-in type (a choice when two are offered), the Codex home with Log in and its not-logged-in note, the model chosen among the models the Codex home caches or typed, reasoning effort, approvals, sandbox and web search; the Model line sums them up'>
	| aWorkbench aRequest aHome aScripter aForm |
	aWorkbench := GtLWorkbenchSetupTypesExamples new defaultWorkbench.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	aRequest useCodexInTerminal.
	aHome := aRequest codexAgentKind codexHomeFor: aRequest spec in: aWorkbench.
	aHome ensureCreateDirectory.
	aHome / 'models_cache.json'
		writeStreamDo: [ :aStream | 
			aStream
				nextPutAll: '{"models": [{"slug": "gpt-5.1-codex"}, {"slug": "gpt-5.1-codex-mini"}]}' ].
	aScripter := self form scripterOnFormOf: aRequest.
	aForm := self formIn: aScripter.
	self assert: (self form isShown: #'codex-setup-plain' in: aScripter).
	self assert: (self form isShown: #'codex-login' in: aScripter).
	self
		assert: ((aScripter element query // #'codex-setup-notes') anyOne text asString
				beginsWith: 'Codex is not logged in to ' , aHome fullName).
	self form click: #'codex-model-gpt-5.1-codex' in: aScripter.
	self form click: #'codex-effort-high' in: aScripter.
	self form click: #'codex-approvals-never' in: aScripter.
	self form click: #'codex-sandbox-danger-full-access' in: aScripter.
	self form click: #'codex-web-search' in: aScripter.
	self assert: aRequest codexAgentKind settings model equals: 'gpt-5.1-codex'.
	self assert: aRequest codexAgentKind settings reasoningEffort equals: 'high'.
	self assert: aRequest codexAgentKind settings approvalPolicy equals: 'never'.
	self
		assert: aRequest codexAgentKind settings sandbox
		equals: 'danger-full-access'.
	self assert: aRequest codexAgentKind settings webSearch.
	self
		assert: (aForm summaryOf: #model)
		equals: 'gpt-5.1-codex · high · never · danger-full-access · web search'.
	self
		assert: (aScripter element query // #'codex-model-text') anyOne text asString
		equals: 'gpt-5.1-codex'.
	self form click: #'codex-model-default' in: aScripter.
	self form
		type: 'o4-mini'
		into: #'codex-model-text'
		in: aScripter.
	self assert: aRequest codexAgentKind settings model equals: 'o4-mini'.
	self
		assert: (aScripter element query // #'codex-model-gpt-5.1-codex') anyOne isActivated not.
	self form click: #'codex-setup-codexHome' in: aScripter.
	self
		assert: aRequest codexAgentKind setup class
		equals: GtLCodexHomeConfigSetup.
	self assert: (self form isShown: #'codex-model-note' in: aScripter).
	self assert: (self form isShown: #'codex-login' in: aScripter) not.
	self assert: aForm isCreateEnabled.
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkSessionAgentFormExamples >> codexThroughAcpGetsItsMcpServersInTheAcpRequest [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 agent-workbench/request-12.4 the MCP section offers Codex the same two deliveries in a terminal and through ACP (only the run''s servers, the default, or also the Codex configuration''s); through ACP the run''s servers travel in the ACP request'>
	| aRequest aScripter theToggles |
	aRequest := GtLWorkbenchExamples new
			requestIn: GtLWorkbenchSetupTypesExamples new defaultWorkbench.
	aRequest useCodexInTerminal.
	aScripter := self form scripterOnFormOf: aRequest.
	theToggles := [ ((aScripter element query // #'mcp-delivery' // BrToggle) all
			collect: [ :each | each id asSymbol ]) asArray ].
	self
		assert: theToggles value
		equals: #(#'mcp-delivery-codexRunOnly' #'mcp-delivery-codexConfig').
	self form click: #'run-mode-acp' in: aScripter.
	self assert: aRequest runModeChoice equals: #acp.
	self
		assert: theToggles value
		equals: #(#'mcp-delivery-codexRunOnly' #'mcp-delivery-codexConfig').
	self
		assert: (aScripter element query // #'mcp-delivery-codexRunOnly') anyOne isActivated.
	self
		assert: ((aRequest offeredChoicesOf: #mcpDelivery) collect: [ :each | each key ])
				asArray
		equals: #(#codexRunOnly #codexConfig).
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'support' }
GtLWorkSessionAgentFormExamples >> editedRequest [
	"A Claude Code request whose neutral fields differ from the profile's."

	| aRequest |
	aRequest := GtLWorkbenchExamples new
			requestIn: GtLWorkbenchSetupTypesExamples new defaultWorkbench.
	aRequest
		title: 'Port the parser';
		prompt: 'Run the parser examples';
		useReleaseImage: 'v1.1.840';
		useInstructionsText: 'Keep the parser examples green.';
		useAgentFolderInsideTheWorkSession;
		skillSources: #('/skills/parser').
	self assert: aRequest lastRefusal isNil.
	^ aRequest
]

{ #category : 'support' }
GtLWorkSessionAgentFormExamples >> form [
	^ GtLWorkbenchRequestFormExamples new
]

{ #category : 'support' }
GtLWorkSessionAgentFormExamples >> formIn: aScripter [
	^ (aScripter element query // GtLWorkSessionRequestElement) anyOne
]

{ #category : 'examples' }
GtLWorkSessionAgentFormExamples >> formWithoutAnAgentHasNoSectionOfAnAgent [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.5 agent-workbench/request-12.4 without an agent the New session form has no section of an agent''s own settings (no Claude Code, no Model) and no run mode, and the Claude edits are refused'>
	| aRequest aScripter aForm |
	aRequest := GtLWorkbenchRequestFormExamples new request.
	aRequest useNoAgent.
	self assert: (aRequest claudeEffort: 'high') lastRefusal notNil.
	aScripter := self form scripterOnFormOf: aRequest.
	aForm := self formIn: aScripter.
	self assert: aForm agentKindChoice equals: #noAgent.
	self assert: aForm agentFormSectionIds isEmpty.
	self assert: (aScripter element query // #'claude-settings') all isEmpty.
	self assert: (aScripter element query // #'section-model') all isEmpty.
	self assert: (self form isShown: #'run-mode-row' in: aScripter) not.
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkSessionAgentFormExamples >> launchWorkSessionReadsAgentAndRunModeAsTheToolsNameThem [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.4 launchWorkSession lists the values of agent and runMode in its schema (enum), the agent kinds the tools offer and the run modes, takes them only as named there, refuses a run mode that is not terminal or acp with the values it takes, and refuses agent or runMode together with noAgent true, creating nothing'>
	| aWorkbench aTool theProperties aRequest aCall theTools |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	theTools := GtLWorkbenchMcpToolsExamples new.
	aTool := GtLLaunchWorkSessionTool new workbench: aWorkbench.
	theProperties := aTool parametersJsonSchemaDictionary at: 'properties'.
	self
		assert: ((theProperties at: 'agent') at: 'enum') asArray
		equals: #('claude' 'codex').
	self
		assert: ((theProperties at: 'runMode') at: 'enum') asArray
		equals: #('terminal' 'acp').
	aRequest := GtLWorkSessionRequest
			workbench: aWorkbench
			profile: aWorkbench quickStartProfile.
	self
		assert: (aTool
				applyEditsFrom: {'agent' -> 'codex'.
						'runMode' -> 'acp'} asDictionary
				to: aRequest) isNil.
	self assert: aRequest codexAgentKind notNil.
	self assert: aRequest runModeChoice equals: #acp.
	self
		assert: (aTool applyEditsFrom: {'agent' -> 'Codex'} asDictionary to: aRequest)
				errorMessage
		equals: 'launch argument agent ''Codex'': the agent is one of claude, codex'.
	self
		assert: (aTool applyEditsFrom: {'runMode' -> 'claude'} asDictionary to: aRequest)
				errorMessage
		equals: 'launch argument runMode ''claude'': the run mode is one of terminal, acp'.
	aCall := theTools
			call: aTool
			with: {'prompt' -> 'x'.
					'agent' -> 'codex'.
					'noAgent' -> true} asDictionary.
	self
		assert: aCall result targetObject errorMessage
		equals: 'launch arguments noAgent and agent exclude each other: noAgent true starts only the image'.
	self assert: aWorkbench workSessions isEmpty.
	^ aCall
]

{ #category : 'examples' }
GtLWorkSessionAgentFormExamples >> launchWorkSessionTakesTheAgentAndTheRunMode [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 agent-workbench/request-12.4 launchWorkSession takes agent (claude, codex) and runMode (terminal, acp) and applies them after the profile through the request API: agent codex on a Claude Code profile gives a Codex work session, which listWorkSessions names as launchWorkSession takes them (codex, terminal), as listProfiles names where a launch runs its agent (launchRunMode); codex with acp gives Codex through ACP; an unknown agent is refused by the schema with the values it takes and creates nothing'>
	| aWorkbench theTools aWorkSession theRows aTool aRequest aCall theProfiles |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	theTools := GtLWorkbenchMcpToolsExamples new.
	theTools
		call: (GtLLaunchWorkSessionTool new workbench: aWorkbench)
		with: {'prompt' -> 'Reply with the word READY and nothing else.'.
				'agent' -> 'codex'} asDictionary.
	aWorkSession := aWorkbench workSessions first.
	self assert: aWorkSession spec agentKind class equals: GtLCodexAgentKind.
	self assert: aWorkSession spec runMode formChoice equals: #terminal.
	theRows := (theTools
			jsonOf: (theTools
					call: (GtLListWorkSessionsTool new workbench: aWorkbench)
					with: Dictionary new)) at: 'summaries'.
	self assert: (theRows first at: 'agent') equals: 'codex'.
	self assert: (theRows first at: 'runMode') equals: 'terminal'.
	theProfiles := (theTools
			jsonOf: (theTools
					call: (GtLListProfilesTool new workbench: aWorkbench)
					with: Dictionary new)) at: 'profiles'.
	self
		assert: ((theProfiles detect: [ :each | (each at: 'name') = 'GT release + Codex' ])
				at: 'launchRunMode')
		equals: 'terminal'.
	aTool := GtLLaunchWorkSessionTool new workbench: aWorkbench.
	aRequest := GtLWorkSessionRequest
			workbench: aWorkbench
			profile: aWorkbench quickStartProfile.
	self
		assert: (aTool
				applyEditsFrom: {'agent' -> 'codex'.
						'runMode' -> 'acp'} asDictionary
				to: aRequest) isNil.
	self assert: aRequest codexAgentKind notNil.
	self assert: aRequest runModeChoice equals: #acp.
	aCall := theTools
			call: aTool
			with: {'prompt' -> 'x'.
					'agent' -> 'gemini'} asDictionary.
	self
		assert: aCall result targetObject errorMessage
		equals: '@[agent] "gemini" not part of enum ["claude","codex"]'.
	self assert: aWorkbench workSessions size equals: 1.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkSessionAgentFormExamples >> modelFromTheCodexHomeGreysTheModelFields [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 agent-workbench/request-12.4 the Codex sign-in type that leaves the model to the Codex home passes no model and no reasoning effort: the Model line says model from the Codex home, the model and effort fields are greyed and not editable; another type enables them again with the request''s values'>
	| aRequest aScripter aForm |
	aRequest := GtLWorkbenchExamples new
			requestIn: GtLWorkbenchSetupTypesExamples new defaultWorkbench.
	aRequest
		useCodexInTerminal;
		codexModel: 'gpt-5.5';
		codexReasoningEffort: 'high';
		useCodexSetupChoice: #codexHome.
	self assert: aRequest lastRefusal isNil.
	aScripter := self form scripterOnFormOf: aRequest.
	aForm := self formIn: aScripter.
	self
		assert: (aForm summaryOf: #model)
		equals: 'model from the Codex home · on-request · workspace-write'.
	self
		assert: (aScripter element query // #'codex-effort-high') anyOne isEnabled not.
	self
		assert: (aScripter element query // #'codex-model-default') anyOne isEnabled not.
	self assert: (aScripter element query // #'codex-model-text') anyOne isReadOnly.
	self
		assert: (aScripter element query // #'codex-approvals-never') anyOne isEnabled.
	self form click: #'codex-setup-plain' in: aScripter.
	self assert: aRequest codexAgentKind setup class equals: GtLPlainCodexSetup.
	self
		assert: (aForm summaryOf: #model)
		equals: 'gpt-5.5 · high · on-request · workspace-write'.
	self assert: (aScripter element query // #'codex-effort-high') anyOne isEnabled.
	self
		assert: (aScripter element query // #'codex-model-text') anyOne isReadOnly not.
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'support' }
GtLWorkSessionAgentFormExamples >> neutralFieldsOf: aRequest [
	"What no agent owns, as the form shows it after a change of the agent."

	^ {aRequest title.
		aRequest prompt.
		aRequest draftSpec imageSource formChoice.
		aRequest instructions.
		aRequest draftSpec agentFolderPolicy formChoice.
		aRequest skillSources asArray.
		(aRequest mcpServers collect: [ :each | each key ]) asArray}
]

{ #category : 'examples' }
GtLWorkSessionAgentFormExamples >> runModeTheAgentCannotRunInIsDisabledWithItsReason [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 agent-workbench/request-12.4 a run mode the agent cannot run in is disabled in the agent block, its tooltip says why, and the request refuses it with that reason; with an agent that runs in it, it is enabled again'>
	| aRequest aScripter aForm aReason |
	aRequest := GtLWorkbenchExamples new
			requestIn: GtLWorkbenchSetupTypesExamples new defaultWorkbench.
	aRequest useAgentKind: GtLScriptAgentKind new.
	self assert: aRequest lastRefusal isNil.
	aScripter := self form scripterOnFormOf: aRequest.
	aForm := self formIn: aScripter.
	aReason := 'Script agent (example) cannot run through ACP: it has no ACP adapter'.
	self assert: (aScripter element query // #'run-mode-acp') anyOne isEnabled not.
	self assert: (aScripter element query // #'run-mode-terminal') anyOne isEnabled.
	self assert: (aForm runModeTooltipOf: #acp) equals: aReason.
	aScripter mouseMoveOverStep: [ :aStep | aStep id: #'run-mode-acp' ].
	self
		assert: (GtLWorkbenchScripterExamples new
				pulse: aScripter
				until: [ (self textsIn: aScripter space root) includes: aReason ]).
	self assert: (aRequest useRunModeChoice: #acp) lastRefusal text equals: aReason.
	self assert: aRequest runModeChoice equals: #terminal.
	self form click: #'agent-kind-codex' in: aScripter.
	self assert: (aScripter element query // #'run-mode-acp') anyOne isEnabled.
	self assert: (aForm runModeTooltipOf: #acp) equals: 'Codex runs in ACP'.
	self form click: #'run-mode-acp' in: aScripter.
	self assert: aRequest runModeChoice equals: #acp.
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'support' }
GtLWorkSessionAgentFormExamples >> textsIn: anElement [
	^ ((anElement query // BrEditor) all collect: [ :each | each text asString ])
		asArray
]
