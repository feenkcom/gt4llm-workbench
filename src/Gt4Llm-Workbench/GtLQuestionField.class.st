"
I am one field of a question of the agent ({{gtClass:GtLPendingQuestion}}).

I hold its key, title and description, the type the form's schema gives it (string, number, integer, boolean or array) and its choices as value -> title.

A field without choices is answered with text. A field with choices takes one of them, or several when its type is array. The Requests page shows me as a text input or as my choices, and the answer keeps what was given under my key ({{gtClass:GtLQuestionAnswer}}).
"
Class {
	#name : 'GtLQuestionField',
	#superclass : 'Object',
	#instVars : [
		'key',
		'title',
		'description',
		'type',
		'options'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'instance creation' }
GtLQuestionField class >> fromDictionary: aDictionary [
	^ self new
		setKey: (aDictionary at: 'key')
		title: (aDictionary at: 'title' ifAbsent: [ aDictionary at: 'key' ])
		description: (aDictionary at: 'description' ifAbsent: [ '' ])
		type: (aDictionary at: 'type' ifAbsent: [ 'string' ])
		options: ((aDictionary at: 'options' ifAbsent: [ #() ])
				collect: [ :each | (each at: 'value') -> (each at: 'title') ]) asArray
]

{ #category : 'accessing' }
GtLQuestionField >> description [
	^ description
]

{ #category : 'testing' }
GtLQuestionField >> hasOptions [
	^ options notEmpty
]

{ #category : 'testing' }
GtLQuestionField >> isMultiple [
	^ type = 'array'
]

{ #category : 'accessing' }
GtLQuestionField >> key [
	^ key
]

{ #category : 'accessing' }
GtLQuestionField >> options [
	"value -> title; empty for a field answered with text."

	^ options
]

{ #category : 'printing' }
GtLQuestionField >> printOn: aStream [
	aStream nextPutAll: title
]

{ #category : 'initialization' }
GtLQuestionField >> setKey: aKey title: aTitle description: aDescription type: aType options: theOptions [
	key := aKey.
	title := aTitle.
	description := aDescription.
	type := aType.
	options := theOptions
]

{ #category : 'accessing' }
GtLQuestionField >> title [
	^ title
]

{ #category : 'accessing' }
GtLQuestionField >> type [
	"As the form's schema names it: string, number, integer, boolean or array."

	^ type
]
