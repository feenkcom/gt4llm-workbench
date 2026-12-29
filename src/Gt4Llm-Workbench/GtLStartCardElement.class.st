"
I am the Work sessions card of GT's Start section, the way in to the work sessions of the workbench image.

I list the work sessions newest first, each a compact row with its colour, title and state ({{gtClass:GtLWorkSessionRowElement}}), under their counts by state; a click on a row opens its work session. My buttons are New session… (the New session form in a dropdown), Continue a conversation… (the same form, searching the conversations the agent can continue) and Workbench, which opens the workbench. A note says why when the workbench is read-only, has no work sessions yet, could not be activated (then a button inspects the error), or when this is an agent image, which has no workbench; the workbench gives the same note to the Workbench tool ({{gtMethod:GtLWorkbench>>#stateNote}}). I update in two parts: the list when the work sessions change, and the counts, the note and the buttons when a work session, the lease ({{gtClass:GtLWorkbenchLeaseChanged}}) or the activation changes, since building the list again costs most.

GT's Start section builds me with {{gtMethod:GtLStartCardElement class>>#newInHomeActivating:}} ({{gtMethod:GtHomeMultiCardGetStartedSection>>#gtLWorkbenchCardActivating:}}). An error while activating the workbench is shown in the card and never breaks the Start section. The Start section has no pager, so what I open goes to a new tab. A world saved with the Start section keeps me across image starts, so I follow the workbench each start activates ({{gtClass:GtLWorkbenchActivated}}).
"
Class {
	#name : 'GtLStartCardElement',
	#superclass : 'BrVerticalPane',
	#instVars : [
		'workbench',
		'activationAnnouncer',
		'list',
		'countLabel',
		'buttonsPane',
		'noteEditor',
		'activationError',
		'sessionsUpdater',
		'stateUpdater'
	],
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'instance creation' }
GtLStartCardElement class >> newInHomeActivating: aBlock [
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
GtLStartCardElement class >> newInHomeFor: aWorkbenchOrNil [
	"As the GT home shows me, where no pager takes what I open: it opens in a tab. GtHomeMultiCardGetStartedSection>>#gtLWorkbenchCardActivating: dresses me as a card."

	| aCard |
	aCard := self new workbench: aWorkbenchOrNil.
	aCard when: GtPhlowObjectToSpawn do: [ :anEvent | aCard openInATab: anEvent ].
	^ aCard
]

{ #category : 'accessing' }
GtLStartCardElement >> activationError: anError [
	"Why the workbench could not be activated: the card says so, and its button spawns the error, as GT's error card does (GtHomeErrorCard)."

	activationError := anError.
	buttonsPane
		removeChildren;
		addChild: self newInspectErrorButton.
	self updateHeader
]

{ #category : 'accessing' }
GtLStartCardElement >> countsText [
	^ countLabel text asString
]

{ #category : 'initialization' }
GtLStartCardElement >> initialize [
	super initialize.
	sessionsUpdater := GtLAnnouncementUpdater new
			element: self
			selector: #updateContent.
	stateUpdater := GtLAnnouncementUpdater new
			element: self
			selector: #updateHeader.
	self
		matchParent;
		padding: (BlInsets all: 10);
		cellSpacing: 4;
		background: self theme default contentBackground.
	countLabel := BrLabel new
			aptitude: GtLTextStyles greyLabelAptitude;
			id: #'start-card-counts';
			hMatchParent;
			margin: (BlInsets left: 8);
			text: ''.
	noteEditor := BrEditor new
			aptitude: GtLTextStyles stateNoteAptitude;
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
GtLStartCardElement >> listenToActivationsOf: anAnnouncer [
	activationAnnouncer ifNotNil: [ activationAnnouncer unsubscribe: self ].
	activationAnnouncer := anAnnouncer.
	anAnnouncer weak
		when: GtLWorkbenchActivated
		send: #onWorkbenchActivated:
		to: self
]

{ #category : 'initialization' }
GtLStartCardElement >> newContinueConversationButton [
	^ (GtLWorkSessionRequestElement continueConversationButtonOn: workbench)
		addAptitude: (BrGlamorousWithExplicitTooltipAptitude
				text: 'Continue a conversation the agent keeps, such as one whose folder is gone, in a new work session: the New session form, searching them');
		yourself
]

{ #category : 'initialization' }
GtLStartCardElement >> newInspectErrorButton [
	^ BrButton new
		aptitude: BrGlamorousButtonWithIconAndLabelAptitude new;
		icon: BrGlamorousVectorIcons inspect;
		label: 'Inspect the error';
		id: #'home-card-error';
		action: [ self phlow spawnObject: activationError ]
]

{ #category : 'initialization' }
GtLStartCardElement >> newWorkbenchButton [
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
GtLStartCardElement >> noteText [
	workbench
		ifNil: [ ^ activationError
				ifNil: [ 'This is an agent image: its work sessions are managed by the workbench image' ]
				ifNotNil: [ 'The workbench could not be activated: '
						, activationError messageText asString ] ].
	^ workbench stateNote
]

{ #category : 'actions' }
GtLStartCardElement >> onSelectionChanged: anEvent [
	"Deselected at once, as the Chat card's list is: a second click on the same row opens the session again."

	list
		selectedItemDo: [ :aWorkSession | 
			list deselectAll.
			self phlow spawnObject: aWorkSession ]
]

{ #category : 'updating' }
GtLStartCardElement >> onWorkbenchActivated: anAnnouncement [
	"A card outside a scene graph has no UI process that would run a task: it rebinds at once."

	anAnnouncement workbench == workbench ifTrue: [ ^ self ].
	self isAttachedToSceneGraph
		ifFalse: [ ^ self workbench: anAnnouncement workbench ].
	BlTaskAction
		enqueueElement: self
		action: [ self workbench: anAnnouncement workbench ]
]

{ #category : 'actions' }
GtLStartCardElement >> openInATab: anEvent [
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
GtLStartCardElement >> rowTitles [
	^ ((list query // GtLWorkSessionRowElement) all
		collect: [ :each | each titleText ]) asArray
]

{ #category : 'accessing' }
GtLStartCardElement >> rows [
	^ (list query // GtLWorkSessionRowElement) all
]

{ #category : 'accessing' }
GtLStartCardElement >> sessionsList [
	^ list
]

{ #category : 'accessing' }
GtLStartCardElement >> shownCountsText [
	"How many work sessions, and how many in each state; nothing while there are none, and the note says why."

	| aCount |
	workbench ifNil: [ ^ '' ].
	aCount := workbench workSessions size.
	aCount = 0 ifTrue: [ ^ '' ].
	^ aCount printString
		, (workbench stateCountsText ifNotEmpty: [ :aText | ' · ' , aText ])
]

{ #category : 'accessing' }
GtLStartCardElement >> shownNoteText [
	^ noteEditor isVisible ifTrue: [ noteEditor text asString ] ifFalse: [ '' ]
]

{ #category : 'accessing' }
GtLStartCardElement >> shownWorkSessions [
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
GtLStartCardElement >> updateContent [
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
GtLStartCardElement >> updateHeader [
	"The lease is shown as last read outside the UI process (GtLWorkbenchLease>>#currentHolder); a change of it is announced, and I update on it. New session and Continue follow GtLWorkbench>>#createRefusal."

	| aNote |
	countLabel text: self shownCountsText.
	aNote := self noteText.
	noteEditor
		text: aNote;
		visibility: (aNote ifEmpty: [ BlVisibility gone ] ifNotEmpty: [ BlVisibility visible ]).
	buttonsPane
		childWithId: #newSession
		ifFound: [ :aButton | aButton enabled: workbench createRefusal isNil ]
		ifNone: [  ].
	buttonsPane
		childWithId: #continueConversation
		ifFound: [ :aButton | 
			aButton
				enabled: (workbench createRefusal isNil
						and: [ workbench newSessionDraft continuableConversations notNil ]) ]
		ifNone: [  ]
]

{ #category : 'accessing' }
GtLStartCardElement >> workbench [
	^ workbench
]

{ #category : 'accessing' }
GtLStartCardElement >> workbench: aWorkbenchOrNil [
	"Nil in an agent image, which manages no work sessions: the card then only says so. The list is built again only when the work sessions change, which costs more than the counts and the note; a change of the categories only is ignored: the card shows none."

	workbench := aWorkbenchOrNil.
	activationError := nil.
	buttonsPane removeChildren.
	sessionsUpdater stopFollowing.
	stateUpdater stopFollowing.
	workbench
		ifNotNil: [ :aWorkbench | 
			sessionsUpdater
				follow: aWorkbench announcer
				on: GtLWorkbenchWorkSessionsChanged - GtLWorkbenchCategoriesChanged.
			stateUpdater
				follow: aWorkbench announcer
				on: GtLWorkSessionChanged , GtLWorkbenchLeaseChanged , GtLWorkbenchDeactivated
						, GtLWorkbenchDeactivationLifted , GtLWorkbenchActivated.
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
