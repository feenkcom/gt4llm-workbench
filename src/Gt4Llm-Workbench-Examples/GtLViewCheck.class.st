"
A view check opens every `<gtView>` and `<gtClassView>` of the workbench packages on the objects that examples answer and keeps what each view did on each object ({{gtClass:GtLViewCheckResult}}): it showed something, it showed nothing, it failed with its error, or no object of its class was found.

It walks from all the answers at once, breadth first, through the slots of workbench objects and through collections, up to {{gtMethod:GtLViewCheck>>#depthLimit}} steps ({{gtMethod:GtLViewCheck>>#walk}}), and keeps every workbench object it reaches. Each object is so reached at its shortest distance from an answer, what is kept does not depend on the order in which a set or a dictionary gives its parts, and the failed and broken states that some fixtures give reach the views too. A view is opened on an object only when the object's class uses that very method, so an overridden view is checked on the subclass that keeps it. A view of a class side opens on the class.

On every object a view's content is read as a person would see it ({{gtMethod:GtLViewCheck>>#read:into:}}): every row up to {{gtMethod:GtLViewCheck>>#rowLimit}}, the columns, the children of a tree up to {{gtMethod:GtLViewCheck>>#treeDepthLimit}} levels, what a click sends, a text, and the announcers its updates listen to ({{gtMethod:GtLViewCheck>>#readUpdatesOf:}}); an error in any of them is the view's failure. A view whose content reading cannot see (a stencil, a painting) is also rendered on every object; the others on the first object of each class, and on every object after {{gtMethod:GtLViewCheck>>#renderEverything}}, at about 40 ms a view. A view empty on every object ({{gtMethod:GtLViewCheck>>#emptyViews}}) and a class no object reaches ({{gtMethod:GtLViewCheck>>#notReachedClasses}}) have views of their own.

{{gtClass:GtLViewCheckExamples}} runs me on the answers of its fixtures, on demand during development ({{gtMethod:GtLViewCheckExamples>>#checkEveryView}}).
"
Class {
	#name : 'GtLViewCheck',
	#superclass : 'Object',
	#instVars : [
		'packageNames',
		'roots',
		'objects',
		'visited',
		'results',
		'rendersEverything'
	],
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'checking' }
GtLViewCheck >> check [
	"Opens and reads every view on every object kept of a class that uses it. It renders it there too when reading cannot see what it shows (a stencil, a painting), and otherwise on the first object of each such class (every object after renderEverything)."

	| aPrevious |
	self walk.
	results := OrderedCollection new.
	self viewMethods
		do: [ :aMethod | 
			| theObjects |
			theObjects := self objectsFor: aMethod.
			theObjects isEmpty
				ifTrue: [ results add: (GtLViewCheckResult view: aMethod object: nil) ]
				ifFalse: [ aPrevious := nil.
					theObjects
						do: [ :anObject | 
							results
								add: (self
										resultOf: aMethod
										on: anObject
										isFirstOfItsClass: anObject class ~~ aPrevious).
							aPrevious := anObject class ] ] ]
]

{ #category : 'accessing' }
GtLViewCheck >> checkedMethods [
	^ (results select: [ :each | each hasObject ])
		collect: [ :each | each view ]
		as: IdentitySet
]

{ #category : 'collecting' }
GtLViewCheck >> collectFrom: anObject [
	"Adds an answer of an example to the objects the walk starts from; the walk itself runs once, from all of them together, when the check runs."

	roots add: anObject
]

{ #category : 'accessing' }
GtLViewCheck >> depthLimit [
	^ 8
]

{ #category : 'accessing' }
GtLViewCheck >> emptyViews [
	"The views that showed nothing on every object they opened on: no fixture gives them anything to show."

	^ (self checkedMethods
		select: [ :aMethod | 
			(results select: [ :each | each view == aMethod and: [ each hasObject ] ])
				allSatisfy: [ :each | each isEmpty ] ]) asArray
		sorted: [ :a :b | a printString < b printString ]
]

{ #category : 'accessing' }
GtLViewCheck >> failures [
	^ results select: [ :each | each isFailed ]
]

{ #category : 'accessing' }
GtLViewCheck >> failuresText [
	^ String
		streamContents: [ :aStream | 
			self failures
				do: [ :each | 
					aStream
						nextPutAll: each view printString;
						nextPutAll: ' on ';
						nextPutAll: each object class name;
						nextPutAll: ': ';
						nextPutAll: each problem ]
				separatedBy: [ aStream nextPutAll: '; ' ] ]
]

{ #category : 'checking' }
GtLViewCheck >> forwardedViewOf: aView [
	| aForwarded |
	aForwarded := aView.
	10
		timesRepeat: [ (aForwarded respondsTo: #computeForwardedView)
				ifTrue: [ aForwarded := aForwarded computeForwardedView ] ].
	^ aForwarded
]

{ #category : 'views' }
GtLViewCheck >> gtClassesFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Objects';
		priority: 10;
		question: 'Which workbench classes did the walk reach, and how many objects of each does it keep?';
		items: [ objects keys asArray sorted: [ :a :b | a name < b name ] ];
		column: 'Class' text: [ :each | each name ];
		column: 'Kept'
			text: [ :each | (objects at: each) size ]
			width: 60;
		send: [ :each | objects at: each ]
]

{ #category : 'views' }
GtLViewCheck >> gtEmptyViewsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Empty';
		priority: 15;
		question: 'Which views showed nothing on every object the fixtures gave them, so that they are opened but not really checked?';
		items: [ self emptyViews ];
		column: 'View' text: [ :each | each printString ];
		column: 'Objects'
			text: [ :each | results count: [ :aResult | aResult view == each ] ]
			width: 70
]

{ #category : 'views' }
GtLViewCheck >> gtNotReachedFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Not reached';
		priority: 20;
		question: 'Which classes with views does no fixture reach, so that their views are never opened?';
		items: [ self notReachedClasses ];
		column: 'Class' text: [ :each | each name ];
		column: 'Views'
			text: [ :each | self notOpened count: [ :aMethod | aMethod methodClass instanceSide == each ] ]
			width: 60
]

{ #category : 'views' }
GtLViewCheck >> gtResultsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Views';
		priority: 5;
		question: 'Which views of the workbench opened on which object, which failed and why, which showed nothing, and which found no object to open on?';
		items: [ (self failures , self opened , (results reject: [ :each | each hasObject ]))
				asArray ];
		column: 'View' text: [ :each | each view printString ];
		column: 'Object'
			text: [ :each | each object ifNil: [ 'no object' ] ifNotNil: [ :anObject | anObject class name ] ];
		column: 'Result' text: [ :each | each resultText ];
		send: [ :each | each object ifNil: [ each view ] ]
]

{ #category : 'checking' }
GtLViewCheck >> hasChildren: aView [
	^ (aView respondsTo: #childrenBuilder) and: [ aView childrenBuilder notNil ]
]

{ #category : 'initialization' }
GtLViewCheck >> initialize [
	super initialize.
	packageNames := (GtLWorkbenchPackages baselinePackageSpecs
			collect: [ :each | each name ]) asArray , #('BaselineOfGt4LlmWorkbench').
	roots := OrderedCollection new.
	objects := Dictionary new.
	visited := IdentitySet new.
	results := OrderedCollection new.
	rendersEverything := false
]

{ #category : 'private' }
GtLViewCheck >> isLeaf: anObject [
	^ anObject isNil
		or: [ anObject isLiteral
				or: [ anObject isString
						or: [ anObject isBehavior or: [ anObject isClosure or: [ anObject isContext ] ] ] ] ]
]

{ #category : 'private' }
GtLViewCheck >> isReadWithoutRendering: aView [
	"Whether read:into: sees what the view shows: the rows of a list or a tree, or a text."

	^ (aView respondsTo: #itemsProviderComputation)
		or: [ aView respondsTo: #textBuilder ]
]

{ #category : 'private' }
GtLViewCheck >> isWalkedCollection: anObject [
	^ (anObject isKindOf: Association)
		or: [ (anObject isKindOf: HashedCollection)
				or: [ (anObject isKindOf: Array) or: [ anObject isKindOf: OrderedCollection ] ] ]
]

{ #category : 'private' }
GtLViewCheck >> isWorkbenchClass: aClass [
	^ packageNames includes: aClass package name
]

{ #category : 'collecting' }
GtLViewCheck >> keep: anObject [
	(objects at: anObject class ifAbsentPut: [ OrderedCollection new ])
		add: anObject
]

{ #category : 'accessing' }
GtLViewCheck >> notOpened [
	^ (results reject: [ :each | each hasObject ]) collect: [ :each | each view ]
]

{ #category : 'accessing' }
GtLViewCheck >> notReachedClasses [
	^ (self notOpened
		collect: [ :each | each methodClass instanceSide ]
		as: IdentitySet) asArray sorted: [ :a :b | a name < b name ]
]

{ #category : 'checking' }
GtLViewCheck >> objectsFor: aMethod [
	aMethod methodClass isMeta ifTrue: [ ^ {aMethod methodClass instanceSide} ].
	^ ((objects keys
		select: [ :aClass | (aClass lookupSelector: aMethod selector) == aMethod ])
		sorted: [ :a :b | a name < b name ]) flatCollect: [ :each | objects at: each ]
]

{ #category : 'accessing' }
GtLViewCheck >> opened [
	^ results select: [ :each | each hasObject and: [ each isFailed not ] ]
]

{ #category : 'private' }
GtLViewCheck >> partsOf: anObject do: aBlock [
	(anObject isKindOf: Association)
		ifTrue: [ aBlock
				value: anObject key;
				value: anObject value.
			^ self ].
	(anObject isKindOf: Dictionary)
		ifTrue: [ anObject
				keysAndValuesDo: [ :aKey :aValue | 
					aBlock
						value: aKey;
						value: aValue ].
			^ self ].
	anObject isCollection ifTrue: [ ^ anObject do: aBlock ].
	1
		to: anObject class instSize
		do: [ :i | aBlock value: (anObject instVarAt: i) ]
]

{ #category : 'printing' }
GtLViewCheck >> printOn: aStream [
	aStream
		nextPutAll: 'View check: ';
		print: self opened size;
		nextPutAll: ' opened, ';
		print: self failures size;
		nextPutAll: ' failed, ';
		print: self emptyViews size;
		nextPutAll: ' empty on every object, ';
		print: self notOpened size;
		nextPutAll: ' views without an object'
]

{ #category : 'private' }
GtLViewCheck >> problemOfResult: aResult [
	"The tester shows an error as an element; its exception is in the user data or a slot of one of its children."

	| theElements |
	theElements := OrderedCollection new.
	(aResult respondsTo: #exceptionElement)
		ifTrue: [ theElements add: aResult exceptionElement ].
	(aResult respondsTo: #exceptionElements)
		ifTrue: [ theElements addAll: aResult exceptionElements ].
	theElements
		do: [ :anElement | 
			anElement
				withAllChildrenBreadthFirstDo: [ :each | 
					(each userData values
						detect: [ :aValue | aValue isKindOf: Exception ]
						ifNone: [ nil ]) ifNotNil: [ :anError | ^ anError printString ].
					(each class allInstVarNames
						detect: [ :aName | (each instVarNamed: aName) isKindOf: Exception ]
						ifNone: [ nil ])
						ifNotNil: [ :aName | ^ (each instVarNamed: aName) printString ] ] ].
	^ aResult printString
]

{ #category : 'checking' }
GtLViewCheck >> problemOfRow: anItem at: anIndex in: aView [
	^ [ (aView respondsTo: #columns)
		ifTrue: [ aView columns
				withIndexDo: [ :aColumn :aColumnIndex | 
					(aColumn respondsTo: #futureComputation)
						ifFalse: [ aColumn
								computeItemValuesFor: anItem
								rowIndex: anIndex
								columnIndex: aColumnIndex ] ] ].
	(aView respondsTo: #itemComputation)
		ifTrue: [ aView itemComputation
				ifNotNil: [ :aComputation | aComputation phlowValue: anItem withEnoughArguments: {anIndex} ] ].
	(aView respondsTo: #transformation)
		ifTrue: [ aView transformation transformedValueFrom: anItem selection: {anIndex} ].
	nil ] on: Error do: [ :anError | anError return: anError printString ]
]

{ #category : 'checking' }
GtLViewCheck >> read: aView into: aResult [
	"The element renders only the rows in sight and no children of a tree; this computes every row, the cells of its columns, what selecting it sends and its children."

	(aView ifItHasContent: [ true ]) == true ifFalse: [ ^ aResult beEmpty ].
	(aView respondsTo: #itemsProviderComputation)
		ifTrue: [ ^ self readItemsOf: aView into: aResult ].
	(aView respondsTo: #textBuilder)
		ifTrue: [ self readTextOf: aView into: aResult ]
]

{ #category : 'checking' }
GtLViewCheck >> readItemsOf: aView into: aResult [
	| theItems theRows aCount |
	theItems := aView itemsProviderComputation value.
	theItems isCollection ifFalse: [ ^ self ].
	theItems isEmpty ifTrue: [ ^ aResult beEmpty ].
	theRows := OrderedCollection new.
	theItems do: [ :each | theRows add: each -> 1 ].
	aCount := 0.
	[ theRows notEmpty and: [ aCount < self rowLimit ] ]
		whileTrue: [ | aRow |
			aRow := theRows removeFirst.
			aCount := aCount + 1.
			(self
				problemOfRow: aRow key
				at: aCount
				in: aView)
				ifNotNil: [ :aProblem | ^ aResult problem: 'row ' , aCount printString , ': ' , aProblem ].
			(aRow value < self treeDepthLimit and: [ self hasChildren: aView ])
				ifTrue: [ ([ aView childrenBuilder value: aRow key ]
						on: Error
						do: [ :anError | 
							^ aResult
								problem: 'children of row ' , aCount printString , ': ' , anError printString ])
						do: [ :each | theRows add: each -> (aRow value + 1) ] ] ]
]

{ #category : 'checking' }
GtLViewCheck >> readTextOf: aView into: aResult [
	| aText |
	aView textBuilder isClosure ifFalse: [ ^ self ].
	aText := aView textBuilder gtValueWithArgs: {nil}.
	aText asString trimBoth isEmpty ifTrue: [ aResult beEmpty ]
]

{ #category : 'private' }
GtLViewCheck >> readUpdatesOf: aView [
	"The announcer of each update a view asks for is a block that runs only once the view is shown; this runs it."

	(aView respondsTo: #autoUpdates) ifFalse: [ ^ self ].
	aView autoUpdates definitions
		do: [ :each | (each respondsTo: #announcer) ifTrue: [ each announcer ] ]
]

{ #category : 'accessing' }
GtLViewCheck >> renderEverything [
	"Renders every view on every object too, not only where reading cannot see what it shows: about 40 ms a view, a quarter of an hour for the workbench's fixtures."

	rendersEverything := true
]

{ #category : 'checking' }
GtLViewCheck >> resultOf: aMethod on: anObject isFirstOfItsClass: aBoolean [
	| aResult |
	aResult := GtLViewCheckResult view: aMethod object: anObject.
	[ | aDefined aView |
	aDefined := anObject perform: aMethod selector with: GtPhlowEmptyView new.
	self readUpdatesOf: aDefined.
	aView := self forwardedViewOf: aDefined.
	(rendersEverything
		or: [ aBoolean or: [ (self isReadWithoutRendering: aView) not ] ])
		ifTrue: [ (GtPhlowViewTester new testView: aView)
				in: [ :aTest | aTest isOk ifFalse: [ ^ aResult problem: (self problemOfResult: aTest) ] ] ].
	self read: aView into: aResult ]
		on: Error
		do: [ :anError | aResult problem: anError printString ].
	^ aResult
]

{ #category : 'accessing' }
GtLViewCheck >> results [
	^ results
]

{ #category : 'accessing' }
GtLViewCheck >> rowLimit [
	^ 500
]

{ #category : 'accessing' }
GtLViewCheck >> treeDepthLimit [
	^ 6
]

{ #category : 'accessing' }
GtLViewCheck >> viewMethods [
	^ (packageNames
		flatCollect: [ :aName | 
			(self packageOrganizer packageNamed: aName ifAbsent: [ nil ])
				ifNil: [ #() ]
				ifNotNil: [ :aPackage | 
					aPackage methods
						select: [ :each | (each hasPragmaNamed: #gtView) or: [ each hasPragmaNamed: #gtClassView ] ] ] ])
		asArray sorted: [ :a :b | a printString < b printString ]
]

{ #category : 'collecting' }
GtLViewCheck >> visit: anObject [
	"Answers whether the walk goes on through the parts of anObject: a workbench object, which is kept, or a collection."

	| isWorkbench |
	(self isLeaf: anObject) ifTrue: [ ^ false ].
	(visited includes: anObject) ifTrue: [ ^ false ].
	isWorkbench := self isWorkbenchClass: anObject class.
	(isWorkbench or: [ self isWalkedCollection: anObject ]) ifFalse: [ ^ false ].
	visited add: anObject.
	isWorkbench ifTrue: [ self keep: anObject ].
	^ true
]

{ #category : 'collecting' }
GtLViewCheck >> walk [
	"Breadth first from all the answers at once, so that each object is reached at its shortest distance from an answer and the objects kept do not depend on the order in which a set or a dictionary gives its parts."

	| aLevel aDepth |
	aLevel := roots.
	aDepth := 0.
	[ aLevel notEmpty and: [ aDepth <= self depthLimit ] ]
		whileTrue: [ | aNext |
			aNext := OrderedCollection new.
			aLevel
				do: [ :each | 
					(self visit: each)
						ifTrue: [ self partsOf: each do: [ :aPart | aNext add: aPart ] ] ].
			aLevel := aNext.
			aDepth := aDepth + 1 ]
]
