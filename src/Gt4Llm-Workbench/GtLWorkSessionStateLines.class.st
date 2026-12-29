"
I write the lines of a work session's journal that no operation writes.

They are three: the state it is in after an operation (a baseline), a change of state that no operation made (an observation, such as Running to Stopped), and an image that ended while no operation stopped it (a crash, or a quit by itself).

So the journal also tells what happened between operations, also while no workbench image ran. After each probe the work session asks me to {{gtMethod:GtLWorkSessionStateLines>>#observe:}} its state while no operation runs: the first state probed after an operation ended is the baseline, and a state that differs from the baseline is an observation. I keep the baseline in memory; when I do not know it, I take it from the journal's last baseline or observation, so a workbench image that starts later compares its first probe with what the journal says, and an observation seen then says since when it was not observed. A line is written only while this workbench image may write.
"
Class {
	#name : 'GtLWorkSessionStateLines',
	#superclass : 'Object',
	#instVars : [
		'workSession',
		'baseline',
		'afterAnOperation'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'constants' }
GtLWorkSessionStateLines class >> events [
	"The events of my lines: a work session's journal reads them as lines of no operation (GtLJournal>>#otherEvents:)."

	^ #(#observation #baseline #crash #quitByItself)
]

{ #category : 'instance creation' }
GtLWorkSessionStateLines class >> workSession: aWorkSession [
	^ self new setWorkSession: aWorkSession
]

{ #category : 'accessing' }
GtLWorkSessionStateLines >> baseline [
	^ baseline
]

{ #category : 'writing' }
GtLWorkSessionStateLines >> journalBaseline: aStateKey [
	"The state an operation left, or the first one the journal saw, is persisted: a workbench image that starts later compares its first probe with it."

	baseline := aStateKey.
	afterAnOperation := false.
	^ self
		journalOther: 'baseline'
		data: (OrderedDictionary new
				at: 'state' put: aStateKey;
				yourself)
]

{ #category : 'writing' }
GtLWorkSessionStateLines >> journalCrash: anImageEnd [
	"A crash, or a quit by itself: anImageEnd names its event."

	^ self journalOther: anImageEnd journalEvent data: anImageEnd asJournalDictionary
]

{ #category : 'writing' }
GtLWorkSessionStateLines >> journalObservationFrom: aFromKey to: aToKey unobservedSince: aTimeStringOrNil [
	"A change of state no operation made. With aTimeStringOrNil, it was seen at the first probe of a workbench image after another one wrote the baseline: it happened while no workbench image ran, after that time."

	| aData |
	baseline := aToKey.
	aData := OrderedDictionary new
			at: 'from' put: aFromKey;
			at: 'to' put: aToKey;
			yourself.
	aTimeStringOrNil ifNotNil: [ aData at: 'unobservedSince' put: aTimeStringOrNil ].
	^ self journalOther: 'observation' data: aData
]

{ #category : 'writing' }
GtLWorkSessionStateLines >> journalOther: anEventName data: aDictionary [
	"A line of no operation, written only while this workbench image may write. A line the lease refuses stops this image's operations; any other refusal is a write problem of the journal, shown in its Problems view."

	workSession workbench mayWrite ifFalse: [ ^ nil ].
	aDictionary at: 'vmSession' put: workSession system vmSessionId.
	^ [ workSession journal
		appendOther: anEventName
		time: workSession now
		data: aDictionary ]
		on: GtLJournalUnavailable
		do: [ :anError | 
			anError isLeaseRefusal
				ifTrue: [ workSession operationTarget environment runner
						stopInFlightBecause: 'this image lost the lease: ' , anError messageText ].
			anError return: nil ]
]

{ #category : 'observing' }
GtLWorkSessionStateLines >> lastObservedLine [
	"The last line that records an observed state: an observation or a baseline that the journal's reader reads as a line of no operation (a line it left out as a problem is none) and whose state is a string. An operation that started or ended after it changed the state on purpose, so then there is none."

	| aReading theOthers |
	aReading := workSession journal read.
	theOthers := IdentitySet withAll: aReading otherLines.
	aReading lines
		reverseDo: [ :each | 
			| anEvent |
			anEvent := each at: 'event' ifAbsent: [ nil ].
			((theOthers includes: each)
				and: [ (#('observation' 'baseline') includes: anEvent)
						and: [ (self observedStateIn: each) isString ] ]) ifTrue: [ ^ each ].
			((each at: 'operation' ifAbsent: [ nil ]) notNil
				and: [ #('started' 'ended') includes: anEvent ]) ifTrue: [ ^ nil ] ].
	^ nil
]

{ #category : 'observing' }
GtLWorkSessionStateLines >> lastObservedStateIn: aLineOrNil [
	aLineOrNil ifNil: [ ^ nil ].
	^ (self observedStateIn: aLineOrNil)
		ifNotNil: [ :aKey | aKey asString asSymbol ]
]

{ #category : 'reading' }
GtLWorkSessionStateLines >> observations [
	^ workSession journal otherLines select: [ :each | (each at: 'event') = 'observation' ]
]

{ #category : 'observing' }
GtLWorkSessionStateLines >> observe: aStateKey [
	"Journals an observation when the probed state differs from the baseline, the last journaled state. Unknown is never a from. The first state probed after an operation ended, or with no observed state in the journal, is journaled as the baseline. A baseline written by another workbench image makes the observation one that happened while no workbench image of this VM session watched."

	| aLine |
	aStateKey = #unknown ifTrue: [ ^ nil ].
	(baseline isNil and: [ afterAnOperation not ])
		ifTrue: [ aLine := self lastObservedLine.
			baseline := self lastObservedStateIn: aLine ].
	baseline
		ifNil: [ self journalBaseline: aStateKey.
			^ nil ].
	baseline = aStateKey ifTrue: [ ^ nil ].
	^ self
		journalObservationFrom: baseline
		to: aStateKey
		unobservedSince: ((aLine notNil
				and: [ ((aLine at: 'data') at: 'vmSession' ifAbsent: [ nil ])
						~= workSession system vmSessionId ])
				ifTrue: [ (aLine at: 'time' ifAbsent: [ nil ])
						ifNotNil: [ :aTime | aTime isString ifTrue: [ aTime ] ] ])
]

{ #category : 'observing' }
GtLWorkSessionStateLines >> observedStateIn: aLine [
	"The state an observation or a baseline line records, as it is in the line: its to, or its state."

	| aData |
	aData := aLine at: 'data' ifAbsent: [ nil ].
	aData isDictionary ifFalse: [ ^ nil ].
	^ (aLine at: 'event' ifAbsent: [ nil ]) = 'observation'
		ifTrue: [ aData at: 'to' ifAbsent: [ nil ] ]
		ifFalse: [ aData at: 'state' ifAbsent: [ nil ] ]
]

{ #category : 'observing' }
GtLWorkSessionStateLines >> operationEnded [
	"An operation ended: the state it left is probed next and becomes the baseline; it is not a change no operation made, so the journal is not read for it."

	baseline := nil.
	afterAnOperation := true
]

{ #category : 'printing' }
GtLWorkSessionStateLines >> printOn: aStream [
	aStream nextPutAll: 'state lines of '; print: workSession name; nextPutAll: ', baseline '; print: baseline
]

{ #category : 'initialization' }
GtLWorkSessionStateLines >> setWorkSession: aWorkSession [
	workSession := aWorkSession.
	afterAnOperation := false
]
