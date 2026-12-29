"
I am the row of one work session in the workbench's lists.

The lists are the Sessions list ({{gtClass:GtLWorkbenchListElement}}) and the Work sessions card of GT's Start section ({{gtClass:GtLStartCardElement}}).

I show:
- the work session's colour bar, its title and its status badge;
- the words the badge does not say, wrapped to two lines and cut with … beyond, with the whole state as a tooltip;
- what the agent does now: a running tool or the last prompt, never the answer, which the Chat and Last answer tabs show;
- a line of details: ports, context size, subagents, creation date and how its version compares with the workbench image's. Compact ({{gtMethod:GtLWorkSessionRowElement>>#beCompact}}, on the Start card), I show only the bar, the title, the badge and the state.

I follow only my own work session, so that its change updates only me.
"
Class {
	#name : 'GtLWorkSessionRowElement',
	#superclass : 'BrVerticalPane',
	#instVars : [
		'workSession',
		'bar',
		'badge',
		'titleLabel',
		'stateLabel',
		'nowLabel',
		'detailsLabel',
		'isCompact',
		'updater'
	],
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'accessing' }
GtLWorkSessionRowElement class >> cutStateText: aString [
	"aString cut with … beyond stateCharacters, so that it fits in two lines; the tooltip gives all of it."

	^ aString size <= self stateCharacters
		ifTrue: [ aString ]
		ifFalse: [ (aString first: self stateCharacters - 1) , '…' ]
]

{ #category : 'accessing' }
GtLWorkSessionRowElement class >> stateCharacters [
	"About two lines of the row's state at the list's width: a longer state is cut, and its tooltip gives all of it."

	^ 100
]

{ #category : 'accessing' }
GtLWorkSessionRowElement >> badge [
	^ badge
]

{ #category : 'accessing' }
GtLWorkSessionRowElement >> bar [
	^ bar
]

{ #category : 'initialization' }
GtLWorkSessionRowElement >> beCompact [
	"One title line and one state line, for the Start card: what the agent does now and the details are in the workbench's list."

	isCompact := true.
	nowLabel visibility: BlVisibility gone.
	detailsLabel visibility: BlVisibility gone
]

{ #category : 'updating' }
GtLWorkSessionRowElement >> detailsText [
	| theParts |
	theParts := OrderedCollection new.
	theParts add: workSession portsText.
	workSession activity
		ifNotNil: [ :anActivity | 
			anActivity contextSize > 0
				ifTrue: [ theParts
						add: 'context ' , (GtLWorkSessionCard contextSizeText: anActivity contextSize) ].
			anActivity subagents
				ifNotEmpty: [ :theSubagents | 
					theParts
						add: theSubagents size printString , ' '
								, ('subagent' asPluralBasedOn: theSubagents size) ] ].
	workSession createdDate ifNotNil: [ :aDate | theParts add: aDate yyyymmdd ].
	theParts add: workSession versionComparison label.
	^ ' · ' join: (theParts reject: [ :each | each isEmpty ])
]

{ #category : 'accessing' }
GtLWorkSessionRowElement >> hasPendingUpdate [
	^ updater isUpdateRequested
]

{ #category : 'initialization' }
GtLWorkSessionRowElement >> initialize [
	super initialize.
	updater := GtLAnnouncementUpdater new element: self selector: #updateContent.
	isCompact := false.
	self
		hMatchParent;
		vFitContent;
		padding: (BlInsets
				top: 4
				left: 4
				bottom: 6
				right: 8).
	bar := GtLWorkSessionBarElement new.
	badge := GtLStatusBadgeElement new margin: (BlInsets left: 6).
	titleLabel := self newLabel: BrGlamorousLabelAptitude new bold.
	nowLabel := self
			newLabel: (BrGlamorousLabelAptitude new
					fontSize: 12;
					foreground: GtLTextStyles detailColor).
	detailsLabel := self newLabel: (GtLTextStyles greyLabelAptitudeOfSize: 10).
	self
		addChild: (BrHorizontalPane new
				hMatchParent;
				vFitContent;
				addChildren: {bar.
						BrVerticalPane new
							hMatchParent;
							vFitContent;
							addChildren: {BrHorizontalPane new
										hMatchParent;
										vFitContent;
										alignCenterLeft;
										addChildren: {titleLabel.
												badge}.
									self newStateLine.
									nowLabel.
									detailsLabel}})
]

{ #category : 'initialization' }
GtLWorkSessionRowElement >> newLabel: anAptitude [
	^ BrLabel new
		aptitude: anAptitude;
		hMatchParent;
		text: ''
]

{ #category : 'initialization' }
GtLWorkSessionRowElement >> newStateLine [
	"The state wraps to two lines; the line ignores the mouse, so a click selects the row, and the frame around it shows the whole state as a tooltip."

	stateLabel := BrEditor new
			aptitude: (BrGlamorousRegularEditorAptitude new fontSize: 12);
			beReadOnlyWithoutSelection;
			preventMeAndChildrenMouseEvents;
			padding: BlInsets empty;
			hMatchParent;
			vFitContent;
			text: ''.
	^ BrFrame new
		id: #'row-state';
		hMatchParent;
		vFitContent;
		addAptitude: (BrGlamorousWithExplicitTooltipAptitude
				content: [ BrLabel new
						aptitude: BrGlamorousLabelAptitude new;
						padding: (BlInsets all: 5);
						text: workSession status label ]);
		addChild: stateLabel
]

{ #category : 'accessing' }
GtLWorkSessionRowElement >> shownLines [
	^ (({titleLabel.
		stateLabel.
		nowLabel.
		detailsLabel} select: [ :each | each isVisible ])
		collect: [ :each | each text asString ]) asArray
]

{ #category : 'accessing' }
GtLWorkSessionRowElement >> stateText [
	^ stateLabel text asString
]

{ #category : 'accessing' }
GtLWorkSessionRowElement >> titleLabel [
	^ titleLabel
]

{ #category : 'accessing' }
GtLWorkSessionRowElement >> titleText [
	^ titleLabel text asString
]

{ #category : 'updating' }
GtLWorkSessionRowElement >> updateContent [
	"The state line says only what the badge does not (GtLStatusBadge>>#reason), as the header does, and the line of what the agent does now only what the state line does not (GtLStatusBadge>>#textBesideReason:); both are left out while they are empty."

	| aStatus aStatusBadge aNowText |
	aStatus := workSession status.
	bar appearance: workSession appearance.
	aStatusBadge := GtLStatusBadge
			fromStatus: aStatus
			activity: workSession activity.
	badge status: aStatusBadge.
	titleLabel text: workSession title.
	stateLabel
		text: (self class cutStateText: aStatusBadge reason);
		visibility: (aStatusBadge reason isEmpty
				ifTrue: [ BlVisibility gone ]
				ifFalse: [ BlVisibility visible ]).
	aNowText := aStatusBadge
			textBesideReason: workSession chat nowTextWithoutAnswer.
	nowLabel
		text: aNowText;
		visibility: ((isCompact == true or: [ aNowText isEmpty ])
				ifTrue: [ BlVisibility gone ]
				ifFalse: [ BlVisibility visible ]).
	detailsLabel text: self detailsText
]

{ #category : 'accessing' }
GtLWorkSessionRowElement >> workSession [
	^ workSession
]

{ #category : 'accessing' }
GtLWorkSessionRowElement >> workSession: aWorkSession [
	workSession := aWorkSession.
	updater follow: aWorkSession announcer on: GtLWorkSessionChanged.
	self updateContent
]
