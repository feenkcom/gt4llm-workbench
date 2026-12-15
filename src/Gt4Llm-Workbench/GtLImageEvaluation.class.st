"
I am one evaluation of the image playground: the source sent to the session image, and its result (a GtLRemoteResult) once the image answered; until then I am pending. I run through the workbench's scheduler, so the manager's UI never waits for the image, and the channel's timeout ends a request the image does not answer. An image that does not respond is not asked: I fail at once with that reason.
"
Class {
	#name : 'GtLImageEvaluation',
	#superclass : 'Object',
	#instVars : [
		'workSession',
		'source',
		'result',
		'whenDone'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'instance creation' }
GtLImageEvaluation class >> workSession: aWorkSession source: aString whenDone: aBlock [
	^ self new
		setWorkSession: aWorkSession
		source: aString
		whenDone: aBlock
]

{ #category : 'running' }
GtLImageEvaluation >> failWith: anError [
	self finishWith: (GtLRemoteResult error: anError messageText asString)
]

{ #category : 'running' }
GtLImageEvaluation >> finishWith: aResult [
	result := aResult.
	whenDone value: self
]

{ #category : 'views' }
GtLImageEvaluation >> gtResultFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Result';
		priority: 10;
		question: 'What did the session image answer to this code, or why did it fail?';
		items: [ {'Source' -> source.
				'Result'
					-> (result ifNil: [ 'evaluating…' ] ifNotNil: [ :aResult | aResult printString ])} ];
		column: 'Name'
			text: [ :each | each key ]
			width: 80;
		column: 'Value' text: [ :each | each value ];
		send: [ :each | each key = 'Result' ifTrue: [ result ] ifFalse: [ source ] ];
		actionUpdateButton
]

{ #category : 'testing' }
GtLImageEvaluation >> isPending [
	^ result isNil
]

{ #category : 'accessing' }
GtLImageEvaluation >> label [
	^ 'playground evaluation in ' , workSession name
]

{ #category : 'accessing' }
GtLImageEvaluation >> object [
	"What a user inspects: the value (a remote proxy or a literal) of a success; myself while pending or failed."

	^ (result notNil and: [ result isSuccess ])
		ifTrue: [ result value ]
		ifFalse: [ self ]
]

{ #category : 'printing' }
GtLImageEvaluation >> printOn: aStream [
	aStream
		nextPutAll: (source lines ifEmpty: [ '' ] ifNotEmpty: [ :theLines | theLines first ]);
		nextPutAll: ' → '.
	result
		ifNil: [ aStream nextPutAll: 'evaluating…' ]
		ifNotNil: [ aStream print: result ]
]

{ #category : 'running' }
GtLImageEvaluation >> refusal [
	workSession status state = GtLWorkSessionState unresponsive
		ifTrue: [ ^ 'the image does not respond: ' , workSession status reason asString ].
	workSession controlChannel
		ifNil: [ ^ 'no control channel: the image is not running' ].
	^ nil
]

{ #category : 'accessing' }
GtLImageEvaluation >> result [
	^ result
]

{ #category : 'running' }
GtLImageEvaluation >> run [
	self
		finishWith: (self refusal
				ifNil: [ workSession controlChannel evaluate: source ]
				ifNotNil: [ :aReason | GtLRemoteResult error: aReason ])
]

{ #category : 'initialization' }
GtLImageEvaluation >> setWorkSession: aWorkSession source: aString whenDone: aBlock [
	workSession := aWorkSession.
	source := aString.
	whenDone := aBlock
]

{ #category : 'accessing' }
GtLImageEvaluation >> source [
	^ source
]

{ #category : 'running' }
GtLImageEvaluation >> start [
	self refusal
		ifNotNil: [ :aReason | ^ self finishWith: (GtLRemoteResult error: aReason) ].
	workSession environment scheduler schedule: self
]

{ #category : 'accessing' }
GtLImageEvaluation >> workSession [
	^ workSession
]
