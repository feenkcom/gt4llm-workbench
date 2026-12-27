"
I am what Claude Code reports about one sub-agent call: the sub-agent's tool uses, its tokens and its duration.

The call's Agent result (for a call in the foreground) or its task notification (for a call in the background) gives me ({{gtClass:GtLAgentActivityBuilder}}). My tokens are the sub-agent's final context (its last request), not the tokens it used, so they are never added up. The tokens that sub-agents used are counted from their own files ({{gtMethod:GtLTranscript>>#tokensByModelWithSubagents}}). A part that is not a number is unknown. I print as Claude Code's line, each number rounded before its unit is chosen: 5 tool uses · 1.2k tokens · 1.0 s.
"
Class {
	#name : 'GtLSubagentUsage',
	#superclass : 'Object',
	#instVars : [
		'toolUses',
		'tokens',
		'durationMs'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'printing' }
GtLSubagentUsage class >> compactCountOf: aNumber [
	"A count as Claude Code shows tokens: 999, 1.2k, 34.5k, 1.2M. It is rounded to one decimal before its unit is chosen, so 999 950 is 1.0M, never 1000.0k."

	| aTenths |
	aNumber rounded < 1000 ifTrue: [ ^ aNumber rounded printString ].
	aTenths := (aNumber / 100) rounded.
	aTenths < 10000 ifTrue: [ ^ (aTenths / 10 printShowingDecimalPlaces: 1) , 'k' ].
	^ ((aNumber / 100000) rounded / 10 printShowingDecimalPlaces: 1) , 'M'
]

{ #category : 'printing' }
GtLSubagentUsage class >> durationTextOf: aMilliseconds [
	"A duration in seconds with one decimal under a minute (12.3 s), else in minutes and whole seconds (1 min, 2 min 13 s). It is rounded before its unit is chosen, so 59 960 ms is 1 min, never 60.0 s."

	| aTenths aSeconds |
	aTenths := (aMilliseconds / 100) rounded.
	aTenths < 600 ifTrue: [ ^ (aTenths / 10 printShowingDecimalPlaces: 1) , ' s' ].
	aSeconds := (aMilliseconds / 1000) rounded.
	^ aSeconds \\ 60 = 0
		ifTrue: [ (aSeconds // 60) printString , ' min' ]
		ifFalse: [ (aSeconds // 60) printString , ' min ' , (aSeconds \\ 60) printString , ' s' ]
]

{ #category : 'instance creation' }
GtLSubagentUsage class >> toolUses: aCount tokens: aTokenCount durationMs: aDuration [
	^ self new
		setToolUses: aCount
		tokens: aTokenCount
		durationMs: aDuration
]

{ #category : 'accessing' }
GtLSubagentUsage >> durationMs [
	^ durationMs
]

{ #category : 'printing' }
GtLSubagentUsage >> printOn: aStream [
	"Claude Code's line: 5 tool uses · 1.2k tokens · 1.0 s, each part only when it is known."

	| theParts |
	theParts := OrderedCollection new.
	toolUses
		ifNotNil: [ theParts
				add: toolUses printString
						, (toolUses = 1 ifTrue: [ ' tool use' ] ifFalse: [ ' tool uses' ]) ].
	tokens
		ifNotNil: [ theParts add: (self class compactCountOf: tokens) , ' tokens' ].
	durationMs ifNotNil: [ theParts add: (self class durationTextOf: durationMs) ].
	aStream nextPutAll: (' · ' join: theParts)
]

{ #category : 'initialization' }
GtLSubagentUsage >> setToolUses: aCount tokens: aTokenCount durationMs: aDuration [
	"A part that is no number is not known."

	toolUses := aCount isNumber ifTrue: [ aCount ].
	tokens := aTokenCount isNumber ifTrue: [ aTokenCount ].
	durationMs := aDuration isNumber ifTrue: [ aDuration ]
]

{ #category : 'accessing' }
GtLSubagentUsage >> tokens [
	"The sub-agent's final context: the tokens of its last request, input, output and cache together."

	^ tokens
]

{ #category : 'accessing' }
GtLSubagentUsage >> toolUses [
	^ toolUses
]
