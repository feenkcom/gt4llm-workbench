"
I am how full the context window of a work session's current conversation is: the tokens used, the size of the window, and where these numbers come from.

{{gtMethod:GtLWorkSessionAgent>>#contextUsage}} makes me from the first source that has the numbers:
- the ACP session, which reports them exactly;
- the transcript, when it reports the window too (Codex);
- an estimate by the agent kind from the transcript's latest context size and the window the run's settings give for the model ({{gtMethod:GtLAgentKind>>#estimatedContextUsageOf:settings:}}, Claude Code).

An estimate is marked ≈. My level (normal, warning from 80 %, critical from 95 %) gives my colour in the work session's header.
"
Class {
	#name : 'GtLContextUsage',
	#superclass : 'Object',
	#instVars : [
		'usedTokens',
		'windowTokens',
		'isEstimate',
		'source',
		'activity'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'instance creation' }
GtLContextUsage class >> used: aUsedCount of: aWindowCount estimated: aBoolean from: aSourceText [
	^ self new
		setUsed: aUsedCount
		of: aWindowCount
		estimated: aBoolean
		from: aSourceText
]

{ #category : 'accessing' }
GtLContextUsage >> activity [
	^ activity
]

{ #category : 'accessing' }
GtLContextUsage >> activity: anAgentActivity [
	activity := anAgentActivity
]

{ #category : 'views' }
GtLContextUsage >> contextRows [
	| aRow |
	aRow := [ :aLabel :aText :aBlock | 
		GtLWorkSessionOverviewRow
			label: aLabel
			text: aText
			object: aBlock ].
	^ {aRow
			value: 'Used'
			value: self labelText
			value: [ self ].
		aRow
			value: 'Tokens used'
			value: usedTokens printString
			value: [ usedTokens ].
		aRow
			value: 'Context window'
			value: windowTokens printString
			value: [ windowTokens ].
		aRow
			value: 'Source'
			value: (isEstimate
					ifTrue: [ 'estimated from the ' ]
					ifFalse: [ 'reported by the ' ]) , source
			value: [ source ].
		aRow
			value: 'After each message'
			value: (activity
					ifNil: [ 'not known' ]
					ifNotNil: [ :anActivity | anActivity contextSamples size printString , ' context sizes' ])
			value: [ activity
					ifNotNil: [ :anActivity | anActivity contextSamples asArray ] ]}
]

{ #category : 'views' }
GtLContextUsage >> gtContextFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Context';
		priority: 10;
		question: 'How much of the context window does the current conversation use, and where do the numbers come from?';
		items: [ self contextRows ];
		column: 'Property'
			text: [ :each | each label ]
			width: 140;
		column: 'Value' text: [ :each | each text ];
		send: [ :each | each object ]
]

{ #category : 'testing' }
GtLContextUsage >> isEstimate [
	^ isEstimate
]

{ #category : 'printing' }
GtLContextUsage >> labelText [
	"An estimate is marked ≈; a context in use that rounds to 0 % reads <1%."

	^ (isEstimate ifTrue: [ '≈' ] ifFalse: [ '' ])
		, ((usedTokens > 0 and: [ self percent = 0 ])
				ifTrue: [ '<1' ]
				ifFalse: [ self percent printString ]) , '%'
]

{ #category : 'accessing' }
GtLContextUsage >> level [
	self percent >= 95 ifTrue: [ ^ #critical ].
	self percent >= 80 ifTrue: [ ^ #warning ].
	^ #normal
]

{ #category : 'accessing' }
GtLContextUsage >> percent [
	windowTokens > 0 ifFalse: [ ^ 0 ].
	^ (usedTokens * 100 / windowTokens) rounded
]

{ #category : 'printing' }
GtLContextUsage >> printOn: aStream [
	aStream
		nextPutAll: self labelText;
		nextPutAll: ' (';
		print: usedTokens;
		nextPutAll: ' of ';
		print: windowTokens;
		nextPutAll: ' tokens)'
]

{ #category : 'initialization' }
GtLContextUsage >> setUsed: aUsedCount of: aWindowCount estimated: aBoolean from: aSourceText [
	usedTokens := aUsedCount.
	windowTokens := aWindowCount.
	isEstimate := aBoolean.
	source := aSourceText
]

{ #category : 'accessing' }
GtLContextUsage >> source [
	^ source
]

{ #category : 'printing' }
GtLContextUsage >> tooltipText [
	^ 'Context used: ' , usedTokens printString , ' of ' , windowTokens printString
		, ' tokens, '
		, (isEstimate ifTrue: [ 'estimated from the ' ] ifFalse: [ 'reported by the ' ])
		, source
]

{ #category : 'accessing' }
GtLContextUsage >> usedTokens [
	^ usedTokens
]

{ #category : 'accessing' }
GtLContextUsage >> windowTokens [
	^ windowTokens
]
