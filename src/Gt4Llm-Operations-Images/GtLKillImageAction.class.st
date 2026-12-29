"
I am the step that sends KILL to the process tree of the image.

The image controller kills only a confirmed identity, a pid with its start time, and fails otherwise ({{gtMethod:GtLImageController>>#kill:}}), so a pid that the system gave to another process is never killed. The image is not saved: what it did not save is lost.
"
Class {
	#name : 'GtLKillImageAction',
	#superclass : 'GtLImageStopAction',
	#category : 'Gt4Llm-Operations-Images-Images',
	#package : 'Gt4Llm-Operations-Images',
	#tag : 'Images'
}

{ #category : 'declaring' }
GtLKillImageAction class >> hostIntent [
	^ #killImage
]

{ #category : 'declaring' }
GtLKillImageAction class >> jsonType [
	^ 'image.kill'
]

{ #category : 'accessing' }
GtLKillImageAction >> label [
	^ 'Kill image'
]

{ #category : 'running' }
GtLKillImageAction >> performIn: aContext [
	^ (self controllerIn: aContext) kill: aContext
]
