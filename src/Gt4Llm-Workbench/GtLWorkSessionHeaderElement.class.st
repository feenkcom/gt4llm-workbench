"
I am the header of the work session tool: the work session at a glance, and the operations it allows now.

My title row holds, from the left:
- the work session's colour bar ({{gtClass:GtLWorkSessionBarElement}}), its title and its status badge ({{gtClass:GtLStatusBadgeElement}});
- the words the badge does not say (the running tool, waiting for your prompt, a failure, or why the workbench is deactivated), and the context the conversation uses (a click opens it);
- on the right, the buttons of the header actions the state allows ({{gtMethod:GtLWorkSession>>#headerMenuItems}}), the Lifecycle dropdown and the Actions dropdown.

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
		'updater'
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
	self
		addChildren: {titleRow.
				details.
				agentProperties.
				progress}
]

{ #category : 'accessing' }
GtLWorkSessionHeaderElement >> isStateReasonShown [
	^ stateReasonLabel isVisible and: [ self stateReasonText notEmpty ]
]

{ #category : 'accessing' }
GtLWorkSessionHeaderElement >> isToolbarTopRight [
	^ (self children indexOf: titleRow) = 1
		and: [ (titleRow children indexOf: toolbar) > (titleRow children indexOf: titleLabel) ]
]

{ #category : 'accessing' }
GtLWorkSessionHeaderElement >> lifecycleIds [
	"The kinds the Lifecycle menu offers enabled now; it is built from these actions."

	^ (workSession lifecycleMenuItems select: [ :each | each isAllowed ])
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
GtLWorkSessionHeaderElement >> toolbar [
	^ toolbar
]

{ #category : 'accessing' }
GtLWorkSessionHeaderElement >> toolbarIds [
	^ toolbar items collect: [ :each | each id asSymbol ]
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
	"A deleted work session offers no action, since each would be refused: no buttons, and its two menus are hidden."

	toolbar removeAllItems.
	workSession headerMenuItems
		do: [ :each | toolbar addItem: (self newButtonFor: each) ].
	(titleRow children asArray allButFirst: (titleRow children indexOf: toolbar))
		do: [ :each | 
			each
				visibility: ((workSession status isInState: #deleted)
						ifTrue: [ BlVisibility gone ]
						ifFalse: [ BlVisibility visible ]) ]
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
				toolbar.
				self newLifecycleDropdown.
				self newActionsDropdown}.
	self updateContent
]
