"
I am one reading of a target's facts for one plan: each fact is read once, when first asked, and a missing one is an error.

A planner reads facts through me ({{gtMethod:GtLPlanFacts>>#at:}}): a fact is gathered from the {{gtClass:GtLFactSource}} when it is first read, and only once; a fact the source does not have signals {{gtClass:GtLMissingFact}}. I remember what was read, and those facts with their values are the plan's basis ({{gtMethod:GtLPlanFacts>>#basis}}). When the plan is submitted, a fresh reading compares itself with that basis ({{gtMethod:GtLPlanFacts>>#differencesFrom:}}) and names the facts that changed, which makes the plan stale. A value that one operation hands to a later one is a fact, never a value kept in an earlier plan.
"
Class {
	#name : 'GtLPlanFacts',
	#superclass : 'Object',
	#instVars : [
		'source',
		'memo',
		'readKeys',
		'target'
	],
	#category : 'Gt4Llm-Operations-Plans',
	#package : 'Gt4Llm-Operations',
	#tag : 'Plans'
}

{ #category : 'instance creation' }
GtLPlanFacts class >> on: aFactSource [
	^ self new setSource: aFactSource
]

{ #category : 'reading' }
GtLPlanFacts >> at: aKey [
	| aValue |
	aValue := memo
			at: aKey
			ifAbsent: [ memo
					at: aKey
					put: (source
							factAt: aKey
							ifAbsent: [ ^ GtLMissingFact signal: 'no fact named ' , aKey printString ]) ].
	(readKeys includes: aKey) ifFalse: [ readKeys add: aKey ].
	^ aValue
]

{ #category : 'accessing' }
GtLPlanFacts >> basis [
	| aBasis |
	aBasis := OrderedDictionary new.
	readKeys
		do: [ :each | aBasis at: each put: (GtLCanonicalJson literalOf: (memo at: each)) ].
	^ aBasis
]

{ #category : 'comparing' }
GtLPlanFacts >> differencesFrom: aBasis [
	"Reads only the facts of aBasis; values are compared and shown as canonical JSON."

	^ (aBasis keys asSortedCollection
		collect: [ :aKey | 
			| aWas aNow |
			aWas := GtLCanonicalJson lineOf: (aBasis at: aKey).
			aNow := [ GtLCanonicalJson
					lineOf: (GtLCanonicalJson literalOf: (self at: aKey)) ]
					on: GtLMissingFact
					do: [ :anError | anError return: 'missing' ].
			aNow = aWas
				ifTrue: [ nil ]
				ifFalse: [ aKey , ': was ' , aWas , ', is ' , aNow ] ])
		reject: [ :each | each isNil ]
]

{ #category : 'views' }
GtLPlanFacts >> gtFactsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Facts read';
		question: 'Which facts were read for this plan, with which values, and which of them did the planner use?';
		items: [ memo associations ];
		column: 'Fact' text: [ :each | each key ];
		column: 'Value' text: [ :each | GtLViewText of: each value ];
		column: 'Read by the planner'
			text: [ :each | (readKeys includes: each key) ifTrue: [ 'yes' ] ifFalse: [ '' ] ]
]

{ #category : 'accessing' }
GtLPlanFacts >> readKeys [
	^ readKeys
]

{ #category : 'initialization' }
GtLPlanFacts >> setSource: aFactSource [
	source := aFactSource.
	memo := Dictionary new.
	readKeys := OrderedCollection new
]

{ #category : 'accessing' }
GtLPlanFacts >> target [
	"The target whose facts I read; a planner of repairs finds the operation to repair through it."

	^ target
]

{ #category : 'accessing' }
GtLPlanFacts >> target: aTarget [
	target := aTarget
]
