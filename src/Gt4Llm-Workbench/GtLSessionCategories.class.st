"
I am the categories in which the user groups the work sessions of a workbench: an ordered list of names, the category of each session folder (by id), and which categories are folded in the Sessions list. I live in categories.json at the root, and only the lease holder's workbench changes me (GtLWorkbench>>#changeCategories:); a manager that may not write keeps its folds in memory instead. A file I cannot read leaves me empty with a read problem, and I never write over it. A work session without a category, or whose category was removed, is in Uncategorised.
"
Class {
	#name : 'GtLSessionCategories',
	#superclass : 'Object',
	#instVars : [
		'file',
		'names',
		'assignments',
		'readProblem',
		'jsonFile',
		'collapsed',
		'foldsInMemory'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'persistence' }
GtLSessionCategories class >> jsonFormat [
	<gtLJsonFormat: #durable>
	^ GtLFileFormat
		named: 'categories.json'
		version: 1
		migrations: #()
]

{ #category : 'instance creation' }
GtLSessionCategories class >> onFile: aFileReference [
	^ self new setFile: aFileReference
]

{ #category : 'accessing' }
GtLSessionCategories class >> uncategorised [
	^ 'Uncategorised'
]

{ #category : 'changing' }
GtLSessionCategories >> add: aName [
	(self problemsWithName: aName)
		ifNotEmpty: [ :theProblems | ^ self error: theProblems first ].
	names add: aName trimBoth.
	self save
]

{ #category : 'persistence' }
GtLSessionCategories >> asDictionary [
	^ OrderedDictionary new
		at: 'categories' put: names asArray;
		at: 'assignments' put: assignments;
		at: 'collapsed' put: (self existingNamesAmong: collapsed);
		yourself
]

{ #category : 'initialization' }
GtLSessionCategories >> beEmpty [
	names := OrderedCollection new.
	assignments := Dictionary new.
	collapsed := Set new
]

{ #category : 'initialization' }
GtLSessionCategories >> beUnreadable: anError [
	self beEmpty.
	readProblem := file basename , ' unreadable: ' , anError messageText asString
]

{ #category : 'accessing' }
GtLSessionCategories >> categoryOf: aWorkSession [
	^ (assignments at: aWorkSession name ifAbsent: [ nil ])
		ifNil: [ self class uncategorised ]
		ifNotNil: [ :aName | (names includes: aName) ifTrue: [ aName ] ifFalse: [ self class uncategorised ] ]
]

{ #category : 'accessing' }
GtLSessionCategories >> collapsedNames [
	"The folded categories of the Sessions list, Uncategorised included: the file's, or the ones a manager that may not write the file keeps in memory. A name whose category was removed is ignored."

	^ self existingNamesAmong: (foldsInMemory ifNil: [ collapsed ])
]

{ #category : 'accessing' }
GtLSessionCategories >> existingNamesAmong: theNames [
	^ (theNames
		select: [ :each | each = self class uncategorised or: [ names includes: each ] ])
		asSortedCollection asArray
]

{ #category : 'accessing' }
GtLSessionCategories >> file [
	^ file
]

{ #category : 'changing' }
GtLSessionCategories >> fold: aName collapsed: aBoolean [
	(aName = self class uncategorised or: [ names includes: aName ])
		ifFalse: [ ^ self error: 'there is no category ' , aName printString ].
	aBoolean
		ifTrue: [ collapsed add: aName ]
		ifFalse: [ collapsed remove: aName ifAbsent: [ nil ] ].
	self save
]

{ #category : 'initialization' }
GtLSessionCategories >> foldsInMemory: aSetOrNil [
	"The folds of a manager that may not write the file: shown instead of the file's, never written."

	foldsInMemory := aSetOrNil
]

{ #category : 'changing' }
GtLSessionCategories >> forget: aSessionName [
	"A deleted work session leaves no assignment: a later one of the same folder name starts in Uncategorised."

	(assignments includesKey: aSessionName) ifFalse: [ ^ self ].
	assignments removeKey: aSessionName.
	self save
]

{ #category : 'accessing' }
GtLSessionCategories >> groupsOf: theWorkSessions [
	"Every category, also an empty one, in its order; Uncategorised last."

	^ names asArray , {self class uncategorised}
		collect: [ :aName | 
			aName
				-> (theWorkSessions select: [ :each | (self categoryOf: each) = aName ]) asArray ]
]

{ #category : 'views' }
GtLSessionCategories >> gtCategoriesFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Categories';
		priority: 10;
		question: 'Which categories are there, which sessions did the user put into each, and which are folded in the Sessions list?';
		items: [ names , {self class uncategorised} ];
		column: 'Category' text: [ :each | each ];
		column: 'Sessions'
			text: [ :each | 
				', '
					join: (assignments keys select: [ :aSession | (assignments at: aSession) = each ])
							sorted ];
		column: 'Folded'
			text: [ :each | (self isCollapsed: each) ifTrue: [ 'folded' ] ifFalse: [ '' ] ]
			width: 60
]

{ #category : 'accessing' }
GtLSessionCategories >> isCollapsed: aName [
	^ self collapsedNames includes: aName
]

{ #category : 'testing' }
GtLSessionCategories >> isListOfNames: anObject [
	^ anObject isArray and: [ anObject allSatisfy: [ :each | each isString ] ]
]

{ #category : 'accessing' }
GtLSessionCategories >> names [
	^ names copy
]

{ #category : 'printing' }
GtLSessionCategories >> printOn: aStream [
	aStream
		nextPutAll: 'Categories ';
		print: names asArray
]

{ #category : 'accessing' }
GtLSessionCategories >> problemsWithName: aName [
	| theProblems aTrimmedName |
	theProblems := OrderedCollection new.
	aTrimmedName := aName ifNil: [ '' ] ifNotNil: [ aName trimBoth ].
	aTrimmedName isEmpty ifTrue: [ theProblems add: 'a category needs a name' ].
	aTrimmedName = self class uncategorised
		ifTrue: [ theProblems add: 'Uncategorised is where sessions without a category are' ].
	(names includes: aTrimmedName)
		ifTrue: [ theProblems
				add: 'there is a category ' , aTrimmedName printString , ' already' ].
	^ theProblems
]

{ #category : 'changing' }
GtLSessionCategories >> put: aWorkSession into: aName [
	aName = self class uncategorised
		ifTrue: [ assignments removeKey: aWorkSession name ifAbsent: [ nil ] ]
		ifFalse: [ (names includes: aName)
				ifFalse: [ ^ self error: 'there is no category ' , aName printString ].
			assignments at: aWorkSession name put: aName ].
	self save
]

{ #category : 'persistence' }
GtLSessionCategories >> readFrom: aDictionary [
	"aDictionary is in the current format; the keys of a newer workbench stay in the file's reading and are written back. collapsed is an additive key of format 1 and only state of the Sessions list: absent, null or not a list of names, nothing is folded, and the next write writes a list."

	| theNames theAssignments theCollapsed |
	theNames := aDictionary at: 'categories' ifAbsent: [ #() ].
	theAssignments := aDictionary at: 'assignments' ifAbsent: [ Dictionary new ].
	theCollapsed := aDictionary at: 'collapsed' ifAbsent: [ nil ].
	(self isListOfNames: theNames)
		ifFalse: [ ^ self error: '"categories" is not a list of names' ].
	theAssignments isDictionary
		ifFalse: [ ^ self error: '"assignments" is not an object' ].
	names := theNames asOrderedCollection.
	assignments := theAssignments asDictionary.
	collapsed := (self isListOfNames: theCollapsed)
			ifTrue: [ theCollapsed asSet ]
			ifFalse: [ Set new ]
]

{ #category : 'accessing' }
GtLSessionCategories >> readProblem [
	"Nil when the file was read or does not exist; then the categories may be written. A file that is unreadable or of a newer workbench is never written over."

	^ readProblem ifNil: [ jsonFile readProblem ]
]

{ #category : 'changing' }
GtLSessionCategories >> remove: aName [
	"Its sessions go to Uncategorised."

	(names includes: aName)
		ifFalse: [ ^ self error: 'there is no category ' , aName printString ].
	names remove: aName.
	(assignments keys select: [ :each | (assignments at: each) = aName ])
		do: [ :each | assignments removeKey: each ].
	self save
]

{ #category : 'changing' }
GtLSessionCategories >> rename: anOldName to: aNewName [
	| aTrimmedName |
	(names includes: anOldName)
		ifFalse: [ ^ self error: 'there is no category ' , anOldName printString ].
	(self problemsWithName: aNewName)
		ifNotEmpty: [ :theProblems | ^ self error: theProblems first ].
	aTrimmedName := aNewName trimBoth.
	names at: (names indexOf: anOldName) put: aTrimmedName.
	(collapsed includes: anOldName)
		ifTrue: [ collapsed
				remove: anOldName;
				add: aTrimmedName ].
	assignments
		keysAndValuesDo: [ :aSession :aName | aName = anOldName ifTrue: [ assignments at: aSession put: aTrimmedName ] ].
	self save
]

{ #category : 'persistence' }
GtLSessionCategories >> save [
	self readProblem
		ifNotNil: [ :aProblem | ^ self error: 'not written over: ' , aProblem ].
	jsonFile write: self asDictionary
]

{ #category : 'initialization' }
GtLSessionCategories >> setFile: aFileReference [
	file := aFileReference.
	jsonFile := GtLJsonFile on: file format: self class jsonFormat.
	self beEmpty.
	file exists ifFalse: [ ^ self ].
	[ self readFrom: jsonFile read dictionary ]
		on: Error
		do: [ :anError | self beUnreadable: anError ]
]
