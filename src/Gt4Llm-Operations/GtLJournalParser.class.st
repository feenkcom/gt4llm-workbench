"
I am the reader of a journal: I turn the bytes of its files into lines, events and the operations read back, and nothing else; I hold no file and take no lock.

I am tolerant: bytes that are not UTF-8, a line that is not JSON, of another shape, of a newer format or of an unknown event, a repeated line, and an operation that cannot be read back are problems of the read, never errors, and the lines after them are kept. {{gtMethod:GtLJournalParser>>#readingOf:unreadable:}} answers one read, a {{gtClass:GtLJournalReading}}. The journal's client tells me the events of its lines of no operation ({{gtMethod:GtLJournalParser>>#otherEvents:}}) and how its kind of operation is read back ({{gtMethod:GtLJournalParser>>#operationReader:}}). The rotation groups operations through me ({{gtMethod:GtLJournalParser>>#operationsFrom:noting:}}), so it keeps exactly what a reader would read back.
"
Class {
	#name : 'GtLJournalParser',
	#superclass : 'Object',
	#instVars : [
		'otherEvents',
		'operationReader'
	],
	#category : 'Gt4Llm-Operations-Journal',
	#package : 'Gt4Llm-Operations',
	#tag : 'Journal'
}

{ #category : 'reading' }
GtLJournalParser >> decode: aLineBytes at: anIndex problems: theProblems [
	| aText aValue |
	aText := [ aLineBytes utf8Decoded ]
			on: Error
			do: [ :anError | 
				theProblems
					add: 'line ' , anIndex printString , ' is not valid UTF-8 (a torn line?)'.
				^ nil ].
	aValue := [ GtLCanonicalJson read: aText ]
			on: Error
			do: [ :anError | 
				theProblems add: 'line ' , anIndex printString , ' is not JSON (a torn line?)'.
				^ nil ].
	aValue isDictionary ifTrue: [ ^ aValue ].
	theProblems add: 'line ' , anIndex printString , ' is not a JSON object'.
	^ nil
]

{ #category : 'reading' }
GtLJournalParser >> decodedLinesOfBytes: theBytes [
	^ ((theBytes splitOn: 10) reject: [ :each | each isEmpty ])
		collect: [ :each | 
			each
				-> ([ GtLCanonicalJson read: each utf8Decoded ]
						on: Error
						do: [ :anError | anError return: nil ]) ]
]

{ #category : 'reading' }
GtLJournalParser >> eventOf: aDictionary noting: theProblems [
	^ [ GtLOperationEvent fromDictionary: aDictionary ]
		on: Error
		do: [ :anError | 
			theProblems
				add: 'a line of ' , (aDictionary at: 'operation') printString , ' is not an event: '
						, anError messageText.
			anError return: nil ]
]

{ #category : 'reading' }
GtLJournalParser >> eventsFrom: theLines noting: theProblems others: theOthers [
	^ theLines
		inject: OrderedCollection new
		into: [ :theEvents :each | 
			| aKind |
			aKind := self kindOfLine: each noting: theProblems.
			aKind = #other ifTrue: [ theOthers add: each ].
			aKind = #event
				ifTrue: [ (self eventOf: each noting: theProblems)
						ifNotNil: [ :anEvent | theEvents add: anEvent ] ].
			theEvents ]
]

{ #category : 'views' }
GtLJournalParser >> gtSummaryFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Summary';
		question: 'Which lines of no operation does this reader accept, and how does it read operations back?';
		priority: 5;
		items: [ {'Lines of no operation' -> self otherEvents asSortedCollection asArray.
				'Events of operations' -> GtLJournal knownEvents.
				'Line format' -> GtLJournal lineFormat.
				'Operations read back as'
					-> (operationReader
							ifNil: [ 'GtLOperation' ]
							ifNotNil: [ 'the client''s operations' ])} ];
		column: 'Property'
			text: [ :each | each key ]
			width: 160;
		column: 'Value' text: [ :each | GtLViewText of: each value ]
]

{ #category : 'reading' }
GtLJournalParser >> isEventShape: aDictionary [
	"An operation's line: its operation a string, seq an integer from 1, event and time strings, step null or an integer, data absent or an object. The time is parsed when the event is made (eventOf:noting:)."

	| anOperation aSeq aStep |
	anOperation := aDictionary at: 'operation' ifAbsent: [ nil ].
	(anOperation isString and: [ anOperation notEmpty ]) ifFalse: [ ^ false ].
	aSeq := aDictionary at: 'seq' ifAbsent: [ nil ].
	(aSeq isInteger and: [ aSeq >= 1 ]) ifFalse: [ ^ false ].
	(aDictionary at: 'event' ifAbsent: [ nil ]) isString ifFalse: [ ^ false ].
	(aDictionary at: 'time' ifAbsent: [ nil ]) isString ifFalse: [ ^ false ].
	aStep := aDictionary at: 'step' ifAbsent: [ nil ].
	(aStep isNil or: [ aStep isInteger ]) ifFalse: [ ^ false ].
	^ (aDictionary includesKey: 'data') not
		or: [ (aDictionary at: 'data') isDictionary ]
]

{ #category : 'reading' }
GtLJournalParser >> kindOfLine: aDictionary noting: theProblems [
	"#event, #other (a line of no operation, otherEvents) or nil for a problem: a line of a newer format (an integer version above my lineFormat's), of a version that is not an integer, of another shape (isEventShape:) or of an unknown event."

	| anOperation anEvent |
	(aDictionary at: GtLJournal lineFormat versionKey ifAbsent: [ nil ])
		ifNotNil: [ :aVersion | 
			aVersion isInteger
				ifFalse: [ theProblems
						add: 'a line whose version is not an integer (' , aVersion printString
								, ') is left out'.
					^ nil ].
			aVersion <= GtLJournal lineFormat version
				ifFalse: [ theProblems
						add: 'a line of a newer format (version ' , aVersion printString , ') is left out'.
					^ nil ] ].
	anOperation := aDictionary at: 'operation' ifAbsent: [ nil ].
	anEvent := aDictionary at: 'event' ifAbsent: [ nil ].
	anOperation
		ifNil: [ (anEvent isString and: [ self otherEvents includes: anEvent asSymbol ])
				ifFalse: [ theProblems
						add: 'a line without an operation has an unknown event ' , anEvent printString.
					^ nil ].
			((aDictionary includesKey: 'data')
				and: [ (aDictionary at: 'data') isDictionary not ])
				ifTrue: [ theProblems add: 'a ' , anEvent , ' line has data that is not an object'.
					^ nil ].
			^ #other ].
	(self isEventShape: aDictionary)
		ifFalse: [ theProblems add: 'a line of ' , anOperation printString , ' is not an event'.
			^ nil ].
	(GtLJournal knownEvents includes: anEvent asSymbol)
		ifFalse: [ theProblems
				add: 'an unknown event ' , anEvent printString , ' of ' , anOperation printString.
			^ nil ].
	^ #event
]

{ #category : 'reading' }
GtLJournalParser >> linesOf: theContents noting: theProblems [
	"The JSON objects of theContents, the bytes of the journal's files in their order (nil for a missing one), each line decoded on its own; a line read twice (a rotation interrupted after its copy) is read once."

	| theLines anIndex theSeen |
	theLines := OrderedCollection new.
	theSeen := Set new.
	anIndex := 0.
	theContents
		do: [ :theBytes | 
			theBytes
				ifNotNil: [ (theBytes splitOn: 10)
						do: [ :aLineBytes | 
							anIndex := anIndex + 1.
							(aLineBytes isEmpty or: [ theSeen includes: aLineBytes ])
								ifFalse: [ theSeen add: aLineBytes.
									(self
										decode: aLineBytes
										at: anIndex
										problems: theProblems) ifNotNil: [ :aValue | theLines add: aValue ] ] ] ] ].
	^ theLines
]

{ #category : 'accessing' }
GtLJournalParser >> operationReader: aBlock [
	"aBlock answers the operation read back from its events and id: a client reads its own kind of operation (the workbench's)."

	operationReader := aBlock
]

{ #category : 'reading' }
GtLJournalParser >> operationsFrom: theEvents noting: theProblems [
	"The operations of theEvents, grouped as a reader groups them (also by the rotation), without a journal: their state, pending undo and repairs come from these events only."

	| theGroups theLast theOrder theOperations |
	theGroups := Dictionary new.
	theLast := Dictionary new.
	theOrder := OrderedCollection new.
	theEvents
		do: [ :each | 
			| aKey aGroup |
			aKey := each operationId.
			(each sequence = 1
				and: [ (theGroups includesKey: aKey)
						and: [ (theGroups at: (theLast at: aKey ifAbsent: [ aKey ]))
								in: [ :theOld | theOld size = 1 and: [ theOld first name = #refused ] ] ] ])
				ifTrue: [ | aRefusedKey |
					"A refused plan may be submitted again under its id: the refusal is an attempt of its own, never a split."
					aRefusedKey := aKey , ' (refused)'.
					[ theGroups includesKey: aRefusedKey ]
						whileTrue: [ aRefusedKey := aRefusedKey , '+' ].
					theGroups
						at: aRefusedKey
						put: (theGroups removeKey: (theLast at: aKey ifAbsent: [ aKey ])).
					theOrder
						replaceAll: (theLast at: aKey ifAbsent: [ aKey ])
						with: aRefusedKey.
					theLast removeKey: aKey ifAbsent: [ nil ] ].
			(each sequence = 1 and: [ theGroups includesKey: aKey ])
				ifTrue: [ theProblems
						add: 'the id ' , aKey , ' was used again: its second operation is read apart'.
					[ theGroups includesKey: aKey ] whileTrue: [ aKey := aKey , '+' ].
					theLast at: each operationId put: aKey ].
			aKey := theLast at: each operationId ifAbsent: [ aKey ].
			aGroup := theGroups at: aKey ifAbsent: [ nil ].
			(aGroup notNil and: [ each sequence <= aGroup last sequence ])
				ifTrue: [ theProblems
						add: 'line ' , each sequence printString , ' of ' , aKey
								, ' is repeated or out of order: skipped' ]
				ifFalse: [ aGroup ifNil: [ theOrder add: aKey ].
					(theGroups at: aKey ifAbsentPut: [ OrderedCollection new ]) add: each ] ].
	theOperations := theOrder
			collect: [ :aKey | 
				| theEvents |
				theEvents := theGroups at: aKey.
				(theEvents anySatisfy: [ :e | e name = #started or: [ e name = #refused ] ])
					ifFalse: [ theProblems
							add: 'the operation ' , aKey , ' has events but no started line: its plan is unknown' ].
				(self
					readBack: theEvents
					id: aKey
					noting: theProblems)
					ifNotNil: [ :anOperation | 
						anOperation readProblem ifNotNil: [ :aProblem | theProblems add: aProblem ].
						anOperation ] ].
	^ theOperations reject: [ :each | each isNil ]
]

{ #category : 'accessing' }
GtLJournalParser >> otherEvents [
	"The events of my lines of no operation: the core's (class side) and the ones my client added."

	^ otherEvents ifNil: [ GtLJournal otherEvents ]
]

{ #category : 'accessing' }
GtLJournalParser >> otherEvents: theEventNames [
	"The events of the lines of no operation my client writes (a work session's state lines), besides the core's."

	otherEvents := (GtLJournal otherEvents , theEventNames asArray) asSet asArray
]

{ #category : 'reading' }
GtLJournalParser >> readBack: theEvents id: anId [
	^ operationReader
		ifNil: [ GtLOperation readBack: theEvents id: anId ]
		ifNotNil: [ operationReader value: theEvents value: anId ]
]

{ #category : 'reading' }
GtLJournalParser >> readBack: theEvents id: anId noting: theProblems [
	"An operation that cannot be read back from its events (a line whose data has values of another type) is a problem and is left out; a rotation keeps its lines (GtLJournalRotation>>#linesToCarryFrom:recent:). Its state, its steps' states and undo states and its pending undo are read here, so no later reader meets the error; a repair left out so is not one, and the operation it repairs reads its pending undo without it."

	^ [ (self readBack: theEvents id: anId)
		in: [ :anOperation | 
			anOperation state.
			anOperation stepRuns
				do: [ :each | 
					each eventState.
					each undoStates ].
			anOperation pendingUndo actions.
			anOperation ] ]
		on: Error
		do: [ :anError | 
			theProblems
				add: 'the operation ' , anId , ' cannot be read back: ' , anError messageText.
			anError return: nil ]
]

{ #category : 'reading' }
GtLJournalParser >> readingOf: theContents unreadable: theUnreadable [
	"One read of theContents: its lines, events, operations and problems belong to the answer (GtLJournalReading), so two reads at once never see each other's problems. theUnreadable are the files whose bytes could not be read; they are problems of the read too."

	| theProblems theLines theOthers theEvents theOperations |
	theProblems := OrderedCollection new.
	theLines := self linesOf: theContents noting: theProblems.
	theProblems addAll: theUnreadable.
	theOthers := OrderedCollection new.
	theEvents := self
			eventsFrom: theLines
			noting: theProblems
			others: theOthers.
	theOperations := self operationsFrom: theEvents noting: theProblems.
	^ GtLJournalReading new
		setLines: theLines
		events: theEvents
		operations: theOperations
		problems: theProblems
		unreadableFiles: theUnreadable
		otherLines: theOthers
]
