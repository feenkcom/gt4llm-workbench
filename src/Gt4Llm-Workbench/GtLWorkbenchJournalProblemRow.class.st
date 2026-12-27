"
I am a problem of a journal as the Journal views show it: a line that could not be read or written.

I answer what {{gtClass:GtLWorkbenchJournalLineRow}} answers for a line, so the views list both in one table, and I open the journal ({{gtClass:GtLJournal}}), whose Problems view lists every problem.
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
