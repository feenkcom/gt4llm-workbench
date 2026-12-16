"
I am the New session form over a work session request: the profiles on the left (the chosen one stays the starting point and says what changed since: GtLWorkSessionRequest>>#profileChangesText), and on the right first the agent (Claude Code, Codex or none, and how it runs: Terminal or ACP, a mode the agent cannot run in disabled with its reason), then the conversation (new, or one to continue, searched in the list of those the agent can continue), the title, the first prompt and the settings in sections, each summed up in one line and opened by a click on it: Image, the sections of the agent's own settings that its kind gives (GtLAgentKind>>#formSectionsFor:), Agent folder, MCP servers, Instructions, At start and Folder name. I name no agent: changing it keeps what no agent owns. Every field edits the request; I validate on every change, show the problems and the plan, and enable Create only without problems. In a dropdown I edit the workbench's draft request (GtLWorkbench>>#newSessionDraft), so closing me loses nothing (dropdownOn:menu:).
"
Class {
	#name : 'GtLWorkSessionRequestElement',
	#superclass : 'BrVerticalPane',
	#instVars : [
		'request',
		'suppressed',
		'profileItems',
		'shownProfile',
		'titleEditor',
		'promptEditor',
		'imageChoices',
		'imageSourcePane',
		'imageCaption',
		'imageEditor',
		'windowChoices',
		'controlPortPane',
		'controlPortCaption',
		'controlPortEditor',
		'agentPane',
		'folderChoices',
		'folderEditor',
		'instructionsPageEditor',
		'instructionsStatus',
		'openPageButton',
		'createPageButton',
		'instructionsTextPane',
		'instructionsEditor',
		'instructionsFileCaption',
		'instructionsPreview',
		'sections',
		'summaries',
		'problemsPane',
		'planLabel',
		'createButton',
		'sendChangesField',
		'previewed',
		'saveChoices',
		'windowCaption',
		'mcpField',
		'configurationPartsField',
		'isPinned',
		'notesPane',
		'folderNameCaption',
		'folderNameEditor',
		'conversationLabel',
		'conversationCaption',
		'conversationSearchNote',
		'keepTranscriptsRow',
		'keepTranscriptsCheckbox',
		'configurationSourceChoices',
		'codeSyncChoices',
		'codeSyncCaption',
		'conversationBlock',
		'conversationSearchButton',
		'clearConversationButton',
		'runModeChoices',
		'agentBlock',
		'agentKindChoices',
		'agentFormSections',
		'agentSectionsPane',
		'shownAgentKindClass'
	],
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'accessing' }
GtLWorkSessionRequestElement class >> captionText: aString hint: aHint [
	"A short caption in bold and the rule of its field as a grey hint after it, for the form and its agent fields."

	^ aString asRopedText bold
		, (('  ' , aHint) asRopedText
				foreground: Color gray;
				yourself)
]

{ #category : 'instance creation' }
GtLWorkSessionRequestElement class >> continueConversationButtonOn: aWorkbench [
	^ BrButton new
		aptitude: BrGlamorousButtonWithIconAndLabelAptitude new
				+ (BrGlamorousWithExplicitDropdownAptitude
						handle: [ BrButton new
								aptitude: BrGlamorousButtonWithIconAndLabelAptitude new
										- BrGlamorousButtonExteriorAptitude;
								icon: BrGlamorousVectorIcons play;
								label: 'Continue a conversation…' ]
						content: [ :aMenu | self continuingDropdownOn: aWorkbench menu: aMenu ]);
		icon: BrGlamorousVectorIcons play;
		label: 'Continue a conversation…';
		id: #continueConversation
]

{ #category : 'instance creation' }
GtLWorkSessionRequestElement class >> continuingDropdownOn: aWorkbench menu: aMenu [
	"The New session form on the draft, continuing a conversation: the Spotter of the conversations opens on it, unless the draft has chosen one already."

	| aDropdown |
	aWorkbench newSessionDraft continueAConversation.
	aDropdown := self dropdownOn: aWorkbench newSessionDraft menu: aMenu.
	aWorkbench newSessionDraft conversationToContinue
		ifNil: [ (aDropdown query // GtLWorkSessionRequestElement) anyOne
				openConversationSearch ].
	^ aDropdown
]

{ #category : 'instance creation' }
GtLWorkSessionRequestElement class >> dropdownOn: aRequest menu: aMenu [
	"Resizable; the workbench keeps the size for the next time. Pinnable like GT's context menus: a pinned form stays after Create, on a fresh draft."

	| aWorkbench aForm |
	aWorkbench := aRequest workbench.
	aForm := self new request: aRequest.
	^ GtLPinnableMenu
		makePinnable: (BrScrollPane new
				aptitude: BrScrollPaneAptitude + BrGlamorousWithVerticalScrollbarAptitude;
				size: aWorkbench newSessionFormExtent;
				addAptitude: (BrGlamorousPopoverResizableAptitude new
						whenResizedDo: [ :anEvent | aWorkbench newSessionFormExtent: anEvent extent ]);
				content: aForm)
		menu: aMenu
		whenPinned: [ aForm bePinned ]
]

{ #category : 'instance creation' }
GtLWorkSessionRequestElement class >> newSessionButtonOn: aWorkbench [
	^ BrButton new
		aptitude: BrGlamorousButtonWithIconAndLabelAptitude new
				+ (BrGlamorousWithExplicitDropdownAptitude
						handle: [ BrButton new
								aptitude: BrGlamorousButtonWithIconAndLabelAptitude new
										- BrGlamorousButtonExteriorAptitude;
								icon: BrGlamorousVectorIcons add;
								label: 'New session…' ]
						content: [ :aMenu | self dropdownOn: aWorkbench newSessionDraft menu: aMenu ]);
		icon: BrGlamorousVectorIcons add;
		label: 'New session…';
		id: #newSession
]

{ #category : 'accessing' }
GtLWorkSessionRequestElement >> activatedChoiceIn: aToggleGroup [
	^ ((aToggleGroup query // BrToggle) all
		detect: [ :each | each isActivated ]
		ifNone: [ nil ]) ifNotNil: [ :aToggle | aToggle id asSymbol ]
]

{ #category : 'accessing' }
GtLWorkSessionRequestElement >> activatedProfileName [
	^ shownProfile ifNotNil: [ :aProfile | aProfile name ]

]

{ #category : 'accessing' }
GtLWorkSessionRequestElement >> agentChoice [
	"The run mode the form shows, #noAgent without an agent."

	request hasAgent ifFalse: [ ^ GtLNoAgentLaunchMode new formChoice ].
	^ (self activatedChoiceIn: runModeChoices)
		ifNotNil: [ :anId | (anId allButFirst: 'run-mode-' size) asSymbol ]
]

{ #category : 'accessing' }
GtLWorkSessionRequestElement >> agentFolderSummary [
	| aPolicy theParts |
	request hasAgent ifFalse: [ ^ 'no agent' ].
	aPolicy := request draftSpec agentFolderPolicy
			ifNil: [ GtLNewAgentFolderPolicy new ].
	theParts := OrderedCollection new.
	theParts
		add: (aPolicy formChoice = #existingFolder
				ifTrue: [ 'folder ' , aPolicy formText ]
				ifFalse: [ aPolicy formChoice = #insideSession
						ifTrue: [ 'folder inside the session folder' ]
						ifFalse: [ 'new folder' ] ]).
	request agentConfigurationSource isDefault
		ifFalse: [ theParts add: 'written by ' , request agentConfigurationSource summaryText ].
	request skillSources
		ifNotEmpty: [ :theSkills | theParts add: theSkills size printString , ' skill folders' ].
	^ ' · ' join: theParts
]

{ #category : 'accessing' }
GtLWorkSessionRequestElement >> agentFormSectionIds [
	^ (agentFormSections ifNil: [ #() ]) collect: [ :each | each id ]
]

{ #category : 'accessing' }
GtLWorkSessionRequestElement >> agentKindChoice [
	"The agent the form shows: a key of offeredChoicesOf: #agentKind."

	^ (self activatedChoiceIn: agentKindChoices)
		ifNotNil: [ :anId | (anId allButFirst: 'agent-kind-' size) asSymbol ]
]

{ #category : 'pinning' }
GtLWorkSessionRequestElement >> bePinned [
	isPinned := true
]

{ #category : 'private' }
GtLWorkSessionRequestElement >> chooseAgentFolder: aChoice [
	aChoice = #newFolder ifTrue: [ ^ request useNewAgentFolder ].
	aChoice = #insideSession ifTrue: [ ^ request useAgentFolderInsideTheSession ].
	request useExistingAgentFolder: ''
]

{ #category : 'actions' }
GtLWorkSessionRequestElement >> chooseConversationFrom: aConversation [
	"A conversation a work session has is not taken: its row names that session."

	(aConversation ownerIn: request workbench) ifNotNil: [ ^ self ].
	request continueConversation: aConversation.
	self refresh
]

{ #category : 'actions' }
GtLWorkSessionRequestElement >> chooseConversationFrom: aConversation in: anElement [
	"A conversation a work session has is not taken: the Spotter opens that work session instead. A read problem the Spotter lists chooses nothing."

	aConversation isString ifTrue: [ ^ self ].
	(aConversation ownerIn: request workbench)
		ifNotNil: [ :aWorkSession | ^ anElement phlow spawnObject: aWorkSession ].
	self chooseConversationFrom: aConversation
]

{ #category : 'actions' }
GtLWorkSessionRequestElement >> chooseImage: aChoice [
	| aSourceClass |
	aSourceClass := GtLImageSource formChoiceClassAt: aChoice.
	request useImageChoice: aChoice text: aSourceClass formDefaultText
]

{ #category : 'actions' }
GtLWorkSessionRequestElement >> chooseProfile: aProfile [
	aProfile == request profile ifTrue: [ ^ self ].
	request profile: aProfile.
	self refresh

]

{ #category : 'actions' }
GtLWorkSessionRequestElement >> clearConversation [
	"Back to a new conversation."

	request startANewConversation.
	self refresh
]

{ #category : 'accessing' }
GtLWorkSessionRequestElement >> configurationPartsField [
	^ configurationPartsField
		ifNil: [ configurationPartsField := GtLConfigurationPartsFieldElement
					onEdit: [ self validate ] ]
]

{ #category : 'actions' }
GtLWorkSessionRequestElement >> controlPortText: aString [
	aString asInteger
		ifNil: [ request allocatePortForService: 'control' ]
		ifNotNil: [ :aPort | request port: aPort forService: 'control' ]
]

{ #category : 'accessing' }
GtLWorkSessionRequestElement >> conversationLine [
	request isContinuingAConversation ifFalse: [ ^ 'New conversation' ].
	^ request conversationToContinue
		ifNil: [ 'Choose the conversation to continue: search it, or paste its id' ]
		ifNotNil: [ :aConversation | 'Continues ' , aConversation formText ]
]

{ #category : 'accessing' }
GtLWorkSessionRequestElement >> conversationSearchTooltip [
	^ request continuableConversations
		ifNil: [ '' ]
		ifNotNil: [ :theConversations | theConversations searchTooltip ]
]

{ #category : 'accessing' }
GtLWorkSessionRequestElement >> conversationSummary [
	^ request conversationToContinue
		ifNil: [ 'continues a conversation (none chosen)' ]
		ifNotNil: [ :aConversation | 'continues ' , aConversation summaryText ]
]

{ #category : 'accessing' }
GtLWorkSessionRequestElement >> conversationText [
	^ conversationLabel text asString
]

{ #category : 'actions' }
GtLWorkSessionRequestElement >> create [
	"The preview is used up by its submission: the form previews again, and Create waits for the next edit. The created request is no longer the workbench's draft. A pinned form stays, on a fresh draft (offerAFreshDraft); otherwise the dropdown closes."

	| anOperation |
	anOperation := GtLOperationRequester
			value: 'create form'
			during: [ request workbench create: request previewed: previewed ].
	request workbench forgetNewSessionDraft: request.
	self validate.
	createButton enabled: false.
	self phlow spawnObject: anOperation workSession.
	self isPinned
		ifTrue: [ self offerAFreshDraft ]
		ifFalse: [ self fireEvent: BrDropdownHideWish new ]
]

{ #category : 'actions' }
GtLWorkSessionRequestElement >> createInstructionsPage [
	| aPage |
	aPage := request createInstructionsPage.
	self refresh.
	^ aPage

]

{ #category : 'actions' }
GtLWorkSessionRequestElement >> expandAllSections [
	sections keysDo: [ :each | self expandSection: each ]

]

{ #category : 'actions' }
GtLWorkSessionRequestElement >> expandSection: anId [
	self showSection: anId expanded: true

]

{ #category : 'accessing' }
GtLWorkSessionRequestElement >> folderNameCaptionText [
	^ folderNameCaption text asString
]

{ #category : 'accessing' }
GtLWorkSessionRequestElement >> folderSummary [
	^ request folderName isEmptyOrNil
		ifTrue: [ 'from the profile: ' , request profile namingPolicy label ]
		ifFalse: [ request folderName ]
]

{ #category : 'accessing' }
GtLWorkSessionRequestElement >> imageCaptionText [
	^ imageCaption text asString
]

{ #category : 'accessing' }
GtLWorkSessionRequestElement >> imageChoice [
	^ self activatedChoiceIn: imageChoices
]

{ #category : 'accessing' }
GtLWorkSessionRequestElement >> imageSummary [
	| aSource theParts |
	aSource := request draftSpec imageSource.
	theParts := OrderedCollection new.
	theParts
		add: (aSource formChoice = #profile
				ifTrue: [ aSource printString ]
				ifFalse: [ (self labelOf: aSource formChoice in: GtLImageSource formChoices)
						, (aSource formText ifEmpty: [ '' ] ifNotEmpty: [ :aText | ' ' , aText ]) ]);
		add: request windowChoice summary.
	request isDefaultCodeSync
		ifFalse: [ theParts add: request codeSyncSummaryText ].
	theParts
		add: (request savesOnStop
				ifTrue: [ 'saves on stop' ]
				ifFalse: [ 'quits without saving' ]).
	(request draftSpec serviceNamed: 'control')
		ifNotNil: [ theParts
				add: ((request explicitPortForService: 'control')
						ifNil: [ 'control port allocated' ]
						ifNotNil: [ :aPort | 'control port ' , aPort printString ]) ].
	^ ' · ' join: theParts
]

{ #category : 'accessing' }
GtLWorkSessionRequestElement >> imageText [
	^ imageEditor text asString
]

{ #category : 'actions' }
GtLWorkSessionRequestElement >> imageTextChanged: aString [
	request useImageChoice: request draftSpec imageSource formChoice text: aString
]

{ #category : 'initialization' }
GtLWorkSessionRequestElement >> initialize [
	super initialize.
	suppressed := false.
	isPinned := false.
	sections := OrderedDictionary new.
	agentFormSections := #().
	summaries := Dictionary new.
	profileItems := OrderedDictionary new.
	self
		hMatchParent;
		vFitContent;
		padding: (BlInsets all: 12);
		cellSpacing: 6.
	titleEditor := self
			newEditor: #title
			onChange: [ :aString | request title: aString ].
	folderNameCaption := self newHintCaption
			id: #folderNameCaption;
			yourself.
	folderNameEditor := self
			newEditor: #folderName
			onChange: [ :aString | request folderName: aString ].
	promptEditor := (self
			newEditor: #prompt
			onChange: [ :aString | request prompt: aString ])
			vFitContentLimited;
			constraintsDo: [ :c | 
				c minHeight: 64.
				c maxHeight: 220 ].
	self initializeImageSource.
	windowChoices := (self
			newChoices: GtLWindowChoice formChoices
			onSelect: [ :aChoice | request useWindowChoice: aChoice ])
			layout: BlFlowLayout horizontal;
			hMatchParent;
			vFitContent;
			yourself.
	windowCaption := (self newWrappedText: '')
			id: #windowCaption;
			yourself.
	controlPortEditor := self
			newEditor: #controlPort
			onChange: [ :aString | self controlPortText: aString ].
	controlPortCaption := self newHintCaption
			id: #controlPortCaption;
			yourself.
	controlPortPane := self
			newPaneWith: {controlPortCaption.
					controlPortEditor}.
	folderChoices := self
			newChoices: {#newFolder -> 'New folder'.
					#insideSession -> 'Inside the session folder'.
					#existingFolder -> 'Existing folder'}
			onSelect: [ :aChoice | self chooseAgentFolder: aChoice ].
	folderEditor := self
			newEditor: #agentFolder
			onChange: [ :aString | request useExistingAgentFolder: aString ].
	configurationSourceChoices := GtLFormChoices
			toggleGroupOf: (GtLFormChoices choicesUnder: GtLAgentConfigurationSource)
			id: #'configuration-source'
			onSelect: [ :aChoice | 
				suppressed
					ifFalse: [ request useAgentConfigurationSourceChoice: aChoice.
						self refresh ] ].
	self initializeConversation.
	agentPane := self
			newPaneWith: {(self newCaption: 'Which folder the agent runs in') margin: (BlInsets top: 0).
					folderChoices.
					folderEditor.
					self newCaption: 'Agent folder written by'.
					configurationSourceChoices.
					self newCaption: 'Configuration of the agent folder'.
					self configurationPartsField}.
	self initializeInstructions.
	problemsPane := BrVerticalPane new
			hMatchParent;
			vFitContent.
	notesPane := BrVerticalPane new
			hMatchParent;
			vFitContent.
	planLabel := (self newWrappedText: '')
			id: #planSummary;
			margin: (BlInsets top: 8).
	createButton := BrButton new
			aptitude: BrGlamorousButtonWithIconAndLabelAptitude new;
			icon: BrGlamorousVectorIcons play;
			label: 'Create';
			id: #create;
			action: [ self create ].
	agentSectionsPane := BrVerticalPane new
			id: #agentSections;
			hMatchParent;
			vFitContent.
	self initializeSections
]

{ #category : 'initialization' }
GtLWorkSessionRequestElement >> initializeAgentBlock [
	"The agent comes first: which one (offeredChoicesOf: #agentKind), then how it runs. A run mode the agent cannot run in is disabled, and its tooltip says why."

	agentKindChoices := GtLFormChoices
			toggleGroupOf: (request offeredChoicesOf: #agentKind)
			id: #'agent-kind'
			onSelect: [ :aChoice | 
				suppressed
					ifFalse: [ request useAgentKindChoice: aChoice.
						self refresh ] ].
	runModeChoices := GtLFormChoices
			toggleGroupOf: (GtLAgentLaunchMode formChoices
					reject: [ :each | each key = GtLNoAgentLaunchMode new formChoice ])
			id: #'run-mode'
			onSelect: [ :aChoice | 
				suppressed
					ifFalse: [ request useRunModeChoice: aChoice.
						self refresh ] ].
	(runModeChoices query // BrToggle) all
		do: [ :aToggle | 
			aToggle
				addAptitude: (BrGlamorousWithExplicitTooltipAptitude
						content: [ (self newWrappedText: (self runModeTooltipOf: (self runModeOfToggle: aToggle)))
								hExact: 320;
								padding: (BlInsets all: 6) ]) ].
	agentBlock := (self
			newPaneWith: {self newCaption: 'Agent'.
					agentKindChoices.
					BrHorizontalPane new
						id: #'run-mode-row';
						hMatchParent;
						vFitContent;
						alignCenterLeft;
						cellSpacing: 8;
						addChildren: {(self
									newLabel: (BrGlamorousLabelAptitude new
											fontSize: 12;
											foreground: Color gray))
									hFitContent;
									text: 'Runs in'.
								runModeChoices hFitContent}})
			id: #agentBlock;
			padding: (BlInsets
					top: 0
					left: 8
					bottom: 6
					right: 8);
			border: (BlBorder paint: Color veryLightGray width: 1)
]

{ #category : 'initialization' }
GtLWorkSessionRequestElement >> initializeConversation [
	"The conversation comes first in the form: a new one, or one to continue that the Spotter of the conversations the agent can continue finds (GtLAgentConversationStore>>#gtSearchByTitleFor: and the other searches there), the latest first, by title, id or recorded folder, or by a pasted id; the line under it names the store it searches (GtLAgentConversationStore>>#searchCaption). Clear goes back to a new conversation."

	conversationCaption := self newCaption: 'Conversation'.
	conversationLabel := (self newWrappedText: '')
			id: #conversationText;
			yourself.
	conversationSearchButton := self newConversationSearchButton.
	clearConversationButton := self newClearConversationButton.
	conversationSearchNote := (self newWrappedText: '')
			id: #conversationSearchFolder;
			visibility: BlVisibility gone;
			yourself.
	keepTranscriptsCheckbox := BrCheckbox new
			aptitude: BrGlamorousCheckboxAptitude;
			id: #keepOtherTranscripts;
			whenCheckedDo: [ self keepTranscriptsChanged: true ];
			whenUncheckedDo: [ self keepTranscriptsChanged: false ].
	keepTranscriptsRow := BrHorizontalPane new
			hMatchParent;
			vFitContent;
			alignCenterLeft;
			cellSpacing: 6;
			addChildren: {keepTranscriptsCheckbox.
					BrLabel new
						aptitude: (BrGlamorousLabelAptitude new fontSize: 12);
						text: 'Keep the other transcripts (the ACP tab may then replay an older one)'}.
	conversationBlock := (self
			newPaneWith: {conversationCaption.
					BrHorizontalPane new
						hMatchParent;
						vFitContent;
						alignCenterLeft;
						cellSpacing: 6;
						addChildren: {conversationLabel.
								conversationSearchButton.
								clearConversationButton}.
					conversationSearchNote.
					keepTranscriptsRow})
			id: #conversationBlock;
			padding: (BlInsets
					top: 0
					left: 8
					bottom: 6
					right: 8);
			border: (BlBorder paint: Color veryLightGray width: 1)
]

{ #category : 'initialization' }
GtLWorkSessionRequestElement >> initializeImageSource [
	"The value the chosen image source needs sits in a box right under the choices and names the choice, apart from what every image takes."

	imageChoices := (self
			newChoices: GtLImageSource formChoices
			onSelect: [ :aChoice | self chooseImage: aChoice ])
			layout: BlFlowLayout horizontal;
			hMatchParent;
			vFitContent;
			yourself.
	imageCaption := (self newWrappedText: '')
			aptitude: (BrGlamorousRegularEditorAptitude new
					bold;
					fontSize: 12);
			id: #imageCaption.
	imageEditor := self
			newEditor: #imageValue
			onChange: [ :aString | self imageTextChanged: aString ].
	codeSyncChoices := GtLFormChoices
			toggleGroupOf: (GtLFormChoices choicesUnder: GtLCodeSync)
			id: #'code-sync'
			onSelect: [ :aChoice | 
				suppressed
					ifFalse: [ request useCodeSyncChoice: aChoice.
						self refresh ] ].
	codeSyncCaption := (self newWrappedText: '')
			id: #codeSyncCaption;
			yourself.
	imageSourcePane := (self
			newPaneWith: {imageCaption.
					imageEditor})
			id: #imageSourcePane;
			padding: (BlInsets
					top: 2
					left: 10
					bottom: 8
					right: 6);
			border: (BlBorder paint: Color veryLightGray width: 1)
]

{ #category : 'initialization' }
GtLWorkSessionRequestElement >> initializeInstructions [
	instructionsPageEditor := self
			newEditor: #instructionsPage
			onChange: [ :aString | request useInstructionsPage: aString ].
	instructionsStatus := BrEditor new
			aptitude: (BrGlamorousRegularEditorAptitude new fontSize: 12);
			beReadOnlyWithoutSelection;
			hMatchParent;
			vFitContent;
			id: #instructionsStatus;
			text: ''.
	openPageButton := BrButton new
			aptitude: BrGlamorousButtonWithIconAndLabelAptitude new;
			icon: BrGlamorousVectorIcons inspect;
			label: 'Open page';
			id: #openInstructionsPage;
			action: [ self openInstructionsPage ].
	createPageButton := BrButton new
			aptitude: BrGlamorousButtonWithIconAndLabelAptitude new;
			icon: BrGlamorousVectorIcons add;
			label: 'Create page';
			id: #createInstructionsPage;
			action: [ self createInstructionsPage ].
	instructionsEditor := (self
			newEditor: #instructions
			onChange: [ :aString | request instructions: aString ])
			vFitContentLimited;
			constraintsDo: [ :c | c maxHeight: 220 ].
	instructionsTextPane := self
			newPaneWith: {self newCaption: 'Text' hint: 'used while there is no page; Create page starts the page from it'.
					instructionsEditor}.
	instructionsFileCaption := self newCaption: ''.
	instructionsPreview := BrEditor new
			aptitude: BrGlamorousRegularEditorAptitude new;
			beReadOnlyWithSelection;
			background: (Color gray alpha: 0.06);
			padding: (BlInsets all: 6);
			hMatchParent;
			vFitContentLimited;
			constraintsDo: [ :c | c maxHeight: 220 ];
			id: #instructionsFile;
			text: ''

]

{ #category : 'initialization' }
GtLWorkSessionRequestElement >> initializeSections [
	self
		newSection: #image
		title: 'Image'
		with: {imageChoices.
				imageSourcePane.
				self newCodeSyncCaption.
				codeSyncChoices.
				codeSyncCaption.
				self newCaption: 'How the image runs (for every image source)'.
				self newCaption: 'Window'.
				windowChoices.
				windowCaption.
				self newCaption: 'When the image stops'.
				self saveChoices.
				controlPortPane}.
	self
		newSection: #agentFolder
		title: 'Agent folder'
		with: {agentPane}.
	self
		newSection: #mcp
		title: 'MCP servers'
		with: {self mcpField}.
	self
		newSection: #instructions
		title: 'Instructions'
		with: {self newCaption: 'Lepiter page' hint: 'empty: the text below'.
				instructionsPageEditor.
				BrHorizontalPane new
					hMatchParent;
					vFitContent;
					alignCenterLeft;
					cellSpacing: 6;
					addChildren: {instructionsStatus.
							openPageButton.
							createPageButton}.
				instructionsTextPane.
				instructionsFileCaption.
				instructionsPreview}.
	self
		newSection: #start
		title: 'At start'
		with: {self sendChangesField}.
	self
		newSection: #folder
		title: 'Folder name'
		with: {folderNameCaption.
				folderNameEditor}
]

{ #category : 'actions' }
GtLWorkSessionRequestElement >> inspectPlan [
	"Opens the operation shown in the preview, not submitted; the form previews again, so its own Create never submits the operation the plan may run."

	| aPlan |
	aPlan := GtLWorkSessionCreatePlan request: request operation: previewed.
	self validate.
	self phlow spawnObject: aPlan.
	self fireEvent: BrDropdownHideWish new.
	^ aPlan
]

{ #category : 'accessing' }
GtLWorkSessionRequestElement >> instructionsStatusString [
	^ instructionsStatus text asString

]

{ #category : 'accessing' }
GtLWorkSessionRequestElement >> instructionsStatusText [
	| aPage theMissing aText |
	aPage := request instructionsPage.
	aPage ifNil: [ ^ 'No page: the instructions are the text below.' asRopedText foreground: Color gray ].
	aPage exists
		ifFalse: [ ^ ('No page named so yet: Create page makes it from the text below, in '
				, aPage primaryDatabaseName , '.') asRopedText foreground: Color gray ].
	aText := ('In ' , aPage databaseName) asRopedText foreground: Color gray.
	theMissing := self linkedPageTitles
			reject: [ :each | (aPage linkedPageNamed: each) notNil ].
	self linkedPageTitles
		ifNotEmpty: [ :theTitles | aText append: ((' · links ' , theTitles size printString , ' pages') asRopedText foreground: Color gray) ].
	theMissing
		ifNotEmpty: [ aText
				append: ((' · not found: ' , (', ' join: theMissing)) asRopedText foreground: Color red) ].
	^ aText

]

{ #category : 'accessing' }
GtLWorkSessionRequestElement >> instructionsSummary [
	| aPage theTitles |
	aPage := request instructionsPage.
	aPage
		ifNil: [ ^ request instructions
				ifEmpty: [ 'none' ]
				ifNotEmpty: [ :aText | 'text, ' , aText lines size printString , ' lines' ] ].
	theTitles := self linkedPageTitles.
	^ 'page ' , aPage title
		, (aPage exists ifTrue: [ '' ] ifFalse: [ ' (not created yet: the text is used)' ])
		, (theTitles
				ifEmpty: [ '' ]
				ifNotEmpty: [ ' · links ' , theTitles size printString , ' pages' ])

]

{ #category : 'accessing' }
GtLWorkSessionRequestElement >> isAgentPaneVisible [
	^ agentPane isVisible
]

{ #category : 'accessing' }
GtLWorkSessionRequestElement >> isClearConversationShown [
	^ self isShown: clearConversationButton
]

{ #category : 'accessing' }
GtLWorkSessionRequestElement >> isCreateEnabled [
	^ createButton isEnabled
]

{ #category : 'accessing' }
GtLWorkSessionRequestElement >> isImageFieldVisible [
	^ imageEditor isVisible
]

{ #category : 'pinning' }
GtLWorkSessionRequestElement >> isPinned [
	^ isPinned
]

{ #category : 'accessing' }
GtLWorkSessionRequestElement >> isSectionExpanded: anId [
	^ (sections at: anId) isExpanded
]

{ #category : 'accessing' }
GtLWorkSessionRequestElement >> isShown: anElement [
	"Neither anElement nor any of its parents up to me is gone."

	| anAncestor |
	anAncestor := anElement.
	[ anAncestor notNil and: [ anAncestor ~~ self ] ]
		whileTrue: [ anAncestor visibility isGone ifTrue: [ ^ false ].
			anAncestor := anAncestor parent ].
	^ anAncestor == self
]

{ #category : 'actions' }
GtLWorkSessionRequestElement >> keepTranscriptsChanged: aBoolean [
	suppressed ifTrue: [ ^ self ].
	request keepsOriginalTranscript: aBoolean.
	self validate
]

{ #category : 'private' }
GtLWorkSessionRequestElement >> labelOf: aChoice in: theChoices [
	^ (theChoices detect: [ :each | each key = aChoice ] ifNone: [ ^ aChoice asString ]) value

]

{ #category : 'accessing' }
GtLWorkSessionRequestElement >> linkedPageTitles [
	^ request instructionsPart
		ifNil: [ #() ]
		ifNotNil: [ :aPart | (aPart resolvedIn: request workbench lepiterDatabase) linkedPageTitles ]

]

{ #category : 'accessing' }
GtLWorkSessionRequestElement >> mcpField [
	^ mcpField
		ifNil: [ mcpField := GtLMcpServersFieldElement
					onRebuild: [ self refresh ]
					onEdit: [ self validate ] ]
]

{ #category : 'accessing' }
GtLWorkSessionRequestElement >> mcpSummary [
	"The servers the agents get: those of the image by name, the others with their kind; then how Claude Code gets them, unless strictly from the run's file."

	| aText |
	aText := request mcpServers
			ifEmpty: [ 'no MCP server' ]
			ifNotEmpty: [ :theServers | 
				', '
					join: (theServers
							collect: [ :each | 
								each isServedByTheSessionImage
									ifTrue: [ each name ]
									ifFalse: [ each summaryText ] ]) ].
	request mcpDelivery
		ifNotNil: [ :aDelivery | 
			aDelivery isDefault
				ifFalse: [ aText := aText , ' · ' , request mcpDeliveryLabel ] ].
	^ aText
]

{ #category : 'initialization' }
GtLWorkSessionRequestElement >> newCaption: aString [
	^ (self
		newLabel: (BrGlamorousLabelAptitude new
				bold;
				fontSize: 12))
		text: aString;
		margin: (BlInsets top: 6)
]

{ #category : 'instance creation' }
GtLWorkSessionRequestElement >> newCaption: aString hint: aHint [
	^ self newHintCaption text: (self class captionText: aString hint: aHint)
]

{ #category : 'initialization' }
GtLWorkSessionRequestElement >> newChoices: theChoices onSelect: aBlock [
	^ BrToggleGroup new
		aptitude: BrGlamorousToggleGroupAptitude new;
		layout: BlFlowLayout horizontal;
		hMatchParent;
		vFitContent;
		margin: (BlInsets bottom: 4);
		addToggles: (theChoices
				collect: [ :aChoice | 
					BrToggle new
						aptitude: BrGlamorousToggleWithLabelAptitude new;
						label: aChoice value;
						id: aChoice key;
						when: BrToggleActivatedEvent
							do: [ :anEvent | 
								suppressed
									ifFalse: [ aBlock value: aChoice key.
										self refresh ] ] ])
]

{ #category : 'initialization' }
GtLWorkSessionRequestElement >> newClearConversationButton [
	^ BrButton new
		aptitude: BrGlamorousButtonWithLabelAptitude new;
		label: 'Clear';
		id: #clearConversation;
		action: [ self clearConversation ]
]

{ #category : 'initialization' }
GtLWorkSessionRequestElement >> newCodeSyncCaption [
	"Its tooltip says what the code version in the texts below is."

	^ (self newCaption: 'Workbench code in the image')
		id: #codeSyncTitle;
		addAptitude: (BrGlamorousWithExplicitTooltipAptitude
				content: [ (self newWrappedText: GtLSessionImageCode codeVersionExplanation)
						hExact: 420;
						padding: (BlInsets all: 6) ]);
		yourself
]

{ #category : 'initialization' }
GtLWorkSessionRequestElement >> newConversationSearchButton [
	"The Spotter over the conversations the request's agent can continue, read again when it opens. Acting on one continues it. Its tooltip names the store it searches, which changes with the request."

	^ (GtSpotterDropdownButtonStencil new
		valuable: [ request continuableConversations
				ifNotNil: [ :theConversations | 
					theConversations refresh.
					theConversations ] ];
		icon: BrGlamorousVectorIcons search;
		label: 'Continue a conversation…';
		id: #continueConversationSearch;
		extent: [ 720 @ 420 ];
		objectActOn: [ :anActOnEvent :aConversation :aButton | 
			self chooseConversationFrom: aConversation in: aButton.
			anActOnEvent beActed ];
		create)
		addAptitude: (BrGlamorousWithExplicitTooltipAptitude
				content: [ (self newWrappedText: self conversationSearchTooltip)
						hExact: 420;
						padding: (BlInsets all: 6) ]);
		yourself
]

{ #category : 'initialization' }
GtLWorkSessionRequestElement >> newEditor: anId onChange: aBlock [
	| anEditor |
	anEditor := BrEditor new
			aptitude: BrGlamorousRegularEditorAptitude new;
			border: (BlBorder paint: Color lightGray width: 1);
			padding: (BlInsets all: 4);
			hMatchParent;
			vFitContent;
			id: anId;
			text: ''.
	anEditor editor
		when: BrTextEditorModifiedEvent
		do: [ :anEvent | 
			suppressed
				ifFalse: [ aBlock value: anEditor text asString trimBoth.
					self validate ] ].
	^ anEditor
]

{ #category : 'instance creation' }
GtLWorkSessionRequestElement >> newHintCaption [
	"A caption whose text gives the bold and the grey parts itself (captionText:hint:)."

	^ (self newLabel: (BrGlamorousLabelAptitude new fontSize: 12))
		margin: (BlInsets top: 6)
]

{ #category : 'instance creation' }
GtLWorkSessionRequestElement >> newInspectPlanButton [
	^ BrButton new
		aptitude: BrGlamorousButtonWithIconAndLabelAptitude new;
		icon: BrGlamorousVectorIcons inspect;
		label: 'Inspect plan';
		id: #'inspect-create-plan';
		margin: (BlInsets right: 4);
		action: [ self inspectPlan ]
]

{ #category : 'initialization' }
GtLWorkSessionRequestElement >> newLabel: anAptitude [
	^ BrLabel new
		aptitude: anAptitude;
		hMatchParent;
		text: ''
]

{ #category : 'initialization' }
GtLWorkSessionRequestElement >> newPaneWith: theElements [
	^ BrVerticalPane new
		hMatchParent;
		vFitContent;
		cellSpacing: 4;
		addChildren: theElements
]

{ #category : 'instance creation' }
GtLWorkSessionRequestElement >> newProfileColumn [
	"The profiles, each with what it is for; choosing one fills the settings."

	profileItems removeAll.
	request workbench profiles
		withIndexDo: [ :aProfile :anIndex | profileItems at: aProfile put: (self newProfileItem: aProfile at: anIndex) ].
	^ BrVerticalPane new
		hExact: 250;
		vFitContent;
		cellSpacing: 2;
		addChild: ((self newCaption: 'Profile') margin: (BlInsets top: 4 bottom: 4));
		addChildren: profileItems values

]

{ #category : 'instance creation' }
GtLWorkSessionRequestElement >> newProfileItem: aProfile at: anIndex [
	^ BrVerticalPane new
		id: ('profile-' , anIndex printString) asSymbol;
		hMatchParent;
		vFitContent;
		padding: (BlInsets all: 6);
		cellSpacing: 2;
		geometry: (BlRoundedRectangleGeometry cornerRadius: 4);
		addChildren: {(self newLabel: (BrGlamorousLabelAptitude new fontSize: 13))
					text: aProfile name.
				BrEditor new
					aptitude: BrGlamorousRegularEditorAptitude new;
					beReadOnlyWithoutSelection;
					preventMeAndChildrenMouseEvents;
					hMatchParent;
					vFitContent;
					text: (aProfile description asRopedText
							fontSize: 11;
							foreground: Color gray).
				((self newWrappedText: '')
					id: #'profile-changes';
					preventMeAndChildrenMouseEvents;
					visibility: BlVisibility gone)};
		when: BlClickEvent
			do: [ :anEvent | 
				anEvent consumed: true.
				self chooseProfile: aProfile ];
		yourself

]

{ #category : 'instance creation' }
GtLWorkSessionRequestElement >> newSection: anId title: aString with: theElements [
	"A section in the method coder's expander: its header names it and sums up its settings and stays when it expands; a click on the header, or on the bar at its left, shows or hides its fields."

	| aSummary aHeader aContent aSection |
	aSummary := (self newWrappedText: '')
			id: ('summary-' , anId) asSymbol;
			preventMeAndChildrenMouseEvents.
	aHeader := BrHorizontalPane new
			id: ('section-header-' , anId) asSymbol;
			hMatchParent;
			vFitContent;
			alignCenterLeft;
			padding: (BlInsets top: 4 bottom: 4);
			addChildren: {(self
						newLabel: (BrGlamorousLabelAptitude new
								bold;
								fontSize: 13))
						hExact: 96;
						text: aString.
					aSummary}.
	aHeader
		when: BlClickEvent
		do: [ :anEvent | 
			anEvent consumed: true.
			self toggleSection: anId ].
	aContent := (self newPaneWith: theElements)
			id: ('section-content-' , anId) asSymbol;
			padding: (BlInsets
					top: 0
					left: 0
					bottom: 8
					right: 0).
	aSection := BrExpander new
			id: ('section-' , anId) asSymbol;
			aptitude: GtCoderExpanderAptitude new doNotReplaceHeader;
			hMatchParent;
			vFitContent;
			margin: (BlInsets top: 4);
			header: [ aHeader ];
			content: [ aContent ];
			collapse.
	summaries at: anId put: aSummary.
	sections at: anId put: aSection.
	^ aSection
]

{ #category : 'instance creation' }
GtLWorkSessionRequestElement >> newWrappedText: aString [
	"A read-only text that wraps, for lines that may be longer than the form is wide."

	^ BrEditor new
		aptitude: (BrGlamorousRegularEditorAptitude new
				fontSize: 12;
				foreground: Color gray);
		beReadOnlyWithoutSelection;
		hMatchParent;
		vFitContent;
		text: aString

]

{ #category : 'accessing' }
GtLWorkSessionRequestElement >> noteTexts [
	^ (notesPane children collect: [ :each | each text asString ]) asArray
]

{ #category : 'private' }
GtLWorkSessionRequestElement >> offerAFreshDraft [
	"A pinned form stays for the next work session: a form on a fresh draft replaces me, since my fields belong to my request."

	self parent
		replaceChild: self
		with: ((self class new request: request workbench newSessionDraft)
				bePinned;
				yourself)
]

{ #category : 'initialization' }
GtLWorkSessionRequestElement >> offerTheWorkbenchsChoices [
	self
		offerTheWorkbenchsChoicesUnder: GtLAgentLaunchMode
			in: runModeChoices
			prefix: 'run-mode-';
		offerTheWorkbenchsChoicesUnder: GtLImageSource
			in: imageChoices
			prefix: '';
		offerTheWorkbenchsChoicesUnder: GtLAgentConfigurationSource
			in: configurationSourceChoices
			prefix: 'configuration-source-';
		offerTheWorkbenchsChoicesUnder: GtLCodeSync
			in: codeSyncChoices
			prefix: 'code-sync-'
]

{ #category : 'initialization' }
GtLWorkSessionRequestElement >> offerTheWorkbenchsChoicesUnder: aClass in: aToggleGroup prefix: aString [
	"The toggles are built before the request is known, one per registered class; those the request's workbench does not offer (GtLWorkbench>>formChoicesUnder:) are hidden."

	| theOffered |
	theOffered := (request workbench formChoicesUnder: aClass)
			collect: [ :each | (aString , each key asString) asSymbol ]
			as: Set.
	(aToggleGroup query // BrToggle) all
		do: [ :each | 
			each
				visibility: ((theOffered includes: each id asSymbol)
						ifTrue: [ BlVisibility visible ]
						ifFalse: [ BlVisibility gone ]) ]
]

{ #category : 'actions' }
GtLWorkSessionRequestElement >> openConversationSearch [
	"Before I am in a space, as when a dropdown opens on the form, the Spotter waits until I am."

	| anOpen |
	anOpen := [ conversationSearchButton dispatchEvent: BrDropdownShowWish new ].
	conversationSearchButton isAttachedToSceneGraph
		ifTrue: [ anOpen value ]
		ifFalse: [ conversationSearchButton enqueueTask: (BlTaskAction new action: anOpen) ]
]

{ #category : 'actions' }
GtLWorkSessionRequestElement >> openInstructionsPage [
	"The form's request stays the workbench's draft, so the form opens again as it was."

	| aPage |
	aPage := request instructionsPage page.
	self phlow spawnObject: aPage.
	self fireEvent: BrDropdownHideWish new.
	^ aPage

]

{ #category : 'accessing' }
GtLWorkSessionRequestElement >> planSummaryString [
	^ planLabel text asString

]

{ #category : 'accessing' }
GtLWorkSessionRequestElement >> planSummaryText [
	"The plan in one line; Inspect plan shows each step and its intent."

	| theSteps |
	theSteps := previewed steps.
	theSteps ifEmpty: [ ^ previewed summary ].
	^ 'Create runs ' , theSteps size printString , ' steps, from ' , theSteps first label
		, ' to ' , theSteps last label , '; Inspect plan shows each one.'

]

{ #category : 'accessing' }
GtLWorkSessionRequestElement >> previewed [
	^ previewed
]

{ #category : 'accessing' }
GtLWorkSessionRequestElement >> problemTexts [
	^ (problemsPane children collect: [ :each | each text asString ]) asArray
]

{ #category : 'updating' }
GtLWorkSessionRequestElement >> refresh [
	suppressed := true.
	[ self refreshFields ] ensure: [ suppressed := false ].
	self validate
]

{ #category : 'updating' }
GtLWorkSessionRequestElement >> refreshAgentBlock [
	"A form an earlier version of this code made has no agent block: its Agent section stays as it was until the form is opened again."

	agentBlock ifNil: [ ^ self ].
	GtLFormChoices select: request agentKindChoice in: agentKindChoices.
	GtLFormChoices select: request runModeChoice in: runModeChoices.
	(agentBlock query // #'run-mode-row') anyOne
		visibility: (self visibleIf: request hasAgent).
	(runModeChoices query // BrToggle) all
		do: [ :each | 
			| isRunnable |
			isRunnable := (self runModeRefusalOf: (self runModeOfToggle: each)) isNil.
			each
				enabled: isRunnable;
				opacity: (isRunnable ifTrue: [ 1 ] ifFalse: [ 0.4 ]) ]
]

{ #category : 'updating' }
GtLWorkSessionRequestElement >> refreshAgentSections [
	"The agent kind's own sections (GtLAgentKind>>#formSectionsFor:), built again when the agent changes; their fields refresh from the request."

	| aKindClass |
	agentSectionsPane ifNil: [ ^ self ].
	aKindClass := request agentKind ifNotNil: [ :aKind | aKind class ].
	aKindClass == shownAgentKindClass
		ifFalse: [ self showSectionsOf: request agentKind.
			shownAgentKindClass := aKindClass ].
	(agentFormSections collect: [ :each | each field ]) asIdentitySet
		do: [ :each | each refreshFor: request ]
]

{ #category : 'updating' }
GtLWorkSessionRequestElement >> refreshConversation [
	keepTranscriptsCheckbox checked: request keepsOriginalTranscript
]

{ #category : 'updating' }
GtLWorkSessionRequestElement >> refreshFields [
	| aSource aFolderPolicy |
	self showProfile: request profile.
	titleEditor text: (request title ifNil: [ '' ]).
	folderNameCaption
		text: (self class
				captionText: 'Folder name'
				hint: 'empty: ' , request profile namingPolicy label).
	folderNameEditor text: (request folderName ifNil: [ '' ]).
	promptEditor text: (request prompt ifNil: [ '' ]).
	aSource := request draftSpec imageSource.
	self select: aSource formChoice in: imageChoices.
	(self toggle: #profile in: imageChoices)
		visibility: (self visibleIf: request profile template imageSource formChoice = #profile).
	imageCaption
		text: (aSource formChoice = #profile
				ifTrue: [ 'The profile''s image: ' , aSource printString ]
				ifFalse: [ (self labelOf: aSource formChoice in: GtLImageSource formChoices) , ': '
						, aSource formCaption ]).
	imageEditor visibility: (self visibleIf: aSource formChoice ~= #profile).
	imageEditor text asString = aSource formText
		ifFalse: [ imageEditor text: aSource formText ].
	GtLFormChoices select: request codeSync formChoice in: codeSyncChoices.
	codeSyncCaption text: request codeSyncOutcome.
	self select: request windowChoice key in: windowChoices.
	windowCaption text: request windowChoice caption.
	self
		select: (request savesOnStop ifTrue: [ #saveOnStop ] ifFalse: [ #quitWithoutSaving ])
		in: self saveChoices.
	controlPortPane
		visibility: (self visibleIf: (request draftSpec serviceNamed: 'control') notNil).
	controlPortCaption
		text: (self class
				captionText: 'Control port'
				hint: 'empty: from ' , (request workbench settings portRangeTextOfKind: #control)).
	controlPortEditor
		text: ((request explicitPortForService: 'control')
				ifNil: [ '' ]
				ifNotNil: [ :aPort | aPort printString ]).
	self mcpField refreshFor: request.
	self refreshAgentBlock.
	self refreshAgentSections.
	agentPane visibility: (self visibleIf: request hasAgent).
	self refreshConversation.
	(sections at: #agentFolder ifAbsent: [ nil ])
		ifNotNil: [ :aSection | aSection visibility: (self visibleIf: request hasAgent) ].
	(sections at: #instructions) visibility: (self visibleIf: request hasAgent).
	aFolderPolicy := request draftSpec agentFolderPolicy
			ifNil: [ GtLNewAgentFolderPolicy new ].
	self select: aFolderPolicy formChoice in: folderChoices.
	GtLFormChoices
		select: request agentConfigurationSource formChoice
		in: configurationSourceChoices.
	folderEditor
		text: aFolderPolicy formText;
		visibility: (self visibleIf: aFolderPolicy formChoice = #existingFolder).
	instructionsPageEditor text: (request instructionsPageTitle ifNil: [ '' ]).
	instructionsEditor text: request instructions.
	self configurationPartsField refreshFor: request.
	self sendChangesField refreshFor: request
]

{ #category : 'accessing' }
GtLWorkSessionRequestElement >> request [
	^ request
]

{ #category : 'accessing' }
GtLWorkSessionRequestElement >> request: aRequest [
	request := aRequest.
	self initializeAgentBlock.
	self offerTheWorkbenchsChoices.
	self removeChildren.
	self
		addChildren: {BrHorizontalPane new
					hMatchParent;
					vFitContent;
					alignCenterLeft;
					addChildren: {BrLabel new
								aptitude: (BrGlamorousLabelAptitude new
										bold;
										fontSize: 16);
								hMatchParent;
								text: 'New session'.
							self newInspectPlanButton.
							createButton}.
				problemsPane.
				notesPane.
				BrHorizontalPane new
					hMatchParent;
					vFitContent;
					cellSpacing: 16;
					addChildren: {self newProfileColumn.
							(self
								newPaneWith: {agentBlock.
										conversationBlock.
										self newCaption: 'Title'.
										titleEditor.
										self
											newCaption: 'First prompt' hint: 'empty: the agent starts without a prompt'.
										promptEditor} , self sectionElements , {planLabel})
								margin: (BlInsets top: 4)}}.
	self refresh
]

{ #category : 'private' }
GtLWorkSessionRequestElement >> runModeOfToggle: aToggle [
	^ (aToggle id asSymbol allButFirst: 'run-mode-' size) asSymbol
]

{ #category : 'accessing' }
GtLWorkSessionRequestElement >> runModeRefusalOf: aChoice [
	"Why the request's agent cannot run in the run mode of aChoice, or nil."

	^ request agentKind
		ifNotNil: [ :aKind | (GtLAgentLaunchMode formChoiceClassAt: aChoice) new refusalToRun: aKind ]
]

{ #category : 'accessing' }
GtLWorkSessionRequestElement >> runModeTooltipOf: aChoice [
	^ (self runModeRefusalOf: aChoice)
		ifNil: [ (request agentKind ifNil: [ 'The agent' ] ifNotNil: [ :aKind | aKind label ])
				, ' runs in ' , (self labelOf: aChoice in: GtLAgentLaunchMode formChoices) ]
]

{ #category : 'accessing' }
GtLWorkSessionRequestElement >> saveChoice [
	^ self activatedChoiceIn: self saveChoices
]

{ #category : 'accessing' }
GtLWorkSessionRequestElement >> saveChoices [
	^ saveChoices
		ifNil: [ saveChoices := self
					newChoices: {#saveOnStop -> 'Save the image when it stops'.
							#quitWithoutSaving -> 'Quit without saving'}
					onSelect: [ :aChoice | request saveOnStop: aChoice = #saveOnStop ] ]
]

{ #category : 'private' }
GtLWorkSessionRequestElement >> sectionElements [
	"The Image section, the sections of the agent's own settings (refreshAgentSections), then the others."

	^ {sections at: #image.
		agentSectionsPane}
		, (sections values reject: [ :each | each == (sections at: #image) ])
]

{ #category : 'accessing' }
GtLWorkSessionRequestElement >> sectionSummaries [
	^ Dictionary new
		at: #image put: [ self imageSummary ];
		at: #agentFolder put: [ self agentFolderSummary ];
		at: #mcp put: [ self mcpSummary ];
		at: #instructions put: [ self instructionsSummary ];
		at: #start put: [ self startSummary ];
		at: #folder put: [ self folderSummary ];
		yourself
]

{ #category : 'updating' }
GtLWorkSessionRequestElement >> select: aChoice in: aToggleGroup [
	(aToggleGroup query // BrToggle) all
		do: [ :each | each activated: each id asSymbol = aChoice ]
]

{ #category : 'accessing' }
GtLWorkSessionRequestElement >> sendChangesField [
	^ sendChangesField
		ifNil: [ sendChangesField := GtLSendChangesFieldElement onChange: [ self refresh ] ]
]

{ #category : 'private' }
GtLWorkSessionRequestElement >> showProfile: aProfile [
	| aText |
	shownProfile := aProfile.
	aText := request profileChangesText.
	profileItems
		keysAndValuesDo: [ :eachProfile :anItem | 
			(anItem query // #'profile-changes') anyOne
				text: ((eachProfile == aProfile ifTrue: [ aText ] ifFalse: [ '' ]) asRopedText
						fontSize: 11;
						foreground: (Color fromHexString: '92400E'));
				visibility: (self visibleIf: (eachProfile == aProfile and: [ aText notEmpty ])).
			anItem
				background: (eachProfile == aProfile
						ifTrue: [ BrGlamorousColors primaryBorderColor alpha: 0.18 ]
						ifFalse: [ Color transparent ]) ]

]

{ #category : 'private' }
GtLWorkSessionRequestElement >> showSection: anId expanded: aBoolean [
	aBoolean
		ifTrue: [ (sections at: anId) expand ]
		ifFalse: [ (sections at: anId) collapse ]
]

{ #category : 'private' }
GtLWorkSessionRequestElement >> showSectionsOf: anAgentKindOrNil [
	"A new section is open where the section it replaces, at the same place, was open."

	| theOpen |
	theOpen := (agentFormSections ifNil: [ #() ])
			collect: [ :each | self isSectionExpanded: each id ].
	(agentFormSections ifNil: [ #() ])
		do: [ :each | 
			sections removeKey: each id.
			summaries removeKey: each id ].
	agentSectionsPane removeChildren.
	agentFormSections := anAgentKindOrNil
			ifNil: [ #() ]
			ifNotNil: [ :aKind | aKind formSectionsFor: self ].
	agentFormSections
		withIndexDo: [ :each :anIndex | 
			agentSectionsPane
				addChild: (self
						newSection: each id
						title: each title
						with: {each content}).
			(anIndex <= theOpen size and: [ theOpen at: anIndex ])
				ifTrue: [ self expandSection: each id ] ]
]

{ #category : 'accessing' }
GtLWorkSessionRequestElement >> startSummary [
	| aTransfer |
	aTransfer := request draftSpec codeTransfer ifNil: [ GtLNothingAtStartCodeTransfer new ].
	aTransfer formChoice = #all ifTrue: [ ^ 'sends all Epicea changes' ].
	aTransfer formChoice = #afterCheckpoint
		ifTrue: [ ^ 'sends the changes after checkpoint ' , aTransfer formText ].
	^ 'sends no changes'

]

{ #category : 'accessing' }
GtLWorkSessionRequestElement >> summaryOf: aSectionId [
	^ (summaries at: aSectionId) text asString

]

{ #category : 'accessing' }
GtLWorkSessionRequestElement >> summaryTextOf: aSectionId [
	"The line of a section of the agent's own settings comes from its kind, while the form shows that kind's sections."

	(self agentFormSectionIds includes: aSectionId)
		ifTrue: [ ^ (request agentKind notNil
				and: [ request agentKind class == shownAgentKindClass ])
				ifTrue: [ (agentFormSections detect: [ :each | each id = aSectionId ])
						summaryIn: request ] ].
	^ (self sectionSummaries at: aSectionId ifAbsent: [ ^ nil ]) value
]

{ #category : 'accessing' }
GtLWorkSessionRequestElement >> toggle: aChoice in: aToggleGroup [
	^ (aToggleGroup query // BrToggle) all
		detect: [ :each | each id asSymbol = aChoice ]
]

{ #category : 'actions' }
GtLWorkSessionRequestElement >> toggleSection: anId [
	self showSection: anId expanded: (self isSectionExpanded: anId) not

]

{ #category : 'updating' }
GtLWorkSessionRequestElement >> updateConversation [
	"Everything of the Conversation block that follows the request's conversation, after every change of it (validate runs after each): whether it shows, its line, Clear while the request continues one, the store the search reads, which follows the Claude folder, and Keep the other transcripts where the conversation offers it. A form an earlier version of this code made has no Spotter button: its conversation part stays as it was until the form is opened again."

	| theConversations |
	(conversationBlock isNil or: [ conversationSearchButton isNil ])
		ifTrue: [ ^ self ].
	theConversations := request continuableConversations.
	conversationBlock
		visibility: (self
				visibleIf: (theConversations notNil or: [ request isContinuingAConversation ])).
	conversationSearchButton visibility: (self visibleIf: theConversations notNil).
	conversationSearchNote
		ifNotNil: [ :aNote | 
			| aCaption |
			aCaption := theConversations ifNotNil: [ theConversations searchCaption ].
			aNote text: (aCaption ifNil: [ '' ]).
			aNote visibility: (self visibleIf: aCaption notNil) ].
	clearConversationButton
		visibility: (self visibleIf: request isContinuingAConversation).
	keepTranscriptsRow
		visibility: (self
				visibleIf: (request conversationToContinue
						ifNil: [ false ]
						ifNotNil: [ :aConversation | aConversation offersToKeepOtherTranscriptsIn: request ])).
	conversationLabel text: self conversationLine
]

{ #category : 'private' }
GtLWorkSessionRequestElement >> updateInstructions [
	| aPage aFileText |
	aPage := request instructionsPage.
	instructionsStatus text: self instructionsStatusText.
	openPageButton visibility: (self visibleIf: (aPage notNil and: [ aPage exists ])).
	createPageButton visibility: (self visibleIf: (aPage notNil and: [ aPage exists not ])).
	instructionsTextPane visibility: (self visibleIf: (aPage isNil or: [ aPage exists not ])).
	instructionsFileCaption
		text: (request draftSpec agentKind
				ifNil: [ 'Instructions file' ]
				ifNotNil: [ :aKind | aKind instructionsFileName , ', as Create writes it' ]).
	aFileText := request instructionsFileText.
	instructionsPreview text asString = aFileText
		ifFalse: [ instructionsPreview text: aFileText ]

]

{ #category : 'private' }
GtLWorkSessionRequestElement >> updateSummaries [
	"A form an earlier version of this code made may have sections this version does not sum up: they keep their line."

	summaries
		keysAndValuesDo: [ :anId :aSummary | (self summaryTextOf: anId) ifNotNil: [ :aText | aSummary text: aText ] ]
]

{ #category : 'updating' }
GtLWorkSessionRequestElement >> validate [
	"Every change validates: the preview is rebuilt, and Create submits the operation shown last. Notes tell without refusing Create."

	| theProblems |
	theProblems := request validate.
	problemsPane
		removeChildren;
		addChildren: (theProblems
				collect: [ :each | 
					(self newWrappedText: each printString)
						aptitude: (BrGlamorousRegularEditorAptitude new
								fontSize: 12;
								foreground: Color red);
						id: #'request-problem' ]).
	notesPane
		removeChildren;
		addChildren: (request notes
				collect: [ :each | (self newWrappedText: 'Note: ' , each) id: #'request-note' ]).
	previewed := request preview.
	planLabel text: self planSummaryText.
	self updateInstructions.
	self updateConversation.
	self updateSummaries.
	createButton enabled: theProblems isEmpty
]

{ #category : 'updating' }
GtLWorkSessionRequestElement >> visibleIf: aBoolean [
	^ aBoolean ifTrue: [ BlVisibility visible ] ifFalse: [ BlVisibility gone ]
]

{ #category : 'accessing' }
GtLWorkSessionRequestElement >> windowCaptionText [
	^ windowCaption text asString
]

{ #category : 'accessing' }
GtLWorkSessionRequestElement >> windowChoice [
	^ self activatedChoiceIn: windowChoices
]
