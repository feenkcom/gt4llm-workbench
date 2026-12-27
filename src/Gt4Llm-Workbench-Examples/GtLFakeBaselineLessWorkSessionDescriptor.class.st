"
I am a work session descriptor for examples that reads its spec as a {{gtClass:GtLFakeBaselineLessWorkSessionSpec}}.

I am a {{gtClass:GtLWorkSessionDescriptor}} with only my {{gtMethod:GtLFakeBaselineLessWorkSessionDescriptor>>#specClass}} changed, so an example reads a session.json as an image without the workbench's baseline would. Used by {{gtMethod:GtLWorkbenchLifecycleExamples>>#sessionJsonIsReadWithoutTheBaseline}}.
"
Class {
	#name : 'GtLFakeBaselineLessWorkSessionDescriptor',
	#superclass : 'GtLWorkSessionDescriptor',
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'accessing' }
GtLFakeBaselineLessWorkSessionDescriptor >> specClass [
	^ GtLFakeBaselineLessWorkSessionSpec
]
