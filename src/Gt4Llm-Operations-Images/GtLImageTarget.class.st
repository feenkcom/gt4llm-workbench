"
I am a target that holds one image.

My image endpoint ({{gtMethod:GtLImageTarget>>#imageEndpoint}}, a {{gtClass:GtLImageEndpoint}}) is the live object that reaches the image: every image action of a plan on me ({{gtClass:GtLImageAction}}) acts on it. The rest, the journal, the facts, the resources and the epoch, is that of any {{gtClass:GtLTarget}}. A consumer makes one of me for each image it starts and stops, or subclasses me for targets of its own that hold an image.
"
Class {
	#name : 'GtLImageTarget',
	#superclass : 'GtLTarget',
	#instVars : [
		'imageEndpoint'
	],
	#category : 'Gt4Llm-Operations-Images-Images',
	#package : 'Gt4Llm-Operations-Images',
	#tag : 'Images'
}

{ #category : 'accessing' }
GtLImageTarget >> imageEndpoint [
	^ imageEndpoint
]

{ #category : 'accessing' }
GtLImageTarget >> imageEndpoint: anImageEndpoint [
	imageEndpoint := anImageEndpoint
]
