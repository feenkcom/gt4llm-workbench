"
I am one evaluation of an image playground: a source sent to a work session's agent image, and its answer once the image gave it.

{{gtMethod:GtLImageEvaluation>>#start}} runs me as background work of the workbench's scheduler ({{gtMethod:GtLOperationScheduler>>#promiseOf:named:}}), so the workbench image never waits for the agent image, and answers me; {{gtMethod:GtLImageEvaluation>>#then:}} runs a block with me once the answer came, in the process that ran me. Until then I am pending. My result is a {{gtClass:GtLRemoteResult}}: a value, an error or a time-out of the control channel. An image that does not respond, or has no control channel, is not asked: I fail at once with the reason. My Result view shows the answer, and the error of a then: block that failed ({{gtMethod:GtLImageEvaluation>>#endProblem}}); {{gtMethod:GtLImageEvaluation>>#object}} is what a user inspects, the remote value of a success.
"
Class {
	#name : 'GtLImageEvaluation',
	#superclass : 'Object',
	#instVars : [
		'workSession',
		'source',
		'result',
		'endProblem',
		'promise'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'instance creation' }
GtLImageEvaluation class >> workSession: aWorkSession source: aString [
	^ self new setWorkSession: aWorkSession source: aString
]

{ #category : 'accessing' }
GtLImageEvaluation >> endProblem [
	"Why a block given to then: failed, or nil: my result stays as it was."

	^ endProblem
]

{ #category : 'running' }
GtLImageEvaluation >> evaluate [
	"My result, once: a refusal, the control channel's answer, or an error of the workbench image while it asked, by its description (a ZeroDivide has no message text)."

	result := [ self refusal
			ifNil: [ workSession imageController controlChannel evaluate: source ]
			ifNotNil: [ :aReason | GtLRemoteResult error: aReason ] ]
			on: Error
			do: [ :anError | anError return: (GtLRemoteResult error: anError description) ].
	^ result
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
					-> (result ifNil: [ 'evaluating…' ] ifNotNil: [ :aResult | aResult printString ])}
				, (endProblem ifNil: [ #() ] ifNotNil: [ {'End block' -> endProblem} ]) ];
		column: 'Name'
			text: [ :each | each key ]
			width: 80;
		column: 'Value' text: [ :each | each value ];
		send: [ :each | each key = 'Result' ifTrue: [ result ] ifFalse: [ each value ] ];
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

{ #category : 'accessing' }
GtLImageEvaluation >> promise [
	"The GT promise of my result (a GtLRemoteResult), once started; its Promise view shows whether it is pending."

	^ promise
]

{ #category : 'running' }
GtLImageEvaluation >> refusal [
	workSession status state = GtLWorkSessionState unresponsive
		ifTrue: [ ^ 'the image does not respond: ' , workSession status reason asString ].
	workSession imageController controlChannel
		ifNil: [ ^ 'no control channel: the image is not running' ].
	^ nil
]

{ #category : 'accessing' }
GtLImageEvaluation >> result [
	^ result
]

{ #category : 'initialization' }
GtLImageEvaluation >> setWorkSession: aWorkSession source: aString [
	workSession := aWorkSession.
	source := aString
]

{ #category : 'accessing' }
GtLImageEvaluation >> source [
	^ source
]

{ #category : 'running' }
GtLImageEvaluation >> start [
	"Once: the evaluation runs as background work of my work session's scheduler (GtLOperationScheduler>>#promiseOf:named:), so the workbench image never waits for the agent image. Answers me, for then:."

	promise ifNotNil: [ ^ self ].
	promise := workSession system scheduler
			promiseOf: [ self evaluate ]
			named: 'GtL ' , self label.
	^ self
]

{ #category : 'running' }
GtLImageEvaluation >> then: aBlock [
	"aBlock gets me once my result came, in the process that got it, or at once in the caller's when it came already; it runs once. A block that fails leaves my result as it was: its error is my end problem, which my Result view shows. Answers the promise of aBlock's value."

	^ (self promise then: [ :aResult | aBlock value: self ])
		then: [ :aValue | aValue ]
		otherwise: [ :anError | endProblem := 'the end block failed: ' , anError description ]
]

{ #category : 'accessing' }
GtLImageEvaluation >> workSession [
	^ workSession
]
