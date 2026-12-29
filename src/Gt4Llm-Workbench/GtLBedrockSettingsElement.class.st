"
I am the Bedrock box of the Claude Code section of the New session form: the values a Bedrock setup type needs ({{gtClass:GtLAbstractBedrockClaudeSetup}}).

The setup type supplies me ({{gtMethod:GtLClaudeSetup>>#newFormElementOn:}}), so the Claude Code field names no setup type, and a client's setup type can bring fields of its own. I ask for the AWS profile and region; for the type that writes its settings into the agent folder ({{gtClass:GtLBedrockClaudeSetup}}) also, behind More…, the model id of each family, the command that refreshes the AWS login and an import from a folder already set up for Bedrock, and two buttons that load the workbench's Bedrock values into the request or save the request's as the workbench's, each saying what it did. Load, Save and Import show only while the workbench offers Bedrock.
"
Class {
	#name : 'GtLBedrockSettingsElement',
	#superclass : 'GtLRequestFieldElement',
	#instVars : [
		'shownSetup',
		'awsProfileEditor',
		'awsRegionEditor',
		'actionsPane',
		'morePane',
		'moreButton',
		'modelsEditor',
		'modelsProblem',
		'modelsInUse',
		'authRefreshEditor',
		'resultNote',
		'importEditor',
		'importPane',
		'loadButton',
		'saveButton'
	],
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'editing' }
GtLBedrockSettingsElement >> importBedrockSettings [
	"The imported values become the workbench's Bedrock settings and this request's; the refresh shows them before the note says so."

	| aReason |
	aReason := request importBedrockSettingsFrom: importEditor text asString.
	self refreshForm.
	self
		note: resultNote
		text: (aReason
				ifNil: [ 'imported as the workbench''s Bedrock settings: '
						, (request claudeAgentKind setup originTextIn: request workbench) ])
]

{ #category : 'initialization' }
GtLBedrockSettingsElement >> initialize [
	super initialize.
	self
		id: #'claude-bedrock-pane';
		padding: (BlInsets
				top: 4
				left: 10
				bottom: 4
				right: 10);
		border: (BlBorder paint: Color veryLightGray width: 1).
	awsProfileEditor := self
			newEditor: #'claude-aws-profile'
			onChange: [ :aString | request bedrockAwsProfile: aString ].
	awsRegionEditor := self
			newEditor: #'claude-aws-region'
			onChange: [ :aString | request bedrockAwsRegion: aString ].
	modelsEditor := self
			newEditor: #'claude-bedrock-models'
			onChange: [ :aString | self modelIdsTyped: aString ].
	modelsProblem := self newNote: #'claude-bedrock-models-problem'.
	modelsInUse := self newNote: #'claude-bedrock-models-in-use'.
	authRefreshEditor := self
			newEditor: #'claude-bedrock-auth-refresh'
			onChange: [ :aString | request bedrockAuthRefreshCommand: aString ].
	resultNote := self newNote: #'claude-bedrock-default-result'.
	importEditor := self
			newEditor: #'claude-bedrock-import-path'
			onChange: [ :aString |  ].
	importPane := self
			newPaneWith: {self
						newLongCaption: 'Import the Bedrock settings of a folder Claude Code already runs through Bedrock in'.
					self
						newRowWith: {importEditor.
								self
									newButton: 'Import'
									id: #'claude-bedrock-import'
									action: [ self importBedrockSettings ]}}.
	morePane := (self
			newPaneWith: {self
						newLongCaption: 'Model id of each family (family=id, separated by commas; empty: the ids for the region)'.
					modelsEditor.
					modelsProblem.
					modelsInUse.
					self
						newLongCaption: 'Command that refreshes the AWS login (awsAuthRefresh; empty: none)'.
					authRefreshEditor.
					importPane})
			id: #'claude-bedrock-more-pane';
			visibility: BlVisibility gone;
			yourself.
	moreButton := self
			newButton: 'More…'
			id: #'claude-bedrock-more'
			action: [ self toggleMore ].
	loadButton := self
			newButton: 'Load the workbench''s values'
			id: #'claude-bedrock-load-workbench-settings'
			action: [ self loadTheWorkbenchSettings ].
	saveButton := self
			newButton: 'Save as the workbench''s values'
			id: #'claude-bedrock-save-as-workbench-settings'
			action: [ self saveAsTheWorkbenchSettings ].
	actionsPane := self
			newPaneWith: {BrHorizontalFlow new
						hMatchParent;
						vFitContent;
						addChildren: ({loadButton.
								saveButton.
								moreButton}
								do: [ :each | 
									each
										margin: (BlInsets
												top: 0
												right: 6
												bottom: 4
												left: 0) ];
								yourself).
					resultNote.
					morePane}.
	self
		addChildren: {self
					newRowWith: {self newLabelledColumn: 'AWS profile' with: awsProfileEditor.
							self newLabelledColumn: 'AWS region' with: awsRegionEditor}.
				actionsPane}
]

{ #category : 'editing' }
GtLBedrockSettingsElement >> loadTheWorkbenchSettings [
	"The refresh shows the loaded values first: it clears the note of a setup it has not shown yet."

	| aReason |
	aReason := request loadTheWorkbenchBedrockSettings.
	self refreshForm.
	self
		note: resultNote
		text: (aReason
				ifNil: [ 'loaded ' , (request claudeAgentKind setup originTextIn: request workbench) ])
]

{ #category : 'editing' }
GtLBedrockSettingsElement >> modelIdsTyped: aString [
	"A text that does not read as family=id pairs yet keeps the ids the request has, and says why; the request keeps the refusal as a problem until a text reads."

	self
		note: modelsProblem
		text: ((request bedrockModelIdsText: aString) lastRefusal
				ifNil: [ '' ]
				ifNotNil: [ :aRefusal | aRefusal text ])
]

{ #category : 'initialization' }
GtLBedrockSettingsElement >> newLabelledColumn: aLabel with: anElement [
	^ BrVerticalPane new
		hMatchParent;
		vFitContent;
		cellSpacing: 2;
		addChildren: {BrLabel new
					aptitude: (GtLTextStyles greyLabelAptitudeOfSize: 11);
					text: aLabel.
				anElement}
]

{ #category : 'initialization' }
GtLBedrockSettingsElement >> newLongCaption: aString [
	"A caption that wraps in a narrow form."

	^ BrEditor new
		aptitude: GtLTextStyles hintCaptionAptitudeOfEditor;
		beReadOnlyWithoutSelection;
		hMatchParent;
		vFitContent;
		margin: (BlInsets top: 6);
		text: aString
]

{ #category : 'updating' }
GtLBedrockSettingsElement >> refreshFields [
	"Another setup than the one shown, after a switch for instance, shows its own values: a text half typed for the previous one goes, with its note. A Bedrock setup has a profile and a region; only one that writes its settings into the agent folder (GtLBedrockClaudeSetup) has the rest."

	| aSetup isAnotherSetup |
	aSetup := request claudeAgentKind setup.
	isAnotherSetup := aSetup ~~ shownSetup.
	shownSetup := aSetup.
	isAnotherSetup ifTrue: [ self note: resultNote text: '' ].
	self show: (aSetup awsProfile ifNil: [ '' ]) in: awsProfileEditor.
	self show: (aSetup awsRegion ifNil: [ '' ]) in: awsRegionEditor.
	actionsPane visibility: (self visibleIf: aSetup writesBedrockSettings).
	aSetup writesBedrockSettings ifFalse: [ ^ self ].
	self refreshWorkbenchActions.
	isAnotherSetup
		ifTrue: [ modelsEditor text: aSetup modelIdsText.
			self note: modelsProblem text: '' ]
		ifFalse: [ self refreshModelIdsFor: aSetup ].
	self
		note: modelsInUse
		text: 'Claude Code gets: '
				, (aSetup modelIdsText ifEmpty: [ 'its own ids (no region to take them from)' ]).
	self show: (aSetup authRefreshCommand ifNil: [ '' ]) in: authRefreshEditor
]

{ #category : 'updating' }
GtLBedrockSettingsElement >> refreshModelIdsFor: aSetup [
	"The text being typed stays while it reads as the setup's ids, or does not read as ids yet."

	| theTyped |
	theTyped := [ GtLBedrockClaudeSetup
			modelIdsFromText: modelsEditor text asString ]
			on: Error
			do: [ :anError | ^ self ].
	theTyped = aSetup modelIds ifTrue: [ ^ self ].
	modelsEditor text: aSetup modelIdsText.
	self note: modelsProblem text: ''
]

{ #category : 'updating' }
GtLBedrockSettingsElement >> refreshWorkbenchActions [
	"Load, Save and Import move values between the form and the workbench's Bedrock settings, so they show only while the workbench offers Bedrock; a request that keeps a Bedrock type no longer offered still shows and edits its own values."

	| isOffered |
	isOffered := request claudeAgentKind setupTypeIsOfferedIn: request workbench.
	{loadButton.
		saveButton.
		importPane} do: [ :each | each visibility: (self visibleIf: isOffered) ]
]

{ #category : 'editing' }
GtLBedrockSettingsElement >> saveAsTheWorkbenchSettings [
	self
		note: resultNote
		text: (request saveBedrockValuesAsTheWorkbenchSettings
				ifNil: [ 'saved: new sessions through Bedrock start from these values' ])
]

{ #category : 'accessing' }
GtLBedrockSettingsElement >> summaryIn: aRequest [
	^ aRequest claudeAgentKind setup summaryText
]

{ #category : 'editing' }
GtLBedrockSettingsElement >> textEdited [
	"A Bedrock value changes the Claude Code section's line and the agent's environment: the form refreshes."

	self refreshForm
]

{ #category : 'editing' }
GtLBedrockSettingsElement >> toggleMore [
	| isShown |
	isShown := morePane visibility = BlVisibility visible.
	morePane visibility: (self visibleIf: isShown not).
	moreButton label: (isShown ifTrue: [ 'More…' ] ifFalse: [ 'Less' ])
]
