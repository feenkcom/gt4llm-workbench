"
I am the step that sends KILL to the process tree of the image.

The endpoint kills only a confirmed identity, a pid with its start time, and fails otherwise ({{gtMethod:GtLProcessImageEndpoint>>#kill:}}), so a pid that the system gave to another process is never killed. The image is not saved: what it did not save is lost.
"
Class {
	#name : 'GtLImageKillAction',
	#superclass : 'GtLImageStopAction',
	#category : 'Gt4Llm-Operations-Images-Images',
	#package : 'Gt4Llm-Operations-Images',
	#tag : 'Images'
}

{ #category : 'declaring' }
GtLImageKillAction class >> hostIntent [
	^ #killImage
]

{ #category : 'declaring' }
GtLImageKillAction class >> jsonType [
	^ 'image.kill'
]

{ #category : 'accessing' }
GtLImageKillAction >> label [
	^ 'Kill image'
]

{ #category : 'running' }
GtLImageKillAction >> performIn: aStep [
	^ (self endpointIn: aStep) kill: aStep
]
