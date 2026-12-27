"
I am session.json, the descriptor of one work session.

I hold its id, name and title, its spec, its installation and image process, its conversations, its colours and its port plan. The workbench image writes me; the agent image only reads me, when its startup begins ({{gtClass:GtLStartupRun}}), to know its spec ({{gtClass:GtLWorkSessionSpec}}), its services and its port plan ({{gtClass:GtLPortPlan}}). {{gtMethod:GtLWorkSessionDescriptor class>>#readFromDirectory:}} reads me from a session folder. An image the workbench image starts gets the path of my file in an environment variable ({{gtMethod:GtLWorkSessionDescriptor class>>#markerVariable}}); an image started by hand finds me from its folder ({{gtMethod:GtLWorkSessionDescriptor class>>#forImageDirectory:}}).

My format ({{gtMethod:GtLWorkSessionDescriptor class>>#jsonFormat}}) decides how other versions are read: a file of an older format is brought to the current one by the format's migrations, or refused with what to do when none does; a file of a newer format is read, but I am read-only ({{gtMethod:GtLWorkSessionDescriptor>>#isReadOnly}}) with a problem unless it says it is compatible. Keys I do not know are kept at every level, so writing me back loses nothing a newer workbench wrote. A strategy of the spec that no loaded class reads is kept as it was read, and is one of my problems ({{gtMethod:GtLWorkSessionDescriptor>>#allProblems}}) unless it is a lifecycle or pre-copy hook.
"
Class {
	#name : 'GtLWorkSessionDescriptor',
	#superclass : 'Object',
	#traits : 'TGtLKeepsUnknownKeys',
	#classTraits : 'TGtLKeepsUnknownKeys classTrait',
	#instVars : [
		'id',
		'name',
		'title',
		'created',
		'spec',
		'installation',
		'conversations',
		'appearance',
		'transfer',
		'lastOutcome',
		'portPlan',
		'formatReading',
		'problems',
		'directory',
		'imageProcess',
		'hookRegistry',
		'unknownKeys',
		'setupResult',
		'startOperation'
	],
	#category : 'Gt4Llm-Workbench-AgentImage-Model',
	#package : 'Gt4Llm-Workbench-AgentImage',
	#tag : 'Model'
}

{ #category : 'accessing' }
GtLWorkSessionDescriptor class >> currentFormatVersion [
	^ self jsonFormat version
]

{ #category : 'accessing' }
GtLWorkSessionDescriptor class >> fileName [
	^ 'session.json'
]

{ #category : 'agent image' }
GtLWorkSessionDescriptor class >> forImageDirectory: anImageDirectory [
	| aDirectory |
	aDirectory := anImageDirectory.
	3
		timesRepeat: [ (aDirectory / self fileName) exists
				ifTrue: [ ^ self readFromDirectory: aDirectory ].
			aDirectory := aDirectory parent ].
	^ nil
]

{ #category : 'instance creation' }
GtLWorkSessionDescriptor class >> fromDictionary: aDictionary directory: aDirectory [
	^ self new
		directory: aDirectory;
		readFrom: aDictionary;
		yourself
]

{ #category : 'accessing' }
GtLWorkSessionDescriptor class >> jsonFileIn: aDirectory [
	^ GtLJsonFile on: aDirectory / self fileName format: self jsonFormat
]

{ #category : 'accessing' }
GtLWorkSessionDescriptor class >> jsonFormat [
	<gtLJsonFormat: #durable>
	^ (GtLFileFormat
		named: self fileName
		version: 2
		migrations: #())
		olderFileReason: 'was written before the agent image rename: recreate the work session';
		yourself
]

{ #category : 'agent image' }
GtLWorkSessionDescriptor class >> markerVariable [
	"The environment variable the workbench image sets when it starts an agent image: the full path of its session.json. An agent image knows it is one from this marker, not from where its files are."

	^ 'GTL_WORK_SESSION_DESCRIPTOR'
]

{ #category : 'instance creation' }
GtLWorkSessionDescriptor class >> readFromDirectory: aDirectory [
	^ self new
		directory: aDirectory;
		readReading: (self jsonFileIn: aDirectory) read;
		yourself
]

{ #category : 'accessing' }
GtLWorkSessionDescriptor >> allProblems [
	"My own problems and those of my spec's strategies that do not read back. A lifecycle or pre-copy hook that does not read back is not among them: it adds no actions and is a problem of the work session's row (GtLWorkSession>>#lifecycleHookProblems), never a reason to refuse an operation (DEC-72)."

	^ self problems
		, ((self spec unresolvedStrategies
				reject: [ :each | GtLWorkSessionSpec hookRoles includes: each role ])
				flatCollect: [ :each | each problemsFor: self ])
]

{ #category : 'accessing' }
GtLWorkSessionDescriptor >> appearance [
	^ appearance
]

{ #category : 'accessing' }
GtLWorkSessionDescriptor >> appearance: anAppearance [
	appearance := anAppearance
]

{ #category : 'converting' }
GtLWorkSessionDescriptor >> asDictionary [
	^ self withUnknownKeys: self writtenDictionary
]

{ #category : 'accessing' }
GtLWorkSessionDescriptor >> conversations [
	^ conversations ifNil: [ conversations := OrderedCollection new ]
]

{ #category : 'accessing' }
GtLWorkSessionDescriptor >> conversations: aCollection [
	conversations := aCollection
]

{ #category : 'accessing' }
GtLWorkSessionDescriptor >> created [
	^ created
]

{ #category : 'accessing' }
GtLWorkSessionDescriptor >> created: aDateAndTime [
	created := aDateAndTime
]

{ #category : 'private' }
GtLWorkSessionDescriptor >> dateAndTimeFrom: aValue [
	aValue ifNil: [ ^ nil ].
	aValue isNumber ifTrue: [ ^ DateAndTime fromUnixTime: aValue ].
	^ [ DateAndTime fromString: aValue ] on: Error do: [ :anError | nil ]
]

{ #category : 'converting' }
GtLWorkSessionDescriptor >> dictionaryWithSpec: aSpecDictionary [
	"hookRegistry, setupResult and startOperation are additive: written only when the workbench image names them."

	| aDictionary |
	aDictionary := OrderedDictionary new
			at: 'formatVersion' put: self class jsonFormat version;
			at: 'id' put: id;
			at: 'name' put: name;
			at: 'title' put: title;
			at: 'created' put: (created ifNotNil: [ created printString ]);
			at: 'spec' put: aSpecDictionary;
			at: 'installation' put: self installation;
			at: 'imageProcess' put: imageProcess;
			at: 'conversations' put: self conversations asArray;
			at: 'appearance' put: (appearance ifNotNil: [ appearance asDictionary ]);
			at: 'transfer' put: self transfer;
			at: 'lastOutcome' put: lastOutcome;
			at: 'portPlan' put: (portPlan ifNotNil: [ :aPlan | aPlan asDictionary ]);
			yourself.
	hookRegistry ifNotNil: [ :aPath | aDictionary at: 'hookRegistry' put: aPath ].
	setupResult ifNotNil: [ :aString | aDictionary at: 'setupResult' put: aString ].
	startOperation ifNotNil: [ :anId | aDictionary at: 'startOperation' put: anId ].
	^ aDictionary
]

{ #category : 'accessing' }
GtLWorkSessionDescriptor >> directory [
	^ directory
]

{ #category : 'accessing' }
GtLWorkSessionDescriptor >> directory: aDirectory [
	directory := aDirectory
]

{ #category : 'accessing' }
GtLWorkSessionDescriptor >> directoryName [
	^ directory ifNotNil: [ directory basename ]
]

{ #category : 'accessing' }
GtLWorkSessionDescriptor >> formatReading [
	"How the file was read: its version on disk and the steps that brought it to the current format; nil for a descriptor made in memory."

	^ formatReading
]

{ #category : 'accessing' }
GtLWorkSessionDescriptor >> formatSummary [
	formatReading ifNil: [ ^ 'format ' , self readFormatVersion printString ].
	^ formatReading summary
		, (self isMigrated ifTrue: [ '; not written back yet' ] ifFalse: [ '' ])
]

{ #category : 'gt-extensions' }
GtLWorkSessionDescriptor >> gtFormatFor: aView [
	<gtView>
	formatReading ifNil: [ ^ aView empty ].
	^ aView forward
		title: 'Format';
		priority: 40;
		question: 'Which format was session.json in, and which steps brought it to the current one?';
		object: [ formatReading ];
		view: #gtStepsFor:
]

{ #category : 'gt-extensions' }
GtLWorkSessionDescriptor >> gtJsonFor: aView [
	<gtView>
	^ aView textEditor
		title: 'JSON';
		priority: 10;
		question: 'What would the workbench image write into session.json for this work session?';
		aptitude: BrGlamorousCodeEditorAptitude;
		text: [ GtLAtomicFile jsonStringOf: self asDictionary ]
]

{ #category : 'gt-extensions' }
GtLWorkSessionDescriptor >> gtProblemsFor: aView [
	<gtView>
	^ aView list
		title: 'Problems';
		priority: 5;
		question: 'Can this descriptor be used and written back, and if not, why?';
		items: [ self allProblems , self spec typeProblems
				ifEmpty: [ {'none: ' , self formatSummary} ] ]
]

{ #category : 'gt-extensions' }
GtLWorkSessionDescriptor >> gtUnknownKeysFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Unknown keys';
		priority: 30;
		question: 'Which keys of the file does this reader not understand (they are kept when writing)?';
		items: [ self unknownKeys associations ];
		column: 'Key' text: [ :each | each key ];
		column: 'Value' text: [ :each | each value printString ]
]

{ #category : 'accessing' }
GtLWorkSessionDescriptor >> hookRegistry [
	"The folder the workbench's hooks write their records into (the workbench image's GtLWorkbenchLayout>>registryDirectory), so that the agent image can write the same hooks as the workbench image; nil when the workbench image named none."

	^ hookRegistry
]

{ #category : 'accessing' }
GtLWorkSessionDescriptor >> hookRegistry: aPathString [
	hookRegistry := aPathString
]

{ #category : 'accessing' }
GtLWorkSessionDescriptor >> id [
	^ id
]

{ #category : 'accessing' }
GtLWorkSessionDescriptor >> id: aString [
	id := aString
]

{ #category : 'accessing' }
GtLWorkSessionDescriptor >> imageProcess [
	"The VM the workbench image spawned or adopted (identity, started by, state), as a dictionary: it survives a workbench image restart, so an image this workbench image started is not read as adopted."

	^ imageProcess
]

{ #category : 'accessing' }
GtLWorkSessionDescriptor >> imageProcess: aDictionary [
	imageProcess := aDictionary
]

{ #category : 'accessing' }
GtLWorkSessionDescriptor >> installation [
	^ installation ifNil: [ installation := OrderedDictionary new ]
]

{ #category : 'accessing' }
GtLWorkSessionDescriptor >> installation: aDictionary [
	installation := aDictionary
]

{ #category : 'testing' }
GtLWorkSessionDescriptor >> isMigrated [
	^ formatReading notNil and: [ formatReading isMigrated ]
]

{ #category : 'testing' }
GtLWorkSessionDescriptor >> isReadOnly [
	^ formatReading notNil and: [ formatReading isReadOnly ]
]

{ #category : 'converting' }
GtLWorkSessionDescriptor >> keepUnknownKeysOf: aDictionary [
	"As the trait's, besides my dictionary with the spec's as read: a read needs no baseline (GtLWorkSessionSpec>>#keptClientPackages)."

	unknownKeys := GtLPersistedKeys
			unknownIn: aDictionary
			besides: (self dictionaryWithSpec: self spec knownDictionary)
			except: self keysReadButNotWritten
]

{ #category : 'accessing' }
GtLWorkSessionDescriptor >> lastOutcome [
	^ lastOutcome
]

{ #category : 'accessing' }
GtLWorkSessionDescriptor >> lastOutcome: aDictionary [
	lastOutcome := aDictionary
]

{ #category : 'accessing' }
GtLWorkSessionDescriptor >> name [
	^ name
]

{ #category : 'accessing' }
GtLWorkSessionDescriptor >> name: aString [
	name := aString
]

{ #category : 'accessing' }
GtLWorkSessionDescriptor >> portPlan [
	"The ranges and the ports to avoid that the workbench image wrote at the last Reserve ports, for the image's bind fallback; nil until the first Reserve ports."

	^ portPlan
]

{ #category : 'accessing' }
GtLWorkSessionDescriptor >> portPlan: aPortPlan [
	portPlan := aPortPlan
]

{ #category : 'printing' }
GtLWorkSessionDescriptor >> printOn: aStream [
	aStream
		nextPutAll: 'Descriptor ';
		nextPutAll: (name ifNil: [ '?' ]);
		nextPutAll: ' v';
		print: self readFormatVersion
]

{ #category : 'accessing' }
GtLWorkSessionDescriptor >> problems [
	^ problems ifNil: [ problems := OrderedCollection new ]
]

{ #category : 'reading' }
GtLWorkSessionDescriptor >> readCurrentFormat: aDictionary [
	id := aDictionary at: 'id' ifAbsent: [ self directoryName ].
	name := aDictionary at: 'name' ifAbsent: [ self directoryName ].
	title := aDictionary at: 'title' ifAbsent: [ nil ].
	created := self dateAndTimeFrom: (aDictionary at: 'created' ifAbsent: [ nil ]).
	spec := self specClass
			fromDictionary: (aDictionary at: 'spec' ifAbsent: [ Dictionary new ]).
	installation := aDictionary
			at: 'installation'
			ifAbsent: [ OrderedDictionary new ].
	imageProcess := aDictionary at: 'imageProcess' ifAbsent: [ nil ].
	conversations := (aDictionary at: 'conversations' ifAbsent: [ #() ])
			asOrderedCollection.
	appearance := GtLWorkSessionAppearance
			fromDictionary: (aDictionary at: 'appearance' ifAbsent: [ nil ]).
	transfer := aDictionary at: 'transfer' ifAbsent: [ OrderedDictionary new ].
	lastOutcome := aDictionary at: 'lastOutcome' ifAbsent: [ nil ].
	portPlan := GtLPortPlan
			fromDictionary: (aDictionary at: 'portPlan' ifAbsent: [ nil ]).
	hookRegistry := aDictionary at: 'hookRegistry' ifAbsent: [ nil ].
	setupResult := aDictionary at: 'setupResult' ifAbsent: [ nil ].
	startOperation := aDictionary at: 'startOperation' ifAbsent: [ nil ].
	self keepUnknownKeysOf: aDictionary
]

{ #category : 'accessing' }
GtLWorkSessionDescriptor >> readFormatVersion [
	^ formatReading
		ifNil: [ self class currentFormatVersion ]
		ifNotNil: [ formatReading fileVersion ]
]

{ #category : 'reading' }
GtLWorkSessionDescriptor >> readFrom: aDictionary [
	self readReading: (self class jsonFormat read: aDictionary in: directory)
]

{ #category : 'reading' }
GtLWorkSessionDescriptor >> readReading: aFormatReading [
	formatReading := aFormatReading.
	self problems addAll: aFormatReading problems.
	self readCurrentFormat: aFormatReading dictionary
]

{ #category : 'accessing' }
GtLWorkSessionDescriptor >> setupResult [
	"What the setup source of a lifecycle hook answered in the agent image, for the first prompt; nil until a setup ran."

	^ setupResult
]

{ #category : 'accessing' }
GtLWorkSessionDescriptor >> setupResult: aString [
	setupResult := aString
]

{ #category : 'accessing' }
GtLWorkSessionDescriptor >> spec [
	^ spec ifNil: [ spec := GtLWorkSessionSpec new ]
]

{ #category : 'accessing' }
GtLWorkSessionDescriptor >> spec: aSpec [
	spec := aSpec
]

{ #category : 'accessing' }
GtLWorkSessionDescriptor >> specClass [
	^ GtLWorkSessionSpec
]

{ #category : 'accessing' }
GtLWorkSessionDescriptor >> startOperation [
	"The workbench operation that started the image last (an image Start), written before the spawn and kept afterwards; the agent image writes it into every status as the cause, also when it was started by hand later. Nil for a descriptor no Start wrote."

	^ startOperation
]

{ #category : 'accessing' }
GtLWorkSessionDescriptor >> startOperation: anOperationIdOrNil [
	startOperation := anOperationIdOrNil
]

{ #category : 'accessing' }
GtLWorkSessionDescriptor >> title [
	^ title
]

{ #category : 'accessing' }
GtLWorkSessionDescriptor >> title: aString [
	title := aString
]

{ #category : 'accessing' }
GtLWorkSessionDescriptor >> transfer [
	^ transfer ifNil: [ transfer := OrderedDictionary new ]
]

{ #category : 'accessing' }
GtLWorkSessionDescriptor >> transfer: aDictionary [
	transfer := aDictionary
]

{ #category : 'converting' }
GtLWorkSessionDescriptor >> writtenDictionary [
	^ self dictionaryWithSpec: self spec asDictionary
]
