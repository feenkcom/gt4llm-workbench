"
I am the page Change workbench code opens for a stopped work session: each code sync, what it would do at the next start with the image's code as the manager knows it (the status of the last start, else the image source), and why one is refused. Choosing one runs the operation; I then show its outcome.
"
Class {
	#name : 'GtLCodeSyncPage',
	#superclass : 'Object',
	#instVars : [
		'workSession',
		'outcome',
		'announcer'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'instance creation' }
GtLCodeSyncPage class >> workSession: aWorkSession [
	^ self new setWorkSession: aWorkSession
]

{ #category : 'announcing' }
GtLCodeSyncPage >> announcer [
	^ announcer ifNil: [ announcer := Announcer new ]
]

{ #category : 'actions' }
GtLCodeSyncPage >> choose: aCodeSync [
	"Runs Change workbench code with aCodeSync; when it ends, however it ends (also refused), I show its outcome."

	| anOperation |
	outcome := 'changing to ' , aCodeSync label.
	anOperation := workSession newOperation: #changeCodeSync with: aCodeSync.
	anOperation
		whenEnded: [ :anEndedOperation | 
			outcome := anEndedOperation isDone
					ifTrue: [ anEndedOperation steps last message ]
					ifFalse: [ anEndedOperation summary ].
			self announcer
				announce: (GtLWorkSessionChanged new
						workSession: workSession;
						aspect: #codeSync;
						yourself) ].
	^ workSession submit: anOperation
]

{ #category : 'accessing' }
GtLCodeSyncPage >> codeSyncs [
	^ (workSession workbench formChoiceClassesUnder: GtLCodeSync)
		collect: [ :each | each new ]
]

{ #category : 'gt-extensions' }
GtLCodeSyncPage >> gtCodeSyncsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Workbench code';
		priority: 1;
		question: 'Which workbench code should the image of this work session run at its next start, and what does each choice do with the code it has? A click on a row opens the image''s code, with what a code version is.';
		items: [ self codeSyncs ];
		column: 'Choice'
			text: [ :each | (self isCurrent: each) ifTrue: [ each label , ' (now)' ] ifFalse: [ each label ] ]
			width: 290;
		column: 'At the next start' text: [ :each | self nextStartTextOf: each ];
		column: ''
			stencil: [ :each | 
				BrButton new
					aptitude: BrGlamorousButtonWithLabelAptitude;
					label: 'Choose';
					id: ('choose-' , each formChoice) asSymbol;
					disabled: (self isCurrent: each);
					action: [ self choose: each ] ]
			width: 90;
		send: [ :each | workSession sessionImageCode ];
		updateWhen: GtLWorkSessionChanged in: [ self announcer ]
]

{ #category : 'testing' }
GtLCodeSyncPage >> isCurrent: aCodeSync [
	^ workSession spec codeSync isSameChoiceAs: aCodeSync
]

{ #category : 'accessing' }
GtLCodeSyncPage >> nextStartTextOf: aCodeSync [
	"What aCodeSync would do at the next start with the image's code as the manager knows it, or why it is refused."

	| aCode |
	aCode := workSession sessionImageCode.
	^ (aCodeSync problemsWith: aCode)
		ifEmpty: [ aCodeSync outcomeFor: aCode ]
		ifNotEmpty: [ :theProblems | 'refused: ' , theProblems first ]
]

{ #category : 'accessing' }
GtLCodeSyncPage >> outcome [
	"What the last choice did, or nil."

	^ outcome
]

{ #category : 'initialization' }
GtLCodeSyncPage >> setWorkSession: aWorkSession [
	workSession := aWorkSession
]

{ #category : 'accessing' }
GtLCodeSyncPage >> workSession [
	^ workSession
]
