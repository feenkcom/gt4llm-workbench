"
I am the branch a step took and why, such as 'no agent run is alive: nothing to stop'.
"
Class {
	#name : 'GtLTraceDecision',
	#superclass : 'GtLTraceNote',
	#category : 'Gt4Llm-Workbench-Session-Trace',
	#package : 'Gt4Llm-Workbench-Session',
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
