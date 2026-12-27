"
I am a lifecycle hook for examples that answers one action at every point, named after the point, so an example sees where each point is in a plan.

At each point of {{gtMethod:GtLLifecycleHook class>>#points}} I answer a {{gtClass:GtLExampleHookAction}} named after it. {{gtMethod:GtLLifecycleHookExamples>>#everyPointOfTheLifecycleHooksIsAPlaceInAPlan}} shows the points of a Create (before the copy, before the start, once the image is ready, after the launch) and of the stops; {{gtMethod:GtLLifecycleHookExamples>>#theSetupResultIsOnDiskRightAfterTheSetupStep}} the one of a Start. The examples of the point after a self-update use {{gtClass:GtLExampleDaemonHook}} instead. Also used by {{gtClass:GtLImageActionExamples}}.
"
Class {
	#name : 'GtLExampleEveryPointHook',
	#superclass : 'GtLLifecycleHook',
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'persistence' }
GtLExampleEveryPointHook class >> jsonType [
	^ 'example.everyPoint'
]

{ #category : 'actions' }
GtLExampleEveryPointHook >> actionsAt: aPoint for: aWorkSession [
	^ {GtLExampleHookAction hook: aPoint asString undo: nil}
]
