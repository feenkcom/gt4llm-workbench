"
I am the writer of TOML, the format of Codex's config.toml, from nested dictionaries.

In each table the keys with plain values come first (strings with their escapes, booleans, numbers, arrays), then its tables under their headers; a table without plain values gets no header of its own. Keys are bare when TOML allows it, else quoted. {{gtMethod:GtLTomlWriter class>>#toml:}} writes a document, such as the agent folder's .codex/config.toml; {{gtMethod:GtLTomlWriter class>>#inline:}} writes an inline table, the value of one -c override on Codex's command line; {{gtMethod:GtLTomlWriter class>>#quoted:}} writes one string. I write only what the workbench needs (no dates) and read nothing.
"
Class {
	#name : 'GtLTomlWriter',
	#superclass : 'Object',
	#instVars : [
		'stream'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'converting' }
GtLTomlWriter class >> escapes [
	^ Dictionary new
		at: $\ put: '\\';
		at: $" put: '\"';
		at: Character backspace put: '\b';
		at: Character tab put: '\t';
		at: Character lf put: '\n';
		at: Character newPage put: '\f';
		at: Character cr put: '\r';
		yourself
]

{ #category : 'writing' }
GtLTomlWriter class >> inline: aDictionary [
	"An inline table {key=value, …}, nested tables inline too: one value of a -c override."

	^ String
		streamContents: [ :aStream | 
			| aWriter |
			aWriter := self new.
			aStream nextPut: ${.
			aDictionary associations
				do: [ :each | 
					aStream
						nextPutAll: (aWriter keyText: each key);
						nextPut: $=.
					each value isDictionary
						ifTrue: [ aStream nextPutAll: (self inline: each value) ]
						ifFalse: [ aStream nextPutAll: (aWriter valueText: each value) ] ]
				separatedBy: [ aStream nextPutAll: ', ' ].
			aStream nextPut: $} ]
]

{ #category : 'converting' }
GtLTomlWriter class >> quoted: aString [
	"A basic string: backslash, quote and the control characters escaped."

	^ String
		streamContents: [ :aStream | 
			aStream nextPut: $".
			aString
				do: [ :each | 
					(self escapes at: each ifAbsent: [ nil ])
						ifNotNil: [ :anEscape | aStream nextPutAll: anEscape ]
						ifNil: [ each asInteger < 32 | (each asInteger = 127)
								ifTrue: [ aStream
										nextPutAll: '\u';
										nextPutAll: ((each asInteger printStringBase: 16) asUppercase padLeftTo: 4 with: $0) ]
								ifFalse: [ aStream nextPut: each ] ] ].
			aStream nextPut: $" ]
]

{ #category : 'converting' }
GtLTomlWriter class >> toml: aDictionary [
	^ (self new
		write: aDictionary;
		contents) withUnixLineEndings
]

{ #category : 'accessing' }
GtLTomlWriter >> contents [
	^ stream contents
]

{ #category : 'initialization' }
GtLTomlWriter >> initialize [
	super initialize.
	stream := WriteStream on: String new
]

{ #category : 'private' }
GtLTomlWriter >> keyText: aKey [
	"A bare key when TOML allows it, else a quoted one."

	^ (aKey notEmpty
		and: [ aKey
				allSatisfy: [ :each | (each isAlphaNumeric and: [ each asInteger < 128 ]) or: [ '-_' includes: each ] ] ])
		ifTrue: [ aKey ]
		ifFalse: [ self class quoted: aKey ]
]

{ #category : 'writing' }
GtLTomlWriter >> valueText: aValue [
	| aWriter |
	aWriter := self class new.
	aWriter writeValue: aValue.
	^ aWriter contents
]

{ #category : 'writing' }
GtLTomlWriter >> write: aDictionary [
	"A table: its keys with plain values first, then its tables under their headers; a table that holds only tables gets no header of its own."

	self write: aDictionary at: #()
]

{ #category : 'writing' }
GtLTomlWriter >> write: aDictionary at: theKeys [
	| thePlain theTables |
	thePlain := aDictionary associations
			reject: [ :each | each value isDictionary ].
	theTables := aDictionary associations
			select: [ :each | each value isDictionary ].
	(theKeys notEmpty and: [ thePlain notEmpty ])
		ifTrue: [ stream position > 0 ifTrue: [ stream lf ].
			stream
				nextPut: $[;
				nextPutAll: ('.' join: (theKeys collect: [ :each | self keyText: each ]));
				nextPut: $];
				lf ].
	thePlain
		do: [ :each | 
			stream
				nextPutAll: (self keyText: each key);
				nextPutAll: ' = '.
			self writeValue: each value.
			stream lf ].
	theTables do: [ :each | self write: each value at: theKeys , {each key} ]
]

{ #category : 'writing' }
GtLTomlWriter >> writeValue: aValue [
	(aValue == true or: [ aValue == false ]) ifTrue: [ ^ stream print: aValue ].
	aValue isString ifTrue: [ ^ stream nextPutAll: (self class quoted: aValue) ].
	aValue isNumber ifTrue: [ ^ stream print: aValue ].
	aValue isCollection
		ifTrue: [ stream nextPut: $[.
			aValue
				do: [ :each | self writeValue: each ]
				separatedBy: [ stream nextPutAll: ', ' ].
			^ stream nextPut: $] ].
	self error: 'no TOML value for ' , aValue printString
]
