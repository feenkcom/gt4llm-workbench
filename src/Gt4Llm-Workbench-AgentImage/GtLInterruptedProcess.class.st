"
I am interrupt-report.json, the watchdog's answer to a request to interrupt an agent image that does not respond.

When the workbench image asks, the {{gtClass:GtLImageWatchdog}} suspends the process that keeps the image busy and writes me: its name, priority and frames, when, and in which VM session. Without a process I say that nothing was busy when the request came ({{gtMethod:GtLInterruptedProcess>>#hasProcess}}). The workbench image reads me ({{gtMethod:GtLInterruptedProcess class>>#readFromDirectory:}}) to show the process and to offer to resume or terminate it.
"
Class {
	#name : 'GtLInterruptedProcess',
	#superclass : 'Object',
	#instVars : [
		'description',
		'interruptedAt',
		'vmSessionId'
	],
	#category : 'Gt4Llm-Workbench-AgentImage-Model',
	#package : 'Gt4Llm-Workbench-AgentImage',
	#tag : 'Model'
}

{ #category : 'instance creation' }
GtLInterruptedProcess class >> description: aDictionary at: aTime vmSessionId: anId [
	^ self new
		setDescription: aDictionary
		at: aTime
		vmSessionId: anId
]

{ #category : 'accessing' }
GtLInterruptedProcess class >> fileName [
	^ 'interrupt-report.json'
]

{ #category : 'reading' }
GtLInterruptedProcess class >> readFromDirectory: aSessionDirectory [
	| aFile |
	aFile := aSessionDirectory / self fileName.
	aFile exists ifFalse: [ ^ nil ].
	^ self new readFrom: (GtLAtomicFile on: aFile) readJson
]

{ #category : 'writing' }
GtLInterruptedProcess >> asDictionary [
	^ OrderedDictionary new
		at: 'at' put: interruptedAt printString;
		at: 'vmSessionId' put: vmSessionId;
		at: 'process' put: description;
		yourself
]

{ #category : 'accessing' }
GtLInterruptedProcess >> frames [
	description ifNil: [ ^ #() ].
	^ description at: 'frames' ifAbsent: [ #() ]
]

{ #category : 'views' }
GtLInterruptedProcess >> gtFramesFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Interrupted process';
		priority: 10;
		question: 'Which process did the watchdog suspend, and where was it when it was suspended?';
		items: [ self rows ];
		column: 'Fact'
			text: [ :each | each key ]
			width: 120;
		column: 'Value' text: [ :each | each value ]
]

{ #category : 'testing' }
GtLInterruptedProcess >> hasProcess [
	^ description notNil
]

{ #category : 'accessing' }
GtLInterruptedProcess >> interruptedAt [
	^ interruptedAt
]

{ #category : 'printing' }
GtLInterruptedProcess >> printOn: aStream [
	aStream nextPutAll: self summaryText
]

{ #category : 'accessing' }
GtLInterruptedProcess >> priority [
	^ description at: 'priority' ifAbsent: [ nil ]
]

{ #category : 'accessing' }
GtLInterruptedProcess >> processName [
	^ (description at: 'name' ifAbsent: [ '?' ]) asString
]

{ #category : 'reading' }
GtLInterruptedProcess >> readFrom: aDictionary [
	description := aDictionary at: 'process' ifAbsent: [ nil ].
	interruptedAt := DateAndTime fromString: (aDictionary at: 'at').
	vmSessionId := aDictionary at: 'vmSessionId' ifAbsent: [ nil ]
]

{ #category : 'views' }
GtLInterruptedProcess >> rows [
	^ {'process' -> self summaryText.
		'suspended at' -> interruptedAt printString}
		, (self frames collect: [ :each | 'frame' -> each ])
]

{ #category : 'initialization' }
GtLInterruptedProcess >> setDescription: aDictionary at: aTime vmSessionId: anId [
	description := aDictionary.
	interruptedAt := aTime.
	vmSessionId := anId
]

{ #category : 'printing' }
GtLInterruptedProcess >> summaryText [
	self hasProcess ifFalse: [ ^ 'nothing was busy: no process was suspended' ].
	^ 'suspended ' , self processName , ' at priority ' , self priority printString
]

{ #category : 'accessing' }
GtLInterruptedProcess >> vmSessionId [
	^ vmSessionId
]

{ #category : 'writing' }
GtLInterruptedProcess >> writeToDirectory: aSessionDirectory [
	(GtLAtomicFile on: aSessionDirectory / self class fileName)
		writeJson: self asDictionary
]
