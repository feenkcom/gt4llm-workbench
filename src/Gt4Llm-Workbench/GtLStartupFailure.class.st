"
I am the failed step of an agent image's startup, as the image's status file (`startup-status.json`) reports it: its label, its message and the stack the image copied.

Debug on a Startup failed row opens me ({{gtMethod:GtLWorkSession>>#startupFailure}}), and my Failure view shows the step with its stack. When the status reports no failed step, I say so.
"
Class {
	#name : 'GtLStartupFailure',
	#superclass : 'Object',
	#instVars : [
		'step'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'instance creation' }
GtLStartupFailure class >> fromStatus: aStartupStatus [
	^ self new
		setStep: (aStartupStatus steps
				detect: [ :each | (each at: 'state' ifAbsent: [ nil ]) asString = 'failed' ]
				ifNone: [ nil ])
]

{ #category : 'views' }
GtLStartupFailure >> gtFailureFor: aView [
	<gtView>
	self isReported ifFalse: [ ^ aView empty ].
	^ aView list
		title: 'Failure';
		priority: 5;
		question: 'Which startup step of the agent image failed, why, and where (stack copied by the image)?';
		items: [ {self label asString , ': ' , self message asString} , self stack ]
]

{ #category : 'accessing' }
GtLStartupFailure >> isReported [
	^ step notNil
]

{ #category : 'accessing' }
GtLStartupFailure >> label [
	^ step ifNil: [ nil ] ifNotNil: [ step at: 'label' ifAbsent: [ nil ] ]
]

{ #category : 'accessing' }
GtLStartupFailure >> message [
	^ step ifNil: [ nil ] ifNotNil: [ step at: 'message' ifAbsent: [ nil ] ]
]

{ #category : 'printing' }
GtLStartupFailure >> printOn: aStream [
	self isReported
		ifFalse: [ ^ aStream nextPutAll: 'no failed startup step reported' ].
	aStream
		nextPutAll: self label asString;
		nextPutAll: ': ';
		nextPutAll: self message asString;
		nextPutAll: ' (';
		print: self stack size;
		nextPutAll: ' frames copied)'
]

{ #category : 'initialization' }
GtLStartupFailure >> setStep: aDictionaryOrNil [
	step := aDictionaryOrNil
]

{ #category : 'accessing' }
GtLStartupFailure >> stack [
	^ (step ifNil: [ #() ] ifNotNil: [ step at: 'stack' ifAbsent: [ #() ] ])
		asArray
]
