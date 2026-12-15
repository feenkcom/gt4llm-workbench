"
I am the header of a category in the workbench's grouped list of work sessions: a triangle that folds and unfolds its work sessions (a click on the name does it too), its name and number of work sessions, a drop target for dragged rows, also when folded, and (except for Uncategorised) a dropdown to rename or remove the category.
"
Class {
	#name : 'GtLSessionCategoryHeaderElement',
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
GtLSessionCategoryHeaderElement >> category [
	^ category
]

{ #category : 'accessing' }
GtLSessionCategoryHeaderElement >> categoryText [
	^ label text asString
]

{ #category : 'actions' }
GtLSessionCategoryHeaderElement >> drop: theWorkSessions [
	theWorkSessions do: [ :each | workbench put: each intoCategory: category ]
]

{ #category : 'actions' }
GtLSessionCategoryHeaderElement >> foldCategory: aBoolean [
	"aBoolean is what the user asks for, the opposite of what the header shows: the triangle has turned already when its action runs, a click on the name has not."

	workbench foldCategory: category collapsed: aBoolean
]

{ #category : 'initialization' }
GtLSessionCategoryHeaderElement >> initialize [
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
GtLSessionCategoryHeaderElement >> isCollapsedShown [
	^ toggle isExpanded not
]

{ #category : 'accessing' }
GtLSessionCategoryHeaderElement >> nameElement [
	^ label
]

{ #category : 'building' }
GtLSessionCategoryHeaderElement >> newDropHandler [
	^ BlDropHandler new
		acceptDomainObjectsSuchThat: [ :anObject | workbench notNil and: [ workbench workSessions includes: anObject ] ];
		whenDroppedDo: [ :anEvent | self drop: (anEvent items collect: [ :each | each domainObject ]) ]
]

{ #category : 'building' }
GtLSessionCategoryHeaderElement >> newEditButton [
	^ BrButton new
		aptitude: BrGlamorousButtonWithIconAptitude
				+ (BrGlamorousWithExplicitDropdownAptitude
						handle: [ BrButton new
								aptitude: BrGlamorousButtonWithIconAptitude - BrGlamorousButtonExteriorAptitude;
								icon: BrGlamorousVectorIcons hamburger;
								yourself ]
						content: [ GtLSessionCategoryEditorElement new
								workbench: workbench
								category: category ]);
		icon: BrGlamorousVectorIcons hamburger;
		label: 'Rename or remove the category';
		id: #'category-edit';
		beTinySize
]

{ #category : 'accessing' }
GtLSessionCategoryHeaderElement >> toggleElement [
	^ toggle
]

{ #category : 'accessing' }
GtLSessionCategoryHeaderElement >> workbench: aWorkbench group: anAssociation collapsed: aBoolean [
	"A folded category keeps the count of all its sessions."

	workbench := aWorkbench.
	category := anAssociation key.
	label text: category , ' (' , anAssociation value size printString , ')'.
	toggle expanded: aBoolean not.
	editButton ifNotNil: [ editButton removeFromParent ].
	editButton := nil.
	category = GtLSessionCategories uncategorised
		ifFalse: [ editButton := self newEditButton.
			self addChild: editButton ]
]
