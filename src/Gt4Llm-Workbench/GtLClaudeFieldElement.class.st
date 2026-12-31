"
I am the field of the New session form for Claude Code, shown in its Claude Code and Model sections.

How Claude Code runs:
- the Claude folder it runs with (its login, settings and conversations; empty: ~/.claude), with Log in… when the setup offers it, and a note naming the folder in use when the field leaves it to the agent's environment
- the Claude settings the workbench writes for the work session, None or Bedrock, shown only while there is something to choose or fill in
- the box of the chosen setup type, which the setup type supplies ({{gtMethod:GtLClaudeSetup>>#newFormElementOn:}}, the Bedrock values in {{gtClass:GtLBedrockSettingsElement}}); I build it again when the setup type changes ({{gtMethod:GtLClaudeFieldElement>>#refreshSetupElementFor:}})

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
		'setupElementPane',
		'setupElement',
		'shownSetupClass'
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
	setupElementPane := BrVerticalPane new
			hMatchParent;
			vFitContent.
	sessionSettingsPane := BrVerticalPane new
			id: #'claude-session-settings';
			hMatchParent;
			vFitContent;
			cellSpacing: 4;
			addChildren: {self newCaption: 'Claude settings written for this session'.
					setupPane.
					setupElementPane}.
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
GtLClaudeFieldElement >> logIn [
	^ request claudeLogin open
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
	loginButton
		visibility: (self visibleIf: (aSetup offersLoginIn: request workbench)).
	self refreshSetupElementFor: aSetup.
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
GtLClaudeFieldElement >> refreshSessionSettingsFor: aKind [
	"The Claude settings for the session show unless there is nothing to choose or to fill in: the workbench offers one, the request has it, and it writes nothing for the session (None). With the default offer, None only, the form shows the Claude folder alone."

	sessionSettingsPane
		visibility: (self
				visibleIf: (shownSetupChoiceKeys size = 1
						and: [ (aKind setupTypeIsOfferedIn: request workbench)
								and: [ aKind setup isWithoutSessionSettings ] ]) not)
]

{ #category : 'updating' }
GtLClaudeFieldElement >> refreshSetupElementFor: aSetup [
	"The values the setup type needs come in its own element (GtLClaudeSetup>>#newFormElementOn:), made again when the type changes; Bedrock's is the Bedrock box."

	aSetup class == shownSetupClass
		ifFalse: [ shownSetupClass := aSetup class.
			setupElement := aSetup newFormElementOn: form.
			setupElementPane removeChildren.
			setupElement ifNotNil: [ :anElement | setupElementPane addChild: anElement ] ].
	setupElement ifNotNil: [ :anElement | anElement refreshFor: request ]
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
GtLClaudeFieldElement >> ultracodeChanged: aBoolean [
	suppressed ifTrue: [ ^ self ].
	request claudeUltracode: aBoolean.
	self refreshForm
]

{ #category : 'editing' }
GtLClaudeFieldElement >> useSetupChoice: aKey [
	request useClaudeSetupChoice: aKey
]
