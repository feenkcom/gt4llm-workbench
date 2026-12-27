"
I am a progress message of a step: what the step was doing at that time.

I keep only the text; my time says when. {{gtMethod:GtLStepRecord>>#note:}} adds me, but not again when the last note says the same.
"
Class {
	#name : 'GtLTraceNote',
	#superclass : 'GtLTraceEntry',
	#instVars : [
		'text'
	],
	#category : 'Gt4Llm-Host-Trace',
	#package : 'Gt4Llm-Host',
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
