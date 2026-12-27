"
I map the requirements of a {{gtClass:GtLRequirementCatalog}} to the examples that name them, and say which are proven.

{{gtMethod:GtLRequirementCoverage class>>#current}} is the coverage of the image, which keeps the results of the examples it ran; the workbench offers it as the action Requirements coverage. {{gtMethod:GtLRequirementCoverage>>#refresh}} reads the data file and the `<gtLRequirement:>` pragmas of the catalog's packages again, each tagged example a {{gtClass:GtLCoveredExample}}; {{gtMethod:GtLRequirementCoverage>>#runAll}} runs them all (the button Run examples does it in the background, {{gtMethod:GtLRequirementCoverage>>#runAllInBackground}}) but the live ones and keeps each result.

A requirement is proven only when every example that names it ran here and passed and its data says nothing else ({{gtMethod:GtLRequirementCoverage>>#statusOf:}}): named but not run, failing, partly met and unnamed requirements are not. A group counts through its members. My Requirements view shows them by kind ({{gtClass:GtLRequirementKind}}) with their examples; other views list the requirements no example names, the tagged examples that name no id, and the ids the data file lacks.

I belong to an optional package: the other workbench packages do not depend on me.
"
Class {
	#name : 'GtLRequirementCoverage',
	#superclass : 'Object',
	#instVars : [
		'catalog',
		'examples',
		'results',
		'announcer',
		'methods'
	],
	#classInstVars : [
		'current'
	],
	#category : 'Gt4Llm-Workbench-Requirements-Model',
	#package : 'Gt4Llm-Workbench-Requirements',
	#tag : 'Model'
}

{ #category : 'instance creation' }
GtLRequirementCoverage class >> catalog: aCatalog [
	^ (self catalog: aCatalog methods: #()) refresh
]

{ #category : 'instance creation' }
GtLRequirementCoverage class >> catalog: aCatalog methods: theMethods [
	^ self new setCatalog: aCatalog methods: theMethods
]

{ #category : 'accessing' }
GtLRequirementCoverage class >> current [
	"One coverage per image keeps the last results; refresh re-reads the tags. One kept from an older version of this package, whose catalog names no packages, is built again."

	(current isNil or: [ current catalog packageNames isNil ])
		ifTrue: [ current := self default ].
	^ current
]

{ #category : 'instance creation' }
GtLRequirementCoverage class >> default [
	^ self catalog: GtLRequirementCatalog default
]

{ #category : 'accessing' }
GtLRequirementCoverage class >> taggedMethodsIn: thePackageNames [
	"The examples with a <gtLRequirement:> tag in those of the packages that are loaded."

	^ ((thePackageNames
		flatCollect: [ :aName | 
			(self packageOrganizer packageNamed: aName ifAbsent: [ nil ])
				ifNil: [ #() ]
				ifNotNil: [ :aPackage | 
					aPackage methods
						select: [ :each | (each hasPragmaNamed: #gtLRequirement:) and: [ each hasPragmaNamed: #gtExample ] ] ] ])
		asSortedCollection: [ :a :b | a printString <= b printString ]) asArray
]

{ #category : 'accessing' }
GtLRequirementCoverage >> announcer [
	^ announcer
]

{ #category : 'accessing' }
GtLRequirementCoverage >> catalog [
	^ catalog
]

{ #category : 'accessing' }
GtLRequirementCoverage >> countedRequirementsOf: aRequirement [
	"A group counts through its members, and through itself when a tag names it."

	(catalog isGroup: aRequirement) ifFalse: [ ^ {aRequirement} ].
	^ (catalog membersOf: aRequirement)
		, ((self examplesFor: aRequirement) ifEmpty: [ #() ] ifNotEmpty: [ {aRequirement} ])
]

{ #category : 'status' }
GtLRequirementCoverage >> countsOf: aKind [
	^ self
		countsOfRequirements: (aKind requirements flatCollect: [ :each | self countedRequirementsOf: each ])
]

{ #category : 'status' }
GtLRequirementCoverage >> countsOfRequirements: theRequirements [
	| theStatuses |
	theStatuses := theRequirements collect: [ :each | self statusOf: each ].
	^ String
		streamContents: [ :aStream | 
			#(#proven 'proven' #named 'named' #notProven 'not proven' #partlyMet 'partly met' #unproven 'unproven')
				pairsDo: [ :aStatus :aLabel | 
					| aCount |
					aCount := theStatuses count: [ :each | each = aStatus ].
					aCount > 0
						ifTrue: [ aStream position > 0 ifTrue: [ aStream nextPutAll: ', ' ].
							aStream
								print: aCount;
								space;
								nextPutAll: aLabel ] ] ]
]

{ #category : 'accessing' }
GtLRequirementCoverage >> examples [
	^ examples
]

{ #category : 'querying' }
GtLRequirementCoverage >> examplesFor: aRequirement [
	^ examples select: [ :each | each requirementIds includes: aRequirement id ]
]

{ #category : 'views' }
GtLRequirementCoverage >> gtDataFileFor: aView [
	<gtView>
	^ aView forward
		title: 'Data file';
		priority: 40;
		object: [ catalog ];
		view: #gtDataFileFor:
]

{ #category : 'views' }
GtLRequirementCoverage >> gtRequirementsFor: aView [
	<gtView>
	^ aView columnedTree
		title: 'Requirements';
		priority: 10;
		question: 'Which requirements, by kind, are proven by examples that ran and passed, which are only named, failing or partly met, and how did each example do when last run through this coverage?';
		updateWhen: GtLRequirementCoverageChanged in: [ announcer ];
		items: [ self kinds ];
		children: [ :each | each coverageChildrenIn: self ];
		column: 'Kind, requirement or example'
			text: [ :each | each coverageLabelIn: self ]
			width: 300;
		column: 'Title or what the example shows'
			text: [ :each | each coverageTitleIn: self ];
		column: 'Status or last result'
			text: [ :each | each coverageResultIn: self ]
			width: 320;
		send: [ :each | each coverageObject ];
		actionButtonLabel: 'Run examples' action: [ self runAllInBackground ];
		actionButtonLabel: 'Refresh' action: [ self refresh ]
]

{ #category : 'views' }
GtLRequirementCoverage >> gtUnknownIdsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Unknown ids';
		priority: 35;
		question: 'Which ids do tags name that the data file does not have?';
		updateWhen: GtLRequirementCoverageChanged in: [ announcer ];
		items: [ self unknownIds ];
		column: 'Id' text: [ :each | each ];
		column: 'Examples'
			text: [ :each | 
				(examples count: [ :anExample | anExample requirementIds includes: each ])
					printString ]
			width: 80
]

{ #category : 'views' }
GtLRequirementCoverage >> gtUnprovenFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Unproven';
		priority: 20;
		question: 'Which requirements does no example name?';
		updateWhen: GtLRequirementCoverageChanged in: [ announcer ];
		items: [ self unprovenRequirements ];
		column: 'Id'
			text: [ :each | each localIdIn: catalog ]
			width: 120;
		column: 'Title'
			text: [ :each | each title ifNil: [ '' ] ]
			width: 260;
		column: 'Text' text: [ :each | each text ifNil: [ '' ] ]
]

{ #category : 'views' }
GtLRequirementCoverage >> gtUntaggedFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Without requirement';
		priority: 30;
		question: 'Which tagged examples name no id of the catalog in their tag?';
		updateWhen: GtLRequirementCoverageChanged in: [ announcer ];
		items: [ self untaggedExamples ];
		column: 'Example'
			text: [ :each | each name ]
			width: 360;
		column: 'Tag' text: [ :each | each tagText ];
		send: [ :each | each method ]
]

{ #category : 'accessing' }
GtLRequirementCoverage >> kinds [
	"The requirements by kind (request, rule, client), in the order of the data file; a member of a group is below its group."

	| theKinds |
	theKinds := OrderedDictionary new.
	self requirements
		do: [ :each | 
			(catalog isMember: each)
				ifFalse: [ (theKinds at: each kindName ifAbsentPut: [ OrderedCollection new ])
						add: each ] ].
	^ theKinds associations
		collect: [ :each | GtLRequirementKind kindName: each key requirements: each value asArray ]
]

{ #category : 'printing' }
GtLRequirementCoverage >> printOn: aStream [
	aStream
		nextPutAll: 'Coverage: ';
		print: examples size;
		nextPutAll: ' tagged examples, ';
		print: self unprovenRequirements size;
		nextPutAll: ' of ';
		print: self provableRequirements size;
		nextPutAll: ' requirements unproven'
]

{ #category : 'accessing' }
GtLRequirementCoverage >> provableRequirements [
	^ self requirements reject: [ :each | catalog isGroup: each ]
]

{ #category : 'running' }
GtLRequirementCoverage >> refresh [
	"Re-reads the data file and the tags: of the packages of the catalog, or of the methods I was given; the results of methods that did not change are kept."

	| theMethods |
	catalog load.
	theMethods := (methods ifNil: [ #() ])
			ifEmpty: [ self class taggedMethodsIn: catalog packageNames ]
			ifNotEmpty: [ (methods
					collect: [ :each | each methodClass compiledMethodAt: each selector ifAbsent: [ nil ] ])
					reject: [ :each | each isNil ] ].
	examples := theMethods
			collect: [ :each | GtLCoveredExample method: each catalog: catalog ].
	results := results
			associationsSelect: [ :each | examples anySatisfy: [ :anExample | anExample method == each key ] ].
	announcer announce: GtLRequirementCoverageChanged new
]

{ #category : 'accessing' }
GtLRequirementCoverage >> requirements [
	"The entries of the data file; without it, the ids the tags name, with no text."

	catalog isLoaded ifTrue: [ ^ catalog requirements ].
	^ (examples flatCollect: [ :each | each requirementIds ]) asSet
		asSortedCollection asArray collect: [ :each | catalog requirementAt: each ]
]

{ #category : 'querying' }
GtLRequirementCoverage >> resultOf: aCoveredExample [
	"#passed, #failed, #error, or nil when it was not run through me."

	^ results at: aCoveredExample method ifAbsent: [ nil ]
]

{ #category : 'querying' }
GtLRequirementCoverage >> resultTextOf: aCoveredExample [
	^ (self resultOf: aCoveredExample)
		ifNil: [ 'not run' ]
		ifNotNil: [ :aResult | aResult asString ]
]

{ #category : 'running' }
GtLRequirementCoverage >> run: theCoveredExamples [
	"Runs in the caller's process: the Run examples action forks it."

	theCoveredExamples do: [ :each | results at: each method put: each run ].
	announcer announce: GtLRequirementCoverageChanged new
]

{ #category : 'running' }
GtLRequirementCoverage >> runAll [
	self run: (examples reject: [ :each | each isLive ])
]

{ #category : 'running' }
GtLRequirementCoverage >> runAllInBackground [
	[ [ self runAll ] on: Error do: [ :anError | anError return: nil ] ]
		forkAt: Processor userBackgroundPriority
		named: 'Requirement coverage: run the tagged examples'
]

{ #category : 'initialization' }
GtLRequirementCoverage >> setCatalog: aCatalog methods: theMethods [
	catalog := aCatalog.
	methods := theMethods.
	examples := theMethods
			collect: [ :each | GtLCoveredExample method: each catalog: aCatalog ].
	results := Dictionary new.
	announcer := Announcer new
]

{ #category : 'status' }
GtLRequirementCoverage >> statusOf: aRequirement [
	"#partlyMet when the data file says so, else from the last results of the examples that name it: #unproven (none), #notProven (one failed), #named (one not run), #proven."

	| theResults |
	aRequirement verdict ifNotNil: [ ^ #partlyMet ].
	theResults := (self examplesFor: aRequirement)
			collect: [ :each | self resultTextOf: each ].
	theResults ifEmpty: [ ^ #unproven ].
	(theResults anySatisfy: [ :each | #('failed' 'error') includes: each ])
		ifTrue: [ ^ #notProven ].
	(theResults includes: 'not run') ifTrue: [ ^ #named ].
	^ #proven
]

{ #category : 'querying' }
GtLRequirementCoverage >> summaryOf: aRequirement [
	| theExamples theResults |
	theExamples := self examplesFor: aRequirement.
	theExamples ifEmpty: [ ^ 'no example' ].
	theResults := theExamples collect: [ :each | self resultTextOf: each ].
	^ String
		streamContents: [ :aStream | 
			aStream
				print: theExamples size;
				nextPutAll: (theExamples size = 1 ifTrue: [ ' example' ] ifFalse: [ ' examples' ]).
			#('passed' 'failed' 'error' 'not run')
				do: [ :aKind | 
					| aCount |
					aCount := theResults count: [ :each | each = aKind ].
					aCount > 0
						ifTrue: [ aStream
								nextPutAll: ', ';
								print: aCount;
								space;
								nextPutAll: aKind ] ] ]
]

{ #category : 'accessing' }
GtLRequirementCoverage >> unknownIds [
	"Ids the tags name that the loaded data file does not have."

	catalog isLoaded ifFalse: [ ^ #() ].
	^ ((examples flatCollect: [ :each | each requirementIds ])
		reject: [ :each | catalog includesId: each ]) asSet asSortedCollection asArray
]

{ #category : 'accessing' }
GtLRequirementCoverage >> unprovenRequirements [
	^ self provableRequirements
		select: [ :each | (self examplesFor: each) isEmpty ]
]

{ #category : 'accessing' }
GtLRequirementCoverage >> untaggedExamples [
	"Examples whose tag names no id of the catalog's namespace."

	^ examples select: [ :each | each requirementIds isEmpty ]
]

{ #category : 'status' }
GtLRequirementCoverage >> verdictOf: aRequirement [
	"Proven only when every example that names it ran and passed, and the data file does not say it is only partly met."

	(catalog isGroup: aRequirement)
		ifTrue: [ ^ self countsOfRequirements: (self countedRequirementsOf: aRequirement) ].
	^ (self statusOf: aRequirement)
		caseOf: {[ #partlyMet ]
					-> [ aRequirement verdict , ' (' , (self summaryOf: aRequirement) , ')' ].
				[ #unproven ] -> [ 'unproven: no example names it' ].
				[ #notProven ] -> [ 'not proven: ' , (self summaryOf: aRequirement) ].
				[ #named ] -> [ 'named by ' , (self summaryOf: aRequirement) ].
				[ #proven ] -> [ 'proven by ' , (self summaryOf: aRequirement) ]}
]
