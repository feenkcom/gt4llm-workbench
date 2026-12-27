"
I am the workbench packages of an image whose baseline was left out of the load, for examples.

I am a {{gtClass:GtLWorkbenchPackages}} whose {{gtMethod:GtLFakeBaselineLessWorkbenchPackages class>>#baselineName}} names a baseline no image has, so {{gtMethod:GtLWorkbenchPackages class>>#hasBaseline}} is false and asking for the baseline fails, as in an image loaded from the package folders without the baseline. {{gtClass:GtLFakeBaselineLessWorkSessionSpec}} answers me, for {{gtMethod:GtLWorkbenchLifecycleExamples>>#sessionJsonIsReadWithoutTheBaseline}}.
"
Class {
	#name : 'GtLFakeBaselineLessWorkbenchPackages',
	#superclass : 'GtLWorkbenchPackages',
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'accessing' }
GtLFakeBaselineLessWorkbenchPackages class >> baselineName [
	^ #BaselineOfGt4LlmWorkbenchLeftOutOfTheLoad
]
