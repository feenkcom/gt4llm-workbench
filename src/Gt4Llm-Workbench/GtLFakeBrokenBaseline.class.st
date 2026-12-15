"
I am a baseline for examples whose spec cannot be read: project raises, as it does for a baseline of the image that is broken or half loaded. Code that reads the specs of all the baselines GT names takes me to show that one such baseline does not stop it.
"
Class {
	#name : 'GtLFakeBrokenBaseline',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
}

{ #category : 'printing' }
GtLFakeBrokenBaseline >> printOn: aStream [
	aStream nextPutAll: 'Fake baseline whose spec cannot be read'
]

{ #category : 'accessing' }
GtLFakeBrokenBaseline >> project [
	^ self error: 'the spec of this baseline cannot be read'
]
