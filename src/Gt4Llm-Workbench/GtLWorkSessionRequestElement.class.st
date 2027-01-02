"
I am the New session form of the workbench: I edit a work session request ({{gtClass:GtLWorkSessionRequest}}) and create the work session it describes.

The profiles are on the left: choosing one fills the settings, and the chosen profile says what changed since and that choosing it again starts from it afresh ({{gtMethod:GtLWorkSessionRequest>>#profileChangesText}}, {{gtMethod:GtLWorkSessionRequestElement>>#chooseProfile:}}). On the right are the agent and how it runs (a mode the agent cannot run in is disabled and says why), the conversation, the title and the first prompt, and the settings in sections, each summed up in one line ({{gtClass:GtLFormSection}}).

The rules a caller relies on:
- every part is a field ({{gtClass:GtLRequestFieldElement}}) that edits the request at once through the request's own messages, so a script that sends them makes the same request;
- I name no agent kind: the agent's sections come from its kind ({{gtMethod:GtLAgentKind>>#formSectionsFor:}}) and are replaced when the agent changes ({{gtMethod:GtLWorkSessionRequestElement>>#showSectionsOf:}});
- on every change I validate the request ({{gtMethod:GtLWorkSessionRequest>>#validate}}), show its problems and notes, and preview the plan Create will run ({{gtMethod:GtLWorkSessionRequest>>#preview}}); Create is enabled only without problems and submits the very plan previewed ({{gtMethod:GtLWorkSessionRequestElement>>#create}}); for a request it created it stays off until the user edits it, whatever else updates me ({{gtMethod:GtLWorkSessionRequestElement>>#isCreatedUntilAnEdit}});
- in the dropdowns of New session… and Continue a conversation… ({{gtMethod:GtLWorkSessionRequestElement class>>#newSessionButtonOn:}}, {{gtMethod:GtLWorkSessionRequestElement class>>#continueConversationButtonOn:}}) I edit the workbench's draft request ({{gtMethod:GtLWorkbench>>#newSessionDraft}}), kept until Create, so closing me loses nothing; a pinned form stays after Create, on a fresh draft ({{gtMethod:GtLWorkSessionRequestElement class>>#dropdownOn:menu:}});
- showing a request starts the look-up of the latest GT release when one is due, without waiting for it ({{gtMethod:GtLWorkSessionRequestElement>>#followTheLatestRelease}}). When it ends while I am open, only the release tag, its caption and the preview change ({{gtMethod:GtLWorkSessionRequestElement>>#updateRelease}}): a box being typed in keeps its text, focus and cursor.

The request's Form view shows me too ({{gtMethod:GtLWorkSessionRequest>>#gtFormFor:}}).
"
Class {
	#name : 'GtLWorkSessionRequestElement',
	#superclass : 'BrVerticalPane',
	#instVars : [
		'request',
		'suppressed',
		'sections',
		'problemsPane',
		'planLabel',
		'createButton',
		'previewed',
		'isPinned',
		'notesPane',
		'runModeChoices',
		'agentBlock',
		'agentKindChoices',
		'agentSectionsPane',
		'shownAgentKindClass',
		'titleAndPromptField',
		'conversationField',
		'profileItems',
		'shownProfile',
		'profileColumn',
		'releaseUpdater',
		'shownChangesText',
		'isCreated'
	],
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'instance creation' }
GtLWorkSessionRequestElement class >> continueConversationButtonOn: aWorkbench [
	^ BrButton new
		aptitude: BrGlamorousButtonWithIconAndLabelAptitude new
				+ (BrGlamorousWithExplicitDropdownAptitude
						handle: [ BrButton new
								aptitude: BrGlamorousButtonWithIconAndLabelAptitude new
										- BrGlamorousButtonExteriorAptitude;
								icon: BrGlamorousVectorIcons play;
								label: 'Continue in a new work session…' ]
						content: [ :aMenu | self continuingDropdownOn: aWorkbench menu: aMenu ]);
		icon: BrGlamorousVectorIcons play;
		label: 'Continue in a new work session…';
		id: #continueConversation
]

{ #category : 'instance creation' }
GtLWorkSessionRequestElement class >> continuingDropdownOn: aWorkbench menu: aMenu [
	"The New session form on the draft, continuing a conversation: the Spotter of the conversations opens on it, unless the draft has chosen one already."

	| aDropdown |
	aWorkbench newSessionDraft continueAConversation.
	aDropdown := self dropdownOn: aWorkbench newSessionDraft menu: aMenu.
	aWorkbench newSessionDraft conversationToContinue
		ifNil: [ (aDropdown query // GtLWorkSessionRequestElement) anyOne conversationField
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

{ #category : 'initialization' }
GtLWorkSessionRequestElement >> addSection: aSection [
	self buildExpanderOf: aSection.
	sections add: aSection
]

{ #category : 'accessing' }
GtLWorkSessionRequestElement >> agentChoice [
	"The run mode the form shows, #noAgent without an agent."

	request hasAgent ifFalse: [ ^ GtLNoAgentRunMode new formChoice ].
	^ (self activatedChoiceIn: runModeChoices)
		ifNotNil: [ :anId | (anId allButFirst: 'run-mode-' size) asSymbol ]
]

{ #category : 'accessing - fields' }
GtLWorkSessionRequestElement >> agentFolderField [
	^ (self sectionAt: #agentFolder) field
]

{ #category : 'accessing' }
GtLWorkSessionRequestElement >> agentFormSectionIds [
	^ self agentSections collect: [ :each | each id ]
]

{ #category : 'accessing' }
GtLWorkSessionRequestElement >> agentKindChoice [
	"The agent the form shows: a key of offeredChoicesOf: #agentKind."

	^ (self activatedChoiceIn: agentKindChoices)
		ifNotNil: [ :anId | (anId allButFirst: 'agent-kind-' size) asSymbol ]
]

{ #category : 'accessing' }
GtLWorkSessionRequestElement >> agentSections [
	^ sections select: [ :each | self isAgentSection: each ]
]

{ #category : 'pinning' }
GtLWorkSessionRequestElement >> bePinned [
	isPinned := true
]

{ #category : 'initialization' }
GtLWorkSessionRequestElement >> buildExpanderOf: aSection [
	"A section in the method coder's expander: its header names it and sums up its settings and stays when it expands; a click on the header, or on the bar at its left, shows or hides its fields."

	| aSummary aHeader aContent anExpander anId |
	anId := aSection id.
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
						text: aSection title.
					aSummary}.
	aHeader
		when: BlClickEvent
		do: [ :anEvent | 
			anEvent consumed: true.
			self toggleSection: anId ].
	aContent := (self newPaneWith: {aSection content})
			id: ('section-content-' , anId) asSymbol;
			padding: (BlInsets
					top: 0
					left: 0
					bottom: 8
					right: 0).
	anExpander := BrExpander new
			id: ('section-' , anId) asSymbol;
			aptitude: GtCoderExpanderAptitude new doNotReplaceHeader;
			hMatchParent;
			vFitContent;
			margin: (BlInsets top: 4);
			header: [ aHeader ];
			content: [ aContent ];
			collapse.
	aSection expander: anExpander summaryLabel: aSummary.
	^ anExpander
]

{ #category : 'actions' }
GtLWorkSessionRequestElement >> chooseProfile: aProfile [
	"A profile fills the settings afresh, also the chosen one, whose list item says what changed since (GtLWorkSessionRequest>>#profileChangesText)."

	request profile: aProfile.
	self refresh
]

{ #category : 'accessing - fields' }
GtLWorkSessionRequestElement >> conversationField [
	^ conversationField
]

{ #category : 'actions' }
GtLWorkSessionRequestElement >> create [
	"The preview is used up by its submission: the form previews again, and Create stays off for the created request until the user edits it (isCreatedUntilAnEdit), whatever else updates the form, such as the end of a look-up. The created request is no longer the workbench's draft. A pinned form stays, on a fresh draft (offerAFreshDraft); otherwise the dropdown closes."

	| anOperation |
	anOperation := GtLOperationRequester
			value: 'create form'
			during: [ request workbench create: request previewed: previewed ].
	request workbench forgetNewSessionDraft: request.
	isCreated := true.
	self validate.
	self phlow spawnObject: anOperation workSession.
	self isPinned
		ifTrue: [ self offerAFreshDraft ]
		ifFalse: [ self fireEvent: BrDropdownHideWish new ]
]

{ #category : 'updating' }
GtLWorkSessionRequestElement >> edited [
	"A typed edit of the user (GtLRequestFieldElement>>#validateForm): a created request may be created again."

	isCreated := false.
	self validate
]

{ #category : 'actions' }
GtLWorkSessionRequestElement >> expandAllSections [
	sections do: [ :each | each expander expand ]
]

{ #category : 'actions' }
GtLWorkSessionRequestElement >> expandSection: anId [
	self showSection: anId expanded: true

]

{ #category : 'updating' }
GtLWorkSessionRequestElement >> fillProfileColumn [
	"The profiles, each with what it is for; choosing one fills the settings."

	profileItems removeAll.
	request workbench profiles
		withIndexDo: [ :aProfile :anIndex | profileItems at: aProfile put: (self newProfileItem: aProfile at: anIndex) ].
	profileColumn
		removeChildren;
		addChild: ((self newCaption: 'Profile') margin: (BlInsets top: 4 bottom: 4));
		addChildren: profileItems values
]

{ #category : 'accessing - fields' }
GtLWorkSessionRequestElement >> folderNameField [
	^ (self sectionAt: #folder) field
]

{ #category : 'initialization' }
GtLWorkSessionRequestElement >> followTheLatestRelease [
	"Follows first, so that no end of a look-up is missed; the look-up runs in the background, or not at all (GtLWorkbench>>#refreshLatestGtRelease)."

	releaseUpdater
		follow: request workbench system latestGtRelease announcer
		on: GtLLatestGtReleaseLookedUp.
	request workbench refreshLatestGtRelease
]

{ #category : 'accessing - fields' }
GtLWorkSessionRequestElement >> imageField [
	^ (self sectionAt: #image) field
]

{ #category : 'accessing' }
GtLWorkSessionRequestElement >> imageSection [
	^ sections first
]

{ #category : 'initialization' }
GtLWorkSessionRequestElement >> initialize [
	super initialize.
	suppressed := false.
	isPinned := false.
	profileItems := OrderedDictionary new.
	releaseUpdater := GtLAnnouncementUpdater new
			element: self
			selector: #updateRelease.
	self
		hMatchParent;
		vFitContent;
		padding: (BlInsets all: 12);
		cellSpacing: 6.
	titleAndPromptField := GtLTitleAndPromptFieldElement on: self.
	conversationField := GtLConversationFieldElement on: self.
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
	profileColumn := BrVerticalPane new
			id: #profileColumn;
			hExact: 250;
			vFitContent;
			cellSpacing: 2.
	self initializeSections
]

{ #category : 'initialization' }
GtLWorkSessionRequestElement >> initializeAgentBlock [
	"The agent comes first: which one (offeredChoicesOf: #agentKind), then how it runs. A run mode the agent cannot run in is disabled, and its tooltip says why; a grey note under the run modes, which wraps in a narrow form, says when the run mode is the workbench's Preferred run mode (GtLWorkSessionRequest>>#runModeOriginText)."

	agentKindChoices := GtLFormChoices
			toggleGroupOf: (request offeredChoicesOf: #agentKind)
			id: #'agent-kind'
			onSelect: [ :aChoice | 
				suppressed
					ifFalse: [ request useAgentKindChoice: aChoice.
						self refresh ] ].
	runModeChoices := GtLFormChoices
			toggleGroupOf: (GtLAgentRunMode formChoices
					reject: [ :each | each key = GtLNoAgentRunMode new formChoice ])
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
						addChildren: {(self newLabel: (GtLTextStyles greyLabelAptitudeOfSize: 12))
									hFitContent;
									text: 'Runs in'.
								runModeChoices hFitContent}.
					(self newWrappedText: '')
						id: #'run-mode-origin';
						visibility: BlVisibility gone})
			id: #agentBlock;
			padding: (BlInsets
					top: 0
					left: 8
					bottom: 6
					right: 8);
			border: (BlBorder paint: Color veryLightGray width: 1)
]

{ #category : 'initialization' }
GtLWorkSessionRequestElement >> initializeSections [
	"The form's own sections; the agent kind's come after the Image section (showSectionsOf:)."

	sections := OrderedCollection new.
	{GtLFormSection
			id: #image
			title: 'Image'
			field: (GtLImageFieldElement on: self).
		GtLFormSection
			id: #agentFolder
			title: 'Agent folder'
			field: (GtLAgentFolderFieldElement on: self).
		GtLFormSection
			id: #mcp
			title: 'MCP servers'
			field: (GtLMcpServersFieldElement on: self).
		GtLFormSection
			id: #instructions
			title: 'Instructions'
			field: (GtLInstructionsFieldElement on: self).
		GtLFormSection
			id: #folder
			title: 'Folder name'
			field: (GtLFolderNameFieldElement on: self)}
		do: [ :each | self addSection: each ]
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

{ #category : 'accessing - fields' }
GtLWorkSessionRequestElement >> instructionsField [
	^ (self sectionAt: #instructions) field
]

{ #category : 'testing' }
GtLWorkSessionRequestElement >> isAgentPaneVisible [
	^ (self sectionAt: #agentFolder) expander isVisible
]

{ #category : 'testing' }
GtLWorkSessionRequestElement >> isAgentSection: aSection [
	^ aSection expander parent == agentSectionsPane
]

{ #category : 'accessing' }
GtLWorkSessionRequestElement >> isCreateEnabled [
	^ createButton isEnabled
]

{ #category : 'testing' }
GtLWorkSessionRequestElement >> isCreatedUntilAnEdit [
	"The one rule of a request handed to Create: Create stays off until an edit of the user (edited, refresh)."

	^ isCreated == true
]

{ #category : 'pinning' }
GtLWorkSessionRequestElement >> isPinned [
	^ isPinned
]

{ #category : 'testing' }
GtLWorkSessionRequestElement >> isSectionExpanded: anId [
	^ (self sectionAt: anId) isExpanded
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

{ #category : 'accessing - fields' }
GtLWorkSessionRequestElement >> mcpField [
	^ (self sectionAt: #mcp) field
]

{ #category : 'initialization' }
GtLWorkSessionRequestElement >> newCaption: aString [
	^ (self newLabel: GtLTextStyles captionAptitude)
		text: aString;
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
							foreground: GtLTextStyles hintColor).
				(self newWrappedText: '')
					id: #'profile-changes';
					preventMeAndChildrenMouseEvents;
					visibility: BlVisibility gone};
		when: BlClickEvent
			do: [ :anEvent | 
				anEvent consumed: true.
				self chooseProfile: aProfile ];
		yourself
]

{ #category : 'initialization' }
GtLWorkSessionRequestElement >> newWrappedText: aString [
	"A read-only grey text that wraps, for lines that may be longer than the form is wide."

	^ BrEditor new
		aptitude: GtLTextStyles hintAptitude;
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
GtLWorkSessionRequestElement >> offerTheWorkbenchsRunModes [
	"The toggles are built before the request is known, one per registered run mode; those the request's workbench does not offer (GtLWorkbench>>formChoicesUnder:) are hidden."

	| theOffered |
	theOffered := (request workbench formChoicesUnder: GtLAgentRunMode)
			collect: [ :each | ('run-mode-' , each key asString) asSymbol ]
			as: Set.
	(runModeChoices query // BrToggle) all
		do: [ :each | each visibility: (self visibleIf: (theOffered includes: each id asSymbol)) ]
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
	"Every field shows the request again: after a choice of the user, or when I show a request, so a created request may be created again."

	isCreated := false.
	suppressed := true.
	[ self refreshFields ] ensure: [ suppressed := false ].
	self validate
]

{ #category : 'updating' }
GtLWorkSessionRequestElement >> refreshAgentBlock [
	GtLFormChoices select: request agentKindChoice in: agentKindChoices.
	GtLFormChoices select: request runModeChoice in: runModeChoices.
	(agentBlock query // #'run-mode-origin') anyOne
		text: (request runModeOriginText ifNil: [ '' ]);
		visibility: (self visibleIf: request runModeOriginText notNil).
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
	"The agent kind's own sections (GtLAgentKind>>#formSectionsFor:), built again when the agent changes."

	| aKindClass |
	aKindClass := request agentKind ifNotNil: [ :aKind | aKind class ].
	aKindClass == shownAgentKindClass
		ifFalse: [ self showSectionsOf: request agentKind.
			shownAgentKindClass := aKindClass ]
]

{ #category : 'updating' }
GtLWorkSessionRequestElement >> refreshFields [
	"Every field refreshes from the request; an agent kind's field shows in two sections and refreshes once."

	self showProfile: request profile.
	self refreshAgentBlock.
	self refreshAgentSections.
	titleAndPromptField refreshFor: request.
	conversationField refreshFor: request.
	(sections collect: [ :each | each field ]) asIdentitySet
		do: [ :each | each refreshFor: request ].
	#(#agentFolder #instructions)
		do: [ :each | (self sectionAt: each) expander visibility: (self visibleIf: request hasAgent) ]
]

{ #category : 'accessing' }
GtLWorkSessionRequestElement >> request [
	^ request
]

{ #category : 'initialization' }
GtLWorkSessionRequestElement >> request: aRequest [
	"Shows aRequest and follows the look-up of the latest GT release."

	request := aRequest.
	self followTheLatestRelease.
	self initializeAgentBlock.
	self offerTheWorkbenchsRunModes.
	self imageField offerTheChoicesOf: aRequest workbench.
	self fillProfileColumn.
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
					addChildren: {profileColumn.
							(self
								newPaneWith: {agentBlock.
										conversationField.
										titleAndPromptField} , self sectionElements , {planLabel})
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
		ifNotNil: [ :aKind | (GtLAgentRunMode formChoiceClassAt: aChoice) new refusalToRun: aKind ]
]

{ #category : 'accessing' }
GtLWorkSessionRequestElement >> runModeTooltipOf: aChoice [
	^ (self runModeRefusalOf: aChoice)
		ifNil: [ (request agentKind ifNil: [ 'The agent' ] ifNotNil: [ :aKind | aKind label ])
				, ' runs in '
				, ((GtLAgentRunMode formChoices
						detect: [ :each | each key = aChoice ]
						ifNone: [ nil ])
						ifNil: [ aChoice asString ]
						ifNotNil: [ :aPair | aPair value ]) ]
]

{ #category : 'accessing' }
GtLWorkSessionRequestElement >> sectionAt: anId [
	^ sections detect: [ :each | each id = anId ]
]

{ #category : 'accessing' }
GtLWorkSessionRequestElement >> sectionElements [
	"The Image section, the sections of the agent's own settings (refreshAgentSections), then the others."

	^ {self imageSection expander.
		agentSectionsPane}
		, ((sections allButFirst reject: [ :each | self isAgentSection: each ])
				collect: [ :each | each expander ])
]

{ #category : 'accessing' }
GtLWorkSessionRequestElement >> sections [
	^ sections
]

{ #category : 'private' }
GtLWorkSessionRequestElement >> showProfile: aProfile [
	| aText |
	shownProfile := aProfile.
	aText := request profileChangesText.
	shownChangesText := aText.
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

{ #category : 'actions' }
GtLWorkSessionRequestElement >> showSection: anId expanded: aBoolean [
	aBoolean
		ifTrue: [ (self sectionAt: anId) expander expand ]
		ifFalse: [ (self sectionAt: anId) expander collapse ]
]

{ #category : 'updating' }
GtLWorkSessionRequestElement >> showSectionsOf: anAgentKindOrNil [
	"A new section is open where the section it replaces, at the same place, was open."

	| theOld theOpen theNew |
	theOld := self agentSections.
	theOpen := theOld collect: [ :each | each isExpanded ].
	sections removeAll: theOld.
	agentSectionsPane removeChildren.
	theNew := anAgentKindOrNil
			ifNil: [ #() ]
			ifNotNil: [ :aKind | aKind formSectionsFor: self ].
	theNew
		withIndexDo: [ :each :anIndex | 
			agentSectionsPane addChild: (self buildExpanderOf: each).
			(anIndex <= theOpen size and: [ theOpen at: anIndex ])
				ifTrue: [ each expander expand ] ].
	theNew reverseDo: [ :each | sections add: each beforeIndex: 2 ]
]

{ #category : 'accessing' }
GtLWorkSessionRequestElement >> shownProfiles [
	"In the order of the column."

	^ profileItems keys asArray
]

{ #category : 'accessing' }
GtLWorkSessionRequestElement >> summaryOf: aSectionId [
	^ (self sectionAt: aSectionId) summaryLabel text asString
]

{ #category : 'accessing - fields' }
GtLWorkSessionRequestElement >> titleAndPromptField [
	^ titleAndPromptField
]

{ #category : 'actions' }
GtLWorkSessionRequestElement >> toggleSection: anId [
	self showSection: anId expanded: (self isSectionExpanded: anId) not

]

{ #category : 'updating' }
GtLWorkSessionRequestElement >> updateRelease [
	"A look-up of the latest GT release ended: only the image source's tag and caption change, then the form validates as a typed edit does, so that the box being typed in keeps its text, focus and cursor."

	self imageField refreshReleaseOf: request.
	self validate
]

{ #category : 'updating' }
GtLWorkSessionRequestElement >> updateSummaries [
	"The line of an agent's section comes from its kind, while the form shows that kind's sections."

	sections
		do: [ :each | 
			((self isAgentSection: each) not
				or: [ request agentKind notNil
						and: [ request agentKind class == shownAgentKindClass ] ])
				ifTrue: [ each updateSummaryIn: request ] ]
]

{ #category : 'updating' }
GtLWorkSessionRequestElement >> validate [
	"Every change validates: the preview is rebuilt, and Create submits the operation shown last. Notes tell without refusing Create; those the release caption says already are left out. The conversation, the instructions and what changed since the profile follow every change, also a typed one."

	| theProblems theShownNotes |
	theProblems := request validate.
	problemsPane
		removeChildren;
		addChildren: (theProblems
				collect: [ :each | 
					(self newWrappedText: each printString)
						aptitude: GtLTextStyles problemAptitude;
						id: #'request-problem' ]).
	theShownNotes := self imageField notesItShowsOf: request.
	notesPane
		removeChildren;
		addChildren: ((request notes reject: [ :each | theShownNotes includes: each ])
				collect: [ :each | (self newWrappedText: 'Note: ' , each) id: #'request-note' ]).
	previewed := request preview.
	planLabel text: self planSummaryText.
	conversationField refreshFor: request.
	self instructionsField refreshFor: request.
	self updateSummaries.
	(request profile ~~ shownProfile
		or: [ request profileChangesText ~= shownChangesText ])
		ifTrue: [ self showProfile: request profile ].
	createButton
		enabled: (theProblems isEmpty and: [ self isCreatedUntilAnEdit not ])
]

{ #category : 'updating' }
GtLWorkSessionRequestElement >> visibleIf: aBoolean [
	^ aBoolean ifTrue: [ BlVisibility visible ] ifFalse: [ BlVisibility gone ]
]
