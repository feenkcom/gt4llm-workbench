"
I find the class that reads a persisted strategy record of a role: among the subclasses of GtLWorkbenchStrategy that declare the role, by the record's type name or an alias, and by its class key for a class without a type of its own. A record no class reads, or that its class fails to read, is kept verbatim with the reason (GtLUnresolvedStrategy). I am built for one read, so there is no cache to invalidate when a class changes; how to evolve a type is the comment of GtLWorkbenchStrategy class>>#jsonType.
"
Class {
	#name : 'GtLStrategyTypes',
	#superclass : 'Object',
	#instVars : [
		'classesByRole',
		'candidates'
	],
	#category : 'Gt4Llm-Workbench-Session-Persistence',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'Persistence'
}

{ #category : 'instance creation' }
GtLStrategyTypes class >> on: theClasses [
	"A registry of the given classes only: the subclasses of GtLWorkbenchStrategy are the default, examples give their own to show each problem."

	^ self new setCandidates: theClasses
]

{ #category : 'accessing' }
GtLStrategyTypes class >> reservedKeys [
	"Keys of a strategy record that no strategy may use for a parameter: class is what the record of a class without a type of its own names."

	^ #('type' 'typeVersion' 'class')
]

{ #category : 'accessing' }
GtLStrategyTypes class >> workbenchPackageNames [
	^ #('Gt4Llm-Workbench' 'Gt4Llm-Workbench-Session')
]

{ #category : 'accessing' }
GtLStrategyTypes >> candidates [
	^ candidates
		ifNil: [ candidates := GtLWorkbenchStrategy allSubclasses asArray ]
]

{ #category : 'resolving' }
GtLStrategyTypes >> classFor: aDictionary role: aRole ifNone: aBlock [
	"aBlock takes the reason a record does not resolve."

	(aDictionary at: 'type' ifAbsent: [ nil ])
		ifNotNil: [ :aType | 
			^ (aRole ifNotNil: [ self classOfType: aType in: aRole ])
				ifNil: [ aBlock value: #unknownType ] ].
	(aDictionary at: 'class' ifAbsent: [ nil ])
		ifNotNil: [ :aName | 
			^ self
				classNamed: aName
				role: aRole
				ifNone: aBlock ].
	^ (aRole ifNotNil: [ self untypedClassIn: aRole ])
		ifNil: [ aBlock value: #noType ]
]

{ #category : 'resolving' }
GtLStrategyTypes >> classNamed: aName role: aRole ifNone: aBlock [
	"The record of a class without a type of its own names its class (GtLWorkbenchStrategy>>writtenDictionary): it reads back only while that class is loaded."

	| aClass |
	aClass := aName isString
			ifTrue: [ Smalltalk globals at: aName asSymbol ifAbsent: [ nil ] ]
			ifFalse: [ nil ].
	(aClass notNil
		and: [ aClass isClass and: [ aClass includesBehavior: GtLWorkbenchStrategy ] ])
		ifFalse: [ ^ aBlock value: #classMissing ].
	(aRole isNil or: [ aClass jsonRole = aRole ])
		ifFalse: [ ^ aBlock value: #otherRole ].
	^ aClass
]

{ #category : 'resolving' }
GtLStrategyTypes >> classOfType: aType in: aRole [
	| theClasses |
	theClasses := self typedClassesIn: aRole.
	^ theClasses
		detect: [ :each | each jsonType = aType ]
		ifNone: [ theClasses
				detect: [ :each | each jsonTypeAliases includes: aType ]
				ifNone: [ nil ] ]
]

{ #category : 'accessing' }
GtLStrategyTypes >> classesIn: aRole [
	^ (classesByRole ifNil: [ classesByRole := Dictionary new ])
		at: aRole
		ifAbsentPut: [ (self candidates select: [ :each | each jsonRole = aRole ]) asArray ]
]

{ #category : 'gt-extensions' }
GtLStrategyTypes >> gtProblemsFor: aView [
	<gtView>
	^ aView list
		title: 'Problems';
		priority: 20;
		question: 'Can every persisted strategy be found again from its record: one type of its own, unique in its role?';
		items: [ self problems ifEmpty: [ #('none') ] ]
]

{ #category : 'gt-extensions' }
GtLStrategyTypes >> gtTypesFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Types';
		priority: 10;
		question: 'Which name does each persisted strategy have in the files, and which older names does it still read?';
		items: [ self rows ];
		column: 'Role' text: [ :each | each key ];
		column: 'Type'
			text: [ :each | 
				each value jsonType
					ifNil: [ '(no type: the role''s only kind)' asRopedText foreground: Color gray ] ];
		column: 'Class' text: [ :each | each value name ];
		column: 'Aliases' text: [ :each | ', ' join: each value jsonTypeAliases ];
		column: 'Version'
			text: [ :each | each value jsonTypeVersion printString ]
			width: 60
]

{ #category : 'validating' }
GtLStrategyTypes >> isWorkbenchClass: aClass [
	^ aClass package notNil
		and: [ self class workbenchPackageNames includes: aClass package name asString ]
]

{ #category : 'validating' }
GtLStrategyTypes >> nameProblemsIn: aRole [
	"A name (type or alias) of two classes of a role, and a client type without a vendor.name namespace."

	| theProblems theNames |
	theProblems := OrderedCollection new.
	theNames := Dictionary new.
	(self typedClassesIn: aRole)
		do: [ :aClass | 
			{aClass jsonType} , aClass jsonTypeAliases
				do: [ :aName | 
					(theNames at: aName ifAbsent: [ nil ])
						ifNil: [ theNames at: aName put: aClass ]
						ifNotNil: [ :anOther | 
							theProblems
								add: aRole asString , ': ' , aName printString , ' names both ' , anOther name
										, ' and ' , aClass name ].
					((aName includes: $.) or: [ self isWorkbenchClass: aClass ])
						ifFalse: [ theProblems
								add: aRole asString , ': ' , aClass name , ' is a client class: its type '
										, aName printString , ' needs a vendor.name namespace' ] ] ].
	^ theProblems asArray
]

{ #category : 'printing' }
GtLStrategyTypes >> printOn: aStream [
	aStream
		nextPutAll: 'Strategy types of ';
		print: self roles size;
		nextPutAll: ' roles'
]

{ #category : 'validating' }
GtLStrategyTypes >> problems [
	^ (self roles flatCollect: [ :each | self problemsIn: each ]) asArray
]

{ #category : 'validating' }
GtLStrategyTypes >> problemsIn: aRole [
	^ (self rootProblemsIn: aRole) , (self nameProblemsIn: aRole)
		, (self untypedProblemsIn: aRole)
]

{ #category : 'accessing' }
GtLStrategyTypes >> roles [
	^ ((self candidates collect: [ :each | each jsonRole ])
		reject: [ :each | each isNil ]) asSet asSortedCollection asArray
]

{ #category : 'accessing' }
GtLStrategyTypes >> rootOf: aRole [
	^ (self rootsOf: aRole)
		ifEmpty: [ nil ]
		ifNotEmpty: [ :theRoots | theRoots first ]
]

{ #category : 'validating' }
GtLStrategyTypes >> rootProblemsIn: aRole [
	| theRoots |
	theRoots := self rootsOf: aRole.
	theRoots size > 1 ifFalse: [ ^ #() ].
	^ {aRole asString , ' is declared by several roots: '
			, (', ' join: (theRoots collect: [ :each | each name ]))}
]

{ #category : 'accessing' }
GtLStrategyTypes >> rootsOf: aRole [
	^ (self classesIn: aRole) select: [ :each | each superclass jsonRole ~= aRole ]
]

{ #category : 'accessing' }
GtLStrategyTypes >> rows [
	"One row per name a record of a role can have: the role's untyped root, then every type in alphabetical order."

	^ self roles
		flatCollect: [ :aRole | 
			((self untypedClassIn: aRole)
				ifNil: [ #() ]
				ifNotNil: [ :aRoot | {aRole -> aRoot} ])
				, (((self typedClassesIn: aRole)
						asSortedCollection: [ :a :b | a jsonType <= b jsonType ])
						collect: [ :each | aRole -> each ]) asArray ]
]

{ #category : 'initialization' }
GtLStrategyTypes >> setCandidates: theClasses [
	candidates := theClasses asArray
]

{ #category : 'resolving' }
GtLStrategyTypes >> strategyFrom: aDictionary role: aRole [
	"A record its class fails to read, a value of the wrong kind say, is kept verbatim with the reason (#unreadable), like a record of an unknown type."

	| aClass aReading |
	aDictionary ifNil: [ ^ nil ].
	aClass := self
			classFor: aDictionary
			role: aRole
			ifNone: [ :aReason | 
				^ self
					unresolved: aDictionary
					role: aRole
					reason: aReason ].
	(aDictionary at: 'typeVersion' ifAbsent: [ 1 ]) isInteger
		ifFalse: [ ^ self
				unresolved: aDictionary
				role: aRole
				reason: #unreadableTypeVersion ].
	aReading := aClass jsonTypeFormat read: aDictionary.
	aReading isNewer
		ifTrue: [ ^ self
				unresolved: aDictionary
				role: aRole
				reason: #newerTypeVersion ].
	^ [ aClass newFromSpecDictionary: aReading dictionary ]
		on: Error
		do: [ :anError | 
			(self
				unresolved: aDictionary
				role: aRole
				reason: #unreadable)
				readError: anError messageText;
				yourself ]
]

{ #category : 'accessing' }
GtLStrategyTypes >> typedClassesIn: aRole [
	^ (self classesIn: aRole) select: [ :each | each declaresOwnJsonType ]
]

{ #category : 'resolving' }
GtLStrategyTypes >> unresolved: aDictionary role: aRole reason: aSymbol [
	^ GtLUnresolvedStrategy
		dictionary: aDictionary
		role: aRole
		reason: aSymbol
]

{ #category : 'accessing' }
GtLStrategyTypes >> untypedClassIn: aRole [
	"The class that reads a record without a type: the root of the role, when it is a kind of its own and declares no type."

	^ (self rootOf: aRole)
		ifNotNil: [ :aRoot | 
			(aRoot isAbstract not and: [ aRoot jsonType isNil ])
				ifTrue: [ aRoot ]
				ifFalse: [ nil ] ]
]

{ #category : 'validating' }
GtLStrategyTypes >> untypedProblemsIn: aRole [
	^ ((self classesIn: aRole) collect: [ :each | each typeProblem ])
		reject: [ :each | each isNil ]
]
