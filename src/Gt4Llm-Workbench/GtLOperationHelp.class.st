"
I am the explanation of one operation a person can ask of a work session: what its kind does, when it is allowed, what a click on its menu item does now, and the steps of the plan it would run.

The Help button of a menu item's preview opens me ({{gtClass:GtLWorkSessionActionPlanElement}}) on the plan that preview shows, the same object ({{gtMethod:GtLWorkSessionMenuItem>>#plan}}): what I explain and what Run submits are one plan. My Help view says the kind's description ({{gtMethod:GtLOperationKind>>#description}}), its gate and what a click does; my Steps view numbers the steps with their intents ({{gtClass:GtLPlanStepsElement}}); my action Inspect plan opens that plan. I run nothing: running stays in the preview.
"
Class {
	#name : 'GtLOperationHelp',
	#superclass : 'Object',
	#instVars : [
		'menuItem',
		'plan'
	],
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'instance creation' }
GtLOperationHelp class >> menuItem: aMenuItem plan: anOperation [
	^ self new setMenuItem: aMenuItem plan: anOperation
]

{ #category : 'views' }
GtLOperationHelp >> gtHelpFor: aView [
	<gtView>
	^ aView textEditor
		title: 'Help';
		priority: 1;
		question: 'What does this operation do, when is it allowed, and what does a click on its menu item do now?';
		text: [ self helpText ]
]

{ #category : 'actions' }
GtLOperationHelp >> gtInspectPlanActionFor: anAction [
	<gtAction>
	^ anAction button
		icon: BrGlamorousVectorIcons inspect;
		label: 'Inspect plan';
		tooltip: 'Inspect the plan this help explains';
		id: #'help-inspect-plan';
		priority: 1;
		action: [ :aButton | aButton phlow spawnObject: plan ]
]

{ #category : 'printing' }
GtLOperationHelp >> gtInspectorTitleString [
	"The title of my inspector pane: Help on the item's label, without my class name."

	^ self printString
]

{ #category : 'views' }
GtLOperationHelp >> gtStepsFor: aView [
	<gtView>
	^ aView explicit
		title: 'Steps';
		priority: 2;
		question: 'Which steps would the plan run now, in order, and what does each do?';
		stencil: [ (GtLPlanStepsElement new
				padding: (BlInsets all: 10);
				operation: plan) asScrollableElement ]
]

{ #category : 'accessing' }
GtLOperationHelp >> helpText [
	"The kind's description, then when it is allowed, whether it is allowed now, what a click on its menu item does, and the plan in one line with what it loses."

	| aText |
	aText := menuItem label asRopedText bold.
	aText append: (String cr , String cr) asRopedText.
	menuItem description
		ifNotNil: [ :aDescription | aText append: (aDescription , String cr , String cr) asRopedText ].
	self rows
		do: [ :each | 
			aText
				append: (each key , ': ') asRopedText bold;
				append: (each value , String cr) asRopedText ].
	^ aText
]

{ #category : 'accessing' }
GtLOperationHelp >> menuItem [
	^ menuItem
]

{ #category : 'accessing' }
GtLOperationHelp >> plan [
	^ plan
]

{ #category : 'printing' }
GtLOperationHelp >> printOn: aStream [
	aStream
		nextPutAll: 'Help on ';
		nextPutAll: menuItem label
]

{ #category : 'accessing' }
GtLOperationHelp >> rows [
	"What the Help view says after the description, as label -> text."

	^ {'Allowed in' -> menuItem kind gateText.
		'Now'
			-> (menuItem refusalReason
					ifNil: [ 'allowed; a click on its menu item ' , menuItem menuBehaviourText ]
					ifNotNil: [ :aReason | 'not allowed: ' , aReason ]).
		'Plan' -> plan planSummaryText}
		, (plan lossTexts collect: [ :each | 'Loses' -> each ])
]

{ #category : 'initialization' }
GtLOperationHelp >> setMenuItem: aMenuItem plan: anOperation [
	menuItem := aMenuItem.
	plan := anOperation
]
