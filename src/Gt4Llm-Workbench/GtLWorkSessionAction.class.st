"
I am what a person can ask of one work session: one kind of the workbench's registry, offered with its label and, when the work session refuses it now, the reason. In a menu (asPhlowActionRequestedBy:) a refused kind is a disabled item with a few words why; an allowed one shows its plan in a submenu, and its icon says what a click does (menuBehaviour): run at once, run and open a page, or show the plan first, as for a kind that loses work. Confirming submits the operation that was shown.
"
Class {
	#name : 'GtLWorkSessionAction',
	#superclass : 'Object',
	#instVars : [
		'workSession',
		'kind',
		'menuBehaviour'
	],
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'instance creation' }
GtLWorkSessionAction class >> kind: aKind workSession: aWorkSession [
	^ self new setKind: aKind workSession: aWorkSession
]

{ #category : 'menu' }
GtLWorkSessionAction class >> menuGroupNamed: aSymbol [
	"The group named aSymbol at its place among menuGroups, for a kind as for an action of the work session itself."

	| anIndex |
	anIndex := self menuGroups findFirst: [ :each | each key = aSymbol ].
	anIndex = 0 ifTrue: [ anIndex := self menuGroups size + 1 ].
	^ BrMenuItemGroupConfiguration new
		name: aSymbol;
		priority: anIndex * 10
]

{ #category : 'menu' }
GtLWorkSessionAction class >> menuGroups [
	"The groups of the Lifecycle and Actions menus in their order, with the kinds of each: the Lifecycle kinds first, then the Actions menu's. A group without kinds holds only actions of the work session itself (menuGroupNamed:)."

	^ {#Image -> #(#startImage #startWithWindow #stopImage #killImage #shutdown).
		#Processes -> #(#interruptImage #suspendRestoredProcesses).
		#Code -> #(#gatherChanges #applyGatheredChanges #syncChanges).
		#Installation
			-> #(#refreshImage #updateImage #changeCodeSync #reallocatePorts #startMcpServer).
		#Removal -> #(#delete #deleteWithAgentFolder).
		#Operation -> #().
		#Agent
			-> #(#launchAgent #resumeAgent #continueFromStopped #retry #stopAgent #answerPermission #resumeAfterSelfUpdate #refreshConfiguration).
		#Worlds -> #(#openWorld #closeWorlds).
		#Problems -> #(#debugStartup #openFolder)}
]

{ #category : 'constants' }
GtLWorkSessionAction class >> menuPriorityBase [
	^ 100
]

{ #category : 'converting' }
GtLWorkSessionAction >> asDisabledPhlowAction [
	"A refused kind: a disabled item with a few words why (shortRefusalReason); a submenu item cannot be disabled."

	^ (self describeMenuItem: GtPhlowAction noAction button)
		menuDisable: [ true ];
		menuItemPreview: (self shortRefusalReason ifNil: [ '' ]);
		action: [ :anElement |  ];
		yourself

]

{ #category : 'converting' }
GtLWorkSessionAction >> asPhlowAction [
	^ self asPhlowActionRequestedBy: 'actions menu'
]

{ #category : 'converting' }
GtLWorkSessionAction >> asPhlowActionRequestedBy: aRequesterName [
	"An item of a work session menu, performed from the menu's host element (the header, the inspector). A refused kind is a disabled item with a few words why, the only grey words of my items; an allowed one is a submenu with its plan (GtLWorkSessionActionPlanElement), as a menu item has no tooltip. The icon says what a click does (menuBehaviour): play runs at once, playinspect runs and opens a page, none pins the submenu so the user runs the plan from there, as GT's refactorings do (pinning replaces the item's own action), and its label ends with …."

	| aPhlowAction |
	self isAllowed ifFalse: [ ^ self asDisabledPhlowAction ].
	aPhlowAction := self
			describeMenuItem: (GtPhlowAction noAction dropdown
					content: [ :anActionElement :aHostElement :aMenu | 
						GtLWorkSessionActionPlanElement new
							action: self
							requester: aRequesterName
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
GtLWorkSessionAction >> confirm: aPlannedOperation [
	"Submits the operation that was shown, not a new one."

	^ workSession submit: aPlannedOperation
]

{ #category : 'converting' }
GtLWorkSessionAction >> describeMenuItem: aPhlowAction [
	^ aPhlowAction
		icon: self menuIcon;
		label: self menuLabel;
		id: self menuItemId;
		target: GtLWorkSessionActionTarget;
		priority: self menuPriority;
		menuItemGroup: self menuItemGroup;
		yourself
]

{ #category : 'views' }
GtLWorkSessionAction >> gtPlanFor: aView [
	<gtView>
	^ aView forward
		title: 'Plan';
		priority: 5;
		question: 'What would this action do now, step by step, and does it ask before it runs?';
		object: [ self plan ];
		view: #gtPlanFor:
]

{ #category : 'testing' }
GtLWorkSessionAction >> isAllowed [
	^ self refusalReason isNil
]

{ #category : 'accessing' }
GtLWorkSessionAction >> key [
	^ kind key
]

{ #category : 'accessing' }
GtLWorkSessionAction >> kind [
	^ kind
]

{ #category : 'accessing' }
GtLWorkSessionAction >> label [
	^ kind label
]

{ #category : 'menu' }
GtLWorkSessionAction >> menuBehaviour [
	"What a click on my menu item does: #runs runs me, #opensAPage runs my kind's own user action and opens its page (the gathered changes, the sync choice), #showsItsPlan pins the submenu with my plan, because my kind asks for it or my plan loses work."

	^ menuBehaviour
		ifNil: [ menuBehaviour := (kind showsItsPlan or: [ self needsConfirmation ])
					ifTrue: [ #showsItsPlan ]
					ifFalse: [ kind hasUserAction ifTrue: [ #opensAPage ] ifFalse: [ #runs ] ] ]

]

{ #category : 'menu' }
GtLWorkSessionAction >> menuBehaviourText [
	"What a click on my menu item does, as the Actions view says it; nothing while I am refused, as my item is then disabled."

	self isAllowed ifFalse: [ ^ '' ].
	^ {#runs -> 'runs at once'.
		#opensAPage -> 'runs, opens its page'.
		#showsItsPlan -> 'shows its plan first'} asDictionary at: self menuBehaviour

]

{ #category : 'menu' }
GtLWorkSessionAction >> menuIcon [
	^ BrGlamorousVectorIcons perform: self menuIconName
]

{ #category : 'menu' }
GtLWorkSessionAction >> menuIconName [
	^ {#runs -> #play.
		#opensAPage -> #playinspect.
		#showsItsPlan -> #empty} asDictionary at: self menuBehaviour

]

{ #category : 'menu' }
GtLWorkSessionAction >> menuItemGroup [
	^ self class
		menuGroupNamed: (self class menuGroups
				detect: [ :each | each value includes: kind key ]
				ifNone: [ #Other -> #() ]) key
]

{ #category : 'menu' }
GtLWorkSessionAction >> menuItemId [
	^ (#'work-session-action-' , kind key) asSymbol
]

{ #category : 'menu' }
GtLWorkSessionAction >> menuLabel [
	"My label in the menus: an allowed item that shows its plan first ends with GT's …, as an item that opens more before it acts does."

	^ (self isAllowed and: [ self menuBehaviour = #showsItsPlan ])
		ifTrue: [ self label , '…' ]
		ifFalse: [ self label ]
]

{ #category : 'menu' }
GtLWorkSessionAction >> menuPriority [
	^ self class menuPriorityBase + (workSession workbench registry kinds indexOf: kind)
]

{ #category : 'testing' }
GtLWorkSessionAction >> needsConfirmation [
	"The plan decides: an allowed operation whose plan deletes or loses work is shown and confirmed first."

	^ self isAllowed and: [ self plan needsConfirmation ]
]

{ #category : 'actions' }
GtLWorkSessionAction >> performFrom: anElement requestedBy: aRequesterName [
	"An operation whose plan deletes or loses work opens that plan, with Run, in the next pane, as GT shows a refactoring's changes before they are applied; any other runs the kind's own user action, or submits the plan it was decided on."

	^ GtLOperationRequester
		value: aRequesterName
		during: [ | aPlan |
			aPlan := self plan.
			aPlan needsConfirmation
				ifTrue: [ anElement phlow spawnObject: aPlan.
					aPlan ]
				ifFalse: [ self submitPlan: aPlan from: anElement ] ]
]

{ #category : 'accessing' }
GtLWorkSessionAction >> plan [
	"The operation the action would submit, with its steps built and not submitted."

	| anOperation |
	anOperation := workSession
			newOperation: kind key
			building: [ :theOperation | 
				kind
					addStepsTo: theOperation
					for: workSession
					with: (kind defaultArgumentsFor: workSession) ].
	[ anOperation buildSteps ]
		on: Error
		do: [ :anError | anOperation refuse: 'the steps cannot be built: ' , anError messageText ].
	^ anOperation
]

{ #category : 'printing' }
GtLWorkSessionAction >> printOn: aStream [
	aStream nextPutAll: self label.
	self refusalReason
		ifNotNil: [ :aReason | aStream nextPutAll: ' (refused: ' , aReason , ')' ]
]

{ #category : 'accessing' }
GtLWorkSessionAction >> refusalReason [
	"Nil when the queue would admit the kind now. The admission gate in its order: lease (its state as last checked; the queue reads the file again), state and conditions, capacity (without reserving a place)."

	| aWorkbench |
	aWorkbench := workSession workbench.
	aWorkbench readOnlyReason ifNotNil: [ :aReason | ^ aReason ].
	(workSession status refusalReasonFor: kind key)
		ifNotNil: [ :aReason | ^ aReason ].
	(aWorkbench registry startsImage: kind key) ifFalse: [ ^ nil ].
	^ aWorkbench capacity fullReason
]

{ #category : 'menu' }
GtLWorkSessionAction >> runsOnClick [
	^ self isAllowed and: [ self menuBehaviour ~= #showsItsPlan ]

]

{ #category : 'initialization' }
GtLWorkSessionAction >> setKind: aKind workSession: aWorkSession [
	kind := aKind.
	workSession := aWorkSession
]

{ #category : 'menu' }
GtLWorkSessionAction >> shortRefusalReason [
	"A few words beside a disabled menu item, in the order of refusalReason's gate; nil when the kind is allowed."

	| aWorkbench |
	aWorkbench := workSession workbench.
	aWorkbench lease isWithdrawn ifTrue: [ ^ 'disabled' ].
	aWorkbench readOnlyReason ifNotNil: [ ^ 'read-only' ].
	(kind shortRefusalReasonIn: workSession status)
		ifNotNil: [ :aReason | ^ aReason ].
	^ self refusalReason ifNotNil: [ 'workbench full' ]
]

{ #category : 'private' }
GtLWorkSessionAction >> submitPlan: aPlan from: anElement [
	^ kind hasUserAction
		ifTrue: [ kind performOn: workSession from: anElement ]
		ifFalse: [ workSession submit: aPlan ]
]

{ #category : 'accessing' }
GtLWorkSessionAction >> whyNotText [
	"The refusal as the Actions view says it, beside the action's label and the badge that shows the state: in refusalReason's order, without both."

	self isAllowed ifTrue: [ ^ '' ].
	workSession workbench readOnlyReason ifNotNil: [ :aReason | ^ aReason ].
	^ (kind refusalReasonIn: workSession status inTheActionsRow: true)
		ifNil: [ self refusalReason ifNil: [ '' ] ]
]

{ #category : 'accessing' }
GtLWorkSessionAction >> workSession [
	^ workSession
]
