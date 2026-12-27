"
I am a lifecycle hook for examples with the bugs a client's hook may have: I fail at the entries I am told.

I am a {{gtClass:GtLLifecycleHook}} that signals an error when asked at one of my {{gtMethod:GtLExampleBrokenHook>>#failingEntries:}} (points of `actionsAt:for:`, `#imageArguments` or `#prompt`), with a message that changes at each ask after {{gtMethod:GtLExampleBrokenHook>>#beVarying}}; at {{gtMethod:GtLExampleBrokenHook>>#failingActionPoint:}} I answer an action that fails when it runs ({{gtClass:GtLExampleFailAction}}). {{gtMethod:GtLExampleBrokenHook>>#asked}} records where I was asked, for the examples that count the asks. My settings are kept in the spec, so a hook read back from session.json fails the same way. Used by {{gtClass:GtLLifecycleHookExamples}} and {{gtClass:GtLImageStopPlannerExamples}}: a failing hook adds nothing and is a problem of the work session, a failing hook action fails its operation or, before a stop, is recorded and the stop goes on.
"
Class {
	#name : 'GtLExampleBrokenHook',
	#superclass : 'GtLLifecycleHook',
	#instVars : [
		'failingEntries',
		'failingActionPoint',
		'varies',
		'asked'
	],
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'persistence' }
GtLExampleBrokenHook class >> jsonType [
	^ 'example.brokenHook'
]

{ #category : 'actions' }
GtLExampleBrokenHook >> actionsAt: aPoint for: aWorkSession [
	self signalAt: aPoint.
	aPoint = self failingActionPoint
		ifTrue: [ ^ {GtLExampleFailAction reason: 'the hook''s action failed at ' , aPoint} ].
	^ #()
]

{ #category : 'accessing' }
GtLExampleBrokenHook >> asked [
	"The entries I was asked at, in order, for the examples that count the asks."

	^ asked ifNil: [ asked := OrderedCollection new ]
]

{ #category : 'accessing' }
GtLExampleBrokenHook >> beVarying [
	varies := true
]

{ #category : 'accessing' }
GtLExampleBrokenHook >> failingActionPoint [
	^ failingActionPoint
]

{ #category : 'accessing' }
GtLExampleBrokenHook >> failingActionPoint: aPoint [
	failingActionPoint := aPoint ifNotNil: [ aPoint asSymbol ]
]

{ #category : 'accessing' }
GtLExampleBrokenHook >> failingEntries [
	^ failingEntries ifNil: [ #() ]
]

{ #category : 'accessing' }
GtLExampleBrokenHook >> failingEntries: theEntries [
	failingEntries := theEntries asArray collect: [ :each | each asSymbol ]
]

{ #category : 'steps' }
GtLExampleBrokenHook >> imageArgumentsFor: aWorkSession [
	self signalAt: #imageArguments.
	^ #('--example-broken-hook')
]

{ #category : 'accessing' }
GtLExampleBrokenHook >> label [
	^ 'broken hook (example)'
]

{ #category : 'prompting' }
GtLExampleBrokenHook >> promptFor: aPrompt given: aWorkSession [
	self signalAt: #prompt.
	^ aPrompt , ' (broken hook)'
]

{ #category : 'converting' }
GtLExampleBrokenHook >> readSpecParameters: aDictionary [
	failingEntries := (aDictionary at: 'failingEntries' ifAbsent: [ #() ])
			collect: [ :each | each asSymbol ].
	failingActionPoint := (aDictionary at: 'failingActionPoint' ifAbsent: [ nil ])
			ifNotNil: [ :each | each asSymbol ].
	varies := aDictionary at: 'varies' ifAbsent: [ false ]
]

{ #category : 'private' }
GtLExampleBrokenHook >> signalAt: anEntry [
	self asked add: anEntry.
	(self failingEntries includes: anEntry) ifFalse: [ ^ self ].
	self
		error: 'the example hook cannot answer at ' , anEntry
				, (varies == true
						ifTrue: [ ' (ask ' , Time microsecondClockValue printString , ')' ]
						ifFalse: [ '' ])
]

{ #category : 'converting' }
GtLExampleBrokenHook >> writeSpecParametersTo: aDictionary [
	aDictionary
		at: 'failingEntries'
			put: (self failingEntries collect: [ :each | each asString ]) asArray;
		at: 'failingActionPoint'
			put: (failingActionPoint ifNotNil: [ :each | each asString ]);
		at: 'varies' put: varies == true
]
