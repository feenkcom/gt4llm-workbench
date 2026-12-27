"
I am the step that evaluates Smalltalk source in the image and keeps its answer as a plain value.

My source is a literal of the plan, so the plan shows what will run. The endpoint evaluates it through the image's control channel ({{gtMethod:GtLImageEndpoint>>#evaluate:in:}}) and answers only a plain value: nil, a boolean, a number, a string, an array or a dictionary with string keys. That value is my output value. An error of the image fails my step, and so does any other value, naming its class, so no remote object reaches the plan.

My check is impossible while the image has no verified control channel. I am never repeated once I may have run ({{gtMethod:GtLImageEvaluateAction>>#isRepeatable}}): my check tells whether the image can answer, not whether my source ran. A consumer subclasses me for a step whose source it finds otherwise (sourceIn:).
"
Class {
	#name : 'GtLImageEvaluateAction',
	#superclass : 'GtLImageAction',
	#category : 'Gt4Llm-Operations-Images-Images',
	#package : 'Gt4Llm-Operations-Images',
	#tag : 'Images'
}

{ #category : 'declaring' }
GtLImageEvaluateAction class >> jsonType [
	^ 'image.evaluate'
]

{ #category : 'instance creation' }
GtLImageEvaluateAction class >> label: aLabel source: aSourceString [
	^ self
		with: (Dictionary new
				at: 'label' put: aLabel;
				at: 'source' put: aSourceString;
				yourself)
]

{ #category : 'declaring' }
GtLImageEvaluateAction class >> outputs [
	^ #('value')
]

{ #category : 'declaring' }
GtLImageEvaluateAction class >> parameters [
	^ {GtLParameter named: #label kind: #string.
		GtLParameter named: #source kind: #string}
]

{ #category : 'running' }
GtLImageEvaluateAction >> causeIn: aStep [
	"What my step is, for the image that it asks: <operation id>#<step index>, so two steps of one operation never collide, and a retry of the step is recognised as the same request."

	^ aStep operation id , '#' , aStep index printString
]

{ #category : 'running' }
GtLImageEvaluateAction >> checkIn: aStep [
	^ self checkOn: (self endpointIn: aStep)
]

{ #category : 'running' }
GtLImageEvaluateAction >> checkOn: anEndpoint [
	anEndpoint canEvaluate
		ifFalse: [ ^ GtLCheck impossible: 'the image has no verified control channel' ].
	^ GtLCheck needed: 'the image answers through its control channel'
]

{ #category : 'accessing' }
GtLImageEvaluateAction >> intent [
	^ 'evaluates the plan''s source in the image through its control channel and keeps the answer, a plain value'
]

{ #category : 'running' }
GtLImageEvaluateAction >> isRepeatable [
	"My check tells whether the image can answer, not whether my source ran: an evaluation is never repeated after it may have run."

	^ false
]

{ #category : 'accessing' }
GtLImageEvaluateAction >> label [
	^ (self at: #label) ifNil: [ 'Evaluate in the image' ]
]

{ #category : 'running' }
GtLImageEvaluateAction >> performIn: aStep [
	| aValue |
	aValue := (self endpointIn: aStep) evaluate: (self sourceIn: aStep) in: aStep.
	aStep output: 'value' put: aValue.
	aStep message: (GtLJson write: aValue)
]

{ #category : 'running' }
GtLImageEvaluateAction >> sourceIn: aStep [
	"The source my step evaluates: my parameter source."

	^ self at: #source
]
