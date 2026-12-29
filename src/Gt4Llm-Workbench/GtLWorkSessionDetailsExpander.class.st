"
I am the Details expander of the work session header ({{gtClass:GtLWorkSessionHeaderElement}}): what a user looks up now and then.

Collapsed, I am one line with what the title row does not say: the problem notes of the work session, what the agent does now, and the state's reason when the header hid it because it did not fit ({{gtMethod:GtLWorkSessionDetailsExpander>>#reasonHiddenInHeader:}}), each said once. Expanded, I have one row each for Image, Agent, Now, Ports, Installation, Agent folder, Conversation and Session folder, with a dash for an empty value; a click on a row opens its object. The header updates me on each change of the work session.
"
Class {
	#name : 'GtLWorkSessionDetailsExpander',
	#superclass : 'BrExpander',
	#instVars : [
		'workSession',
		'summaryLabel',
		'rowsPane',
		'hiddenReason'
	],
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'accessing' }
GtLWorkSessionDetailsExpander >> agentFolderText [
	^ (workSession agentFolder ifNotNil: [ :aFolder | aFolder directory ])
		ifNil: [ 'no agent folder' ]
		ifNotNil: [ :aDirectory | aDirectory fullName ]
]

{ #category : 'accessing' }
GtLWorkSessionDetailsExpander >> detailRowsFor: aStatus [
	"Before Create's first step the work session has no folder yet. The badge in the title row is the status; the Image and Agent rows say the state of each."

	| aRow |
	aRow := [ :aLabel :aText :aBlock | 
		GtLWorkSessionOverviewRow
			label: aLabel
			text: aText
			object: aBlock ].
	^ {aRow
			value: 'Image'
			value: aStatus imageLabel
			value: [ aStatus ].
		aRow
			value: 'Agent'
			value: aStatus agentStateLabel
			value: [ workSession agent ].
		aRow
			value: 'Now'
			value: workSession nowDisplayText
			value: [ workSession activity ].
		aRow
			value: 'Ports'
			value: workSession portsText
			value: [ workSession services ].
		aRow
			value: 'Installation'
			value: self installationText
			value: [ workSession installation ].
		aRow
			value: 'Agent folder'
			value: self agentFolderText
			value: [ workSession agentFolder ].
		aRow
			value: 'Conversation'
			value: workSession agent currentConversation printString
			value: [ workSession agent currentConversation ].
		aRow
			value: 'Session folder'
			value: (workSession directory
					ifNil: [ 'not created yet' ]
					ifNotNil: [ :aDirectory | aDirectory fullName ])
			value: [ workSession directory ]}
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
					foreground: GtLTextStyles detailColor);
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

{ #category : 'accessing' }
GtLWorkSessionDetailsExpander >> installationText [
	| theParts |
	theParts := OrderedCollection new.
	workSession installation
		ifNotNil: [ :anInstallation | theParts add: anInstallation printString ].
	workSession imageController imageProcess
		ifNotNil: [ :aProcess | theParts add: aProcess printString ].
	^ theParts ifEmpty: [ 'no installation' ] ifNotEmpty: [ ' · ' join: theParts ]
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
						aptitude: (GtLTextStyles greyLabelAptitudeOfSize: 12);
						hExact: 110;
						text: anOverviewRow label.
					BrLabel new
						aptitude: (BrGlamorousLabelAptitude new fontSize: 12);
						hMatchParent;
						text: anOverviewRow displayText}.
	aRow
		when: BlClickEvent
		do: [ :anEvent | 
			anEvent consumed: true.
			anOverviewRow object
				ifNotNil: [ :anObject | aRow phlow spawnObject: anObject ] ].
	^ aRow
]

{ #category : 'accessing' }
GtLWorkSessionDetailsExpander >> reasonHiddenInHeader: aStringOrNil [
	"The header's reason, which it hides when its words do not fit (GtLWorkSessionHeaderElement>>#updateStateReasonVisibility), or nil when it shows it."

	hiddenReason = aStringOrNil ifTrue: [ ^ self ].
	hiddenReason := aStringOrNil.
	workSession ifNotNil: [ self update ]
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
	"The state and its reason are in the header's title row; the collapsed line adds the reason when the header hides it (reasonHiddenInHeader:), the problem notes and what the agent does now, each once and unless the header's reason says it already (GtLStatusBadge>>#textBesideReason:: the running tool), or else names what the rows show."

	| aStatus aStatusBadge theParts |
	aStatus := workSession status.
	aStatusBadge := workSession statusBadge.
	theParts := OrderedCollection new.
	hiddenReason ifNotNil: [ theParts add: hiddenReason ].
	(aStatus problemNotes asArray copyWith: workSession chat nowText)
		do: [ :each | 
			| aPart |
			aPart := aStatusBadge textBesideReason: each.
			(aPart isEmpty or: [ theParts includes: aPart ])
				ifFalse: [ theParts add: aPart ] ].
	summaryLabel
		text: (theParts
				ifEmpty: [ 'Details: image, agent, now, ports, installation, conversation and folders' ]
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
