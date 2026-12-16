"
I am the requirements of one namespace, such as agent-workbench: the entries of a STON data file in the checkout of the repository that holds my packages (or a file set for my namespace), and the packages whose examples name them in <gtLRequirement:> tags. I find the ids a tag text starts with. My class-side gtLRequirement: is the selector of the tag and says how a tag links to me.
"
Class {
	#name : 'GtLRequirementCatalog',
	#superclass : 'Object',
	#instVars : [
		'namespace',
		'title',
		'packageNames',
		'dataPath',
		'requirements',
		'problem',
		'dataFile'
	],
	#classVars : [
		'DataFiles'
	],
	#category : 'Gt4Llm-Workbench-Requirements-Model',
	#package : 'Gt4Llm-Workbench-Requirements',
	#tag : 'Model'
}

{ #category : 'settings' }
GtLRequirementCatalog class >> dataFiles [
	^ DataFiles ifNil: [ DataFiles := Dictionary new ]
]

{ #category : 'instance creation' }
GtLRequirementCatalog class >> default [
	^ self workbench load
]

{ #category : 'tag' }
GtLRequirementCatalog class >> gtLRequirement: aTagText [
	"This is the selector of the tag an example names its requirements with:
	<gtLRequirement: 'agent-workbench/request-12.1 agent-workbench/rule-4 what the example shows'>
	The tag starts with one or more ids; the part of an id before the slash is the namespace of a catalog (agent-workbench is the one of my class-side method workbench), the rest its entry in the catalog's data file. The words after the ids say what the example shows. The tag is plain data: the workbench packages carry it without this package, which only reads it.
	Evaluated, I answer the requirements of the workbench catalog a tag text names, or an id with no text when the data file does not have it."

	| aCatalog |
	aCatalog := self default.
	^ (aCatalog idsIn: aTagText) collect: [ :each | aCatalog requirementAt: each ]
]

{ #category : 'instance creation' }
GtLRequirementCatalog class >> namespace: aNamespace fromString: aString [
	"A catalog read from STON text, for examples: it covers no package and has no repository; its data file is a memory file with the text, so a reload reads the same text."

	| aFile |
	aFile := FileSystem memory / 'requirements.ston'.
	aFile writeStreamDo: [ :aStream | aStream nextPutAll: aString ].
	^ (self new
		setNamespace: aNamespace
		title: aNamespace
		packageNames: #()
		dataPath: nil)
		dataFile: aFile;
		load;
		yourself
]

{ #category : 'settings' }
GtLRequirementCatalog class >> useDataFile: aFileReference forNamespace: aNamespace [
	"Reads the catalog of aNamespace from aFileReference instead of the file in its repository; nil goes back to the repository."

	aFileReference
		ifNil: [ self dataFiles removeKey: aNamespace ifAbsent: [ nil ] ]
		ifNotNil: [ self dataFiles at: aNamespace put: aFileReference asFileReference ]
]

{ #category : 'instance creation' }
GtLRequirementCatalog class >> workbench [
	"The requirements of the Agent Workbench, read from doc/requirements.ston of the repository that holds its packages (gt4llm-workbench)."

	^ self new
		setNamespace: 'agent-workbench'
		title: 'Agent Workbench'
		packageNames: #('Gt4Llm-Workbench-Session' 'Gt4Llm-Workbench' 'Gt4Llm-Workbench-Requirements')
		dataPath: 'doc/requirements.ston'
]

{ #category : 'accessing' }
GtLRequirementCatalog >> at: anId [
	^ requirements at: anId
]

{ #category : 'accessing' }
GtLRequirementCatalog >> at: anId ifAbsent: aBlock [
	^ requirements at: anId ifAbsent: aBlock
]

{ #category : 'data file' }
GtLRequirementCatalog >> dataFile [
	"The file the texts come from: mine when one was given, else the one set for my namespace, else dataPath in the checkout of my repository; nil when none is known."

	dataFile ifNotNil: [ ^ dataFile ].
	self class dataFiles at: namespace ifPresent: [ :aFile | ^ aFile ].
	^ self repositoryLocation
		ifNotNil: [ :aDirectory | self dataFileIn: aDirectory ]
]

{ #category : 'data file' }
GtLRequirementCatalog >> dataFile: aFileReference [
	dataFile := aFileReference
]

{ #category : 'data file' }
GtLRequirementCatalog >> dataFileDescription [
	^ String
		streamContents: [ :aStream | 
			aStream
				nextPutAll: 'Requirements of ' , title , ' (namespace ' , namespace , ')'.
			aStream cr.
			self dataFile
				ifNil: [ aStream
						nextPutAll: 'data file: none, no Iceberg repository holds any of ' , self packagesText
								, ' and none set' ]
				ifNotNil: [ :aFile | aStream nextPutAll: 'data file: ' , aFile fullName ].
			aStream cr.
			problem
				ifNil: [ aStream
						print: requirements size;
						nextPutAll: ' entries read' ]
				ifNotNil: [ aStream nextPutAll: problem ] ]
]

{ #category : 'data file' }
GtLRequirementCatalog >> dataFileIn: aDirectory [
	dataPath ifNil: [ ^ nil ].
	^ aDirectory resolveString: dataPath
]

{ #category : 'views' }
GtLRequirementCatalog >> gtDataFileFor: aView [
	<gtView>
	^ aView textEditor
		title: 'Data file';
		priority: 30;
		text: [ self dataFileDescription ]
]

{ #category : 'views' }
GtLRequirementCatalog >> gtEntriesFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Entries';
		priority: 10;
		items: [ self requirements ];
		column: 'Id'
			text: [ :each | each localIdIn: self ]
			width: 140;
		column: 'Title'
			text: [ :each | each title ifNil: [ '' ] ]
			width: 260;
		column: 'Text' text: [ :each | each text ifNil: [ '' ] ]
]

{ #category : 'tags' }
GtLRequirementCatalog >> idOfWord: aWord [
	| anId |
	anId := aWord.
	[ anId notEmpty and: [ ',.:;' includes: anId last ] ]
		whileTrue: [ anId := anId allButLast ].
	^ anId size > self idPrefix size ifTrue: [ anId ] ifFalse: [ nil ]
]

{ #category : 'tags' }
GtLRequirementCatalog >> idPrefix [
	^ namespace , '/'
]

{ #category : 'tags' }
GtLRequirementCatalog >> idsIn: aTagText [
	"The ids at the start of a tag text, in order and once each: the words that begin with my namespace and a slash, up to the first word that does not."

	| theIds |
	theIds := OrderedCollection new.
	(aTagText substrings: ' ')
		do: [ :aWord | 
			(aWord beginsWith: self idPrefix) ifFalse: [ ^ theIds asArray ].
			(self idOfWord: aWord)
				ifNotNil: [ :anId | (theIds includes: anId) ifFalse: [ theIds add: anId ] ] ].
	^ theIds asArray
]

{ #category : 'accessing' }
GtLRequirementCatalog >> includesId: anId [
	^ requirements includesKey: anId
]

{ #category : 'structure' }
GtLRequirementCatalog >> isGroup: aRequirement [
	^ (self membersOf: aRequirement) notEmpty
]

{ #category : 'accessing' }
GtLRequirementCatalog >> isLoaded [
	^ problem isNil and: [ requirements notEmpty ]
]

{ #category : 'structure' }
GtLRequirementCatalog >> isMember: aRequirement [
	^ (self parentIdOf: aRequirement id)
		ifNil: [ false ]
		ifNotNil: [ :anId | self includesId: anId ]
]

{ #category : 'reading' }
GtLRequirementCatalog >> load [
	"Reads the data file again; without it the catalog is empty and says why, and the coverage shows the ids its tags name."

	| aFile |
	requirements := OrderedDictionary new.
	problem := nil.
	aFile := self dataFile.
	aFile
		ifNil: [ problem := 'texts not loaded: no data file (no Iceberg repository holds any of '
					, self packagesText , ')'.
			^ self ].
	aFile exists
		ifFalse: [ problem := 'texts not loaded: ' , aFile fullName , ' does not exist'.
			^ self ].
	^ [ self readFrom: aFile contents ]
		on: Error
		do: [ :anError | 
			requirements := OrderedDictionary new.
			problem := 'texts not loaded: ' , aFile fullName , ': '
					, anError messageText asString.
			self ]
]

{ #category : 'structure' }
GtLRequirementCatalog >> membersOf: aRequirement [
	"The entries one level below a group, such as client-6.4 below client-6."

	| aPrefix |
	aPrefix := aRequirement id , '.'.
	^ self requirements
		select: [ :each | 
			(each id beginsWith: aPrefix)
				and: [ ((each id allButFirst: aPrefix size) includes: $.) not ] ]
]

{ #category : 'accessing' }
GtLRequirementCatalog >> namespace [
	^ namespace
]

{ #category : 'accessing' }
GtLRequirementCatalog >> packageNames [
	^ packageNames
]

{ #category : 'data file' }
GtLRequirementCatalog >> packagesText [
	packageNames isEmpty ifTrue: [ ^ 'its packages (it names none)' ].
	^ ', ' join: packageNames
]

{ #category : 'structure' }
GtLRequirementCatalog >> parentIdOf: anId [
	| aLocalId |
	aLocalId := anId allButFirst: self idPrefix size.
	(aLocalId includes: $.) ifFalse: [ ^ nil ].
	^ self idPrefix , (aLocalId copyUpToLast: $.)
]

{ #category : 'printing' }
GtLRequirementCatalog >> printOn: aStream [
	aStream
		nextPutAll: 'Requirements of ';
		nextPutAll: title;
		nextPutAll: ' (';
		print: requirements size;
		nextPutAll: ' entries)'
]

{ #category : 'accessing' }
GtLRequirementCatalog >> problem [
	"Why the texts are missing, or nil when the data file was read."

	^ problem
]

{ #category : 'structure' }
GtLRequirementCatalog >> provableRequirements [
	"The requirements an example proves directly: a group such as client-6 counts through its members."

	^ self requirements reject: [ :each | self isGroup: each ]
]

{ #category : 'reading' }
GtLRequirementCatalog >> readFrom: aString [
	"Replaces my entries with those of the STON text."

	| theRequirements |
	theRequirements := OrderedDictionary new.
	(STON fromString: aString)
		do: [ :each | 
			| aRequirement |
			aRequirement := GtLRequirement
					id: (each at: #id)
					title: (each at: #title ifAbsent: [ nil ])
					text: (each at: #text ifAbsent: [ nil ])
					verdict: (each at: #verdict ifAbsent: [ nil ]).
			theRequirements at: aRequirement id put: aRequirement ].
	requirements := theRequirements.
	problem := nil
]

{ #category : 'data file' }
GtLRequirementCatalog >> repositoryLocation [
	^ self repositoryLocationIn: IceRepository registry
]

{ #category : 'data file' }
GtLRequirementCatalog >> repositoryLocationIn: theRepositories [
	^ (theRepositories
		detect: [ :each | packageNames anySatisfy: [ :aName | each includesPackageNamed: aName ] ]
		ifNone: [ nil ]) ifNotNil: [ :aRepository | aRepository location ]
]

{ #category : 'accessing' }
GtLRequirementCatalog >> requirementAt: anId [
	"The entry of the data file, or one with the id only."

	^ requirements at: anId ifAbsent: [ GtLRequirement id: anId ]
]

{ #category : 'accessing' }
GtLRequirementCatalog >> requirements [
	^ requirements values
]

{ #category : 'tags' }
GtLRequirementCatalog >> sentenceIn: aTagText [
	"What the example shows: the words after the ids."

	| theWords |
	theWords := (aTagText substrings: ' ') readStream.
	[ theWords atEnd not and: [ theWords peek beginsWith: self idPrefix ] ]
		whileTrue: [ theWords next ].
	^ ' ' join: theWords upToEnd
]

{ #category : 'initialization' }
GtLRequirementCatalog >> setNamespace: aNamespace title: aTitle packageNames: thePackageNames dataPath: aPath [
	namespace := aNamespace.
	title := aTitle.
	packageNames := thePackageNames.
	dataPath := aPath.
	requirements := OrderedDictionary new
]

{ #category : 'accessing' }
GtLRequirementCatalog >> title [
	^ title
]
