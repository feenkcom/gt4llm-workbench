"
I am a lifecycle hook for examples that fails at every point, as a client's hook with a bug would.

My {{gtMethod:GtLExampleFailingHook>>#actionsAt:for:}} always signals an error, so an example shows that the plans leave me out, that I am a problem of the work session's row and of the plans' basis, and that I never refuse an operation, Stop and Start included. Used by {{gtMethod:GtLLifecycleHookExamples>>#aHookThatCannotBeReadOrFailsAddsNothingAndNeverRefusesStopOrStart}}.
"
Class {
	#name : 'GtLExampleFailingHook',
	#superclass : 'GtLLifecycleHook',
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'persistence' }
GtLExampleFailingHook class >> jsonType [
	^ 'example.failingHook'
]

{ #category : 'actions' }
GtLExampleFailingHook >> actionsAt: aPoint for: aWorkSession [
	^ self error: 'the example hook cannot answer'
]

{ #category : 'accessing' }
GtLExampleFailingHook >> label [
	^ 'failing hook (example)'
]
