"
I am the step that connects the control channel to an image that is ready.

The endpoint connects it and verifies that it reaches this image and not another one ({{gtMethod:GtLImageEndpoint>>#connectChannel:}}). A start plan puts me after the wait until the image is ready ({{gtClass:GtLImageWaitUntilReadyAction}}) and can make me its commit point: from there on the image is handed over, and no undo stops it.
"
Class {
	#name : 'GtLImageConnectChannelAction',
	#superclass : 'GtLImageAction',
	#category : 'Gt4Llm-Operations-Images-Images',
	#package : 'Gt4Llm-Operations-Images',
	#tag : 'Images'
}

{ #category : 'declaring' }
GtLImageConnectChannelAction class >> hostIntent [
	^ #startImage
]

{ #category : 'declaring' }
GtLImageConnectChannelAction class >> jsonType [
	^ 'image.connectChannel'
]

{ #category : 'accessing' }
GtLImageConnectChannelAction >> label [
	^ 'Connect control channel'
]

{ #category : 'running' }
GtLImageConnectChannelAction >> performIn: aStep [
	^ (self endpointIn: aStep) connectChannel: aStep
]
