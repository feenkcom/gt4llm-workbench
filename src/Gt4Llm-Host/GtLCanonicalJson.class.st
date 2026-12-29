"
I am the workbench's JSON: the one place where values become JSON text and JSON text becomes values, with NeoJSON.

Canonical means that equal values give equal text: keys sorted, symbols written as strings, every collection as a list, fixed indentation; a float that is not finite has no JSON and is refused. That makes three things work: a digest of a value ({{gtMethod:GtLCanonicalJson class>>#digestOf:}}, which confirms a plan) is the same in every image and on every read back; a journal line ({{gtMethod:GtLCanonicalJson class>>#lineOf:}}) is the same whoever wrote it; and a file the workbench writes again ({{gtMethod:GtLCanonicalJson class>>#textOf:}}, {{gtMethod:GtLCanonicalJson class>>#write:toFile:}}) differs from its last version only in what changed.

A file of another program (Claude Code's settings and trust files) keeps its own order: {{gtMethod:GtLCanonicalJson class>>#read:}} keeps the order of the text and {{gtMethod:GtLCanonicalJson class>>#writeInGivenOrder:toFile:}} writes it in that order, so a write changes only the keys the workbench changed.

{{gtMethod:GtLCanonicalJson class>>#isJson:}} tells whether a value is JSON at all, so a step output that is not fails its step instead of losing its journal line; {{gtMethod:GtLCanonicalJson class>>#literalOf:}} gives a fact's value as it goes into a plan's basis: JSON as it is, anything else as its print string.
"
Class {
	#name : 'GtLCanonicalJson',
	#superclass : 'Object',
	#category : 'Gt4Llm-Host-Formats',
	#package : 'Gt4Llm-Host',
	#tag : 'Formats'
}

{ #category : 'converting' }
GtLCanonicalJson class >> canonical: anObject [
	"The value as it is written: dictionaries with their keys as sorted strings, symbols as strings, every other collection as a list. A float that is not finite has no JSON and is refused."

	anObject isDictionary
		ifTrue: [ | aResult |
			aResult := OrderedDictionary new.
			(anObject keys collect: [ :each | each asString ]) asSortedCollection
				do: [ :aKey | 
					aResult
						at: aKey
						put: (self canonical: (anObject at: aKey ifAbsent: [ anObject at: aKey asSymbol ])) ].
			^ aResult ].
	anObject isString ifTrue: [ ^ anObject asString ].
	anObject isCollection
		ifTrue: [ ^ (anObject collect: [ :each | self canonical: each ]) asArray ].
	(anObject isFloat and: [ anObject isFinite not ])
		ifTrue: [ ^ self error: anObject printString , ' has no JSON' ].
	^ anObject
]

{ #category : 'digests' }
GtLCanonicalJson class >> digestOf: anObject [
	"The digest of the value's line: equal values have equal digests."

	^ self digestOfText: (self lineOf: anObject)
]

{ #category : 'digests' }
GtLCanonicalJson class >> digestOfText: aString [
	"The first 16 hex digits of the sha256 of the text in UTF-8: the digest of a file's contents, or of a line."

	^ (SHA256 hashMessage: aString utf8Encoded) hex first: 16
]

{ #category : 'testing' }
GtLCanonicalJson class >> isJson: anObject [
	anObject isNil ifTrue: [ ^ true ].
	(anObject isString or: [ anObject == true or: [ anObject == false ] ])
		ifTrue: [ ^ true ].
	anObject isNumber
		ifTrue: [ ^ anObject isInteger or: [ anObject isFloat and: [ anObject isFinite ] ] ].
	anObject isDictionary
		ifTrue: [ ^ anObject associations
				allSatisfy: [ :each | each key isString and: [ self isJson: each value ] ] ].
	(anObject isArray or: [ anObject isKindOf: OrderedCollection ])
		ifTrue: [ ^ anObject allSatisfy: [ :each | self isJson: each ] ].
	^ false
]

{ #category : 'writing' }
GtLCanonicalJson class >> lineOf: anObject [
	"The canonical text on one line: a journal line, the text of a digest, a value in a message."

	^ NeoJSONWriter toString: (self canonical: anObject)
]

{ #category : 'converting' }
GtLCanonicalJson class >> literalOf: anObject [
	"A fact's value as it goes into a basis: JSON as it is, anything else by its print string."

	(self isJson: anObject) ifTrue: [ ^ self canonical: anObject ].
	^ anObject printString
]

{ #category : 'private' }
GtLCanonicalJson class >> prettyTextOf: anObject [
	^ String
		streamContents: [ :aStream | 
			(NeoJSONWriter on: aStream)
				prettyPrint: true;
				nextPut: anObject ]
]

{ #category : 'reading' }
GtLCanonicalJson class >> read: aString [
	"The value of a JSON text, its objects as dictionaries in the order of the text. Text after the value is an error."

	| aReader aValue |
	aReader := (NeoJSONReader on: aString readStream)
			mapClass: OrderedDictionary;
			yourself.
	aValue := aReader next.
	aReader failIfNotAtEnd.
	^ aValue
]

{ #category : 'reading' }
GtLCanonicalJson class >> readFile: aFile [
	^ self read: (aFile readStreamDo: [ :aStream | aStream upToEnd ])
]

{ #category : 'writing' }
GtLCanonicalJson class >> textInGivenOrderOf: anObject [
	"The text of a file of another program, in the order of its keys as given."

	^ self prettyTextOf: anObject
]

{ #category : 'writing' }
GtLCanonicalJson class >> textOf: anObject [
	"The canonical text of a file: one key or element per line, indented by tabs."

	^ self prettyTextOf: (self canonical: anObject)
]

{ #category : 'writing' }
GtLCanonicalJson class >> write: anObject toFile: aFile [
	"Atomically (GtLAtomicFile), as textOf: writes it. Answers aFile."

	^ (GtLAtomicFile on: aFile) write: (self textOf: anObject)
]

{ #category : 'writing' }
GtLCanonicalJson class >> writeInGivenOrder: anObject toFile: aFile [
	"For a file of another program: atomically, with its keys in the order given (as read), so a write changes only what the workbench changed. Answers aFile."

	^ (GtLAtomicFile on: aFile) write: (self textInGivenOrderOf: anObject)
]
