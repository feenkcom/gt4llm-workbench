"
I am the per-entry report of applying Epicea changes: for each entry its description and whether it was applied or failed (with the error). The applying image writes me next to the changes file; I also tell that the file was applied, so it is applied only once.
"
Class {
	#name : 'GtLChangesApplyReport',
	#superclass : 'Object',
	#instVars : [
		'fileName',
		'appliedAt',
		'rows',
		'vmSessionId',
		'loggedAfter',
		'loggedUpTo'
	],
	#category : 'Gt4Llm-Workbench-Session-Transfer',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'Transfer'
}

{ #category : 'instance creation' }
GtLChangesApplyReport class >> apply: theEntries with: anEpiceaLogAccess [
	| aReport |
	aReport := self new.
	theEntries do: [ :each | aReport apply: each with: anEpiceaLogAccess ].
	^ aReport
]

{ #category : 'instance creation' }
GtLChangesApplyReport class >> fromDictionary: aDictionary [
	^ self new
		fileName: (aDictionary at: 'fileName' ifAbsent: [ nil ]);
		vmSessionId: (aDictionary at: 'vmSessionId' ifAbsent: [ nil ]);
		appliedAt: ((aDictionary at: 'appliedAt' ifAbsent: [ nil ])
				ifNotNil: [ :aString | DateAndTime fromString: aString ]);
		loggedAfter: (aDictionary at: 'loggedAfter' ifAbsent: [ nil ])
			upTo: (aDictionary at: 'loggedUpTo' ifAbsent: [ nil ]);
		setRows: ((aDictionary at: 'rows' ifAbsent: [ #() ])
				collect: [ :each | each as: OrderedDictionary ]) asOrderedCollection;
		yourself
]

{ #category : 'instance creation' }
GtLChangesApplyReport class >> fromFile: aFileReference [
	"Nil for a report of a newer format: it is left out, as if the changes it names were not applied."

	| aReading |
	aReading := self jsonFormat readFile: aFileReference.
	aReading isNewer ifTrue: [ ^ nil ].
	^ self fromDictionary: aReading dictionary
]

{ #category : 'accessing' }
GtLChangesApplyReport class >> jsonFormat [
	<gtLJsonFormat: #record>
	^ GtLFileFormat
		named: 'apply report'
		version: 1
		migrations: #()
]

{ #category : 'adding' }
GtLChangesApplyReport >> addApplied: anEntry [
	rows
		add: (OrderedDictionary new
				at: 'change' put: anEntry content printString;
				at: 'state' put: 'applied';
				yourself)
]

{ #category : 'adding' }
GtLChangesApplyReport >> addFailed: anEntry because: aString [
	rows
		add: (OrderedDictionary new
				at: 'change' put: anEntry content printString;
				at: 'state' put: 'failed';
				at: 'error' put: aString;
				yourself)
]

{ #category : 'adding' }
GtLChangesApplyReport >> addSkipped: anEntry because: aString [
	rows
		add: (OrderedDictionary new
				at: 'change' put: anEntry content printString;
				at: 'state' put: 'skipped';
				at: 'error' put: aString;
				yourself)
]

{ #category : 'accessing' }
GtLChangesApplyReport >> appliedAt [
	^ appliedAt
]

{ #category : 'accessing' }
GtLChangesApplyReport >> appliedAt: aDateAndTime [
	appliedAt := aDateAndTime
]

{ #category : 'accessing' }
GtLChangesApplyReport >> appliedCount [
	^ rows count: [ :each | (each at: 'state') = 'applied' ]
]

{ #category : 'applying' }
GtLChangesApplyReport >> apply: anEntry with: anEpiceaLogAccess [
	"A change of a class the image lacks is skipped with its reason: Epicea would do nothing and the report would claim it applied."

	[ (anEpiceaLogAccess missingBehaviorOf: anEntry)
		ifNotNil: [ :aName | ^ self addSkipped: anEntry because: aName , ' is not in this image' ].
	anEpiceaLogAccess apply: anEntry.
	self addApplied: anEntry ]
		on: Error
		do: [ :anError | self addFailed: anEntry because: anError messageText asString ]
]

{ #category : 'converting' }
GtLChangesApplyReport >> asDictionary [
	^ OrderedDictionary new
		at: 'formatVersion' put: self class jsonFormat version;
		at: 'fileName' put: fileName;
		at: 'vmSessionId' put: vmSessionId;
		at: 'appliedAt' put: appliedAt printString;
		at: 'loggedAfter' put: loggedAfter;
		at: 'loggedUpTo' put: loggedUpTo;
		at: 'rows' put: rows asArray;
		yourself
]

{ #category : 'accessing' }
GtLChangesApplyReport >> failures [
	^ rows select: [ :each | (each at: 'state') = 'failed' ]
]

{ #category : 'accessing' }
GtLChangesApplyReport >> fileName [
	^ fileName
]

{ #category : 'accessing' }
GtLChangesApplyReport >> fileName: aString [
	fileName := aString
]

{ #category : 'gt-extensions' }
GtLChangesApplyReport >> gtRowsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Changes';
		priority: 10;
		question: 'Which changes were applied, and which failed and why?';
		items: [ rows ];
		column: 'State'
			text: [ :each | each at: 'state' ]
			width: 70;
		column: 'Change' text: [ :each | each at: 'change' ];
		column: 'Error' text: [ :each | each at: 'error' ifAbsent: [ '' ] ]
]

{ #category : 'initialization' }
GtLChangesApplyReport >> initialize [
	super initialize.
	rows := OrderedCollection new.
	appliedAt := DateAndTime now
]

{ #category : 'accessing' }
GtLChangesApplyReport >> loggedAfter [
	^ loggedAfter
]

{ #category : 'accessing' }
GtLChangesApplyReport >> loggedAfter: aHeadString upTo: anotherHeadString [
	"Provenance: applying logged the image's Epicea entries after aHeadString up to anotherHeadString; gather leaves them out."

	loggedAfter := aHeadString.
	loggedUpTo := anotherHeadString
]

{ #category : 'accessing' }
GtLChangesApplyReport >> loggedUpTo [
	^ loggedUpTo
]

{ #category : 'printing' }
GtLChangesApplyReport >> printOn: aStream [
	aStream
		nextPutAll: (fileName ifNil: [ 'changes' ]);
		nextPutAll: ': ';
		nextPutAll: self summary
]

{ #category : 'accessing' }
GtLChangesApplyReport >> rows [
	^ rows
]

{ #category : 'initialization' }
GtLChangesApplyReport >> setRows: aCollection [
	rows := aCollection
]

{ #category : 'accessing' }
GtLChangesApplyReport >> skipped [
	^ rows select: [ :each | (each at: 'state') = 'skipped' ]
]

{ #category : 'accessing' }
GtLChangesApplyReport >> summary [
	| aSkipped |
	aSkipped := self skipped size.
	^ (rows size - self failures size - aSkipped) printString , ' applied, '
		, self failures size printString , ' failed'
		, (aSkipped = 0
				ifTrue: [ '' ]
				ifFalse: [ ', ' , aSkipped printString , ' skipped' ])
]

{ #category : 'accessing' }
GtLChangesApplyReport >> vmSessionId [
	^ vmSessionId
]

{ #category : 'accessing' }
GtLChangesApplyReport >> vmSessionId: aString [
	vmSessionId := aString
]
