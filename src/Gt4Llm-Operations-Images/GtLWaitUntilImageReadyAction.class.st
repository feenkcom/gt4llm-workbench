"
I am the step that waits until a started image reports that its startup is ready or failed.

The image controller waits for the status the image writes for the Start that caused it, my operation ({{gtMethod:GtLImageController>>#waitUntilReady:causedBy:}}), so a status left by an earlier start or VM session is never taken. A failed status fails my step at once; a ready one gives my outputs, the ports the image bound (boundPorts) and, when the status names it, the operation of the image that wrote it (agentOperation).
"
Class {
	#name : 'GtLWaitUntilImageReadyAction',
	#superclass : 'GtLImageAction',
	#category : 'Gt4Llm-Operations-Images-Images',
	#package : 'Gt4Llm-Operations-Images',
	#tag : 'Images'
}

{ #category : 'declaring' }
GtLWaitUntilImageReadyAction class >> hostIntent [
	^ #startImage
]

{ #category : 'declaring' }
GtLWaitUntilImageReadyAction class >> jsonType [
	^ 'image.waitUntilReady'
]

{ #category : 'declaring' }
GtLWaitUntilImageReadyAction class >> outputs [
	^ #('boundPorts' 'agentOperation')
]

{ #category : 'accessing' }
GtLWaitUntilImageReadyAction >> intent [
	^ 'waits for the status the image writes for this Start (its cause), ready or failed'
]

{ #category : 'accessing' }
GtLWaitUntilImageReadyAction >> label [
	^ 'Wait until the image is ready'
]

{ #category : 'running' }
GtLWaitUntilImageReadyAction >> performIn: aContext [
	^ (self controllerIn: aContext)
		waitUntilReady: aContext
		causedBy: aContext operation id
]
