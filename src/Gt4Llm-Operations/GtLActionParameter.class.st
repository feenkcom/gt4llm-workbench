"
I am one declared parameter of an action type: a name, a kind and an optional default.

An action class declares its parameters once ({{gtMethod:GtLAction class>>#parameters}}), and from them every action gets its record, its reading back, equality and its Record view. The kinds are string, integer, boolean, json and location; only a location is converted ({{gtClass:GtLLocation}}), the others keep their JSON value. The value of any parameter may instead name the output of an earlier step ({{gtClass:GtLOutputReference}}). {{gtMethod:GtLActionParameter>>#write:}} refuses a value that is not JSON; a missing key reads my default ({{gtMethod:GtLActionParameter>>#default:}}).
"
Class {
	#name : 'GtLActionParameter',
	#superclass : 'Object',
	#instVars : [
		'name',
		'kind',
		'defaultValue'
	],
	#category : 'Gt4Llm-Operations-Records',
	#package : 'Gt4Llm-Operations',
	#tag : 'Records'
}

{ #category : 'instance creation' }
GtLActionParameter class >> named: aName kind: aKind [
	^ self new setName: aName kind: aKind
]

{ #category : 'accessing' }
GtLActionParameter >> default: aValue [
	defaultValue := aValue
]

{ #category : 'accessing' }
GtLActionParameter >> defaultValue [
	^ defaultValue
]

{ #category : 'accessing' }
GtLActionParameter >> kind [
	^ kind
]

{ #category : 'accessing' }
GtLActionParameter >> name [
	^ name
]

{ #category : 'reading' }
GtLActionParameter >> read: aJsonValue [
	(aJsonValue isDictionary and: [ aJsonValue includesKey: 'output' ])
		ifTrue: [ ^ GtLOutputReference fromRecord: aJsonValue ].
	kind = #location ifTrue: [ ^ GtLLocation fromRecord: aJsonValue ].
	^ aJsonValue
]

{ #category : 'initialization' }
GtLActionParameter >> setName: aName kind: aKind [
	name := aName asString.
	kind := aKind
]

{ #category : 'writing' }
GtLActionParameter >> write: aValue [
	(aValue isKindOf: GtLOutputReference) ifTrue: [ ^ aValue asRecord ].
	kind = #location ifTrue: [ ^ aValue asRecord ].
	(GtLCanonicalJson isJson: aValue)
		ifFalse: [ ^ self error: 'the parameter ' , name , ' is not JSON: ' , aValue printString ].
	^ aValue
]
