"
I am a work session spec for examples in an image without the workbench's baseline, which notes whether its workbench packages were asked for.

My {{gtMethod:GtLFakeBaselineLessWorkSessionSpec>>#workbenchPackages}} answers {{gtClass:GtLFakeBaselineLessWorkbenchPackages}} and sets {{gtMethod:GtLFakeBaselineLessWorkSessionSpec>>#askedWorkbenchPackages}}, so an example shows that reading a session.json never needs the baseline. {{gtClass:GtLFakeBaselineLessWorkSessionDescriptor}} reads its spec as me; used by {{gtMethod:GtLWorkbenchLifecycleExamples>>#sessionJsonIsReadWithoutTheBaseline}}.
"
Class {
	#name : 'GtLFakeBaselineLessWorkSessionSpec',
	#superclass : 'GtLWorkSessionSpec',
	#instVars : [
		'askedWorkbenchPackages'
	],
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'accessing' }
GtLFakeBaselineLessWorkSessionSpec >> askedWorkbenchPackages [
	^ askedWorkbenchPackages ifNil: [ false ]
]

{ #category : 'accessing' }
GtLFakeBaselineLessWorkSessionSpec >> workbenchPackages [
	askedWorkbenchPackages := true.
	^ GtLFakeBaselineLessWorkbenchPackages
]
