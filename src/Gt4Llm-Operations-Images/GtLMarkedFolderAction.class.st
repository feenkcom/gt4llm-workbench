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
GtLMarkedFolderAction >> checkIn: aStep [
	| aFolder aMarker anId |
	(self checkSourceIn: aStep) ifNotNil: [ :aCheck | ^ aCheck ].
	aFolder := self folderIn: aStep.
	(aStep host exists: aFolder)
		ifFalse: [ ^ GtLCheck needed: aFolder basename , ' does not exist' ].
	(aStep host childNamesOf: aFolder)
		ifEmpty: [ ^ GtLCheck needed: aFolder basename , ' is empty' ].
	aMarker := GtLFolderMarker in: aFolder on: aStep host.
	(aMarker notNil and: [ aMarker isOf: self key ])
		ifFalse: [ ^ GtLCheck
				impossible: aFolder basename , ' exists and was not ' , self doneText
						, ': it is never overwritten' ].
	aMarker isComplete ifTrue: [ ^ GtLCheck satisfied: self doneText , ' already' ].
	anId := aMarker operationId.
	(anId notNil
		and: [ anId ~= aStep operation id and: [ aStep environment runner isRunning: anId ] ])
		ifTrue: [ ^ GtLCheck
				impossible: aFolder basename , ' is ' , self busyText , ' by ' , anId , ', which still runs' ].
	^ GtLCheck
		needed: self runText , ' was interrupted: it is cleaned up and done again'
]

{ #category : 'running' }
GtLMarkedFolderAction >> checkSourceIn: aStep [
	"A check that fails before the folder is looked at (a missing source), or nil."

	^ nil
]

{ #category : 'running' }
GtLMarkedFolderAction >> compensationIn: aStep [
	"From the state before: only a folder that is absent or holds my own marker becomes mine to delete, with the exit file of my long command."

	^ GtLDeleteMarkedFolderAction
		folder: self folderLocation
		key: self key
		operation: aStep operation id
		exitFile: self exitFileLocation
]

{ #category : 'accessing' }
GtLMarkedFolderAction >> doneText [
	"What I did to a folder whose marker is complete, as a check says it: 'unpacked from this archive'."

	^ self subclassResponsibility
]

{ #category : 'running' }
GtLMarkedFolderAction >> exitFileIn: aStep [
	"My exit file (exitFileLocation) as my step resolves it."

	^ aStep fileAt: self exitFileLocation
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
GtLMarkedFolderAction >> fill: aFolder in: aStep [
	"Makes the contents of aFolder, which exists and holds my in-progress marker; fails when it cannot."

	^ self subclassResponsibility
]

{ #category : 'running' }
GtLMarkedFolderAction >> folderIn: aStep [
	"The folder I create, as my step resolves it."

	^ aStep fileAt: self folderLocation
]

{ #category : 'accessing' }
GtLMarkedFolderAction >> folderLocation [
	"The location of the folder I create, which my undo deletes through its marker."

	^ self subclassResponsibility
]

{ #category : 'running' }
GtLMarkedFolderAction >> performIn: aStep [
	"An interrupted run is cleaned up as my undo deletes, marked as deleting by this operation until its last entry (GtLFolderMarker>>#deleteFolder:on:), so a cut cleanup is finished by this operation's undo or by the next run."

	| aFolder |
	aFolder := self folderIn: aStep.
	(aStep host childNamesOf: aFolder)
		ifNotEmpty: [ aStep decided: 'cleaned up after ' , self runText , ', which was interrupted'.
			(GtLFolderMarker deleting: self key operation: aStep operation id)
				deleteFolder: aFolder
				on: aStep host ].
	aStep host ensureFolder: aFolder.
	(GtLFolderMarker inProgress: self key operation: aStep operation id)
		writeIn: aFolder
		on: aStep host.
	self fill: aFolder in: aStep.
	(GtLFolderMarker complete: self key operation: aStep operation id)
		writeIn: aFolder
		on: aStep host.
	aStep message: self doneText , ' into ' , aFolder fullName
]

{ #category : 'accessing' }
GtLMarkedFolderAction >> runText [
	"One run of mine, as a check names an interrupted one: 'an unpack of this archive'."

	^ self subclassResponsibility
]
