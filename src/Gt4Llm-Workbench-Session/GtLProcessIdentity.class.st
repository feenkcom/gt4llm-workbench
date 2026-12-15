"
I identify one OS process: pid plus process start time, and optionally the launch id (agent runs) or VM session id (image processes). A pid alone is not an identity: pids are reused.
"
Class {
	#name : 'GtLProcessIdentity',
	#superclass : 'Object',
	#traits : 'TGtLKeepsUnknownKeys',
	#classTraits : 'TGtLKeepsUnknownKeys classTrait',
	#instVars : [
		'pid',
		'startTime',
		'launchId',
		'vmSessionId'
	],
	#category : 'Gt4Llm-Workbench-Session-Model',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'Model'
}

{ #category : 'instance creation' }
GtLProcessIdentity class >> fromDictionary: aDictionary [
	aDictionary ifNil: [ ^ nil ].
	^ self new
		pid: (aDictionary at: 'pid' ifAbsent: [ nil ]);
		startTime: (aDictionary at: 'startTime' ifAbsent: [ nil ]);
		launchId: (aDictionary at: 'launchId' ifAbsent: [ nil ]);
		vmSessionId: (aDictionary at: 'vmSessionId' ifAbsent: [ nil ]);
		keepUnknownKeysOf: aDictionary;
		yourself
]

{ #category : 'instance creation' }
GtLProcessIdentity class >> ofCurrentImageOn: aPlatform [
	| aPid |
	aPid := aPlatform currentProcessId.
	^ self new
		pid: aPid;
		startTime: (aPlatform startTimeOfProcess: aPid);
		vmSessionId: Smalltalk session id asString;
		yourself
]

{ #category : 'instance creation' }
GtLProcessIdentity class >> pid: aPid startTime: aString [
	^ self new
		pid: aPid;
		startTime: aString;
		yourself
]

{ #category : 'converting' }
GtLProcessIdentity >> asDictionary [
	^ self withUnknownKeys: self writtenDictionary
]

{ #category : 'comparing' }
GtLProcessIdentity >> isSameAs: anIdentity [
	^ anIdentity notNil
		and: [ pid = anIdentity pid and: [ startTime = anIdentity startTime ] ]
]

{ #category : 'accessing' }
GtLProcessIdentity >> launchId [
	^ launchId
]

{ #category : 'accessing' }
GtLProcessIdentity >> launchId: aString [
	launchId := aString
]

{ #category : 'accessing' }
GtLProcessIdentity >> pid [
	^ pid
]

{ #category : 'accessing' }
GtLProcessIdentity >> pid: anInteger [
	pid := anInteger
]

{ #category : 'printing' }
GtLProcessIdentity >> printOn: aStream [
	aStream
		nextPutAll: 'pid ';
		print: pid;
		nextPutAll: ' started ';
		nextPutAll: (startTime ifNil: [ '?' ])
]

{ #category : 'accessing' }
GtLProcessIdentity >> startTime [
	^ startTime
]

{ #category : 'accessing' }
GtLProcessIdentity >> startTime: aString [
	startTime := aString
]

{ #category : 'accessing' }
GtLProcessIdentity >> vmSessionId [
	^ vmSessionId
]

{ #category : 'accessing' }
GtLProcessIdentity >> vmSessionId: aString [
	vmSessionId := aString
]

{ #category : 'converting' }
GtLProcessIdentity >> writtenDictionary [
	^ OrderedDictionary new
		at: 'pid' put: pid;
		at: 'startTime' put: startTime;
		at: 'launchId' put: launchId;
		at: 'vmSessionId' put: vmSessionId;
		yourself
]
