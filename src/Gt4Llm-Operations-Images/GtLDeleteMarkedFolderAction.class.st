"
I am the undo of an action of the marker rule: I delete the folder it created, only through its marker.

My check is impossible for a folder without the marker of my action's key, which is never deleted, and satisfied for a folder that another operation made again since: it holds that operation's marker and is not mine to delete. I write the marker again as deleting before the first entry goes ({{gtMethod:GtLFolderMarker>>#deleteFolder:on:}}), so a delete that a locked file or a crash stopped leaves a marked folder, which another Undo, or a Plan again of the action that made it, finishes. I also delete the exit file of the command that filled the folder. {{gtMethod:GtLMarkedFolderAction>>#undoActionIn:}} makes me.
"
Class {
	#name : 'GtLDeleteMarkedFolderAction',
	#superclass : 'GtLAction',
	#category : 'Gt4Llm-Operations-Images-Installations',
	#package : 'Gt4Llm-Operations-Images',
	#tag : 'Installations'
}

{ #category : 'instance creation' }
GtLDeleteMarkedFolderAction class >> folder: aLocation key: aString operation: anOperationId exitFile: anotherLocation [
	^ self
		with: {#folder -> aLocation.
				#key -> aString.
				#operation -> anOperationId.
				#exitFile -> anotherLocation} asDictionary
]

{ #category : 'declaring' }
GtLDeleteMarkedFolderAction class >> hostIntent [
	"A delete through the host's one delete (GtLHost>>#deleteTree:) needs no capability of the host."

	^ nil
]

{ #category : 'declaring' }
GtLDeleteMarkedFolderAction class >> jsonType [
	^ 'installation.deleteMarkedFolder'
]

{ #category : 'declaring' }
GtLDeleteMarkedFolderAction class >> parameters [
	"exitFile: where the long command of the action that made the folder writes its exit code, deleted with the folder."

	^ {GtLActionParameter named: #folder kind: #location.
		GtLActionParameter named: #key kind: #string.
		GtLActionParameter named: #operation kind: #string.
		GtLActionParameter named: #exitFile kind: #location}
]

{ #category : 'running' }
GtLDeleteMarkedFolderAction >> checkIn: aContext [
	| aFolder aMarker |
	aFolder := aContext fileAt: (self at: #folder).
	(aContext host exists: aFolder)
		ifFalse: [ ^ GtLCheckResult satisfied: aFolder basename , ' is absent' ].
	(aContext host childNamesOf: aFolder)
		ifEmpty: [ ^ GtLCheckResult needed: 'it is empty' ].
	aMarker := GtLFolderMarker in: aFolder on: aContext host.
	(aMarker notNil and: [ aMarker isOf: (self at: #key) ])
		ifFalse: [ ^ GtLCheckResult
				impossible: aFolder basename , ' holds no marker of this action: it is never deleted' ].
	aMarker operationId = (self at: #operation)
		ifFalse: [ ^ GtLCheckResult
				satisfied: aFolder basename , ' was made again by ' , aMarker operationId printString
						, ': it is not this undo''s to delete' ].
	^ GtLCheckResult needed: 'it holds the marker of this action'
]

{ #category : 'accessing' }
GtLDeleteMarkedFolderAction >> label [
	^ 'Delete ' , (self at: #folder) printString
]

{ #category : 'running' }
GtLDeleteMarkedFolderAction >> performIn: aContext [
	"The marker is written again as deleting before the first entry goes, and goes last (GtLFolderMarker>>#deleteFolder:on:): a delete that stopped half way (a locked file, a crash) leaves a folder marked by this action, which another Undo, or a Plan again of the action that made it, finishes."

	(GtLFolderMarker deleting: (self at: #key) operation: (self at: #operation))
		deleteFolder: (aContext fileAt: (self at: #folder))
		on: aContext host.
	(self at: #exitFile)
		ifNotNil: [ :anExitFile | aContext host deleteTree: (aContext fileAt: anExitFile) ]
]
