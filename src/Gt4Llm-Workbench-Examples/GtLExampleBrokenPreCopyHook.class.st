"
I am a pre-copy hook for examples that records the points I am asked at and answers no action.

I am a {{gtClass:GtLPreCopyHook}} of a copy of an installation; {{gtMethod:GtLExampleBrokenPreCopyHook>>#asked}} shows that such a hook is asked only at `#beforeCopy`, and only once per set of hook records. Used by {{gtMethod:GtLLifecycleHookExamples>>#theHooksAreAskedOncePerSetOfHookRecords}}.
"
Class {
	#name : 'GtLExampleBrokenPreCopyHook',
	#superclass : 'GtLPreCopyHook',
	#instVars : [
		'asked'
	],
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'persistence' }
GtLExampleBrokenPreCopyHook class >> jsonType [
	^ 'example.brokenPreCopyHook'
]

{ #category : 'actions' }
GtLExampleBrokenPreCopyHook >> actionsAt: aPoint for: aWorkSession [
	self asked add: aPoint.
	^ #()
]

{ #category : 'accessing' }
GtLExampleBrokenPreCopyHook >> asked [
	^ asked ifNil: [ asked := OrderedCollection new ]
]

{ #category : 'accessing' }
GtLExampleBrokenPreCopyHook >> label [
	^ 'counting pre-copy hook (example)'
]
