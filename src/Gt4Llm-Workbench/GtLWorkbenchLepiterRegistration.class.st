"
I am the registration of the Agent Workbench's Lepiter database in the image.

I add it to the image's logical database, so that its pages, the workbench agent's skill page among them, are found by their titles. The database is the lepiter folder of the checkout of the repository that holds the package Gt4Llm-Workbench, whatever the checkout's folder is called ({{gtMethod:GtLWorkbenchLepiterRegistration class>>#current}}). {{gtMethod:GtLWorkbenchLepiterRegistration>>#register}}, which the baseline's loadLepiter sends, loads it and saves its URL among the registered ones, so that it is there at the next start too. I add nothing when the logical database has the checkout's database already, recognised by its uuid or its name, and I reload no other database. A checkout inside the image directory, as Iceberg clones it, is registered relative to the image directory, so that a copy of the installation opens its own checkout; a checkout elsewhere is registered by its absolute path.

After register, my outcome says what I did or why I did nothing (no repository holds the package, the folder is not a Lepiter database), and my Facts view shows the checkout's database, the URL and what the logical database has.
"
Class {
	#name : 'GtLWorkbenchLepiterRegistration',
	#superclass : 'Object',
	#instVars : [
		'directory',
		'logicalDatabase',
		'imageDirectory',
		'database',
		'outcome'
	],
	#category : 'Gt4Llm-Workbench-WorkbenchTools',
	#package : 'Gt4Llm-Workbench',
	#tag : 'WorkbenchTools'
}

{ #category : 'instance creation' }
GtLWorkbenchLepiterRegistration class >> current [
	^ self
		inRepositories: IceRepository registry
		logicalDatabase: LeDatabasesRegistry defaultLogicalDatabase
		imageDirectory: FileLocator imageDirectory
]

{ #category : 'accessing' }
GtLWorkbenchLepiterRegistration class >> databaseName [
	^ 'Agent Workbench'
]

{ #category : 'instance creation' }
GtLWorkbenchLepiterRegistration class >> directory: aDirectoryOrNil logicalDatabase: aLogicalDatabase imageDirectory: anImageDirectory [
	^ self new
		setDirectory: aDirectoryOrNil
		logicalDatabase: aLogicalDatabase
		imageDirectory: anImageDirectory
]

{ #category : 'instance creation' }
GtLWorkbenchLepiterRegistration class >> inRepositories: theRepositories logicalDatabase: aLogicalDatabase imageDirectory: anImageDirectory [
	| aRepository |
	aRepository := theRepositories
			detect: [ :each | each includesPackageNamed: self packageName ]
			ifNone: [ nil ].
	^ self
		directory: (aRepository
				ifNotNil: [ aRepository location asFileReference / 'lepiter' ])
		logicalDatabase: aLogicalDatabase
		imageDirectory: anImageDirectory
]

{ #category : 'accessing' }
GtLWorkbenchLepiterRegistration class >> packageName [
	^ GtLWorkbench package name
]

{ #category : 'accessing' }
GtLWorkbenchLepiterRegistration >> checkoutProperty: aKey [
	"A value of the lepiter.properties of the checkout, read as Lepiter reads it; nil while the checkout has no Lepiter database."

	self problem ifNotNil: [ ^ nil ].
	^ (LeLocalStoreLoad current
		localRoot: directory;
		dbProperties) at: aKey ifAbsent: [ nil ]
]

{ #category : 'accessing' }
GtLWorkbenchLepiterRegistration >> database [
	"The database registered, or found registered already; nil before register and when it could not be."

	^ database
]

{ #category : 'printing' }
GtLWorkbenchLepiterRegistration >> descriptionOf: aDatabase [
	^ aDatabase databaseName printString
		, (aDatabase hasMonitor
				ifTrue: [ ' from ' , aDatabase storeLocation printString ]
				ifFalse: [ ', which is not stored' ])
]

{ #category : 'accessing' }
GtLWorkbenchLepiterRegistration >> directory [
	^ directory
]

{ #category : 'actions' }
GtLWorkbenchLepiterRegistration >> ensurePropertiesFolder [
	"A GT release can come without pharo-local/lepiter, the folder the registered URLs are saved in."

	logicalDatabase properties localFile
		ifNotNil: [ :aFile | aFile asFileReference parent ensureCreateDirectory ]
]

{ #category : 'accessing' }
GtLWorkbenchLepiterRegistration >> facts [
	^ {'Lepiter folder'
			-> (directory ifNil: [ 'unknown' ] ifNotNil: [ :aDirectory | aDirectory fullName ]).
		'Its database'
			-> ((self checkoutProperty: #databaseName)
					ifNil: [ 'unknown' ]
					ifNotNil: [ :aName | aName printString , ', uuid ' , (self checkoutProperty: #uuid) asString ]).
		'URL it registers'
			-> (self url ifNil: [ '' ] ifNotNil: [ :aUrl | aUrl asString ]).
		'Found in the logical database'
			-> (self registeredDatabase
					ifNil: [ 'none' ]
					ifNotNil: [ :aDatabase | self descriptionOf: aDatabase ]).
		'Problem' -> (self problem ifNil: [ 'none' ]).
		'Outcome' -> (outcome ifNil: [ 'not run' ])}
]

{ #category : 'views' }
GtLWorkbenchLepiterRegistration >> gtFactsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Facts';
		priority: 10;
		question: 'Which Lepiter database does the workbench''s checkout have, which database of this image''s logical database is it, and what did the registration do?';
		items: [ self facts ];
		column: 'Fact'
			text: [ :each | each key ]
			width: 200;
		column: 'Value' text: [ :each | each value ];
		send: [ :each | 
			each key = 'Found in the logical database'
				ifTrue: [ self registeredDatabase ifNil: [ each value ] ]
				ifFalse: [ each value ] ]
]

{ #category : 'testing' }
GtLWorkbenchLepiterRegistration >> isInsideTheImageDirectory [
	^ imageDirectory notNil
		and: [ directory notNil and: [ imageDirectory contains: directory ] ]
]

{ #category : 'testing' }
GtLWorkbenchLepiterRegistration >> isRegistered [
	^ self registeredDatabase notNil
]

{ #category : 'testing' }
GtLWorkbenchLepiterRegistration >> isTheCheckoutsDatabase: aDatabase [
	"By the uuid or name of the checkout's database; while the checkout cannot be read, by the name Agent Workbench."

	self problem ifNotNil: [ ^ aDatabase databaseName = self class databaseName ].
	^ (self checkoutProperty: #uuid) = aDatabase uuid asString
		or: [ (self checkoutProperty: #databaseName)
				ifNil: [ false ]
				ifNotNil: [ :aName | aName = aDatabase databaseName ] ]
]

{ #category : 'accessing' }
GtLWorkbenchLepiterRegistration >> location [
	"Where the database is loaded from: under the image directory, as a FileLocator in an image, when the checkout is inside it."

	self isInsideTheImageDirectory ifFalse: [ ^ directory ].
	^ imageDirectory resolve: (directory relativeTo: imageDirectory)
]

{ #category : 'accessing' }
GtLWorkbenchLepiterRegistration >> outcome [
	^ outcome
]

{ #category : 'printing' }
GtLWorkbenchLepiterRegistration >> printOn: aStream [
	aStream nextPutAll: 'Lepiter database ' , self class databaseName printString.
	outcome ifNotNil: [ aStream nextPutAll: ': ' , outcome ]
]

{ #category : 'accessing' }
GtLWorkbenchLepiterRegistration >> problem [
	directory
		ifNil: [ ^ 'no Iceberg repository holds the package ' , self class packageName
				, ', so its Lepiter folder is not known' ].
	directory isLepiterDatabaseFolder
		ifFalse: [ ^ directory fullName , ' is not a Lepiter database: it has no '
				, LepiterCoreDefaults databasePropertiesBasename ].
	^ nil
]

{ #category : 'actions' }
GtLWorkbenchLepiterRegistration >> register [
	self registeredDatabase
		ifNotNil: [ :aDatabase | 
			database := aDatabase.
			outcome := 'nothing to do: the logical database has the database '
					, (self descriptionOf: aDatabase).
			^ self ].
	self problem
		ifNotNil: [ :aText | 
			outcome := 'not registered: ' , aText.
			^ self ].
	self ensurePropertiesFolder.
	database := LeLocalStoreLoad current
			localRoot: self location;
			loadAndMonitorWithDelay: nil.
	[ logicalDatabase properties addRegisteredUrl: self url ]
		ifCurtailed: [ database stopMonitoring.
			database := nil ].
	logicalDatabase addDB: database.
	outcome := 'registered ' , self url asString.
	^ self
]

{ #category : 'accessing' }
GtLWorkbenchLepiterRegistration >> registeredDatabase [
	^ logicalDatabase databases
		detect: [ :each | self isTheCheckoutsDatabase: each ]
		ifNone: [ nil ]
]

{ #category : 'initialization' }
GtLWorkbenchLepiterRegistration >> setDirectory: aDirectoryOrNil logicalDatabase: aLogicalDatabase imageDirectory: anImageDirectory [
	directory := aDirectoryOrNil
			ifNotNil: [ :aDirectory | aDirectory asFileReference ].
	logicalDatabase := aLogicalDatabase.
	imageDirectory := anImageDirectory
]

{ #category : 'accessing' }
GtLWorkbenchLepiterRegistration >> url [
	directory ifNil: [ ^ nil ].
	self isInsideTheImageDirectory ifFalse: [ ^ directory asLepiterZnUrl ].
	^ (FileLocator imageDirectory resolve: (directory relativeTo: imageDirectory))
		asLepiterZnUrl
]
