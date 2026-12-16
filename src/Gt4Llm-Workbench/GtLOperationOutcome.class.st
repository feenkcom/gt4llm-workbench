"
I am how an operation ended: my kind (done, failed, cancelled, refused or interrupted), the reason, and the label of the step it ended at. The operation's summary, its Outcome view and the journal's operationEnded line read me.
"
Class {
	#name : 'GtLOperationOutcome',
	#superclass : 'Object',
	#instVars : [
		'kind',
		'reason',
		'step'
	],
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'instance creation' }
GtLOperationOutcome class >> fromJournalLine: aDictionary [
	"An operationEnded line."

	| anOutcome |
	anOutcome := aDictionary at: 'outcome'.
	^ self
		kind: (anOutcome at: 'kind') asSymbol
		reason: (anOutcome at: 'reason' ifAbsent: [ nil ])
		step: (anOutcome at: 'step' ifAbsent: [ nil ])
]

{ #category : 'instance creation' }
GtLOperationOutcome class >> kind: aSymbol reason: aString step: aStepLabel [
	^ self new
		setKind: aSymbol
		reason: aString
		step: aStepLabel
]

{ #category : 'converting' }
GtLOperationOutcome >> asDictionary [
	^ OrderedDictionary new
		at: 'kind' put: kind;
		at: 'reason' put: reason;
		at: 'step' put: step;
		yourself
]

{ #category : 'printing' }
GtLOperationOutcome >> atStepText [
	^ step ifNil: [ '' ] ifNotNil: [ ' at ' , step ]
]

{ #category : 'gt-extensions' }
GtLOperationOutcome >> gtOutcomeFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Outcome';
		priority: 5;
		question: 'How did the operation end, why, and at which step?';
		items: [ {'Kind' -> kind.
				'Reason' -> reason.
				'Step' -> step} ];
		column: 'What'
			text: [ :each | each key ]
			width: 80;
		column: 'Value' text: [ :each | each value ifNil: [ '' ] ]
]

{ #category : 'testing' }
GtLOperationOutcome >> isDone [
	^ kind = #done
]

{ #category : 'accessing' }
GtLOperationOutcome >> kind [
	^ kind
]

{ #category : 'printing' }
GtLOperationOutcome >> printOn: aStream [
	aStream
		nextPutAll: kind;
		nextPutAll: self atStepText.
	reason
		ifNotNil: [ aStream
				nextPutAll: ': ';
				nextPutAll: reason ]
]

{ #category : 'accessing' }
GtLOperationOutcome >> reason [
	^ reason
]

{ #category : 'initialization' }
GtLOperationOutcome >> setKind: aSymbol reason: aString step: aStepLabel [
	kind := aSymbol.
	reason := aString.
	step := aStepLabel
]

{ #category : 'accessing' }
GtLOperationOutcome >> step [
	^ step
]

{ #category : 'printing' }
GtLOperationOutcome >> summaryOf: anOperationLabel [
	"The one-line text of the operation's summary: a refusal and a failure say why, a failure and an interruption say where."

	kind = #refused ifTrue: [ ^ anOperationLabel , ' refused: ' , reason ].
	kind = #failed
		ifTrue: [ ^ anOperationLabel , ' failed' , self atStepText , ': ' , reason ].
	kind = #interrupted
		ifTrue: [ ^ anOperationLabel , ' interrupted' , self atStepText ].
	^ anOperationLabel , ' ' , kind
]
