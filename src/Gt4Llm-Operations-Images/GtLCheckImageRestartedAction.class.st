"
I am the guard of a resume after the image restarted itself, as it does after a self-update.

I fail unless the image controller adopted the restarted image and its control channel is verified ({{gtMethod:GtLImageController>>#checkRestarted:}}), and I change nothing.
"
Class {
	#name : 'GtLCheckImageRestartedAction',
	#superclass : 'GtLImageAction',
	#category : 'Gt4Llm-Operations-Images-Images',
	#package : 'Gt4Llm-Operations-Images',
	#tag : 'Images'
}

{ #category : 'declaring' }
GtLCheckImageRestartedAction class >> jsonType [
	^ 'image.checkRestarted'
]

{ #category : 'accessing' }
GtLCheckImageRestartedAction >> intent [
	^ 'refuses unless the workbench image adopted the restarted image and its control channel answers; nothing is changed yet'
]

{ #category : 'accessing' }
GtLCheckImageRestartedAction >> label [
	^ 'Check the restarted image'
]

{ #category : 'running' }
GtLCheckImageRestartedAction >> performIn: aContext [
	^ (self controllerIn: aContext) checkRestarted: aContext
]
