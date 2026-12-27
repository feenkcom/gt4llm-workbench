"
I am the header of a category in the workbench's Sessions list, which groups the work sessions by category ({{gtClass:GtLWorkbenchListElement}}).

I show the category's name and the number of its work sessions, also when it is folded. The triangle, or a click on the name, folds or unfolds the category, and the workbench remembers the fold. A work session row dropped on me, also while folded, moves that work session into my category. Except on Uncategorised, where the work sessions without a category are, my menu button opens a {{gtClass:GtLWorkSessionCategoryEditorElement}} to rename or remove the category.
"
Class {
	#name : 'GtLWorkSessionCategoryHeaderElement',
	#superclass : 'BrHorizontalPane',
	#instVars : [
		'workbench',
		'category',
		'label',
		'editButton',
		'toggle'
	],
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'accessing' }
GtLWorkSessionCategoryHeaderElement >> category [
	^ category
]

{ #category : 'accessing' }
GtLWorkSessionCategoryHeaderElement >> categoryText [
	^ label text asString
]

{ #category : 'actions' }
GtLWorkSessionCategoryHeaderElement >> drop: theWorkSessions [
	theWorkSessions do: [ :each | workbench put: each intoCategory: category ]
]

{ #category : 'actions' }
GtLWorkSessionCategoryHeaderElement >> foldCategory: aBoolean [
	"aBoolean is what the user asks for, the opposite of what the header shows: the triangle has turned already when its action runs, a click on the name has not."

	workbench foldCategory: category collapsed: aBoolean
]

{ #category : 'initialization' }
GtLWorkSessionCategoryHeaderElement >> initialize [
	super initialize.
	self
		hMatchParent;
		vFitContent;
		alignCenterLeft;
		padding: (BlInsets
				top: 6
				left: 8
				bottom: 2
				right: 8).
	toggle := BrInlineExpanderElement new
			aptitude: BrGlamorousTriangleInCircleExpanderAptitude new;
			id: #'category-toggle';
			margin: (BlInsets right: 4);
			toggleAction: [ self foldCategory: toggle isExpanded not ].
	label := BrLabel new
			aptitude: (BrGlamorousLabelAptitude new
					bold;
					foreground: Color gray);
			hMatchParent.
	label
		when: BlClickEvent
		do: [ :anEvent | self foldCategory: toggle isExpanded ].
	self
		addChild: toggle;
		addChild: label.
	self addEventHandler: self newDropHandler
]

{ #category : 'accessing' }
GtLWorkSessionCategoryHeaderElement >> isCollapsedShown [
	^ toggle isExpanded not
]

{ #category : 'accessing' }
GtLWorkSessionCategoryHeaderElement >> nameElement [
	^ label
]

{ #category : 'building' }
GtLWorkSessionCategoryHeaderElement >> newDropHandler [
	^ BlDropHandler new
		acceptDomainObjectsSuchThat: [ :anObject | workbench notNil and: [ workbench workSessions includes: anObject ] ];
		whenDroppedDo: [ :anEvent | self drop: (anEvent items collect: [ :each | each domainObject ]) ]
]

{ #category : 'building' }
GtLWorkSessionCategoryHeaderElement >> newEditButton [
	^ BrButton new
		aptitude: BrGlamorousButtonWithIconAptitude
				+ (BrGlamorousWithExplicitDropdownAptitude
						handle: [ BrButton new
								aptitude: BrGlamorousButtonWithIconAptitude - BrGlamorousButtonExteriorAptitude;
								icon: BrGlamorousVectorIcons hamburger;
								yourself ]
						content: [ GtLWorkSessionCategoryEditorElement new
								workbench: workbench
								category: category ]);
		icon: BrGlamorousVectorIcons hamburger;
		label: 'Rename or remove the category';
		id: #'category-edit';
		beTinySize
]

{ #category : 'accessing' }
GtLWorkSessionCategoryHeaderElement >> toggleElement [
	^ toggle
]

{ #category : 'accessing' }
GtLWorkSessionCategoryHeaderElement >> workbench: aWorkbench group: anAssociation collapsed: aBoolean [
	"A folded category keeps the count of all its sessions."

	workbench := aWorkbench.
	category := anAssociation key.
	label text: category , ' (' , anAssociation value size printString , ')'.
	toggle expanded: aBoolean not.
	editButton ifNotNil: [ editButton removeFromParent ].
	editButton := nil.
	category = GtLWorkSessionCategories uncategorised
		ifFalse: [ editButton := self newEditButton.
			self addChild: editButton ]
]
