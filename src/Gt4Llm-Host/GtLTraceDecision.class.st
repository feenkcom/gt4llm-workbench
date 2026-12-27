"
I am the branch a step took and why, as a text.

{{gtMethod:GtLStepRecord>>#decided:}} adds me; I show as a decision in the step's trace, so a reader sees why the step did what it did, or did nothing.
"
Class {
	#name : 'GtLTraceDecision',
	#superclass : 'GtLTraceNote',
	#category : 'Gt4Llm-Host-Trace',
	#package : 'Gt4Llm-Host',
	#tag : 'Trace'
}

{ #category : 'printing' }
GtLTraceDecision >> descriptionText [
	^ self description asRopedText bold
]

{ #category : 'accessing' }
GtLTraceDecision >> kindLabel [
	^ 'decision'
]
