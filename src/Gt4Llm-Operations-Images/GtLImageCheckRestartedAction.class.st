"
I am the guard of a resume after the image restarted itself, as it does after a self-update.

I fail unless the endpoint adopted the restarted image and its control channel is verified ({{gtMethod:GtLImageEndpoint>>#checkRestarted:}}), and I change nothing.
"
Class {
	#name : 'GtLImageCheckRestartedAction',
	#superclass : 'GtLImageAction',
	#category : 'Gt4Llm-Operations-Images-Images',
	#package : 'Gt4Llm-Operations-Images',
	#tag : 'Images'
}

{ #category : 'declaring' }
GtLImageCheckRestartedAction class >> jsonType [
	^ 'image.checkRestarted'
]

{ #category : 'accessing' }
GtLImageCheckRestartedAction >> intent [
	^ 'refuses unless the workbench image adopted the restarted image and its control channel answers; nothing is changed yet'
]

{ #category : 'accessing' }
GtLImageCheckRestartedAction >> label [
	^ 'Check the restarted image'
]

{ #category : 'running' }
GtLImageCheckRestartedAction >> performIn: aStep [
	^ (self endpointIn: aStep) checkRestarted: aStep
]
