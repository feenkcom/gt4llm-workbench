"
I am startup-status.json, written only by the agent image, so that the workbench image knows how the image started without asking it.

I hold the startup state (starting, ready, failed or quitting), the state of each startup step with whether its failure stops the start, the identity of the image's process and its VM session, the ports it bound, the code version and loaded code digest of the code that runs, the operation that started the image ({{gtMethod:GtLImageStatus>>#cause}}), the processes the image's snapshot brought back, a heartbeat, and the image's contract ({{gtClass:GtLImageContract}}). The startup run writes me after each step ({{gtMethod:GtLStartupRun>>#writeStatus}}); the workbench image reads me with {{gtMethod:GtLImageStatus class>>#readFromDirectory:}}.

A workbench image reads me leniently, as my format says ({{gtMethod:GtLImageStatus class>>#jsonFormat}}): keys a newer image adds are kept, and a newer protocol is only a problem ({{gtMethod:GtLImageStatus>>#problems}}), never a failed read.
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
		'codeDigest',
		'protocolVersion',
		'heartbeat',
		'restoredProcesses',
		'descriptorFormat',
		'codeVersion',
		'contract'
	],
	#category : 'Gt4Llm-Workbench-AgentImage-Model',
	#package : 'Gt4Llm-Workbench-AgentImage',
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
GtLImageStatus >> cause [
	"The workbench operation that started this image, kept as an unknown key: the descriptor's startOperation, which names the last Start of the work session. An image started by hand from the session folder names that last Start too; no Start waits for it then, and each Start writes its own id into the descriptor before it spawns, so a Start counts only the status its own operation caused."

	^ self unknownKeys at: 'cause' ifAbsent: [ nil ]
]

{ #category : 'accessing' }
GtLImageStatus >> cause: anOperationIdOrNil [
	anOperationIdOrNil
		ifNil: [ self unknownKeys removeKey: 'cause' ifAbsent: [ nil ] ]
		ifNotNil: [ self unknownKeys at: 'cause' put: anOperationIdOrNil ]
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
	"The image→workbench image contract the writing image named (GtLImageContract), as a dictionary; nil in a status of code from before it."

	^ contract
]

{ #category : 'accessing' }
GtLImageStatus >> descriptorFormat [
	"The session.json format the image's workbench code reads; nil when its status does not say, which reads none (readsDescriptorFormat:)."

	^ descriptorFormat
]

{ #category : 'gt-extensions' }
GtLImageStatus >> gtProblemsFor: aView [
	<gtView>
	^ aView list
		title: 'Problems';
		priority: 20;
		question: 'Was this status written by session code this workbench image reads fully?';
		items: [ self problems ifEmpty: [ #('none') ] ]
]

{ #category : 'gt-extensions' }
GtLImageStatus >> gtStepsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Startup steps';
		priority: 10;
		question: 'Which startup steps did the agent image run, and how did each end?';
		items: [ self steps ];
		column: 'Step' text: [ :each | each at: 'label' ];
		column: 'State'
			text: [ :each | each at: 'state' ifAbsent: [ '' ] ]
			width: 80;
		column: 'If it fails'
			text: [ :each | 
				(each at: 'fatal' ifAbsent: [ true ])
					ifTrue: [ 'startup fails' ]
					ifFalse: [ 'startup goes on' ] ]
			width: 110;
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
	^ identity notNil and: [ identity isSameProcessAs: anIdentity ]
]

{ #category : 'testing' }
GtLImageStatus >> isQuitting [
	^ self state = #quitting
]

{ #category : 'testing' }
GtLImageStatus >> isReady [
	^ self state = #ready
]

{ #category : 'accessing' }
GtLImageStatus >> operation [
	"The agent image's operation this status is the projection of: its startup operation, which the agent journal holds. An unknown key to older readers."

	^ self unknownKeys at: 'operation' ifAbsent: [ nil ]
]

{ #category : 'accessing' }
GtLImageStatus >> operation: anOperationIdOrNil [
	anOperationIdOrNil
		ifNil: [ self unknownKeys removeKey: 'operation' ifAbsent: [ nil ] ]
		ifNotNil: [ self unknownKeys at: 'operation' put: anOperationIdOrNil ]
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
	^ {'startup-status.json was written by a newer agent-image package (protocol '
			, protocolVersion printString , ', this one reads '
			, self class protocolVersion printString , '): read leniently'}
]

{ #category : 'accessing' }
GtLImageStatus >> protocolVersion [
	"The protocol of the agent-image package that wrote me, as read; nil in a status of code from before it."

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
		at: 'codeDigest' put: codeDigest;
		at: 'codeVersion' put: codeVersion;
		at: 'protocolVersion' put: self class protocolVersion;
		at: 'descriptorFormat' put: GtLWorkSessionDescriptor currentFormatVersion;
		at: 'contract' put: GtLImageContract current statusDictionary;
		at: 'heartbeat' put: (heartbeat ifNotNil: [ heartbeat printString ]);
		at: 'restoredProcesses' put: self restoredProcesses asArray;
		yourself
]
