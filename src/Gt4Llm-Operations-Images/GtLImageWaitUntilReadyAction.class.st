"
I am the step that waits until a started image reports that its startup is ready or failed.

The endpoint waits for the status the image writes for the Start that caused it, my operation ({{gtMethod:GtLImageEndpoint>>#waitUntilReady:causedBy:}}), so a status left by an earlier start or VM session is never taken. A failed status fails my step at once; a ready one gives my outputs, the ports the image bound (boundPorts) and, when the status names it, the operation of the image that wrote it (agentOperation).
"
Class {
	#name : 'GtLImageWaitUntilReadyAction',
	#superclass : 'GtLImageAction',
	#category : 'Gt4Llm-Operations-Images-Images',
	#package : 'Gt4Llm-Operations-Images',
	#tag : 'Images'
}

{ #category : 'declaring' }
GtLImageWaitUntilReadyAction class >> hostIntent [
	^ #startImage
]

{ #category : 'declaring' }
GtLImageWaitUntilReadyAction class >> jsonType [
	^ 'image.waitUntilReady'
]

{ #category : 'declaring' }
GtLImageWaitUntilReadyAction class >> outputs [
	^ #('boundPorts' 'agentOperation')
]

{ #category : 'accessing' }
GtLImageWaitUntilReadyAction >> intent [
	^ 'waits for the status the image writes for this Start (its cause), ready or failed'
]

{ #category : 'accessing' }
GtLImageWaitUntilReadyAction >> label [
	^ 'Wait until the image is ready'
]

{ #category : 'running' }
GtLImageWaitUntilReadyAction >> performIn: aStep [
	^ (self endpointIn: aStep) waitUntilReady: aStep causedBy: aStep operation id
]
