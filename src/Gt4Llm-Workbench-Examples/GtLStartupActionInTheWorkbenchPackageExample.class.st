"
I am a client startup step put by mistake in a workbench package that agent images do not load (this examples package).

I am a {{gtClass:GtLBlockStartupAction}} of a package of the workbench image only, so an agent image could not run me: a spec that holds me has a problem, and my package never becomes a bootstrap package (one the agent image loads at its start). Used by {{gtMethod:GtLWorkbenchRenderedConfigurationExamples>>#aStepInAWorkbenchPackageIsASpecProblem}}; {{gtMethod:GtLWorkbenchRenderedConfigurationExamples>>#imageSideStrategiesOfTheBaselineAreInAgentImagePackages}} leaves me out of its check that every image-side strategy is in an agent-image package.
"
Class {
	#name : 'GtLStartupActionInTheWorkbenchPackageExample',
	#superclass : 'GtLBlockStartupAction',
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'accessing' }
GtLStartupActionInTheWorkbenchPackageExample class >> jsonType [
	^ 'example.workbenchPackage'
]
