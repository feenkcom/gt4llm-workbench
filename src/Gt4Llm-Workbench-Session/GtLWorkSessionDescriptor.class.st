"
I am session.json: the persistent descriptor of one work session. The manager is my only writer; the session image only reads me.
I read older formats through my GtLFileFormat (jsonFormat): its steps bring the file's dictionary to the current format before I read it, and the manager writes a migrated descriptor back at its next write, after a copy of the older file (GtLJsonFile). I keep unknown keys at every level, and become read-only with a problem when the file has a newer format.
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
		'resolvedConfigurationParts',
		'unknownKeys'
	],
	#category : 'Gt4Llm-Workbench-Session-Model',
	#package : 'Gt4Llm-Workbench-Session',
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

{ #category : 'session image' }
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
	^ GtLFileFormat
		named: self fileName
		version: 1
		migrations: #()
]

{ #category : 'session image' }
GtLWorkSessionDescriptor class >> markerVariable [
	"The environment variable the manager sets when it starts a session image: the full path of its session.json. A session image knows it is one from this marker, not from where its files are."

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
	^ self problems
		, (self spec unresolvedStrategies flatCollect: [ :each | each problemsFor: self ])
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
		question: 'What would the manager write into session.json for this work session?';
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
	"The folder the workbench's hooks write their records into (the manager's GtLWorkbenchLayout>>registryDirectory), so that the session image can write the same hooks as the manager; nil when the manager named none."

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
	"The VM the manager spawned or adopted (identity, started by, state), as a dictionary: it survives a manager restart, so an image this manager started is not read as adopted."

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
	"The ranges and the ports to avoid that the manager wrote at the last Reserve ports, for the image's bind fallback; nil until the first Reserve ports."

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
	spec := GtLWorkSessionSpec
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
	resolvedConfigurationParts := aDictionary
			at: 'resolvedConfigurationParts'
			ifAbsent: [ nil ].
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
GtLWorkSessionDescriptor >> resolvedConfigurationParts [
	"The configuration parts as the manager resolved them at the last Start or Refresh (an instructions page read again), for a writer of the session image; nil when it wrote none."

	^ resolvedConfigurationParts
		ifNotNil: [ :theRecords | 
			| theTypes |
			theTypes := GtLStrategyTypes new.
			theRecords
				collect: [ :each | theTypes strategyFrom: each role: #configurationPart ] ]
]

{ #category : 'accessing' }
GtLWorkSessionDescriptor >> resolvedConfigurationParts: theParts [
	resolvedConfigurationParts := theParts
			ifNotNil: [ theParts collect: [ :each | each asSpecDictionary ] as: Array ]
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
	"hookRegistry and resolvedConfigurationParts are additive: written only when the manager names them."

	| aDictionary |
	aDictionary := OrderedDictionary new
			at: 'formatVersion' put: self class jsonFormat version;
			at: 'id' put: id;
			at: 'name' put: name;
			at: 'title' put: title;
			at: 'created' put: (created ifNotNil: [ created printString ]);
			at: 'spec' put: self spec asDictionary;
			at: 'installation' put: self installation;
			at: 'imageProcess' put: imageProcess;
			at: 'conversations' put: self conversations asArray;
			at: 'appearance' put: (appearance ifNotNil: [ appearance asDictionary ]);
			at: 'transfer' put: self transfer;
			at: 'lastOutcome' put: lastOutcome;
			at: 'portPlan' put: (portPlan ifNotNil: [ :aPlan | aPlan asDictionary ]);
			yourself.
	hookRegistry ifNotNil: [ :aPath | aDictionary at: 'hookRegistry' put: aPath ].
	resolvedConfigurationParts
		ifNotNil: [ :theRecords | aDictionary at: 'resolvedConfigurationParts' put: theRecords ].
	^ aDictionary
]
