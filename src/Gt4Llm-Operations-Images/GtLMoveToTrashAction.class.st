"
I am the step that moves a folder into a trash folder, so that nothing is deleted yet.

The folder goes into the trash as `<name>-<operation id>`, so two moves of one name never meet; a later step deletes it from there ({{gtClass:GtLDeleteFromTrashAction}}), or a person does. The move is one rename of the host ({{gtMethod:GtLHost>>#rename:to:}}) and never a copy: a trash on another volume, or a parent folder or trash that may not be written, fails my step and the folder stays as it was. My output trashed is the folder's location in the trash.

A missing folder is satisfied: after a cut right after the rename, Plan again finds the folder where the operation it repairs put it, and answers that place as my output. My undo, decided before I run, moves the folder back ({{gtClass:GtLMoveBackFromTrashAction}}). A client's subclass may do the move inside what must hold with it ({{gtMethod:GtLMoveToTrashAction>>#move:to:in:}}).
"
Class {
	#name : 'GtLMoveToTrashAction',
	#superclass : 'GtLAction',
	#category : 'Gt4Llm-Operations-Images-Installations',
	#package : 'Gt4Llm-Operations-Images',
	#tag : 'Installations'
}

{ #category : 'instance creation' }
GtLMoveToTrashAction class >> folder: aLocation trash: anotherLocation [
	^ self with: {#folder -> aLocation. #trash -> anotherLocation} asDictionary
]

{ #category : 'declaring' }
GtLMoveToTrashAction class >> hostIntent [
	"A move inside one file system of the image needs no capability of the host."

	^ nil
]

{ #category : 'declaring' }
GtLMoveToTrashAction class >> jsonType [
	^ 'installation.moveToTrash'
]

{ #category : 'declaring' }
GtLMoveToTrashAction class >> outputs [
	^ #('trashed')
]

{ #category : 'declaring' }
GtLMoveToTrashAction class >> parameters [
	^ {GtLActionParameter named: #folder kind: #location.
		GtLActionParameter named: #trash kind: #location}
]

{ #category : 'running' }
GtLMoveToTrashAction >> checkIn: aContext [
	"A missing folder is satisfied, with my output trashed where the folder is or was in the trash: where the operation my plan repairs moved it (it was cut after the move, before its output was journaled), else where I would move it. A later step deletes it from there, or finds it gone."

	| aRepairedId aTrashed |
	(aContext host exists: (aContext fileAt: (self at: #folder)))
		ifTrue: [ ^ GtLCheckResult needed: (self at: #folder) printString , ' exists' ].
	aRepairedId := aContext operation plan repairs.
	aTrashed := aRepairedId
			ifNil: [ self trashedIn: aContext ]
			ifNotNil: [ (self at: #trash) / ((self at: #folder) basename , '-' , aRepairedId) ].
	^ GtLCheckResult
		satisfied: ((aRepairedId notNil and: [ aContext host exists: (aContext fileAt: aTrashed) ])
				ifTrue: [ (self at: #folder) printString , ' is in the trash as ' , aTrashed printString
						, ', where the operation this one repairs moved it' ]
				ifFalse: [ (self at: #folder) printString , ' is absent' ])
		outputs: (Dictionary new
				at: 'trashed' put: aTrashed asRecord;
				yourself)
]

{ #category : 'accessing' }
GtLMoveToTrashAction >> intent [
	^ 'moves the folder into the trash; nothing is deleted'
]

{ #category : 'accessing' }
GtLMoveToTrashAction >> label [
	^ 'Move ' , (self at: #folder) printString , ' to the trash'
]

{ #category : 'running' }
GtLMoveToTrashAction >> move: aFolder to: aTrashedFolder in: aContext [
	"One rename (GtLHost>>#rename:to:), which never copies: the system refuses it to another volume, and in a folder it may not write. A subclass may do it inside what must hold with it."

	[ aContext host rename: aFolder to: aTrashedFolder ]
		on: Error
		do: [ :anError | 
			aContext
				failWith: (self at: #folder) printString , ' was not moved into the trash '
						, (self at: #trash) printString
						, ': the system refused the rename. A move never copies: the trash must be on the volume of the folder, and the folder''s parent and the trash must be writable ('
						, anError messageText asString , ')' ]
]

{ #category : 'running' }
GtLMoveToTrashAction >> performIn: aContext [
	| aTrashed |
	aTrashed := self trashedIn: aContext.
	aContext host ensureFolder: (aContext fileAt: (self at: #trash)).
	self
		move: (aContext fileAt: (self at: #folder))
		to: (aContext fileAt: aTrashed)
		in: aContext.
	((aContext host exists: (aContext fileAt: (self at: #folder)))
		or: [ (aContext host exists: (aContext fileAt: aTrashed)) not ])
		ifTrue: [ ^ aContext
				failWith: (self at: #folder) printString , ' was not moved into the trash '
						, (self at: #trash) printString
						, ': a move never copies, so the trash must be on the volume of the folder' ].
	aContext output: 'trashed' put: aTrashed asRecord.
	aContext message: 'moved to ' , aTrashed printString
]

{ #category : 'running' }
GtLMoveToTrashAction >> trashedIn: aContext [
	"Where my operation puts the folder, the folder in the trash: its name and the operation's id, so two moves of one name never meet."

	^ (self at: #trash)
		/ ((self at: #folder) basename , '-' , aContext operation id)
]

{ #category : 'running' }
GtLMoveToTrashAction >> undoActionIn: aContext [
	^ GtLMoveBackFromTrashAction
		folder: (self at: #folder)
		trashed: (self trashedIn: aContext)
]
