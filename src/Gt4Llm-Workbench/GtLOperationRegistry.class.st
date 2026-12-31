"
I am the list of the operation kinds of one workbench: the one place every part of the workbench learns what can be asked.

The submissions' gates, the header buttons, the Lifecycle and Actions menus, the Menu items and Gates views, the MCP tools and the core's Plan again all read their kinds from me ({{gtMethod:GtLWorkbench>>#registry}}). My Kinds view lists each with its gate, its menu group, whether it has a header button, and its description. I collect the kinds from the class-side methods of {{gtClass:GtLOperationKind}} marked {{gtPragma:gtLWorkbenchOperationKind:}}, and collect them again only when those methods changed ({{gtMethod:GtLOperationRegistry>>#registeredKinds}}), so a client package loaded later is in me and the kinds keep their identity otherwise. {{gtMethod:GtLOperationRegistry>>#add:}} adds a kind to this registry only, in place of a registered kind with the same key.

{{gtMethod:GtLOperationRegistry>>#kindAt:}} finds a kind by its key; {{gtMethod:GtLOperationRegistry>>#describe:}} gives a plan what it takes from its kind (its label, whether it is destructive and so needs a confirmation, whether it journals in the parent's journal, whether it counts as an image start in the running limit), in the one place both ways of planning a kind ask.
"
Class {
	#name : 'GtLOperationRegistry',
	#superclass : 'Object',
	#instVars : [
		'addedKinds',
		'registeredKinds',
		'registeredMethods'
	],
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'instance creation' }
GtLOperationRegistry class >> default [
	"A new registry; each workbench has its own, which its work sessions, gates, toolbar, submissions and MCP tools read. It reads the registered kinds when asked, so a kind a client package adds later is in it."

	^ self new
]

{ #category : 'adding' }
GtLOperationRegistry >> add: anOperationKind [
	"A kind for this registry only; it replaces a registered kind with the same key."

	addedKinds removeAllSuchThat: [ :each | each key = anOperationKind key ].
	addedKinds add: anOperationKind.
	^ anOperationKind
]

{ #category : 'accessing' }
GtLOperationRegistry >> describe: aPlan [
	"What a plan takes from the kind of its kindKey, in the one place both ways of planning a work session's kind ask (an operation of a work session, GtLWorkSessionOperation>>#setKindKey:workSession:, and the core's planning of it, GtLWorkSessionPlanner>>#planFor:on:): the kind's label, whether it is destructive (so the core's confirmation rule judges it, GtLPlan>>#needsConfirmation), whether it journals in the parent's journal, and whether it counts in the image running limit. A key the registry does not know leaves aPlan as it is."

	| aKind |
	aKind := self kindAt: aPlan kindKey ifAbsent: [ ^ aPlan ].
	aPlan
		label: aKind label;
		journalsInParent: aKind journalsInParent.
	aKind isDestructive ifTrue: [ aPlan beDestructive ].
	aKind startsImage
		ifTrue: [ aPlan runningLimitName: GtLWorkbench imageRunningLimitName ].
	^ aPlan
]

{ #category : 'accessing' }
GtLOperationRegistry >> gatedKinds [
	"The kinds a state can allow: Create makes a new work session and is not gated by a state."

	^ self kinds reject: [ :each | each stateKeys isEmpty ]
]

{ #category : 'gt-extensions' }
GtLOperationRegistry >> gtKindsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Operations';
		priority: 10;
		question: 'Which operations exist, what does each do, in which states and on which conditions may each run, in which menu group and in the header is each offered, and which show their plan first in a menu (a plan that loses work does too)?';
		items: [ self kinds ];
		column: 'Operation'
			text: [ :each | each label ]
			width: 170;
		column: 'Gate' text: [ :each | each gateText ];
		column: 'Arguments'
			text: [ :each | each takesArguments ifTrue: [ 'yes' ] ifFalse: [ '' ] ]
			width: 80;
		column: 'Group'
			text: [ :each | each menuGroup ifNil: [ '' ] ]
			width: 90;
		column: 'Header'
			text: [ :each | each isHeaderAction ifTrue: [ 'yes' ] ifFalse: [ '' ] ]
			width: 60;
		column: 'Plan first'
			text: [ :each | (each isDestructive or: [ each showsItsPlan ]) ifTrue: [ 'yes' ] ifFalse: [ '' ] ]
			width: 70;
		column: 'Starts an image'
			text: [ :each | each startsImage ifTrue: [ 'yes' ] ifFalse: [ '' ] ]
			width: 100;
		column: 'Description' text: [ :each | each description ifNil: [ '' ] ]
]

{ #category : 'initialization' }
GtLOperationRegistry >> initialize [
	super initialize.
	addedKinds := OrderedCollection new
]

{ #category : 'testing' }
GtLOperationRegistry >> journalsInParent: aKey [
	^ (self kindAt: aKey ifAbsent: [ ^ false ]) journalsInParent

]

{ #category : 'accessing' }
GtLOperationRegistry >> kindAt: aKey [
	^ self
		kindAt: aKey
		ifAbsent: [ self error: aKey , ' is not an operation of the registry' ]
]

{ #category : 'accessing' }
GtLOperationRegistry >> kindAt: aKey ifAbsent: aBlock [
	^ self kinds detect: [ :each | each key = aKey ] ifNone: aBlock
]

{ #category : 'accessing' }
GtLOperationRegistry >> kinds [
	^ (self registeredKinds
		reject: [ :each | addedKinds anySatisfy: [ :anAdded | anAdded key = each key ] ])
		, addedKinds asArray
]

{ #category : 'gates' }
GtLOperationRegistry >> kindsAllowedIn: aState [
	^ self kinds select: [ :each | each isAllowedIn: aState ]
]

{ #category : 'accessing' }
GtLOperationRegistry >> registeredKinds [
	"The kinds the pragma declares, built again only when the methods that declare them changed: a client package loaded, edited or removed after this registry was made. While the code is unchanged the kinds keep their identity."

	| thePragmas theMethods |
	thePragmas := GtLOperationKind registeredPragmas.
	theMethods := thePragmas collect: [ :each | each method ].
	(registeredMethods notNil
		and: [ registeredMethods size = theMethods size
				and: [ (1 to: theMethods size)
						allSatisfy: [ :anIndex | (registeredMethods at: anIndex) == (theMethods at: anIndex) ] ] ])
		ifFalse: [ registeredKinds := thePragmas
					collect: [ :each | GtLOperationKind perform: each methodSelector ].
			registeredMethods := theMethods ].
	^ registeredKinds
]

{ #category : 'testing' }
GtLOperationRegistry >> replacesTheImage: aKey [
	^ (self kindAt: aKey ifAbsent: [ ^ false ]) replacesTheImage
]

{ #category : 'testing' }
GtLOperationRegistry >> startsImage: aKey [
	^ (self kindAt: aKey ifAbsent: [ ^ false ]) startsImage
]
