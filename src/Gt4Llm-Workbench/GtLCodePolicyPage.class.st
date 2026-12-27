"
I am the page that Change agent image code opens for a stopped work session: which workbench code its image runs at the next start.

My Agent image code view lists each code policy ({{gtClass:GtLCodePolicy}}) with what it would do at the next start, given the image's code as the workbench image knows it, or why it is refused; the current one is marked. Choosing one runs the operation ({{gtMethod:GtLCodePolicyPage>>#choose:}}), and once it ended, however it ended, I show its outcome.
"
Class {
	#name : 'GtLCodePolicyPage',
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
GtLCodePolicyPage class >> workSession: aWorkSession [
	^ self new setWorkSession: aWorkSession
]

{ #category : 'announcing' }
GtLCodePolicyPage >> announcer [
	^ announcer ifNil: [ announcer := Announcer new ]
]

{ #category : 'actions' }
GtLCodePolicyPage >> choose: aCodePolicy [
	"Runs Change agent image code with aCodePolicy; when it ends, however it ends (also refused), I show its outcome."

	| anOperation |
	outcome := 'changing to ' , aCodePolicy label.
	anOperation := workSession newOperation: #changeCodePolicy with: aCodePolicy.
	anOperation
		whenEnded: [ :anEndedOperation | 
			outcome := anEndedOperation isDone
					ifTrue: [ anEndedOperation steps last message ]
					ifFalse: [ anEndedOperation summary ].
			self announcer
				announce: (GtLWorkSessionChanged new
						workSession: workSession;
						aspect: #codePolicy;
						yourself) ].
	^ workSession submit: anOperation
]

{ #category : 'accessing' }
GtLCodePolicyPage >> codePolicies [
	^ (workSession workbench formChoiceClassesUnder: GtLCodePolicy)
		collect: [ :each | each new ]
]

{ #category : 'gt-extensions' }
GtLCodePolicyPage >> gtCodePoliciesFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Agent image code';
		priority: 1;
		question: 'Which workbench code should the image of this work session run at its next start, and what does each choice do with the code it has? A click on a row opens the image''s code, with what a code version is.';
		items: [ self codePolicies ];
		column: 'Choice'
			text: [ :each | (self isCurrent: each) ifTrue: [ each label , ' (now)' ] ifFalse: [ each label ] ]
			width: 250;
		column: 'At the next start'
			stencil: [ :each | 
				BrEditor new
					aptitude: BrGlamorousRegularEditorAptitude;
					text: (self nextStartTextOf: each) asRopedText;
					beReadOnlyWithSelection;
					hMatchParent;
					vFitContent;
					padding: (BlInsets top: 4 bottom: 4) ];
		column: ''
			stencil: [ :each | 
				BrButton new
					aptitude: BrGlamorousButtonWithLabelAptitude;
					label: 'Choose';
					id: ('choose-' , each formChoice) asSymbol;
					disabled: (self isCurrent: each);
					action: [ self choose: each ] ]
			width: 90;
		send: [ :each | workSession agentImageCode ];
		updateWhen: GtLWorkSessionChanged in: [ self announcer ]
]

{ #category : 'testing' }
GtLCodePolicyPage >> isCurrent: aCodePolicy [
	^ workSession spec codePolicy isSameChoiceAs: aCodePolicy
]

{ #category : 'accessing' }
GtLCodePolicyPage >> nextStartTextOf: aCodePolicy [
	"What aCodePolicy would do at the next start with the image's code as the workbench image knows it, or why it is refused."

	| aCode |
	aCode := workSession agentImageCode.
	^ (aCodePolicy problemsWith: aCode)
		ifEmpty: [ aCodePolicy outcomeFor: aCode ]
		ifNotEmpty: [ :theProblems | 'refused: ' , theProblems first ]
]

{ #category : 'accessing' }
GtLCodePolicyPage >> outcome [
	"What the last choice did, or nil."

	^ outcome
]

{ #category : 'initialization' }
GtLCodePolicyPage >> setWorkSession: aWorkSession [
	workSession := aWorkSession
]

{ #category : 'accessing' }
GtLCodePolicyPage >> workSession [
	^ workSession
]
