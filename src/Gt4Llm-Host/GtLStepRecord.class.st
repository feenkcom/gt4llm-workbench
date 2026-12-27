"
I am the record of what one step did: when it started and ended, and its trace entries in order.

A step is what to do; I am what it did, kept as evidence: notes, decisions, commands, files, waits and calls to another image ({{gtClass:GtLTraceEntry}} and its subclasses). The code that runs a step adds to me ({{gtMethod:GtLStepRecord>>#note:}}, {{gtMethod:GtLStepRecord>>#decided:}}, {{gtMethod:GtLStepRecord>>#add:}}). While {{gtMethod:GtLStepRecord>>#during:}} runs I am the current record ({{gtClass:GtLCurrentStepRecord}}), so a file write deep inside a call adds its entry without the record being passed down.

I am written as a dictionary and read back ({{gtMethod:GtLStepRecord>>#asDictionary}}, {{gtMethod:GtLStepRecord class>>#fromDictionary:}}), and my Trace view lists the entries with their time and kind. No entry holds the value of an environment variable.
"
Class {
	#name : 'GtLStepRecord',
	#superclass : 'Object',
	#instVars : [
		'startedAt',
		'endedAt',
		'entries',
		'clock'
	],
	#category : 'Gt4Llm-Host-Trace',
	#package : 'Gt4Llm-Host',
	#tag : 'Trace'
}

{ #category : 'instance creation' }
GtLStepRecord class >> clock: anObject [
	^ self new clock: anObject
]

{ #category : 'instance creation' }
GtLStepRecord class >> fromDictionary: aDictionary [
	^ self new restoreFrom: aDictionary
]

{ #category : 'printing' }
GtLStepRecord class >> textOfDuration: aDuration [
	| aMilliseconds |
	aMilliseconds := aDuration asMilliSeconds.
	aMilliseconds < 1000 ifTrue: [ ^ aMilliseconds printString , ' ms' ].
	aMilliseconds < 120000
		ifTrue: [ ^ (aMilliseconds / 1000 printShowingDecimalPlaces: 1) , ' s' ].
	^ (aMilliseconds / 60000) rounded printString , ' min'
]

{ #category : 'recording' }
GtLStepRecord >> add: anEntry [
	anEntry time ifNil: [ anEntry time: self now ].
	^ self entries add: anEntry
]

{ #category : 'converting' }
GtLStepRecord >> asDictionary [
	^ OrderedDictionary new
		at: 'startedAt' put: (startedAt ifNotNil: [ :aTime | aTime printString ]);
		at: 'endedAt' put: (endedAt ifNotNil: [ :aTime | aTime printString ]);
		at: 'entries'
			put: (self entries collect: [ :each | each asDictionary ]) asArray;
		yourself
]

{ #category : 'recording' }
GtLStepRecord >> changedFile: aFileReference by: aSymbol [
	^ self add: (GtLTraceFile path: aFileReference change: aSymbol)
]

{ #category : 'accessing' }
GtLStepRecord >> clock: anObject [
	clock := anObject
]

{ #category : 'recording' }
GtLStepRecord >> decided: aString [
	^ self add: (GtLTraceDecision new text: aString)
]

{ #category : 'accessing' }
GtLStepRecord >> duration [
	startedAt ifNil: [ ^ nil ].
	^ (endedAt ifNil: [ self now ]) - startedAt
]

{ #category : 'printing' }
GtLStepRecord >> durationText [
	^ self duration
		ifNil: [ '' ]
		ifNotNil: [ :aDuration | self class textOfDuration: aDuration ]
]

{ #category : 'running' }
GtLStepRecord >> during: aBlock [
	^ GtLCurrentStepRecord value: self during: aBlock
]

{ #category : 'running' }
GtLStepRecord >> end [
	endedAt ifNil: [ endedAt := self now ]
]

{ #category : 'accessing' }
GtLStepRecord >> endedAt [
	^ endedAt
]

{ #category : 'accessing' }
GtLStepRecord >> entries [
	^ entries ifNil: [ entries := OrderedCollection new ]
]

{ #category : 'views' }
GtLStepRecord >> gtEntriesFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Trace';
		priority: 10;
		question: 'What did this step do, in order and when: notes, decisions, commands, files, waits, remote calls?';
		items: [ self entries ];
		column: 'Time'
			text: [ :each | each time ifNil: [ '' ] ifNotNil: [ :aTime | aTime asLocal asTime print24 ] ]
			width: 70;
		column: 'Kind'
			text: [ :each | each kindLabel ]
			width: 80;
		column: 'What' text: [ :each | each descriptionText ]
]

{ #category : 'recording' }
GtLStepRecord >> note: aString [
	| aLastNote |
	aLastNote := self entries reverse
			detect: [ :each | each isNote ]
			ifNone: [ nil ].
	(aLastNote notNil and: [ aLastNote text = aString ]) ifTrue: [ ^ aLastNote ].
	^ self add: (GtLTraceNote new text: aString)
]

{ #category : 'accessing' }
GtLStepRecord >> now [
	^ clock ifNil: [ DateAndTime now ] ifNotNil: [ clock now ]
]

{ #category : 'printing' }
GtLStepRecord >> printOn: aStream [
	aStream
		nextPutAll: 'step record (';
		print: self entries size;
		nextPutAll: ' entries';
		nextPutAll: (self duration ifNil: [ '' ] ifNotNil: [ ', ' , self durationText ]);
		nextPutAll: ')'
]

{ #category : 'converting' }
GtLStepRecord >> restoreFrom: aDictionary [
	startedAt := GtLTraceEntry
			timeFrom: (aDictionary at: 'startedAt' ifAbsent: [ nil ]).
	endedAt := GtLTraceEntry
			timeFrom: (aDictionary at: 'endedAt' ifAbsent: [ nil ]).
	entries := ((aDictionary at: 'entries' ifAbsent: [ #() ])
			collect: [ :each | GtLTraceEntry fromDictionary: each ]) asOrderedCollection
]

{ #category : 'running' }
GtLStepRecord >> start [
	startedAt := self now
]

{ #category : 'accessing' }
GtLStepRecord >> startedAt [
	^ startedAt
]

{ #category : 'printing' }
GtLStepRecord >> startedText [
	^ startedAt ifNil: [ '' ] ifNotNil: [ :aTime | aTime asLocal asTime print24 ]
]
