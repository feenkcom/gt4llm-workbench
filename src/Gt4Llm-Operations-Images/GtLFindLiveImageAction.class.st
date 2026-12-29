"
I am the step that finds the image process of my target on fresh state, so that the steps after me end it.

The image controller looks for the process also when the target lost track of it, after a crash during a start or a restart from outside ({{gtMethod:GtLImageController>>#findLiveImage:}}); a process of another target is never taken for it. A plan puts me before stop actions planned without an identity, which end the image found when they run ({{gtClass:GtLImageStopAction}}).
"
Class {
	#name : 'GtLFindLiveImageAction',
	#superclass : 'GtLImageAction',
	#category : 'Gt4Llm-Operations-Images-Images',
	#package : 'Gt4Llm-Operations-Images',
	#tag : 'Images'
}

{ #category : 'declaring' }
GtLFindLiveImageAction class >> hostIntent [
	^ #stopImage
]

{ #category : 'declaring' }
GtLFindLiveImageAction class >> jsonType [
	^ 'image.findLive'
]

{ #category : 'accessing' }
GtLFindLiveImageAction >> intent [
	^ 'finds the image process by its pid and start time'
]

{ #category : 'accessing' }
GtLFindLiveImageAction >> label [
	^ 'Find the image process'
]

{ #category : 'running' }
GtLFindLiveImageAction >> performIn: aContext [
	^ (self controllerIn: aContext) findLiveImage: aContext
]
