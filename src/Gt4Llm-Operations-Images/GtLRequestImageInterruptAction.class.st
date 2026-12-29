"
I am the step that asks the image's watchdog to suspend the process that keeps the image from answering.

The image controller asks in a way that a busy process cannot block ({{gtMethod:GtLImageController>>#requestInterrupt:}}). Nothing is lost: the suspended process can be resumed or terminated afterwards.
"
Class {
	#name : 'GtLRequestImageInterruptAction',
	#superclass : 'GtLImageInterruptAction',
	#category : 'Gt4Llm-Operations-Images-Images',
	#package : 'Gt4Llm-Operations-Images',
	#tag : 'Images'
}

{ #category : 'declaring' }
GtLRequestImageInterruptAction class >> jsonType [
	^ 'image.requestInterrupt'
]

{ #category : 'accessing' }
GtLRequestImageInterruptAction >> intent [
	^ 'writes interrupt-request.json into the session folder; the image''s watchdog reads it from the timer''s priority and suspends the process that keeps the image from answering; nothing is lost: the process can be resumed or terminated'
]

{ #category : 'accessing' }
GtLRequestImageInterruptAction >> label [
	^ 'Ask the watchdog to suspend the busy process'
]

{ #category : 'running' }
GtLRequestImageInterruptAction >> performIn: aContext [
	^ (self controllerIn: aContext) requestInterrupt: aContext
]
