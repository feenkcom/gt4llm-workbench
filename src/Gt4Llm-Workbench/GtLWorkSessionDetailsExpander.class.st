"
I am the header's expander with what a user looks up now and then: collapsed, one line with the row problems and what the agent does now (the state and its reason are in the title row); expanded, one row each for the state, the glance status, now, ports, image, agent, conversation and folder. A click on a row opens its object. I use the coder expander appearance, as the ACP session's configuration does.
"
Class {
	#name : 'GtLWorkSessionDetailsExpander',
	#superclass : 'BrExpander',
	#instVars : [
		'workSession',
		'summaryLabel',
		'rowsPane'
	],
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'accessing' }
GtLWorkSessionDetailsExpander >> agentText [
	^ (workSession agentFolder ifNotNil: [ :aFolder | aFolder directory ])
		ifNil: [ workSession agent printString ]
		ifNotNil: [ :aDirectory | workSession agent printString , ' · ' , aDirectory fullName ]
]

{ #category : 'accessing' }
GtLWorkSessionDetailsExpander >> detailRowsFor: aStatus [
	"Before Create's first step the work session has no folder yet."

	| aGlance aRow |
	aGlance := GtLGlanceStatus fromStatus: aStatus activity: workSession activity.
	aRow := [ :aLabel :aText :aBlock | 
		GtLWorkSessionOverviewRow
			label: aLabel
			text: aText
			object: aBlock ].
	^ {aRow
			value: 'State'
			value: aStatus label
			value: [ aStatus ].
		aRow
			value: 'Status'
			value: aGlance printString
			value: [ aGlance ].
		aRow
			value: 'Now'
			value: workSession nowText
			value: [ workSession activity ].
		aRow
			value: 'Ports'
			value: workSession portsText
			value: [ workSession services ].
		aRow
			value: 'Image'
			value: self imageText
			value: [ workSession installation ].
		aRow
			value: 'Agent'
			value: self agentText
			value: [ workSession agent ].
		aRow
			value: 'Conversation'
			value: workSession currentConversation printString
			value: [ workSession currentConversation ].
		aRow
			value: 'Session folder'
			value: (workSession directory
					ifNil: [ 'not created yet' ]
					ifNotNil: [ :aDirectory | aDirectory fullName ])
			value: [ workSession directory ]}
]

{ #category : 'accessing' }
GtLWorkSessionDetailsExpander >> imageText [
	| theParts |
	theParts := OrderedCollection new.
	workSession installation
		ifNotNil: [ :anInstallation | theParts add: anInstallation printString ].
	workSession imageProcess
		ifNotNil: [ :aProcess | theParts add: aProcess printString ].
	^ theParts ifEmpty: [ 'no installation' ] ifNotEmpty: [ ' · ' join: theParts ]
]

{ #category : 'initialization' }
GtLWorkSessionDetailsExpander >> initialize [
	super initialize.
	self
		aptitude: GtCoderExpanderAptitude;
		hMatchParent;
		vFitContent;
		id: #'header-details';
		margin: (BlInsets top: 4).
	summaryLabel := BrLabel new
			id: #'header-details-summary';
			aptitude: (BrGlamorousLabelAptitude new
					fontSize: 12;
					foreground: Color darkGray);
			hMatchParent;
			text: ''.
	rowsPane := BrVerticalPane new
			hMatchParent;
			vFitContent;
			padding: (BlInsets all: 4).
	self
		header: [ BrHorizontalPane new
				hMatchParent;
				vFitContent;
				alignCenterLeft;
				addChild: summaryLabel ];
		content: [ rowsPane ].
	self
		when: BlClickEvent
		do: [ :anEvent | 
			self isExpanded
				ifFalse: [ anEvent consumed: true.
					self expand ] ]
]

{ #category : 'instance creation' }
GtLWorkSessionDetailsExpander >> newRowFor: anOverviewRow [
	| aRow |
	aRow := BrHorizontalPane new
			hMatchParent;
			vFitContent;
			id: ('header-detail-' , anOverviewRow label asLowercase asCamelCase) asSymbol;
			padding: (BlInsets top: 1 bottom: 1);
			addChildren: {BrLabel new
						aptitude: (BrGlamorousLabelAptitude new
								fontSize: 12;
								foreground: Color gray);
						hExact: 110;
						text: anOverviewRow label.
					BrLabel new
						aptitude: (BrGlamorousLabelAptitude new fontSize: 12);
						hMatchParent;
						text: (anOverviewRow text ifNil: [ '' ] ifNotNil: [ :aText | aText asString ])}.
	aRow
		when: BlClickEvent
		do: [ :anEvent | 
			anEvent consumed: true.
			anOverviewRow object
				ifNotNil: [ :anObject | aRow phlow spawnObject: anObject ] ].
	^ aRow
]

{ #category : 'accessing' }
GtLWorkSessionDetailsExpander >> rowNames [
	^ rowsPane children collect: [ :each | each children first text asString ]
]

{ #category : 'accessing' }
GtLWorkSessionDetailsExpander >> summaryText [
	^ summaryLabel text asString
]

{ #category : 'updating' }
GtLWorkSessionDetailsExpander >> update [
	"The state and its reason are in the header's title row; the collapsed line adds the row problems and what the agent does now, or else names what the rows show."

	| aStatus theParts |
	aStatus := workSession status.
	theParts := (aStatus rowProblems asArray copyWith: workSession nowText)
			reject: [ :each | each isEmptyOrNil ].
	summaryLabel
		text: (theParts
				ifEmpty: [ 'Details: state, ports, image, agent, conversation and folder' ]
				ifNotEmpty: [ ' · ' join: theParts ]).
	rowsPane
		removeChildren;
		addChildren: ((self detailRowsFor: aStatus) collect: [ :each | self newRowFor: each ])
]

{ #category : 'accessing' }
GtLWorkSessionDetailsExpander >> workSession: aWorkSession [
	workSession := aWorkSession.
	self update
]
