"
I am a baseline for examples whose spec cannot be read, as a broken or half-loaded baseline of the image.

My {{gtMethod:GtLFakeBrokenBaseline>>#project}} signals an error. Code that reads the specs of all the baselines GT names, such as {{gtMethod:GtLWorkbenchImageGtBase class>>#namesListedBy:}}, takes me to show that one such baseline is skipped and does not stop it. Used by {{gtMethod:GtLWorkbenchCodePolicyExamples>>#aBaselineWhoseSpecCannotBeReadIsSkipped}}.
"
Class {
	#name : 'GtLFakeBrokenBaseline',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'printing' }
GtLFakeBrokenBaseline >> printOn: aStream [
	aStream nextPutAll: 'Fake baseline whose spec cannot be read'
]

{ #category : 'accessing' }
GtLFakeBrokenBaseline >> project [
	^ self error: 'the spec of this baseline cannot be read'
]
