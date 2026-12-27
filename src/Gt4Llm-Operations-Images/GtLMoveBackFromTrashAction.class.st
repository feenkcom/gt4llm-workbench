"
I am the undo of a move to the trash: I move the folder back to where it was.

The move is one rename, never a copy, as the move to the trash was ({{gtClass:GtLMoveToTrashAction}}). A folder in its place is never moved over. A trashed folder that is gone while the folder is not back (the trash was swept), or whose delete from the trash started ({{gtClass:GtLDeleteFromTrashAction}}: its marker says deleting), can never be moved back: my check is impossible, so an Undo is refused with that reason and only a Plan again finishes the delete.
"
Class {
	#name : 'GtLMoveBackFromTrashAction',
	#superclass : 'GtLAction',
	#category : 'Gt4Llm-Operations-Images-Installations',
	#package : 'Gt4Llm-Operations-Images',
	#tag : 'Installations'
}

{ #category : 'instance creation' }
GtLMoveBackFromTrashAction class >> folder: aLocation trashed: anotherLocation [
	^ self with: {#folder -> aLocation. #trashed -> anotherLocation} asDictionary
]

{ #category : 'declaring' }
GtLMoveBackFromTrashAction class >> hostIntent [
	"A move inside one file system of the image needs no capability of the host."

	^ nil
]

{ #category : 'declaring' }
GtLMoveBackFromTrashAction class >> jsonType [
	^ 'installation.moveBackFromTrash'
]

{ #category : 'declaring' }
GtLMoveBackFromTrashAction class >> parameters [
	^ {GtLParameter named: #folder kind: #location.
		GtLParameter named: #trashed kind: #location}
]

{ #category : 'running' }
GtLMoveBackFromTrashAction >> checkIn: aStep [
	(self neverPossibleReasonIn: aStep)
		ifNotNil: [ :aReason | ^ GtLCheck impossible: aReason ].
	(aStep host exists: (aStep fileAt: (self at: #trashed)))
		ifFalse: [ ^ GtLCheck satisfied: (self at: #folder) printString , ' is back in place' ].
	(aStep host exists: (aStep fileAt: (self at: #folder)))
		ifTrue: [ ^ GtLCheck
				impossible: (self at: #folder) printString
						, ' exists: the trashed folder is not moved over it' ].
	^ GtLCheck needed: (self at: #trashed) printString , ' is in the trash'
]

{ #category : 'accessing' }
GtLMoveBackFromTrashAction >> label [
	^ 'Move ' , (self at: #folder) printString , ' back from the trash'
]

{ #category : 'running' }
GtLMoveBackFromTrashAction >> neverPossibleReasonIn: aStep [
	"A trashed folder that is gone while the folder is not back (the trash was swept), or whose delete from the trash started, can never be moved back."

	| aTrashed |
	aTrashed := aStep fileAt: (self at: #trashed).
	(aStep host exists: aTrashed)
		ifFalse: [ ^ (aStep host exists: (aStep fileAt: (self at: #folder)))
				ifTrue: [ nil ]
				ifFalse: [ (self at: #trashed) printString , ' is no longer in the trash' ] ].
	^ ((GtLFolderMarker in: aTrashed on: aStep host)
		ifNil: [ false ]
		ifNotNil: [ :aMarker | aMarker isDeleting ])
		ifTrue: [ (self at: #trashed) printString
				, ' is being deleted from the trash: its delete can only be finished' ]
		ifFalse: [ nil ]
]

{ #category : 'running' }
GtLMoveBackFromTrashAction >> performIn: aStep [
	"One rename (GtLHost>>#rename:to:), which never copies: the system refuses it to another volume."

	[ aStep host
		rename: (aStep fileAt: (self at: #trashed))
		to: (aStep fileAt: (self at: #folder)) ]
		on: Error
		do: [ :anError | 
			^ aStep
				failWith: (self at: #trashed) printString , ' was not moved back to '
						, (self at: #folder) printString , ': ' , anError messageText asString ].
	((aStep host exists: (aStep fileAt: (self at: #trashed)))
		or: [ (aStep host exists: (aStep fileAt: (self at: #folder))) not ])
		ifTrue: [ ^ aStep
				failWith: (self at: #trashed) printString , ' was not moved back to '
						, (self at: #folder) printString ]
]
