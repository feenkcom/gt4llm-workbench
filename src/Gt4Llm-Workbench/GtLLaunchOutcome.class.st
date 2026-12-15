"
I am the outcome of a launch, kept by its run: my kind (started, failed, timed out or cancelled), the reason, the process identity of a start, and the label of the step a launch that did not start ended at. A run persists me in three keys.
"
Class {
	#name : 'GtLLaunchOutcome',
	#superclass : 'Object',
	#instVars : [
		'kind',
		'identity',
		'message',
		'step'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'instance creation' }
GtLLaunchOutcome class >> cancelledAt: aStepLabel [
	^ (self new
		setKind: #cancelled
		identity: nil
		message: 'cancelled')
		setStep: aStepLabel;
		yourself
]

{ #category : 'instance creation' }
GtLLaunchOutcome class >> failed: aString [
	^ self new
		setKind: #failed
		identity: nil
		message: aString
]

{ #category : 'instance creation' }
GtLLaunchOutcome class >> failed: aString at: aStepLabel [
	^ (self failed: aString)
		setStep: aStepLabel;
		yourself
]

{ #category : 'instance creation' }
GtLLaunchOutcome class >> fromRunDictionary: aDictionary [
	| aKind |
	aKind := (aDictionary at: 'outcome' ifAbsent: [ nil ]) ifNil: [ ^ nil ].
	^ (self new
		setKind: aKind asSymbol
		identity: nil
		message: (aDictionary at: 'outcomeReason' ifAbsent: [ nil ]))
		setStep: (aDictionary at: 'failedStep' ifAbsent: [ nil ]);
		yourself
]

{ #category : 'accessing' }
GtLLaunchOutcome class >> kinds [
	^ #(#started #failed #timedOut #cancelled)
]

{ #category : 'instance creation' }
GtLLaunchOutcome class >> started: anIdentity [
	^ self new
		setKind: #started
		identity: anIdentity
		message: 'started ' , anIdentity printString
]

{ #category : 'instance creation' }
GtLLaunchOutcome class >> started: anIdentity message: aString [
	^ self new
		setKind: #started
		identity: anIdentity
		message: aString
]

{ #category : 'instance creation' }
GtLLaunchOutcome class >> timedOut: aString [
	^ self new
		setKind: #timedOut
		identity: nil
		message: aString
]

{ #category : 'converting' }
GtLLaunchOutcome >> addTo: aDictionary [
	"A run persists its outcome as three keys: the kind, the reason and the step."

	aDictionary
		at: 'outcome' put: kind;
		at: 'outcomeReason' put: message;
		at: 'failedStep' put: step
]

{ #category : 'copying' }
GtLLaunchOutcome >> atStep: aStepLabel [
	^ self copy
		setStep: aStepLabel;
		yourself
]

{ #category : 'accessing' }
GtLLaunchOutcome >> identity [
	^ identity
]

{ #category : 'testing' }
GtLLaunchOutcome >> isCancelled [
	^ kind = #cancelled
]

{ #category : 'testing' }
GtLLaunchOutcome >> isFailed [
	^ self isStarted not
]

{ #category : 'testing' }
GtLLaunchOutcome >> isStarted [
	^ kind = #started
]

{ #category : 'accessing' }
GtLLaunchOutcome >> kind [
	^ kind
]

{ #category : 'accessing' }
GtLLaunchOutcome >> message [
	^ message
]

{ #category : 'printing' }
GtLLaunchOutcome >> printOn: aStream [
	aStream nextPutAll: kind.
	step
		ifNotNil: [ aStream
				nextPutAll: ' at ';
				nextPutAll: step ].
	message
		ifNotNil: [ aStream
				nextPutAll: ': ';
				nextPutAll: message ]
]

{ #category : 'initialization' }
GtLLaunchOutcome >> setKind: aSymbol identity: anIdentity message: aString [
	kind := aSymbol.
	identity := anIdentity.
	message := aString
]

{ #category : 'initialization' }
GtLLaunchOutcome >> setStep: aStepLabel [
	step := aStepLabel
]

{ #category : 'accessing' }
GtLLaunchOutcome >> step [
	"The label of the step the outcome happened at, nil for a start."

	^ step
]
