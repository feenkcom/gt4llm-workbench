"
I test the workbench's own repository: its baseline, where its examples are, its class comments, the layout of its pages, and the registration of its Lepiter database.

- the baseline lists only the repository's own packages, each after the packages it requires, and loads them in one atomic load ({{gtMethod:GtLWorkbenchRepositoryExamples>>#workbenchBaselineListsOnlyItsOwnPackages}}); its groups are Core, ExampleClient, Examples and default
- each package keeps its examples, with the fakes and fixtures they use, in its examples package `<package>-Examples`, as gt4llm's Gt4Llm-AgentSessions does ({{gtMethod:GtLWorkbenchRepositoryExamples>>#examplesAreInTheirOwnPackages}})
- no other package has an Examples tag or a class with examples, and no method of one names a class of an examples package or sends a selector only an examples package implements, so the packages load and run without their examples (comments may name them)
- every class, method, example, package and pragma a class comment links to exists, and every annotation is one the Comment view can show: {{gtClass:GtLWorkbenchClassCommentReferences}} and {{gtClass:GtLWorkbenchClassCommentAnnotations}} run GT's two rules on class comments, which GT's architectural report runs only on the packages of GT's baseline, on the repository's packages ({{gtMethod:GtLWorkbenchRepositoryExamples>>#classCommentsLinkToExistingCode}}, {{gtMethod:GtLWorkbenchRepositoryExamples>>#classCommentsHoldOnlyValidAnnotations}})
- the pages of its Lepiter database are written in fine-grained snippets, each heading a snippet of its own with its section nested under it ({{gtMethod:GtLWorkbenchRepositoryExamples>>#workbenchPagesNestEachSectionUnderItsHeading}}); {{gtClass:GtLPageLayoutCheck}} names each snippet out of place and why ({{gtMethod:GtLWorkbenchRepositoryExamples>>#aFlatPageNamesEachMisplacedSnippetAndWhy}})
- the Lepiter registration ({{gtClass:GtLWorkbenchLepiterRegistration}}) adds the checkout's database once, whatever the checkout's folder or the database's name, and saves its URL relative to the image directory for a checkout inside it ({{gtMethod:GtLWorkbenchRepositoryExamples>>#registrationAddsTheDatabaseOfTheCheckoutOnce}})
- it does nothing when the database is there, and says why when there is no checkout or no database

Where the baseline is not loaded, as in an agent image, the baseline and package examples answer a text that says so. The registration examples work on memory file systems with fake Iceberg repositories ({{gtClass:GtLFakeIcebergRepository}}) and stop the monitors of the databases they load.

{{gtExample:GtLWorkbenchRepositoryExamples>>#registrationAddsTheDatabaseOfTheCheckoutOnce|codeExpanded=false|previewExpanded=true|previewHeight=200}}
"
Class {
	#name : 'GtLWorkbenchRepositoryExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-McpTools',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'McpTools'
}

{ #category : 'examples - pages' }
GtLWorkbenchRepositoryExamples >> aFlatPageNamesEachMisplacedSnippetAndWhy [
	"A page out of the layout: a heading with its paragraph in one snippet, two paragraphs in one, the content of a section and a sub-heading after their heading instead of under it, a list whose items have a sub-list in one snippet, a heading nested under one of its own level, content nested under a paragraph, and a heading without a section. An introduction before the first heading is not a problem, and a snippet out of place in two ways is named twice."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-18.1 the pages of the workbench are written in fine-grained snippets: every heading is a snippet of its own, the content of its section is nested under it, a sub-heading under its heading the same way'>
	| aPage aDebug aCheck |
	aPage := LePage named: 'Flat recipes'.
	aPage addSnippet: (LeTextSnippet string: 'This page teaches the workbench.').
	aPage
		addSnippet: (LeTextSnippet string: (String lf join: #('# Rules' '' 'Ask before deleting.'))).
	aPage addSnippet: (LeTextSnippet string: '# Recipes').
	aPage
		addSnippet: (LeTextSnippet
				string: (String lf join: #('Launch one work session.' '' 'Then wait.'))).
	aDebug := aPage addSnippet: (LeTextSnippet string: '## Debug').
	aDebug
		addSnippet: (LeTextSnippet
				string: (String lf join: #('- Read the status.' '  - its state' '- Read the journal.'))).
	(aPage addSnippet: (LeTextSnippet string: '# More'))
		addSnippet: (LeTextSnippet string: '# Links').
	(aPage addSnippet: (LeTextSnippet string: 'A paragraph.'))
		addSnippet: (LePharoSnippet code: '1 + 2').
	aCheck := GtLPageLayoutCheck pages: {aPage}.
	self
		assert: (aCheck problems collect: [ :each | each snippetStart -> each reason ]) asArray
		equals: {'# Rules' -> 'holds a heading and more: a heading is a snippet of its own'.
				'# Recipes' -> 'a heading without a section'.
				'Launch one work session.'
					-> 'holds several paragraphs: each is a snippet of its own'.
				'Launch one work session.'
					-> 'follows the heading ''# Recipes'' instead of being its child'.
				'## Debug'
					-> 'a sub-heading that follows the heading ''# Recipes'' instead of being its child'.
				'- Read the status.'
					-> 'holds a list with a sub-list or a continued item: each item is a snippet of its own'.
				'# Links'
					-> 'a heading of level 1 inside the section of a heading of level 1'.
				'# Links' -> 'a heading without a section'.
				'A paragraph.'
					-> 'follows the heading ''# More'' instead of being its child'.
				'A paragraph.' -> 'has children but is not a heading'}.
	self assert: aCheck problems first pageTitle equals: 'Flat recipes'.
	^ aCheck
]

{ #category : 'examples - pages' }
GtLWorkbenchRepositoryExamples >> aPageInSectionsHasNoLayoutProblem [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-18.1 the pages of the workbench are written in fine-grained snippets: every heading is a snippet of its own, the content of its section is nested under it, a sub-heading under its heading the same way'>
	| aCheck |
	aCheck := GtLPageLayoutCheck pages: {self pageInSections}.
	self
		assert: aCheck problems isEmpty
		description: [ aCheck problems printString ].
	^ aCheck
]

{ #category : 'fixtures' }
GtLWorkbenchRepositoryExamples >> checkoutAt: aDirectory [
	^ self
		checkoutAt: aDirectory
		named: 'Agent Workbench'
		uuid: self databaseUuid
]

{ #category : 'fixtures' }
GtLWorkbenchRepositoryExamples >> checkoutAt: aDirectory named: aName uuid: anUuid [
	(aDirectory / 'lepiter') ensureCreateDirectory.
	aDirectory / 'lepiter' / 'lepiter.properties'
		writeStreamDo: [ :aStream | 
			aStream
				nextPutAll: '{ "uuid" : "' , anUuid , '", "databaseName" : "' , aName
						, '", "schema" : "4.1" }' ].
	^ aDirectory
]

{ #category : 'examples' }
GtLWorkbenchRepositoryExamples >> classCommentsHoldOnlyValidAnnotations [
	"GT's rule on the annotations of class comments, run on the packages of the workbench's repository: no comment holds a malformed annotation or one left open, a link to a method that is not an example, or an example preview that its result does not have. It reads the packages of the rule on missing references."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-26 every class comment of the packages of the workbench''s repository holds only annotations its Comment view can show: GT''s rule on class comment annotations finds none malformed, left open, linking a method that is not an example, or showing a preview that the example''s result does not have'>
	| aRule theIssues |
	self workbenchBaseline ifNil: [ ^ self withoutTheWorkbenchBaseline ].
	aRule := GtLWorkbenchClassCommentAnnotations new.
	self
		assert: (aRule packagesToAnalyse collect: [ :each | each name ])
		equals: (GtLWorkbenchClassCommentReferences new packagesToAnalyse
				collect: [ :each | each name ]).
	theIssues := aRule issues.
	self
		assert: theIssues isEmpty
		description: [ 'class comments with invalid annotations: '
				, (theIssues collect: [ :each | each targetPage title ]) asArray printString ].
	^ theIssues
]

{ #category : 'examples' }
GtLWorkbenchRepositoryExamples >> classCommentsLinkToExistingCode [
	"GT's rule on class comments, run on the packages of the workbench's repository, which GT's architectural report does not analyse: every class, method, example, package and pragma that a class comment links to exists. The rule analyses every package the baseline lists and the baseline's own, so it cannot pass by reading fewer."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-26 every class comment of the packages of the workbench''s repository links only to existing code: GT''s rule on class comments finds no annotation that names a missing class, method, example, package or pragma'>
	| aRule theAnalysed theIssues |
	self workbenchBaseline ifNil: [ ^ self withoutTheWorkbenchBaseline ].
	aRule := GtLWorkbenchClassCommentReferences new.
	theAnalysed := aRule packagesToAnalyse collect: [ :each | each name asString ].
	self
		assert: theAnalysed asSet
		equals: ((self workbenchBaseline project version packages
				collect: [ :each | each name asString ])
				, {self workbenchBaseline name asString}) asSet.
	self
		assert: (#('Gt4Llm-Workbench' 'Gt4Llm-Workbench-Examples' 'BaselineOfGt4LlmWorkbench')
				allSatisfy: [ :each | theAnalysed includes: each ]).
	theIssues := aRule issues.
	self
		assert: theIssues isEmpty
		description: [ 'class comments with missing references: '
				, (theIssues collect: [ :each | each targetPage title ]) asArray printString ].
	^ theIssues
]

{ #category : 'fixtures' }
GtLWorkbenchRepositoryExamples >> databaseUuid [
	^ 'e48a3103-e6c6-443e-a174-875378587f77'
]

{ #category : 'examples' }
GtLWorkbenchRepositoryExamples >> examplesAreInTheirOwnPackages [
	"The examples of each workbench package, with the fakes and fixtures they use, are in its examples package <package>-Examples, and so are those of gt4llm's Gt4Llm-AgentSessions: no other package has an Examples tag or a class with examples on either side, and none of its methods or class definitions names a class of an examples package, in a block too, or sends a selector that only an examples package implements, so the packages load and run without their examples. Comments may name them. Only the loaded packages are read."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-14.5 the examples of each package, with the fakes and fixtures they use, are in its examples package (Gt4Llm-Host-Examples for Gt4Llm-Host, and so on, Gt4Llm-AgentSessions-Examples for gt4llm''s Gt4Llm-AgentSessions): no other package has an Examples tag or a class with examples, or names a class of an examples package in its code or sends a selector that only an examples package implements, so the group Core loads and runs without them'>
	| thePackages isExamples theExamplePackages theExampleClasses theExampleNames theExampleSelectors theFound |
	self workbenchBaseline ifNil: [ ^ self withoutTheWorkbenchBaseline ].
	thePackages := (GtLWorkbenchPackages packageNames
			, #('Gt4Llm-AgentSessions' 'Gt4Llm-AgentSessions-Examples')
			collect: [ :each | self packageOrganizer packageNamed: each ifAbsent: [ nil ] ])
			reject: [ :each | each isNil ].
	isExamples := [ :aPackage | aPackage name endsWith: '-Examples' ].
	self
		assert: (GtLWorkbenchPackages packageNames , #('Gt4Llm-AgentSessions-Examples')
				count: [ :each | each endsWith: '-Examples' ])
		equals: 8.
	theExamplePackages := thePackages select: isExamples.
	theExampleClasses := theExamplePackages
			flatCollect: [ :each | each definedClasses ]
			as: IdentitySet.
	theExampleNames := theExampleClasses collect: [ :each | each name ] as: Set.
	theExampleSelectors := self
			selectorsSentBy: (thePackages reject: isExamples)
			onlyImplementedIn: theExamplePackages.
	theFound := OrderedCollection new.
	(thePackages reject: isExamples)
		do: [ :aPackage | 
			(aPackage tagNames includes: 'Examples')
				ifTrue: [ theFound add: aPackage name , ' has an Examples tag' ].
			aPackage definedClasses
				do: [ :aClass | 
					(aClass methods , aClass classSide methods
						anySatisfy: [ :each | each hasPragmaNamed: #gtExample ])
						ifTrue: [ theFound add: aClass name , ' has examples' ].
					(theExampleClasses includes: aClass superclass)
						ifTrue: [ theFound add: aClass name , ' subclasses ' , aClass superclass name ] ].
			aPackage methods
				do: [ :aMethod | 
					((self literalsOf: aMethod)
						select: [ :each | 
							(each isVariableBinding and: [ theExampleClasses includes: each value ])
								or: [ each isSymbol and: [ theExampleNames includes: each ] ] ])
						do: [ :each | 
							theFound
								add: aMethod printString , ' names '
										, (each isSymbol ifTrue: [ each ] ifFalse: [ each key ]) ].
					(aMethod messages select: [ :each | theExampleSelectors includes: each ])
						do: [ :each | theFound add: aMethod printString , ' sends #' , each ] ] ].
	self
		assert: theFound isEmpty
		description: [ 'examples outside the examples packages: ' , (', ' join: theFound) ].
	^ theFound asArray
]

{ #category : 'fixtures' }
GtLWorkbenchRepositoryExamples >> literalsOf: aMethod [
	"Its literals and those of its blocks: a reference inside a block is a literal of that block only."

	^ {aMethod} , aMethod allBlocks asArray flatCollect: [ :each | each literals ]
]

{ #category : 'fixtures' }
GtLWorkbenchRepositoryExamples >> logicalDatabaseIn: aRoot [
	"Its properties are a file of aRoot, as the image's are in pharo-local/lepiter."

	^ (LeLogicalDatabase primaryDB: LeDatabase new)
		properties: (LeLogicalDatabaseProperties new
				localFile: aRoot / 'logical-database.properties');
		yourself
]

{ #category : 'fixtures' }
GtLWorkbenchRepositoryExamples >> pageInSections [
	"A page in the layout of the workbench's pages: an introduction, then each heading a snippet of its own with its section as its children, a sub-heading nested the same way; a list of one-line items is one snippet, a list with a sub-list one snippet per item, and a fenced code block may hold blank lines and # comments."

	| aPage aRules aRecipes aDebug |
	aPage := LePage named: 'Recipes in sections'.
	aPage addSnippet: (LeTextSnippet string: 'This page teaches the workbench.').
	aRules := aPage addSnippet: (LeTextSnippet string: '# Rules').
	aRules addSnippet: (LeTextSnippet string: 'Ask before deleting.').
	aRules
		addSnippet: (LeTextSnippet
				string: (String lf join: #('Two more:' '- stop first' '- keep the folder'))).
	aRecipes := aPage addSnippet: (LeTextSnippet string: '# Recipes').
	aRecipes addSnippet: (LeTextSnippet string: 'Launch one work session.').
	aRecipes
		addSnippet: (LeTextSnippet
				string: (String lf join: #('```bash' 'make' '' '# then install' 'make install' '```'))).
	aDebug := aRecipes addSnippet: (LeTextSnippet string: '## Debug').
	aDebug addSnippet: (LeTextSnippet string: 'Read, in this order:').
	aDebug
		addSnippet: (LeTextSnippet
				string: (String lf join: #('- the status' '  - its state' '  - its gates'))).
	aDebug addSnippet: (LeTextSnippet string: '- the journal').
	aDebug addSnippet: (LePharoSnippet code: '1 + 2').
	^ aPage
]

{ #category : 'examples' }
GtLWorkbenchRepositoryExamples >> registrationAddsTheDatabaseOfTheCheckoutOnce [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-14.8 the registration finds the checkout of the repository that holds the workbench package, whatever its folder is called, adds its lepiter folder to the logical database and registers its URL, absolute for a checkout outside the image directory; registering again does nothing'>
	| aRoot aCheckout aLogicalDatabase aRegistration anAgain theRepositories |
	aRoot := FileSystem memory root.
	aCheckout := self checkoutAt: aRoot / 'src' / 'my-workbench-clone'.
	aLogicalDatabase := self logicalDatabaseIn: aRoot.
	theRepositories := self repositoriesWith: aCheckout in: aRoot.
	aRegistration := (GtLWorkbenchLepiterRegistration
			inRepositories: theRepositories
			logicalDatabase: aLogicalDatabase
			imageDirectory: aRoot / 'image') register.
	self assert: aRegistration directory equals: aCheckout / 'lepiter'.
	self assert: aRegistration isRegistered.
	self assert: aRegistration database databaseName equals: 'Agent Workbench'.
	self assert: aRegistration database uuid asString equals: self databaseUuid.
	self assert: (aLogicalDatabase databases includes: aRegistration database).
	self
		assert: aLogicalDatabase properties registeredDatabaseUrls
		equals: {(aCheckout / 'lepiter') asLepiterZnUrl}.
	self
		assert: aRegistration outcome
		equals: 'registered file:///src/my-workbench-clone/lepiter'.
	anAgain := (GtLWorkbenchLepiterRegistration
			inRepositories: theRepositories
			logicalDatabase: aLogicalDatabase
			imageDirectory: aRoot / 'image') register.
	self assert: anAgain database == aRegistration database.
	self assert: aLogicalDatabase databases size equals: 2.
	self assert: aLogicalDatabase properties registeredDatabaseUrls size equals: 1.
	self
		assert: anAgain outcome
		equals: 'nothing to do: the logical database has the database ''Agent Workbench'' from file:///src/my-workbench-clone/lepiter'.
	self stopMonitorsOf: aLogicalDatabase.
	^ aRegistration
]

{ #category : 'examples' }
GtLWorkbenchRepositoryExamples >> registrationCreatesTheFolderOfTheRegisteredUrls [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-14.8 in an image that has no pharo-local/lepiter yet, as a GT release, the registration creates that folder and saves the registered URL there, so the database is registered for the next start too and never only in memory'>
	| aRoot aCheckout aLogicalDatabase aRegistration aPropertiesFile |
	aRoot := FileSystem memory root.
	aCheckout := self checkoutAt: aRoot / 'gt4llm-workbench'.
	aPropertiesFile := aRoot / 'image' / 'pharo-local' / 'lepiter'
			/ 'logical-database.properties'.
	aLogicalDatabase := (LeLogicalDatabase primaryDB: LeDatabase new)
			properties: (LeLogicalDatabaseProperties new localFile: aPropertiesFile);
			yourself.
	self assert: aPropertiesFile parent exists not.
	aRegistration := (GtLWorkbenchLepiterRegistration
			inRepositories: (self repositoriesWith: aCheckout in: aRoot)
			logicalDatabase: aLogicalDatabase
			imageDirectory: aRoot / 'image') register.
	self
		assert: aRegistration outcome
		equals: 'registered file:///gt4llm-workbench/lepiter'.
	self assert: aPropertiesFile exists.
	self
		assert: (LeLogicalDatabaseProperties new localFile: aPropertiesFile)
				registeredDatabaseUrls
		equals: {(aCheckout / 'lepiter') asLepiterZnUrl}.
	self assert: (aLogicalDatabase databases includes: aRegistration database).
	self stopMonitorsOf: aLogicalDatabase.
	^ aRegistration
]

{ #category : 'examples' }
GtLWorkbenchRepositoryExamples >> registrationDoesNothingWhenTheDatabaseIsThere [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-14.8 when the logical database has the checkout''s database, from wherever it was loaded, the registration adds no second one, registers no URL, reloads nothing, and its outcome and facts name the database found and where it is from'>
	| aRoot aCheckout aLogicalDatabase anExisting aRegistration |
	aRoot := FileSystem memory root.
	aCheckout := self checkoutAt: aRoot / 'gt4llm-workbench'.
	aLogicalDatabase := self logicalDatabaseIn: aRoot.
	anExisting := LeLocalStoreLoad current
			localRoot: (self checkoutAt: aRoot / 'older-checkout') / 'lepiter';
			loadAndMonitorWithDelay: nil.
	aLogicalDatabase addDB: anExisting.
	aRegistration := (GtLWorkbenchLepiterRegistration
			inRepositories: (self repositoriesWith: aCheckout in: aRoot)
			logicalDatabase: aLogicalDatabase
			imageDirectory: aRoot / 'image') register.
	self assert: aRegistration database == anExisting.
	self assert: aLogicalDatabase databases size equals: 2.
	self assert: aLogicalDatabase properties registeredDatabaseUrls isEmpty.
	self
		assert: aRegistration outcome
		equals: 'nothing to do: the logical database has the database ''Agent Workbench'' from file:///older-checkout/lepiter'.
	self
		assert: (aRegistration facts
				detect: [ :each | each key = 'Found in the logical database' ]) value
		equals: '''Agent Workbench'' from file:///older-checkout/lepiter'.
	self
		assert: (aRegistration facts detect: [ :each | each key = 'Lepiter folder' ]) value
		equals: '/gt4llm-workbench/lepiter'.
	self stopMonitorsOf: aLogicalDatabase.
	^ aRegistration
]

{ #category : 'examples' }
GtLWorkbenchRepositoryExamples >> registrationIsRelativeToTheImageWhenTheCheckoutIsInsideIt [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-14.8 a checkout inside the image directory, as Iceberg clones it, is registered relative to the image directory, so that a copy of the installation opens its own checkout, and is loaded from under the image directory the registration was given; a checkout elsewhere is registered with its absolute path'>
	| aRoot anInside anOutside aLogicalDatabase |
	aRoot := FileSystem memory root.
	aLogicalDatabase := self logicalDatabaseIn: aRoot.
	anInside := GtLWorkbenchLepiterRegistration
			directory: aRoot / 'image' / 'pharo-local' / 'iceberg' / 'feenkcom'
					/ 'gt4llm-workbench' / 'lepiter'
			logicalDatabase: aLogicalDatabase
			imageDirectory: aRoot / 'image'.
	self
		assert: anInside location
		equals: aRoot / 'image' / 'pharo-local' / 'iceberg' / 'feenkcom' / 'gt4llm-workbench'
				/ 'lepiter'.
	self assert: anInside location fileSystem == aRoot fileSystem.
	self
		assert: anInside url asString
		equals: 'file:///%7BimageDirectory%7D/pharo-local/iceberg/feenkcom/gt4llm-workbench/lepiter'.
	anOutside := GtLWorkbenchLepiterRegistration
			directory: aRoot / 'work' / 'gt4llm-workbench' / 'lepiter'
			logicalDatabase: aLogicalDatabase
			imageDirectory: aRoot / 'image'.
	self
		assert: anOutside location
		equals: aRoot / 'work' / 'gt4llm-workbench' / 'lepiter'.
	self
		assert: anOutside url asString
		equals: 'file:///work/gt4llm-workbench/lepiter'.
	^ anInside
]

{ #category : 'examples' }
GtLWorkbenchRepositoryExamples >> registrationKnowsACheckoutDatabaseOfAnyNameByItsNameOrUuid [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-14.8 the registration recognises the checkout''s database by the uuid or name in its lepiter.properties, whatever that name is, so a checkout whose database has another name than Agent Workbench is still loaded only once'>
	| aRoot aCheckout aLogicalDatabase theRepositories aFirst aSecond aRenamed |
	aRoot := FileSystem memory root.
	aCheckout := self
			checkoutAt: aRoot / 'gt4llm'
			named: 'gt4llm'
			uuid: '11111111-e6c6-443e-a174-875378587f77'.
	aLogicalDatabase := self logicalDatabaseIn: aRoot.
	theRepositories := self repositoriesWith: aCheckout in: aRoot.
	aFirst := (GtLWorkbenchLepiterRegistration
			inRepositories: theRepositories
			logicalDatabase: aLogicalDatabase
			imageDirectory: aRoot / 'image') register.
	aSecond := (GtLWorkbenchLepiterRegistration
			inRepositories: theRepositories
			logicalDatabase: aLogicalDatabase
			imageDirectory: aRoot / 'image') register.
	self assert: aFirst outcome equals: 'registered file:///gt4llm/lepiter'.
	self assert: aSecond database == aFirst database.
	self
		assert: aSecond outcome
		equals: 'nothing to do: the logical database has the database ''gt4llm'' from file:///gt4llm/lepiter'.
	self assert: aLogicalDatabase databases size equals: 2.
	self assert: aLogicalDatabase properties registeredDatabaseUrls size equals: 1.
	aFirst database databaseName: 'renamed'.
	aRenamed := (GtLWorkbenchLepiterRegistration
			inRepositories: theRepositories
			logicalDatabase: aLogicalDatabase
			imageDirectory: aRoot / 'image') register.
	self assert: aRenamed database == aFirst database.
	self assert: aLogicalDatabase databases size equals: 2.
	self stopMonitorsOf: aLogicalDatabase.
	^ aSecond
]

{ #category : 'examples' }
GtLWorkbenchRepositoryExamples >> registrationWithoutACheckoutSaysWhyAndChangesNothing [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-14.8 without a repository that holds the workbench package, or with a checkout that has no Lepiter database, the registration adds nothing and its outcome says why'>
	| aRoot aLogicalDatabase aWithoutRepository aWithoutDatabase |
	aRoot := FileSystem memory root.
	aLogicalDatabase := self logicalDatabaseIn: aRoot.
	aWithoutRepository := (GtLWorkbenchLepiterRegistration
			inRepositories: (self repositoriesWith: aRoot / 'gt4llm-workbench' in: aRoot)
					allButLast
			logicalDatabase: aLogicalDatabase
			imageDirectory: aRoot / 'image') register.
	self assert: aWithoutRepository directory isNil.
	self
		assert: aWithoutRepository outcome
		equals: 'not registered: no Iceberg repository holds the package Gt4Llm-Workbench, so its Lepiter folder is not known'.
	(aRoot / 'gt4llm-workbench') ensureCreateDirectory.
	aWithoutDatabase := (GtLWorkbenchLepiterRegistration
			inRepositories: (self repositoriesWith: aRoot / 'gt4llm-workbench' in: aRoot)
			logicalDatabase: aLogicalDatabase
			imageDirectory: aRoot / 'image') register.
	self
		assert: aWithoutDatabase outcome
		equals: 'not registered: /gt4llm-workbench/lepiter is not a Lepiter database: it has no lepiter.properties'.
	self assert: aWithoutDatabase database isNil.
	self assert: aLogicalDatabase databases size equals: 1.
	self assert: aLogicalDatabase properties registeredDatabaseUrls isEmpty.
	^ aWithoutDatabase
]

{ #category : 'fixtures' }
GtLWorkbenchRepositoryExamples >> repositoriesWith: aCheckout in: aRoot [
	"gt4llm, and a clone of the workbench's repository in a folder of another name."

	^ {GtLFakeIcebergRepository
			named: 'gt4llm'
			location: aRoot / 'gt4llm'
			packageNames: #('Gt4LlmCore' 'Gt4Llm-ACP').
		GtLFakeIcebergRepository
			named: aCheckout basename
			location: aCheckout
			packageNames: #('BaselineOfGt4LlmWorkbench' 'Gt4Llm-Workbench-AgentImage' 'Gt4Llm-Workbench' 'Gt4Llm-Workbench-Requirements')}
]

{ #category : 'fixtures' }
GtLWorkbenchRepositoryExamples >> selectorsSentBy: theSenders onlyImplementedIn: thePackages [
	"The selectors that methods of theSenders send and that only methods of thePackages implement, extension methods included: such a send fails where thePackages are not loaded."

	| theCandidates |
	theCandidates := thePackages
			flatCollect: [ :each | each methods collect: [ :aMethod | aMethod selector ] ]
			as: Set.
	^ (theSenders
		flatCollect: [ :each | each methods flatCollect: [ :aMethod | aMethod messages ] as: Set ]
		as: Set)
		select: [ :aSelector | 
			(theCandidates includes: aSelector)
				and: [ (SystemNavigation default allImplementorsOf: aSelector)
						allSatisfy: [ :each | thePackages includes: each package ] ] ]
]

{ #category : 'fixtures' }
GtLWorkbenchRepositoryExamples >> stopMonitorsOf: aLogicalDatabase [
	"The examples load memory databases with monitors; stopped, they leave nothing running."

	aLogicalDatabase databases do: [ :each | each stopMonitoring ].
	self
		assert: (aLogicalDatabase databases
				noneSatisfy: [ :each | each hasMonitor and: [ each monitor isRunning ] ])
]

{ #category : 'examples' }
GtLWorkbenchRepositoryExamples >> theWorkbenchTextsTakeTheirGreyFromTheTextStyles [
	"A grey text of the workbench's elements and views, a hint, a note, a caption or a detail, takes its colour from GtLTextStyles (hintColor, detailColor or an aptitude), so that one change of a look reaches all of them: no method gives a foreground a grey of its own, and no method but GtLTextStyles's answers one, as a helper that picks a text's colour would. Greys that are no text look stay: a background, a border, a bar of a chart, the colour of a state. The packages below the workbench (Host, Operations, the agent image's package) cannot send to GtLTextStyles and keep their own."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.14 the workbench''s small texts are readable and have one place for their looks'>
	| theRegexes theOwnGreys |
	theRegexes := {'foreground\:[^.;]*Color (gray|darkGray)' asRegex.
			'\^ *Color (gray|darkGray)' asRegex}.
	theOwnGreys := ((PackageOrganizer default packageNamed: 'Gt4Llm-Workbench')
			methods
			select: [ :each | 
				each methodClass instanceSide ~~ GtLTextStyles
					and: [ theRegexes anySatisfy: [ :aRegex | aRegex search: each sourceCode ] ] ])
			collect: [ :each | each printString ].
	self
		assert: theOwnGreys isEmpty
		description: [ 'texts with a grey of their own: '
				, (', ' join: theOwnGreys asSortedCollection) ].
	^ theOwnGreys
]

{ #category : 'fixtures' }
GtLWorkbenchRepositoryExamples >> withoutTheWorkbenchBaseline [
	self
		assert: (PackageOrganizer default includesPackageNamed: 'BaselineOfGt4LlmWorkbench') not.
	^ 'BaselineOfGt4LlmWorkbench is not loaded in this image: the workbench packages came without it'
]

{ #category : 'fixtures' }
GtLWorkbenchRepositoryExamples >> workbenchBaseline [
	"Looked up by name: agent images, and workbench images built from an export without it, have the packages without the baseline."

	^ Smalltalk globals at: #BaselineOfGt4LlmWorkbench ifAbsent: [ nil ]
]

{ #category : 'examples' }
GtLWorkbenchRepositoryExamples >> workbenchBaselineListsOnlyItsOwnPackages [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-14.5 the baseline of the workbench''s repository lists only its own packages, each after the packages it requires: Host, Operations, Operations-Beacon, Operations-Images, the agent-image package, the workbench, the requirements layer, the example client package, then the examples package of each, which requires its package and the examples packages it uses, and no baseline of GT or gt4llm; the group Core is every package a workbench image runs, the group ExampleClient the package of the example client steps, the group Examples every examples package, and default adds the requirements package, ExampleClient and Examples'>
	| aBaseline aSpec theProjects thePackages |
	aBaseline := self workbenchBaseline
			ifNil: [ ^ self withoutTheWorkbenchBaseline ].
	aSpec := aBaseline project version spec.
	theProjects := OrderedCollection new.
	thePackages := OrderedCollection new.
	aSpec packages map values
		do: [ :each | 
			each
				projectDo: [ :aProject | theProjects add: aProject name ]
				packageDo: [ :aPackage | thePackages add: aPackage name -> aPackage requires asArray ]
				groupDo: [ :aGroup |  ] ].
	self assert: theProjects isEmpty.
	self
		assert: (thePackages asArray sortedAs: [ :each | each key ]) asArray
		equals: ({'Gt4Llm-Host' -> #().
				'Gt4Llm-Operations' -> #('Gt4Llm-Host').
				'Gt4Llm-Operations-Beacon' -> #('Gt4Llm-Operations').
				'Gt4Llm-Operations-Images' -> #('Gt4Llm-Host' 'Gt4Llm-Operations').
				'Gt4Llm-Workbench'
					-> #('Gt4Llm-Operations-Beacon' 'Gt4Llm-Operations-Images' 'Gt4Llm-Workbench-AgentImage').
				'Gt4Llm-Workbench-AgentImage' -> #('Gt4Llm-Host' 'Gt4Llm-Operations').
				'Gt4Llm-Workbench-ExampleClient' -> #('Gt4Llm-Workbench-AgentImage').
				'Gt4Llm-Workbench-Requirements' -> #('Gt4Llm-Workbench').
				'Gt4Llm-Host-Examples' -> #('Gt4Llm-Host').
				'Gt4Llm-Operations-Examples'
					-> #('Gt4Llm-Operations' 'Gt4Llm-Host-Examples').
				'Gt4Llm-Operations-Beacon-Examples'
					-> #('Gt4Llm-Operations-Beacon' 'Gt4Llm-Host-Examples' 'Gt4Llm-Operations-Examples').
				'Gt4Llm-Operations-Images-Examples'
					-> #('Gt4Llm-Operations-Images' 'Gt4Llm-Host-Examples' 'Gt4Llm-Operations-Examples').
				'Gt4Llm-Workbench-AgentImage-Examples'
					-> #('Gt4Llm-Workbench-AgentImage' 'Gt4Llm-Host-Examples' 'Gt4Llm-Operations-Examples').
				'Gt4Llm-Workbench-Examples'
					-> #('Gt4Llm-Workbench' 'Gt4Llm-Workbench-ExampleClient' 'Gt4Llm-Host-Examples' 'Gt4Llm-Operations-Examples' 'Gt4Llm-Operations-Beacon-Examples' 'Gt4Llm-Workbench-AgentImage-Examples').
				'Gt4Llm-Workbench-Requirements-Examples'
					-> #('Gt4Llm-Workbench-Requirements' 'Gt4Llm-Workbench-Examples')}
				sortedAs: [ :each | each key ]) asArray.
	self
		assert: (aBaseline project version packages collect: [ :each | each name ]) asArray
		equals: #('Gt4Llm-Host' 'Gt4Llm-Operations' 'Gt4Llm-Operations-Beacon' 'Gt4Llm-Operations-Images' 'Gt4Llm-Workbench-AgentImage' 'Gt4Llm-Workbench' 'Gt4Llm-Workbench-Requirements' 'Gt4Llm-Workbench-ExampleClient' 'Gt4Llm-Host-Examples' 'Gt4Llm-Operations-Examples' 'Gt4Llm-Operations-Beacon-Examples' 'Gt4Llm-Operations-Images-Examples' 'Gt4Llm-Workbench-AgentImage-Examples' 'Gt4Llm-Workbench-Examples' 'Gt4Llm-Workbench-Requirements-Examples').
	self
		assert: ((aBaseline project version groups
				collect: [ :each | each name -> each includes asArray ]) asArray
				sortedAs: [ :each | each key ]) asArray
		equals: {'Core'
					-> #('Gt4Llm-Host' 'Gt4Llm-Operations' 'Gt4Llm-Operations-Beacon' 'Gt4Llm-Operations-Images' 'Gt4Llm-Workbench-AgentImage' 'Gt4Llm-Workbench').
				'ExampleClient' -> #('Gt4Llm-Workbench-ExampleClient').
				'Examples'
					-> #('Gt4Llm-Host-Examples' 'Gt4Llm-Operations-Examples' 'Gt4Llm-Operations-Beacon-Examples' 'Gt4Llm-Operations-Images-Examples' 'Gt4Llm-Workbench-AgentImage-Examples' 'Gt4Llm-Workbench-Examples' 'Gt4Llm-Workbench-Requirements-Examples').
				'default'
					-> #('Core' 'Gt4Llm-Workbench-Requirements' 'ExampleClient' 'Examples')}.
	^ aSpec
]

{ #category : 'examples' }
GtLWorkbenchRepositoryExamples >> workbenchBaselineLoadsItsPackagesInOneGo [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-14.5 a Metacello load of the workbench''s baseline loads its packages atomically, in one load, so that a class moved from one of its packages to another keeps its instances and subclasses when a running image is updated'>
	| aBaseline |
	aBaseline := self workbenchBaseline
			ifNil: [ ^ self withoutTheWorkbenchBaseline ].
	self assert: aBaseline project loadType equals: #atomic.
	self assert: aBaseline project version spec project loadType equals: #atomic.
	^ aBaseline project
]

{ #category : 'examples - pages' }
GtLWorkbenchRepositoryExamples >> workbenchPagesNestEachSectionUnderItsHeading [
	"Every page of the workbench's Lepiter database is written in fine-grained snippets: a heading is a text snippet that holds only the heading, the content of its section is its children, a sub-heading nested under its heading the same way, and a paragraph, a list or a code is a snippet of its own. It reads the pages as the page examples do (GtLWorkbenchScriptingExamples>>#workbenchPages), so it fails when this image has them nowhere."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-18.1 the pages of the workbench are written in fine-grained snippets: every heading is a snippet of its own, the content of its section is nested under it, a sub-heading under its heading the same way'>
	| aCheck |
	aCheck := GtLPageLayoutCheck
			pages: GtLWorkbenchScriptingExamples new workbenchPages.
	self assert: aCheck pages notEmpty.
	self
		assert: aCheck problems isEmpty
		description: [ 'pages out of their layout: '
				, (aCheck problems first: (aCheck problems size min: 5)) asArray printString ].
	^ aCheck
]
