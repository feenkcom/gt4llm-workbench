"
I am one summarised wait of a step: what it waited for, how often it polled, for how long, and whether the condition came true, timed out or was cancelled. A wait is one entry, however many probes it made.
"
Class {
	#name : 'GtLTraceWait',
	#superclass : 'GtLTraceEntry',
	#instVars : [
		'subject',
		'polls',
		'duration',
		'outcome'
	],
	#category : 'Gt4Llm-Workbench-Session-Trace',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'Trace'
}

{ #category : 'instance creation' }
GtLTraceWait class >> subject: aString [
	^ self new setSubject: aString
]

{ #category : 'accessing' }
GtLTraceWait >> addPoll [
	polls := polls + 1
]

{ #category : 'accessing' }
GtLTraceWait >> description [
	^ String
		streamContents: [ :aStream | 
			aStream
				nextPutAll: 'waited for ';
				nextPutAll: subject;
				nextPutAll: ': polled '.
			polls = 1
				ifTrue: [ aStream nextPutAll: 'once' ]
				ifFalse: [ aStream
						print: polls;
						nextPutAll: ' times' ].
			duration
				ifNotNil: [ aStream
						nextPutAll: ' over ';
						nextPutAll: (GtLStepRecord textOfDuration: duration) ].
			aStream
				nextPutAll: ': ';
				nextPutAll: outcome ]
]

{ #category : 'converting' }
GtLTraceWait >> detailDictionary [
	^ OrderedDictionary new
		at: 'subject' put: subject;
		at: 'polls' put: polls;
		at: 'milliseconds'
			put: (duration ifNotNil: [ :aDuration | aDuration asMilliSeconds ]);
		at: 'outcome' put: outcome;
		yourself
]

{ #category : 'accessing' }
GtLTraceWait >> duration [
	^ duration
]

{ #category : 'accessing' }
GtLTraceWait >> ended: aSymbol after: aDuration [
	outcome := aSymbol.
	duration := aDuration
]

{ #category : 'accessing' }
GtLTraceWait >> kindLabel [
	^ 'wait'
]

{ #category : 'accessing' }
GtLTraceWait >> outcome [
	^ outcome
]

{ #category : 'accessing' }
GtLTraceWait >> polls [
	^ polls
]

{ #category : 'converting' }
GtLTraceWait >> restoreDetailFrom: aDictionary [
	subject := aDictionary at: 'subject' ifAbsent: [ '' ].
	polls := aDictionary at: 'polls' ifAbsent: [ 0 ].
	duration := (aDictionary at: 'milliseconds' ifAbsent: [ nil ])
			ifNotNil: [ :aNumber | Duration milliSeconds: aNumber ].
	outcome := (aDictionary at: 'outcome' ifAbsent: [ 'waiting' ]) asSymbol
]

{ #category : 'initialization' }
GtLTraceWait >> setSubject: aString [
	subject := aString.
	polls := 0.
	outcome := #waiting
]

{ #category : 'views' }
GtLTraceWait >> traceDurationText [
	^ duration ifNil: [ '' ] ifNotNil: [ GtLStepRecord textOfDuration: duration ]
]
