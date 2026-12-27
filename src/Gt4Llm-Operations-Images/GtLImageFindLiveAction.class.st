"
I am the step that finds the image process of my target on fresh state, so that the steps after me end it.

The endpoint looks for the process also when the target lost track of it, after a crash during a start or a restart from outside ({{gtMethod:GtLImageEndpoint>>#findLiveImage:}}); a process of another target is never taken for it. A plan puts me before stop actions planned without an identity, which end the image found when they run ({{gtClass:GtLImageStopAction}}).
"
Class {
	#name : 'GtLImageFindLiveAction',
	#superclass : 'GtLImageAction',
	#category : 'Gt4Llm-Operations-Images-Images',
	#package : 'Gt4Llm-Operations-Images',
	#tag : 'Images'
}

{ #category : 'declaring' }
GtLImageFindLiveAction class >> hostIntent [
	^ #stopImage
]

{ #category : 'declaring' }
GtLImageFindLiveAction class >> jsonType [
	^ 'image.findLive'
]

{ #category : 'accessing' }
GtLImageFindLiveAction >> intent [
	^ 'finds the image process by its pid and start time'
]

{ #category : 'accessing' }
GtLImageFindLiveAction >> label [
	^ 'Find the image process'
]

{ #category : 'running' }
GtLImageFindLiveAction >> performIn: aStep [
	^ (self endpointIn: aStep) findLiveImage: aStep
]
