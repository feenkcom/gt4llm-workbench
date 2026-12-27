"
I am a Beacon logger that hands every signal to a block, for examples that look at the signals as they are emitted.

{{gtMethod:GtLBlockLogger>>#block:}} gives the block; startFor: a signal class starts me and stop stops me. {{gtMethod:GtLBeaconExamples>>#recordSignalsInto:during:}} groups the signals of a run with me, and the examples of the packages built on this one use me too.
"
Class {
	#name : 'GtLBlockLogger',
	#superclass : 'SignalLogger',
	#instVars : [
		'block'
	],
	#category : 'Gt4Llm-Operations-Beacon-Examples-Support',
	#package : 'Gt4Llm-Operations-Beacon-Examples',
	#tag : 'Support'
}

{ #category : 'accessing' }
GtLBlockLogger >> block: aBlock [
	block := aBlock
]

{ #category : 'logging' }
GtLBlockLogger >> nextPut: aSignal [
	block value: aSignal
]
