"
I am the answer to a pending question of the agent ({{gtClass:GtLPendingQuestion}}): the answers by field key while the user fills them in, or skipped.

{{gtMethod:GtLQuestionAnswer>>#answerAt:put:}} sets a field (nil or an empty text clears it), {{gtMethod:GtLQuestionAnswer>>#toggle:at:}} adds or removes one choice of a field that takes several, and {{gtMethod:GtLQuestionAnswer>>#beSkipped}} declines the whole form. My reply is what the ACP tab would answer: accept with the answers, or decline. As a {{gtClass:GtLPermissionAnswer}} is, I am sent by the Answer the agent operation, as a driver message, to the run that asked.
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

{ #category : 'accessing' }
GtLQuestionAnswer >> driverSource [
	"The source of my answer for the ACP session driver of the agent image: literals only, as the control channel takes them; the reply travels as STON."

	^ GtLAcpSessionDriver
		answerQuestionSource: self requestId
		with: (STON toString: self reply)
		of: self launchId
]

{ #category : 'views' }
GtLQuestionAnswer >> gtAnswersFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Answers';
		priority: 5;
		question: 'What does this answer give each field of the agent''s question, and what goes back to the agent?';
		items: [ question fields
				collect: [ :each | each title -> (self printedAnswerAt: each key) ] ];
		column: 'Field'
			text: [ :each | each key ]
			width: 200;
		column: 'Answer' text: [ :each | each value ]
]

{ #category : 'views' }
GtLQuestionAnswer >> gtReplyFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Reply';
		priority: 10;
		question: 'What does Answer the agent send to the agent for this question: accept with the answers, or decline?';
		items: [ self reply associations ];
		column: 'Key'
			text: [ :each | each key ]
			width: 120;
		column: 'Value' text: [ :each | GtLViewText of: each value ]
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
