"
I am the Beacon subscriber of the operations of one environment: each event of its operations becomes a Beacon signal.

- Subscribed to an environment ({{gtMethod:GtLOperationEnvironment>>#subscribe:}}), I get each {{gtClass:GtLOperationEventAppended}} ({{gtMethod:GtLBeaconEmitter>>#value:}}) and emit for each event of its operations a {{gtClass:GtLOperationSignal}}, {{gtClass:GtLStepSignal}} or {{gtClass:GtLOperationNoteSignal}} keyed by the operation's id and stamped with the event's own time, so that signals and journal agree ({{gtMethod:GtLBeaconEmitter>>#signalFor:in:}}). The signals copy plain data, never the plan, a record or an action. {{gtMethod:GtLBeaconEmitter>>#signalClass:forKinds:}} gives the operations of some kinds a signal class of their own.
- My origin, the client that made me ({{gtMethod:GtLBeaconEmitter class>>#origin:}}), emits its other signals through me ({{gtMethod:GtLBeaconEmitter>>#emit:}}); each signal I emit carries my origin.
- {{gtMethod:GtLBeaconEmitter>>#writeTo:}} appends to a log file ({{gtClass:GtLBeaconLogFile}}) the signals of my origin and of the origins I accept ({{gtMethod:GtLBeaconEmitter>>#accept:}}, a host my origin calls through), never those of another subscriber's origin; stopWriting stops it.

I am optional: disabled I emit nothing, absent nothing changes, and a failing logger never fails what emitted. The environment notes a failure while I emit an operation's event as a subscriber problem ({{gtMethod:GtLOperationEnvironment>>#subscriberProblems}}); emit: notes the others in my Problems view.
"
Class {
	#name : 'GtLBeaconEmitter',
	#superclass : 'GtBeaconSignalsEmitter',
	#instVars : [
		'origin',
		'acceptedOrigins',
		'kindSignalClasses',
		'logFile',
		'callNumber',
		'mutex',
		'problems'
	],
	#category : 'Gt4Llm-Operations-Beacon-Log',
	#package : 'Gt4Llm-Operations-Beacon',
	#tag : 'Log'
}

{ #category : 'instance creation' }
GtLBeaconEmitter class >> origin: anObject [
	^ self new setOrigin: anObject
]

{ #category : 'origins' }
GtLBeaconEmitter >> accept: anObject [
	"My log file also takes the signals whose origin is anObject (a host my origin calls through)."

	anObject ifNotNil: [ acceptedOrigins add: anObject ]
]

{ #category : 'origins' }
GtLBeaconEmitter >> accepts: aSignal [
	^ acceptedOrigins includes: aSignal origin
]

{ #category : 'emitting' }
GtLBeaconEmitter >> basicEmit: aSignal [
	self
		whenEnabled: [ aSignal origin: origin.
			aSignal emit ].
	^ aSignal
]

{ #category : 'private' }
GtLBeaconEmitter >> dataOf: anEvent in: anOperation [
	| aData |
	aData := Dictionary new.
	(#(#started #refused) includes: anEvent name)
		ifTrue: [ anOperation plan
				ifNotNil: [ :aPlan | 
					aData
						at: 'kind' put: aPlan kindKey;
						at: 'target' put: aPlan targetId ].
			aData
				at: 'label' put: anOperation label;
				at: 'planDigest'
					put: (anOperation plan ifNotNil: [ :aPlan | aPlan digest ]);
				at: 'cause' put: anOperation causeId;
				at: 'parent' put: anOperation parentId ].
	anEvent step
		ifNotNil: [ :anIndex | 
			aData at: 'step' put: anIndex.
			anOperation plan
				ifNotNil: [ :aPlan | 
					(anIndex between: 1 and: aPlan steps size)
						ifTrue: [ aData at: 'label' put: (aPlan steps at: anIndex) label ] ] ].
	anEvent data
		ifNotNil: [ :theData | 
			theData
				keysAndValuesDo: [ :aKey :aValue | 
					(#('plan' 'trace' 'action') includes: aKey asString)
						ifFalse: [ aData at: aKey asString put: aValue ] ] ].
	^ aData
]

{ #category : 'emitting' }
GtLBeaconEmitter >> emit: aSignal [
	"Emits aSignal as mine, unless I am disabled. A logger that fails is noted (problems) and stops nothing."

	^ [ self basicEmit: aSignal ]
		on: Error
		do: [ :anError | 
			self noteProblem: anError.
			anError return: aSignal ]
]

{ #category : 'views' }
GtLBeaconEmitter >> gtProblemsFor: aView [
	<gtView>
	^ aView list
		title: 'Problems';
		priority: 30;
		items: [ self problems ]
]

{ #category : 'initialization' }
GtLBeaconEmitter >> initialize [
	super initialize.
	acceptedOrigins := IdentitySet new.
	kindSignalClasses := Dictionary new.
	callNumber := 0.
	mutex := Mutex new.
	problems := OrderedCollection new
]

{ #category : 'testing' }
GtLBeaconEmitter >> isWriting [
	^ logFile notNil and: [ logFile isRunning ]
]

{ #category : 'accessing' }
GtLBeaconEmitter >> logFile [
	^ logFile
]

{ #category : 'emitting' }
GtLBeaconEmitter >> nextKeyWith: aPrefix [
	"A key of its own for each call: its start and end signals pair on it."

	| aNumber |
	mutex critical: [ aNumber := callNumber := callNumber + 1 ].
	^ aPrefix , '-' , aNumber printString
]

{ #category : 'private' }
GtLBeaconEmitter >> noteProblem: anError [
	mutex
		critical: [ problems size >= 100 ifTrue: [ problems removeFirst ].
			problems add: anError class name , ': ' , anError messageText asString ]
]

{ #category : 'observing' }
GtLBeaconEmitter >> operation: anOperation appended: anEvent [
	self whenEnabled: [ self basicEmit: (self signalFor: anEvent in: anOperation) ]
]

{ #category : 'accessing' }
GtLBeaconEmitter >> origin [
	^ origin
]

{ #category : 'printing' }
GtLBeaconEmitter >> printOn: aStream [
	aStream nextPutAll: 'Beacon emitter'.
	self isEmittingEnabled ifFalse: [ aStream nextPutAll: ' (off)' ].
	logFile ifNotNil: [ aStream nextPutAll: ', '; print: logFile ]
]

{ #category : 'accessing' }
GtLBeaconEmitter >> problems [
	^ mutex critical: [ problems copy ]
]

{ #category : 'initialization' }
GtLBeaconEmitter >> setOrigin: anObject [
	origin := anObject.
	self accept: anObject
]

{ #category : 'kinds' }
GtLBeaconEmitter >> signalClass: aSignalClass forKinds: theKindKeys [
	"The operations of these kinds start and end with signals of aSignalClass (a GtLOperationSignal), so a log tells them apart."

	theKindKeys do: [ :each | kindSignalClasses at: each asString put: aSignalClass ]
]

{ #category : 'private' }
GtLBeaconEmitter >> signalClassFor: anEvent in: anOperation [
	(#(#started #ended #refused) includes: anEvent name)
		ifTrue: [ ^ anOperation plan
				ifNil: [ GtLOperationSignal ]
				ifNotNil: [ :aPlan | kindSignalClasses at: aPlan kindKey asString ifAbsent: [ GtLOperationSignal ] ] ].
	anEvent name = #stepStarted ifTrue: [ ^ GtLStepSignal ].
	(anEvent name = #stepEnded
		and: [ anOperation events
				anySatisfy: [ :each | each name = #stepStarted and: [ each step = anEvent step ] ] ])
		ifTrue: [ ^ GtLStepSignal ].
	^ GtLOperationNoteSignal
]

{ #category : 'private' }
GtLBeaconEmitter >> signalFor: anEvent in: anOperation [
	| aSignal |
	aSignal := (self signalClassFor: anEvent in: anOperation)
			key: anOperation id
			event: anEvent name asString
			data: (self dataOf: anEvent in: anOperation).
	aSignal timestamp: anEvent time.
	(#(#started #stepStarted) includes: anEvent name) ifTrue: [ aSignal markAsStartSignal ].
	(anEvent name = #ended or: [ anEvent name = #stepEnded and: [ aSignal class = GtLStepSignal ] ])
		ifTrue: [ aSignal markAsEndSignal ].
	^ aSignal
]

{ #category : 'writing' }
GtLBeaconEmitter >> stop [
	"Stops writing my log file (stopWriting). The agent-image package sends this selector, which every image implements, and not stopWriting, which only this package does: an agent image without Beacon loads no Gt4Llm-Operations-Beacon (rule 27)."

	self stopWriting
]

{ #category : 'writing' }
GtLBeaconEmitter >> stopWriting [
	| aFile |
	mutex
		critical: [ aFile := logFile.
			logFile := nil ].
	aFile ifNotNil: [ aFile stop ]
]

{ #category : 'subscribing' }
GtLBeaconEmitter >> value: anOperationEventAppended [
	"As a subscriber of an operation environment (GtLOperationEnvironment>>#subscribe:)."

	self
		operation: anOperationEventAppended operation
		appended: anOperationEventAppended event
]

{ #category : 'writing' }
GtLBeaconEmitter >> writeTo: aFileReference [
	"My signals, and those of my accepted origins, go into aFileReference from now on (appended); a file I wrote before is stopped first. Under my mutex, so that two processes applying the setting at once make one logger."

	^ mutex
		critical: [ (logFile notNil
				and: [ logFile file = aFileReference and: [ logFile isRunning ] ])
				ifFalse: [ logFile ifNotNil: [ :anOld | anOld stop ].
					logFile := GtLBeaconLogFile
							file: aFileReference
							accepting: [ :aSignal | self accepts: aSignal ].
					logFile start ].
			logFile ]
]
