"
I am the Requests view of a work session's pending agent requests ({{gtClass:GtLPendingAgentRequests}}), which Answer the agent in its Actions menu opens: what the agent waits for, and how to answer it.

A permission request has one button per option, a question one field per answer with Submit and Skip; a request's buttons are disabled while its answer runs. Above them a note says what the last answer did, that the requests are being read, or that nothing is pending and why. I follow the pending requests and show them again after each change.
"
Class {
	#name : 'GtLPendingAgentRequestsElement',
	#superclass : 'BrVerticalPane',
	#instVars : [
		'pendingRequests',
		'updater'
	],
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'building' }
GtLPendingAgentRequestsElement >> choicesFor: aField in: aDraft [
	"One choice in a toggle group, or several as toggles of their own."

	| theToggles |
	theToggles := aField options
			withIndexCollect: [ :anOption :anIndex | 
				| aToggle |
				aToggle := BrToggle new
						aptitude: BrGlamorousToggleWithLabelAptitude new;
						label: anOption value;
						id: ('question-' , aField key , '-' , anIndex printString) asSymbol;
						activated: (aField isMultiple
								ifTrue: [ ((aDraft answerAt: aField key) ifNil: [ #() ]) includes: anOption key ]
								ifFalse: [ (aDraft answerAt: aField key) = anOption key ]).
				aField isMultiple
					ifTrue: [ aToggle
							when: BrToggleActivatedEvent
								do: [ :anEvent | aDraft toggle: anOption key at: aField key ];
							when: BrToggleDeactivatedEvent
								do: [ :anEvent | aDraft toggle: anOption key at: aField key ] ]
					ifFalse: [ aToggle
							when: BrToggleActivatedEvent
							do: [ :anEvent | aDraft answerAt: aField key put: anOption key ] ].
				aToggle ].
	aField isMultiple
		ifTrue: [ ^ BrHorizontalPane new
				hMatchParent;
				vFitContent;
				cellSpacing: 4;
				addChildren: theToggles ].
	^ BrToggleGroup new
		aptitude: BrGlamorousToggleGroupAptitude new;
		addToggles: theToggles
]

{ #category : 'building' }
GtLPendingAgentRequestsElement >> editorFor: aField in: aDraft [
	| anEditor |
	anEditor := BrEditor new
			aptitude: BrGlamorousRegularEditorAptitude new;
			border: (BlBorder paint: Color lightGray width: 1);
			padding: (BlInsets all: 4);
			hMatchParent;
			vFitContent;
			id: ('question-' , aField key) asSymbol;
			text: ((aDraft answerAt: aField key)
					ifNil: [ '' ]
					ifNotNil: [ :aValue | aValue asString ]).
	anEditor editor
		when: BrTextEditorModifiedEvent
		do: [ :anEvent | aDraft answerAt: aField key put: anEvent text asString ].
	^ anEditor
]

{ #category : 'building' }
GtLPendingAgentRequestsElement >> fieldElementFor: aField in: aDraft [
	^ BrVerticalPane new
		hMatchParent;
		vFitContent;
		cellSpacing: 2;
		addChild: (BrEditor new
				aptitude: BrGlamorousRegularEditorAptitude new;
				beReadOnlyWithoutSelection;
				hMatchParent;
				vFitContent;
				text: aField title asRopedText
						, ((aField description ifEmpty: [ '' ] ifNotEmpty: [ :aText | '  ' , aText ])
								asRopedText foreground: GtLTextStyles hintColor));
		addChild: (aField hasOptions
				ifTrue: [ self choicesFor: aField in: aDraft ]
				ifFalse: [ self editorFor: aField in: aDraft ]);
		yourself
]

{ #category : 'initialization' }
GtLPendingAgentRequestsElement >> initialize [
	super initialize.
	self
		hMatchParent;
		vFitContent;
		cellSpacing: 12;
		padding: (BlInsets all: 10).
	updater := GtLAnnouncementUpdater new element: self selector: #updateContent
]

{ #category : 'building' }
GtLPendingAgentRequestsElement >> newHeading: aString askedBy: aRequest [
	^ BrEditor new
		aptitude: BrGlamorousRegularEditorAptitude new bold;
		beReadOnlyWithoutSelection;
		hMatchParent;
		vFitContent;
		text: aString
				, (aRequest agentName
						ifNil: [ '' ]
						ifNotNil: [ '  (asked by ' , aRequest askedBy , ')' ])
]

{ #category : 'building' }
GtLPendingAgentRequestsElement >> newNote: aString [
	^ BrEditor new
		aptitude: (BrGlamorousRegularEditorAptitude new
				italic;
				foreground: GtLTextStyles hintColor);
		beReadOnlyWithoutSelection;
		hMatchParent;
		vFitContent;
		text: aString
]

{ #category : 'building' }
GtLPendingAgentRequestsElement >> optionButtonsFor: aPendingPermission [
	^ BrHorizontalPane new
		hMatchParent;
		vFitContent;
		cellSpacing: 6;
		addChildren: (aPendingPermission options
				collect: [ :anOption | 
					BrButton new
						aptitude: BrGlamorousButtonWithLabelAptitude;
						label: anOption name;
						id: ('permission-option-' , anOption id asString) asSymbol;
						enabled: (pendingRequests isAnswering: aPendingPermission) not;
						action: [ pendingRequests answer: aPendingPermission with: anOption id ] ])
]

{ #category : 'accessing' }
GtLPendingAgentRequestsElement >> pendingRequests [
	^ pendingRequests
]

{ #category : 'accessing' }
GtLPendingAgentRequestsElement >> pendingRequests: aPendingAgentRequests [
	pendingRequests := aPendingAgentRequests.
	updater follow: aPendingAgentRequests announcer on: GtLWorkSessionChanged.
	self updateContent
]

{ #category : 'building' }
GtLPendingAgentRequestsElement >> permissionElementFor: aPendingPermission [
	^ BrVerticalPane new
		hMatchParent;
		vFitContent;
		cellSpacing: 4;
		id: ('permission-' , aPendingPermission requestId asString) asSymbol;
		addChild: (self
				newHeading: (aPendingPermission title ifEmpty: [ 'a tool call' ])
				askedBy: aPendingPermission);
		addChild: (self optionButtonsFor: aPendingPermission);
		yourself
]

{ #category : 'building' }
GtLPendingAgentRequestsElement >> questionButtonsFor: aPendingQuestion [
	| isEnabled |
	isEnabled := (pendingRequests isAnswering: aPendingQuestion) not.
	^ BrHorizontalPane new
		hMatchParent;
		vFitContent;
		cellSpacing: 6;
		addChildren: (aPendingQuestion isSupported
				ifTrue: [ {BrButton new
							aptitude: BrGlamorousButtonWithLabelAptitude;
							label: 'Submit';
							id: #'question-submit';
							enabled: isEnabled;
							action: [ pendingRequests submit: aPendingQuestion ]} ]
				ifFalse: [ #() ]);
		addChild: (BrButton new
				aptitude: BrGlamorousButtonWithLabelAptitude;
				label: 'Skip';
				id: #'question-skip';
				enabled: isEnabled;
				action: [ pendingRequests skip: aPendingQuestion ]);
		yourself
]

{ #category : 'building' }
GtLPendingAgentRequestsElement >> questionElementFor: aPendingQuestion [
	| aDraft aPane |
	aDraft := pendingRequests draftFor: aPendingQuestion.
	aPane := BrVerticalPane new
			hMatchParent;
			vFitContent;
			cellSpacing: 6;
			id: ('question-' , aPendingQuestion requestId asString) asSymbol;
			addChild: (self newHeading: aPendingQuestion message askedBy: aPendingQuestion);
			yourself.
	aPendingQuestion isSupported
		ifFalse: [ aPane
				addChild: (self
						newNote: 'The agent image cannot show this form: skip it, or open a GT window to answer it in the ACP tab') ].
	aPendingQuestion fields
		do: [ :each | aPane addChild: (self fieldElementFor: each in: aDraft) ].
	^ aPane
		addChild: (self questionButtonsFor: aPendingQuestion);
		yourself
]

{ #category : 'updating' }
GtLPendingAgentRequestsElement >> updateContent [
	self removeChildren.
	pendingRequests outcome
		ifNotNil: [ :anOutcome | 
			self
				addChild: ((self newNote: anOutcome)
						id: #'permission-outcome';
						yourself) ].
	pendingRequests requests
		ifNil: [ ^ self
				addChild: ((self newNote: 'Reading what the agent waits for from the agent image…')
						id: #'permission-reading';
						yourself) ].
	pendingRequests requests
		ifEmpty: [ ^ self
				addChild: ((self
						newNote: (pendingRequests refusal
								ifNil: [ 'Nothing is pending: the agent waits for no permission and no answer.' ]))
						id: #'permission-none';
						yourself) ].
	pendingRequests requests do: [ :each | self addChild: (each elementIn: self) ]
]
