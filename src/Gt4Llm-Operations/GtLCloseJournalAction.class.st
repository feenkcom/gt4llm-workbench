"
I am the step that closes the target's own journal before its folder is moved.

Windows does not move a folder that has a file open, and no line may land in the old place. My undo is {{gtClass:GtLReopenJournalAction}}, so an operation that fails after me leaves a target whose operations can still be journaled. A plan with me journals in the parent journal ({{gtMethod:GtLPlan>>#journalsInParent}}), since the target's own is closed.
"
Class {
	#name : 'GtLCloseJournalAction',
	#superclass : 'GtLAction',
	#category : 'Gt4Llm-Operations-Records',
	#package : 'Gt4Llm-Operations',
	#tag : 'Records'
}

{ #category : 'declaring' }
GtLCloseJournalAction class >> jsonType [
	^ 'journal.close'
]

{ #category : 'running' }
GtLCloseJournalAction >> checkIn: aStep [
	| aJournal |
	aJournal := aStep target journal.
	^ (aJournal isClosed or: [ aJournal isTargetDeleted ])
		ifTrue: [ GtLCheck satisfied: 'the journal is closed already' ]
		ifFalse: [ GtLCheck needed: 'the journal is open' ]
]

{ #category : 'running' }
GtLCloseJournalAction >> compensationIn: aStep [
	^ GtLReopenJournalAction new
]

{ #category : 'accessing' }
GtLCloseJournalAction >> label [
	^ 'Close the journal'
]

{ #category : 'running' }
GtLCloseJournalAction >> performIn: aStep [
	aStep target journal close.
	aStep message: 'closed'
]
