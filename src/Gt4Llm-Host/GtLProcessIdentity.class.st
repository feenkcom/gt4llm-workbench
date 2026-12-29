"
I identify one process of the operating system: its pid and its start time.

A pid alone is no identity, since the system gives it again to a later process: {{gtMethod:GtLProcessIdentity>>#isAliveIn:}} holds only while the process that has my pid has my start time, and {{gtMethod:GtLProcessIdentity>>#isSameProcessAs:}} compares both. I may also carry the launch id of an agent run or the VM session id of an image process. I am a persisted record ({{gtMethod:GtLProcessIdentity>>#asDictionary}}, {{gtMethod:GtLProcessIdentity class>>#fromDictionary:}}) that keeps the keys it does not know ({{gtClass:TGtLKeepsUnknownKeys}}).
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
	#category : 'Gt4Llm-Host-Processes',
	#package : 'Gt4Llm-Host',
	#tag : 'Processes'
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

{ #category : 'converting' }
GtLProcessIdentity >> asProcessIdentity [
	^ self
]

{ #category : 'views' }
GtLProcessIdentity >> gtIdentityFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Identity';
		priority: 5;
		question: 'Which OS process is this, told apart from a later one with the same pid by its start time, and which launch and VM session made it?';
		items: [ {'Pid' -> pid.
				'Start time' -> startTime.
				'Launch' -> launchId.
				'VM session' -> vmSessionId} ];
		column: 'Fact'
			text: [ :each | each key ]
			width: 140;
		column: 'Value'
			text: [ :each | each value ifNil: [ '' ] ifNotNil: [ :aValue | aValue asString ] ]
]

{ #category : 'testing' }
GtLProcessIdentity >> isAliveIn: aProcessService [
	"Whether the process that has my pid now is still the one I name."

	^ self isSameProcessAs: (aProcessService identityOf: pid)
]

{ #category : 'comparing' }
GtLProcessIdentity >> isSameProcessAs: anIdentity [
	"Whether anIdentity names the process I name: the same pid and the same start time. A name of its own, since Object>>#isSameAs: answers true for any two objects."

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
GtLProcessIdentity >> name [
	"What the undo that stops my process names it by; its label adds my pid (GtLStopProcessTreeAction>>#label)."

	^ 'process started ' , (startTime ifNil: [ '?' ])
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
		nextPutAll: ' (started ';
		nextPutAll: (startTime ifNil: [ '?' ]);
		nextPutAll: ')'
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
