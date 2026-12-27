"
I am one row of an Overview view: a label, a text and the object a click on the row opens.

The object is made only on the click, from a block, so the row opens the current object and a view of many rows stays cheap. My users: the Overview views of a work session ({{gtMethod:GtLWorkSession>>#gtOverviewFor:}}) and of a conversation to continue ({{gtClass:GtLConversationToContinue}}), the details of a work session's header ({{gtClass:GtLWorkSessionDetailsExpander}}) and the Context view of an agent's context usage ({{gtClass:GtLContextUsage}}). A row without a text shows a dash.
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
