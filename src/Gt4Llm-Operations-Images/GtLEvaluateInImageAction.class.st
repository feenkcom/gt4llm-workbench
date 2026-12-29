"
I am the step that evaluates Smalltalk source in the image and keeps its answer as a plain value.

My source is a literal of the plan, so the plan shows what will run. The image controller evaluates it through the image's control channel ({{gtMethod:GtLImageController>>#evaluate:in:}}) and answers only a plain value: nil, a boolean, a number, a string, an array or a dictionary with string keys. That value is my output value. An error of the image fails my step, and so does any other value, naming its class, so no remote object reaches the plan.

My check is impossible while the image has no verified control channel; it tells whether the image can answer, not whether my source ran. A client subclasses me for a step whose source it finds otherwise (sourceIn:).
"
Class {
	#name : 'GtLEvaluateInImageAction',
	#superclass : 'GtLImageAction',
	#category : 'Gt4Llm-Operations-Images-Images',
	#package : 'Gt4Llm-Operations-Images',
	#tag : 'Images'
}

{ #category : 'declaring' }
GtLEvaluateInImageAction class >> jsonType [
	^ 'image.evaluate'
]

{ #category : 'instance creation' }
GtLEvaluateInImageAction class >> label: aLabel source: aSourceString [
	^ self
		with: (Dictionary new
				at: 'label' put: aLabel;
				at: 'source' put: aSourceString;
				yourself)
]

{ #category : 'declaring' }
GtLEvaluateInImageAction class >> outputs [
	^ #('value')
]

{ #category : 'declaring' }
GtLEvaluateInImageAction class >> parameters [
	^ {GtLActionParameter named: #label kind: #string.
		GtLActionParameter named: #source kind: #string}
]

{ #category : 'running' }
GtLEvaluateInImageAction >> causeIn: aContext [
	"What my step is, for the image that it asks: <operation id>#<step index>, so two steps of one operation never collide, and a retry of the step is recognised as the same request."

	^ aContext operation id , '#' , aContext index printString
]

{ #category : 'running' }
GtLEvaluateInImageAction >> checkIn: aContext [
	^ self checkOn: (self controllerIn: aContext)
]

{ #category : 'running' }
GtLEvaluateInImageAction >> checkOn: aController [
	aController canEvaluate
		ifFalse: [ ^ GtLCheckResult impossible: 'the image has no verified control channel' ].
	^ GtLCheckResult needed: 'the image answers through its control channel'
]

{ #category : 'accessing' }
GtLEvaluateInImageAction >> intent [
	^ 'evaluates the plan''s source in the image through its control channel and keeps the answer, a plain value'
]

{ #category : 'accessing' }
GtLEvaluateInImageAction >> label [
	^ (self at: #label) ifNil: [ 'Evaluate in the image' ]
]

{ #category : 'running' }
GtLEvaluateInImageAction >> performIn: aContext [
	| aValue |
	aValue := (self controllerIn: aContext)
			evaluate: (self sourceIn: aContext)
			in: aContext.
	aContext output: 'value' put: aValue.
	aContext message: (GtLCanonicalJson lineOf: aValue)
]

{ #category : 'running' }
GtLEvaluateInImageAction >> sourceIn: aContext [
	"The source my step evaluates: my parameter source."

	^ self at: #source
]
