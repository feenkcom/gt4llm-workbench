"
I am startup-status.json, written only by the session image, so that the manager knows how the image started without asking it: the startup state (starting, ready, failed or quitting), the state of each startup step, the process identity and VM session id, the ports it bound, the Epicea head after bootstrap, the loaded code digest and the code version of the code that runs, the image's contract with the manager (GtLImageContract) and a heartbeat. A manager reads me leniently: keys a newer image adds are kept, and a newer protocol is only a problem.
"
Class {
	#name : 'GtLImageStatus',
	#superclass : 'Object',
	#traits : 'TGtLKeepsUnknownKeys',
	#classTraits : 'TGtLKeepsUnknownKeys classTrait',
	#instVars : [
		'state',
		'steps',
		'identity',
		'imageDirectory',
		'boundPorts',
		'epiceaHead',
		'codeDigest',
		'protocolVersion',
		'heartbeat',
		'restoredProcesses',
		'descriptorFormat',
		'codeVersion',
		'contract'
	],
	#category : 'Gt4Llm-Workbench-Session-Model',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'Model'
}

{ #category : 'accessing' }
GtLImageStatus class >> fileName [
	^ 'startup-status.json'
]

{ #category : 'instance creation' }
GtLImageStatus class >> fromDictionary: aDictionary [
	^ self new readFrom: aDictionary
]

{ #category : 'accessing' }
GtLImageStatus class >> jsonFormat [
	<gtLJsonFormat: #lenient>
	^ (GtLFileFormat
		named: self fileName
		version: self protocolVersion
		migrations: #())
		versionKey: 'protocolVersion';
		yourself
]

{ #category : 'accessing' }
GtLImageStatus class >> protocolVersion [
	^ 1
]

{ #category : 'instance creation' }
GtLImageStatus class >> readFromDirectory: aSessionDirectory [
	| aFile |
	aFile := aSessionDirectory / self fileName.
	aFile exists ifFalse: [ ^ nil ].
	^ self fromDictionary: (GtLAtomicFile on: aFile) readJson
]

{ #category : 'converting' }
GtLImageStatus >> asDictionary [
	^ self withUnknownKeys: self writtenDictionary
]

{ #category : 'accessing' }
GtLImageStatus >> beQuitting [
	self state: #quitting
]

{ #category : 'accessing' }
GtLImageStatus >> boundPorts [
	^ boundPorts ifNil: [ boundPorts := OrderedDictionary new ]
]

{ #category : 'accessing' }
GtLImageStatus >> codeDigest [
	^ codeDigest
]

{ #category : 'accessing' }
GtLImageStatus >> codeDigest: aString [
	codeDigest := aString
]

{ #category : 'accessing' }
GtLImageStatus >> codeVersion [
	"The code version of the workbench code that wrote me (GtLStartupRun class>>codeVersion); nil for code from before code versions."

	^ codeVersion
]

{ #category : 'accessing' }
GtLImageStatus >> codeVersion: anInteger [
	codeVersion := anInteger
]

{ #category : 'accessing' }
GtLImageStatus >> contract [
	"The image→manager contract the writing image named (GtLImageContract), as a dictionary; nil in a status of code from before it."

	^ contract
]

{ #category : 'accessing' }
GtLImageStatus >> descriptorFormat [
	"The session.json format the image's workbench code reads; nil when its status does not say, which reads none (readsDescriptorFormat:)."

	^ descriptorFormat
]

{ #category : 'accessing' }
GtLImageStatus >> epiceaHead [
	^ epiceaHead
]

{ #category : 'accessing' }
GtLImageStatus >> epiceaHead: aString [
	epiceaHead := aString
]

{ #category : 'gt-extensions' }
GtLImageStatus >> gtProblemsFor: aView [
	<gtView>
	^ aView list
		title: 'Problems';
		priority: 20;
		question: 'Was this status written by session code this manager reads fully?';
		items: [ self problems ifEmpty: [ #('none') ] ]
]

{ #category : 'gt-extensions' }
GtLImageStatus >> gtStepsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Startup steps';
		priority: 10;
		question: 'Which startup steps did the session image run, and how did each end?';
		items: [ self steps ];
		column: 'Step' text: [ :each | each at: 'label' ];
		column: 'State'
			text: [ :each | each at: 'state' ifAbsent: [ '' ] ]
			width: 80;
		column: 'Fatal'
			text: [ :each | 
				(each at: 'fatal' ifAbsent: [ true ])
					ifTrue: [ 'fatal' ]
					ifFalse: [ 'best effort' ] ]
			width: 80;
		column: 'Message'
			text: [ :each | (each at: 'message' ifAbsent: [ nil ]) ifNil: [ '' ] ]
]

{ #category : 'accessing' }
GtLImageStatus >> heartbeat [
	^ heartbeat
]

{ #category : 'accessing' }
GtLImageStatus >> heartbeat: aDateAndTime [
	heartbeat := aDateAndTime
]

{ #category : 'accessing' }
GtLImageStatus >> identity [
	^ identity
]

{ #category : 'accessing' }
GtLImageStatus >> identity: aProcessIdentity [
	identity := aProcessIdentity
]

{ #category : 'accessing' }
GtLImageStatus >> imageDirectory [
	^ imageDirectory
]

{ #category : 'accessing' }
GtLImageStatus >> imageDirectory: aString [
	imageDirectory := aString
]

{ #category : 'testing' }
GtLImageStatus >> isFailed [
	^ self state = #failed
]

{ #category : 'testing' }
GtLImageStatus >> isOf: anIdentity [
	^ identity notNil and: [ identity isSameAs: anIdentity ]
]

{ #category : 'testing' }
GtLImageStatus >> isQuitting [
	^ self state = #quitting
]

{ #category : 'testing' }
GtLImageStatus >> isReady [
	^ self state = #ready
]

{ #category : 'printing' }
GtLImageStatus >> printOn: aStream [
	aStream
		nextPutAll: 'Image ';
		nextPutAll: self state;
		nextPutAll: ' ';
		print: self boundPorts associations asArray
]

{ #category : 'accessing' }
GtLImageStatus >> problems [
	(protocolVersion notNil and: [ protocolVersion > self class protocolVersion ])
		ifFalse: [ ^ #() ].
	^ {'startup-status.json was written by a newer session package (protocol '
			, protocolVersion printString , ', this one reads '
			, self class protocolVersion printString , '): read leniently'}
]

{ #category : 'accessing' }
GtLImageStatus >> protocolVersion [
	"The protocol of the session package that wrote me, as read; nil in a status of code from before it."

	^ protocolVersion
]

{ #category : 'converting' }
GtLImageStatus >> readFrom: aDictionary [
	state := (aDictionary at: 'state' ifAbsent: [ #starting ]) asSymbol.
	steps := (aDictionary at: 'steps' ifAbsent: [ #() ]) asOrderedCollection.
	identity := GtLProcessIdentity
			fromDictionary: (aDictionary at: 'identity' ifAbsent: [ nil ]).
	imageDirectory := aDictionary at: 'imageDirectory' ifAbsent: [ nil ].
	boundPorts := (aDictionary at: 'boundPorts' ifAbsent: [ OrderedDictionary new ])
			copy.
	epiceaHead := aDictionary at: 'epiceaHead' ifAbsent: [ nil ].
	codeDigest := aDictionary at: 'codeDigest' ifAbsent: [ nil ].
	codeVersion := aDictionary at: 'codeVersion' ifAbsent: [ nil ].
	contract := aDictionary at: 'contract' ifAbsent: [ nil ].
	protocolVersion := aDictionary at: 'protocolVersion' ifAbsent: [ nil ].
	descriptorFormat := aDictionary at: 'descriptorFormat' ifAbsent: [ nil ].
	heartbeat := (aDictionary at: 'heartbeat' ifAbsent: [ nil ])
			ifNotNil: [ :aString | DateAndTime fromString: aString ].
	restoredProcesses := aDictionary at: 'restoredProcesses' ifAbsent: [ #() ].
	self keepUnknownKeysOf: aDictionary
]

{ #category : 'testing' }
GtLImageStatus >> readsDescriptorFormat: anInteger [
	^ descriptorFormat notNil and: [ descriptorFormat >= anInteger ]
]

{ #category : 'accessing' }
GtLImageStatus >> restoredProcesses [
	"Descriptions (name, priority, frames) of the processes running evaluated code that the image's snapshot brought back."

	^ restoredProcesses ifNil: [ #() ]
]

{ #category : 'accessing' }
GtLImageStatus >> restoredProcesses: aCollection [
	restoredProcesses := aCollection
]

{ #category : 'accessing' }
GtLImageStatus >> state [
	^ state ifNil: [ state := #starting ]
]

{ #category : 'accessing' }
GtLImageStatus >> state: aSymbol [
	state := aSymbol
]

{ #category : 'accessing' }
GtLImageStatus >> step: aLabel stack: theLines [
	(self steps detect: [ :each | (each at: 'label') = aLabel ] ifNone: [ ^ self ])
		at: 'stack'
		put: theLines asArray
]

{ #category : 'steps' }
GtLImageStatus >> step: aLabel state: aSymbol fatal: aBoolean message: aString [
	| anEntry |
	anEntry := self steps
			detect: [ :each | (each at: 'label') = aLabel ]
			ifNone: [ self steps
					add: (OrderedDictionary new
							at: 'label' put: aLabel;
							yourself) ].
	anEntry
		at: 'state' put: aSymbol;
		at: 'fatal' put: aBoolean;
		at: 'message' put: aString
]

{ #category : 'accessing' }
GtLImageStatus >> steps [
	^ steps ifNil: [ steps := OrderedCollection new ]
]

{ #category : 'accessing' }
GtLImageStatus >> vmSessionId [
	^ identity ifNotNil: [ identity vmSessionId ]
]

{ #category : 'writing' }
GtLImageStatus >> writeToDirectory: aSessionDirectory [
	(GtLAtomicFile on: aSessionDirectory / self class fileName)
		writeJson: self asDictionary
]

{ #category : 'converting' }
GtLImageStatus >> writtenDictionary [
	^ OrderedDictionary new
		at: 'state' put: self state;
		at: 'steps' put: self steps asArray;
		at: 'identity' put: (identity ifNotNil: [ identity asDictionary ]);
		at: 'imageDirectory' put: imageDirectory;
		at: 'boundPorts' put: self boundPorts;
		at: 'epiceaHead' put: epiceaHead;
		at: 'codeDigest' put: codeDigest;
		at: 'codeVersion' put: codeVersion;
		at: 'protocolVersion' put: self class protocolVersion;
		at: 'descriptorFormat' put: GtLWorkSessionDescriptor currentFormatVersion;
		at: 'contract' put: GtLImageContract current statusDictionary;
		at: 'heartbeat' put: (heartbeat ifNotNil: [ heartbeat printString ]);
		at: 'restoredProcesses' put: self restoredProcesses asArray;
		yourself
]
