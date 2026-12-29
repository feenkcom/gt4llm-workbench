"
I am the step that deletes a folder that a move to the trash put there.

My parameter trashed is its location in the trash, or the output trashed of the step that moved it ({{gtClass:GtLMoveToTrashAction}}). I mark the folder as deleting before its first entry goes ({{gtMethod:GtLFolderMarker>>#deleteFolder:on:}}), so a folder half deleted, after a failure or a cut, is never moved back ({{gtClass:GtLMoveBackFromTrashAction}}) and a Plan again finishes it. Links are removed as links. A folder that is gone is satisfied. A client's subclass may delete more with it (deleteTrashed:in:).
"
Class {
	#name : 'GtLDeleteFromTrashAction',
	#superclass : 'GtLAction',
	#category : 'Gt4Llm-Operations-Images-Installations',
	#package : 'Gt4Llm-Operations-Images',
	#tag : 'Installations'
}

{ #category : 'declaring' }
GtLDeleteFromTrashAction class >> hostIntent [
	"A delete through the host's one delete (GtLHost>>#deleteTree:) needs no capability of the host."

	^ nil
]

{ #category : 'declaring' }
GtLDeleteFromTrashAction class >> jsonType [
	^ 'installation.deleteFromTrash'
]

{ #category : 'declaring' }
GtLDeleteFromTrashAction class >> parameters [
	^ {GtLActionParameter named: #trashed kind: #location}
]

{ #category : 'instance creation' }
GtLDeleteFromTrashAction class >> trashed: aLocationOrOutputReference [
	^ self with: {#trashed -> aLocationOrOutputReference} asDictionary
]

{ #category : 'running' }
GtLDeleteFromTrashAction >> checkIn: aContext [
	| aTrashed |
	aTrashed := [ self trashedIn: aContext ]
			on: Error
			do: [ :anError | anError return: nil ].
	aTrashed
		ifNil: [ ^ GtLCheckResult needed: 'the trashed folder is not known yet' ].
	^ (aContext host exists: aTrashed)
		ifTrue: [ GtLCheckResult needed: aTrashed basename , ' is in the trash' ]
		ifFalse: [ GtLCheckResult satisfied: aTrashed basename , ' is gone from the trash' ]
]

{ #category : 'running' }
GtLDeleteFromTrashAction >> deleteTrashed: aFolder in: aContext [
	"Marked as deleting before its first entry goes, the mark last (GtLFolderMarker>>#deleteFolder:on:), so a started delete is never moved back and a Plan again finishes it. Answers the deletions made (GtLSafeDeletion)."

	^ (GtLFolderMarker deleting: self key operation: aContext operation id)
		deleteFolder: aFolder
		on: aContext host
]

{ #category : 'accessing' }
GtLDeleteFromTrashAction >> intent [
	^ 'deletes the folder from the trash, links as links'
]

{ #category : 'accessing' }
GtLDeleteFromTrashAction >> label [
	^ 'Delete the trashed folder'
]

{ #category : 'running' }
GtLDeleteFromTrashAction >> performIn: aContext [
	| theDeletions |
	theDeletions := self deleteTrashed: (self trashedIn: aContext) in: aContext.
	aContext
		message: (theDeletions inject: 0 into: [ :aSum :each | aSum + each count ]) printString
				, ' entries deleted, '
				, (theDeletions inject: 0 into: [ :aSum :each | aSum + each links ]) printString
				, ' links removed as links'
]

{ #category : 'running' }
GtLDeleteFromTrashAction >> trashedIn: aContext [
	"The trashed folder, as my step resolves it; my parameter, or the output of the move, is a location or its record."

	| aValue |
	aValue := self valueOf: #trashed in: aContext.
	^ aContext
		fileAt: (aValue isDictionary
				ifTrue: [ GtLLocation fromRecord: aValue ]
				ifFalse: [ aValue ])
]
