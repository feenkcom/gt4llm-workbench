"
I am the expander of a work session's header, under Details, that shows and changes the settings of the agent session: model, effort, permission mode, language and setup.

Collapsed, I sum them up in one line, tagged live (read from the running ACP session) or next run (what the next launch uses), with a pending change shown as ""next run: ..."" beside its value. Expanded, I show gt4llm's ACP configuration form ({{gtClass:GtLACPSessionConfigurationForm}}) on those properties, the rows that cannot change (a click opens what a row stands for), a note, a failure when reading failed, and Refresh, which asks again. What I show comes from {{gtMethod:GtLWorkSession>>#agentSessionProperties}}, a {{gtClass:GtLAgentSessionProperties}} that the run mode gives: live options of an ACP session ({{gtClass:GtLAcpSessionProperties}}) or the next-run settings ({{gtClass:GtLNextRunProperties}}).

Building me never asks the agent image: a live session is read in the background when I am first shown, and again while it had nothing to report. I am hidden while the work session has no agent with settings of its own.
"
Class {
	#name : 'GtLAgentSessionPropertiesExpander',
	#superclass : 'BrExpander',
	#instVars : [
		'workSession',
		'sessionProperties',
		'propertiesKey',
		'summaryPane'
	],
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'initialization' }
GtLAgentSessionPropertiesExpander >> initialize [
	super initialize.
	self
		aptitude: GtCoderExpanderAptitude;
		hMatchParent;
		vFitContent;
		id: #'header-agent-properties';
		margin: (BlInsets top: 4).
	summaryPane := BrHorizontalPane new
			hMatchParent;
			vFitContent;
			alignCenterLeft.
	self
		header: [ summaryPane ];
		content: [ self newContent ].
	self
		when: BlClickEvent
		do: [ :anEvent | 
			self isExpanded
				ifFalse: [ anEvent consumed: true.
					self expand ] ]
]

{ #category : 'instance creation' }
GtLAgentSessionPropertiesExpander >> newContent [
	"gt4llm's configuration form edits the options; it sends an accepted change to me through the properties."

	^ BrVerticalPane new
		hMatchParent;
		vFitContent;
		padding: (BlInsets all: 4);
		addChildren: {GtLACPSessionConfigurationForm new
					session: sessionProperties;
					configOptions: sessionProperties configOptions;
					asElement.
				BrVerticalPane new
					hMatchParent;
					vFitContent;
					id: #'header-agent-rows';
					addChildren: (sessionProperties readOnlyRows collect: [ :each | self newRowFor: each ]).
				(self newGreyLabel: sessionProperties note)
					id: #'header-agent-note';
					hMatchParent;
					margin: (BlInsets top: 4).
				self newFailureLabel.
				BrButton new
					id: #'header-agent-refresh';
					aptitude: BrGlamorousButtonWithIconAndLabelAptitude;
					icon: BrGlamorousVectorIcons refresh;
					label: 'Refresh';
					margin: (BlInsets top: 4);
					action: [ self refresh ]}
]

{ #category : 'instance creation' }
GtLAgentSessionPropertiesExpander >> newFailureLabel [
	^ BrLabel new
		id: #'header-agent-failure';
		aptitude: (BrGlamorousLabelAptitude new
				fontSize: 12;
				foreground: BrGlamorousColors failureBackgroundColor darker);
		hMatchParent;
		visibility: (sessionProperties failureText
				ifNil: [ BlVisibility gone ]
				ifNotNil: [ BlVisibility visible ]);
		text: (sessionProperties failureText ifNil: [ '' ])
]

{ #category : 'instance creation' }
GtLAgentSessionPropertiesExpander >> newGreyLabel: aString [
	^ BrLabel new
		aptitude: (GtLTextStyles greyLabelAptitudeOfSize: 12);
		margin: (BlInsets right: 4);
		text: aString
]

{ #category : 'instance creation' }
GtLAgentSessionPropertiesExpander >> newRowFor: aProperty [
	| aRow aChanges |
	aChanges := (self newGreyLabel: aProperty changes) hFitContentLimited.
	aProperty changesReason
		ifNotNil: [ :aReason | aChanges addAptitude: (BrGlamorousWithExplicitTooltipAptitude text: aReason) ].
	aRow := BrHorizontalPane new
			hMatchParent;
			vFitContent;
			id: ('header-agent-row-' , aProperty key) asSymbol;
			padding: (BlInsets top: 1 bottom: 1);
			addChildren: {(self newGreyLabel: aProperty label) hExact: 110.
					(self newValueLabel: aProperty valueText) hMatchParent.
					aChanges}.
	aRow
		when: BlClickEvent
		do: [ :anEvent | 
			anEvent consumed: true.
			aProperty object ifNotNil: [ :anObject | aRow phlow spawnObject: anObject ] ].
	^ aRow
]

{ #category : 'instance creation' }
GtLAgentSessionPropertiesExpander >> newSummaryElements [
	"Label and value per pair; the setup comes last and is cut first in a narrow pane."

	| theElements thePairs |
	theElements := OrderedCollection new.
	theElements add: self newTag.
	thePairs := sessionProperties summaryPairs.
	thePairs
		doWithIndex: [ :aPair :anIndex | 
			theElements
				add: (self newGreyLabel: aPair label);
				add: ((self newValueLabel: aPair value)
						id: ('header-agent-' , aPair key) asSymbol;
						in: [ :aLabel | anIndex = thePairs size ifTrue: [ aLabel hFitContentLimited ] ];
						yourself).
			aPair hasPendingChange
				ifTrue: [ theElements
						add: ((self newValueLabel: 'next run: ' , aPair nextValue)
								id: ('header-agent-' , aPair key , '-next') asSymbol;
								aptitude: (BrGlamorousLabelAptitude new
										fontSize: 11;
										foreground: BrGlamorousColors primaryBorderColor);
								yourself) ] ].
	^ theElements
]

{ #category : 'instance creation' }
GtLAgentSessionPropertiesExpander >> newTag [
	^ BrLabel new
		id: #'header-agent-tag';
		aptitude: (BrGlamorousLabelAptitude new
				fontSize: 11;
				foreground: (sessionProperties isLive
						ifTrue: [ BrGlamorousColors successBackgroundColor darker ]
						ifFalse: [ GtLTextStyles hintColor ]));
		margin: (BlInsets right: 8);
		text: sessionProperties tagText
]

{ #category : 'instance creation' }
GtLAgentSessionPropertiesExpander >> newValueLabel: aString [
	^ BrLabel new
		aptitude: (BrGlamorousLabelAptitude new fontSize: 12);
		margin: (BlInsets right: 10);
		text: aString
]

{ #category : 'updating' }
GtLAgentSessionPropertiesExpander >> onWorkSessionChanged: anAnnouncement [
	"A changed setting, a re-read of the live options or a change of where the agent runs, whoever made it (the Runs in row, a script, a failed start in another run mode), rebuilds the expanded content, so the Runs in row and the refusals of its choices are read again; the header updates the summary on every change."

	(#(#settings #agentSessionProperties #runMode) includes: anAnnouncement aspect)
		ifTrue: [ BlTaskAction
				enqueueElement: self
				action: [ sessionProperties ifNotNil: [ self showProperties: sessionProperties ] ] ]
]

{ #category : 'updating' }
GtLAgentSessionPropertiesExpander >> refresh [
	"Asks again: a live session is read once more, and an agent image that could not report its settings is asked again."

	propertiesKey := nil.
	self update
]

{ #category : 'updating' }
GtLAgentSessionPropertiesExpander >> refreshedTo: theProperties [
	"The answer may arrive in a background process. The same properties still without live options only update their summary and note, so a form edit not yet accepted stays."

	BlTaskAction
		enqueueElement: self
		action: [ (theProperties == sessionProperties
				and: [ theProperties isLive and: [ theProperties hasLiveOptions not ] ])
				ifTrue: [ self updateNote ]
				ifFalse: [ self showProperties: theProperties ] ]
]

{ #category : 'accessing' }
GtLAgentSessionPropertiesExpander >> sessionProperties [
	^ sessionProperties
]

{ #category : 'updating' }
GtLAgentSessionPropertiesExpander >> showProperties: theProperties [
	sessionProperties := theProperties.
	self updateSummary.
	self content: [ self newContent ]
]

{ #category : 'accessing' }
GtLAgentSessionPropertiesExpander >> summaryText [
	^ ' '
		join: (sessionProperties summaryPairs
				collect: [ :each | each label , ': ' , each valueText ])
]

{ #category : 'accessing' }
GtLAgentSessionPropertiesExpander >> tagText [
	^ sessionProperties tagText
]

{ #category : 'updating' }
GtLAgentSessionPropertiesExpander >> update [
	"Keeps its properties while the run mode's kind and the current run stay, so a live session is read in the background when it is first shown, and again at a later update while it had nothing to report."

	| theFresh |
	theFresh := workSession agentSessionProperties.
	theFresh
		ifNil: [ sessionProperties := nil.
			propertiesKey := nil.
			^ self visibility: BlVisibility gone ].
	self visibility: BlVisibility visible.
	theFresh identityKey = propertiesKey
		ifTrue: [ self updateSummary ]
		ifFalse: [ propertiesKey := theFresh identityKey.
			self showProperties: theFresh ].
	sessionProperties needsReading
		ifTrue: [ sessionProperties
				refreshThen: [ :theProperties | self refreshedTo: theProperties ] ]
]

{ #category : 'updating' }
GtLAgentSessionPropertiesExpander >> updateNote [
	self updateSummary.
	(self query // #'header-agent-note') all
		do: [ :aLabel | aLabel text: sessionProperties note ]
]

{ #category : 'updating' }
GtLAgentSessionPropertiesExpander >> updateSummary [
	summaryPane
		removeChildren;
		addChildren: self newSummaryElements
]

{ #category : 'accessing' }
GtLAgentSessionPropertiesExpander >> workSession: aWorkSession [
	workSession ifNotNil: [ workSession announcer unsubscribe: self ].
	workSession := aWorkSession.
	aWorkSession announcer weak
		when: GtLWorkSessionChanged
		send: #onWorkSessionChanged:
		to: self.
	self update
]
