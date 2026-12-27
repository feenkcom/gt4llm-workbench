"
I am one declared parameter of an action type: a name, a kind and an optional default.

The kinds are string, integer, boolean, location (a {{gtClass:GtLLocation}}), json, and a value that may also be an earlier step's output ({{gtClass:GtLOutputReference}}). An action class declares its parameters once ({{gtMethod:GtLAction class>>#parameters}}), and from them every action gets its record, its reading back, equality and its Record view. {{gtMethod:GtLParameter>>#write:}} refuses a value that is not JSON; a missing key reads my default ({{gtMethod:GtLParameter>>#default:}}).
"
Class {
	#name : 'GtLParameter',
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
GtLParameter class >> named: aName kind: aKind [
	^ self new setName: aName kind: aKind
]

{ #category : 'accessing' }
GtLParameter >> default: aValue [
	defaultValue := aValue
]

{ #category : 'accessing' }
GtLParameter >> defaultValue [
	^ defaultValue
]

{ #category : 'accessing' }
GtLParameter >> kind [
	^ kind
]

{ #category : 'accessing' }
GtLParameter >> name [
	^ name
]

{ #category : 'reading' }
GtLParameter >> read: aJsonValue [
	(aJsonValue isDictionary and: [ aJsonValue includesKey: 'output' ])
		ifTrue: [ ^ GtLOutputReference fromRecord: aJsonValue ].
	kind = #location ifTrue: [ ^ GtLLocation fromRecord: aJsonValue ].
	^ aJsonValue
]

{ #category : 'initialization' }
GtLParameter >> setName: aName kind: aKind [
	name := aName asString.
	kind := aKind
]

{ #category : 'writing' }
GtLParameter >> write: aValue [
	(aValue isKindOf: GtLOutputReference) ifTrue: [ ^ aValue asRecord ].
	kind = #location ifTrue: [ ^ aValue asRecord ].
	(GtLJson isJson: aValue)
		ifFalse: [ ^ self error: 'the parameter ' , name , ' is not JSON: ' , aValue printString ].
	^ aValue
]
