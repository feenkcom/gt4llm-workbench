"
I am the page that Answer permission opens: what the live run of a work session waits for, its permission requests and questions, a sub-agent's too.

I read them through the launch mode of the work session, which the form calls its run mode ({{gtMethod:GtLWorkSession>>#pendingRequestsThen:}}): a run through ACP asks its agent image, in the workbench's scheduler, never in the UI process; a launch mode that cannot answer the agent from the workbench says so, and I show why. A permission has one button per option, a question one field per answer with Submit and Skip. An answer is an operation ({{gtMethod:GtLPermissionsPage>>#answer:}}): its buttons stay disabled until it ended, then I show its outcome and read the requests again.
"
Class {
	#name : 'GtLPermissionsPage',
	#superclass : 'Object',
	#instVars : [
		'workSession',
		'refusal',
		'requests',
		'isReading',
		'answering',
		'outcome',
		'drafts',
		'announcer'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'instance creation' }
GtLPermissionsPage class >> workSession: aWorkSession [
	^ self new setWorkSession: aWorkSession
]

{ #category : 'announcing' }
GtLPermissionsPage >> announcer [
	^ announcer ifNil: [ announcer := Announcer new ]
]

{ #category : 'actions' }
GtLPermissionsPage >> answer: anAnswer [
	"Starts Answer permission; the request's buttons are disabled until it ends, then the page shows its outcome and reads the requests again."

	answering add: anAnswer requestId.
	outcome := 'answering: ' , anAnswer printString.
	self changed.
	^ workSession
		answerPermission: anAnswer
		thenDo: [ :anOperation | self answered: anAnswer by: anOperation ]
]

{ #category : 'actions' }
GtLPermissionsPage >> answer: aPendingPermission with: anOptionId [
	^ self answer: (aPendingPermission answerWith: anOptionId)
]

{ #category : 'actions' }
GtLPermissionsPage >> answered: anAnswer by: anOperation [
	answering remove: anAnswer requestId ifAbsent: [ nil ].
	outcome := anOperation isDone
			ifTrue: [ anOperation steps last message ]
			ifFalse: [ anOperation summary ].
	self refresh
]

{ #category : 'announcing' }
GtLPermissionsPage >> changed [
	self announcer
		announce: (GtLWorkSessionChanged new
				workSession: workSession;
				aspect: #pendingRequests;
				yourself)
]

{ #category : 'views' }
GtLPermissionsPage >> choicesFor: aField in: aDraft [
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

{ #category : 'accessing' }
GtLPermissionsPage >> draftFor: aPendingQuestion [
	"The answer being filled in for a question, kept while the page updates."

	^ drafts
		at: aPendingQuestion requestId
		ifAbsentPut: [ aPendingQuestion newAnswer ]
]

{ #category : 'views' }
GtLPermissionsPage >> editorFor: aField in: aDraft [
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

{ #category : 'views' }
GtLPermissionsPage >> fieldElementFor: aField in: aDraft [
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
								asRopedText foreground: Color gray));
		addChild: (aField hasOptions
				ifTrue: [ self choicesFor: aField in: aDraft ]
				ifFalse: [ self editorFor: aField in: aDraft ]);
		yourself
]

{ #category : 'views' }
GtLPermissionsPage >> gtPermissionsFor: aView [
	<gtView>
	^ aView explicit
		title: 'Permissions';
		priority: 1;
		question: 'Which permission requests and questions does the agent wait for, and how do I answer them?';
		stencil: [ (requests isNil and: [ isReading not ]) ifTrue: [ self refresh ].
			self requestsElement ];
		updateWhen: GtLWorkSessionChanged in: [ self announcer ];
		actionButtonIcon: BrGlamorousVectorIcons refresh
			tooltip: 'Read the requests again'
			action: [ self refresh ]
]

{ #category : 'testing' }
GtLPermissionsPage >> isAnswering: aRequest [
	^ answering includes: aRequest requestId
]

{ #category : 'views' }
GtLPermissionsPage >> newHeading: aString askedBy: aRequest [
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

{ #category : 'views' }
GtLPermissionsPage >> newNote: aString [
	^ BrEditor new
		aptitude: (BrGlamorousRegularEditorAptitude new
				italic;
				foreground: Color gray);
		beReadOnlyWithoutSelection;
		hMatchParent;
		vFitContent;
		text: aString
]

{ #category : 'views' }
GtLPermissionsPage >> optionButtonsFor: aPendingPermission [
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
						enabled: (self isAnswering: aPendingPermission) not;
						action: [ self answer: aPendingPermission with: anOption id ] ])
]

{ #category : 'accessing' }
GtLPermissionsPage >> outcome [
	"What the last answer did, or nil before the first."

	^ outcome
]

{ #category : 'views' }
GtLPermissionsPage >> permissionElementFor: aPendingPermission [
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

{ #category : 'printing' }
GtLPermissionsPage >> printOn: aStream [
	aStream
		nextPutAll: 'Answer permission of ';
		nextPutAll: workSession name asString
]

{ #category : 'views' }
GtLPermissionsPage >> questionButtonsFor: aPendingQuestion [
	| isEnabled |
	isEnabled := (self isAnswering: aPendingQuestion) not.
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
							action: [ self submit: aPendingQuestion ]} ]
				ifFalse: [ #() ]);
		addChild: (BrButton new
				aptitude: BrGlamorousButtonWithLabelAptitude;
				label: 'Skip';
				id: #'question-skip';
				enabled: isEnabled;
				action: [ self skip: aPendingQuestion ]);
		yourself
]

{ #category : 'views' }
GtLPermissionsPage >> questionElementFor: aPendingQuestion [
	| aDraft aPane |
	aDraft := self draftFor: aPendingQuestion.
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

{ #category : 'actions' }
GtLPermissionsPage >> refresh [
	"Reads the requests again through the workbench's scheduler, never in the caller's process."

	isReading := true.
	self changed.
	workSession
		pendingRequestsThen: [ :theRequests :aRefusal | 
			requests := theRequests.
			refusal := aRefusal.
			isReading := false.
			drafts := drafts
					select: [ :aDraft | theRequests anySatisfy: [ :each | each requestId = aDraft requestId ] ].
			self changed ]
]

{ #category : 'accessing' }
GtLPermissionsPage >> refusal [
	"Why the image could not list the requests (an older agent-image package, no answer), or nil."

	^ refusal
]

{ #category : 'accessing' }
GtLPermissionsPage >> requests [
	"The pending GtLPendingPermission and GtLPendingQuestion as last read; nil before the first reading."

	^ requests
]

{ #category : 'views' }
GtLPermissionsPage >> requestsElement [
	| aPane |
	aPane := BrVerticalPane new
			hMatchParent;
			vFitContent;
			cellSpacing: 12;
			padding: (BlInsets all: 10).
	outcome
		ifNotNil: [ aPane
				addChild: ((self newNote: outcome)
						id: #'permission-outcome';
						yourself) ].
	requests
		ifNil: [ ^ aPane
				addChild: ((self newNote: 'Reading what the agent waits for from the agent image…')
						id: #'permission-reading';
						yourself) ].
	requests
		ifEmpty: [ ^ aPane
				addChild: ((self
						newNote: (refusal
								ifNil: [ 'Nothing is pending: the agent waits for no permission and no answer.' ]))
						id: #'permission-none';
						yourself) ].
	requests do: [ :each | aPane addChild: (each elementIn: self) ].
	^ aPane
]

{ #category : 'initialization' }
GtLPermissionsPage >> setWorkSession: aWorkSession [
	workSession := aWorkSession.
	isReading := false.
	answering := Set new.
	drafts := Dictionary new
]

{ #category : 'actions' }
GtLPermissionsPage >> skip: aPendingQuestion [
	^ self
		answer: (aPendingQuestion newAnswer
				beSkipped;
				yourself)
]

{ #category : 'actions' }
GtLPermissionsPage >> submit: aPendingQuestion [
	^ self answer: (self draftFor: aPendingQuestion)
]

{ #category : 'accessing' }
GtLPermissionsPage >> workSession [
	^ workSession
]
