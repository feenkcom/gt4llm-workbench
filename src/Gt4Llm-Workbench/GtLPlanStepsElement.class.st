"
I am the numbered steps of an operation's plan, as a person reads them: each step's label with its marker (guard, commit point, loses work), and under it its intent in grey. A step the host cannot run says so in red, with the host's reason in place of the intent ({{gtMethod:GtLWorkSessionOperation>>#hostRefusalOf:}}).

The Plan view of an operation ({{gtMethod:GtLWorkSessionOperation>>#gtPlanFor:}}) and the Steps view of {{gtClass:GtLOperationHelp}} show me, so both draw the steps the same way. I show the steps of the operation I am given ({{gtMethod:GtLPlanStepsElement>>#operation:}}), and change nothing.
"
Class {
	#name : 'GtLPlanStepsElement',
	#superclass : 'BrVerticalPane',
	#instVars : [
		'operation'
	],
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'initialization' }
GtLPlanStepsElement >> initialize [
	super initialize.
	self
		id: #'plan-steps';
		hMatchParent;
		vFitContent;
		cellSpacing: 6
]

{ #category : 'building' }
GtLPlanStepsElement >> newRowOf: aStep at: anIndex [
	| aText aRefusal |
	aText := (anIndex printString , '. ' , aStep label) asRopedText.
	aRefusal := operation hostRefusalOf: aStep.
	aRefusal
		ifNotNil: [ aText
				append: ('  refused by the host' asRopedText bold foreground: self refusalColor);
				append: String cr asRopedText;
				append: (aRefusal asString asRopedText foreground: self refusalColor) ]
		ifNil: [ aStep markerText
				ifNotEmpty: [ :aMarker | aText append: ('  ' , aMarker) asRopedText bold ].
			aStep intent
				ifNotNil: [ :anIntent | 
					aText
						append: String cr asRopedText;
						append: (anIntent asRopedText foreground: GtLTextStyles hintColor) ] ].
	^ BrEditor new
		aptitude: BrGlamorousRegularEditorAptitude new;
		beReadOnlyWithoutSelection;
		hMatchParent;
		vFitContent;
		text: aText
]

{ #category : 'accessing' }
GtLPlanStepsElement >> operation [
	^ operation
]

{ #category : 'accessing' }
GtLPlanStepsElement >> operation: anOperation [
	operation := anOperation.
	self removeChildren.
	operation steps
		doWithIndex: [ :aStep :anIndex | self addChild: (self newRowOf: aStep at: anIndex) ]
]

{ #category : 'building' }
GtLPlanStepsElement >> refusalColor [
	^ BrGlamorousColors failureBackgroundColor darker
]
