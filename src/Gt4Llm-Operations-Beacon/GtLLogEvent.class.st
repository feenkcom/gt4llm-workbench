"
I am an operation, a step or a call in a Beacon log: its start and end signals, with what came between them.

{{gtClass:GtLEventsGrouper}} makes me from a start signal and adds the signals of my key while I am open: a sub-event (a step of my operation) or a one-shot signal, which is one of my notes ({{gtMethod:GtLLogEvent>>#notes}}). My entries keep both in the order they came ({{gtMethod:GtLLogEvent>>#entries}}); in the Events view they are my children, and my duration says 'not ended' until my end came.
"
Class {
	#name : 'GtLLogEvent',
	#superclass : 'GtBeaconLogEvent',
	#instVars : [
		'entries'
	],
	#category : 'Gt4Llm-Operations-Beacon-Log',
	#package : 'Gt4Llm-Operations-Beacon',
	#tag : 'Log'
}

{ #category : 'adding' }
GtLLogEvent >> addSignal: aSignal [
	super addSignal: aSignal.
	aSignal isOneShot ifTrue: [ self entries add: aSignal ]
]

{ #category : 'adding' }
GtLLogEvent >> addSubEvent: anEvent [
	super addSubEvent: anEvent.
	self entries add: anEvent
]

{ #category : 'accessing' }
GtLLogEvent >> correlationKey [
	^ self eventStartedSignal correlationKey
]

{ #category : 'printing' }
GtLLogEvent >> descriptionOn: aStream [
	| aStart |
	aStart := self eventStartedSignal.
	aStream
		nextPutAll: aStart class name;
		space;
		nextPutAll: aStart correlationKey asString.
	aStart label ifNotNil: [ :aLabel | aStream space; nextPutAll: aLabel asString ]
]

{ #category : 'accessing' }
GtLLogEvent >> endSignal [
	^ self signals detect: [ :each | each isEndSignalType ] ifNone: [ nil ]
]

{ #category : 'accessing' }
GtLLogEvent >> entries [
	"My sub-events and notes, in the order they came."

	^ entries ifNil: [ entries := OrderedCollection new ]
]

{ #category : 'gt-extensions' }
GtLLogEvent >> gtViewExecutionTimelineListFor: aView [
	"Not shown: GT's execution timeline fails on durations below a millisecond, which most of my calls have; my Events view shows the same entries with their durations."

	<gtView>
	^ aView empty
]

{ #category : 'testing' }
GtLLogEvent >> isEnded [
	^ self endSignal notNil
]

{ #category : 'log view' }
GtLLogEvent >> logChildren [
	^ self entries asArray
]

{ #category : 'log view' }
GtLLogEvent >> logDurationText [
	^ self isEnded
		ifTrue: [ (self endSignal timestamp - self eventStartedSignal timestamp) asMilliSeconds printString , ' ms' ]
		ifFalse: [ 'not ended' ]
]

{ #category : 'log view' }
GtLLogEvent >> logKeyText [
	^ self correlationKey asString
]

{ #category : 'log view' }
GtLLogEvent >> logSignalText [
	^ self eventStartedSignal logSignalText
]

{ #category : 'log view' }
GtLLogEvent >> logTimeText [
	^ self eventStartedSignal logTimeText
]

{ #category : 'log view' }
GtLLogEvent >> logWhatText [
	| aText |
	aText := self eventStartedSignal logWhatText.
	^ self endSignal
		ifNil: [ aText ]
		ifNotNil: [ :anEnd | 
			(anEnd dataAt: 'outcome')
				ifNil: [ aText ]
				ifNotNil: [ :anOutcome | aText , ' → ' , anOutcome asString ] ]
]

{ #category : 'accessing' }
GtLLogEvent >> notes [
	^ self signals select: [ :each | each isOneShot ]
]
