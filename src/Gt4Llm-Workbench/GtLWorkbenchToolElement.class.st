"
I am the element of the Workbench tab of a workbench's inspector ({{gtClass:GtLWorkbenchPhlowTool}}).

I show a header (the title, New session, Refresh and the workbench's actions menu, {{gtMethod:GtLWorkbench>>#gtActionsDropdownFor:}}) above all the views of the workbench, the Sessions list ({{gtClass:GtLWorkbenchListElement}}) first. While the workbench refuses to act (it is deactivated or this image may only read it), a grey note under the header says why ({{gtMethod:GtLWorkbench>>#readOnlyRefusal}}) and New session is disabled; I update the note when the workbench is activated or deactivated.
"
Class {
	#name : 'GtLWorkbenchToolElement',
	#superclass : 'BrVerticalPane',
	#instVars : [
		'workbench',
		'viewsContainer',
		'noteLabel'
	],
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'accessing' }
GtLWorkbenchToolElement >> headerActionIds [
	^ self children first children asArray allButFirst
		collect: [ :each | each id asSymbol ]
]

{ #category : 'initialization' }
GtLWorkbenchToolElement >> initialize [
	super initialize.
	self matchParent.
	viewsContainer := BrFrame new matchParent.
	noteLabel := BrLabel new
			aptitude: (BrGlamorousLabelAptitude new foreground: Color gray);
			id: #'workbench-note';
			hMatchParent;
			margin: (BlInsets
					top: 0
					left: 8
					bottom: 4
					right: 8);
			text: ''
]

{ #category : 'accessing' }
GtLWorkbenchToolElement >> listElement [
	^ (self query // GtLWorkbenchListElement) anyOne
]

{ #category : 'initialization' }
GtLWorkbenchToolElement >> newActionsDropdown [
	"The workbench's actions menu, the one its inspector shows: workbench tools, workbench agent, stop all, delete unused."

	^ (workbench gtActionsDropdownFor: GtPhlowAction noAction)
		asElement: [ :anElement | anElement ]
		withHostElement: self
]

{ #category : 'initialization' }
GtLWorkbenchToolElement >> newButton: aLabel icon: anIcon id: aSymbol action: aBlock [
	^ BrButton new
		aptitude: BrGlamorousButtonWithIconAndLabelAptitude new;
		icon: anIcon;
		label: aLabel;
		id: aSymbol;
		action: aBlock
]

{ #category : 'initialization' }
GtLWorkbenchToolElement >> newHeader [
	^ BrHorizontalPane new
		hMatchParent;
		vFitContent;
		alignCenterLeft;
		padding: (BlInsets all: 8);
		cellSpacing: 8;
		addChildren: {BrLabel new
					aptitude: (BrGlamorousLabelAptitude new
							bold;
							fontSize: 16);
					hMatchParent;
					text: 'Agent Workbench'.
				GtLWorkSessionRequestElement newSessionButtonOn: workbench.
				self
					newButton: 'Refresh'
					icon: BrGlamorousVectorIcons refresh
					id: #refresh
					action: [ workbench refresh ].
				self newActionsDropdown}
]

{ #category : 'initialization' }
GtLWorkbenchToolElement >> newViewsElement [
	| theViews |
	theViews := GtPhlowViewsCollector new
			fromObject: workbench;
			pragmaNames: #(#gtView);
			collect.
	GtPhlowUtility sortByPriority: theViews.
	^ (GtPhlowCompositeView new views: theViews)
		asElementDo: [ :anElement | anElement ]
]

{ #category : 'accessing' }
GtLWorkbenchToolElement >> noteText [
	^ noteLabel text asString
]

{ #category : 'updating' }
GtLWorkbenchToolElement >> onActivationChanged: anAnnouncement [
	BlTaskAction enqueueElement: self action: [ self updateNote ]
]

{ #category : 'updating' }
GtLWorkbenchToolElement >> updateNote [
	"A workbench that refuses to act, deactivated or read-only: the note says why, and New session is disabled."

	| aReason |
	aReason := workbench readOnlyRefusal.
	noteLabel
		text: (aReason ifNil: [ '' ]);
		visibility: (aReason ifNil: [ BlVisibility gone ] ifNotNil: [ BlVisibility visible ]).
	self children first
		childWithId: #newSession
		ifFound: [ :aButton | aButton enabled: aReason isNil ]
		ifNone: [  ]
]

{ #category : 'accessing' }
GtLWorkbenchToolElement >> workbench [
	^ workbench
]

{ #category : 'accessing' }
GtLWorkbenchToolElement >> workbench: aWorkbench [
	workbench ifNotNil: [ workbench announcer unsubscribe: self ].
	workbench := aWorkbench.
	aWorkbench announcer weak
		when: GtLWorkbenchDeactivated , GtLWorkbenchDeactivationLifted
				, GtLWorkbenchActivated
		send: #onActivationChanged:
		to: self.
	viewsContainer removeChildren.
	self
		removeChildren;
		addChildren: {self newHeader.
				noteLabel.
				viewsContainer}.
	viewsContainer addChild: self newViewsElement.
	self updateNote
]
