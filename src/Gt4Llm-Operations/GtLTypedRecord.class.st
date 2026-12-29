"
I am a record that persists as its type and parameters, so that it reads back in another version of the code.

The records of a client's own classes read back the same way. My type is a stable name within my role ({{gtMethod:GtLTypedRecord class>>#jsonType}}), never my class name, so a class can be renamed without touching the files. Each persisted hierarchy is a subclass of mine that declares its role ({{gtMethod:GtLTypedRecord class>>#jsonRole}}); {{gtClass:GtLAction}} is the one of the operation core. A record validates itself ({{gtMethod:GtLTypedRecord>>#problemsFor:}}) and keeps the keys it reads but does not write ({{gtClass:TGtLKeepsUnknownKeys}}), so a key of a newer version survives a read and a write.

How a record evolves is the comment of {{gtMethod:GtLTypedRecord class>>#jsonType}}: a shape that changes raises the type version, with the reading of the older version in the same change, and a renamed type reads its earlier records unresolved. A class without a type of its own writes its class name, which reads back only while that class is loaded ({{gtMethod:GtLTypedRecord class>>#typeProblem}}). {{gtClass:GtLRecordTypes}} finds the class that reads a record; a record no class reads becomes a {{gtClass:GtLUnresolvedRecord}}, which keeps it unchanged.
"
Class {
	#name : 'GtLTypedRecord',
	#superclass : 'Object',
	#traits : 'TGtLKeepsUnknownKeys',
	#classTraits : 'TGtLKeepsUnknownKeys classTrait',
	#category : 'Gt4Llm-Operations-Records',
	#package : 'Gt4Llm-Operations',
	#tag : 'Records'
}

{ #category : 'instance creation' }
GtLTypedRecord class >> allFromSpecDictionaries: aCollection [
	^ self allFromSpecDictionaries: aCollection role: self jsonRole
]

{ #category : 'instance creation' }
GtLTypedRecord class >> allFromSpecDictionaries: aCollection role: aRole [
	| theTypes |
	theTypes := GtLRecordTypes new.
	^ (aCollection ifNil: [ #() ])
		collect: [ :each | theTypes recordFrom: each role: aRole ]
		as: OrderedCollection
]

{ #category : 'persistence' }
GtLTypedRecord class >> declaresOwnJsonType [
	"True when I declare my type myself: a type I inherit names my superclass, and my records would read back as it."

	^ (self class includesSelector: #jsonType) and: [ self jsonType notNil ]
]

{ #category : 'instance creation' }
GtLTypedRecord class >> fromSpecDictionary: aDictionary [
	^ self fromSpecDictionary: aDictionary role: self jsonRole
]

{ #category : 'instance creation' }
GtLTypedRecord class >> fromSpecDictionary: aDictionary role: aRole [
	^ GtLRecordTypes new recordFrom: aDictionary role: aRole
]

{ #category : 'testing' }
GtLTypedRecord class >> isOfferedOnlyInExamples [
	"A class that exists only for the examples: a client's form offers it only where it is named."

	^ false
]

{ #category : 'persistence' }
GtLTypedRecord class >> isUntypedRoot [
	"True for the root of a role whose records carry no type: a record without a type reads as me."

	^ self jsonRole notNil
		and: [ self superclass jsonRole ~= self jsonRole
				and: [ self isAbstract not and: [ self jsonType isNil ] ] ]
]

{ #category : 'persistence' }
GtLTypedRecord class >> jsonRole [
	"The role of my records in the files, a symbol the root of each persisted hierarchy declares once; nil for typed records that are never persisted."

	^ nil
]

{ #category : 'persistence' }
GtLTypedRecord class >> jsonType [
	"My stable name in the files, declared on each concrete class of a role and never derived from the class name; nil for the root of a role whose records carry no type. A change of a record's shape raises jsonTypeVersion and reads the older version in the same change."

	^ nil
]

{ #category : 'persistence' }
GtLTypedRecord class >> jsonTypeFormat [
	^ (GtLFileFormat
		named: self jsonRole asString , ' ' , (self jsonType ifNil: [ self name ])
		version: self jsonTypeVersion)
		versionKey: 'typeVersion';
		yourself
]

{ #category : 'persistence' }
GtLTypedRecord class >> jsonTypeVersion [
	^ 1
]

{ #category : 'instance creation' }
GtLTypedRecord class >> newFromSpecDictionary: aDictionary [
	^ self new
		readSpecParameters: aDictionary;
		keepUnknownKeysOf: aDictionary;
		yourself
]

{ #category : 'persistence' }
GtLTypedRecord class >> typeProblem [
	"Why my records are fragile, or nil: a persisted class that declares no type of its own is written by its class name, which reads back only while I am loaded under that name."

	(self jsonRole isNil
		or: [ self isAbstract or: [ self declaresOwnJsonType or: [ self isUntypedRoot ] ] ])
		ifTrue: [ ^ nil ].
	^ self name asString , ' declares no ' , self jsonRole asString
		, ' type of its own: its records name its class'
]

{ #category : 'reading' }
GtLTypedRecord class >> unresolvedRecord: anUnresolvedRecord [
	"What stands for a record of my role that no class reads: anUnresolvedRecord itself, unless my role's records must be of its kind (GtLAction class>>#unresolvedRecord:)."

	^ anUnresolvedRecord
]

{ #category : 'converting' }
GtLTypedRecord >> asSpecDictionary [
	^ self withUnknownKeys: self writtenDictionary
]

{ #category : 'private - reading' }
GtLTypedRecord >> boolean: aKey in: aDictionary [
	^ (aDictionary at: aKey ifAbsent: [ nil ])
		ifNotNil: [ :aValue | 
			(aValue == true or: [ aValue == false ])
				ifTrue: [ aValue ]
				ifFalse: [ self error: aKey , ' is not a boolean: ' , aValue printString ] ]
]

{ #category : 'testing' }
GtLTypedRecord >> isResolved [
	^ true
]

{ #category : 'accessing' }
GtLTypedRecord >> jsonType [
	^ self class declaresOwnJsonType
		ifTrue: [ self class jsonType ]
		ifFalse: [ nil ]
]

{ #category : 'converting' }
GtLTypedRecord >> keysReadButNotWritten [
	^ GtLRecordTypes reservedKeys
]

{ #category : 'accessing' }
GtLTypedRecord >> label [
	^ self class name asString
]

{ #category : 'printing' }
GtLTypedRecord >> printOn: aStream [
	aStream nextPutAll: self label
]

{ #category : 'validating' }
GtLTypedRecord >> problemsFor: aContext [
	^ #()
]

{ #category : 'converting' }
GtLTypedRecord >> readSpecParameters: aDictionary [
	
]

{ #category : 'accessing' }
GtLTypedRecord >> roleName [
	^ self class jsonRole ifNil: [ '' ] ifNotNil: [ :aRole | aRole asString ]
]

{ #category : 'copying' }
GtLTypedRecord >> specCopy [
	"A copy through my record, as a descriptor read gives it: nothing of mine is shared."

	^ self class fromSpecDictionary: self asSpecDictionary
]

{ #category : 'private - reading' }
GtLTypedRecord >> string: aKey in: aDictionary [
	"The value under aKey, nil when absent; a value of another kind makes the record unreadable (GtLRecordTypes>>recordFrom:role:)."

	^ (aDictionary at: aKey ifAbsent: [ nil ])
		ifNotNil: [ :aValue | 
			aValue isString
				ifTrue: [ aValue ]
				ifFalse: [ self error: aKey , ' is not a string: ' , aValue printString ] ]
]

{ #category : 'private - reading' }
GtLTypedRecord >> strings: aKey in: aDictionary [
	^ (aDictionary at: aKey ifAbsent: [ nil ])
		ifNotNil: [ :aValue | 
			(aValue isArray and: [ aValue allSatisfy: [ :each | each isString ] ])
				ifTrue: [ aValue ]
				ifFalse: [ self error: aKey , ' is not a list of strings: ' , aValue printString ] ]
]

{ #category : 'accessing' }
GtLTypedRecord >> subRecords [
	"The typed records I hold in my own parameters (a copy plan, pre-copy hooks): the spec's unresolved check reaches them too."

	^ #()
]

{ #category : 'private - reading' }
GtLTypedRecord >> time: aKey in: aDictionary [
	^ (self string: aKey in: aDictionary)
		ifNotNil: [ :aString | 
			[ DateAndTime fromString: aString ]
				on: Error
				do: [ :anError | self error: aKey , ' is not a time: ' , aString printString ] ]
]

{ #category : 'validating' }
GtLTypedRecord >> typeProblem [
	^ self class typeProblem
]

{ #category : 'accessing' }
GtLTypedRecord >> withAllSubRecords [
	^ (OrderedCollection with: self)
		addAll: (self subRecords flatCollect: [ :each | each withAllSubRecords ]);
		yourself
]

{ #category : 'converting' }
GtLTypedRecord >> writeIdentityTo: aDictionary [
	"My own type; nothing for the root of a role without types; otherwise my class name, which GtLRecordTypes resolves while I am loaded (typeProblem)."

	self class declaresOwnJsonType
		ifTrue: [ ^ aDictionary at: 'type' put: self class jsonType ].
	(self class jsonRole isNil or: [ self class isUntypedRoot ]) ifTrue: [ ^ self ].
	aDictionary at: 'class' put: self class name asString
]

{ #category : 'converting' }
GtLTypedRecord >> writeSpecParametersTo: aDictionary [
	
]

{ #category : 'converting' }
GtLTypedRecord >> writtenDictionary [
	"My record without the keys I keep for others: how I am found again, then my parameters."

	| aDictionary |
	aDictionary := OrderedDictionary new.
	self writeIdentityTo: aDictionary.
	self class jsonTypeVersion > 1
		ifTrue: [ aDictionary at: 'typeVersion' put: self class jsonTypeVersion ].
	self writeSpecParametersTo: aDictionary.
	^ aDictionary
]
