"
I am one row of the workbench list: the work session's colour as a bar at my start, the title with its glance status badge, the state with its reason, what the agent does now (a running tool or the last prompt, never the answer, which the Chat and Last response tabs show), and the ports and creation time; compact (the Start card), only the bar, the title and the state. I subscribe only to my own work session, so a change repaints only me.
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
		'repaints',
		'isCompact'
	],
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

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
	"One title line and one state line, for the home card: what the agent does now and the details are in the workbench's list."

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
				ifTrue: [ theParts add: 'context ' , (anActivity contextSize // 1000) printString , 'k' ].
			anActivity subagents
				ifNotEmpty: [ :theSubagents | 
					theParts
						add: theSubagents size printString , ' '
								, ('sub-agent' asPluralBasedOn: theSubagents size) ] ].
	workSession created ifNotNil: [ :aTime | theParts add: aTime asDate yyyymmdd ].
	theParts add: workSession versionComparison label.
	^ ' · ' join: (theParts reject: [ :each | each isEmpty ])
]

{ #category : 'initialization' }
GtLWorkSessionRowElement >> initialize [
	super initialize.
	repaints := 0.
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
	badge := GtLGlanceStatusBadgeElement new margin: (BlInsets left: 6).
	titleLabel := self newLabel: BrGlamorousLabelAptitude new bold.
	stateLabel := self newLabel: (BrGlamorousLabelAptitude new fontSize: 12).
	nowLabel := self
			newLabel: (BrGlamorousLabelAptitude new
					fontSize: 12;
					foreground: Color darkGray).
	detailsLabel := self
			newLabel: (BrGlamorousLabelAptitude new
					fontSize: 10;
					foreground: Color gray).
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
									stateLabel.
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

{ #category : 'updating' }
GtLWorkSessionRowElement >> onWorkSessionChanged: anAnnouncement [
	BlTaskAction enqueueElement: self action: [ self updateContent ]
]

{ #category : 'accessing' }
GtLWorkSessionRowElement >> repaints [
	^ repaints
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
	"The line of what the agent does now is left out while it is empty."

	| aStatus aNowText |
	repaints := repaints + 1.
	aStatus := workSession status.
	bar appearance: workSession appearance.
	badge
		status: (GtLGlanceStatus fromStatus: aStatus activity: workSession activity).
	titleLabel text: workSession title.
	stateLabel text: aStatus label.
	aNowText := workSession nowTextWithoutAnswer.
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
	workSession ifNotNil: [ workSession announcer unsubscribe: self ].
	workSession := aWorkSession.
	aWorkSession announcer weak
		when: GtLWorkSessionChanged
		send: #onWorkSessionChanged:
		to: self.
	self updateContent
]
