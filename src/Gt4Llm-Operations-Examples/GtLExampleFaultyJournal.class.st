"
I am a journal that an example can make fail or stop at a chosen point.

So an example shows how the core survives a full disk, a torn line or another process in the middle of a write or a rotation.

- Fail: {{gtMethod:GtLExampleFaultyJournal>>#fail:after:}} refuses once the line of an event after a number of them, as a full disk refuses it (not as the lease does); {{gtMethod:GtLExampleFaultyJournal>>#tear:}} writes half of the next line of an event and then fails; failCarrying makes the next rotation unable to work out which lines to keep.
- Stop: {{gtMethod:GtLExampleFaultyJournal>>#hold:in:}} makes one process (or any, with nil) wait at a point until {{gtMethod:GtLExampleFaultyJournal>>#releaseHold}}, at most 3 s; isHolding says when it waits. The points: #lines after a read, #rotate when a write may rotate the journal, #lock before the rotation makes its lock and #locked once it holds it, #carried once it worked out the lines to carry, #removal before it removes the set-aside file, #write right before the bytes, #afterStarted after a started line, and #after: followed by an event name (as #'after:ended') after a line of that event.

{{gtMethod:GtLOperationExampleFixtures>>#faultyTarget:in:}} makes a target with me. {{gtClass:GtLOperationJournalExamples}} and the other example classes use me; {{gtClass:GtLInvariantCheckedJournal}} subclasses me.
"
Class {
	#name : 'GtLExampleFaultyJournal',
	#superclass : 'GtLJournal',
	#instVars : [
		'failures',
		'holdPoint',
		'holdProcess',
		'holdSemaphore',
		'isHolding',
		'tearEvent',
		'isTearing'
	],
	#category : 'Gt4Llm-Operations-Examples-Support',
	#package : 'Gt4Llm-Operations-Examples',
	#tag : 'Support'
}

{ #category : 'holding' }
GtLExampleFaultyJournal >> acquireRotationLock: aLock as: anOwner [
	"Holds at #lock before the rotation makes its lock, and at #locked once it holds it, before its first rename."

	| isAcquired |
	self holdAt: #lock.
	isAcquired := super acquireRotationLock: aLock as: anOwner.
	isAcquired ifTrue: [ self holdAt: #locked ].
	^ isAcquired
]

{ #category : 'writing' }
GtLExampleFaultyJournal >> append: aDictionary beforeWrite: aBlock [
	| anEvent anAnswer |
	anEvent := aDictionary at: 'event' ifAbsent: [ nil ].
	(self failures includesKey: anEvent)
		ifTrue: [ (self failures at: anEvent) <= 0
				ifTrue: [ self failures removeKey: anEvent.
					^ GtLJournalUnavailable signal: 'the file system refused: disk full' ].
			self failures at: anEvent put: (self failures at: anEvent) - 1 ].
	isTearing := tearEvent notNil and: [ tearEvent = anEvent ].
	isTearing ifTrue: [ tearEvent := nil ].
	anAnswer := super append: aDictionary beforeWrite: aBlock.
	anEvent = 'started' ifTrue: [ self holdAt: #afterStarted ].
	self holdAt: ('after:' , anEvent asString) asSymbol.
	^ anAnswer
]

{ #category : 'failing' }
GtLExampleFaultyJournal >> fail: anEventName after: anInteger [
	"The line of anEventName after anInteger of them is refused once."

	self failures at: anEventName put: anInteger
]

{ #category : 'failing' }
GtLExampleFaultyJournal >> failCarrying [
	"The next rotation cannot work out which lines of its generation to keep (linesToCarryFrom:recent: signals once)."

	self failures at: #carry put: 0
]

{ #category : 'failing' }
GtLExampleFaultyJournal >> failures [
	^ failures ifNil: [ failures := Dictionary new ]
]

{ #category : 'holding' }
GtLExampleFaultyJournal >> hold: aPoint in: aProcessOrNil [
	holdSemaphore := Semaphore new.
	holdProcess := aProcessOrNil.
	holdPoint := aPoint
]

{ #category : 'holding' }
GtLExampleFaultyJournal >> holdAt: aPoint [
	(holdPoint = aPoint and: [ holdProcess isNil or: [ holdProcess == Processor activeProcess ] ])
		ifFalse: [ ^ self ].
	holdPoint := nil.
	isHolding := true.
	[ holdSemaphore waitTimeoutMilliseconds: 3000 ] ensure: [ isHolding := false ]
]

{ #category : 'holding' }
GtLExampleFaultyJournal >> isHolding [
	^ isHolding = true
]

{ #category : 'rotating' }
GtLExampleFaultyJournal >> linesToCarryFrom: aFile recent: theRecentBytes [
	| theLines |
	(self failures includesKey: #carry)
		ifTrue: [ self failures removeKey: #carry.
			self error: 'the lines to carry could not be worked out' ].
	theLines := super linesToCarryFrom: aFile recent: theRecentBytes.
	self holdAt: #carried.
	^ theLines
]

{ #category : 'reading' }
GtLExampleFaultyJournal >> read [
	| aReading |
	aReading := super read.
	self holdAt: #lines.
	^ aReading
]

{ #category : 'holding' }
GtLExampleFaultyJournal >> releaseHold [
	holdSemaphore ifNotNil: [ :aSemaphore | aSemaphore signal ]
]

{ #category : 'writing' }
GtLExampleFaultyJournal >> rotateIfNeeded [
	self holdAt: #rotate.
	^ super rotateIfNeeded
]

{ #category : 'holding' }
GtLExampleFaultyJournal >> rotationReplacedTheGeneration [
	self holdAt: #removal
]

{ #category : 'failing' }
GtLExampleFaultyJournal >> tear: anEventName [
	"The next line of anEventName is torn: half its bytes reach the file, then the disk fails."

	tearEvent := anEventName
]

{ #category : 'writing' }
GtLExampleFaultyJournal >> write: theBytes [
	self holdAt: #write.
	isTearing = true
		ifTrue: [ isTearing := false.
			super write: (theBytes first: theBytes size // 2).
			^ self error: 'disk full after half the line' ].
	^ super write: theBytes
]
