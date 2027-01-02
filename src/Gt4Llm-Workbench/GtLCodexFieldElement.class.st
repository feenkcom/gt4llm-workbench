"
I am the field of the New session form for Codex, shown in its Codex and Model sections.

How Codex runs: the sign-in type (a choice while the workbench offers more than one), the Codex home (the folder CODEX_HOME names, shared by the work sessions that use it; empty: ~/.codex of the agent home) with Log in… and a note when it is not logged in, and the memories (the Codex home's setting, on or off, with a note that Codex keeps them per Codex home), which the section's summary names ({{gtMethod:GtLCodingAgentKind>>#setupSectionSummaryOf:}}).

The Model section: the model, chosen among those the Codex home caches or typed, the reasoning effort, approvals, sandbox and web search. A sign-in type that leaves the model to the Codex home's config.toml shows the model and the effort greyed, since the launch does not pass them.

Every choice edits the request through its Codex edits (such as codexModel:), so a script can make the same request.
"
Class {
	#name : 'GtLCodexFieldElement',
	#superclass : 'GtLAgentFieldElement',
	#instVars : [
		'shownModelHome',
		'homeCaption',
		'homeEditor',
		'loginButton',
		'setupNotes',
		'modelNote',
		'modelEditor',
		'modelPane',
		'modelSuggestions',
		'shownModelNames',
		'effortChoices',
		'approvalChoices',
		'sandboxChoices',
		'webSearchCheckbox',
		'memoriesChoices'
	],
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'initialization' }
GtLCodexFieldElement >> choicesOf: theValues [
	^ theValues collect: [ :each | each asSymbol -> each ]
]

{ #category : 'accessing' }
GtLCodexFieldElement >> idPrefix [
	^ 'codex'
]

{ #category : 'initialization' }
GtLCodexFieldElement >> initialize [
	super initialize.
	shownModelNames := #().
	self initializeSetup.
	self initializeSettingsPane
]

{ #category : 'initialization' }
GtLCodexFieldElement >> initializeSettingsPane [
	"The Model section's fields; the form shows them in a section of their own. Approvals and sandbox have labels, their values and flags are in the tooltips."

	modelNote := self newNote: #'codex-model-note'.
	modelEditor := self
			newEditor: #'codex-model-text'
			onChange: [ :aString | request codexModel: (aString ifEmpty: [ nil ]) ].
	modelPane := BrVerticalPane new
			hMatchParent;
			vFitContent.
	effortChoices := self
			newChoices: {#default -> 'Default'}
					, (self choicesOf: GtLCodexSettings reasoningEffortChoices)
			id: #'codex-effort'
			onSelect: [ :aKey | request codexReasoningEffort: (aKey = #default ifFalse: [ aKey asString ]) ].
	approvalChoices := self
			newChoices: GtLCodexSettings approvalPolicyTexts
			id: #'codex-approvals'
			tooltipsOnSelect: [ :aKey | request codexApprovalPolicy: aKey asString ].
	sandboxChoices := self
			newChoices: GtLCodexSettings sandboxTexts
			id: #'codex-sandbox'
			tooltipsOnSelect: [ :aKey | request codexSandbox: aKey asString ].
	webSearchCheckbox := BrCheckbox new
			aptitude: BrGlamorousCheckboxAptitude;
			id: #'codex-web-search';
			whenCheckedDo: [ self webSearchChanged: true ];
			whenUncheckedDo: [ self webSearchChanged: false ].
	settingsPane := BrVerticalPane new
			id: #'codex-model-settings';
			hMatchParent;
			vFitContent;
			cellSpacing: 4;
			addChildren: {modelNote.
					self
						newCaption: 'Which model'
						hint: 'a suggestion, or type any model Codex knows; empty: Codex''s default'.
					modelPane.
					modelEditor.
					self newCaption: 'Reasoning effort'.
					effortChoices.
					self newCaption: 'Approvals'.
					approvalChoices.
					self newCaption: 'Sandbox'.
					sandboxChoices.
					self
						newRowWith: {webSearchCheckbox.
								BrLabel new
									aptitude: (BrGlamorousLabelAptitude new fontSize: 12);
									text: 'Web search'}}
]

{ #category : 'initialization' }
GtLCodexFieldElement >> initializeSetup [
	homeCaption := self
			newCaption: 'Codex home (CODEX_HOME, shared by the work sessions that use it; empty: ~/.codex of the agent home)'.
	homeEditor := self
			newEditor: #'codex-home'
			onChange: [ :aString | request codexHome: (aString ifEmpty: [ nil ]) ].
	loginButton := BrButton new
			aptitude: BrGlamorousButtonWithIconAndLabelAptitude new;
			icon: BrGlamorousVectorIcons signal;
			label: 'Log in…';
			id: #'codex-login';
			action: [ self logIn ].
	setupNotes := self newNote: #'codex-setup-notes'.
	memoriesChoices := self
			newChoices: GtLCodexSettings memoriesTexts
			id: #'codex-memories'
			tooltipsOnSelect: [ :aKey | request codexMemories: aKey asString ].
	self
		addChildren: {self newCaption: 'How Codex runs'.
				setupPane.
				homeCaption.
				self
					newRowWith: {homeEditor.
							loginButton}.
				setupNotes.
				self newCaption: 'Memories'.
				memoriesChoices.
				self newWrappedText: GtLCodexSettings memoriesNote}
]

{ #category : 'editing' }
GtLCodexFieldElement >> logIn [
	^ (request codexAgentKind setup loginFor: request spec in: request workbench) open
]

{ #category : 'updating' }
GtLCodexFieldElement >> refreshFields [
	"A sign-in type that leaves the model to the Codex home shows the model and the effort greyed: the launch does not pass them."

	| aKind aSetup aSettings |
	aKind := request codexAgentKind.
	aKind ifNil: [ ^ self ].
	aSetup := aKind setup.
	aSettings := aKind settings.
	self refreshSetupChoices.
	self select: aSetup formChoice in: setupChoices.
	self refreshSetupLineFor: aKind.
	self show: (aSetup codexHome ifNil: [ '' ]) in: homeEditor.
	loginButton
		visibility: (self visibleIf: (aSetup offersLoginIn: request workbench)).
	self
		note: setupNotes
		text: (String lf join: (aSetup notesIn: request workbench folder: nil)).
	self
		note: modelNote
		text: (aSetup passesModelSettings
				ifTrue: [ '' ]
				ifFalse: [ 'This sign-in type leaves the model and the reasoning effort to the Codex home''s config.toml: the workbench does not pass those below.' ]).
	self refreshModelSuggestionsFor: aKind.
	self show: (aSettings model ifNil: [ '' ]) in: modelEditor.
	self select: (aSettings model ifNil: [ #default ]) in: modelSuggestions.
	self select: (aSettings reasoningEffort ifNil: [ #default ]) in: effortChoices.
	self enableChoices: modelSuggestions if: aSetup passesModelSettings.
	self enableEditor: modelEditor if: aSetup passesModelSettings.
	self enableChoices: effortChoices if: aSetup passesModelSettings.
	self select: aSettings approvalPolicy in: approvalChoices.
	self select: aSettings sandbox in: sandboxChoices.
	webSearchCheckbox checked: aSettings webSearch.
	self select: aSettings memories in: memoriesChoices
]

{ #category : 'updating' }
GtLCodexFieldElement >> refreshModelSuggestionsFor: aKind [
	"The models the Codex home caches, read again only when the home changes."

	| aHome |
	aHome := aKind codexHomeFor: request spec in: request workbench.
	(modelSuggestions notNil and: [ aHome fullName = shownModelHome ])
		ifTrue: [ ^ self ].
	shownModelHome := aHome fullName.
	shownModelNames := (GtLCodexHome on: aHome) cachedModelNames.
	modelSuggestions := self
			newChoices: {#default -> 'Default'} , (self choicesOf: shownModelNames)
			id: #'codex-model'
			onSelect: [ :aKey | request codexModel: (aKey = #default ifFalse: [ aKey asString ]) ].
	modelPane
		removeChildren;
		addChild: modelSuggestions
]

{ #category : 'accessing' }
GtLCodexFieldElement >> setupChoiceRole [
	^ #codexSetup
]

{ #category : 'editing' }
GtLCodexFieldElement >> useSetupChoice: aKey [
	request useCodexSetupChoice: aKey
]

{ #category : 'editing' }
GtLCodexFieldElement >> webSearchChanged: aBoolean [
	suppressed ifTrue: [ ^ self ].
	request codexWebSearch: aBoolean.
	self refreshForm
]
