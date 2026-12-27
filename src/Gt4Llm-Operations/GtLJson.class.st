"
I write and read the operation core's JSON.

{{gtMethod:GtLJson class>>#write:}} writes canonical JSON (sorted keys, symbols as strings), so equal records give equal lines and equal digests ({{gtMethod:GtLJson class>>#digestOf:}}, which confirms a plan). {{gtMethod:GtLJson class>>#isJson:}} tells whether a value is JSON at all, so a step output that is not fails its step instead of losing its journal line, and {{gtMethod:GtLJson class>>#literalOf:}} gives a fact's value as a basis keeps it.
"
Class {
	#name : 'GtLJson',
	#superclass : 'Object',
	#category : 'Gt4Llm-Operations-Records',
	#package : 'Gt4Llm-Operations',
	#tag : 'Records'
}

{ #category : 'converting' }
GtLJson class >> canonical: anObject [
	anObject isDictionary
		ifTrue: [ | aResult |
			aResult := OrderedDictionary new.
			(anObject keys collect: [ :each | each asString ]) asSortedCollection
				do: [ :aKey | 
					aResult
						at: aKey
						put: (self canonical: (anObject at: aKey ifAbsent: [ anObject at: aKey asSymbol ])) ].
			^ aResult ].
	anObject isSymbol ifTrue: [ ^ anObject asString ].
	anObject isString ifTrue: [ ^ anObject ].
	(anObject isCollection) ifTrue: [ ^ (anObject collect: [ :each | self canonical: each ]) asArray ].
	^ anObject
]

{ #category : 'converting' }
GtLJson class >> digestOf: anObject [
	^ ((SHA256 hashMessage: (self write: anObject) utf8Encoded) hex) first: 16
]

{ #category : 'testing' }
GtLJson class >> isJson: anObject [
	anObject isNil ifTrue: [ ^ true ].
	(anObject isString or: [ anObject isNumber or: [ anObject == true or: [ anObject == false ] ] ])
		ifTrue: [ ^ anObject isNumber not or: [ anObject isInteger or: [ anObject isFloat ] ] ].
	anObject isDictionary
		ifTrue: [ ^ anObject associations
				allSatisfy: [ :each | each key isString and: [ self isJson: each value ] ] ].
	(anObject isArray or: [ anObject isKindOf: OrderedCollection ])
		ifTrue: [ ^ anObject allSatisfy: [ :each | self isJson: each ] ].
	^ false
]

{ #category : 'converting' }
GtLJson class >> literalOf: anObject [
	"A fact's value as it goes into a basis: JSON as it is, anything else by its print string."

	(self isJson: anObject) ifTrue: [ ^ self canonical: anObject ].
	^ anObject printString
]

{ #category : 'reading' }
GtLJson class >> read: aString [
	^ STONJSON fromString: aString
]

{ #category : 'writing' }
GtLJson class >> write: anObject [
	^ STONJSON toString: (self canonical: anObject)
]
