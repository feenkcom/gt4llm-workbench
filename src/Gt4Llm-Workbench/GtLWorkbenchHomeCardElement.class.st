"
I am the Work sessions card of GT's Start section, the way in to the work sessions of the workbench image.

I list the work sessions newest first, each a compact row with its colour, title and state ({{gtClass:GtLWorkSessionRowElement}}), under their counts by state; a click on a row opens its work session. My buttons are New session… (the New session form in a dropdown), Continue a conversation… (the same form, searching the conversations the agent can continue) and Workbench, which opens the workbench. A note says why when the workbench is read-only, has no work sessions yet, could not be activated (then a button inspects the error), or when this is an agent image, which has no workbench.

GT's Start section builds me with {{gtMethod:GtLWorkbenchHomeCardElement class>>#newInHomeActivating:}} ({{gtMethod:GtHomeMultiCardGetStartedSection>>#gtLWorkbenchCardActivating:}}). An error while activating the workbench is shown in the card and never breaks the Start section. The Start section has no pager, so what I open goes to a new tab. A world saved with the Start section keeps me across image starts, so I follow the workbench each start activates ({{gtClass:GtLWorkbenchActivated}}).
"
Class {
	#name : 'GtLWorkbenchHomeCardElement',
	#superclass : 'BrVerticalPane',
	#traits : 'TGtLUpdatesOnAnnouncements',
	#classTraits : 'TGtLUpdatesOnAnnouncements classTrait',
	#instVars : [
		'workbench',
		'activationAnnouncer',
		'list',
		'countLabel',
		'buttonsPane',
		'noteEditor',
		'activationError'
	],
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'instance creation' }
GtLWorkbenchHomeCardElement class >> newInHomeActivating: aBlock [
	"aBlock answers the activated workbench, or nil in an agent image. An error of the activation is shown in the card, which keeps it to be inspected: it must not break GT's Start section, which holds the other cards."

	| aWorkbench |
	aWorkbench := aBlock
			on: Error
			do: [ :anError | 
				anError freeze.
				^ (self newInHomeFor: nil)
					activationError: anError;
					yourself ].
	^ self newInHomeFor: aWorkbench
]

{ #category : 'instance creation' }
GtLWorkbenchHomeCardElement class >> newInHomeFor: aWorkbenchOrNil [
	"As the GT home shows me, where no pager takes what I open: it opens in a tab. GtHomeMultiCardGetStartedSection>>#gtLWorkbenchCardActivating: dresses me as a card."

	| aCard |
	aCard := self new workbench: aWorkbenchOrNil.
	aCard when: GtPhlowObjectToSpawn do: [ :anEvent | aCard openInATab: anEvent ].
	^ aCard
]

{ #category : 'accessing' }
GtLWorkbenchHomeCardElement >> activationError: anError [
	"Why the workbench could not be activated: the card says so, and its button spawns the error, as GT's error card does (GtHomeErrorCard)."

	activationError := anError.
	buttonsPane
		removeChildren;
		addChild: self newInspectErrorButton.
	self updateHeader
]

{ #category : 'accessing' }
GtLWorkbenchHomeCardElement >> countsText [
	^ countLabel text asString
]

{ #category : 'initialization' }
GtLWorkbenchHomeCardElement >> initialize [
	super initialize.
	self initializePendingUpdates.
	self
		matchParent;
		padding: (BlInsets all: 10);
		cellSpacing: 4;
		background: self theme default contentBackground.
	countLabel := BrLabel new
			aptitude: (BrGlamorousLabelAptitude new foreground: Color gray);
			id: #'home-card-counts';
			hMatchParent;
			margin: (BlInsets left: 8);
			text: ''.
	noteEditor := BrEditor new
			aptitude: (BrGlamorousRegularEditorAptitude new
					glamorousRegularSmallSize;
					foreground: Color gray);
			id: #'home-card-note';
			beReadOnlyWithSelection;
			hMatchParent;
			vFitContent;
			visibility: BlVisibility gone;
			text: ''.
	list := BrSimpleList new
			matchParent;
			id: #'home-card-sessions';
			itemStencil: [ GtLWorkSessionRowElement new
					beCompact;
					aptitude: BrGlamorousListItemAptitude;
					yourself ];
			itemDataBinder: [ :aRow :aWorkSession | aRow workSession: aWorkSession ];
			when: BrSelectionChanged do: [ :anEvent | self onSelectionChanged: anEvent ].
	buttonsPane := BrHorizontalFlow new
			hMatchParent;
			vFitContent.
	self
		addChildren: {BrHorizontalPane new
					hMatchParent;
					vFitContent;
					alignCenterLeft;
					addChildren: {BrLabel new
								aptitude: (BrGlamorousLabelAptitude new
										bold;
										fontSize: 18);
								text: 'Work sessions'.
							countLabel};
					yourself.
				noteEditor.
				list.
				buttonsPane}.
	self listenToActivationsOf: GtLWorkbenchActivation announcer
]

{ #category : 'updating' }
GtLWorkbenchHomeCardElement >> listenToActivationsOf: anAnnouncer [
	activationAnnouncer ifNotNil: [ activationAnnouncer unsubscribe: self ].
	activationAnnouncer := anAnnouncer.
	anAnnouncer weak
		when: GtLWorkbenchActivated
		send: #onWorkbenchActivated:
		to: self
]

{ #category : 'initialization' }
GtLWorkbenchHomeCardElement >> newContinueConversationButton [
	^ (GtLWorkSessionRequestElement continueConversationButtonOn: workbench)
		addAptitude: (BrGlamorousWithExplicitTooltipAptitude
				text: 'Continue a conversation the agent keeps, such as one whose folder is gone, in a new work session: the New session form, searching them');
		yourself
]

{ #category : 'initialization' }
GtLWorkbenchHomeCardElement >> newInspectErrorButton [
	^ BrButton new
		aptitude: BrGlamorousButtonWithIconAndLabelAptitude new;
		icon: BrGlamorousVectorIcons inspect;
		label: 'Inspect the error';
		id: #'home-card-error';
		action: [ self phlow spawnObject: activationError ]
]

{ #category : 'initialization' }
GtLWorkbenchHomeCardElement >> newWorkbenchButton [
	"Its tooltip names the workbench folder, which the image may have chosen (GtLWorkbenchActivation enableIn:)."

	^ BrButton new
		aptitude: BrGlamorousButtonWithIconAndLabelAptitude new
				+ (BrGlamorousWithExplicitTooltipAptitude
						text: 'Open the workbench of the folder ' , workbench layout root fullName);
		icon: BrGlamorousVectorIcons inspect;
		label: 'Workbench';
		id: #openWorkbench;
		action: [ self phlow spawnObject: workbench ]
]

{ #category : 'accessing' }
GtLWorkbenchHomeCardElement >> noteText [
	workbench
		ifNil: [ ^ activationError
				ifNil: [ 'This is an agent image: its work sessions are managed by the workbench image' ]
				ifNotNil: [ 'The workbench could not be activated: '
						, activationError messageText asString ] ].
	workbench readOnlyRefusal
		ifNotNil: [ :aReason | 
			^ workbench workSessions
				ifEmpty: [ aReason asString , '; this workbench image does not list its work sessions' ]
				ifNotEmpty: [ aReason asString ] ].
	workbench workSessions
		ifEmpty: [ ^ 'No work sessions yet: New session… starts one with its own GT image and agent' ].
	^ ''
]

{ #category : 'actions' }
GtLWorkbenchHomeCardElement >> onSelectionChanged: anEvent [
	"Deselected at once, as the Chat card's list is: a second click on the same row opens the session again."

	list
		selectedItemDo: [ :aWorkSession | 
			list deselectAll.
			self phlow spawnObject: aWorkSession ]
]

{ #category : 'updating' }
GtLWorkbenchHomeCardElement >> onSessionsChanged: anAnnouncement [
	self queueUpdateFor: #sessions
]

{ #category : 'updating' }
GtLWorkbenchHomeCardElement >> onWorkbenchActivated: anAnnouncement [
	"A card outside a scene graph has no UI process that would run a task: it rebinds at once. A card of an earlier version has no list: it stops listening (onWorkbenchChanged:)."

	list ifNil: [ ^ self stopListening ].
	anAnnouncement workbench == workbench ifTrue: [ ^ self ].
	self isAttachedToSceneGraph
		ifFalse: [ ^ self workbench: anAnnouncement workbench ].
	BlTaskAction
		enqueueElement: self
		action: [ self workbench: anAnnouncement workbench ]
]

{ #category : 'updating' }
GtLWorkbenchHomeCardElement >> onWorkbenchChanged: anAnnouncement [
	"Only the card of an earlier version, which has no list, subscribed this selector. Loaded into a workbench image whose home still shows such a card, it stops listening instead of failing, until the home builds its cards again."

	self stopListening
]

{ #category : 'updating' }
GtLWorkbenchHomeCardElement >> onWorkbenchStateChanged: anAnnouncement [
	"A row repaints itself; only the counts and the note may change."

	self queueUpdateFor: #workSession
]

{ #category : 'actions' }
GtLWorkbenchHomeCardElement >> openInATab: anEvent [
	"On the GT home no pager takes a spawned tool: it opens in a tab, as the Chat card's do (GtLWorldRegistrySubscriptionHandler>>#onPhlowObjectToSpawn:)."

	anEvent consumed: true.
	BlSpace new
		withCommonSettings;
		title: (String
				streamContents: [ :aStream | anEvent object gtDisplayOn: aStream ]
				limitedTo: 30);
		inPager: [ anEvent tool ];
		showFrom: self
]

{ #category : 'accessing' }
GtLWorkbenchHomeCardElement >> rowTitles [
	^ ((list query // GtLWorkSessionRowElement) all
		collect: [ :each | each titleText ]) asArray
]

{ #category : 'accessing' }
GtLWorkbenchHomeCardElement >> rows [
	^ (list query // GtLWorkSessionRowElement) all
]

{ #category : 'accessing' }
GtLWorkbenchHomeCardElement >> sessionsList [
	^ list
]

{ #category : 'accessing' }
GtLWorkbenchHomeCardElement >> shownCountsText [
	"How many work sessions, and how many in each state; nothing while there are none, and the note says why."

	| aCount |
	workbench ifNil: [ ^ '' ].
	aCount := workbench workSessions size.
	aCount = 0 ifTrue: [ ^ '' ].
	^ aCount printString
		, (workbench stateCountsText ifNotEmpty: [ :aText | ' · ' , aText ])
]

{ #category : 'accessing' }
GtLWorkbenchHomeCardElement >> shownNoteText [
	^ noteEditor isVisible ifTrue: [ noteEditor text asString ] ifFalse: [ '' ]
]

{ #category : 'accessing' }
GtLWorkbenchHomeCardElement >> shownWorkSessions [
	"Newest first; of one minute, the one the catalog has later first; one without a creation time (an unreadable descriptor) last."

	| theWorkSessions anEpoch |
	workbench ifNil: [ ^ #() ].
	theWorkSessions := workbench workSessions asArray.
	anEpoch := DateAndTime epoch.
	^ theWorkSessions
		sorted: [ :each | each created ifNil: [ anEpoch ] ] descending
				, [ :each | theWorkSessions indexOf: each ] descending
]

{ #category : 'updating' }
GtLWorkbenchHomeCardElement >> stopListening [
	workbench ifNotNil: [ :aWorkbench | aWorkbench announcer unsubscribe: self ].
	activationAnnouncer ifNotNil: [ :anAnnouncer | anAnnouncer unsubscribe: self ]
]

{ #category : 'updating' }
GtLWorkbenchHomeCardElement >> updateContent [
	| theWorkSessions |
	theWorkSessions := self shownWorkSessions.
	list
		items: theWorkSessions;
		visibility: (theWorkSessions
				ifEmpty: [ BlVisibility hidden ]
				ifNotEmpty: [ BlVisibility visible ]).
	self updateHeader
]

{ #category : 'updating' }
GtLWorkbenchHomeCardElement >> updateFor: theAspects [
	(theAspects includes: #sessions)
		ifTrue: [ self updateContent ]
		ifFalse: [ self updateHeader ]
]

{ #category : 'updating' }
GtLWorkbenchHomeCardElement >> updateHeader [
	"The lease can change without an announcement (another workbench image quits): it is read again at each update."

	| aNote |
	countLabel text: self shownCountsText.
	aNote := self noteText.
	noteEditor
		text: aNote;
		visibility: (aNote ifEmpty: [ BlVisibility gone ] ifNotEmpty: [ BlVisibility visible ]).
	buttonsPane
		childWithId: #newSession
		ifFound: [ :aButton | aButton enabled: workbench isReadOnly not ]
		ifNone: [  ].
	buttonsPane
		childWithId: #continueConversation
		ifFound: [ :aButton | 
			aButton
				enabled: (workbench isReadOnly not
						and: [ workbench newSessionDraft continuableConversations notNil ]) ]
		ifNone: [  ]
]

{ #category : 'accessing' }
GtLWorkbenchHomeCardElement >> workbench [
	^ workbench
]

{ #category : 'accessing' }
GtLWorkbenchHomeCardElement >> workbench: aWorkbenchOrNil [
	"Nil in an agent image, which manages no work sessions: the card then only says so. A change of the categories only is ignored: the card shows none."

	workbench ifNotNil: [ workbench announcer unsubscribe: self ].
	workbench := aWorkbenchOrNil.
	activationError := nil.
	buttonsPane removeChildren.
	workbench
		ifNotNil: [ :aWorkbench | 
			aWorkbench announcer weak
				when: GtLWorkbenchWorkSessionsChanged - GtLWorkbenchCategoriesChanged
					send: #onSessionsChanged:
					to: self;
				when: GtLWorkSessionChanged , GtLWorkbenchDeactivated
							, GtLWorkbenchDeactivationLifted , GtLWorkbenchActivated
					send: #onWorkbenchStateChanged:
					to: self.
			buttonsPane
				addChildren: ({GtLWorkSessionRequestElement newSessionButtonOn: aWorkbench.
						self newContinueConversationButton.
						self newWorkbenchButton}
						collect: [ :each | 
							each
								margin: (BlInsets
										top: 0
										left: 0
										bottom: 4
										right: 6) ]) ].
	self updateContent
]
