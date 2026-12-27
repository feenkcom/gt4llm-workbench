"
I am one thing a step did or observed, with its time.

My subclasses keep evidence, never values of environment variables: {{gtClass:GtLTraceNote}} and {{gtClass:GtLTraceDecision}} (texts), {{gtClass:GtLTraceCommand}}, {{gtClass:GtLTraceFile}}, {{gtClass:GtLTraceWait}} and {{gtClass:GtLTraceRemoteCall}}. Each answers a dictionary with its kind ({{gtMethod:GtLTraceEntry>>#asDictionary}}), and {{gtMethod:GtLTraceEntry class>>#fromDictionary:}} reads it back as the subclass of that kind, or as a note when the kind is not known, so a trace written into a file reads back typed. A {{gtClass:GtLStepRecord}} holds the entries of one step.
"
Class {
	#name : 'GtLTraceEntry',
	#superclass : 'Object',
	#instVars : [
		'time'
	],
	#category : 'Gt4Llm-Host-Trace',
	#package : 'Gt4Llm-Host',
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
