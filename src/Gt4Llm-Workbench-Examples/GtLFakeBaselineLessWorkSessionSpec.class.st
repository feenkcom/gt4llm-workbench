"
I am a work session spec for examples in an image without the workbench's baseline: my agent image half is a {{gtClass:GtLFakeBaselineLessAgentImageSpec}}, which notes whether its workbench packages were asked for.

{{gtClass:GtLFakeBaselineLessWorkSessionDescriptor}} reads its spec as me; used by {{gtMethod:GtLWorkbenchLifecycleExamples>>#sessionJsonIsReadWithoutTheBaseline}}.
"
Class {
	#name : 'GtLFakeBaselineLessWorkSessionSpec',
	#superclass : 'GtLWorkSessionSpec',
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'accessing' }
GtLFakeBaselineLessWorkSessionSpec >> imageSpecClass [
	^ GtLFakeBaselineLessAgentImageSpec
]
