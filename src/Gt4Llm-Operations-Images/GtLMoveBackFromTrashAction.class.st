"
I am the undo of a move to the trash: I move the folder back to where it was, in one rename that never copies ({{gtClass:GtLMoveToTrashAction}}).

I never move over a folder that is in its place, so my check is impossible then. My check is also impossible when the trashed folder can never come back: it is gone from the trash while the folder is not back (the trash was swept), or its delete from the trash started ({{gtClass:GtLDeleteFromTrashAction}}: its marker says deleting). An Undo is then refused with that reason, and a delete that started is finished by Plan again.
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
	^ {GtLActionParameter named: #folder kind: #location.
		GtLActionParameter named: #trashed kind: #location}
]

{ #category : 'running' }
GtLMoveBackFromTrashAction >> checkIn: aContext [
	(self neverPossibleReasonIn: aContext)
		ifNotNil: [ :aReason | ^ GtLCheckResult impossible: aReason ].
	(aContext host exists: (aContext fileAt: (self at: #trashed)))
		ifFalse: [ ^ GtLCheckResult
				satisfied: (self at: #folder) printString , ' is back in place' ].
	(aContext host exists: (aContext fileAt: (self at: #folder)))
		ifTrue: [ ^ GtLCheckResult
				impossible: (self at: #folder) printString
						, ' exists: the trashed folder is not moved over it' ].
	^ GtLCheckResult needed: (self at: #trashed) printString , ' is in the trash'
]

{ #category : 'accessing' }
GtLMoveBackFromTrashAction >> label [
	^ 'Move ' , (self at: #folder) printString , ' back from the trash'
]

{ #category : 'running' }
GtLMoveBackFromTrashAction >> neverPossibleReasonIn: aContext [
	"A trashed folder that is gone while the folder is not back (the trash was swept), or whose delete from the trash started, can never be moved back."

	| aTrashed |
	aTrashed := aContext fileAt: (self at: #trashed).
	(aContext host exists: aTrashed)
		ifFalse: [ ^ (aContext host exists: (aContext fileAt: (self at: #folder)))
				ifTrue: [ nil ]
				ifFalse: [ (self at: #trashed) printString , ' is no longer in the trash' ] ].
	^ ((GtLFolderMarker in: aTrashed on: aContext host)
		ifNil: [ false ]
		ifNotNil: [ :aMarker | aMarker isDeleting ])
		ifTrue: [ (self at: #trashed) printString
				, ' is being deleted from the trash: its delete can only be finished' ]
		ifFalse: [ nil ]
]

{ #category : 'running' }
GtLMoveBackFromTrashAction >> performIn: aContext [
	"One rename (GtLHost>>#rename:to:), which never copies: the system refuses it to another volume."

	[ aContext host
		rename: (aContext fileAt: (self at: #trashed))
		to: (aContext fileAt: (self at: #folder)) ]
		on: Error
		do: [ :anError | 
			^ aContext
				failWith: (self at: #trashed) printString , ' was not moved back to '
						, (self at: #folder) printString , ': ' , anError messageText asString ].
	((aContext host exists: (aContext fileAt: (self at: #trashed)))
		or: [ (aContext host exists: (aContext fileAt: (self at: #folder))) not ])
		ifTrue: [ ^ aContext
				failWith: (self at: #trashed) printString , ' was not moved back to '
						, (self at: #folder) printString ]
]
