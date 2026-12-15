"
I am a trace entry for a progress message of a step: what the step was doing at that time. I keep only the text; my time says when.
"
Class {
	#name : 'GtLTraceNote',
	#superclass : 'GtLTraceEntry',
	#instVars : [
		'text'
	],
	#category : 'Gt4Llm-Workbench-Session-Trace',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'Trace'
}

{ #category : 'accessing' }
GtLTraceNote >> description [
	^ text asString
]

{ #category : 'converting' }
GtLTraceNote >> detailDictionary [
	^ Dictionary new
		at: 'text' put: self description;
		yourself
]

{ #category : 'testing' }
GtLTraceNote >> isNote [
	^ true
]

{ #category : 'accessing' }
GtLTraceNote >> kindLabel [
	^ 'note'
]

{ #category : 'converting' }
GtLTraceNote >> restoreDetailFrom: aDictionary [
	text := aDictionary at: 'text' ifAbsent: [ '' ]
]

{ #category : 'accessing' }
GtLTraceNote >> text [
	^ text
]

{ #category : 'accessing' }
GtLTraceNote >> text: aString [
	text := aString
]
