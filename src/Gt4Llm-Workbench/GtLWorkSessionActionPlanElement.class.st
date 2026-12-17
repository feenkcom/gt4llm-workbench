"
I am the submenu of a work session's menu item: the steps of the plan of a GtLWorkSessionAction, with their markers and intents, and buttons that do what a click on the item does (GtLWorkSessionAction>>#menuBehaviour): Run and Run and inspect submit the plan I show, never a new one, and a kind with its own user action runs it instead; Inspect plan opens the plan. I build the plan once; a plan that cannot be built, or an action refused since the menu opened, shows only why.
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
				append: (anIntent asRopedText foreground: Color gray) ].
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
	"Run does what a click on the item does: a kind with its own user action (Change workbench code) runs it and opens its page, any other submits the plan shown."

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
