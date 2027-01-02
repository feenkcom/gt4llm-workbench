"
I am one entry of a work session's Lifecycle or Actions menu, or a button of its header: one operation kind offered to a person, with why it is refused now when it is.

{{gtMethod:GtLWorkSession>>#menuItems}} makes one of me per kind that a state can allow and a menu offers, allowed now or not. A start of the agent is also offered in the other run mode, as one more item of the same kind with its run mode ({{gtMethod:GtLWorkSessionMenuItem>>#runModeChoice}}); my label then says where I start it, and my plan begins with the change. My kind's menu group decides my menu ({{gtMethod:GtLWorkSessionMenuItem>>#isInTheLifecycleMenu}}); a header button is an item of the same kind, made for the header, with the same label as the menu's. A refused kind is a disabled item with a few words why ({{gtMethod:GtLWorkSessionMenuItem>>#shortRefusalReason}}, in the order of the gate: the lease, a read-only workbench, the state and conditions, the running limit) and no icon. An allowed one is a submenu with its preview, and a click does what {{gtMethod:GtLWorkSessionMenuItem>>#menuBehaviour}} says: runs it, opens the kind's own page (the code policy choice), or first shows the plan, as for a kind that deletes or a plan that loses work, the way GT previews a refactoring.

I keep my plan while it is current ({{gtMethod:GtLWorkSessionMenuItem>>#plan}}: the operation I would submit, planned and not submitted, in the scope of the menu that built me): the plan that decides my label and my click is the one my preview and Help show. Once it was submitted, or my target's epoch or facts moved on, so that the admission would refuse it as stale, I plan again and my click follows the new plan ({{gtMethod:GtLWorkSessionMenuItem>>#isCurrent:}}); a pinned menu and a header button, which outlive the click that built them, never submit an old plan. Confirming submits that plan, not a new one, with the digest of its plan ({{gtMethod:GtLWorkSessionMenuItem>>#confirm:}}), so what runs is what the person saw. A click that runs at once confirms nothing. The work session's Menu items view lists my instances with what each does or why it is refused.
"
Class {
	#name : 'GtLWorkSessionMenuItem',
	#superclass : 'Object',
	#instVars : [
		'workSession',
		'kind',
		'runModeChoice',
		'requester',
		'plan',
		'planKey',
		'menuBehaviour'
	],
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'instance creation' }
GtLWorkSessionMenuItem class >> kind: aKind workSession: aWorkSession [
	^ self new setKind: aKind workSession: aWorkSession
]

{ #category : 'instance creation' }
GtLWorkSessionMenuItem class >> kind: aKind workSession: aWorkSession runningIn: aChoice [
	"An item of a kind that launches the agent (GtLOperationKind>>#launchesTheAgent) in the run mode aChoice, another than the work session's."

	^ (self kind: aKind workSession: aWorkSession)
		setRunModeChoice: aChoice;
		yourself
]

{ #category : 'menu' }
GtLWorkSessionMenuItem class >> menuGroupNamed: aSymbol [
	"The group named aSymbol at its place among menuGroups, for a kind as for an action of the work session itself."

	| anIndex |
	anIndex := self menuGroups findFirst: [ :each | each key = aSymbol ].
	anIndex = 0 ifTrue: [ anIndex := self menuGroups size + 1 ].
	^ BrMenuItemGroupConfiguration new
		name: aSymbol;
		priority: anIndex * 10
]

{ #category : 'menu' }
GtLWorkSessionMenuItem class >> menuGroups [
	"The groups of a work session's two menus in their order, each with the menu it is in: the Lifecycle menu has every start and stop of the image and of the agent, its processes, its installation and its removal; the Actions menu has the rest. A kind names its group (GtLOperationKind>>#menuGroup:), as an action of the work session itself does (menuGroupNamed:); a kind of no group listed here is in the group Other of the Actions menu."

	^ {#Start -> #Lifecycle.
		#Stop -> #Lifecycle.
		#Processes -> #Lifecycle.
		#Installation -> #Lifecycle.
		#Removal -> #Lifecycle.
		#Inspection -> #Actions.
		#Operation -> #Actions.
		#Agent -> #Actions.
		#Worlds -> #Actions.
		#Problems -> #Actions}
]

{ #category : 'menu' }
GtLWorkSessionMenuItem class >> menuOfGroup: aSymbol [
	"#Lifecycle or #Actions: the menu the group aSymbol is in (menuGroups); an unknown group is in the Actions menu."

	^ (self menuGroups
		detect: [ :each | each key = aSymbol ]
		ifNone: [ #Other -> #Actions ]) value
]

{ #category : 'constants' }
GtLWorkSessionMenuItem class >> menuPriorityBase [
	^ 100
]

{ #category : 'menu' }
GtLWorkSessionMenuItem class >> tooltipOfMenu: aSymbol [
	"The tooltip of the menu aSymbol: the names of its groups, in their order (menuGroups)."

	| theNames |
	theNames := (self menuGroups select: [ :each | each value = aSymbol ])
			collect: [ :each | each key asString ].
	^ aSymbol asString , ': ' , (', ' join: theNames allButLast) , ' and '
		, theNames last
]

{ #category : 'converting' }
GtLWorkSessionMenuItem >> asDisabledPhlowAction [
	"A refused kind: a disabled item with a few words why (shortRefusalReason); a submenu item cannot be disabled."

	^ (self describeMenuItem: GtPhlowAction noAction button)
		menuDisable: [ true ];
		menuItemPreview: (self shortRefusalReason ifNil: [ '' ]);
		action: [ :anElement |  ];
		yourself

]

{ #category : 'converting' }
GtLWorkSessionMenuItem >> asPhlowAction [
	^ self asPhlowActionRequestedBy: 'actions menu'
]

{ #category : 'converting' }
GtLWorkSessionMenuItem >> asPhlowActionRequestedBy: aRequesterName [
	"An item of a work session menu, performed from the menu's host element (the header, the inspector). A refused kind is a disabled item with a few words why, the only grey words of my items; an allowed one is a submenu with the preview of its plan (GtLWorkSessionActionPlanElement), as a menu item has no tooltip. The icon says what a click does (menuBehaviour): play runs at once, playinspect runs and opens a page, none pins the submenu so the user runs the plan from there, as GT's refactorings do (pinning replaces the item's own action), and its label ends with …."

	| aPhlowAction |
	self requestedBy: aRequesterName.
	self isAllowed ifFalse: [ ^ self asDisabledPhlowAction ].
	aPhlowAction := self
			describeMenuItem: (GtPhlowAction noAction dropdown
					content: [ :anActionElement :aHostElement :aMenu | 
						GtLWorkSessionActionPlanElement new
							action: self
							hostElement: (aHostElement ifNil: [ anActionElement ])
							menu: aMenu ]).
	self runsOnClick
		ifFalse: [ aPhlowAction menuItemPinSubmenu ]
		ifTrue: [ aPhlowAction
				menuItemHideOnClick: true;
				action: [ :anElement :aHostElement | 
					self
						performFrom: (aHostElement ifNil: [ anElement ])
						requestedBy: aRequesterName ] ].
	^ aPhlowAction
]

{ #category : 'actions' }
GtLWorkSessionMenuItem >> clickInPinnedMenuFrom: anElement [
	"A pinned menu has no submenus: a click opens my current plan, with Run, in the next pane when I show my plan first, and otherwise does what my menu item's click does."

	^ GtLOperationRequester
		value: requester
		during: [ | aPlan |
			aPlan := self plan.
			self menuBehaviour = #showsItsPlan
				ifTrue: [ anElement phlow spawnObject: aPlan.
					aPlan ]
				ifFalse: [ self submitPlan: aPlan from: anElement ] ]
]

{ #category : 'actions' }
GtLWorkSessionMenuItem >> confirm: aPlannedOperation [
	"Submits the operation that was shown, not a new one, with the digest of its plan: the person who pressed Run confirmed it."

	^ workSession submissions
		submit: aPlannedOperation
		confirmed: aPlannedOperation plan digest
]

{ #category : 'private' }
GtLWorkSessionMenuItem >> currencyKeyOf: aPlan [
	"What the admission judges a shown plan stale from: its target's epoch and facts generation."

	^ aPlan target
		ifNotNil: [ :aTarget | 
			{aTarget knownEpoch.
				aTarget factsGeneration} ]
]

{ #category : 'converting' }
GtLWorkSessionMenuItem >> describeMenuItem: aPhlowAction [
	^ aPhlowAction
		icon: self menuIcon;
		label: self menuLabel;
		id: self menuItemId;
		target: GtLWorkSessionActionTarget;
		priority: self menuPriority;
		menuItemGroup: self menuItemGroup;
		yourself
]

{ #category : 'accessing' }
GtLWorkSessionMenuItem >> description [
	"The kind's description; a start in another run mode says first that it changes where the agent runs, which the work session keeps."

	runModeChoice ifNil: [ ^ kind description ].
	^ 'First changes where the agent runs to '
		, (GtLAgentRunMode formChoiceClassAt: runModeChoice) formLabel
		, ', which the work session keeps. ' , kind description
]

{ #category : 'views' }
GtLWorkSessionMenuItem >> gtPlanFor: aView [
	<gtView>
	^ aView forward
		title: 'Plan';
		priority: 5;
		question: 'What would this action do now, step by step, and does it ask before it runs?';
		object: [ self plan ];
		view: #gtPlanFor:
]

{ #category : 'testing' }
GtLWorkSessionMenuItem >> isAllowed [
	^ self refusalReason isNil
]

{ #category : 'testing' }
GtLWorkSessionMenuItem >> isCurrent: aPlan [
	"Still a plan, not submitted (or a plan whose steps could not be built), and planned from the facts my target has now."

	^ (aPlan isPlan
		or: [ aPlan isRefused
				and: [ aPlan refusingRuleName = GtLOperationAdmission planRefusalRuleName ] ])
		and: [ (self currencyKeyOf: aPlan) = planKey ]
]

{ #category : 'menu' }
GtLWorkSessionMenuItem >> isInTheLifecycleMenu [
	^ (self class menuOfGroup: kind menuGroup) = #Lifecycle
]

{ #category : 'accessing' }
GtLWorkSessionMenuItem >> key [
	^ kind key
]

{ #category : 'accessing' }
GtLWorkSessionMenuItem >> kind [
	^ kind
]

{ #category : 'accessing' }
GtLWorkSessionMenuItem >> label [
	"A kind that launches the agent says where it runs: Start and continue in Terminal, or through ACP."

	(kind launchesTheAgent and: [ workSession hasAgent ]) ifFalse: [ ^ kind label ].
	^ kind label , ' '
		, (runModeChoice
				ifNil: [ workSession runMode ]
				ifNotNil: [ :aChoice | workSession runModeFor: aChoice ]) runsInPhrase
]

{ #category : 'menu' }
GtLWorkSessionMenuItem >> menuBehaviour [
	"What a click on my menu item does: #runs runs me, #opensAPage runs my kind's own user action and opens its page (the code policy choice), #showsItsPlan pins the submenu with my plan, because my kind asks for it or my plan loses work. It follows my plan: a plan made again decides again."

	plan ifNotNil: [ self plan ].
	^ menuBehaviour
		ifNil: [ menuBehaviour := (kind showsItsPlan or: [ self needsConfirmation ])
					ifTrue: [ #showsItsPlan ]
					ifFalse: [ kind hasUserAction ifTrue: [ #opensAPage ] ifFalse: [ #runs ] ] ]
]

{ #category : 'menu' }
GtLWorkSessionMenuItem >> menuBehaviourText [
	"What a click on my menu item does, as the Menu items view says it; nothing while I am refused, as my item is then disabled."

	self isAllowed ifFalse: [ ^ '' ].
	^ {#runs -> 'runs at once'.
		#opensAPage -> 'runs, opens its page'.
		#showsItsPlan -> 'shows its plan first'} asDictionary at: self menuBehaviour
]

{ #category : 'menu' }
GtLWorkSessionMenuItem >> menuIcon [
	^ BrGlamorousVectorIcons perform: self menuIconName
]

{ #category : 'menu' }
GtLWorkSessionMenuItem >> menuIconName [
	"What a click does, as an icon: none on a refused item, which a click does not run."

	self isAllowed ifFalse: [ ^ #empty ].
	^ {#runs -> #play.
		#opensAPage -> #playinspect.
		#showsItsPlan -> #empty} asDictionary at: self menuBehaviour
]

{ #category : 'menu' }
GtLWorkSessionMenuItem >> menuItemGroup [
	^ self class menuGroupNamed: (kind menuGroup ifNil: [ #Other ])
]

{ #category : 'menu' }
GtLWorkSessionMenuItem >> menuItemId [
	^ (#'work-session-action-' , kind key
		, (runModeChoice ifNil: [ '' ] ifNotNil: [ :aChoice | '-' , aChoice ]))
		asSymbol
]

{ #category : 'menu' }
GtLWorkSessionMenuItem >> menuLabel [
	"My label in the menus: an allowed item that shows its plan first ends with GT's …, as an item that opens more before it acts does."

	^ (self isAllowed and: [ self menuBehaviour = #showsItsPlan ])
		ifTrue: [ self label , '…' ]
		ifFalse: [ self label ]
]

{ #category : 'menu' }
GtLWorkSessionMenuItem >> menuPriority [
	^ self class menuPriorityBase + (workSession workbench registry kinds indexOf: kind)
]

{ #category : 'testing' }
GtLWorkSessionMenuItem >> needsConfirmation [
	"The plan decides (GtLPlan>>#needsConfirmation): an allowed operation whose plan is destructive or loses work is shown and confirmed first."

	^ self isAllowed and: [ self plan plan needsConfirmation ]
]

{ #category : 'planning' }
GtLWorkSessionMenuItem >> newPlan [
	| anOperation anArgument |
	anArgument := kind defaultArgumentsFor: workSession.
	runModeChoice ifNotNil: [ anArgument := anArgument runningIn: runModeChoice ].
	anOperation := workSession newOperation: kind key with: anArgument.
	[ anOperation buildSteps ]
		on: Error
		do: [ :anError | 
			anOperation
				endRefused: 'the steps cannot be built: ' , anError messageText
				by: (anOperation
						admissionRuleNamed: GtLOperationAdmission planRefusalRuleName)
				journaled: false ].
	^ anOperation
]

{ #category : 'actions' }
GtLWorkSessionMenuItem >> performFrom: anElement requestedBy: aRequesterName [
	"An operation whose plan is destructive or loses work opens that plan, with Run, in the next pane, as GT shows a refactoring's changes before they are applied; any other runs the kind's own user action, or submits the plan it was decided on."

	^ GtLOperationRequester
		value: aRequesterName
		during: [ | aPlan |
			self requestedBy: aRequesterName.
			aPlan := self plan.
			aPlan plan needsConfirmation
				ifTrue: [ anElement phlow spawnObject: aPlan.
					aPlan ]
				ifFalse: [ self submitPlan: aPlan from: anElement ] ]
]

{ #category : 'planning' }
GtLWorkSessionMenuItem >> plan [
	"The operation I would submit, with its steps planned and not submitted, in the scope of who asks (requestedBy:). I keep it only while it is current, so the plan that decides what a click does is the plan the preview shows, Help explains and Run submits; once it was submitted, or my target's epoch or facts moved on (the admission would refuse it as stale), I plan again and my click follows the new plan."

	(plan notNil and: [ self isCurrent: plan ]) ifFalse: [ self planAgain ].
	^ plan
]

{ #category : 'private' }
GtLWorkSessionMenuItem >> planAgain [
	menuBehaviour := nil.
	plan := requester
			ifNil: [ self newPlan ]
			ifNotNil: [ GtLOperationRequester value: requester during: [ self newPlan ] ].
	planKey := self currencyKeyOf: plan
]

{ #category : 'printing' }
GtLWorkSessionMenuItem >> printOn: aStream [
	aStream nextPutAll: self label.
	self refusalReason
		ifNotNil: [ :aReason | aStream nextPutAll: ' (refused: ' , aReason , ')' ]
]

{ #category : 'accessing' }
GtLWorkSessionMenuItem >> refusalReason [
	"Nil when the submissions would admit the kind now. The admission gate in its order: lease (its state as last checked; the submissions read the file again), state and conditions, the run mode of my launch when it is another (GtLWorkSession>>#refusalToRunIn:), running limit (without reserving a place)."

	| aWorkbench |
	aWorkbench := workSession workbench.
	aWorkbench readOnlyReason ifNotNil: [ :aReason | ^ aReason ].
	(workSession status refusalReasonFor: kind key)
		ifNotNil: [ :aReason | ^ aReason ].
	runModeChoice
		ifNotNil: [ (workSession refusalToRunIn: runModeChoice) ifNotNil: [ :aReason | ^ aReason ] ].
	(aWorkbench registry startsImage: kind key) ifFalse: [ ^ nil ].
	^ aWorkbench imageRunningLimit refusalFor: nil
]

{ #category : 'accessing' }
GtLWorkSessionMenuItem >> requestedBy: aRequesterName [
	"Who asks for my plan (GtLOperationRequester): a menu or the header. Set before my plan is made, so the operation records it."

	requester := aRequesterName
]

{ #category : 'accessing' }
GtLWorkSessionMenuItem >> requester [
	^ requester
]

{ #category : 'accessing' }
GtLWorkSessionMenuItem >> runModeChoice [
	"The run mode my launch starts the agent in when it is another than the work session's; nil for the work session's."

	^ runModeChoice
]

{ #category : 'menu' }
GtLWorkSessionMenuItem >> runsOnClick [
	^ self isAllowed and: [ self menuBehaviour ~= #showsItsPlan ]

]

{ #category : 'initialization' }
GtLWorkSessionMenuItem >> setKind: aKind workSession: aWorkSession [
	kind := aKind.
	workSession := aWorkSession
]

{ #category : 'initialization' }
GtLWorkSessionMenuItem >> setRunModeChoice: aChoice [
	runModeChoice := aChoice
]

{ #category : 'menu' }
GtLWorkSessionMenuItem >> shortRefusalReason [
	"A few words beside a disabled menu item, in the order of refusalReason's gate; nil when the kind is allowed. A start in another run mode that is refused gives the words of the cause (GtLWorkSession>>#shortRefusalToRunIn:): what unblocks it while an agent run is alive, else where it cannot start and why, as a menu item has no tooltip."

	| aWorkbench |
	aWorkbench := workSession workbench.
	aWorkbench lease isWithdrawn ifTrue: [ ^ 'disabled' ].
	aWorkbench readOnlyReason ifNotNil: [ ^ 'read-only' ].
	(kind shortRefusalReasonIn: workSession status)
		ifNotNil: [ :aReason | ^ aReason ].
	runModeChoice
		ifNotNil: [ (workSession shortRefusalToRunIn: runModeChoice)
				ifNotNil: [ :aReason | ^ aReason ] ].
	^ self refusalReason ifNotNil: [ 'workbench full' ]
]

{ #category : 'private' }
GtLWorkSessionMenuItem >> submitPlan: aPlan from: anElement [
	"Submits my plan, or runs my kind's own user action."

	^ kind hasUserAction
		ifTrue: [ kind performOn: workSession from: anElement ]
		ifFalse: [ workSession submit: aPlan ]
]

{ #category : 'accessing' }
GtLWorkSessionMenuItem >> whyNotText [
	"The refusal as the Menu items view says it, beside the menu item's label and the badge that shows the state: in refusalReason's order, without both."

	self isAllowed ifTrue: [ ^ '' ].
	workSession workbench readOnlyReason ifNotNil: [ :aReason | ^ aReason ].
	^ (kind refusalReasonIn: workSession status inTheMenuItemsRow: true)
		ifNil: [ self refusalReason ifNil: [ '' ] ]
]

{ #category : 'accessing' }
GtLWorkSessionMenuItem >> workSession [
	^ workSession
]
