"
I am a problem of the workbench's own journal as its Journal view shows it, a line that could not be read or written, answering what GtLWorkbenchJournalLineRow answers for a line. I open the journal, whose Problems view lists every problem.
"
Class {
	#name : 'GtLWorkbenchJournalProblemRow',
	#superclass : 'Object',
	#instVars : [
		'journal',
		'text'
	],
	#category : 'Gt4Llm-Workbench-Status',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Status'
}

{ #category : 'instance creation' }
GtLWorkbenchJournalProblemRow class >> journal: aJournal text: aString [
	^ self new setJournal: aJournal text: aString
]

{ #category : 'accessing' }
GtLWorkbenchJournalProblemRow >> eventText [
	^ 'problem'
]

{ #category : 'accessing' }
GtLWorkbenchJournalProblemRow >> objectToOpen [
	^ journal
]

{ #category : 'accessing' }
GtLWorkbenchJournalProblemRow >> operationText [
	^ ''
]

{ #category : 'printing' }
GtLWorkbenchJournalProblemRow >> printOn: aStream [
	aStream
		nextPutAll: 'workbench journal problem: ';
		nextPutAll: text
]

{ #category : 'initialization' }
GtLWorkbenchJournalProblemRow >> setJournal: aJournal text: aString [
	journal := aJournal.
	text := aString
]

{ #category : 'accessing' }
GtLWorkbenchJournalProblemRow >> timeText [
	^ ''
]

{ #category : 'accessing' }
GtLWorkbenchJournalProblemRow >> whatText [
	^ text
]

{ #category : 'accessing' }
GtLWorkbenchJournalProblemRow >> workSessionName [
	^ 'workbench journal'
]
