"
I find the class that reads a persisted typed record of a role.

{{gtMethod:GtLRecordTypes>>#recordFrom:role:}} reads a record: its class is the one subclass of {{gtClass:GtLTypedRecord}} in the role that names the record's type or an alias of it, or, for a record without a type, the class its class key names or the role's untyped root. A record no class reads, or that its class fails to read, of a newer type version or of a type that two classes name, is kept verbatim with the reason ({{gtClass:GtLUnresolvedRecord}}), never read as whichever class comes first.

My Types and Problems views list every name a record of a role can have and what is wrong with the declarations (a name two classes use, a type without a vendor.name namespace outside the packages named built in). {{gtMethod:GtLRecordTypes class>>#on:}} gives a registry of chosen classes, as examples use; I am made for one read, so there is no cache to forget when a class changes.
"
Class {
	#name : 'GtLRecordTypes',
	#superclass : 'Object',
	#instVars : [
		'classesByRole',
		'candidates',
		'builtInPackageNames'
	],
	#category : 'Gt4Llm-Operations-Records',
	#package : 'Gt4Llm-Operations',
	#tag : 'Records'
}

{ #category : 'instance creation' }
GtLRecordTypes class >> on: theClasses [
	"A registry of the given classes only: the subclasses of GtLTypedRecord are the default, examples give their own to show each problem."

	^ self new setCandidates: theClasses
]

{ #category : 'accessing' }
GtLRecordTypes class >> reservedKeys [
	"Keys of a typed record that no type may use for a parameter: class is what the record of a class without a type of its own names."

	^ #('type' 'typeVersion' 'class')
]

{ #category : 'accessing' }
GtLRecordTypes >> builtInPackageNames [
	"The packages whose classes may declare a type without a vendor.name namespace; none unless the caller names them."

	^ builtInPackageNames ifNil: [ #() ]
]

{ #category : 'initialization' }
GtLRecordTypes >> builtInPackageNames: theNames [
	builtInPackageNames := theNames asArray
]

{ #category : 'accessing' }
GtLRecordTypes >> candidates [
	^ candidates
		ifNil: [ candidates := GtLTypedRecord allSubclasses asArray ]
]

{ #category : 'resolving' }
GtLRecordTypes >> classFor: aDictionary role: aRole ifNone: aBlock [
	"aBlock takes the reason a record does not resolve."

	(aDictionary at: 'type' ifAbsent: [ nil ])
		ifNotNil: [ :aType | 
			| theClasses |
			theClasses := aRole
					ifNil: [ #() ]
					ifNotNil: [ self classesOfType: aType in: aRole ].
			theClasses size > 1 ifTrue: [ ^ aBlock value: #duplicateType ].
			^ theClasses
				ifEmpty: [ aBlock value: #unknownType ]
				ifNotEmpty: [ theClasses first ] ].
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
GtLRecordTypes >> classNamed: aName role: aRole ifNone: aBlock [
	"The record of a class without a type of its own names its class (GtLTypedRecord>>writtenDictionary): it reads back only while that class is loaded."

	| aClass |
	aClass := aName isString
			ifTrue: [ Smalltalk globals at: aName asSymbol ifAbsent: [ nil ] ]
			ifFalse: [ nil ].
	(aClass notNil
		and: [ aClass isClass and: [ aClass includesBehavior: GtLTypedRecord ] ])
		ifFalse: [ ^ aBlock value: #classMissing ].
	(aRole isNil or: [ aClass jsonRole = aRole ])
		ifFalse: [ ^ aBlock value: #otherRole ].
	^ aClass
]

{ #category : 'resolving' }
GtLRecordTypes >> classOfType: aType in: aRole [
	"The one class of aRole that names aType, or nil. A type that two classes name is refused: its record never reads as whichever class comes first."

	| theClasses |
	theClasses := self classesOfType: aType in: aRole.
	^ theClasses size = 1 ifTrue: [ theClasses first ] ifFalse: [ nil ]
]

{ #category : 'accessing' }
GtLRecordTypes >> classesIn: aRole [
	^ (classesByRole ifNil: [ classesByRole := Dictionary new ])
		at: aRole
		ifAbsentPut: [ (self candidates select: [ :each | each jsonRole = aRole ]) asArray ]
]

{ #category : 'resolving' }
GtLRecordTypes >> classesOfType: aType in: aRole [
	"Every class of aRole that names aType, as its type or as an alias."

	^ (self typedClassesIn: aRole)
		select: [ :each | each jsonType = aType or: [ each jsonTypeAliases includes: aType ] ]
]

{ #category : 'gt-extensions' }
GtLRecordTypes >> gtProblemsFor: aView [
	<gtView>
	^ aView list
		title: 'Problems';
		priority: 20;
		question: 'Can every persisted typed record be found again from its record: one type of its own, unique in its role?';
		items: [ self problems ifEmpty: [ #('none') ] ]
]

{ #category : 'gt-extensions' }
GtLRecordTypes >> gtTypesFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Types';
		priority: 10;
		question: 'Which name does each persisted typed record have in the files, and which older names does it still read?';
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
GtLRecordTypes >> isBuiltInClass: aClass [
	^ aClass package notNil
		and: [ self builtInPackageNames includes: aClass package name asString ]
]

{ #category : 'validating' }
GtLRecordTypes >> nameProblemsIn: aRole [
	"A name (type or alias) of two classes of a role, and a type without a vendor.name namespace of a class outside the built-in packages."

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
					((aName includes: $.) or: [ self isBuiltInClass: aClass ])
						ifFalse: [ theProblems
								add: aRole asString , ': ' , aClass name , ' is a client class: its type '
										, aName printString , ' needs a vendor.name namespace' ] ] ].
	^ theProblems asArray
]

{ #category : 'printing' }
GtLRecordTypes >> printOn: aStream [
	aStream
		nextPutAll: 'Record types of ';
		print: self roles size;
		nextPutAll: ' roles'
]

{ #category : 'validating' }
GtLRecordTypes >> problems [
	^ (self roles flatCollect: [ :each | self problemsIn: each ]) asArray
]

{ #category : 'validating' }
GtLRecordTypes >> problemsIn: aRole [
	^ (self rootProblemsIn: aRole) , (self nameProblemsIn: aRole)
		, (self untypedProblemsIn: aRole)
]

{ #category : 'resolving' }
GtLRecordTypes >> recordFrom: aDictionary role: aRole [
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
GtLRecordTypes >> roles [
	^ ((self candidates collect: [ :each | each jsonRole ])
		reject: [ :each | each isNil ]) asSet asSortedCollection asArray
]

{ #category : 'accessing' }
GtLRecordTypes >> rootOf: aRole [
	^ (self rootsOf: aRole)
		ifEmpty: [ nil ]
		ifNotEmpty: [ :theRoots | theRoots first ]
]

{ #category : 'validating' }
GtLRecordTypes >> rootProblemsIn: aRole [
	| theRoots |
	theRoots := self rootsOf: aRole.
	theRoots size > 1 ifFalse: [ ^ #() ].
	^ {aRole asString , ' is declared by several roots: '
			, (', ' join: (theRoots collect: [ :each | each name ]))}
]

{ #category : 'accessing' }
GtLRecordTypes >> rootsOf: aRole [
	^ (self classesIn: aRole) select: [ :each | each superclass jsonRole ~= aRole ]
]

{ #category : 'accessing' }
GtLRecordTypes >> rows [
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
GtLRecordTypes >> setCandidates: theClasses [
	candidates := theClasses asArray
]

{ #category : 'accessing' }
GtLRecordTypes >> typedClassesIn: aRole [
	^ (self classesIn: aRole) select: [ :each | each declaresOwnJsonType ]
]

{ #category : 'resolving' }
GtLRecordTypes >> unresolved: aDictionary role: aRole reason: aSymbol [
	"What stands for a record of aRole no class reads: its role's (GtLTypedRecord class>>#unresolvedRecord:), so an action read on either path is a GtLUnresolvedAction."

	| anUnresolved |
	anUnresolved := GtLUnresolvedRecord
			dictionary: aDictionary
			role: aRole
			reason: aSymbol.
	^ (self rootOf: aRole)
		ifNil: [ anUnresolved ]
		ifNotNil: [ :aRoot | aRoot unresolvedRecord: anUnresolved ]
]

{ #category : 'accessing' }
GtLRecordTypes >> untypedClassIn: aRole [
	"The class that reads a record without a type: the root of the role, when it is a kind of its own and declares no type."

	^ (self rootOf: aRole)
		ifNotNil: [ :aRoot | 
			(aRoot isAbstract not and: [ aRoot jsonType isNil ])
				ifTrue: [ aRoot ]
				ifFalse: [ nil ] ]
]

{ #category : 'validating' }
GtLRecordTypes >> untypedProblemsIn: aRole [
	^ ((self classesIn: aRole) collect: [ :each | each typeProblem ])
		reject: [ :each | each isNil ]
]
