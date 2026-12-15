"
I am one field of a question of the agent: its key, its title and description, its type as the form's schema names it, and its choices (value -> title), empty for a field answered with text. A field of type array takes several of my choices.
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
