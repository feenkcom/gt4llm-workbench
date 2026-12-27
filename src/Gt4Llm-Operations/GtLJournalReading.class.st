"
I am one read of a journal: its lines, the events and operations read from them, and the problems of that read.

{{gtMethod:GtLJournal>>#read}} answers me. The problems belong to me and not to the journal, so two readers of one journal at once each see the problems of their own read. I also keep the files that could not be read ({{gtMethod:GtLJournalReading>>#unreadableFiles}}; a restore refuses until they read) and the lines of no operation ({{gtMethod:GtLJournalReading>>#otherLines}}).
"
Class {
	#name : 'GtLJournalReading',
	#superclass : 'Object',
	#instVars : [
		'lines',
		'events',
		'operations',
		'problems',
		'unreadableFiles',
		'otherLines'
	],
	#category : 'Gt4Llm-Operations-Journal',
	#package : 'Gt4Llm-Operations',
	#tag : 'Journal'
}

{ #category : 'accessing' }
GtLJournalReading >> events [
	^ events
]

{ #category : 'views' }
GtLJournalReading >> gtProblemsFor: aView [
	<gtView>
	^ aView list
		title: 'Problems';
		question: 'What did this read of the journal not understand?';
		priority: 10;
		items: [ problems asArray ]
]

{ #category : 'gt-extensions' }
GtLJournalReading >> gtSummaryFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Summary';
		priority: 5;
		question: 'What did this read of the journal find, and how much of it could it not read?';
		items: [ {'Lines' -> lines size.
				'Events' -> events size.
				'Operations' -> (operations collect: [ :each | each id , ' ' , each state ]).
				'Other lines' -> otherLines size.
				'Unreadable files' -> unreadableFiles.
				'Problems' -> problems size} ];
		column: 'Property' text: [ :each | each key ] width: 120;
		column: 'Value' text: [ :each | GtLOperation displayTextOf: each value ]
]

{ #category : 'accessing' }
GtLJournalReading >> lines [
	^ lines
]

{ #category : 'accessing' }
GtLJournalReading >> operations [
	^ operations
]

{ #category : 'accessing' }
GtLJournalReading >> otherLines [
	"Lines without an operation: leaseTaken, observed, baseline, crash."

	^ otherLines
]

{ #category : 'printing' }
GtLJournalReading >> printOn: aStream [
	aStream
		nextPutAll: 'Reading of ';
		print: lines size;
		nextPutAll: ' lines, ';
		print: problems size;
		nextPutAll: ' problems'
]

{ #category : 'accessing' }
GtLJournalReading >> problems [
	^ problems
]

{ #category : 'initialization' }
GtLJournalReading >> setLines: theLines events: theEvents operations: theOperations problems: theProblems unreadableFiles: theUnreadable otherLines: theOthers [
	lines := theLines asArray.
	events := theEvents asArray.
	operations := theOperations.
	problems := theProblems asArray.
	unreadableFiles := theUnreadable asArray.
	otherLines := theOthers asArray
]

{ #category : 'accessing' }
GtLJournalReading >> unreadableFiles [
	"The files this read could not read: a restore refuses until they read."

	^ unreadableFiles
]
