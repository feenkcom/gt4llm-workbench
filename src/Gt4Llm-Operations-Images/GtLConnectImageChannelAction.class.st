"
I am the step that connects the control channel to an image that is ready.

The image controller connects it and verifies that it reaches this image and not another one ({{gtMethod:GtLImageController>>#connectChannel:}}). A start plan puts me after the wait until the image is ready ({{gtClass:GtLWaitUntilImageReadyAction}}) and can make me its commit point: from there on the image is handed over, and no undo stops it.
"
Class {
	#name : 'GtLConnectImageChannelAction',
	#superclass : 'GtLImageAction',
	#category : 'Gt4Llm-Operations-Images-Images',
	#package : 'Gt4Llm-Operations-Images',
	#tag : 'Images'
}

{ #category : 'declaring' }
GtLConnectImageChannelAction class >> hostIntent [
	^ #startImage
]

{ #category : 'declaring' }
GtLConnectImageChannelAction class >> jsonType [
	^ 'image.connectChannel'
]

{ #category : 'accessing' }
GtLConnectImageChannelAction >> label [
	^ 'Connect control channel'
]

{ #category : 'running' }
GtLConnectImageChannelAction >> performIn: aContext [
	^ (self controllerIn: aContext) connectChannel: aContext
]
