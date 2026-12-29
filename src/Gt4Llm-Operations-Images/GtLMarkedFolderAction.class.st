"
I am an action that creates a folder under the marker rule, so that a crash, a retry or an undo never touches a folder I did not make.

Before the first file I write my marker ({{gtClass:GtLFolderMarker}}) into the folder as in progress, my subclass fills the folder (fill:in:), and I mark it complete. My check ({{gtMethod:GtLMarkedFolderAction>>#checkIn:}}):
- no folder, or an empty one (a crash between creating it and writing the marker): needed
- my complete marker: satisfied
- my marker, not complete, of another operation that still runs: impossible
- my marker, not complete, otherwise (an interrupted run or delete): needed; the folder is cleaned up as my undo deletes, then made again
- a folder without my marker: impossible, and the folder is never touched

My undo, decided before I run, deletes the folder only through its marker, with the exit file of the command that filled it ({{gtClass:GtLDeleteMarkedFolderAction}}). My subclasses are {{gtClass:GtLUnpackAction}} and {{gtClass:GtLCopyTreeAction}}; each says where its folder is (folderLocation) and how a check names its work (doneText, runText, busyText).
"
Class {
	#name : 'GtLMarkedFolderAction',
	#superclass : 'GtLAction',
	#category : 'Gt4Llm-Operations-Images-Installations',
	#package : 'Gt4Llm-Operations-Images',
	#tag : 'Installations'
}

{ #category : 'testing' }
GtLMarkedFolderAction class >> isAbstract [
	^ self == GtLMarkedFolderAction
]

{ #category : 'accessing' }
GtLMarkedFolderAction >> busyText [
	"What another operation that still runs is doing to the folder: 'being unpacked'."

	^ self subclassResponsibility
]

{ #category : 'running' }
GtLMarkedFolderAction >> checkIn: aContext [
	| aFolder aMarker anId |
	(self checkSourceIn: aContext) ifNotNil: [ :aCheck | ^ aCheck ].
	aFolder := self folderIn: aContext.
	(aContext host exists: aFolder)
		ifFalse: [ ^ GtLCheckResult needed: aFolder basename , ' does not exist' ].
	(aContext host childNamesOf: aFolder)
		ifEmpty: [ ^ GtLCheckResult needed: aFolder basename , ' is empty' ].
	aMarker := GtLFolderMarker in: aFolder on: aContext host.
	(aMarker notNil and: [ aMarker isOf: self key ])
		ifFalse: [ ^ GtLCheckResult
				impossible: aFolder basename , ' exists and was not ' , self doneText
						, ': it is never overwritten' ].
	aMarker isComplete
		ifTrue: [ ^ GtLCheckResult satisfied: self doneText , ' already' ].
	anId := aMarker operationId.
	(anId notNil
		and: [ anId ~= aContext operation id
				and: [ aContext environment runner isRunning: anId ] ])
		ifTrue: [ ^ GtLCheckResult
				impossible: aFolder basename , ' is ' , self busyText , ' by ' , anId , ', which still runs' ].
	^ GtLCheckResult
		needed: self runText , ' was interrupted: it is cleaned up and done again'
]

{ #category : 'running' }
GtLMarkedFolderAction >> checkSourceIn: aContext [
	"A check that fails before the folder is looked at (a missing source), or nil."

	^ nil
]

{ #category : 'accessing' }
GtLMarkedFolderAction >> doneText [
	"What I did to a folder whose marker is complete, as a check says it: 'unpacked from this archive'."

	^ self subclassResponsibility
]

{ #category : 'running' }
GtLMarkedFolderAction >> exitFileIn: aContext [
	"My exit file (exitFileLocation) as my step resolves it."

	^ aContext fileAt: self exitFileLocation
]

{ #category : 'running' }
GtLMarkedFolderAction >> exitFileLocation [
	"Where my long command writes its exit code: beside the folder I create, named after my kind (gt-1.unpack-exit)."

	^ GtLLocation
		root: self folderLocation root
		path: self folderLocation path , '.' , (self class jsonType copyAfterLast: $.)
				, '-exit'
]

{ #category : 'running' }
GtLMarkedFolderAction >> fill: aFolder in: aContext [
	"Makes the contents of aFolder, which exists and holds my in-progress marker; fails when it cannot."

	^ self subclassResponsibility
]

{ #category : 'running' }
GtLMarkedFolderAction >> folderIn: aContext [
	"The folder I create, as my step resolves it."

	^ aContext fileAt: self folderLocation
]

{ #category : 'accessing' }
GtLMarkedFolderAction >> folderLocation [
	"The location of the folder I create, which my undo deletes through its marker."

	^ self subclassResponsibility
]

{ #category : 'running' }
GtLMarkedFolderAction >> performIn: aContext [
	"An interrupted run is cleaned up as my undo deletes, marked as deleting by this operation until its last entry (GtLFolderMarker>>#deleteFolder:on:), so a cut cleanup is finished by this operation's undo or by the next run."

	| aFolder |
	aFolder := self folderIn: aContext.
	(aContext host childNamesOf: aFolder)
		ifNotEmpty: [ aContext
				decided: 'cleaned up after ' , self runText , ', which was interrupted'.
			(GtLFolderMarker deleting: self key operation: aContext operation id)
				deleteFolder: aFolder
				on: aContext host ].
	aContext host ensureFolder: aFolder.
	(GtLFolderMarker inProgress: self key operation: aContext operation id)
		writeIn: aFolder
		on: aContext host.
	self fill: aFolder in: aContext.
	(GtLFolderMarker complete: self key operation: aContext operation id)
		writeIn: aFolder
		on: aContext host.
	aContext message: self doneText , ' into ' , aFolder fullName
]

{ #category : 'accessing' }
GtLMarkedFolderAction >> runText [
	"One run of mine, as a check names an interrupted one: 'an unpack of this archive'."

	^ self subclassResponsibility
]

{ #category : 'running' }
GtLMarkedFolderAction >> undoActionIn: aContext [
	"From the state before: only a folder that is absent or holds my own marker becomes mine to delete, with the exit file of my long command."

	^ GtLDeleteMarkedFolderAction
		folder: self folderLocation
		key: self key
		operation: aContext operation id
		exitFile: self exitFileLocation
]
