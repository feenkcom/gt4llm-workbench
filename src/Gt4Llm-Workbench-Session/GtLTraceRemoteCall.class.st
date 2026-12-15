"
I am a trace entry for a call into the session image through its control channel: the start of the source sent, how long it took and its outcome (a value, an error or a time-out).
"
Class {
	#name : 'GtLTraceRemoteCall',
	#superclass : 'GtLTraceEntry',
	#instVars : [
		'source',
		'outcome',
		'duration'
	],
	#category : 'Gt4Llm-Workbench-Session-Trace',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'Trace'
}

{ #category : 'tracing' }
GtLTraceRemoteCall class >> skipLiteralIn: aStream [
	"Skips the rest of a string literal, its doubled quotes included."

	[ aStream atEnd ]
		whileFalse: [ aStream next = $'
				ifTrue: [ aStream peek = $' ifTrue: [ aStream next ] ifFalse: [ ^ self ] ] ]
]

{ #category : 'instance creation' }
GtLTraceRemoteCall class >> source: aString [
	^ self new setSource: aString
]

{ #category : 'tracing' }
GtLTraceRemoteCall class >> withoutStringLiterals: aString [
	"The string literals of a call can hold values, such as the environment of an ACP start: the trace keeps only their place. Comments are hidden the same way; a character literal such as $' is kept as it is."

	^ String
		streamContents: [ :anOutput | 
			| anInput |
			anInput := aString readStream.
			[ anInput atEnd ]
				whileFalse: [ | aCharacter |
					aCharacter := anInput next.
					aCharacter = $$
						ifTrue: [ anOutput nextPut: aCharacter.
							anInput atEnd ifFalse: [ anOutput nextPut: anInput next ] ]
						ifFalse: [ aCharacter = $'
								ifTrue: [ self skipLiteralIn: anInput.
									anOutput nextPutAll: '''…''' ]
								ifFalse: [ aCharacter = $"
										ifTrue: [ anInput upTo: $".
											anOutput nextPutAll: '"…"' ]
										ifFalse: [ anOutput nextPut: aCharacter ] ] ] ] ]
]

{ #category : 'accessing' }
GtLTraceRemoteCall >> description [
	^ String
		streamContents: [ :aStream | 
			aStream
				nextPutAll: (source copyReplaceAll: String cr with: ' ');
				nextPutAll: ' → ';
				nextPutAll: outcome.
			duration
				ifNotNil: [ aStream
						nextPutAll: ' in ';
						nextPutAll: (GtLStepRecord textOfDuration: duration) ] ]
]

{ #category : 'converting' }
GtLTraceRemoteCall >> detailDictionary [
	^ OrderedDictionary new
		at: 'source' put: source;
		at: 'outcome' put: outcome;
		at: 'milliseconds'
			put: (duration ifNotNil: [ :aDuration | aDuration asMilliSeconds ]);
		yourself
]

{ #category : 'accessing' }
GtLTraceRemoteCall >> ended: aString after: aDuration [
	outcome := aString.
	duration := aDuration
]

{ #category : 'accessing' }
GtLTraceRemoteCall >> kindLabel [
	^ 'remote call'
]

{ #category : 'accessing' }
GtLTraceRemoteCall >> outcome [
	^ outcome
]

{ #category : 'converting' }
GtLTraceRemoteCall >> restoreDetailFrom: aDictionary [
	source := aDictionary at: 'source' ifAbsent: [ '' ].
	outcome := aDictionary at: 'outcome' ifAbsent: [ '' ].
	duration := (aDictionary at: 'milliseconds' ifAbsent: [ nil ])
			ifNotNil: [ :aNumber | Duration milliSeconds: aNumber ]
]

{ #category : 'initialization' }
GtLTraceRemoteCall >> setSource: aString [
	"The start of the source sent, without the values of its string literals."

	| aSource |
	aSource := self class withoutStringLiterals: aString.
	source := aSource size > 160
			ifTrue: [ (aSource first: 160) , '…' ]
			ifFalse: [ aSource ].
	outcome := 'running'
]

{ #category : 'accessing' }
GtLTraceRemoteCall >> source [
	^ source
]

{ #category : 'views' }
GtLTraceRemoteCall >> traceDurationText [
	^ duration ifNil: [ '' ] ifNotNil: [ GtLStepRecord textOfDuration: duration ]
]
