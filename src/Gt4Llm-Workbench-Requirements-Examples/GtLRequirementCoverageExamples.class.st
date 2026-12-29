"
I test the requirements package: the catalog of requirements, the ids an example's pragma names, and the coverage from requirements to examples.

Most examples read a small catalog from STON text ({{gtMethod:GtLRequirementCoverageExamples>>#fixtureCatalog}}) and map the tagged methods of {{gtClass:GtLRequirementCoverageFixture}}. They cover:
- the catalog: its entries, groups and verdicts read as data; its data file in the checkout of the repository that holds its packages, read again at each load; without the file, the reason and the ids only
- the pragma: the ids come first, then what the example shows; its selector leads to the catalog and, evaluated, answers the requirements it names
- the coverage: requirements mapped to their examples and last results, proven only where every example ran and passed, a group counted through its members and its own examples, and the Requirements view by kind with counts ({{gtMethod:GtLRequirementCoverageExamples>>#coverageGroupsRequirementsByKindWithCounts}})
- the rules on the real workbench: every tagged example of the workbench packages names a known id ({{gtMethod:GtLRequirementCoverageExamples>>#everyWorkbenchExampleNamesARequirement}}), no other workbench package depends on this one, and the workbench's menu offers the coverage while this package is loaded

{{gtExample:GtLRequirementCoverageExamples>>#coverageGroupsRequirementsByKindWithCounts|codeExpanded=false|previewExpanded=true|previewHeight=220}}
"
Class {
	#name : 'GtLRequirementCoverageExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Requirements-Examples-Model',
	#package : 'Gt4Llm-Workbench-Requirements-Examples',
	#tag : 'Model'
}

{ #category : 'examples' }
GtLRequirementCoverageExamples >> catalogFindsTheCheckoutOfTheRepositoryThatHoldsItsPackages [
	"Iceberg says which repository holds a package, so a clone in a folder of any name is found; gt4llm, which holds none of the workbench's packages, is not."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-14.6 the workbench catalog''s checkout is the one of the repository that holds one of its packages, whatever its folder is called; without such a repository it knows no checkout'>
	| aRoot theRepositories aCatalog |
	aRoot := FileSystem memory root.
	theRepositories := {GtLFakeIcebergRepository
				named: 'gt4llm'
				location: aRoot / 'gt4llm'
				packageNames: #('Gt4LlmCore' 'Gt4Llm-ACP').
			GtLFakeIcebergRepository
				named: 'my-workbench-clone'
				location: aRoot / 'my-workbench-clone'
				packageNames: #('BaselineOfGt4LlmWorkbench' 'Gt4Llm-Workbench-AgentImage' 'Gt4Llm-Workbench' 'Gt4Llm-Workbench-Requirements')}.
	aCatalog := GtLRequirementCatalog workbench.
	self
		assert: (aCatalog repositoryLocationIn: theRepositories)
		equals: aRoot / 'my-workbench-clone'.
	self
		assert: (aCatalog dataFileIn: (aCatalog repositoryLocationIn: theRepositories))
		equals: aRoot / 'my-workbench-clone' / 'doc' / 'requirements.ston'.
	self assert: (aCatalog repositoryLocationIn: theRepositories allButLast) isNil.
	^ aCatalog
]

{ #category : 'examples' }
GtLRequirementCoverageExamples >> catalogReadsItsFileFromACheckoutOfItsRepository [
	"The workbench catalog's file is doc/requirements.ston of a checkout of the workbench's repository; reading it again replaces the entries, and a file that is gone leaves none."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-18 agent-workbench/request-14.6 in a checkout of the workbench''s repository the workbench catalog''s data file is doc/requirements.ston; each load reads its file again and replaces the entries'>
	| aCheckout aFile aCatalog |
	aCheckout := FileSystem memory / 'gt4llm-workbench'.
	aFile := GtLRequirementCatalog workbench dataFileIn: aCheckout.
	self assert: aFile equals: aCheckout / 'doc' / 'requirements.ston'.
	aFile ensureCreateFile.
	aFile writeStreamDo: [ :aStream | aStream nextPutAll: self fixtureData ].
	aCatalog := GtLRequirementCatalog workbench
			dataFile: aFile;
			load.
	self assert: aCatalog isLoaded.
	self assert: aCatalog requirements size equals: 5.
	aFile ensureDelete.
	aFile
		writeStreamDo: [ :aStream | aStream nextPutAll: '[ { #id : ''agent-workbench/rule-18'' } ]' ].
	aCatalog load.
	self
		assert: (aCatalog requirements collect: [ :each | each id ]) asArray
		equals: #('agent-workbench/rule-18').
	aFile ensureDelete.
	aCatalog load.
	self assert: aCatalog isLoaded not.
	self assert: aCatalog requirements isEmpty.
	^ aCatalog
]

{ #category : 'examples' }
GtLRequirementCoverageExamples >> catalogWithoutItsDataFileKnowsOnlyTheIds [
	"Without its data file a catalog has no entries and says why; the coverage then lists the ids the tags name, with no text. A file that cannot be read is said too."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-18 without the data file, or with one that cannot be read, the catalog says why and the coverage shows the ids its tags name, with no text'>
	| aCatalog aCoverage aFile |
	aFile := FileSystem memory / 'requirements.ston'.
	aCatalog := GtLRequirementCatalog workbench
			dataFile: aFile;
			load.
	self assert: aCatalog isLoaded not.
	self assert: (aCatalog problem includesSubstring: 'does not exist').
	aCoverage := GtLRequirementCoverage
			catalog: aCatalog
			methods: {GtLRequirementCoverageFixture >> #resumeExample.
					GtLRequirementCoverageFixture >> #unknownIdExample}.
	self
		assert: (aCoverage requirements collect: [ :each | each id ]) asArray
		equals: #('agent-workbench/client-6.5' 'agent-workbench/request-99.1').
	self assert: aCoverage requirements first hasText not.
	self assert: aCoverage unknownIds isEmpty.
	aFile writeStreamDo: [ :aStream | aStream nextPutAll: '[ { #id : ' ].
	aCatalog load.
	self assert: aCatalog isLoaded not.
	self
		assert: (aCatalog problem beginsWith: 'texts not loaded: /requirements.ston: ').
	^ aCoverage
]

{ #category : 'examples' }
GtLRequirementCoverageExamples >> coverageGroupsRequirementsByKindWithCounts [
	"The Requirements view: kinds in the order of the data file, each with the counts of its requirements; a group is below its kind and its members below it."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-18 the Requirements view shows the kinds of requirements with their counts, then the requirements, a group with its members, then the examples that name each'>
	| aCoverage aCatalog theKinds aClient |
	aCoverage := self fixtureCoverage.
	aCatalog := aCoverage catalog.
	aCoverage
		run: (aCoverage examplesFor: (aCatalog at: 'agent-workbench/client-6.5')).
	theKinds := aCoverage kinds.
	self
		assert: (theKinds collect: [ :each | each kindName ]) asArray
		equals: #('request' 'client' 'rule').
	aClient := theKinds second.
	self
		assert: (aClient requirements collect: [ :each | each id ]) asArray
		equals: #('agent-workbench/client-6').
	self
		assert: ((aClient requirements first coverageChildrenIn: aCoverage)
				collect: [ :each | each id ]) asArray
		equals: #('agent-workbench/client-6.4' 'agent-workbench/client-6.5').
	self assert: (aCoverage countsOf: aClient) equals: '1 not proven, 1 partly met'.
	self
		assert: (aCoverage verdictOf: aClient requirements first)
		equals: '1 not proven, 1 partly met'.
	self assert: (aCoverage countsOf: theKinds first) equals: '1 unproven'.
	^ aCoverage
]

{ #category : 'examples' }
GtLRequirementCoverageExamples >> coverageMapsRequirementsToExamplesAndTheirLastResult [
	"Requirement → examples → last result, built from the tags; a tag without an id names no requirement; an id the data file lacks is unknown."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-18 the coverage maps each requirement to the examples whose tags name it and their last result; a tag without an id and an id the data file lacks are listed apart'>
	| aCoverage aCatalog |
	aCoverage := self fixtureCoverage.
	aCatalog := aCoverage catalog.
	self
		assert: ((aCoverage examplesFor: (aCatalog at: 'agent-workbench/client-6.5'))
				collect: [ :each | each method selector ]) asArray
		equals: #(#resumeExample).
	self
		assert: (aCoverage untaggedExamples collect: [ :each | each method selector ]) asArray
		equals: #(#untaggedExample).
	self assert: aCoverage unknownIds equals: #('agent-workbench/request-99.1').
	self
		assert: (aCoverage summaryOf: (aCatalog at: 'agent-workbench/client-6.5'))
		equals: '1 example, 1 not run'.
	self
		assert: (aCoverage unprovenRequirements collect: [ :each | each id ]) asArray
		equals: #('agent-workbench/request-1.1' 'agent-workbench/client-6.4').
	aCoverage
		run: (aCoverage examplesFor: (aCatalog at: 'agent-workbench/rule-18')).
	aCoverage
		run: (aCoverage examplesFor: (aCatalog at: 'agent-workbench/client-6.5')).
	self
		assert: (aCoverage summaryOf: (aCatalog at: 'agent-workbench/rule-18'))
		equals: '1 example, 1 passed'.
	self
		assert: (aCoverage summaryOf: (aCatalog at: 'agent-workbench/client-6.5'))
		equals: '1 example, 1 error'.
	^ aCoverage
]

{ #category : 'examples' }
GtLRequirementCoverageExamples >> coverageSaysProvenOnlyWhereAnExampleProvesIt [
	"Proven only when every example that names a requirement ran and passed and the data file does not say partly met."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-18 proven only for a requirement whose examples ran and passed and whose data says nothing else; named but not run, failing, partly met and unnamed requirements are never proven'>
	| aCoverage aCatalog |
	aCoverage := self fixtureCoverage.
	aCatalog := aCoverage catalog.
	self
		assert: (aCoverage verdictOf: (aCatalog at: 'agent-workbench/rule-18'))
		equals: 'named by 1 example, 1 not run'.
	aCoverage
		run: (aCoverage examplesFor: (aCatalog at: 'agent-workbench/rule-18')).
	self
		assert: (aCoverage verdictOf: (aCatalog at: 'agent-workbench/rule-18'))
		equals: 'proven by 1 example, 1 passed'.
	aCoverage
		run: (aCoverage examplesFor: (aCatalog at: 'agent-workbench/client-6.5')).
	self
		assert: ((aCoverage verdictOf: (aCatalog at: 'agent-workbench/client-6.5'))
				beginsWith: 'not proven').
	self
		assert: (aCoverage verdictOf: (aCatalog at: 'agent-workbench/client-6.4'))
		equals: 'partly met: only for Claude Code (no example)'.
	self
		assert: (aCoverage verdictOf: (aCatalog at: 'agent-workbench/request-1.1'))
		equals: 'unproven: no example names it'.
	^ aCoverage
]

{ #category : 'examples' }
GtLRequirementCoverageExamples >> everyViewOfTheRequirementsOpensOnTheObjectsItsExamplesAnswer [
	"The view check of the requirements package, which the check of the other workbench packages cannot name (GtLViewCheckExamples)."

	<gtExample>
	<return: #GtLViewCheck>
	<gtLRequirement: 'agent-workbench/rule-25 every view of the workbench packages opens without an error on the objects its examples answer'>
	| aCheck aCoverage theViews |
	aCoverage := self coverageGroupsRequirementsByKindWithCounts.
	aCheck := GtLViewCheck new.
	aCheck
		collectFrom: {aCoverage.
				aCoverage kinds.
				self fixtureCatalog.
				self fixtureCatalog requirements}.
	aCheck check.
	self assert: aCheck failures isEmpty description: [ aCheck failuresText ].
	theViews := aCheck viewMethods
			select: [ :each | each package name = 'Gt4Llm-Workbench-Requirements' ].
	self
		assert: (theViews reject: [ :each | aCheck checkedMethods includes: each ]) isEmpty.
	^ aCheck
]

{ #category : 'examples' }
GtLRequirementCoverageExamples >> everyWorkbenchExampleNamesARequirement [
	"Every tagged example of the workbench packages names at least one id of the catalog; when the data file is loaded, every id is one of its entries."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-18 every tagged example of the workbench packages names an id of the catalog, and every id it names is an entry of the data file when that is loaded'>
	| aCoverage |
	aCoverage := GtLRequirementCoverage default.
	self
		assert: aCoverage untaggedExamples isEmpty
		description: [ aCoverage untaggedExamples size printString
				, ' examples name no requirement, the first: '
				, aCoverage untaggedExamples first name ].
	self
		assert: aCoverage unknownIds isEmpty
		description: [ 'ids the data file does not have: ' , aCoverage unknownIds printString ].
	^ aCoverage
]

{ #category : 'examples' }
GtLRequirementCoverageExamples >> fixtureCatalog [
	"A catalog read from STON data: entries with titles, texts and a verdict; a group (client-6) counts through its members."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-18 the requirement texts are data read from STON, never code: each entry has its id, title, text and an optional verdict; a group counts through its members'>
	| aCatalog |
	aCatalog := GtLRequirementCatalog
			namespace: 'agent-workbench'
			fromString: self fixtureData.
	self assert: aCatalog isLoaded.
	self assert: aCatalog requirements size equals: 5.
	self assert: (aCatalog at: 'agent-workbench/client-6.5') title equals: 'Resume'.
	self
		assert: (aCatalog at: 'agent-workbench/client-6.4') verdict
		equals: 'partly met: only for Claude Code'.
	self
		assert: ((aCatalog membersOf: (aCatalog at: 'agent-workbench/client-6'))
				collect: [ :each | each id ])
		equals: #('agent-workbench/client-6.4' 'agent-workbench/client-6.5').
	self assert: (aCatalog isMember: (aCatalog at: 'agent-workbench/client-6.4')).
	self
		assert: (aCatalog provableRequirements
				noneSatisfy: [ :each | each id = 'agent-workbench/client-6' ]).
	self
		assert: (aCatalog at: 'agent-workbench/request-1.1') kindName
		equals: 'request'.
	self
		assert: ((aCatalog at: 'agent-workbench/client-6.4') localIdIn: aCatalog)
		equals: 'client-6.4'.
	^ aCatalog
]

{ #category : 'fixture' }
GtLRequirementCoverageExamples >> fixtureCoverage [
	^ GtLRequirementCoverage
		catalog: self fixtureCatalog
		methods: {GtLRequirementCoverageFixture >> #resumeExample.
				GtLRequirementCoverageFixture >> #untaggedExample.
				GtLRequirementCoverageFixture >> #unknownIdExample.
				self class >> #tagNamesItsIdsBeforeWhatTheExampleShows}
]

{ #category : 'fixture' }
GtLRequirementCoverageExamples >> fixtureData [
	^ '[
	{ #id : ''agent-workbench/request-1.1'', #title : ''One row per work session'', #text : ''A row of the list is a work session.'' },
	{ #id : ''agent-workbench/client-6'', #title : ''Conversations'', #text : ''How conversations are continued.'' },
	{ #id : ''agent-workbench/client-6.4'', #title : ''Continue in another folder'', #text : ''A conversation continues in another agent folder.'', #verdict : ''partly met: only for Claude Code'' },
	{ #id : ''agent-workbench/client-6.5'', #title : ''Resume'', #text : ''A resume continues the conversation.'' },
	{ #id : ''agent-workbench/rule-18'', #title : ''Examples name what they check'', #text : ''Rule 18 of the design rules in PLAN.md.'' }
]'
]

{ #category : 'examples' }
GtLRequirementCoverageExamples >> groupNamedByATagCountsItsOwnExamples [
	"A group counts through its members, and through its own examples when a tag names the group itself; a refresh of a coverage built from given methods keeps them, their results and the catalog's text."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-18 a group named by a tag counts its own examples with its members, so their failure shows; a refresh keeps the examples, results and entries the coverage was built from'>
	| aCoverage aGroup |
	aCoverage := GtLRequirementCoverage
			catalog: self fixtureCatalog
			methods: {GtLRequirementCoverageFixture >> #groupExample}.
	aGroup := aCoverage catalog at: 'agent-workbench/client-6'.
	self assert: (aCoverage verdictOf: aGroup) equals: '1 named, 1 partly met, 1 unproven'.
	aCoverage run: (aCoverage examplesFor: aGroup).
	self assert: (aCoverage verdictOf: aGroup) equals: '1 not proven, 1 partly met, 1 unproven'.
	aCoverage refresh.
	self assert: aCoverage catalog requirements size equals: 5.
	self assert: (aCoverage examplesFor: aGroup) size equals: 1.
	self assert: (aCoverage verdictOf: aGroup) equals: '1 not proven, 1 partly met, 1 unproven'.
	^ aCoverage
]

{ #category : 'private' }
GtLRequirementCoverageExamples >> namesIn: aMethod [
	"The symbols aMethod and its blocks hold, also inside literal arrays (the selectors they send, the symbols they name), and the names of the variables they refer to (a class)."

	| theNames aCollector |
	theNames := Set new.
	aCollector := nil.
	aCollector := [ :aLiteral | 
		aLiteral isSymbol
			ifTrue: [ theNames add: aLiteral ]
			ifFalse: [ aLiteral isArray
					ifTrue: [ aLiteral do: aCollector ]
					ifFalse: [ aLiteral isVariableBinding ifTrue: [ theNames add: aLiteral key ] ] ] ].
	{aMethod} , aMethod allBlocks asArray
		do: [ :each | each literals do: aCollector ].
	^ theNames
]

{ #category : 'examples' }
GtLRequirementCoverageExamples >> tagNamesItsIdsBeforeWhatTheExampleShows [
	"A tag starts with its ids, each with the catalog's namespace; the words after them say what the example shows. An id later in the sentence, another namespace or an id without a namespace is not one of its ids."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-18 a tag names its ids first, each with the namespace of its catalog, then what the example shows'>
	| aCatalog aTag |
	aCatalog := self fixtureCatalog.
	aTag := 'agent-workbench/client-6.5 agent-workbench/rule-18: a resume continues, as agent-workbench/request-1.1 says'.
	self
		assert: (aCatalog idsIn: aTag)
		equals: #('agent-workbench/client-6.5' 'agent-workbench/rule-18').
	self
		assert: (aCatalog sentenceIn: aTag)
		equals: 'a resume continues, as agent-workbench/request-1.1 says'.
	self
		assert: (aCatalog idsIn: 'other-tool/request-1.1 client-6.5 P12-1 a text') isEmpty.
	self
		assert: (aCatalog idsIn: 'agent-workbench/client-6.5 agent-workbench/client-6.5 twice')
		equals: #('agent-workbench/client-6.5').
	^ aTag
]

{ #category : 'examples' }
GtLRequirementCoverageExamples >> tagSelectorAnswersTheRequirementsATagNames [
	"The selector of the tag is implemented by the catalog: from a tag in a method, implementors of gtLRequirement: leads to the explanation, and evaluating it answers the requirements the tag names."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-18 the tag selector gtLRequirement: leads to the catalog: evaluated with a tag text it answers the requirements the tag names, with or without their texts'>
	| theRequirements |
	theRequirements := GtLRequirementCatalog
			gtLRequirement: 'agent-workbench/rule-18 agent-workbench/request-12.1 what an example shows'.
	self
		assert: (theRequirements collect: [ :each | each id ]) asArray
		equals: #('agent-workbench/rule-18' 'agent-workbench/request-12.1').
	self
		assert: ((GtLRequirementCatalog class >> #gtLRequirement:) comment
				includesSubstring: '<gtLRequirement:').
	^ theRequirements
]

{ #category : 'examples' }
GtLRequirementCoverageExamples >> theWorkbenchRequirementsFileReadsWhole [
	"The workbench's own requirements file, where the catalog finds it, reads whole: one quote left unescaped in a text would leave the catalog empty, with the place it stopped as its problem."

	<gtExample>
	| aCatalog |
	aCatalog := GtLRequirementCatalog default.
	(aCatalog dataFile notNil and: [ aCatalog dataFile exists ])
		ifFalse: [ ^ aCatalog ].
	self assert: aCatalog problem isNil description: [ aCatalog problem ].
	self assert: (aCatalog includesId: 'agent-workbench/rule-12').
	self
		assert: (aCatalog requirementAt: 'agent-workbench/rule-12') title
		equals: 'Shared state is locked, each lock named, in one order'.
	^ aCatalog
]

{ #category : 'examples' }
GtLRequirementCoverageExamples >> workbenchMenuOffersTheRequirementsCoverage [
	"With this package loaded, the workbench's actions menu ends with the requirements coverage, after the workbench's own actions."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-18 the requirements coverage is an action of the workbench only when this package is loaded'>
	| theActions |
	theActions := GtLWorkbenchActionsExamples new
			menuOf: GtLWorkbenchExamples new createdWorkSession workbench
			from: GtLWorkbenchActionTarget.
	self
		assert: (theActions collect: [ :each | each id ]) asArray last
		equals: #'workbench-requirements'.
	^ theActions
]

{ #category : 'examples' }
GtLRequirementCoverageExamples >> workbenchPackagesDoNotDependOnTheRequirementsPackage [
	"The other workbench packages load and run without this package and its examples: none of their methods, blocks included, names one of its classes or sends a selector only it implements, and the tags are plain pragmas. A package that is not loaded (a load of only some groups) has nothing to check. The methods are read through their literals (namesIn:), not parsed, so the check stays fast in a busy image."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-18 the requirements package is optional: no method of the other workbench packages names one of its classes or sends a selector only it implements'>
	| aPackage theNames theSelectors theReferences |
	aPackage := self packageOrganizer packageNamed: 'Gt4Llm-Workbench-Requirements'.
	theNames := (aPackage definedClasses collect: [ :each | each name ]) asSet.
	theSelectors := ((aPackage methods collect: [ :each | each selector ])
			select: [ :aSelector | 
				(SystemNavigation default allImplementorsOf: aSelector)
					allSatisfy: [ :each | each package = aPackage ] ]) asSet.
	theReferences := ((GtLWorkbenchPackages loadedPackages
			reject: [ :each | 
				#('Gt4Llm-Workbench-Requirements' 'Gt4Llm-Workbench-Requirements-Examples')
					includes: each name ]) flatCollect: [ :each | each methods ])
			select: [ :aMethod | 
				(self namesIn: aMethod)
					anySatisfy: [ :each | (theNames includes: each) or: [ theSelectors includes: each ] ] ].
	self
		assert: theReferences isEmpty
		description: [ 'methods that name a class of the requirements package or send one of its selectors: '
				, (theReferences collect: [ :each | each printString ]) asArray printString ].
	^ theReferences
]
