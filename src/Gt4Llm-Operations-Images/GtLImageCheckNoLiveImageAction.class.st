"
I am the guard of an image start: I fail when an image process of the installation is alive.

I change nothing. The endpoint asks on fresh state when I run, never on cached facts ({{gtMethod:GtLImageEndpoint>>#checkNoLiveImage:}}); for an image that is a process, a live process that the installation lock names claims the installation ({{gtMethod:GtLProcessImageEndpoint>>#liveImageClaims}}).
"
Class {
	#name : 'GtLImageCheckNoLiveImageAction',
	#superclass : 'GtLImageAction',
	#category : 'Gt4Llm-Operations-Images-Images',
	#package : 'Gt4Llm-Operations-Images',
	#tag : 'Images'
}

{ #category : 'declaring' }
GtLImageCheckNoLiveImageAction class >> hostIntent [
	^ #startImage
]

{ #category : 'declaring' }
GtLImageCheckNoLiveImageAction class >> jsonType [
	^ 'image.checkNoLiveImage'
]

{ #category : 'accessing' }
GtLImageCheckNoLiveImageAction >> label [
	^ 'Check that no image of the installation runs'
]

{ #category : 'running' }
GtLImageCheckNoLiveImageAction >> performIn: aStep [
	^ (self endpointIn: aStep) checkNoLiveImage: aStep
]
