"
I am one reading of a target's facts for one plan: each fact is read once, when first asked, and a missing one is an error.

A planner reads facts through me ({{gtMethod:GtLFacts>>#at:}}): a fact is gathered from the {{gtClass:GtLFactSource}} when it is first read, and only once; a fact the source does not have signals {{gtClass:GtLMissingFact}}. I remember what was read, and those facts with their values are the plan's basis ({{gtMethod:GtLFacts>>#basis}}). When the plan is submitted, a fresh reading compares itself with that basis ({{gtMethod:GtLFacts>>#differencesFrom:}}) and names the facts that changed, which makes the plan stale. A value that one operation hands to a later one is a fact, never a value kept in an earlier plan.
"
Class {
	#name : 'GtLFacts',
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
GtLFacts class >> on: aFactSource [
	^ self new setSource: aFactSource
]

{ #category : 'reading' }
GtLFacts >> at: aKey [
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
GtLFacts >> basis [
	| aBasis |
	aBasis := OrderedDictionary new.
	readKeys do: [ :each | aBasis at: each put: (GtLJson literalOf: (memo at: each)) ].
	^ aBasis
]

{ #category : 'comparing' }
GtLFacts >> differencesFrom: aBasis [
	"Reads only the facts of aBasis; values are compared and shown as canonical JSON."

	^ (aBasis keys asSortedCollection
		collect: [ :aKey | 
			| aWas aNow |
			aWas := GtLJson write: (aBasis at: aKey).
			aNow := [ GtLJson write: (GtLJson literalOf: (self at: aKey)) ]
					on: GtLMissingFact
					do: [ :anError | anError return: 'missing' ].
			aNow = aWas
				ifTrue: [ nil ]
				ifFalse: [ aKey , ': was ' , aWas , ', is ' , aNow ] ])
		reject: [ :each | each isNil ]
]

{ #category : 'views' }
GtLFacts >> gtFactsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Facts read';
		question: 'Which facts were read for this plan, with which values, and which of them did the planner use?';
		items: [ memo associations ];
		column: 'Fact' text: [ :each | each key ];
		column: 'Value' text: [ :each | GtLOperation displayTextOf: each value ];
		column: 'Read by the planner' text: [ :each | (readKeys includes: each key) ifTrue: [ 'yes' ] ifFalse: [ '' ] ]
]

{ #category : 'accessing' }
GtLFacts >> readKeys [
	^ readKeys
]

{ #category : 'initialization' }
GtLFacts >> setSource: aFactSource [
	source := aFactSource.
	memo := Dictionary new.
	readKeys := OrderedCollection new
]

{ #category : 'accessing' }
GtLFacts >> target [
	"The target whose facts I read; a planner of repairs finds the operation to repair through it."

	^ target
]

{ #category : 'accessing' }
GtLFacts >> target: aTarget [
	target := aTarget
]
