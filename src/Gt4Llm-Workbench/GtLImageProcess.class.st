"
I am the running VM of a work session's image, as `session.json` records it.

I hold the process identity (pid and start time, and the VM session id once the image reported it), the ports the image bound, who started it (this workbench image, or someone outside it, in which case the work session adopted it) and when. I am starting from the spawn until the image's status file reports ready or failed ({{gtMethod:GtLImageProcess>>#beReportedBy:}}). {{gtClass:GtLWorkSessionImageController}} keeps me as the work session's image record.
"
Class {
	#name : 'GtLImageProcess',
	#superclass : 'Object',
	#traits : 'TGtLKeepsUnknownKeys',
	#classTraits : 'TGtLKeepsUnknownKeys classTrait',
	#instVars : [
		'identity',
		'boundPorts',
		'startedBy',
		'startedAt',
		'state'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'instance creation' }
GtLImageProcess class >> fromDictionary: aDictionary [
	aDictionary ifNil: [ ^ nil ].
	^ self new
		setIdentity: (GtLProcessIdentity
					fromDictionary: (aDictionary at: 'identity' ifAbsent: [ nil ]))
			boundPorts: Dictionary new
			startedBy: (aDictionary at: 'startedBy' ifAbsent: [ #outside ]) asSymbol
			startedAt: ((aDictionary at: 'startedAt' ifAbsent: [ nil ])
					ifNotNil: [ :aString | DateAndTime fromString: aString ]);
		state: (aDictionary at: 'state' ifAbsent: [ #starting ]) asSymbol;
		keepUnknownKeysOf: aDictionary;
		yourself
]

{ #category : 'instance creation' }
GtLImageProcess class >> fromStatus: aStartupStatus startedBy: aSymbol [
	^ self new
		setIdentity: aStartupStatus identity
			boundPorts: aStartupStatus boundPorts
			startedBy: aSymbol
			startedAt: aStartupStatus heartbeat;
		state: aStartupStatus state;
		yourself
]

{ #category : 'instance creation' }
GtLImageProcess class >> starting: anIdentity startedBy: aSymbol at: aDateAndTime [
	^ self new
		setIdentity: anIdentity
			boundPorts: Dictionary new
			startedBy: aSymbol
			startedAt: aDateAndTime;
		state: #starting;
		yourself
]

{ #category : 'converting' }
GtLImageProcess >> asDictionary [
	^ self withUnknownKeys: self writtenDictionary
]

{ #category : 'updating' }
GtLImageProcess >> beReportedBy: aStartupStatus [
	"The status file of this VM: its identity carries the VM session id, its ports are the bound ones."

	identity := aStartupStatus identity.
	boundPorts := aStartupStatus boundPorts.
	self state: aStartupStatus state
]

{ #category : 'accessing' }
GtLImageProcess >> boundPorts [
	^ boundPorts
]

{ #category : 'views' }
GtLImageProcess >> gtProcessFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Process';
		priority: 5;
		question: 'Which OS process runs the work session''s image, who started it and when, and which ports did it bind?';
		items: [ {'Identity' -> identity.
				'State' -> state.
				'Started by' -> startedBy.
				'Started at' -> startedAt} , (boundPorts ifNil: [ #() ]) associations ];
		column: 'Fact'
			text: [ :each | each key asString ]
			width: 140;
		column: 'Value' text: [ :each | GtLViewText of: each value ];
		send: [ :each | each value ]
]

{ #category : 'accessing' }
GtLImageProcess >> identity [
	^ identity
]

{ #category : 'testing' }
GtLImageProcess >> isStartedOutside [
	^ startedBy = #outside
]

{ #category : 'printing' }
GtLImageProcess >> printOn: aStream [
	aStream
		nextPutAll: 'VM ';
		print: identity;
		nextPutAll: ' (';
		nextPutAll: startedBy;
		nextPutAll: ', ';
		nextPutAll: self state;
		nextPutAll: ')'
]

{ #category : 'initialization' }
GtLImageProcess >> setIdentity: anIdentity boundPorts: aDictionary startedBy: aSymbol startedAt: aDateAndTime [
	identity := anIdentity.
	boundPorts := aDictionary.
	startedBy := aSymbol.
	startedAt := aDateAndTime
]

{ #category : 'accessing' }
GtLImageProcess >> startedAt [
	"When the workbench image spawned or adopted me, by its clock; nil for a record without it."

	^ startedAt
]

{ #category : 'accessing' }
GtLImageProcess >> startedBy [
	^ startedBy
]

{ #category : 'accessing' }
GtLImageProcess >> state [
	"#starting from the spawn until the image's status file reports ready or failed."

	^ state ifNil: [ #ready ]
]

{ #category : 'accessing' }
GtLImageProcess >> state: aSymbol [
	state := aSymbol ifNotNil: [ aSymbol asSymbol ]
]

{ #category : 'converting' }
GtLImageProcess >> writtenDictionary [
	^ OrderedDictionary new
		at: 'identity' put: (identity ifNotNil: [ identity asDictionary ]);
		at: 'startedBy' put: startedBy;
		at: 'startedAt' put: (startedAt ifNotNil: [ startedAt printString ]);
		at: 'state' put: self state;
		yourself
]
