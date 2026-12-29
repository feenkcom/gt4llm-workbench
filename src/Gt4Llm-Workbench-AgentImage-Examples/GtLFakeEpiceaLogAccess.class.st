"
I am an Epicea log in memory, standing for the image's own ({{gtClass:GtLEpiceaLogAccess}}) so that a replay changes nothing in the image.

{{gtMethod:GtLFakeEpiceaLogAccess>>#add:}} puts a change into my log, as a change made in the image would. {{gtMethod:GtLFakeEpiceaLogAccess>>#apply:}} only records the change in {{gtMethod:GtLFakeEpiceaLogAccess>>#applied}} and logs it, as Epicea logs an applied change in a real image. An example can make me fail on chosen method selectors ({{gtMethod:GtLFakeEpiceaLogAccess>>#failOnSelectors:}}), lack chosen classes ({{gtMethod:GtLFakeEpiceaLogAccess>>#missingBehaviorNames:}}), or give no baseline, as an image whose Epicea log is off ({{gtMethod:GtLFakeEpiceaLogAccess>>#beOff}}).

{{gtClass:GtLOwnWorkReplaySessionExamples}} uses me, and {{gtClass:GtLFakeAgentImageEnvironment}} gives me to the startups of the examples; in Gt4Llm-Workbench-Examples, the fake processes and the lifecycle, bridge and stop planner examples use me too. A change to me can change their results.
"
Class {
	#name : 'GtLFakeEpiceaLogAccess',
	#superclass : 'GtLEpiceaLogAccess',
	#instVars : [
		'log',
		'applied',
		'failingSelectors',
		'missingBehaviorNames',
		'isOff'
	],
	#category : 'Gt4Llm-Workbench-AgentImage-Examples-Support',
	#package : 'Gt4Llm-Workbench-AgentImage-Examples',
	#tag : 'Support'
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
GtLFakeEpiceaLogAccess >> baselineReference [
	isOff == true ifTrue: [ ^ self error: 'the image keeps no Epicea log' ].
	^ super baselineReference
]

{ #category : 'accessing' }
GtLFakeEpiceaLogAccess >> beOff [
	"As an image whose Epicea log is turned off: it has no baseline to record."

	isOff := true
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
