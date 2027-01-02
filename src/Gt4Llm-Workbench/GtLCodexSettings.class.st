"
I am the settings Codex starts with in a work session.

They are the model, the reasoning effort, the approval policy (on-request by default), the sandbox (workspace-write by default), web search, whether Codex's memories are on, off or left to the Codex home ({{gtMethod:GtLCodexSettings>>#memories}}; Codex keeps them per Codex home, so the work sessions of one home share them), and whether the agent folder gets the workbench's hooks.

A Terminal launch passes them as flags ({{gtMethod:GtLCodexSettings>>#commandLineArgumentsFor:}}: -m, -a, -s, -c model_reasoning_effort=…, --search, --enable or --disable memories). The approvals and the sandbox are always passed, so that a run does not depend on the Codex home's config.toml; the model and the effort only when the sign-in type lets the workbench choose them ({{gtMethod:GtLCodexSetup>>#passesModelSettings}}).

Through ACP the approvals and the sandbox are one mode of codex-acp ({{gtMethod:GtLCodexSettings>>#acpModeId}}); a pair that no mode has runs in the mode of its sandbox that never acts more freely, with a note. The hook choice (writesHooks, bypassesHookTrust) is copied from the workbench settings when the work session is created ({{gtMethod:GtLCodexSettings>>#completeHooksIn:}}), so a later change of those settings changes no existing work session.
"
Class {
	#name : 'GtLCodexSettings',
	#superclass : 'GtLAgentSettings',
	#instVars : [
		'reasoningEffort',
		'approvalPolicy',
		'sandbox',
		'webSearch',
		'writesHooks',
		'bypassesHookTrust',
		'memories'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'acp' }
GtLCodexSettings class >> acpModes [
	"The session modes of codex-acp (2.13 and 2.14) that the workbench uses, each with its approval policy and sandbox. Its mode agent (auto review) has no setting of mine."

	^ {'read-only' -> #('on-request' 'read-only').
		'workspace-write' -> #('on-request' 'workspace-write').
		'agent-full-access' -> #('never' 'danger-full-access')}
]

{ #category : 'choices' }
GtLCodexSettings class >> approvalPolicyChoices [
	"on-request: Codex asks before it acts outside the sandbox; never: it never asks."

	^ #('on-request' 'never')
]

{ #category : 'choices' }
GtLCodexSettings class >> approvalPolicyTexts [
	"What the New session form shows for each approval policy: its label and its tooltip."

	^ {'on-request'
			-> #('Asks first' 'on-request (-a on-request): Codex asks before it acts outside the sandbox, and before each call of an MCP tool').
		'never'
			-> #('Never asks' 'never (-a never): Codex never asks; in a terminal the MCP servers the workbench passes in -c mcp_servers get default_tools_approval_mode = "approve", since Codex refuses their tools otherwise')}
]

{ #category : 'persistence' }
GtLCodexSettings class >> jsonRole [
	^ #codexSettings
]

{ #category : 'choices' }
GtLCodexSettings class >> labelOf: aValue in: theTexts [
	"The label theTexts give aValue (approvalPolicyTexts, sandboxTexts), else aValue."

	^ (theTexts detect: [ :each | each key = aValue ] ifNone: [ nil ])
		ifNil: [ aValue ]
		ifNotNil: [ :anAssociation | anAssociation value first ]
]

{ #category : 'choices' }
GtLCodexSettings class >> memoriesChoices [
	^ self memoriesTexts collect: [ :each | each key ]
]

{ #category : 'choices' }
GtLCodexSettings class >> memoriesNote [
	^ 'Codex keeps memories per Codex home, not per folder: the work sessions on one Codex home share them'
]

{ #category : 'choices' }
GtLCodexSettings class >> memoriesTexts [
	"What the New session form shows for each memories choice, the Codex home's setting first: its label and its tooltip. Codex keeps memories per Codex home, not per folder."

	^ {'codexHome'
			-> #('The Codex home''s setting' 'nothing is passed: [features] memories of the Codex home''s config.toml decides (off unless set)').
		'on'
			-> #('On' 'on (--enable memories; through ACP features.memories in CODEX_CONFIG): Codex saves and reads memories in its Codex home').
		'off'
			-> #('Off' 'off (--disable memories; through ACP features.memories in CODEX_CONFIG): Codex neither saves nor reads memories')}
]

{ #category : 'choices' }
GtLCodexSettings class >> reasoningEffortChoices [
	^ #('low' 'medium' 'high' 'xhigh' 'max')
]

{ #category : 'choices' }
GtLCodexSettings class >> sandboxChoices [
	^ #('read-only' 'workspace-write' 'danger-full-access')
]

{ #category : 'choices' }
GtLCodexSettings class >> sandboxTexts [
	"What the New session form shows for each sandbox: its label and its tooltip."

	^ {'read-only'
			-> #('Read only' 'read-only (-s read-only): Codex reads files and writes none').
		'workspace-write'
			-> #('Writes in the agent folder' 'workspace-write (-s workspace-write): Codex writes inside the agent folder only, without network access').
		'danger-full-access'
			-> #('Full access' 'danger-full-access (-s danger-full-access): no sandbox: Codex writes anywhere and has network access')}
]

{ #category : 'acp' }
GtLCodexSettings >> acpModeId [
	"The mode of my approval policy and sandbox; for a combination no mode has, the mode of my sandbox that never acts more freely: full access only without approvals."

	| aPair |
	aPair := {self approvalPolicy.
			self sandbox}.
	self class acpModes
		detect: [ :each | each value = aPair ]
		ifFound: [ :each | ^ each key ].
	^ self sandbox = 'read-only'
		ifTrue: [ 'read-only' ]
		ifFalse: [ 'workspace-write' ]
]

{ #category : 'acp' }
GtLCodexSettings >> acpModeNote [
	"Why the ACP mode differs from my approval policy and sandbox; nil when one mode has both."

	| aMode |
	aMode := self class acpModes detect: [ :each | each key = self acpModeId ].
	aMode value
		= {self approvalPolicy.
				self sandbox} ifTrue: [ ^ nil ].
	^ 'through ACP Codex has no mode with approvals ' , self approvalPolicy
		, ' and the sandbox ' , self sandbox , ': the run uses the mode ' , aMode key
		, ' (approvals ' , aMode value first , ', sandbox ' , aMode value last , ')'
]

{ #category : 'acp' }
GtLCodexSettings >> acpRequestEntriesFor: aSetup [
	"The model and the reasoning effort only when the sign-in type lets the workbench choose them: the agent image sets the model when it creates the session, then the reasoning effort as an option of the adapter. The approvals and the sandbox reach the adapter as its mode."

	| theOptions |
	theOptions := OrderedCollection new.
	(aSetup passesModelSettings and: [ reasoningEffort notNil ])
		ifTrue: [ theOptions
				add: (OrderedDictionary new
						at: 'id' put: 'reasoning_effort';
						at: 'value' put: reasoningEffort;
						yourself) ].
	^ OrderedDictionary new
		at: 'model' put: (aSetup passesModelSettings ifTrue: [ model ]);
		at: 'configOptions' put: theOptions asArray;
		at: 'permissionMode' put: self acpModeId;
		yourself
]

{ #category : 'testing' }
GtLCodexSettings >> actsWithoutAsking [
	^ self approvalPolicy = 'never'
]

{ #category : 'accessing' }
GtLCodexSettings >> approvalPolicy [
	^ approvalPolicy ifNil: [ 'on-request' ]
]

{ #category : 'accessing' }
GtLCodexSettings >> approvalPolicy: aString [
	approvalPolicy := aString
]

{ #category : 'properties' }
GtLCodexSettings >> approvalPolicyLabel [
	^ self class labelOf: self approvalPolicy in: self class approvalPolicyTexts
]

{ #category : 'accessing' }
GtLCodexSettings >> bypassesHookTrust [
	^ bypassesHookTrust = true
]

{ #category : 'accessing' }
GtLCodexSettings >> bypassesHookTrust: aBoolean [
	bypassesHookTrust := aBoolean
]

{ #category : 'converting' }
GtLCodexSettings >> commandLineArgumentsFor: aSetup [
	"The approvals and the sandbox are always passed, so a run does not depend on the Codex home's config.toml; the model and the effort only when set and when the sign-in type lets the workbench choose them; the memories only when chosen."

	| theArguments |
	theArguments := OrderedCollection new.
	(aSetup passesModelSettings and: [ model notNil ])
		ifTrue: [ theArguments
				add: '-m';
				add: model ].
	theArguments
		add: '-a';
		add: self approvalPolicy;
		add: '-s';
		add: self sandbox.
	(aSetup passesModelSettings and: [ reasoningEffort notNil ])
		ifTrue: [ theArguments
				add: '-c';
				add: 'model_reasoning_effort=' , (GtLTomlWriter quoted: reasoningEffort) ].
	self webSearch ifTrue: [ theArguments add: '--search' ].
	self memoriesFeature
		ifNotNil: [ :isOn | 
			theArguments
				add: (isOn ifTrue: [ '--enable' ] ifFalse: [ '--disable' ]);
				add: 'memories' ].
	self bypassesHookTrust
		ifTrue: [ theArguments add: '--dangerously-bypass-hook-trust' ].
	^ theArguments asArray
]

{ #category : 'initialization' }
GtLCodexSettings >> completeHooksIn: aWorkbench [
	"The spec of a new work session records the workbench's hook settings once (GtLCodexAgentKind>>recordWorkbenchSettingsIn:), so that the work session keeps them when the settings change and the agent image, which has no workbench settings, reads them. A request keeps nil: what it creates takes the settings of the moment of Create."

	writesHooks ifNil: [ writesHooks := aWorkbench settings codexWritesHooks ].
	bypassesHookTrust
		ifNil: [ bypassesHookTrust := aWorkbench settings codexBypassesHookTrust ]
]

{ #category : 'properties' }
GtLCodexSettings >> copyWithModel: aModel [
	^ self copyWithOption: 'model' value: aModel
]

{ #category : 'properties' }
GtLCodexSettings >> copyWithOption: anId value: aValue [
	"A change shaped like an ACP configuration option (the header's form): an empty model or the default effort leave them to Codex; a mode sets the approvals and the sandbox it stands for (a mode the workbench does not know, such as codex-acp's agent, changes neither); in a Terminal the approvals and the sandbox change on their own; memories takes codexHome, on or off."

	| aCopy |
	aCopy := self copy.
	anId = 'model'
		ifTrue: [ aCopy model: ((aValue isNil or: [ aValue isEmpty ]) ifFalse: [ aValue ]) ].
	anId = 'reasoning_effort'
		ifTrue: [ aCopy reasoningEffort: (aValue = 'default' ifFalse: [ aValue ]) ].
	anId = 'approval_policy' ifTrue: [ aCopy approvalPolicy: aValue ].
	anId = 'sandbox' ifTrue: [ aCopy sandbox: aValue ].
	anId = 'memories' ifTrue: [ aCopy memories: aValue ].
	anId = 'mode'
		ifTrue: [ self class acpModes
				detect: [ :each | each key = aValue ]
				ifFound: [ :each | 
					aCopy
						approvalPolicy: each value first;
						sandbox: each value last ] ].
	^ aCopy
]

{ #category : 'views' }
GtLCodexSettings >> gtSettingsFor: aView [
	<gtView>
	^ self settingsViewIn: aView rows: [ self settingRows ]
]

{ #category : 'printing' }
GtLCodexSettings >> hooksText [
	self bypassesHookTrust ifTrue: [ ^ 'written, their review skipped' ].
	^ self writesHooks
		ifTrue: [ 'written, reviewed once in /hooks' ]
		ifFalse: [ 'none: id and state from the rollout' ]
]

{ #category : 'accessing' }
GtLCodexSettings >> label [
	^ 'Codex settings: ' , self summaryText
]

{ #category : 'properties' }
GtLCodexSettings >> liveOptionIds [
	^ #('model' 'reasoning_effort' 'mode')
]

{ #category : 'properties' }
GtLCodexSettings >> livePairsIn: anAcpSessionProperties [
	^ anAcpSessionProperties codexLivePairs
]

{ #category : 'accessing' }
GtLCodexSettings >> memories [
	"Whether Codex keeps memories in the run: codexHome (the Codex home's own setting, the default), on or off."

	^ memories ifNil: [ 'codexHome' ]
]

{ #category : 'accessing' }
GtLCodexSettings >> memories: aString [
	memories := aString = 'codexHome' ifFalse: [ aString ]
]

{ #category : 'accessing' }
GtLCodexSettings >> memoriesFeature [
	"The value of Codex's feature memories for the run: true, false, or nil to leave it to the Codex home."

	self memories = 'on' ifTrue: [ ^ true ].
	self memories = 'off' ifTrue: [ ^ false ].
	^ nil
]

{ #category : 'properties' }
GtLCodexSettings >> memoriesLabel [
	^ self class labelOf: self memories in: self class memoriesTexts
]

{ #category : 'printing' }
GtLCodexSettings >> memoriesSummaryPart [
	^ self memoriesFeature
		ifNotNil: [ :isOn | isOn ifTrue: [ 'memories on' ] ifFalse: [ 'memories off' ] ]
]

{ #category : 'printing' }
GtLCodexSettings >> memorySummaryPartsIn: aLayoutOrNil [
	^ self memoriesSummaryPart ifNil: [ #() ] ifNotNil: [ :aPart | {aPart} ]
]

{ #category : 'validating' }
GtLCodexSettings >> problemsFor: aContext [
	^ ({{'reasoning effort'.
			reasoningEffort.
			self class reasoningEffortChoices}.
		{'approval policy'.
			approvalPolicy.
			self class approvalPolicyChoices}.
		{'sandbox'.
			sandbox.
			self class sandboxChoices}.
		{'memories'.
			memories.
			self class memoriesChoices}}
		select: [ :each | each second notNil and: [ (each third includes: each second) not ] ])
		collect: [ :each | 
			'the Codex ' , each first , ' ' , each second printString
				, ' is unknown: choose one of ' , (', ' join: each third) ]
]

{ #category : 'converting' }
GtLCodexSettings >> readSpecParameters: aDictionary [
	"Missing keys take the defaults: Codex's model and effort, on-request, workspace-write, no web search, no hooks, the Codex home's memories."

	model := self string: 'model' in: aDictionary.
	reasoningEffort := self string: 'reasoningEffort' in: aDictionary.
	approvalPolicy := self string: 'approvalPolicy' in: aDictionary.
	sandbox := self string: 'sandbox' in: aDictionary.
	webSearch := self boolean: 'webSearch' in: aDictionary.
	writesHooks := self boolean: 'writesHooks' in: aDictionary.
	bypassesHookTrust := self boolean: 'bypassesHookTrust' in: aDictionary.
	memories := self string: 'memories' in: aDictionary
]

{ #category : 'accessing' }
GtLCodexSettings >> reasoningEffort [
	^ reasoningEffort
]

{ #category : 'accessing' }
GtLCodexSettings >> reasoningEffort: aStringOrNil [
	reasoningEffort := (aStringOrNil isNil or: [ aStringOrNil trimBoth isEmpty ])
			ifFalse: [ aStringOrNil trimBoth ]
]

{ #category : 'accessing' }
GtLCodexSettings >> sandbox [
	^ sandbox ifNil: [ 'workspace-write' ]
]

{ #category : 'accessing' }
GtLCodexSettings >> sandbox: aString [
	sandbox := aString
]

{ #category : 'properties' }
GtLCodexSettings >> sandboxLabel [
	^ self class labelOf: self sandbox in: self class sandboxTexts
]

{ #category : 'properties' }
GtLCodexSettings >> sessionOptionsIn: anAgentSessionProperties [
	"Shaped as ACP configuration options: the model is free text (Codex's default when empty); through ACP the approvals and the sandbox are one mode of the adapter, in a Terminal two fields; the memories apply at the next run."

	^ {anAgentSessionProperties
			select: 'model'
			name: 'Model'
			value: (self model ifNil: [ '' ])
			choices: {'' -> 'Codex''s default'}.
		anAgentSessionProperties
			select: 'reasoning_effort'
			name: 'Reasoning effort'
			value: (self reasoningEffort ifNil: [ 'default' ])
			choices: {'default' -> 'The model''s default'}
					, (self class reasoningEffortChoices collect: [ :each | each -> each ])}
		, (anAgentSessionProperties isThroughAcp
				ifTrue: [ {anAgentSessionProperties
							select: 'mode'
							name: 'Mode'
							value: self acpModeId
							choices: (self class acpModes collect: [ :each | each key -> each key ])} ]
				ifFalse: [ {anAgentSessionProperties
							select: 'approval_policy'
							name: 'Approvals'
							value: self approvalPolicy
							choices: (self class approvalPolicyTexts
									collect: [ :each | each key -> each value first ]).
						anAgentSessionProperties
							select: 'sandbox'
							name: 'Sandbox'
							value: self sandbox
							choices: (self class sandboxTexts
									collect: [ :each | each key -> each value first ])} ])
		, {anAgentSessionProperties
					select: 'memories'
					name: 'Memories'
					value: self memories
					choices: (self class memoriesTexts
							collect: [ :each | each key -> each value first ])}
]

{ #category : 'properties' }
GtLCodexSettings >> sessionPairsIn: anAgentSessionProperties next: aNextSettingsOrNil [
	"Model and reasoning effort, then the ACP mode through ACP or the approvals and the sandbox in a Terminal, with the next run's value where aNextSettingsOrNil differs, then the memories unless both leave them to the Codex home, then the setup."

	| aPair aPassesModel |
	aPassesModel := anAgentSessionProperties setup passesModelSettings.
	aPair := [ :aKey :aLabel :aBlock | 
		anAgentSessionProperties
			pairOf: aKey
			label: aLabel
			from: self
			next: aNextSettingsOrNil
			value: aBlock ].
	^ {aPair
			value: #model
			value: 'Model'
			value: [ :each | (aPassesModel ifTrue: [ each model ]) ifNil: [ 'default' ] ].
		aPair
			value: #reasoningEffort
			value: 'Reasoning effort'
			value: [ :each | (aPassesModel ifTrue: [ each reasoningEffort ]) ifNil: [ 'default' ] ]}
		, (anAgentSessionProperties isThroughAcp
				ifTrue: [ {aPair
							value: #mode
							value: 'Mode'
							value: [ :each | each acpModeId ]} ]
				ifFalse: [ {aPair
							value: #approvalPolicy
							value: 'Approvals'
							value: [ :each | each approvalPolicyLabel ].
						aPair
							value: #sandbox
							value: 'Sandbox'
							value: [ :each | each sandboxLabel ]} ])
		, ((self memories = 'codexHome'
				and: [ aNextSettingsOrNil isNil or: [ aNextSettingsOrNil memories = 'codexHome' ] ])
				ifTrue: [ #() ]
				ifFalse: [ {aPair
							value: #memories
							value: 'Memories'
							value: [ :each | each memoriesLabel ]} ])
		, {anAgentSessionProperties setupProperty}
]

{ #category : 'views' }
GtLCodexSettings >> settingRows [
	"The rows as a Terminal launch passes them, the one that writes the agent folder's .codex files."

	^ self settingRowsWritingProjectFiles: true
]

{ #category : 'views' }
GtLCodexSettings >> settingRowsFor: aSpec [
	^ self
		settingRowsWritingProjectFiles: (aSpec agentKind writesProjectFilesFor: aSpec)
]

{ #category : 'views' }
GtLCodexSettings >> settingRowsWritingProjectFiles: aBoolean [
	| aFileText |
	aFileText := [ :aText | aBoolean ifTrue: [ aText ] ifFalse: [ '' ] ].
	^ {{'Model'.
			model ifNil: [ 'Codex''s default' ].
			'-m'.
			''}.
		{'Reasoning effort'.
			reasoningEffort ifNil: [ 'the model''s default' ].
			'-c model_reasoning_effort="…"'.
			''}.
		{'Approval policy'.
			self approvalPolicy.
			'-a'.
			self actsWithoutAsking
				ifTrue: [ aFileText
						value: '-c mcp_servers: default_tools_approval_mode = "approve" per MCP server' ]
				ifFalse: [ '' ]}.
		{'Sandbox'.
			self sandbox.
			'-s'.
			''}.
		{'Web search'.
			self webSearch ifTrue: [ 'on' ] ifFalse: [ 'off' ].
			'--search'.
			''}.
		{'Memories'.
			self memoriesLabel.
			self memoriesFeature
				ifNil: [ 'nothing: the Codex home''s setting' ]
				ifNotNil: [ :isOn | 
					(isOn ifTrue: [ '--enable' ] ifFalse: [ '--disable' ])
						, ' memories; through ACP CODEX_CONFIG features.memories' ].
			'none: kept in the Codex home'}.
		{'Hooks'.
			aBoolean ifTrue: [ self hooksText ] ifFalse: [ 'none in this run mode' ].
			(aBoolean and: [ self bypassesHookTrust ])
				ifTrue: [ '--dangerously-bypass-hook-trust' ]
				ifFalse: [ '' ].
			aFileText
				value: (self writesHooks ifTrue: [ '.codex/hooks.json' ] ifFalse: [ '' ])}}
]

{ #category : 'views' }
GtLCodexSettings >> settingsViewIn: aView rows: aBlock [
	^ aView columnedList
		title: 'Settings';
		priority: 5;
		question: 'Which settings does Codex start with, and how does each reach it, on the command line and, in a Terminal, in the agent folder''s .codex files?';
		items: aBlock;
		column: 'Setting'
			text: [ :each | each first ]
			width: 120;
		column: 'Value'
			text: [ :each | each second ]
			width: 130;
		column: 'Command line' text: [ :each | each third ];
		column: 'Agent folder' text: [ :each | each fourth ]
]

{ #category : 'printing' }
GtLCodexSettings >> summaryPartsBesideTheModel [
	^ {self approvalPolicy.
		self sandbox.
		self webSearch ifTrue: [ 'web search' ]} reject: [ :each | each isNil ]
]

{ #category : 'printing' }
GtLCodexSettings >> summaryText [
	^ ' · '
		join: ({model ifNil: [ 'default model' ].
				reasoningEffort.
				self approvalPolicy.
				self sandbox.
				self webSearch ifTrue: [ 'web search' ]} reject: [ :each | each isNil ])
]

{ #category : 'printing' }
GtLCodexSettings >> summaryTextBesideSetup: aSetupOrNil [
	"A sign-in type that leaves the model to the Codex home says so in its own text."

	(aSetupOrNil isNil or: [ aSetupOrNil passesModelSettings ])
		ifTrue: [ ^ self summaryText ].
	^ ' · ' join: self summaryPartsBesideTheModel
]

{ #category : 'printing' }
GtLCodexSettings >> summaryTextFor: aSetupOrNil [
	"As summaryText, with what aSetupOrNil passes: a sign-in type that leaves the model to the Codex home passes no model and no effort."

	(aSetupOrNil isNil or: [ aSetupOrNil passesModelSettings ])
		ifTrue: [ ^ self summaryText ].
	^ ' · ' join: {'model from the Codex home'} , self summaryPartsBesideTheModel
]

{ #category : 'accessing' }
GtLCodexSettings >> webSearch [
	^ webSearch ifNil: [ false ]
]

{ #category : 'accessing' }
GtLCodexSettings >> webSearch: aBoolean [
	webSearch := aBoolean
]

{ #category : 'converting' }
GtLCodexSettings >> writeSpecParametersTo: aDictionary [
	"The hook keys only once a request recorded them (completeHooksIn:): a profile's template takes the workbench's at each request. The memories only when chosen."

	aDictionary
		at: 'model' put: model;
		at: 'reasoningEffort' put: reasoningEffort;
		at: 'approvalPolicy' put: self approvalPolicy;
		at: 'sandbox' put: self sandbox;
		at: 'webSearch' put: self webSearch.
	memories ifNotNil: [ aDictionary at: 'memories' put: memories ].
	writesHooks ifNotNil: [ aDictionary at: 'writesHooks' put: writesHooks ].
	bypassesHookTrust
		ifNotNil: [ aDictionary at: 'bypassesHookTrust' put: bypassesHookTrust ]
]

{ #category : 'accessing' }
GtLCodexSettings >> writesHooks [
	"Whether the agent folder gets the workbench's .codex/hooks.json; skipping their review needs them."

	^ self bypassesHookTrust or: [ writesHooks = true ]
]

{ #category : 'accessing' }
GtLCodexSettings >> writesHooks: aBoolean [
	writesHooks := aBoolean
]
