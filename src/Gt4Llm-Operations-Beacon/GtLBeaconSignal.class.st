"
I am the root of the Beacon signals of the operations and of their clients: one event as plain copied data.

I hold a correlation key (an operation id, a call key), an event name and a dictionary of JSON values, and I am a start, an end or a one-shot signal, so that {{gtClass:GtLEventsGrouper}} pairs a start with its end into a {{gtClass:GtLLogEvent}}. GT's JSON serializer writes me as one line of a log file, and GT's reader reads me back typed ({{gtMethod:GtLBeaconSignal class>>#fromGtJsonDictionary:}}). My origin is the object whose log takes me (a client, a host); it is never written. My one-line text holds no '|', on which GT's reader splits its pipe-separated lines.

{{gtMethod:GtLBeaconSignal class>>#key:event:data:around:emit:}} gives the start and end signals of a call that is not an operation: the end has the duration and how the block ended (done, failed, curtailed), and an error of the block passes on after it. My subclasses here are the signals of an operation ({{gtClass:GtLOperationSignal}}, {{gtClass:GtLStepSignal}}, {{gtClass:GtLOperationNoteSignal}}) and of a host ({{gtClass:GtLHostCallSignal}}); a client adds its own for its calls.
"
Class {
	#name : 'GtLBeaconSignal',
	#superclass : 'BeaconSignal',
	#traits : 'TGtBeaconSignalStartEndType',
	#classTraits : 'TGtBeaconSignalStartEndType classTrait',
	#instVars : [
		'correlationKey',
		'eventName',
		'data',
		'origin'
	],
	#category : 'Gt4Llm-Operations-Beacon-Signals',
	#package : 'Gt4Llm-Operations-Beacon',
	#tag : 'Signals'
}

{ #category : 'accessing' }
GtLBeaconSignal class >> eventType [
	^ GtLLogEvent
]

{ #category : 'instance creation' }
GtLBeaconSignal class >> fromGtJsonDictionary: aDictionary [
	^ (super fromGtJsonDictionary: aDictionary)
		readTypedFrom: aDictionary;
		yourself
]

{ #category : 'instance creation' }
GtLBeaconSignal class >> key: aKey event: anEventName data: aDictionary [
	^ self new
		correlationKey: aKey;
		eventName: anEventName;
		data: aDictionary;
		yourself
]

{ #category : 'instance creation' }
GtLBeaconSignal class >> key: aKey event: anEventName data: aDictionary around: aBlock emit: anEmitBlock [
	"Emits a start signal through anEmitBlock, runs aBlock, then emits an end signal with the duration and how aBlock ended (done, failed: <error class>, curtailed), and answers what aBlock answered. An error of aBlock passes on after its end signal."

	| aStartTime anOutcome aValue |
	aStartTime := Time millisecondClockValue.
	anEmitBlock
		value: ((self key: aKey event: anEventName data: aDictionary)
				markAsStartSignal;
				yourself).
	anOutcome := 'curtailed'.
	[ aValue := aBlock
			on: Error
			do: [ :anError | 
				anOutcome := 'failed: ' , anError class name.
				anError pass ].
	anOutcome := 'done' ]
		ensure: [ anEmitBlock
				value: ((self
						key: aKey
						event: anEventName , 'Ended'
						data: (Dictionary new
								at: 'milliseconds' put: Time millisecondClockValue - aStartTime;
								at: 'outcome' put: anOutcome;
								yourself))
						markAsEndSignal;
						yourself) ].
	^ aValue
]

{ #category : 'converting' }
GtLBeaconSignal >> asGtJsonLogDictionary [
	^ super asGtJsonLogDictionary
		at: 'eventType' put: eventType;
		at: 'correlationKey' put: correlationKey;
		at: 'eventName' put: eventName;
		at: 'data' put: (GtLCanonicalJson canonical: self data);
		yourself
]

{ #category : 'accessing' }
GtLBeaconSignal >> correlationKey [
	^ correlationKey
]

{ #category : 'accessing' }
GtLBeaconSignal >> correlationKey: aString [
	correlationKey := aString
]

{ #category : 'accessing' }
GtLBeaconSignal >> data [
	^ data ifNil: [ data := Dictionary new ]
]

{ #category : 'accessing' }
GtLBeaconSignal >> data: aDictionary [
	data := aDictionary
]

{ #category : 'accessing' }
GtLBeaconSignal >> dataAt: aKey [
	^ self data at: aKey ifAbsent: [ nil ]
]

{ #category : 'accessing' }
GtLBeaconSignal >> eventName [
	^ eventName
]

{ #category : 'accessing' }
GtLBeaconSignal >> eventName: aString [
	eventName := aString
]

{ #category : 'testing' }
GtLBeaconSignal >> isOneShot [
	^ self isStartSignalType not and: [ self isEndSignalType not ]
]

{ #category : 'accessing' }
GtLBeaconSignal >> label [
	^ self dataAt: 'label'
]

{ #category : 'log view' }
GtLBeaconSignal >> logChildren [
	^ #()
]

{ #category : 'log view' }
GtLBeaconSignal >> logDurationText [
	^ (self dataAt: 'milliseconds') ifNil: [ '' ] ifNotNil: [ :aNumber | aNumber printString , ' ms' ]
]

{ #category : 'log view' }
GtLBeaconSignal >> logKeyText [
	^ correlationKey ifNil: [ '' ] ifNotNil: [ :aKey | aKey asString ]
]

{ #category : 'log view' }
GtLBeaconSignal >> logSignalText [
	^ (self class name allButFirst: 3) , ' ' , (eventName ifNil: [ '?' ])
]

{ #category : 'log view' }
GtLBeaconSignal >> logTimeText [
	^ [ timestamp asLocal asTime print24 ] on: Error do: [ :anError | '' ]
]

{ #category : 'log view' }
GtLBeaconSignal >> logWhatText [
	"The label, then the other data as key=value."

	| theOthers |
	theOthers := (self data keys reject: [ :each | each = 'label' ]) asSortedCollection
			collect: [ :each | each asString , '=' , (self textOf: (self data at: each)) ].
	^ ((self label ifNil: [ #() ] ifNotNil: [ :aLabel | {aLabel asString} ]) , theOthers asArray
		inject: ''
		into: [ :aText :each | aText isEmpty ifTrue: [ each ] ifFalse: [ aText , ', ' , each ] ])
		truncateTo: 300
]

{ #category : 'accessing' }
GtLBeaconSignal >> origin [
	^ origin
]

{ #category : 'accessing' }
GtLBeaconSignal >> origin: anObject [
	origin := anObject
]

{ #category : 'printing' }
GtLBeaconSignal >> printOneLineContentsOn: aStream [
	| aText |
	aText := String
			streamContents: [ :s | 
				s
					nextPutAll: (eventName ifNil: [ '?' ]);
					nextPutAll: ' of ';
					nextPutAll: (correlationKey ifNil: [ '?' ]) asString.
				self label ifNotNil: [ :aLabel | s space; nextPutAll: aLabel asString ] ].
	aStream nextPutAll: (aText copyReplaceAll: '|' with: '/')
]

{ #category : 'converting' }
GtLBeaconSignal >> readTypedFrom: aDictionary [
	eventType := (aDictionary at: 'eventType' ifAbsent: [ nil ]) ifNotNil: [ :aType | aType asSymbol ].
	correlationKey := aDictionary at: 'correlationKey' ifAbsent: [ nil ].
	eventName := aDictionary at: 'eventName' ifAbsent: [ nil ].
	data := aDictionary at: 'data' ifAbsent: [ Dictionary new ].
	self properties removeKey: #message ifAbsent: [ nil ]
]

{ #category : 'accessing' }
GtLBeaconSignal >> signalTypeLabel [
	^ self class name , ' ' , (eventName ifNil: [ '?' ])
]

{ #category : 'log view' }
GtLBeaconSignal >> textOf: aValue [
	aValue isString ifTrue: [ ^ aValue ].
	^ [ GtLCanonicalJson lineOf: aValue ]
		on: Error
		do: [ :anError | aValue printString ]
]
