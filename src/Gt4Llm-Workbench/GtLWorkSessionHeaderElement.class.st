"
I am the header of the work session tool: the work session at a glance and the operations it allows now, tinted with its world tint. My title row holds the session bar, the title, the status badge with the state's reason (or why the workbench is deactivated), the context the conversation uses and, on the right, the frequent operations the status allows, the Lifecycle dropdown and the Actions dropdown. Below it are the collapsed Details and agent session properties expanders, and the progress of the running operation, or of the last one when it failed, with Cancel. The agent is prompted from the Chat tab's composer, not from me.
"
Class {
	#name : 'GtLWorkSessionHeaderElement',
	#superclass : 'BrVerticalPane',
	#instVars : [
		'workSession',
		'bar',
		'titleLabel',
		'titleRow',
		'badge',
		'stateReasonLabel',
		'contextLabel',
		'contextUsage',
		'toolbar',
		'details',
		'agentProperties',
		'progress',
		'repaints'
	],
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'accessing' }
GtLWorkSessionHeaderElement >> agentProperties [
	^ agentProperties
]

{ #category : 'accessing' }
GtLWorkSessionHeaderElement >> badge [
	^ badge
]

{ #category : 'updating' }
GtLWorkSessionHeaderElement >> colorOfContextLevel: aSymbol [
	aSymbol = #critical ifTrue: [ ^ Color red darker ].
	aSymbol = #warning ifTrue: [ ^ Color orange darker ].
	^ Color gray
]

{ #category : 'accessing' }
GtLWorkSessionHeaderElement >> contextLabel [
	^ contextLabel
]

{ #category : 'accessing' }
GtLWorkSessionHeaderElement >> contextTooltipText [
	^ contextUsage ifNil: [ '' ] ifNotNil: [ :aUsage | aUsage tooltipText ]
]

{ #category : 'accessing' }
GtLWorkSessionHeaderElement >> details [
	^ details
]

{ #category : 'initialization' }
GtLWorkSessionHeaderElement >> initialize [
	super initialize.
	repaints := 0.
	self
		hMatchParent;
		vFitContent;
		padding: (BlInsets all: 10).
	bar := GtLWorkSessionBarElement new.
	titleLabel := BrLabel new
			aptitude: (BrGlamorousLabelAptitude new
					bold;
					fontSize: 18);
			hFitContentLimited;
			constraintsDo: [ :c | c minWidth: 120 ];
			text: ''.
	badge := GtLGlanceStatusBadgeElement new margin: (BlInsets left: 10 right: 6).
	stateReasonLabel := BrLabel new
			id: #'header-state-reason';
			aptitude: (BrGlamorousLabelAptitude new
					fontSize: 12;
					foreground: Color gray);
			hFitContentLimited;
			margin: (BlInsets right: 10);
			text: ''.
	contextLabel := self newContextLabel.
	toolbar := BrToolbar new
			aptitude: BrGlamorousToolbarAptitude new;
			fitContent.
	details := GtLWorkSessionDetailsExpander new.
	agentProperties := GtLAgentSessionPropertiesExpander new.
	progress := GtLOperationProgressElement new.
	titleRow := BrHorizontalPane new
			hMatchParent;
			vFitContent;
			alignCenterLeft.
	self
		addChildren: {titleRow.
				details.
				agentProperties.
				progress}
]

{ #category : 'accessing' }
GtLWorkSessionHeaderElement >> isToolbarTopRight [
	^ (self children indexOf: titleRow) = 1
		and: [ (titleRow children indexOf: toolbar) > (titleRow children indexOf: titleLabel) ]
]

{ #category : 'accessing' }
GtLWorkSessionHeaderElement >> lifecycleIds [
	"The kinds the Lifecycle menu offers enabled now; it is built from these actions."

	^ (workSession lifecycleActions select: [ :each | each isAllowed ])
		collect: [ :each | each key ]
]

{ #category : 'private' }
GtLWorkSessionHeaderElement >> newActionsDropdown [
	"The work session's actions menu, the one its inspector shows: one path for both. The header shows only its burger icon; the inspector keeps the label beside GT's own burger."

	^ ((workSession gtActionsDropdownFor: GtPhlowAction noAction)
		label: nil;
		yourself) asElement: [ :anElement | anElement ] withHostElement: self
]

{ #category : 'instance creation' }
GtLWorkSessionHeaderElement >> newButtonFor: anAction [
	"An action gets me, not its button: the toolbar is rebuilt on every change, so a button may be gone when an operation shows its result."

	^ BrButton new
		aptitude: BrGlamorousButtonWithLabelAptitude new;
		label: anAction label;
		id: anAction key;
		action: [ anAction performFrom: self requestedBy: 'toolbar' ]
]

{ #category : 'instance creation' }
GtLWorkSessionHeaderElement >> newContextLabel [
	"The tooltip is built when shown, so it reads the usage of the latest update."

	^ BrLabel new
		id: #'header-context-used';
		aptitude: (BrGlamorousLabelAptitude new fontSize: 12);
		addAptitude: (BrGlamorousWithExplicitTooltipAptitude
				content: [ BrLabel new
						aptitude: BrGlamorousLabelAptitude new;
						padding: (BlInsets all: 5);
						text: self contextTooltipText ]);
		margin: (BlInsets right: 10);
		visibility: BlVisibility gone;
		when: BlClickEvent
			do: [ :anEvent | 
				contextUsage
					ifNotNil: [ :aUsage | 
						anEvent consumed: true.
						contextLabel phlow spawnObject: aUsage ] ];
		text: ''
]

{ #category : 'instance creation' }
GtLWorkSessionHeaderElement >> newLifecycleDropdown [
	"The work session's Lifecycle menu, the one its inspector shows."

	^ (workSession gtLifecycleDropdownFor: GtPhlowAction noAction)
		asElement: [ :anElement | anElement ]
		withHostElement: self
]

{ #category : 'updating' }
GtLWorkSessionHeaderElement >> onWorkSessionChanged: anAnnouncement [
	BlTaskAction enqueueElement: self action: [ self updateContent ]
]

{ #category : 'accessing' }
GtLWorkSessionHeaderElement >> repaints [
	^ repaints
]

{ #category : 'updating' }
GtLWorkSessionHeaderElement >> shownOperation [
	"The running operation, or the last one when it failed, so its failure stays visible until the next operation."

	^ workSession queue current
		ifNil: [ workSession queue lastOperation
				ifNotNil: [ :anOperation | anOperation isFailed ifTrue: [ anOperation ] ifFalse: [ nil ] ] ]
]

{ #category : 'accessing' }
GtLWorkSessionHeaderElement >> stateReasonText [
	^ stateReasonLabel text asString
]

{ #category : 'accessing' }
GtLWorkSessionHeaderElement >> stateText [
	^ badge labelText , ' · ' , self stateReasonText
]

{ #category : 'accessing' }
GtLWorkSessionHeaderElement >> titleLabel [
	^ titleLabel
]

{ #category : 'accessing' }
GtLWorkSessionHeaderElement >> toolbar [
	^ toolbar
]

{ #category : 'accessing' }
GtLWorkSessionHeaderElement >> toolbarIds [
	^ toolbar items collect: [ :each | each id asSymbol ]
]

{ #category : 'updating' }
GtLWorkSessionHeaderElement >> updateContent [
	repaints := repaints + 1.
	self background: workSession appearance tint.
	bar appearance: workSession appearance.
	titleLabel text: workSession title.
	badge status: workSession glanceStatus.
	stateReasonLabel
		text: (workSession workbench deactivationReason ifNil: [ workSession status reason ]).
	self updateContextUsage.
	details update.
	agentProperties update.
	self updateToolbar.
	progress operation: self shownOperation
]

{ #category : 'updating' }
GtLWorkSessionHeaderElement >> updateContextUsage [
	contextUsage := workSession contextUsage.
	contextUsage ifNil: [ ^ contextLabel visibility: BlVisibility gone ].
	contextLabel
		visibility: BlVisibility visible;
		text: (contextUsage labelText asRopedText
				foreground: (self colorOfContextLevel: contextUsage level))
]

{ #category : 'updating' }
GtLWorkSessionHeaderElement >> updateToolbar [
	toolbar removeAllItems.
	workSession frequentActions
		do: [ :each | toolbar addItem: (self newButtonFor: each) ]
]

{ #category : 'accessing' }
GtLWorkSessionHeaderElement >> workSession [
	^ workSession
]

{ #category : 'accessing' }
GtLWorkSessionHeaderElement >> workSession: aWorkSession [
	workSession
		ifNotNil: [ workSession announcer unsubscribe: self.
			workSession workbench announcer unsubscribe: self ].
	workSession := aWorkSession.
	aWorkSession announcer weak
		when: GtLWorkSessionChanged
		send: #onWorkSessionChanged:
		to: self.
	aWorkSession workbench announcer weak
		when: GtLWorkbenchDeactivated , GtLWorkbenchDeactivationLifted
				, GtLWorkbenchActivated
		send: #onWorkSessionChanged:
		to: self.
	details workSession: aWorkSession.
	agentProperties workSession: aWorkSession.
	titleRow
		removeChildren;
		addChildren: {bar.
				titleLabel.
				badge.
				stateReasonLabel.
				BrFrame new
					hMatchParent;
					vExact: 0.
				contextLabel.
				toolbar.
				self newLifecycleDropdown.
				self newActionsDropdown}.
	self updateContent
]
