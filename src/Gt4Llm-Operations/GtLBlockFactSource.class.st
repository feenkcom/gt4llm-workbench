"
I am a fact source of named blocks or values, for examples and small targets.

{{gtMethod:GtLBlockFactSource>>#at:put:}} names a fact; a block is evaluated each time the fact is gathered. I count how often each fact was gathered ({{gtMethod:GtLBlockFactSource>>#readCounts}}), so an example can show that facts are lazy and memoised.
"
Class {
	#name : 'GtLBlockFactSource',
	#superclass : 'GtLFactSource',
	#instVars : [
		'blocks',
		'readCounts'
	],
	#category : 'Gt4Llm-Operations-Plans',
	#package : 'Gt4Llm-Operations',
	#tag : 'Plans'
}

{ #category : 'accessing' }
GtLBlockFactSource >> at: aKey put: aBlockOrValue [
	self blocks at: aKey put: aBlockOrValue
]

{ #category : 'accessing' }
GtLBlockFactSource >> blocks [
	^ blocks ifNil: [ blocks := Dictionary new ]
]

{ #category : 'reading' }
GtLBlockFactSource >> factAt: aKey ifAbsent: aBlock [
	| aValue |
	aValue := self blocks at: aKey ifAbsent: [ ^ aBlock value ].
	self readCounts at: aKey put: (self readCounts at: aKey ifAbsent: [ 0 ]) + 1.
	^ aValue value
]

{ #category : 'accessing' }
GtLBlockFactSource >> readCounts [
	^ readCounts ifNil: [ readCounts := Dictionary new ]
]
