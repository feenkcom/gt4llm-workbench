"
I am an Epicea log in memory for examples: changes are added to me without changing the image, and applying a change records it (or fails for the method selectors I am told to fail on).
"
Class {
	#name : 'GtLFakeEpiceaLogAccess',
	#superclass : 'GtLEpiceaLogAccess',
	#instVars : [
		'log',
		'applied',
		'failingSelectors',
		'missingBehaviorNames'
	],
	#category : 'Gt4Llm-Workbench-Session-Examples',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'Examples'
}

{ #category : 'adding' }
GtLFakeEpiceaLogAccess >> add: anEpEvent [
	^ log
		addEntryWith: anEpEvent
		tags: [ :theTags | theTags at: #time put: DateAndTime now ]
]

{ #category : 'accessing' }
GtLFakeEpiceaLogAccess >> applied [
	^ applied
]

{ #category : 'applying' }
GtLFakeEpiceaLogAccess >> apply: anEntry [
	"As in a real image, an applied change is logged by Epicea too."

	(failingSelectors
		anySatisfy: [ :each | anEntry content printString endsWith: '>>' , each , ')' ])
		ifTrue: [ self error: 'cannot apply ' , anEntry content printString ].
	self add: anEntry content.
	applied add: anEntry content
]

{ #category : 'accessing' }
GtLFakeEpiceaLogAccess >> failOnSelectors: aCollection [
	failingSelectors := aCollection
]

{ #category : 'applying' }
GtLFakeEpiceaLogAccess >> includesBehaviorNamed: aString [
	^ ((missingBehaviorNames ifNil: [ #() ]) includes: aString asSymbol) not
]

{ #category : 'initialization' }
GtLFakeEpiceaLogAccess >> initialize [
	super initialize.
	log := EpLog newWithStore: OmMemoryStore new.
	applied := OrderedCollection new.
	failingSelectors := #()
]

{ #category : 'accessing' }
GtLFakeEpiceaLogAccess >> log [
	^ log
]

{ #category : 'initialization' }
GtLFakeEpiceaLogAccess >> missingBehaviorNames: theNames [
	missingBehaviorNames := theNames
]
