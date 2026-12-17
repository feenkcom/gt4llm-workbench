"
I am a part of a work session spec that persists as a record of my type and my parameters, so that a spec reads back in another version of the workbench and with a client's strategies; my type is a stable name within my role, never my class name. Each strategy of a profile (image source, startup steps, services, agent kind, launch mode, ...) is one of my subclasses: it validates itself (problemsFor:), adds its own steps, and keeps the keys of its record that it does not write (TGtLKeepsUnknownKeys). A class without a type of its own writes its class name, which reads back only while that class is loaded, and a record no class reads becomes a GtLUnresolvedStrategy that keeps it unchanged. The comment of GtLWorkbenchStrategy class>>#jsonType says how to rename a type or version a record.
"
Class {
	#name : 'GtLWorkbenchStrategy',
	#superclass : 'Object',
	#traits : 'TGtLKeepsUnknownKeys',
	#classTraits : 'TGtLKeepsUnknownKeys classTrait',
	#category : 'Gt4Llm-Workbench-Session-Model',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'Model'
}

{ #category : 'instance creation' }
GtLWorkbenchStrategy class >> allFromSpecDictionaries: aCollection [
	^ self allFromSpecDictionaries: aCollection role: self jsonRole
]

{ #category : 'instance creation' }
GtLWorkbenchStrategy class >> allFromSpecDictionaries: aCollection role: aRole [
	| theTypes |
	theTypes := GtLStrategyTypes new.
	^ (aCollection ifNil: [ #() ])
		collect: [ :each | theTypes strategyFrom: each role: aRole ]
		as: OrderedCollection
]

{ #category : 'persistence' }
GtLWorkbenchStrategy class >> declaresOwnJsonType [
	"True when I declare my type myself: a type I inherit names my superclass, and my records would read back as it."

	^ (self class includesSelector: #jsonType) and: [ self jsonType notNil ]
]

{ #category : 'instance creation' }
GtLWorkbenchStrategy class >> fromSpecDictionary: aDictionary [
	^ self fromSpecDictionary: aDictionary role: self jsonRole
]

{ #category : 'instance creation' }
GtLWorkbenchStrategy class >> fromSpecDictionary: aDictionary role: aRole [
	^ GtLStrategyTypes new strategyFrom: aDictionary role: aRole
]

{ #category : 'testing' }
GtLWorkbenchStrategy class >> isOfferedOnlyInExamples [
	"A class that exists only for the examples: the New session form offers it only on the workbenches that name it (GtLWorkbench>>offersFormChoiceClass:)."

	^ false
]

{ #category : 'persistence' }
GtLWorkbenchStrategy class >> isUntypedRoot [
	"True for the root of a role whose records carry no type: a record without a type reads as me."

	^ self jsonRole notNil
		and: [ self superclass jsonRole ~= self jsonRole
				and: [ self isAbstract not and: [ self jsonType isNil ] ] ]
]

{ #category : 'persistence' }
GtLWorkbenchStrategy class >> jsonRole [
	"The role of my records in the files, a symbol the root of each persisted hierarchy declares once; nil for strategies that are never persisted."

	^ nil
]

{ #category : 'persistence' }
GtLWorkbenchStrategy class >> jsonType [
	"My stable name in the files, declared on each concrete class of a role and never derived from the class name; nil for the root of a role whose records carry no type. To evolve a persisted strategy: renaming its class needs nothing; renaming its type keeps the old name in jsonTypeAliases; changing its record's shape raises jsonTypeVersion and adds a step to jsonTypeMigrations (a step sees only the record, so a key that moves to another object needs a step of the file's format instead); a new class declares its own type in its role (vendor.name for a client), since a class without one is written by its class name (typeProblem)."

	^ nil
]

{ #category : 'persistence' }
GtLWorkbenchStrategy class >> jsonTypeAliases [
	"Older type names I still read, after a rename or a merge with the same shape."

	^ #()
]

{ #category : 'persistence' }
GtLWorkbenchStrategy class >> jsonTypeFormat [
	^ (GtLFileFormat
		named: self jsonRole asString , ' ' , (self jsonType ifNil: [ self name ])
		version: self jsonTypeVersion
		migrations: self jsonTypeMigrations)
		versionKey: 'typeVersion';
		yourself
]

{ #category : 'persistence' }
GtLWorkbenchStrategy class >> jsonTypeMigrations [
	"The steps that bring my older records to jsonTypeVersion: a client changes its own records without a workbench file version."

	^ #()
]

{ #category : 'persistence' }
GtLWorkbenchStrategy class >> jsonTypeVersion [
	^ 1
]

{ #category : 'instance creation' }
GtLWorkbenchStrategy class >> newFromSpecDictionary: aDictionary [
	^ self new
		readSpecParameters: aDictionary;
		keepUnknownKeysOf: aDictionary;
		yourself
]

{ #category : 'persistence' }
GtLWorkbenchStrategy class >> typeProblem [
	"Why my records are fragile, or nil: a persisted class that declares no type of its own is written by its class name, which reads back only while I am loaded under that name."

	(self jsonRole isNil
		or: [ self isAbstract or: [ self declaresOwnJsonType or: [ self isUntypedRoot ] ] ])
		ifTrue: [ ^ nil ].
	^ self name asString , ' declares no ' , self jsonRole asString
		, ' type of its own: its records name its class'
]

{ #category : 'testing' }
GtLWorkbenchStrategy >> appliesSentChanges [
	"Answers true for the image-side step that replays the files recorded in changes/sent.json (GtLApplySentChangesStep)."

	^ false
]

{ #category : 'converting' }
GtLWorkbenchStrategy >> asSpecDictionary [
	^ self withUnknownKeys: self writtenDictionary
]

{ #category : 'private - reading' }
GtLWorkbenchStrategy >> boolean: aKey in: aDictionary [
	^ (aDictionary at: aKey ifAbsent: [ nil ])
		ifNotNil: [ :aValue | 
			(aValue == true or: [ aValue == false ])
				ifTrue: [ aValue ]
				ifFalse: [ self error: aKey , ' is not a boolean: ' , aValue printString ] ]
]

{ #category : 'testing' }
GtLWorkbenchStrategy >> isAgentConfigurationStep [
	"Answers true for an image-side step that writes into the agent folder (GtLWriteAgentConfigurationStep)."

	^ false
]

{ #category : 'testing' }
GtLWorkbenchStrategy >> isResolved [
	^ true
]

{ #category : 'accessing' }
GtLWorkbenchStrategy >> jsonType [
	^ self class declaresOwnJsonType
		ifTrue: [ self class jsonType ]
		ifFalse: [ nil ]
]

{ #category : 'converting' }
GtLWorkbenchStrategy >> keysReadButNotWritten [
	^ GtLStrategyTypes reservedKeys
]

{ #category : 'accessing' }
GtLWorkbenchStrategy >> label [
	^ self class name asString
]

{ #category : 'printing' }
GtLWorkbenchStrategy >> printOn: aStream [
	aStream nextPutAll: self label
]

{ #category : 'validating' }
GtLWorkbenchStrategy >> problemsFor: aContext [
	^ #()
]

{ #category : 'converting' }
GtLWorkbenchStrategy >> readSpecParameters: aDictionary [
	
]

{ #category : 'accessing' }
GtLWorkbenchStrategy >> roleName [
	^ self class jsonRole ifNil: [ '' ] ifNotNil: [ :aRole | aRole asString ]
]

{ #category : 'copying' }
GtLWorkbenchStrategy >> specCopy [
	"A copy through my record, as a descriptor read gives it: nothing of mine is shared."

	^ self class fromSpecDictionary: self asSpecDictionary
]

{ #category : 'private - reading' }
GtLWorkbenchStrategy >> string: aKey in: aDictionary [
	"The value under aKey, nil when absent; a value of another kind makes the record unreadable (GtLStrategyTypes>>strategyFrom:role:)."

	^ (aDictionary at: aKey ifAbsent: [ nil ])
		ifNotNil: [ :aValue | 
			aValue isString
				ifTrue: [ aValue ]
				ifFalse: [ self error: aKey , ' is not a string: ' , aValue printString ] ]
]

{ #category : 'private - reading' }
GtLWorkbenchStrategy >> strings: aKey in: aDictionary [
	^ (aDictionary at: aKey ifAbsent: [ nil ])
		ifNotNil: [ :aValue | 
			(aValue isArray and: [ aValue allSatisfy: [ :each | each isString ] ])
				ifTrue: [ aValue ]
				ifFalse: [ self error: aKey , ' is not a list of strings: ' , aValue printString ] ]
]

{ #category : 'accessing' }
GtLWorkbenchStrategy >> subStrategies [
	"The strategies I hold in my own parameters (a copy plan, pre-copy hooks): the spec's unresolved check reaches them too."

	^ #()
]

{ #category : 'private - reading' }
GtLWorkbenchStrategy >> time: aKey in: aDictionary [
	^ (self string: aKey in: aDictionary)
		ifNotNil: [ :aString | 
			[ DateAndTime fromString: aString ]
				on: Error
				do: [ :anError | self error: aKey , ' is not a time: ' , aString printString ] ]
]

{ #category : 'validating' }
GtLWorkbenchStrategy >> typeProblem [
	^ self class typeProblem
]

{ #category : 'accessing' }
GtLWorkbenchStrategy >> withAllSubStrategies [
	^ (OrderedCollection with: self)
		addAll: (self subStrategies flatCollect: [ :each | each withAllSubStrategies ]);
		yourself
]

{ #category : 'converting' }
GtLWorkbenchStrategy >> writeIdentityTo: aDictionary [
	"My own type; nothing for the root of a role without types; otherwise my class name, which GtLStrategyTypes resolves while I am loaded (typeProblem)."

	self class declaresOwnJsonType
		ifTrue: [ ^ aDictionary at: 'type' put: self class jsonType ].
	(self class jsonRole isNil or: [ self class isUntypedRoot ]) ifTrue: [ ^ self ].
	aDictionary at: 'class' put: self class name asString
]

{ #category : 'converting' }
GtLWorkbenchStrategy >> writeSpecParametersTo: aDictionary [
	
]

{ #category : 'testing' }
GtLWorkbenchStrategy >> writesBuiltInConfiguration [
	"Answers true for a step, or the writer of a step, that writes the workbench's built-in configuration (hooks, settings keys, parts) in the session image."

	^ false
]

{ #category : 'converting' }
GtLWorkbenchStrategy >> writtenDictionary [
	"My record without the keys I keep for others: how I am found again, then my parameters."

	| aDictionary |
	aDictionary := OrderedDictionary new.
	self writeIdentityTo: aDictionary.
	self class jsonTypeVersion > 1
		ifTrue: [ aDictionary at: 'typeVersion' put: self class jsonTypeVersion ].
	self writeSpecParametersTo: aDictionary.
	^ aDictionary
]
