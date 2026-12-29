"
I am the plan submenu of an item of a work session's Lifecycle or Actions menu: what the operation would do, before anything runs.

A menu item has no tooltip, so an allowed item ({{gtMethod:GtLWorkSessionMenuItem>>#asPhlowActionRequestedBy:}}) opens me to show its plan ({{gtMethod:GtLWorkSessionMenuItem>>#plan}}): each step with its marker and intent. An item that shows its plan first (its kind asks for it, or its plan loses work) pins me on a click, so that the user reads the plan before running it.

My buttons do what a click on the item does ({{gtMethod:GtLWorkSessionMenuItem>>#menuBehaviour}}): Run and Run and inspect submit the very plan I show ({{gtMethod:GtLWorkSessionMenuItem>>#confirm:}}), never a new one; a kind with its own user action (the code policy choice) runs that action instead; Inspect plan opens the plan.

I build the plan once, when I open, in the scope of the menu that asked ({{gtClass:GtLOperationRequester}}), so the operation records who requested it. An item refused since the menu opened, or a plan whose steps cannot be built, shows only why.
"
Class {
	#name : 'GtLWorkSessionActionPlanElement',
	#superclass : 'BrVerticalPane',
	#instVars : [
		'action',
		'plan',
		'requester',
		'hostElement',
		'menu'
	],
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'initialization' }
GtLWorkSessionActionPlanElement >> action: aWorkSessionAction requester: aString hostElement: anElement menu: aMenu [
	"The plan is built in the requester's scope: an operation records who asked for it when it is made."

	action := aWorkSessionAction.
	requester := aString.
	hostElement := anElement.
	menu := aMenu.
	plan := GtLOperationRequester value: aString during: [ aWorkSessionAction plan ].
	self buildContent
]

{ #category : 'building' }
GtLWorkSessionActionPlanElement >> buildContent [
	self removeChildren.
	self addChild: (self newText: action label asRopedText bold).
	self refusalReason
		ifNotNil: [ :aReason | 
			self addChild: (self newText: ('Not allowed now: ' , aReason) asRopedText).
			^ self ].
	plan steps doWithIndex: [ :aStep :anIndex | self addChild: (self newStepRow: aStep at: anIndex) ].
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
GtLWorkSessionActionPlanElement >> newStepRow: aStep at: anIndex [
	| aText |
	aText := (anIndex printString , '. ' , aStep label) asRopedText.
	aStep markerText
		ifNotEmpty: [ :aMarker | aText append: ('  ' , aMarker) asRopedText bold ].
	aStep intent
		ifNotNil: [ :anIntent | 
			aText
				append: String cr asRopedText;
				append: (anIntent asRopedText foreground: GtLTextStyles hintColor) ].
	^ self newText: aText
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
	"Run does what a click on the item does: a kind with its own user action (Change agent image code) runs it and opens its page, any other submits the plan shown."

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
							action: [ self inspectPlan ]}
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
	aResult := action performFrom: hostElement requestedBy: requester.
	self hideMenu.
	^ aResult

]

{ #category : 'actions' }
GtLWorkSessionActionPlanElement >> submit [
	^ action confirm: plan
]
