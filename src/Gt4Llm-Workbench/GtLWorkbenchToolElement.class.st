"
I am the element of the Workbench tab of a workbench's inspector ({{gtClass:GtLWorkbenchPhlowTool}}).

I show a header (the title, New session, Refresh and the workbench's actions menu, {{gtMethod:GtLWorkbench>>#gtActionsDropdownFor:}}) above all the views of the workbench, the Sessions list ({{gtClass:GtLWorkbenchListElement}}) first. While the workbench refuses to act (another workbench version wrote its root, it is deactivated, or this image may only read it), a grey note under the header says why, the note of the Start card too ({{gtMethod:GtLWorkbench>>#stateNote}}, from {{gtMethod:GtLWorkbench>>#createRefusal}}, which gives the root's problem first), and New session is disabled; without work sessions the note says how to start one. The note follows the work sessions, the lease ({{gtClass:GtLWorkbenchLeaseChanged}}) and the activation through a {{gtClass:GtLAnnouncementUpdater}}.
"
Class {
	#name : 'GtLWorkbenchToolElement',
	#superclass : 'BrVerticalPane',
	#instVars : [
		'workbench',
		'viewsContainer',
		'noteLabel',
		'noteUpdater'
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
	noteUpdater := GtLAnnouncementUpdater new element: self selector: #updateNote.
	viewsContainer := BrFrame new matchParent.
	noteLabel := BrEditor new
			aptitude: GtLTextStyles stateNoteAptitude;
			id: #'workbench-note';
			beReadOnlyWithSelection;
			hMatchParent;
			vFitContent;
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
	"The workbench's actions menu, the one its inspector shows: workbench MCP tools, workbench agent, stop all, delete unused."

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
GtLWorkbenchToolElement >> updateNote [
	"The note says why a workbench refuses to act, in a root another workbench version wrote, deactivated or read-only, or how to start a work session while there is none (GtLWorkbench>>#stateNote, shared with the Start card); New session is disabled while GtLWorkbench>>#createRefusal refuses."

	| aNote |
	aNote := workbench stateNote.
	noteLabel
		text: aNote;
		visibility: (aNote ifEmpty: [ BlVisibility gone ] ifNotEmpty: [ BlVisibility visible ]).
	self children first
		childWithId: #newSession
		ifFound: [ :aButton | aButton enabled: workbench createRefusal isNil ]
		ifNone: [  ]
]

{ #category : 'accessing' }
GtLWorkbenchToolElement >> workbench [
	^ workbench
]

{ #category : 'accessing' }
GtLWorkbenchToolElement >> workbench: aWorkbench [
	"The note follows the activation, the lease and the work sessions: it says how to start while there is none (GtLWorkbench>>#stateNote)."

	workbench := aWorkbench.
	noteUpdater
		follow: aWorkbench announcer
		on: GtLWorkbenchWorkSessionsChanged - GtLWorkbenchCategoriesChanged
				, GtLWorkbenchLeaseChanged , GtLWorkbenchDeactivated
				, GtLWorkbenchDeactivationLifted , GtLWorkbenchActivated.
	viewsContainer removeChildren.
	self
		removeChildren;
		addChildren: {self newHeader.
				noteLabel.
				viewsContainer}.
	viewsContainer addChild: self newViewsElement.
	self updateNote
]
