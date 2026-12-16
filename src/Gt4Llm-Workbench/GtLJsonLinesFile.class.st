"
I am a file of JSON lines (journal.jsonl), one JSON object per line, as the journal of the workbench and the journal of each work session keep them. I append lines so that a torn last line, left by a writer that was killed, stays a line of its own, and I read the lines that parse, each other line being a problem.
"
Class {
	#name : 'GtLJsonLinesFile',
	#superclass : 'Object',
	#instVars : [
		'file'
	],
	#classVars : [
		'AppendMutex'
	],
	#category : 'Gt4Llm-Workbench-Status',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Status'
}

{ #category : 'private' }
GtLJsonLinesFile class >> appendMutex [
	"One mutex for all the files of this image, not one per file: appends are short, and two that interleave would tear each other's line. The class initialize makes it, so that two first appends cannot make two; code applied as changes, which runs no class initialize, makes it at the first append."

	^ AppendMutex ifNil: [ AppendMutex := Mutex new ]
]

{ #category : 'class initialization' }
GtLJsonLinesFile class >> initialize [
	AppendMutex := Mutex new
]

{ #category : 'instance creation' }
GtLJsonLinesFile class >> on: aFileReference [
	^ self new setFile: aFileReference
]

{ #category : 'writing' }
GtLJsonLinesFile >> appendAll: theDictionaries [
	"Every line is encoded before anything is written, so a value that cannot be encoded writes nothing. A torn last line stays a problem line of its own: the next line starts after a line feed."

	| aText |
	aText := String
			streamContents: [ :aStream | 
				theDictionaries
					do: [ :each | 
						(NeoJSONWriter on: aStream) nextPut: each.
						aStream lf ] ].
	self class appendMutex
		critical: [ | isTorn |
			isTorn := self endsWithATornLine.
			file
				writeStreamDo: [ :aStream | 
					aStream setToEnd.
					isTorn ifTrue: [ aStream lf ].
					aStream nextPutAll: aText ] ]
]

{ #category : 'private' }
GtLJsonLinesFile >> endsWithATornLine [
	(file exists and: [ file size > 0 ]) ifFalse: [ ^ false ].
	^ file
		binaryReadStreamDo: [ :aStream | 
			aStream position: file size - 1.
			aStream next ~= 10 ]
]

{ #category : 'accessing' }
GtLJsonLinesFile >> file [
	^ file
]

{ #category : 'reading' }
GtLJsonLinesFile >> linesDo: aBlock problems: theProblems [
	"Each line that parses as a JSON object, with its place (file:line), to aBlock; a line that does not, such as a torn last line, or that is another JSON value, is a problem added to theProblems."

	file exists ifFalse: [ ^ self ].
	file contents lines
		withIndexDo: [ :aLine :anIndex | 
			aLine trimBoth
				ifNotEmpty: [ | aPlace aValue isParsed |
					aPlace := file basename , ':' , anIndex printString.
					isParsed := true.
					aValue := [ NeoJSONReader fromString: aLine ]
							on: Error
							do: [ :anError | 
								isParsed := false.
								nil ].
					aValue isDictionary
						ifTrue: [ aBlock value: aValue value: aPlace ]
						ifFalse: [ theProblems
								add: aPlace
										, (isParsed ifTrue: [ ' is not a JSON object: ' ] ifFalse: [ ' does not parse: ' ])
										, (aLine truncateTo: 80) ] ] ]
]

{ #category : 'printing' }
GtLJsonLinesFile >> printOn: aStream [
	aStream
		nextPutAll: 'JSON lines ';
		print: file fullName
]

{ #category : 'initialization' }
GtLJsonLinesFile >> setFile: aFileReference [
	file := aFileReference
]
