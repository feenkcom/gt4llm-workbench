"
I am a lifecycle hook for examples whose answer depends on more than my record, as a built-in hook's answer depends on the state of the work session.

While I fail ({{gtMethod:GtLExampleTogglingHook>>#fails:}}, which is not kept in my record) my {{gtMethod:GtLExampleTogglingHook>>#imageArgumentsFor:}} signals an error, else it answers my words for the image's command line. Used by {{gtMethod:GtLLifecycleHookExamples>>#aHookProblemNotedAtAUseClearsWhenTheHookAnswersThereAgain}}.
"
Class {
	#name : 'GtLExampleTogglingHook',
	#superclass : 'GtLLifecycleHook',
	#instVars : [
		'fails'
	],
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'persistence' }
GtLExampleTogglingHook class >> jsonType [
	^ 'example.togglingHook'
]

{ #category : 'accessing' }
GtLExampleTogglingHook >> fails: aBoolean [
	fails := aBoolean
]

{ #category : 'steps' }
GtLExampleTogglingHook >> imageArgumentsFor: aWorkSession [
	fails == true ifTrue: [ self error: 'the example hook cannot answer now' ].
	^ #('--example-toggling-hook')
]

{ #category : 'accessing' }
GtLExampleTogglingHook >> label [
	^ 'toggling hook (example)'
]
