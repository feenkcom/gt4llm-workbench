"
I am the header of the work session tool: the work session at a glance, and the operations it allows now.

My title row holds, from the left:
- the work session's colour bar ({{gtClass:GtLWorkSessionBarElement}}), its title and its status badge ({{gtClass:GtLStatusBadgeElement}});
- the words the badge does not say (the running tool, waiting for your prompt, a failure, or why the workbench is deactivated), and the context the conversation uses (a click opens it);
- on the right, the buttons of the header actions the state allows ({{gtMethod:GtLWorkSession>>#headerMenuItems}}), each start of the agent with a dropdown of the same start in the other run mode ({{gtMethod:GtLWorkSessionHeaderElement>>#newRunModesDropdownFor:}}), the Lifecycle dropdown and the Actions dropdown; while the whole title does not fit beside them, as in a tool beside another one, they go to a line under the title ({{gtMethod:GtLWorkSessionHeaderElement>>#placeTheTools}}).

Each button does what an item of one of the two dropdowns does, with the same label, so a person finds every operation in a menu ({{gtMethod:GtLWorkSessionHeaderElement>>#newButtonFor:}}). The two dropdowns are the work session's own actions ({{gtMethod:GtLWorkSession>>#gtLifecycleDropdownFor:}}, {{gtMethod:GtLWorkSession>>#gtActionsDropdownFor:}}), so the header and the inspector offer the same menus. Under the title row come the Details expander ({{gtClass:GtLWorkSessionDetailsExpander}}), the agent session properties expander ({{gtClass:GtLAgentSessionPropertiesExpander}}), and the progress of the running operation, or of the last one when it failed, with Cancel ({{gtClass:GtLOperationProgressElement}}).

- My background is the work session's world tint, the tint of its agent image's worlds.
- Words beside the badge that do not fit whole are hidden rather than cut, and the Details line says them ({{gtMethod:GtLWorkSessionHeaderElement>>#updateStateReasonVisibility}}).
- I follow the work session's changes and the workbench's activation and deactivation, with at most one update waiting however many changes come ({{gtClass:GtLAnnouncementUpdater}}).
- The agent is prompted from the Chat tab's composer, not from me.
"
Class {
	#name : 'GtLWorkSessionHeaderElement',
	#superclass : 'BrVerticalPane',
	#instVars : [
		'workSession',
		'bar',
		'titleLabel',
		'titleRow',
		'badge',
		'stateReasonLabel',
		'contextLabel',
		'contextUsage',
		'toolbar',
		'details',
		'agentProperties',
		'progress',
		'updater',
		'tools',
		'toolsRow',
		'titleWidth'
	],
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'accessing' }
GtLWorkSessionHeaderElement >> agentProperties [
	^ agentProperties
]

{ #category : 'accessing' }
GtLWorkSessionHeaderElement >> badge [
	^ badge
]

{ #category : 'updating' }
GtLWorkSessionHeaderElement >> colorOfContextLevel: aSymbol [
	"The colour of the context label's text. Critical and warning are states, with their own colours; a normal level is no state, so the label is a hint and takes the hint's grey."

	aSymbol = #critical ifTrue: [ ^ Color red darker ].
	aSymbol = #warning ifTrue: [ ^ Color orange darker ].
	^ GtLTextStyles hintColor
]

{ #category : 'accessing' }
GtLWorkSessionHeaderElement >> contextLabel [
	^ contextLabel
]

{ #category : 'accessing' }
GtLWorkSessionHeaderElement >> contextTooltipText [
	^ contextUsage ifNil: [ '' ] ifNotNil: [ :aUsage | aUsage tooltipText ]
]

{ #category : 'accessing' }
GtLWorkSessionHeaderElement >> details [
	^ details
]

{ #category : 'initialization' }
GtLWorkSessionHeaderElement >> initialize [
	| aReasonPane |
	super initialize.
	updater := GtLAnnouncementUpdater new element: self selector: #updateContent.
	self
		hMatchParent;
		vFitContent;
		padding: (BlInsets all: 10).
	bar := GtLWorkSessionBarElement new.
	titleLabel := BrLabel new
			aptitude: (BrGlamorousLabelAptitude new
					bold;
					fontSize: 18);
			hFitContentLimited;
			constraintsDo: [ :c | c minWidth: 120 ];
			text: ''.
	badge := GtLStatusBadgeElement new margin: (BlInsets left: 10 right: 6).
	stateReasonLabel := BrLabel new
			id: #'header-state-reason';
			aptitude: (GtLTextStyles greyLabelAptitudeOfSize: 12);
			fitContent;
			text: ''.
	stateReasonLabel
		addAptitude: (BrGlamorousWithExplicitTooltipAptitude
				content: [ BrLabel new
						aptitude: BrGlamorousLabelAptitude new;
						padding: (BlInsets all: 5);
						text: stateReasonLabel text asString ]).
	stateReasonLabel
		when: BlElementExtentChangedEvent
		do: [ :anEvent | self updateStateReasonVisibility ].
	aReasonPane := BrFrame new
			hMatchParent;
			vFitContent;
			clipChildren: true;
			margin: (BlInsets right: 10);
			addChild: stateReasonLabel;
			yourself.
	aReasonPane
		when: BlElementExtentChangedEvent
		do: [ :anEvent | self updateStateReasonVisibility ].
	contextLabel := self newContextLabel.
	toolbar := BrToolbar new
			aptitude: BrGlamorousToolbarAptitude new;
			fitContent.
	details := GtLWorkSessionDetailsExpander new.
	agentProperties := GtLAgentSessionPropertiesExpander new.
	progress := GtLOperationProgressElement new.
	titleRow := BrHorizontalPane new
			hMatchParent;
			vFitContent;
			alignCenterLeft.
	tools := BrHorizontalFlow new
			id: #'header-tools';
			fitContent.
	toolsRow := BrHorizontalPane new
			hMatchParent;
			vFitContent;
			visibility: BlVisibility gone.
	self
		when: BlElementExtentChangedEvent
		do: [ :anEvent | self placeTheToolsLater ].
	tools
		when: BlElementExtentChangedEvent
		do: [ :anEvent | self placeTheToolsLater ].
	self
		addChildren: {titleRow.
				toolsRow.
				details.
				agentProperties.
				progress}
]

{ #category : 'private' }
GtLWorkSessionHeaderElement >> isRunModesDropdown: anElement [
	"The dropdown of the other run modes beside a start button (newRunModesDropdownFor:) knows the kind it offers."

	^ (anElement userData at: #runModesOfKind ifAbsent: [ nil ]) notNil
]

{ #category : 'accessing' }
GtLWorkSessionHeaderElement >> isStateReasonShown [
	^ stateReasonLabel isVisible and: [ self stateReasonText notEmpty ]
]

{ #category : 'accessing' }
GtLWorkSessionHeaderElement >> isToolbarTopRight [
	"Whether the buttons and the two dropdowns are at the right of the title, as they are while the title fits whole beside them (placeTheTools)."

	^ (self children indexOf: titleRow) = 1
		and: [ tools parent == titleRow
				and: [ (titleRow children indexOf: tools) > (titleRow children indexOf: titleLabel) ] ]
]

{ #category : 'accessing' }
GtLWorkSessionHeaderElement >> lifecycleIds [
	"The kinds the Lifecycle menu offers enabled now, in my work session's run mode; it is built from these actions."

	^ (workSession lifecycleMenuItems
		select: [ :each | each isAllowed and: [ each runModeChoice isNil ] ])
		collect: [ :each | each key ]
]

{ #category : 'private' }
GtLWorkSessionHeaderElement >> newActionsDropdown [
	"The work session's actions menu, the one its inspector shows: one path for both. The header shows only its burger icon; the inspector keeps the label beside GT's own burger."

	^ ((workSession gtActionsDropdownFor: GtPhlowAction noAction)
		label: nil;
		yourself) asElement: [ :anElement | anElement ] withHostElement: self
]

{ #category : 'instance creation' }
GtLWorkSessionHeaderElement >> newButtonFor: anAction [
	"An action gets me, not its button: the toolbar is rebuilt on every change, so a button may be gone when an operation shows its result. My label is the action's menu label, so the button and its menu item read the same. A click before the rebuild plans again when the plan is no longer current (GtLWorkSessionMenuItem>>#plan)."

	anAction requestedBy: 'header'.
	^ BrButton new
		aptitude: BrGlamorousButtonWithLabelAptitude new;
		label: anAction menuLabel;
		id: anAction key;
		action: [ anAction performFrom: self requestedBy: 'header' ]
]

{ #category : 'instance creation' }
GtLWorkSessionHeaderElement >> newContextLabel [
	"The tooltip is built when shown, so it reads the usage of the latest update."

	^ BrLabel new
		id: #'header-context-used';
		aptitude: (BrGlamorousLabelAptitude new fontSize: 12);
		addAptitude: (BrGlamorousWithExplicitTooltipAptitude
				content: [ BrLabel new
						aptitude: BrGlamorousLabelAptitude new;
						padding: (BlInsets all: 5);
						text: self contextTooltipText ]);
		margin: (BlInsets right: 10);
		visibility: BlVisibility gone;
		when: BlClickEvent
			do: [ :anEvent | 
				contextUsage
					ifNotNil: [ :aUsage | 
						anEvent consumed: true.
						contextLabel phlow spawnObject: aUsage ] ];
		text: ''
]

{ #category : 'instance creation' }
GtLWorkSessionHeaderElement >> newLifecycleDropdown [
	"The work session's Lifecycle menu, the one its inspector shows."

	^ (workSession gtLifecycleDropdownFor: GtPhlowAction noAction)
		asElement: [ :anElement | anElement ]
		withHostElement: self
]

{ #category : 'instance creation' }
GtLWorkSessionHeaderElement >> newRunModesDropdownFor: aKindKey [
	"Beside a button that launches the agent, the same kind in the other run modes, as the menus list them: a refused one is disabled with its reason."

	^ (GtPhlowAction noAction dropdown
		icon: BrGlamorousVectorIcons downwards;
		tooltip: 'Start in the other run mode';
		id: ('header-run-modes-' , aKindKey) asSymbol;
		menu: [ :anActionElement :aTargetElement | 
			GtLPinnableMenu
				decorate: ((GtLWorkSessionRunModeChoicesTarget kindKey: aKindKey)
						menuItemsForObject: workSession
						hostElement: aTargetElement)
				for: workSession ])
		asElement: [ :anElement | 
			anElement userData at: #runModesOfKind put: aKindKey.
			anElement ]
		withHostElement: self
]

{ #category : 'updating' }
GtLWorkSessionHeaderElement >> placeTheTools [
	"The buttons and the two dropdowns stay at the right of the title while the whole title fits beside them; in a narrower tool they go to a line of their own under it, where they flow onto more lines when the tool is narrower still, so the title stays readable (it is cut only when it alone is wider than the tool)."

	| isBeside needsALine |
	self width isZero ifTrue: [ ^ self ].
	isBeside := tools parent == titleRow.
	needsALine := self widthOfTheTitleRowWithTheTools
			> (self width - self padding width).
	needsALine = isBeside ifFalse: [ ^ self ].
	tools removeFromParent.
	needsALine
		ifTrue: [ tools hMatchParent.
			toolsRow
				addChild: tools;
				visibility: BlVisibility visible ]
		ifFalse: [ tools hFitContent.
			toolsRow visibility: BlVisibility gone.
			titleRow addChild: tools ]
]

{ #category : 'updating' }
GtLWorkSessionHeaderElement >> placeTheToolsLater [
	"Moving the tools while the layout runs would change what it measures: the move waits for the next frame."

	self enqueueTask: (BlTaskAction new action: [ self placeTheTools ])
]

{ #category : 'accessing' }
GtLWorkSessionHeaderElement >> runModesDropdownIds [
	^ (toolbar items select: [ :each | self isRunModesDropdown: each ])
		collect: [ :each | each id asSymbol ]
]

{ #category : 'updating' }
GtLWorkSessionHeaderElement >> shownOperation [
	"The running operation, or the last one when it ended without doing what was asked, so its failure stays visible until the next operation."

	^ workSession submissions current
		ifNil: [ workSession submissions lastOperation
				ifNotNil: [ :anOperation | anOperation endedWithoutDoingIt ifTrue: [ anOperation ] ifFalse: [ nil ] ] ]
]

{ #category : 'accessing' }
GtLWorkSessionHeaderElement >> stateReasonPane [
	"The room the reason has in the title row; the reason takes the width of its words, and shows only when they fit (updateStateReasonVisibility)."

	^ stateReasonLabel parent
]

{ #category : 'accessing' }
GtLWorkSessionHeaderElement >> stateReasonText [
	^ stateReasonLabel text asString
]

{ #category : 'accessing' }
GtLWorkSessionHeaderElement >> stateText [
	"The badge, then the words beside it when there are any."

	^ self stateReasonText
		ifEmpty: [ badge labelText ]
		ifNotEmpty: [ :aReason | badge labelText , ' · ' , aReason ]
]

{ #category : 'accessing' }
GtLWorkSessionHeaderElement >> titleLabel [
	^ titleLabel
]

{ #category : 'accessing' }
GtLWorkSessionHeaderElement >> titleWidth [
	"The width of the whole title, as its label draws it: measured once per title."

	(titleWidth notNil and: [ titleWidth key = titleLabel text asString ])
		ifTrue: [ ^ titleWidth value ].
	titleWidth := titleLabel text asString
			-> (BrLabel new
					aptitude: (BrGlamorousLabelAptitude new
							bold;
							fontSize: 18);
					fitContent;
					text: titleLabel text asString;
					forceLayout;
					width).
	^ titleWidth value
]

{ #category : 'accessing' }
GtLWorkSessionHeaderElement >> toolbar [
	^ toolbar
]

{ #category : 'accessing' }
GtLWorkSessionHeaderElement >> toolbarIds [
	"The ids of my buttons; the dropdowns of the other run modes beside them are runModesDropdownIds."

	^ (toolbar items reject: [ :each | self isRunModesDropdown: each ])
		collect: [ :each | each id asSymbol ]
]

{ #category : 'accessing' }
GtLWorkSessionHeaderElement >> tools [
	"The buttons of the header actions and the Lifecycle and Actions dropdowns, beside the title or on a line under it (placeTheTools)."

	^ tools
]

{ #category : 'updating' }
GtLWorkSessionHeaderElement >> updateContent [
	self background: workSession appearance tint.
	bar appearance: workSession appearance.
	titleLabel text: workSession title.
	badge status: workSession statusBadge.
	stateReasonLabel
		text: (workSession workbench deactivationReason
				ifNil: [ workSession statusBadge reason ]).
	self updateStateReasonVisibility.
	self updateContextUsage.
	details update.
	agentProperties update.
	self updateToolbar.
	progress operation: self shownOperation
]

{ #category : 'updating' }
GtLWorkSessionHeaderElement >> updateContextUsage [
	contextUsage := workSession agent contextUsage.
	contextUsage ifNil: [ ^ contextLabel visibility: BlVisibility gone ].
	contextLabel
		visibility: BlVisibility visible;
		text: (contextUsage labelText asRopedText
				foreground: (self colorOfContextLevel: contextUsage level))
]

{ #category : 'updating' }
GtLWorkSessionHeaderElement >> updateStateReasonVisibility [
	"A reason cut to a fragment says nothing: one whose words do not fit whole in its room is hidden, its room kept, so hiding it changes no width; the Details line then says it (GtLWorkSessionDetailsExpander>>#reasonHiddenInHeader:)."

	| isCut |
	isCut := self stateReasonPane notNil
			and: [ stateReasonLabel width > self stateReasonPane width ].
	stateReasonLabel
		visibility: (isCut ifTrue: [ BlVisibility hidden ] ifFalse: [ BlVisibility visible ]).
	details
		reasonHiddenInHeader: (isCut ifTrue: [ self stateReasonText ] ifFalse: [ nil ])
]

{ #category : 'updating' }
GtLWorkSessionHeaderElement >> updateToolbar [
	"A deleted work session offers no action, since each would be refused: no buttons, and its two menus are hidden. A button that launches the agent in its run mode has the other run modes in a menu beside it."

	toolbar removeAllItems.
	workSession headerMenuItems
		do: [ :each | 
			toolbar addItem: (self newButtonFor: each).
			(workSession otherRunModeMenuItemsOf: each key)
				ifNotEmpty: [ toolbar addItem: (self newRunModesDropdownFor: each key) ] ].
	tools children asArray allButFirst
		do: [ :each | 
			each
				visibility: ((workSession status isInState: #deleted)
						ifTrue: [ BlVisibility gone ]
						ifFalse: [ BlVisibility visible ]) ]
]

{ #category : 'updating' }
GtLWorkSessionHeaderElement >> widthOfTheTitleRowWithTheTools [
	"The room the title row takes with the whole title and the tools beside it, in one line wherever the tools are now: the state reason may be hidden, so it needs none."

	^ bar width + bar margin width + self titleWidth + badge width
		+ badge margin width + contextLabel width + contextLabel margin width
		+ (tools children
				inject: 0
				into: [ :aSum :each | aSum + each width + each margin width ]) + 10
]

{ #category : 'accessing' }
GtLWorkSessionHeaderElement >> workSession [
	^ workSession
]

{ #category : 'accessing' }
GtLWorkSessionHeaderElement >> workSession: aWorkSession [
	workSession := aWorkSession.
	updater
		follow: aWorkSession announcer on: GtLWorkSessionChanged;
		alsoFollow: aWorkSession workbench announcer
			on: GtLWorkbenchDeactivated , GtLWorkbenchDeactivationLifted , GtLWorkbenchActivated.
	details workSession: aWorkSession.
	agentProperties workSession: aWorkSession.
	titleRow
		removeChildren;
		addChildren: {bar.
				titleLabel.
				badge.
				self stateReasonPane.
				contextLabel.
				tools}.
	tools
		removeChildren;
		addChildren: {toolbar.
				self newLifecycleDropdown.
				self newActionsDropdown}.
	self updateContent
]
