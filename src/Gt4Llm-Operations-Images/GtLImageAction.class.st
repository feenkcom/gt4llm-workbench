"
I am an action on the image that my step's target holds.

I reach the image through the target's endpoint ({{gtMethod:GtLImageTarget>>#imageEndpoint}}, a {{gtClass:GtLImageEndpoint}}): I am data in a plan, the endpoint is the live object I act on. Each subclass names the host intent it needs (hostIntent), so a host that has not built it refuses the plan as soon as the step is added ({{gtMethod:GtLPlan>>#add:}}), before anything runs.

My subclasses start an image ({{gtClass:GtLImageStartAction}}) and wait until it is ready, connect its control channel, evaluate source in it ({{gtClass:GtLImageEvaluateAction}}), interrupt a busy process ({{gtClass:GtLImageInterruptAction}}) and end it ({{gtClass:GtLImageStopAction}}).
"
Class {
	#name : 'GtLImageAction',
	#superclass : 'GtLAction',
	#category : 'Gt4Llm-Operations-Images-Images',
	#package : 'Gt4Llm-Operations-Images',
	#tag : 'Images'
}

{ #category : 'testing' }
GtLImageAction class >> isAbstract [
	^ self == GtLImageAction
]

{ #category : 'running' }
GtLImageAction >> endpointIn: aStep [
	^ aStep target imageEndpoint
]
