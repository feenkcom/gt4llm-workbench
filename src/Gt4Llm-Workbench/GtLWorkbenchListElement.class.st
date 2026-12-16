"
I am the fixed narrow list of work sessions, grouped by the workbench's categories (Uncategorised last); a folded category shows its header only. Selecting a row spawns the work session tool in the next pane, so several work sessions can be open side by side; a row dragged onto a category header moves its work session there, and Add category adds one (disabled, with the reason, while the workbench is read-only). When the list is rebuilt (a create, a delete, a fold), the selection follows its work session, never its index, and opens nothing.
"
Class {
	#name : 'GtLWorkbenchListElement',
	#superclass : 'BrVerticalPane',
	#instVars : [
		'workbench',
		'countLabel',
		'list',
		'problemLabel',
		'collapsed'
	],
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'accessing' }
GtLWorkbenchListElement class >> listWidth [
	^ 320
]

{ #category : 'accessing' }
GtLWorkbenchListElement >> categoriesProblemText [
	^ problemLabel isVisible ifTrue: [ problemLabel text asString ] ifFalse: [ '' ]
]

{ #category : 'building' }
GtLWorkbenchListElement >> dragItemFor: aRow [
	^ BlDragItem new
		sourceElement: aRow;
		domainObject: aRow workSession;
		stencil: [ BrLabel new
				aptitude: BrGlamorousLabelAptitude;
				padding: (BlInsets all: 4);
				background: Color white;
				text: aRow workSession title ]
]

{ #category : 'accessing' }
GtLWorkbenchListElement >> headers [
	^ (list query // GtLSessionCategoryHeaderElement) all
]

{ #category : 'initialization' }
GtLWorkbenchListElement >> initialize [
	super initialize.
	collapsed := Set new.
	self
		hExact: self class listWidth;
		vMatchParent;
		background: Color white.
	countLabel := BrLabel new
			aptitude: (BrGlamorousLabelAptitude new
					bold;
					foreground: Color gray);
			margin: (BlInsets all: 8);
			hMatchParent;
			text: ''.
	problemLabel := self newProblemLabel.
	list := BrGroupedList new
			matchParent;
			headerElementStencil: [ GtLSessionCategoryHeaderElement new ];
			headerDataBinder: [ :aHeader :aGroup | 
				aHeader
					workbench: workbench
					group: aGroup domainObject
					collapsed: (collapsed includes: aGroup domainObject key) ];
			when: BrSelectionChanged do: [ :anEvent | self onSelectionChanged: anEvent ].
	self
		addChildren: {BrHorizontalPane new
					hMatchParent;
					vFitContent;
					alignCenterLeft;
					addChildren: {countLabel.
							self newAddCategoryButton};
					yourself.
				problemLabel.
				list}
]

{ #category : 'updating' }
GtLWorkbenchListElement >> isOpenBesideRequest: aSelectionEvent [
	"A shift-click keeps the work sessions already open and adds the selected one after them."

	^ aSelectionEvent sourceEvent
		ifNil: [ false ]
		ifNotNil: [ :anEvent | anEvent isUIEvent and: [ anEvent modifiers isShift ] ]
]

{ #category : 'testing' }
GtLWorkbenchListElement >> isReselection: aSelectionEvent [
	^ aSelectionEvent sourceEvent
		ifNil: [ false ]
		ifNotNil: [ :anEvent | anEvent source == self ]
]

{ #category : 'accessing' }
GtLWorkbenchListElement >> list [
	^ list
]

{ #category : 'building' }
GtLWorkbenchListElement >> newAddCategoryButton [
	"Labelled, so it does not read as a new session; disabled, with the reason under it, while the categories cannot change (updateItems)."

	^ BrButton new
		aptitude: BrGlamorousButtonWithIconAndLabelAptitude
				+ (BrGlamorousWithExplicitDropdownAptitude
						handle: [ BrButton new
								aptitude: BrGlamorousButtonWithIconAndLabelAptitude - BrGlamorousButtonExteriorAptitude;
								icon: BrGlamorousVectorIcons add;
								label: 'Add category';
								beSmallSize;
								yourself ]
						content: [ GtLSessionCategoryEditorElement new
								workbench: workbench
								category: nil ]);
		icon: BrGlamorousVectorIcons add;
		label: 'Add category';
		id: #'category-new';
		margin: (BlInsets right: 8);
		beSmallSize
]

{ #category : 'building' }
GtLWorkbenchListElement >> newGroupFor: anAssociation [
	"A folded category shows its header only; the association keeps all its sessions for the count."

	^ BrGroup new
		domainObject: anAssociation;
		items: ((collapsed includes: anAssociation key)
				ifTrue: [ #() ]
				ifFalse: [ anAssociation value ]);
		itemStencil: [ self newRow ];
		itemDataBinder: [ :aRow :aWorkSession | aRow workSession: aWorkSession ];
		shouldShowWithoutItems: true
]

{ #category : 'initialization' }
GtLWorkbenchListElement >> newProblemLabel [
	^ BrEditor new
		aptitude: (BrGlamorousRegularEditorAptitude new
				glamorousRegularSmallSize;
				foreground: Color red);
		id: #'categories-problem';
		beReadOnlyWithSelection;
		hMatchParent;
		vFitContent;
		margin: (BlInsets left: 8 right: 8);
		visibility: BlVisibility gone;
		text: ''
]

{ #category : 'building' }
GtLWorkbenchListElement >> newRow [
	^ GtLWorkSessionRowElement new
		aptitude: BrGlamorousListItemAptitude;
		addEventHandler: (BlDragHandler new liftItem: [ :aRow | self dragItemFor: aRow ]);
		yourself
]

{ #category : 'updating' }
GtLWorkbenchListElement >> onSelectionChanged: anEvent [
	(self isReselection: anEvent) ifTrue: [ ^ self ].
	list
		selectedEntityDo: [ :anEntity | 
			(workbench workSessions includes: anEntity itemObject)
				ifTrue: [ self open: anEntity itemObject after: anEvent ] ]
]

{ #category : 'updating' }
GtLWorkbenchListElement >> onSessionsChanged: anAnnouncement [
	BlTaskAction enqueueElement: self action: [ self updateItems ]
]

{ #category : 'actions' }
GtLWorkbenchListElement >> open: aWorkSession after: aSelectionEvent [
	(self isOpenBesideRequest: aSelectionEvent)
		ifTrue: [ self openBeside: aWorkSession ]
		ifFalse: [ self phlow spawnObject: aWorkSession ]
]

{ #category : 'updating' }
GtLWorkbenchListElement >> openBeside: aWorkSession [
	| theTools |
	theTools := self topMostParent query // GtLWorkSessionToolElement.
	(theTools isEmpty ifTrue: [ self ] ifFalse: [ theTools all last ]) phlow
		spawnObject: aWorkSession
]

{ #category : 'updating' }
GtLWorkbenchListElement >> reselect: aWorkSessionOrNil in: theGroups [
	"The list keeps the selected index when its groups change: the selection follows the work session instead, or goes when its row is not shown (a folded category, a deleted session). The selection is due to an event of this list, which opens nothing."

	list deselectAll.
	aWorkSessionOrNil ifNil: [ ^ self ].
	theGroups
		do: [ :aGroup | 
			list
				group: aGroup
				itemSuchThat: [ :each | each == aWorkSessionOrNil ]
				ifFound: [ :anIndex :isSynchronous | 
					list
						selectOne: anIndex
						dueTo: (BlEvent new
								source: self;
								yourself) ]
				ifNone: [  ] ]
]

{ #category : 'accessing' }
GtLWorkbenchListElement >> rows [
	^ (list query // GtLWorkSessionRowElement) all
]

{ #category : 'accessing' }
GtLWorkbenchListElement >> selectedRows [
	^ self rows reject: [ :each | each background isTransparent ]
]

{ #category : 'accessing' }
GtLWorkbenchListElement >> selectedWorkSession [
	list
		selectedEntityDo: [ :anEntity | anEntity isItem ifTrue: [ ^ anEntity itemObject ] ].
	^ nil
]

{ #category : 'updating' }
GtLWorkbenchListElement >> showCategoriesProblem: aStringOrNil [
	problemLabel
		text: (aStringOrNil ifNil: [ '' ]);
		visibility: (aStringOrNil ifNil: [ BlVisibility gone ] ifNotNil: [ BlVisibility visible ])
]

{ #category : 'updating' }
GtLWorkbenchListElement >> updateItems [
	| theWorkSessions theCategories aSelected theGroups aRefusal |
	aSelected := self selectedWorkSession.
	theWorkSessions := workbench workSessions.
	theCategories := workbench categories.
	collapsed := theCategories collapsedNames asSet.
	countLabel text: 'Sessions (' , theWorkSessions size printString , ')'.
	aRefusal := workbench refusalToChange: theCategories.
	self showCategoriesProblem: aRefusal.
	(self query // #'category-new') all
		do: [ :aButton | aRefusal ifNil: [ aButton enable ] ifNotNil: [ aButton disable ] ].
	theGroups := (theCategories groupsOf: theWorkSessions)
			collect: [ :each | self newGroupFor: each ].
	list groups: theGroups.
	self reselect: aSelected in: theGroups
]

{ #category : 'accessing' }
GtLWorkbenchListElement >> workbench [
	^ workbench
]

{ #category : 'accessing' }
GtLWorkbenchListElement >> workbench: aWorkbench [
	workbench ifNotNil: [ workbench announcer unsubscribe: self ].
	workbench := aWorkbench.
	aWorkbench announcer weak
		when: GtLWorkbenchSessionsChanged
		send: #onSessionsChanged:
		to: self.
	self updateItems
]
