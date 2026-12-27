"
I am the small form, in a dropdown, that adds, renames or removes a category of the workbench's Sessions list.

Opened without a category (the Add category button of {{gtClass:GtLWorkbenchListElement}}) I add one; opened on a category (from its header, {{gtClass:GtLWorkSessionCategoryHeaderElement}}) I rename or remove it. A name that is refused (empty, taken, or Uncategorised: {{gtMethod:GtLWorkSessionCategories>>#problemsWithName:}}), or a change the workbench refuses ({{gtMethod:GtLWorkbench>>#changeCategories:}}, for instance in a workbench image that may not write), shows why under the buttons and changes nothing; otherwise the change is written and I close.
"
Class {
	#name : 'GtLWorkSessionCategoryEditorElement',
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
GtLWorkSessionCategoryEditorElement >> add [
	self apply: [ workbench addCategory: self typedName ] checking: self typedName
]

{ #category : 'actions' }
GtLWorkSessionCategoryEditorElement >> apply: aBlock checking: aName [
	(workbench categories problemsWithName: aName)
		ifNotEmpty: [ :theProblems | ^ problemLabel text: theProblems first ].
	aBlock value ifNotNil: [ :aRefusal | ^ problemLabel text: aRefusal ].
	self close
]

{ #category : 'actions' }
GtLWorkSessionCategoryEditorElement >> close [
	self fireEvent: BrDropdownHideWish new
]

{ #category : 'initialization' }
GtLWorkSessionCategoryEditorElement >> initialize [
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
GtLWorkSessionCategoryEditorElement >> newButton: aLabel id: anId action: aBlock [
	^ BrButton new
		aptitude: BrGlamorousButtonWithLabelAptitude;
		label: aLabel;
		id: anId;
		margin: (BlInsets right: 4);
		action: aBlock
]

{ #category : 'building' }
GtLWorkSessionCategoryEditorElement >> newButtons [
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
GtLWorkSessionCategoryEditorElement >> problemText [
	^ problemLabel text asString
]

{ #category : 'actions' }
GtLWorkSessionCategoryEditorElement >> remove [
	(workbench removeCategory: category)
		ifNotNil: [ :aRefusal | ^ problemLabel text: aRefusal ].
	self close
]

{ #category : 'actions' }
GtLWorkSessionCategoryEditorElement >> rename [
	self typedName = category ifTrue: [ ^ self close ].
	self
		apply: [ workbench renameCategory: category to: self typedName ]
		checking: self typedName
]

{ #category : 'accessing' }
GtLWorkSessionCategoryEditorElement >> typedName [
	^ editor text asString trimBoth
]

{ #category : 'accessing' }
GtLWorkSessionCategoryEditorElement >> workbench: aWorkbench category: aNameOrNil [
	workbench := aWorkbench.
	category := aNameOrNil.
	editor text: (aNameOrNil ifNil: [ '' ]).
	self removeChildren.
	self
		addChildren: {editor.
				self newButtons.
				problemLabel}
]
