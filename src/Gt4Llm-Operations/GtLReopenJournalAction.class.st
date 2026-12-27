"
I am the step that reopens the target's own journal: the undo of {{gtClass:GtLCloseJournalAction}}.

My check is satisfied while the journal is open.
"
Class {
	#name : 'GtLReopenJournalAction',
	#superclass : 'GtLAction',
	#category : 'Gt4Llm-Operations-Records',
	#package : 'Gt4Llm-Operations',
	#tag : 'Records'
}

{ #category : 'declaring' }
GtLReopenJournalAction class >> jsonType [
	^ 'journal.reopen'
]

{ #category : 'running' }
GtLReopenJournalAction >> checkIn: aStep [
	^ aStep target journal isClosed
		ifTrue: [ GtLCheck needed: 'the journal is closed' ]
		ifFalse: [ GtLCheck satisfied: 'the journal is open' ]
]

{ #category : 'accessing' }
GtLReopenJournalAction >> label [
	^ 'Reopen the journal'
]

{ #category : 'running' }
GtLReopenJournalAction >> performIn: aStep [
	aStep target journal reopen
]
