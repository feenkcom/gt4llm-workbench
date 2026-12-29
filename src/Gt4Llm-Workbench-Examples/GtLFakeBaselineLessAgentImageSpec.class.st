"
I am the agent image half of {{gtClass:GtLFakeBaselineLessWorkSessionSpec}}, for examples in an image without the workbench's baseline.

My {{gtMethod:GtLFakeBaselineLessAgentImageSpec>>#workbenchPackages}} answers {{gtClass:GtLFakeBaselineLessWorkbenchPackages}} and sets {{gtMethod:GtLFakeBaselineLessAgentImageSpec>>#askedWorkbenchPackages}}, so an example shows that reading a session.json never needs the baseline.
"
Class {
	#name : 'GtLFakeBaselineLessAgentImageSpec',
	#superclass : 'GtLAgentImageSpec',
	#instVars : [
		'askedWorkbenchPackages'
	],
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'accessing' }
GtLFakeBaselineLessAgentImageSpec >> askedWorkbenchPackages [
	^ askedWorkbenchPackages ifNil: [ false ]
]

{ #category : 'accessing' }
GtLFakeBaselineLessAgentImageSpec >> workbenchPackages [
	askedWorkbenchPackages := true.
	^ GtLFakeBaselineLessWorkbenchPackages
]
