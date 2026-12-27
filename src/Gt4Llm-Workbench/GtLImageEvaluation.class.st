"
I am one evaluation of an image playground: a source sent to a work session's agent image, and its answer once the image gave it.

I run in the background through the workbench's scheduler ({{gtMethod:GtLWorkbenchEnvironment>>#scheduler}}), so the workbench image never waits for the agent image; until the answer comes I am pending. My result is a {{gtClass:GtLRemoteResult}}: a value, an error or a time-out of the control channel. An image that does not respond, or has no control channel, is not asked: I fail at once with the reason. My Result view shows the answer; {{gtMethod:GtLImageEvaluation>>#object}} is what a user inspects, the remote value of a success.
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
GtLImageEvaluation >> endFailedBy: anError [
	"The scheduler's end of a run an error escaped, as for an operation."

	self finishWith: (GtLRemoteResult error: anError messageText asString)
]

{ #category : 'accessing' }
GtLImageEvaluation >> environment [
	"The scheduler forks me at this environment's priority, as the work session's operations."

	^ workSession workbench operationEnvironment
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
		question: 'What did the agent image answer to this code, or why did it fail?';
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
		nextPutAll: (GtLAgentAnswer firstLineOf: source);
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
