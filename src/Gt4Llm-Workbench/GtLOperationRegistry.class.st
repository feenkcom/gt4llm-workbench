"
I am the one list of implemented operation kinds: the queue gates submissions with me, the toolbar offers my toolbar actions, the Gates view and the state table list my kinds, the capacity counts my image starts. An operation that is not built yet is not in me.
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
	"A new registry; each workbench has its own, which its work sessions, gates, toolbar, queue and MCP tools read. It reads the registered kinds when asked, so a kind a client package adds later is in it."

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
		question: 'Which operations exist, in which states and on which conditions may each run, which does the toolbar offer, and which show their plan first in a menu (a plan that loses work does too)?';
		items: [ self kinds ];
		column: 'Operation'
			text: [ :each | each label ]
			width: 170;
		column: 'Gate' text: [ :each | each gateText ];
		column: 'Arguments'
			text: [ :each | each takesArguments ifTrue: [ 'yes' ] ifFalse: [ '' ] ]
			width: 80;
		column: 'Toolbar'
			text: [ :each | each isToolbarAction ifTrue: [ 'yes' ] ifFalse: [ '' ] ]
			width: 60;
		column: 'Plan first'
			text: [ :each | (each isDestructive or: [ each showsItsPlan ]) ifTrue: [ 'yes' ] ifFalse: [ '' ] ]
			width: 70;
		column: 'Starts an image'
			text: [ :each | each startsImage ifTrue: [ 'yes' ] ifFalse: [ '' ] ]
			width: 100
]

{ #category : 'initialization' }
GtLOperationRegistry >> initialize [
	super initialize.
	addedKinds := OrderedCollection new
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
GtLOperationRegistry >> startsImage: aKey [
	^ (self kindAt: aKey ifAbsent: [ ^ false ]) startsImage
]
