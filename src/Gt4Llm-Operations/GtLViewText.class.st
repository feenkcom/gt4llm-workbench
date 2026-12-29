"
I make the one-line text a view of the operations shows for a value, on my class side ({{gtMethod:GtLViewText class>>#of:}}): nothing for nil, yes or no, a time to the second, a duration in words, a list joined by commas, a dictionary as its key: value pairs that have a value, nested JSON as JSON.

An object with a text of its own answers it from `gtlViewText` (times and durations do); any other object answers nil there and gets its print string.
"
Class {
	#name : 'GtLViewText',
	#superclass : 'Object',
	#category : 'Gt4Llm-Operations-Views',
	#package : 'Gt4Llm-Operations',
	#tag : 'Views'
}

{ #category : 'printing' }
GtLViewText class >> of: aValue [
	aValue ifNil: [ ^ '' ].
	aValue isString ifTrue: [ ^ aValue asString ].
	aValue == true ifTrue: [ ^ 'yes' ].
	aValue == false ifTrue: [ ^ 'no' ].
	aValue isNumber ifTrue: [ ^ aValue printString ].
	aValue gtlViewText ifNotNil: [ :aText | ^ aText ].
	aValue isDictionary
		ifTrue: [ ^ '; '
				join: ((aValue associations reject: [ :each | each value isNil ])
						collect: [ :each | 
							each key asString , ': '
								, ((each value isCollection
										and: [ each value isString not and: [ GtLCanonicalJson isJson: each value ] ])
										ifTrue: [ GtLCanonicalJson lineOf: each value ]
										ifFalse: [ self of: each value ]) ]) ].
	aValue isCollection
		ifTrue: [ ^ ', ' join: (aValue asArray collect: [ :each | self of: each ]) ].
	^ aValue printString
]
