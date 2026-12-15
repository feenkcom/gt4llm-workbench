"
I show the steps of one operation, each with its state, progress and message, and a progress bar for the running step; after a failure, its message in one line. A click on the summary, its inspect button or the failure line opens the operation (on its Failure, Plan or Steps view); a click on a step opens the step. Cancel and Debug stay beside the summary.
"
Class {
	#name : 'GtLOperationProgressElement',
	#superclass : 'BrVerticalPane',
	#instVars : [
		'operation'
	],
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'updating' }
GtLOperationProgressElement >> buttons [
	operation isEnded
		ifFalse: [ ^ {self
					newButton: 'Cancel'
					id: #cancel
					action: [ operation cancel ]} ].
	operation isFailed
		ifTrue: [ ^ {self
					newButton: 'Debug'
					id: #debug
					action: [ operation failure debug ]} ].
	^ #()
]

{ #category : 'initialization' }
GtLOperationProgressElement >> initialize [
	super initialize.
	self
		hMatchParent;
		vFitContent;
		padding: (BlInsets top: 4)
]

{ #category : 'building' }
GtLOperationProgressElement >> make: anElement spawn: aBlock [
	"Rows are rebuilt on every change of the operation, so the hover and the click live on the row itself."

	anElement
		when: BlMouseEnterEvent
			do: [ :anEvent | anElement background: (Color gray alpha: 0.12) ];
		when: BlMouseLeaveEvent
			do: [ :anEvent | anElement background: BlBackground transparent ];
		when: BlClickEvent
			do: [ :anEvent | 
				anEvent consumed: true.
				anElement phlow spawnObject: aBlock value ].
	^ anElement
]

{ #category : 'updating' }
GtLOperationProgressElement >> newBarFor: aFraction [
	^ BrProgress new
		aptitude: BrGlamorousProgressWithLabelAptitude new;
		fraction: aFraction;
		constraintsDo: [ :c | 
			c horizontal exact: 120.
			c vertical fitContent ]
]

{ #category : 'updating' }
GtLOperationProgressElement >> newButton: aLabel id: aSymbol action: aBlock [
	^ BrButton new
		aptitude: BrGlamorousButtonWithLabelAptitude new;
		label: aLabel;
		id: aSymbol;
		action: aBlock
]

{ #category : 'building' }
GtLOperationProgressElement >> newFailureLine [
	| aFailure |
	aFailure := operation failure.
	^ self
		make: (BrLabel new
				id: #'progress-failure';
				aptitude: (BrGlamorousLabelAptitude new
						fontSize: 11;
						foreground: BrGlamorousColors errorBorderColor);
				hMatchParent;
				padding: (BlInsets top: 2 bottom: 2);
				text: (aFailure
						ifNil: [ operation summary ]
						ifNotNil: [ (aFailure messageText ifNil: [ aFailure printString ]) lines
								ifEmpty: [ aFailure printString ]
								ifNotEmpty: [ :theLines | theLines first ] ]))
		spawn: [ operation ]
]

{ #category : 'building' }
GtLOperationProgressElement >> newInspectButton [
	^ BrButton new
		id: #'progress-inspect';
		aptitude: BrGlamorousButtonWithIconAptitude;
		beSmallSize;
		icon: BrGlamorousVectorIcons inspect;
		label: 'Inspect the operation: its failure, plan and steps';
		action: [ :aButton | aButton phlow spawnObject: operation ]
]

{ #category : 'updating' }
GtLOperationProgressElement >> newStepRowFor: aStep [
	| aRow |
	aRow := BrHorizontalPane new
			hMatchParent;
			vFitContent;
			cellSpacing: 8.
	aRow
		addChild: (BrLabel new
				aptitude: (BrGlamorousLabelAptitude new fontSize: 11);
				hExact: 70;
				text: aStep stateText).
	aRow
		addChild: (BrLabel new
				aptitude: (BrGlamorousLabelAptitude new fontSize: 11);
				hExact: 200;
				text: aStep label).
	aStep fraction
		ifNotNil: [ :aFraction | aRow addChild: (self newBarFor: aFraction) ].
	aRow
		addChild: (BrLabel new
				aptitude: (BrGlamorousLabelAptitude new
						fontSize: 11;
						foreground: Color gray);
				hMatchParent;
				text: (aStep message ifNil: [ aStep progressText ])).
	^ self make: aRow spawn: [ aStep ]
]

{ #category : 'building' }
GtLOperationProgressElement >> newSummaryRow [
	| aRow |
	aRow := BrHorizontalPane new
			id: #'progress-operation';
			hMatchParent;
			vFitContent;
			alignCenterLeft;
			cellSpacing: 8;
			addChildren: {BrLabel new
						aptitude: BrGlamorousLabelAptitude new bold;
						hMatchParent;
						text: operation summary.
					self newInspectButton} , self buttons.
	^ self make: aRow spawn: [ operation ]
]

{ #category : 'accessing' }
GtLOperationProgressElement >> operation [
	^ operation
]

{ #category : 'accessing' }
GtLOperationProgressElement >> operation: anOperation [
	operation := anOperation.
	self updateContent
]

{ #category : 'updating' }
GtLOperationProgressElement >> updateContent [
	self removeChildren.
	operation ifNil: [ ^ self ].
	self addChild: self newSummaryRow.
	operation isFailed ifTrue: [ self addChild: self newFailureLine ].
	operation steps
		doWithIndex: [ :each :anIndex | 
			self
				addChild: ((self newStepRowFor: each)
						id: ('progress-step-' , anIndex printString) asSymbol;
						yourself) ]
]
