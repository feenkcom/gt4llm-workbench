"
I am how an operation ended: done, failed, cancelled, refused, interrupted or abandoned, with the reason and the step it ended at.

{{gtMethod:GtLOperation>>#outcome}} answers me, live or read back: the ended line keeps my kind and reason, and the step comes from the step lines. {{gtMethod:GtLOperationOutcome>>#summaryOf:}} gives the one line of an operation's summary: a refusal, a failure and an abandon say why, and a failure, an abandon and an interruption say where.
"
Class {
	#name : 'GtLOperationOutcome',
	#superclass : 'Object',
	#instVars : [
		'kind',
		'reason',
		'step'
	],
	#category : 'Gt4Llm-Operations-Running',
	#package : 'Gt4Llm-Operations',
	#tag : 'Running'
}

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

{ #category : 'printing' }
GtLOperationOutcome >> reasonText [
	^ reason ifNil: [ '' ] ifNotNil: [ ': ' , reason ]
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
	"The one-line text of the operation's summary: a refusal, a failure and an abandon say why (when their line has a reason), a failure, an abandon and an interruption say where, and a done operation says why when it did less than its plan (its line has a reason)."

	kind = #refused ifTrue: [ ^ anOperationLabel , ' refused' , self reasonText ].
	kind = #failed
		ifTrue: [ ^ anOperationLabel , ' failed' , self atStepText , self reasonText ].
	kind = #abandoned
		ifTrue: [ ^ anOperationLabel , ' abandoned' , self atStepText , self reasonText ].
	kind = #interrupted
		ifTrue: [ ^ anOperationLabel , ' interrupted' , self atStepText ].
	kind = #done ifTrue: [ ^ anOperationLabel , ' done' , self reasonText ].
	^ anOperationLabel , ' ' , kind
]
