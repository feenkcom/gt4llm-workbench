"
I am the field of the New session form for Claude Code, shown in its Claude Code and Model sections.

How Claude Code runs:
- the Claude folder it runs with (its login, settings and conversations; empty: ~/.claude), with Log in… when the setup offers it, and a note naming the folder in use when the field leaves it to the agent's environment
- the Claude settings the workbench writes for the work session, None or Bedrock, shown only while there is something to choose or fill in; for Bedrock the AWS profile and region, behind More… the model id of each family, the command that refreshes the AWS login and an import from a folder already set up for Bedrock, and buttons that load the workbench's Bedrock values into the form or save the form's as the workbench's

The Model section: the model (a choice or any alias or id), the context window, the effort, ultracode, the permission mode and the language Claude Code answers in; the last two may be left to the agent folder. Every choice edits the request through its Claude edits, so a script can make the same request.
"
Class {
	#name : 'GtLClaudeFieldElement',
	#superclass : 'GtLAgentFieldElement',
	#instVars : [
		'fieldsPane',
		'folderCaption',
		'folderEditor',
		'loginButton',
		'folderInUseNote',
		'sessionSettingsPane',
		'awsPane',
		'awsProfileEditor',
		'awsRegionEditor',
		'bedrockActionsPane',
		'bedrockSettingsPane',
		'bedrockMoreButton',
		'bedrockModelsEditor',
		'bedrockModelsProblem',
		'bedrockModelsInUse',
		'bedrockAuthRefreshEditor',
		'bedrockDefaultLabel',
		'bedrockImportEditor',
		'shownSetup',
		'modelPane',
		'modelChoices',
		'shownModelLabels',
		'modelEditor',
		'contextChoices',
		'effortChoices',
		'ultracodeCheckbox',
		'modeChoices',
		'languageChoices',
		'languageEditor',
		'typesOtherLanguage',
		'loadButton',
		'saveButton',
		'bedrockImportPane'
	],
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'editing' }
GtLClaudeFieldElement >> chooseLanguage: aKey [
	"Other… keeps the language until one is typed below."

	typesOtherLanguage := aKey = #other.
	typesOtherLanguage ifTrue: [ ^ self ].
	aKey asString = GtLClaudeCodeSettings fromAgentFolder
		ifTrue: [ ^ request leaveClaudeSettingToAgentFolder: 'language' ].
	request claudeLanguage: aKey asString
]

{ #category : 'editing' }
GtLClaudeFieldElement >> chooseMode: aKey [
	aKey asString = GtLClaudeCodeSettings fromAgentFolder
		ifTrue: [ ^ request leaveClaudeSettingToAgentFolder: 'permissionMode' ].
	request claudePermissionMode: (GtLClaudePermissionMode named: aKey asString)
]

{ #category : 'initialization' }
GtLClaudeFieldElement >> fromAgentFolderChoice [
	^ GtLClaudeCodeSettings fromAgentFolder asSymbol -> 'From the agent folder'
]

{ #category : 'accessing' }
GtLClaudeFieldElement >> idPrefix [
	^ 'claude'
]

{ #category : 'editing' }
GtLClaudeFieldElement >> importBedrockSettings [
	"The imported values become the workbench's Bedrock settings and this request's; the refresh shows them before the note says so."

	| aReason |
	aReason := request importBedrockSettingsFrom: bedrockImportEditor text asString.
	self settingChanged.
	self
		note: bedrockDefaultLabel
		text: (aReason
				ifNil: [ 'imported as the workbench''s Bedrock settings: '
						, (request claudeAgentKind setup originTextIn: request workbench) ])
]

{ #category : 'initialization' }
GtLClaudeFieldElement >> initialize [
	super initialize.
	typesOtherLanguage := false.
	shownModelLabels := #().
	folderCaption := self
			newCaption: 'Claude folder'
			hint: 'login, settings, conversations; empty: ~/.claude'.
	folderEditor := self
			newEditor: #'claude-folder'
			onChange: [ :aString | request claudeFolder: aString ].
	folderInUseNote := self newNote: #'claude-folder-in-use'.
	loginButton := BrButton new
			aptitude: BrGlamorousButtonWithIconAndLabelAptitude new;
			icon: BrGlamorousVectorIcons signal;
			label: 'Log in…';
			id: #'claude-login';
			action: [ self logIn ].
	self initializeAwsFields.
	sessionSettingsPane := BrVerticalPane new
			id: #'claude-session-settings';
			hMatchParent;
			vFitContent;
			cellSpacing: 4;
			addChildren: {self newCaption: 'Claude settings written for this session'.
					setupPane.
					awsPane}.
	fieldsPane := BrVerticalPane new
			id: #'claude-settings';
			hMatchParent;
			vFitContent;
			cellSpacing: 4;
			addChildren: {self newCaption: 'How Claude Code runs'.
					folderCaption.
					self
						newRowWith: {folderEditor.
								loginButton}.
					folderInUseNote.
					sessionSettingsPane}.
	self addChild: fieldsPane.
	self initializeSettingsPane
]

{ #category : 'initialization' }
GtLClaudeFieldElement >> initializeAwsFields [
	"Bedrock asks for the AWS profile and region; the model ids, the login refresh and the import are behind More. Two buttons move the values between the form and the workbench's Bedrock settings, and say what they did."

	awsProfileEditor := self
			newEditor: #'claude-aws-profile'
			onChange: [ :aString | request bedrockAwsProfile: aString ].
	awsRegionEditor := self
			newEditor: #'claude-aws-region'
			onChange: [ :aString | request bedrockAwsRegion: aString ].
	bedrockModelsEditor := self
			newEditor: #'claude-bedrock-models'
			onChange: [ :aString | self modelIdsTyped: aString ].
	bedrockModelsProblem := self newNote: #'claude-bedrock-models-problem'.
	bedrockModelsInUse := self newNote: #'claude-bedrock-models-in-use'.
	bedrockAuthRefreshEditor := self
			newEditor: #'claude-bedrock-auth-refresh'
			onChange: [ :aString | request bedrockAuthRefreshCommand: aString ].
	bedrockDefaultLabel := self newNote: #'claude-bedrock-default-result'.
	bedrockImportEditor := self
			newEditor: #'claude-bedrock-import-path'
			onChange: [ :aString |  ].
	bedrockImportPane := BrVerticalPane new
			hMatchParent;
			vFitContent;
			cellSpacing: 4;
			addChildren: {self
						newCaption: 'Import the Bedrock settings of a folder Claude Code already runs through Bedrock in'.
					self
						newRowWith: {bedrockImportEditor.
								self
									newButton: 'Import'
									id: #'claude-bedrock-import'
									action: [ self importBedrockSettings ]}}.
	bedrockSettingsPane := BrVerticalPane new
			id: #'claude-bedrock-more-pane';
			hMatchParent;
			vFitContent;
			cellSpacing: 4;
			visibility: BlVisibility gone;
			addChildren: {self
						newCaption: 'Model id of each family (family=id, separated by commas; empty: the ids for the region)'.
					bedrockModelsEditor.
					bedrockModelsProblem.
					bedrockModelsInUse.
					self
						newCaption: 'Command that refreshes the AWS login (awsAuthRefresh; empty: none)'.
					bedrockAuthRefreshEditor.
					bedrockImportPane}.
	bedrockMoreButton := self
			newButton: 'More…'
			id: #'claude-bedrock-more'
			action: [ self toggleMoreBedrockSettings ].
	loadButton := self
			newButton: 'Load the workbench''s values'
			id: #'claude-bedrock-load-workbench-settings'
			action: [ self loadTheWorkbenchSettings ].
	saveButton := self
			newButton: 'Save as the workbench''s values'
			id: #'claude-bedrock-save-as-workbench-settings'
			action: [ self saveAsTheWorkbenchSettings ].
	bedrockActionsPane := BrVerticalPane new
			hMatchParent;
			vFitContent;
			cellSpacing: 4;
			addChildren: {BrHorizontalFlow new
						hMatchParent;
						vFitContent;
						addChildren: ({loadButton.
								saveButton.
								bedrockMoreButton}
								do: [ :each | 
									each
										margin: (BlInsets
												top: 0
												right: 6
												bottom: 4
												left: 0) ];
								yourself).
					bedrockDefaultLabel.
					bedrockSettingsPane}.
	awsPane := BrVerticalPane new
			id: #'claude-bedrock-pane';
			hMatchParent;
			vFitContent;
			cellSpacing: 4;
			padding: (BlInsets
					top: 4
					left: 10
					bottom: 4
					right: 10);
			border: (BlBorder paint: Color veryLightGray width: 1);
			addChildren: {self
						newRowWith: {self newLabelledColumn: 'AWS profile' with: awsProfileEditor.
								self newLabelledColumn: 'AWS region' with: awsRegionEditor}.
					bedrockActionsPane}
]

{ #category : 'initialization' }
GtLClaudeFieldElement >> initializeSettingFields [
	modelPane := BrVerticalPane new
			hMatchParent;
			vFitContent.
	modelEditor := self
			newEditor: #'claude-model-text'
			onChange: [ :aString | request claudeModel: aString ].
	contextChoices := self
			newChoices: GtLClaudeCodeSettings contextSizeChoices
			id: #'claude-context'
			onSelect: [ :aKey | request claudeContextSize: aKey ].
	effortChoices := self
			newChoices: {#default -> 'Default'}
					, (GtLClaudeCodeSettings effortChoices collect: [ :each | each asSymbol -> each ])
			id: #'claude-effort'
			onSelect: [ :aKey | request claudeEffort: (aKey = #default ifFalse: [ aKey asString ]) ].
	ultracodeCheckbox := BrCheckbox new
			aptitude: BrGlamorousCheckboxAptitude;
			id: #'claude-ultracode';
			whenCheckedDo: [ self ultracodeChanged: true ];
			whenUncheckedDo: [ self ultracodeChanged: false ].
	modeChoices := self
			newChoices: (GtLClaudePermissionMode formChoices
					collect: [ :each | each key asSymbol -> each label ])
					, {self fromAgentFolderChoice}
			id: #'claude-mode'
			onSelect: [ :aKey | self chooseMode: aKey ].
	languageChoices := self
			newChoices: (GtLClaudeCodeSettings languageChoices
					collect: [ :each | each asSymbol -> each ])
					, {self fromAgentFolderChoice.
							#other -> 'Other…'}
			id: #'claude-language'
			onSelect: [ :aKey | self chooseLanguage: aKey ].
	languageEditor := self
			newEditor: #'claude-language-text'
			onChange: [ :aString | request claudeLanguage: aString ]
]

{ #category : 'initialization' }
GtLClaudeFieldElement >> initializeSettingsPane [
	"The Model section's fields, the same whichever way Claude Code runs; the form shows them in a section of their own."

	self initializeSettingFields.
	settingsPane := BrVerticalPane new
			id: #'claude-model-settings';
			hMatchParent;
			vFitContent;
			cellSpacing: 4;
			addChildren: {self newCaption: 'Which model' hint: 'a choice, or type any alias or id'.
					modelPane.
					modelEditor.
					self newCaption: 'Context window'.
					contextChoices.
					self newCaption: 'Effort'.
					effortChoices.
					self
						newRowWith: {ultracodeCheckbox.
								BrLabel new
									aptitude: (BrGlamorousLabelAptitude new fontSize: 12);
									text: 'Ultracode (works at any effort)'}.
					self newCaption: 'Permission mode'.
					modeChoices.
					self newCaption: 'Language Claude Code answers in'.
					languageChoices.
					languageEditor}
]

{ #category : 'editing' }
GtLClaudeFieldElement >> loadTheWorkbenchSettings [
	"The refresh shows the loaded values first: it clears the note of a setup it has not shown yet."

	| aReason |
	aReason := request loadTheWorkbenchBedrockSettings.
	self settingChanged.
	self
		note: bedrockDefaultLabel
		text: (aReason
				ifNil: [ 'loaded ' , (request claudeAgentKind setup originTextIn: request workbench) ])
]

{ #category : 'editing' }
GtLClaudeFieldElement >> logIn [
	^ request claudeLogin open
]

{ #category : 'editing' }
GtLClaudeFieldElement >> modelIdsTyped: aString [
	"A text that does not read as family=id pairs yet keeps the ids the request has, and says why; the request keeps the refusal as a problem until a text reads."

	self
		note: bedrockModelsProblem
		text: ((request bedrockModelIdsText: aString) lastRefusal
				ifNil: [ '' ]
				ifNotNil: [ :aRefusal | aRefusal text ])
]

{ #category : 'initialization' }
GtLClaudeFieldElement >> newButton: aLabel id: anId action: aBlock [
	^ BrButton new
		aptitude: BrGlamorousButtonWithLabelAptitude new;
		label: aLabel;
		id: anId;
		action: aBlock
]

{ #category : 'initialization' }
GtLClaudeFieldElement >> newLabelledColumn: aLabel with: anElement [
	^ BrVerticalPane new
		hMatchParent;
		vFitContent;
		cellSpacing: 2;
		addChildren: {BrLabel new
					aptitude: (BrGlamorousLabelAptitude new
							fontSize: 11;
							foreground: Color gray);
					text: aLabel.
				anElement}
]

{ #category : 'updating' }
GtLClaudeFieldElement >> refreshAwsFieldsFor: aSetup [
	"Another setup than the one shown, after a switch for instance, shows its own values: a text half typed for the previous one goes, with its note. Both Bedrock setups have a profile and region; only the one that writes its settings into the agent folder has the rest."

	| isAnotherSetup |
	isAnotherSetup := aSetup ~~ shownSetup.
	shownSetup := aSetup.
	isAnotherSetup ifTrue: [ self note: bedrockDefaultLabel text: '' ].
	awsPane visibility: (self visibleIf: aSetup usesAws).
	aSetup usesAws ifFalse: [ ^ self ].
	self show: (aSetup awsProfile ifNil: [ '' ]) in: awsProfileEditor.
	self show: (aSetup awsRegion ifNil: [ '' ]) in: awsRegionEditor.
	bedrockActionsPane visibility: (self visibleIf: aSetup writesBedrockSettings).
	aSetup writesBedrockSettings ifFalse: [ ^ self ].
	self refreshWorkbenchBedrockActions.
	isAnotherSetup
		ifTrue: [ bedrockModelsEditor text: aSetup modelIdsText.
			self note: bedrockModelsProblem text: '' ]
		ifFalse: [ self refreshModelIdsFor: aSetup ].
	self
		note: bedrockModelsInUse
		text: 'Claude Code gets: '
				, (aSetup modelIdsText ifEmpty: [ 'its own ids (no region to take them from)' ]).
	self
		show: (aSetup authRefreshCommand ifNil: [ '' ])
		in: bedrockAuthRefreshEditor
]

{ #category : 'updating' }
GtLClaudeFieldElement >> refreshFields [
	"The form shows me only for Claude Code (GtLClaudeCodeAgentKind>>#formSectionsFor:); a refresh while it switches to another agent changes nothing."

	| aKind aSetup aSettings |
	aKind := request claudeAgentKind.
	aKind ifNil: [ ^ self ].
	aSetup := aKind setup.
	aSettings := aKind settings.
	self refreshSetupChoices.
	self select: aSetup formChoice in: setupChoices.
	self refreshSetupLineFor: aKind.
	self refreshSessionSettingsFor: aKind.
	self showClaudeFolderOf: aSetup.
	self refreshFolderInUseFor: aKind.
	loginButton visibility: (self visibleIf: aSetup offersLogin).
	self refreshAwsFieldsFor: aSetup.
	self refreshModelChoicesFor: aSetup.
	self select: (aSettings model ifNil: [ #default ]) in: modelChoices.
	self show: (aSettings model ifNil: [ '' ]) in: modelEditor.
	self select: aSettings contextSize in: contextChoices.
	self select: (aSettings effort ifNil: [ #default ]) in: effortChoices.
	ultracodeCheckbox checked: aSettings ultracode.
	self
		select: (aSettings choiceOf: 'permissionMode' value: [ aSettings permissionMode key ])
		in: modeChoices.
	self refreshLanguageFor: aSettings
]

{ #category : 'updating' }
GtLClaudeFieldElement >> refreshFolderInUseFor: aKind [
	"An empty editor, or one with Claude's default, leaves the folder to the agent's environment, a profile's for instance: then the note names the folder Claude Code runs with, the one the Conversation part searches."

	self
		note: folderInUseNote
		text: ((aKind
				folderInUseNoteFor: request spec
				in: request workbench
				typed: folderEditor text asString) ifNil: [ '' ])
]

{ #category : 'updating' }
GtLClaudeFieldElement >> refreshLanguageFor: aSettings [
	"A listed language and the agent folder's are toggles; any other is typed."

	| aChoice isListed |
	aChoice := aSettings choiceOf: 'language' value: [ aSettings language ].
	isListed := (GtLClaudeCodeSettings languageChoices includes: aChoice)
			or: [ aChoice = GtLClaudeCodeSettings fromAgentFolder ].
	(isListed and: [ typesOtherLanguage not ])
		ifTrue: [ self select: aChoice in: languageChoices ]
		ifFalse: [ self select: #other in: languageChoices ].
	languageEditor
		visibility: (self visibleIf: (isListed and: [ typesOtherLanguage not ]) not).
	self show: aSettings language in: languageEditor
]

{ #category : 'updating' }
GtLClaudeFieldElement >> refreshModelChoicesFor: aSetup [
	| theChoices |
	theChoices := aSetup modelChoices.
	(theChoices collect: [ :each | each label ]) asArray = shownModelLabels
		ifTrue: [ ^ self ].
	shownModelLabels := (theChoices collect: [ :each | each label ]) asArray.
	modelChoices := self
			newChoices: (theChoices
					collect: [ :each | (each value ifNil: [ #default ]) asSymbol -> each label ])
			id: #'claude-model'
			onSelect: [ :aKey | request claudeModel: (aKey = #default ifFalse: [ aKey asString ]) ].
	modelPane
		removeChildren;
		addChild: modelChoices
]

{ #category : 'updating' }
GtLClaudeFieldElement >> refreshModelIdsFor: aSetup [
	"The text being typed stays while it reads as the setup's ids, or does not read as ids yet."

	| theTyped |
	theTyped := [ GtLBedrockClaudeSetup
			modelIdsFromText: bedrockModelsEditor text asString ]
			on: Error
			do: [ :anError | ^ self ].
	theTyped = aSetup modelIds ifTrue: [ ^ self ].
	bedrockModelsEditor text: aSetup modelIdsText.
	self note: bedrockModelsProblem text: ''
]

{ #category : 'updating' }
GtLClaudeFieldElement >> refreshSessionSettingsFor: aKind [
	"The Claude settings for the session show unless there is nothing to choose or to fill in: the workbench offers one, the request has it, and it writes nothing for the session (None). With the default offer, None only, the form shows the Claude folder alone."

	sessionSettingsPane
		visibility: (self
				visibleIf: (shownSetupChoiceKeys size = 1
						and: [ (aKind setupTypeIsOfferedIn: request workbench)
								and: [ aKind setup isWithoutSessionSettings ] ]) not)
]

{ #category : 'updating' }
GtLClaudeFieldElement >> refreshWorkbenchBedrockActions [
	"Load, Save and Import move values between the form and the workbench's Bedrock settings, so they show only while the workbench offers Bedrock; a request that keeps a Bedrock type no longer offered still shows and edits its own values."

	| isOffered |
	isOffered := request claudeAgentKind setupTypeIsOfferedIn: request workbench.
	{loadButton.
		saveButton.
		bedrockImportPane}
		do: [ :each | each visibility: (self visibleIf: isOffered) ]
]

{ #category : 'editing' }
GtLClaudeFieldElement >> saveAsTheWorkbenchSettings [
	self
		note: bedrockDefaultLabel
		text: (request saveBedrockValuesAsTheWorkbenchSettings
				ifNil: [ 'saved: new sessions through Bedrock start from these values' ])
]

{ #category : 'accessing' }
GtLClaudeFieldElement >> setupChoiceRole [
	^ #claudeSetup
]

{ #category : 'updating' }
GtLClaudeFieldElement >> showClaudeFolderOf: aSetup [
	"The editor keeps what is typed while it means the stored folder: ~/.claude, Claude's default, is stored as none, and ~ as the agent's HOME. Another folder, such as one a script or the setting claudeFolder gave, shows as ~/… inside that HOME."

	| aPath |
	aPath := aSetup claudeFolder.
	(request claudeFolderOf: folderEditor text asString) = aPath
		ifTrue: [ ^ self ].
	folderEditor
		text: (aPath
				ifNil: [ '' ]
				ifNotNil: [ (aPath beginsWith: '/')
						ifTrue: [ | aHome |
							aHome := request agentHome.
							GtLClaudeFolder textOf: (aHome fileSystem referenceTo: aPath) in: aHome ]
						ifFalse: [ aPath ] ])
]

{ #category : 'editing' }
GtLClaudeFieldElement >> toggleMoreBedrockSettings [
	| isShown |
	isShown := bedrockSettingsPane visibility = BlVisibility visible.
	bedrockSettingsPane visibility: (self visibleIf: isShown not).
	bedrockMoreButton label: (isShown ifTrue: [ 'More…' ] ifFalse: [ 'Less' ])
]

{ #category : 'editing' }
GtLClaudeFieldElement >> ultracodeChanged: aBoolean [
	suppressed ifTrue: [ ^ self ].
	request claudeUltracode: aBoolean.
	self settingChanged
]

{ #category : 'editing' }
GtLClaudeFieldElement >> useSetupChoice: aKey [
	request useClaudeSetupChoice: aKey
]
