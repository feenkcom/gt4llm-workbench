"
I am one entry of a work session's Lifecycle or Actions menu: one operation kind offered to a person, with why it is refused now when it is.

{{gtMethod:GtLWorkSession>>#menuItems}} makes one of me per kind that a state can allow and a menu offers, allowed now or not. A refused kind is a disabled item with a few words why ({{gtMethod:GtLWorkSessionMenuItem>>#shortRefusalReason}}, in the order of the gate: the lease, a read-only workbench, the state and conditions, the running limit). An allowed one is a submenu with its plan ({{gtMethod:GtLWorkSessionMenuItem>>#plan}}: the operation it would submit, planned and not submitted), and a click does what {{gtMethod:GtLWorkSessionMenuItem>>#menuBehaviour}} says: runs it, opens the kind's own page (the code policy choice), or first shows the plan, as for a kind that deletes or a plan that loses work, the way GT previews a refactoring.

Confirming submits the operation that was shown, not a new one, with the digest of its plan ({{gtMethod:GtLWorkSessionMenuItem>>#confirm:}}), so what runs is what the person saw; a click that runs at once confirms nothing. The work session's Menu items view lists my instances with what each does or why it is refused.
"
Class {
	#name : 'GtLWorkSessionMenuItem',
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
GtLWorkSessionMenuItem class >> kind: aKind workSession: aWorkSession [
	^ self new setKind: aKind workSession: aWorkSession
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
	"The groups of the Lifecycle and Actions menus in their order, with the kinds of each: the Lifecycle kinds first, then the Actions menu's. A group without kinds holds only actions of the work session itself (menuGroupNamed:)."

	^ {#Image
			-> #(#startImage #startWithAGtWindow #stopImage #stopWithoutSaving #killImage #shutdown).
		#Processes -> #(#interruptImage #suspendRestoredProcesses).
		#Installation
			-> #(#refreshImage #updateImage #changeCodePolicy #reallocatePorts #startMcpServer).
		#Removal -> #(#delete #deleteWithAgentFolder).
		#Operation -> #().
		#Agent
			-> #(#newConversation #continueConversation #startAndContinue #retry #stopAgent #answerAgent #resumeAfterSelfUpdate #refreshConfiguration).
		#Worlds -> #(#openAGtWindow #closeWorlds).
		#Problems -> #(#debugStartup #openFolder)}
]

{ #category : 'constants' }
GtLWorkSessionMenuItem class >> menuPriorityBase [
	^ 100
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
GtLWorkSessionMenuItem >> confirm: aPlannedOperation [
	"Submits the operation that was shown, not a new one, with the digest of its plan: the person who pressed Run confirmed it."

	^ workSession submissions
		submit: aPlannedOperation
		confirmed: aPlannedOperation plan digest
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
	^ kind label
]

{ #category : 'menu' }
GtLWorkSessionMenuItem >> menuBehaviour [
	"What a click on my menu item does: #runs runs me, #opensAPage runs my kind's own user action and opens its page (the code policy choice), #showsItsPlan pins the submenu with my plan, because my kind asks for it or my plan loses work."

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
	^ {#runs -> #play.
		#opensAPage -> #playinspect.
		#showsItsPlan -> #empty} asDictionary at: self menuBehaviour

]

{ #category : 'menu' }
GtLWorkSessionMenuItem >> menuItemGroup [
	^ self class
		menuGroupNamed: (self class menuGroups
				detect: [ :each | each value includes: kind key ]
				ifNone: [ #Other -> #() ]) key
]

{ #category : 'menu' }
GtLWorkSessionMenuItem >> menuItemId [
	^ (#'work-session-action-' , kind key) asSymbol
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

{ #category : 'actions' }
GtLWorkSessionMenuItem >> performFrom: anElement requestedBy: aRequesterName [
	"An operation whose plan is destructive or loses work opens that plan, with Run, in the next pane, as GT shows a refactoring's changes before they are applied; any other runs the kind's own user action, or submits the plan it was decided on."

	^ GtLOperationRequester
		value: aRequesterName
		during: [ | aPlan |
			aPlan := self plan.
			aPlan plan needsConfirmation
				ifTrue: [ anElement phlow spawnObject: aPlan.
					aPlan ]
				ifFalse: [ self submitPlan: aPlan from: anElement ] ]
]

{ #category : 'planning' }
GtLWorkSessionMenuItem >> plan [
	"The operation the action would submit, with its steps planned and not submitted."

	| anOperation |
	anOperation := workSession
			newOperation: kind key
			with: (kind defaultArgumentsFor: workSession).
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

{ #category : 'printing' }
GtLWorkSessionMenuItem >> printOn: aStream [
	aStream nextPutAll: self label.
	self refusalReason
		ifNotNil: [ :aReason | aStream nextPutAll: ' (refused: ' , aReason , ')' ]
]

{ #category : 'accessing' }
GtLWorkSessionMenuItem >> refusalReason [
	"Nil when the submissions would admit the kind now. The admission gate in its order: lease (its state as last checked; the submissions read the file again), state and conditions, running limit (without reserving a place)."

	| aWorkbench |
	aWorkbench := workSession workbench.
	aWorkbench readOnlyReason ifNotNil: [ :aReason | ^ aReason ].
	(workSession status refusalReasonFor: kind key)
		ifNotNil: [ :aReason | ^ aReason ].
	(aWorkbench registry startsImage: kind key) ifFalse: [ ^ nil ].
	^ aWorkbench imageRunningLimit refusalFor: nil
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

{ #category : 'menu' }
GtLWorkSessionMenuItem >> shortRefusalReason [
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
GtLWorkSessionMenuItem >> submitPlan: aPlan from: anElement [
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
