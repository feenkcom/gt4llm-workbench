"
I am a workbench activation in an image that has the workbench's packages without its baseline, as after a load of the package folders that left BaselineOfGt4LlmWorkbench out.

I am a {{gtClass:GtLWorkbenchActivation}} whose {{gtMethod:GtLFakeBaselineLessActivation>>#baselineClassName}} names a baseline no image has, so the activation's check of the baseline fails as it would in such an image. Used by {{gtMethod:GtLWorkbenchActivationExamples>>#loadWithoutTheBaselineRefusesTheActivation}}: the activation is refused with the remedy, load the baseline.
"
Class {
	#name : 'GtLFakeBaselineLessActivation',
	#superclass : 'GtLWorkbenchActivation',
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'accessing' }
GtLFakeBaselineLessActivation >> baselineClassName [
	^ #BaselineOfGt4LlmWorkbenchLeftOutOfTheLoad
]
