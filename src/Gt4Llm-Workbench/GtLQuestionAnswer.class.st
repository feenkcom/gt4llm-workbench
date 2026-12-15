"
I am the answer to a question of the agent while it is filled in and when it is sent: the answers by field key, or skipped. I am an argument of the Answer permission operation, as GtLPermissionAnswer is; I say which driver message carries me (driverSelector, driverMessage) and the launch mode sends it to the run that asked.
"
Class {
	#name : 'GtLQuestionAnswer',
	#superclass : 'Object',
	#instVars : [
		'question',
		'answers',
		'isSkipped'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'instance creation' }
GtLQuestionAnswer class >> question: aPendingQuestion [
	^ self new setQuestion: aPendingQuestion
]

{ #category : 'accessing' }
GtLQuestionAnswer >> answerAt: aKey [
	^ answers at: aKey ifAbsent: [ nil ]
]

{ #category : 'answering' }
GtLQuestionAnswer >> answerAt: aKey put: aValueOrNil [
	"nil or an empty text clears the field."

	(aValueOrNil isNil or: [ aValueOrNil isString and: [ aValueOrNil isEmpty ] ])
		ifTrue: [ ^ answers removeKey: aKey ifAbsent: [ nil ] ].
	answers at: aKey put: aValueOrNil
]

{ #category : 'answering' }
GtLQuestionAnswer >> beSkipped [
	isSkipped := true
]

{ #category : 'driver' }
GtLQuestionAnswer >> driverMessage [
	"Literals only, as the control channel takes them: the reply travels as STON."

	^ 'answerQuestion: ' , self requestId storeString , ' with: '
		, (STON toString: self reply) storeString , ' of: '
		, self launchId printString
]

{ #category : 'driver' }
GtLQuestionAnswer >> driverSelector [
	^ #answerQuestion:with:of:
]

{ #category : 'testing' }
GtLQuestionAnswer >> isSkipped [
	^ isSkipped
]

{ #category : 'accessing' }
GtLQuestionAnswer >> launchId [
	^ question launchId
]

{ #category : 'printing' }
GtLQuestionAnswer >> printOn: aStream [
	isSkipped
		ifTrue: [ ^ aStream nextPutAll: 'skipped ' , question message printString ].
	aStream
		nextPutAll: (', '
				join: (question fields
						select: [ :each | answers includesKey: each key ]
						thenCollect: [ :each | each title , ': ' , (self printedAnswerAt: each key) ]));
		nextPutAll: ' for ';
		print: question message
]

{ #category : 'printing' }
GtLQuestionAnswer >> printedAnswerAt: aKey [
	| aValue |
	aValue := self answerAt: aKey.
	^ aValue isArray
		ifTrue: [ ', ' join: (aValue collect: [ :each | each asString ]) ]
		ifFalse: [ aValue asString ]
]

{ #category : 'accessing' }
GtLQuestionAnswer >> question [
	^ question
]

{ #category : 'accessing' }
GtLQuestionAnswer >> reply [
	"What the ACP tab answers: accept with the answers by field key, or decline."

	isSkipped
		ifTrue: [ ^ Dictionary new
				at: 'action' put: 'decline';
				yourself ].
	^ Dictionary new
		at: 'action' put: 'accept';
		at: 'answers' put: answers copy;
		yourself
]

{ #category : 'accessing' }
GtLQuestionAnswer >> requestId [
	^ question requestId
]

{ #category : 'initialization' }
GtLQuestionAnswer >> setQuestion: aPendingQuestion [
	question := aPendingQuestion.
	answers := Dictionary new.
	isSkipped := false
]

{ #category : 'answering' }
GtLQuestionAnswer >> toggle: aValue at: aKey [
	"A field of several choices: the value joins or leaves them."

	| theValues |
	theValues := ((self answerAt: aKey) ifNil: [ #() ]) asOrderedCollection.
	(theValues includes: aValue)
		ifTrue: [ theValues remove: aValue ]
		ifFalse: [ theValues add: aValue ].
	self
		answerAt: aKey
		put: (theValues ifEmpty: [ nil ] ifNotEmpty: [ theValues asArray ])
]
