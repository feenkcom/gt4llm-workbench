"
I am signalled when a journal line cannot be written.

The reasons: the target was deleted, the journal is closed for a move, this image does not hold the lease ({{gtMethod:GtLJournalUnavailable>>#isLeaseRefusal}}), the folder is missing, or the file system refused. What follows depends on the line: a started line that fails refuses the operation, unless bytes may have reached the file ({{gtMethod:GtLJournalUnavailable>>#hasWritten}}), and then the operation is never rolled back; a step whose undo or start line fails does not perform; after any other line the operation goes on, flagged as having an incomplete journal ({{gtMethod:GtLOperation>>#isJournalComplete}}). A lease refusal stops every operation of this image.
"
Class {
	#name : 'GtLJournalUnavailable',
	#superclass : 'Error',
	#instVars : [
		'isLeaseRefusal',
		'hasWritten'
	],
	#category : 'Gt4Llm-Operations-Journal',
	#package : 'Gt4Llm-Operations',
	#tag : 'Journal'
}

{ #category : 'accessing' }
GtLJournalUnavailable >> beLeaseRefusal [
	isLeaseRefusal := true
]

{ #category : 'accessing' }
GtLJournalUnavailable >> beWritten [
	hasWritten := true
]

{ #category : 'accessing' }
GtLJournalUnavailable >> hasWritten [
	"Whether bytes of the line may have reached the file before the failure: then a started line is never rolled back."

	^ hasWritten = true
]

{ #category : 'accessing' }
GtLJournalUnavailable >> isLeaseRefusal [
	"The write policy (the lease) refused: another image holds the lease, so this image stops what it runs."

	^ isLeaseRefusal = true
]
