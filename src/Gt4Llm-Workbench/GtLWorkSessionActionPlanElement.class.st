"
I am the preview of an item of a work session's Lifecycle or Actions menu: what the operation would do, before anything runs.

A menu item has no tooltip, so an allowed item ({{gtMethod:GtLWorkSessionMenuItem>>#asPhlowActionRequestedBy:}}) opens me as its submenu. I show the item's label, its kind's description, a summary of its plan ({{gtMethod:GtLWorkSessionOperation>>#planSummaryText}}: the steps, the commit points, and whether you confirm it when you run it) and one line per loss; an item refused since the menu opened shows only why. The steps themselves are in Help and in Inspect plan. An item that shows its plan first (its kind asks for it, or its plan loses work) pins me on a click, so that the user reads the plan before running it.

My buttons do what a click on the item does ({{gtMethod:GtLWorkSessionMenuItem>>#menuBehaviour}}): Run and Run and inspect submit the very plan I show ({{gtMethod:GtLWorkSessionMenuItem>>#confirm:}}), never a new one; a kind with its own user action (the code policy choice) runs that action instead. Inspect plan opens the plan on its Plan view, and Help opens {{gtClass:GtLOperationHelp}} on the same plan.

The plan is the item's ({{gtMethod:GtLWorkSessionMenuItem>>#plan}}), built once in the scope of the menu that asked ({{gtClass:GtLOperationRequester}}), so the operation records who requested it.
"
Class {
	#name : 'GtLWorkSessionActionPlanElement',
	#superclass : 'BrVerticalPane',
	#instVars : [
		'action',
		'plan',
		'hostElement',
		'menu'
	],
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'initialization' }
GtLWorkSessionActionPlanElement >> action: aMenuItem hostElement: anElement menu: aMenu [
	"The plan is the menu item's own (GtLWorkSessionMenuItem>>#plan), the one that decided what a click on the item does."

	action := aMenuItem.
	hostElement := anElement.
	menu := aMenu.
	plan := aMenuItem plan.
	self buildContent
]

{ #category : 'building' }
GtLWorkSessionActionPlanElement >> buildContent [
	self removeChildren.
	self
		addChild: ((self newText: action label asRopedText bold) id: #'plan-label').
	action description
		ifNotNil: [ :aDescription | 
			self
				addChild: ((self newText: aDescription asRopedText) id: #'plan-description') ].
	self refusalReason
		ifNotNil: [ :aReason | 
			self
				addChild: ((self newText: ('Not allowed now: ' , aReason) asRopedText) id: #'plan-refusal').
			^ self ].
	self
		addChild: ((self
				newText: (plan planSummaryText asRopedText foreground: GtLTextStyles hintColor))
				id: #'plan-summary').
	plan lossTexts
		do: [ :each | self addChild: ((self newText: ('Loses ' , each) asRopedText) id: #'plan-loss') ].
	self addChild: self newToolbar
]

{ #category : 'actions' }
GtLWorkSessionActionPlanElement >> hideMenu [
	menu ifNotNil: [ :aMenu | BlTaskAction enqueueElement: hostElement action: [ aMenu hideAll ] ]
]

{ #category : 'initialization' }
GtLWorkSessionActionPlanElement >> initialize [
	super initialize.
	self
		hExact: 440;
		vFitContent;
		padding: (BlInsets all: 10);
		cellSpacing: 6
]

{ #category : 'actions' }
GtLWorkSessionActionPlanElement >> inspectPlan [
	hostElement phlow spawnObject: plan.
	self hideMenu.
	^ plan
]

{ #category : 'building' }
GtLWorkSessionActionPlanElement >> newButton: aLabel icon: anIcon id: anId action: aBlock [
	^ BrButton new
		aptitude: BrGlamorousButtonWithIconAndLabelAptitude new;
		icon: anIcon;
		label: aLabel;
		id: anId;
		action: aBlock
]

{ #category : 'building' }
GtLWorkSessionActionPlanElement >> newText: aText [
	^ BrEditor new
		aptitude: BrGlamorousRegularEditorAptitude new;
		beReadOnlyWithoutSelection;
		hMatchParent;
		vFitContent;
		text: aText
]

{ #category : 'building' }
GtLWorkSessionActionPlanElement >> newToolbar [
	"Run does what a click on the item does: a kind with its own user action (Change agent image code) runs it and opens its page, any other submits the plan shown. Help explains that plan, step by step."

	| theButtons |
	theButtons := action menuBehaviour = #opensAPage
			ifTrue: [ {self
						newButton: 'Run'
						icon: BrGlamorousVectorIcons playinspect
						id: #'plan-run'
						action: [ self runUserAction ]} ]
			ifFalse: [ {self
						newButton: 'Run'
						icon: BrGlamorousVectorIcons play
						id: #'plan-run'
						action: [ self run ].
					self
						newButton: 'Run and inspect'
						icon: BrGlamorousVectorIcons playinspect
						id: #'plan-run-and-inspect'
						action: [ self runAndInspect ]} ].
	^ BrHorizontalPane new
		hMatchParent;
		vFitContent;
		cellSpacing: 6;
		padding: (BlInsets top: 4);
		addChildren: theButtons
				, {self
							newButton: 'Inspect plan'
							icon: BrGlamorousVectorIcons inspect
							id: #'plan-inspect'
							action: [ self inspectPlan ].
						self
							newButton: 'Help'
							icon: BrGlamorousVectorIcons help
							id: #'plan-help'
							action: [ self openHelp ]}
]

{ #category : 'actions' }
GtLWorkSessionActionPlanElement >> openHelp [
	| aHelp |
	aHelp := GtLOperationHelp menuItem: action plan: plan.
	hostElement phlow spawnObject: aHelp.
	self hideMenu.
	^ aHelp
]

{ #category : 'accessing' }
GtLWorkSessionActionPlanElement >> plan [
	^ plan
]

{ #category : 'accessing' }
GtLWorkSessionActionPlanElement >> refusalReason [
	^ action refusalReason ifNil: [ plan isRefused ifTrue: [ plan refusalReason ] ifFalse: [ nil ] ]
]

{ #category : 'actions' }
GtLWorkSessionActionPlanElement >> run [
	| anOperation |
	anOperation := self submit.
	self hideMenu.
	^ anOperation
]

{ #category : 'actions' }
GtLWorkSessionActionPlanElement >> runAndInspect [
	| anOperation |
	anOperation := self submit.
	hostElement phlow spawnObject: anOperation.
	self hideMenu.
	^ anOperation
]

{ #category : 'actions' }
GtLWorkSessionActionPlanElement >> runUserAction [
	| aResult |
	aResult := action performFrom: hostElement requestedBy: action requester.
	self hideMenu.
	^ aResult
]

{ #category : 'actions' }
GtLWorkSessionActionPlanElement >> submit [
	^ action confirm: plan
]
