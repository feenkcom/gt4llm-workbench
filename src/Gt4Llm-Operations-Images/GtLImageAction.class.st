"
I am a step of a plan that acts on a running image: start it, wait until it is ready, connect to it, evaluate source in it, interrupt a busy process, find it, or end it.

I am data in a plan. The live object I act on is the image controller of my step's target ({{gtMethod:GtLImageOperationTarget>>#imageController}}, a {{gtClass:GtLImageController}}), so the plan shows what will happen and the controller decides how. A subclass that needs a capability of the host names its intent (hostIntent), so a host that has not built it refuses the plan as soon as the step is added ({{gtMethod:GtLPlan>>#add:}}), before anything runs.

My main subclasses are {{gtClass:GtLStartImageAction}}, {{gtClass:GtLEvaluateInImageAction}}, {{gtClass:GtLImageInterruptAction}} and {{gtClass:GtLImageStopAction}}.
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
GtLImageAction >> controllerIn: aContext [
	^ aContext target imageController
]
