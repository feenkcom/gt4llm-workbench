"
I am what the monitor last saw of one work session, and the ends of its operations that wait for the monitor's next look.

The monitor starts a probe ({{gtMethod:GtLWorkSessionProbeLedger>>#start}}), and its facts replace mine ({{gtMethod:GtLWorkSessionProbeLedger>>#latestProbe:}}) or its failure is noted ({{gtMethod:GtLWorkSessionProbeLedger>>#failed:}}). The work session's status is derived from my facts ({{gtClass:GtLWorkSessionStatus}}). An operation that must end with what the image says after it (a stop, a start) settles its end after the next probe that started after it ({{gtMethod:GtLWorkSessionProbeLedger>>#settleAfterTheNextProbe:then:}}); the work session settles them when that probe ended ({{gtMethod:GtLWorkSessionProbeLedger>>#endsSettledBy:}}). An agent event of the current run updates my latest event at once, before the next probe. My Probes view shows my facts, the probes started and the ends waiting.
"
Class {
	#name : 'GtLWorkSessionProbeLedger',
	#superclass : 'Object',
	#instVars : [
		'latestProbe',
		'failure',
		'started',
		'awaiting',
		'mutex'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'ends' }
GtLWorkSessionProbeLedger >> awaiting [
	"The ends waiting for the next probe, as operation -> settle block."

	^ mutex critical: [ awaiting collect: [ :each | each key ] ]
]

{ #category : 'ends' }
GtLWorkSessionProbeLedger >> endsSettledBy: aProbeNumber [
	"The ends waiting for a probe that the probe of that number follows, as operation -> settle block; they wait no more."

	^ mutex
		critical: [ | theSettled |
			theSettled := awaiting select: [ :each | each value < aProbeNumber ].
			awaiting removeAllSuchThat: [ :each | each value < aProbeNumber ].
			theSettled collect: [ :each | each key ] ]
]

{ #category : 'probing' }
GtLWorkSessionProbeLedger >> failed: aString [
	failure := aString
]

{ #category : 'accessing' }
GtLWorkSessionProbeLedger >> failure [
	"Why the last probe failed, or nil after a probe that read the facts: the status is stale while it is set."

	^ failure
]

{ #category : 'gt-extensions' }
GtLWorkSessionProbeLedger >> gtProbesFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Probes';
		priority: 10;
		question: 'What did the monitor last see of this work session, did its last probe fail, and which operation ends wait for its next probe?';
		items: [ {'Probes started' -> started.
				'Last facts' -> (latestProbe ifNil: [ 'none yet' ]).
				'Last probe'
					-> (failure
							ifNil: [ 'read the facts' ]
							ifNotNil: [ :aReason | 'failed: ' , aReason ])}
				, (self awaiting collect: [ :each | 'Waits for the next probe' -> each key ]) ];
		column: 'What'
			text: [ :each | each key ]
			width: 160;
		column: 'Value' text: [ :each | each value printString ];
		send: [ :each | each value ]
]

{ #category : 'initialization' }
GtLWorkSessionProbeLedger >> initialize [
	super initialize.
	started := 0.
	awaiting := OrderedCollection new.
	mutex := Mutex new
]

{ #category : 'accessing' }
GtLWorkSessionProbeLedger >> latestProbe [
	"What the monitor's last probe that succeeded read, or nil before the first."

	^ latestProbe
]

{ #category : 'probing' }
GtLWorkSessionProbeLedger >> latestProbe: aProbe [
	"Facts a probe read: the status is no longer stale."

	latestProbe := aProbe.
	failure := nil
]

{ #category : 'probing' }
GtLWorkSessionProbeLedger >> noteLatestAgentEvent: anAgentEvent [
	"The monitor consumed a newer event of the current run between two probes: the facts answer it at once."

	latestProbe ifNotNil: [ latestProbe := latestProbe withLatestAgentEvent: anAgentEvent ]
]

{ #category : 'printing' }
GtLWorkSessionProbeLedger >> printOn: aStream [
	aStream
		nextPutAll: 'Probes: ';
		print: started;
		nextPutAll: ' started'.
	failure ifNotNil: [ aStream nextPutAll: ', the last failed' ].
	awaiting
		ifNotEmpty: [ aStream
				nextPutAll: ', ';
				print: awaiting size;
				nextPutAll: ' ends waiting' ]
]

{ #category : 'ends' }
GtLWorkSessionProbeLedger >> settleAfterTheNextProbe: anOperation then: aSettleBlock [
	"anOperation ended: aSettleBlock settles its end once a probe that started after now ended."

	mutex critical: [ awaiting add: anOperation -> aSettleBlock -> started ]
]

{ #category : 'probing' }
GtLWorkSessionProbeLedger >> start [
	"A probe starts; answers its number."

	^ mutex critical: [ started := started + 1 ]
]

{ #category : 'accessing' }
GtLWorkSessionProbeLedger >> started [
	"How many probes started."

	^ started
]
