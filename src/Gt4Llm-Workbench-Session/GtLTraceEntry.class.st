"
I am one thing a step did or observed, with its time. My subclasses keep evidence (a command line, a path, a decision text), never values of environment variables, and answer a dictionary for the session image's startup.jsonl and the journal.
"
Class {
	#name : 'GtLTraceEntry',
	#superclass : 'Object',
	#instVars : [
		'time'
	],
	#category : 'Gt4Llm-Workbench-Session-Trace',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'Trace'
}

{ #category : 'instance creation' }
GtLTraceEntry class >> fromDictionary: aDictionary [
	"An entry read back from startup.jsonl or a journal line."

	| aKind aClass |
	aKind := aDictionary at: 'kind'.
	aClass := self allSubclasses
			detect: [ :each | each basicNew kindLabel = aKind ]
			ifNone: [ GtLTraceNote ].
	^ aClass new restoreFrom: aDictionary
]

{ #category : 'converting' }
GtLTraceEntry class >> timeFrom: aStringOrNil [
	^ aStringOrNil ifNotNil: [ DateAndTime fromString: aStringOrNil ]
]

{ #category : 'converting' }
GtLTraceEntry >> asDictionary [
	^ OrderedDictionary new
		at: 'kind' put: self kindLabel;
		at: 'time' put: (time ifNotNil: [ :aTime | aTime printString ]);
		addAll: self detailDictionary;
		yourself
]

{ #category : 'accessing' }
GtLTraceEntry >> description [
	^ self subclassResponsibility
]

{ #category : 'printing' }
GtLTraceEntry >> descriptionText [
	^ self description asRopedText
]

{ #category : 'converting' }
GtLTraceEntry >> detailDictionary [
	^ Dictionary new
]

{ #category : 'testing' }
GtLTraceEntry >> isNote [
	^ false
]

{ #category : 'accessing' }
GtLTraceEntry >> kindLabel [
	^ self subclassResponsibility
]

{ #category : 'printing' }
GtLTraceEntry >> printOn: aStream [
	aStream
		nextPutAll: self kindLabel;
		nextPutAll: ': ';
		nextPutAll: self description
]

{ #category : 'converting' }
GtLTraceEntry >> restoreDetailFrom: aDictionary [
	self subclassResponsibility
]

{ #category : 'converting' }
GtLTraceEntry >> restoreFrom: aDictionary [
	time := self class timeFrom: (aDictionary at: 'time' ifAbsent: [ nil ]).
	self restoreDetailFrom: aDictionary
]

{ #category : 'accessing' }
GtLTraceEntry >> time [
	^ time
]

{ #category : 'accessing' }
GtLTraceEntry >> time: aDateAndTime [
	time := aDateAndTime
]

{ #category : 'views' }
GtLTraceEntry >> traceChildren [
	^ #()
]

{ #category : 'views' }
GtLTraceEntry >> traceDetailText [
	^ self descriptionText
]

{ #category : 'views' }
GtLTraceEntry >> traceDurationText [
	^ ''
]

{ #category : 'views' }
GtLTraceEntry >> traceLabel [
	^ self kindLabel asRopedText foreground: Color gray
]

{ #category : 'views' }
GtLTraceEntry >> traceTimeText [
	^ time ifNil: [ '' ] ifNotNil: [ :aTime | aTime asLocal asTime print24 ]
]
