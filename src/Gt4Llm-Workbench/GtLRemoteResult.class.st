"
I am the answer of one evaluation over a control channel: a value, an error with its text, or a time-out.

{{gtClass:GtLControlChannel}} answers me instead of signalling, so a caller tests {{gtMethod:GtLRemoteResult>>#isSuccess}} and never gets a debugger for a failure in the agent image.
"
Class {
	#name : 'GtLRemoteResult',
	#superclass : 'Object',
	#instVars : [
		'value',
		'error',
		'timedOut'
	],
	#category : 'Gt4Llm-Workbench-Status',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Status'
}

{ #category : 'instance creation' }
GtLRemoteResult class >> error: aString [
	^ self new
		setValue: nil
		error: aString
		timedOut: false
]

{ #category : 'instance creation' }
GtLRemoteResult class >> timedOut [
	^ self new
		setValue: nil
		error: 'timed out'
		timedOut: true
]

{ #category : 'instance creation' }
GtLRemoteResult class >> value: anObject [
	^ self new
		setValue: anObject
		error: nil
		timedOut: false
]

{ #category : 'accessing' }
GtLRemoteResult >> errorText [
	^ error
]

{ #category : 'testing' }
GtLRemoteResult >> isSuccess [
	^ error isNil
]

{ #category : 'testing' }
GtLRemoteResult >> isTimedOut [
	^ timedOut
]

{ #category : 'printing' }
GtLRemoteResult >> printOn: aStream [
	"A failure says failed once: a failure in the image already says it (GtLControlChannel>>#resultOf:)."

	self isSuccess
		ifTrue: [ aStream
				nextPutAll: 'answered ';
				print: value ]
		ifFalse: [ (error beginsWith: 'failed')
				ifFalse: [ aStream nextPutAll: 'failed: ' ].
			aStream nextPutAll: error ]
]

{ #category : 'initialization' }
GtLRemoteResult >> setValue: anObject error: aString timedOut: aBoolean [
	value := anObject.
	error := aString.
	timedOut := aBoolean
]

{ #category : 'printing' }
GtLRemoteResult >> traceOutcome [
	self isTimedOut ifTrue: [ ^ 'timed out' ].
	self isSuccess ifFalse: [ ^ 'error: ' , self errorText asString ].
	^ 'value'
]

{ #category : 'accessing' }
GtLRemoteResult >> value [
	^ value
]
