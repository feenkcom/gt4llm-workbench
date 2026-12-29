"
I am the guard of an image start: I fail when an image process of the installation is alive.

I change nothing. The image controller asks on fresh state when I run, never on cached facts ({{gtMethod:GtLImageController>>#checkNoLiveImage:}}); for an image that is a process, a live process that the installation lock names claims the installation ({{gtMethod:GtLImageController>>#liveImageClaims}}).
"
Class {
	#name : 'GtLCheckNoLiveImageAction',
	#superclass : 'GtLImageAction',
	#category : 'Gt4Llm-Operations-Images-Images',
	#package : 'Gt4Llm-Operations-Images',
	#tag : 'Images'
}

{ #category : 'declaring' }
GtLCheckNoLiveImageAction class >> hostIntent [
	^ #startImage
]

{ #category : 'declaring' }
GtLCheckNoLiveImageAction class >> jsonType [
	^ 'image.checkNoLiveImage'
]

{ #category : 'accessing' }
GtLCheckNoLiveImageAction >> label [
	^ 'Check that no image of the installation runs'
]

{ #category : 'running' }
GtLCheckNoLiveImageAction >> performIn: aContext [
	^ (self controllerIn: aContext) checkNoLiveImage: aContext
]
