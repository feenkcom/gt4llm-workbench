"
I am a target that holds one image.

My image controller ({{gtMethod:GtLImageOperationTarget>>#imageController}}, a {{gtClass:GtLImageController}}) is the live object that reaches the image: every image action of a plan on me ({{gtClass:GtLImageAction}}) acts on it. The rest, the journal, the facts, the resources and the epoch, is that of any {{gtClass:GtLOperationTarget}}. A client makes one of me for each image it starts and stops, or subclasses me for targets of its own that hold an image.
"
Class {
	#name : 'GtLImageOperationTarget',
	#superclass : 'GtLOperationTarget',
	#instVars : [
		'imageController'
	],
	#category : 'Gt4Llm-Operations-Images-Images',
	#package : 'Gt4Llm-Operations-Images',
	#tag : 'Images'
}

{ #category : 'accessing' }
GtLImageOperationTarget >> imageController [
	^ imageController
]

{ #category : 'accessing' }
GtLImageOperationTarget >> imageController: anImageController [
	imageController := anImageController
]
