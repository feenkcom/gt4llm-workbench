"
I edit the workbench's categories in a dropdown: without a category I add a new one; with one I rename or remove it. I show why a name is refused (empty, taken, Uncategorised) instead of changing anything.
"
Class {
	#name : 'GtLSessionCategoryEditorElement',
	#superclass : 'BrVerticalPane',
	#instVars : [
		'workbench',
		'category',
		'editor',
		'problemLabel'
	],
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'actions' }
GtLSessionCategoryEditorElement >> add [
	self apply: [ workbench addCategory: self typedName ] checking: self typedName
]

{ #category : 'actions' }
GtLSessionCategoryEditorElement >> apply: aBlock checking: aName [
	(workbench categories problemsWithName: aName)
		ifNotEmpty: [ :theProblems | ^ problemLabel text: theProblems first ].
	aBlock value ifNotNil: [ :aRefusal | ^ problemLabel text: aRefusal ].
	self close
]

{ #category : 'actions' }
GtLSessionCategoryEditorElement >> close [
	self fireEvent: BrDropdownHideWish new
]

{ #category : 'initialization' }
GtLSessionCategoryEditorElement >> initialize [
	super initialize.
	self
		fitContent;
		padding: (BlInsets all: 8).
	editor := BrEditor new
			aptitude: BrGlamorousRegularEditorAptitude;
			id: #'category-name-editor';
			hExact: 200;
			vFitContent;
			text: ''.
	problemLabel := BrLabel new
			aptitude: (BrGlamorousLabelAptitude new foreground: Color red);
			id: #'category-problem';
			text: ''
]

{ #category : 'building' }
GtLSessionCategoryEditorElement >> newButton: aLabel id: anId action: aBlock [
	^ BrButton new
		aptitude: BrGlamorousButtonWithLabelAptitude;
		label: aLabel;
		id: anId;
		margin: (BlInsets right: 4);
		action: aBlock
]

{ #category : 'building' }
GtLSessionCategoryEditorElement >> newButtons [
	| aBar |
	aBar := BrHorizontalPane new
			fitContent;
			margin: (BlInsets top: 4).
	category
		ifNil: [ aBar
				addChild: (self
						newButton: 'Add'
						id: #'category-add'
						action: [ self add ]) ]
		ifNotNil: [ aBar
				addChild: (self
						newButton: 'Rename'
						id: #'category-rename'
						action: [ self rename ]);
				addChild: (self
						newButton: 'Remove'
						id: #'category-remove'
						action: [ self remove ]) ].
	^ aBar
]

{ #category : 'accessing' }
GtLSessionCategoryEditorElement >> problemText [
	^ problemLabel text asString
]

{ #category : 'actions' }
GtLSessionCategoryEditorElement >> remove [
	(workbench removeCategory: category)
		ifNotNil: [ :aRefusal | ^ problemLabel text: aRefusal ].
	self close
]

{ #category : 'actions' }
GtLSessionCategoryEditorElement >> rename [
	self typedName = category ifTrue: [ ^ self close ].
	self
		apply: [ workbench renameCategory: category to: self typedName ]
		checking: self typedName
]

{ #category : 'accessing' }
GtLSessionCategoryEditorElement >> typedName [
	^ editor text asString trimBoth
]

{ #category : 'accessing' }
GtLSessionCategoryEditorElement >> workbench: aWorkbench category: aNameOrNil [
	workbench := aWorkbench.
	category := aNameOrNil.
	editor text: (aNameOrNil ifNil: [ '' ]).
	self removeChildren.
	self
		addChildren: {editor.
				self newButtons.
				problemLabel}
]
