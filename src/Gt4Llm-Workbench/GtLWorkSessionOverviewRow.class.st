"
I am one row about a work session: a label, a text, and the object a click opens. The object is computed on the click, so it is the current one. The Overview view and the header's details expander show the same kind of rows, so ""row → object"" is built in one place for each.
"
Class {
	#name : 'GtLWorkSessionOverviewRow',
	#superclass : 'Object',
	#instVars : [
		'label',
		'text',
		'objectBlock'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'instance creation' }
GtLWorkSessionOverviewRow class >> label: aString text: anObject object: aBlock [
	^ self new
		setLabel: aString
		text: anObject
		object: aBlock
]

{ #category : 'accessing' }
GtLWorkSessionOverviewRow >> displayText [
	"What the row shows: a dash for nothing, never a blank value."

	^ (text ifNil: [ '' ]) gtDisplayString ifEmpty: [ '—' ]
]

{ #category : 'accessing' }
GtLWorkSessionOverviewRow >> label [
	^ label
]

{ #category : 'accessing' }
GtLWorkSessionOverviewRow >> object [
	^ objectBlock value
]

{ #category : 'printing' }
GtLWorkSessionOverviewRow >> printOn: aStream [
	aStream
		nextPutAll: label;
		nextPutAll: ': ';
		nextPutAll: (text ifNil: [ '' ]) gtDisplayString
]

{ #category : 'initialization' }
GtLWorkSessionOverviewRow >> setLabel: aString text: anObject object: aBlock [
	label := aString.
	text := anObject.
	objectBlock := aBlock
]

{ #category : 'accessing' }
GtLWorkSessionOverviewRow >> text [
	"What the row shows; nil shows nothing."

	^ text
]
