"
I am the examples of the workbench's own repository: its baseline lists only its packages, and the registration of its Lepiter database adds the database of the checkout once, with a URL relative to the image when the checkout is inside it, does nothing when the database is there, and says why when there is no checkout.
"
Class {
	#name : 'GtLWorkbenchRepositoryExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
}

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

{ #category : 'fixtures' }
GtLWorkbenchRepositoryExamples >> databaseUuid [
	^ 'e48a3103-e6c6-443e-a174-875378587f77'
]

{ #category : 'fixtures' }
GtLWorkbenchRepositoryExamples >> logicalDatabaseIn: aRoot [
	"Its properties are a file of aRoot, as the image's are in pharo-local/lepiter."

	^ (LeLogicalDatabase primaryDB: LeDatabase new)
		properties: (LeLogicalDatabaseProperties new
				localFile: aRoot / 'logical-database.properties');
		yourself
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
			packageNames: #('BaselineOfGt4LlmWorkbench' 'Gt4Llm-Workbench-Session' 'Gt4Llm-Workbench' 'Gt4Llm-Workbench-Requirements')}
]

{ #category : 'fixtures' }
GtLWorkbenchRepositoryExamples >> stopMonitorsOf: aLogicalDatabase [
	"The examples load memory databases with monitors; stopped, they leave nothing running."

	aLogicalDatabase databases do: [ :each | each stopMonitoring ].
	self
		assert: (aLogicalDatabase databases
				noneSatisfy: [ :each | each hasMonitor and: [ each monitor isRunning ] ])
]

{ #category : 'fixtures' }
GtLWorkbenchRepositoryExamples >> withoutTheWorkbenchBaseline [
	self
		assert: (PackageOrganizer default includesPackageNamed: 'BaselineOfGt4LlmWorkbench') not.
	^ 'BaselineOfGt4LlmWorkbench is not loaded in this image: the workbench packages came without it'
]

{ #category : 'fixtures' }
GtLWorkbenchRepositoryExamples >> workbenchBaseline [
	"Looked up by name: session images, and managers built from an export without it, have the packages without the baseline."

	^ Smalltalk globals at: #BaselineOfGt4LlmWorkbench ifAbsent: [ nil ]
]

{ #category : 'examples' }
GtLWorkbenchRepositoryExamples >> workbenchBaselineListsOnlyItsOwnPackages [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-14.5 the baseline of the workbench''s repository lists only its three packages, Session, then the workbench, then the requirements layer, and no baseline of GT or gt4llm; the group Core is the two workbench packages, default adds the requirements package'>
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
		equals: {'Gt4Llm-Workbench' -> #('Gt4Llm-Workbench-Session').
				'Gt4Llm-Workbench-Requirements' -> #('Gt4Llm-Workbench').
				'Gt4Llm-Workbench-Session' -> #()}.
	self
		assert: ((aBaseline project version groups
				collect: [ :each | each name -> each includes asArray ]) asArray
				sortedAs: [ :each | each key ]) asArray
		equals: {'Core' -> #('Gt4Llm-Workbench-Session' 'Gt4Llm-Workbench').
				'default' -> #('Core' 'Gt4Llm-Workbench-Requirements')}.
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
