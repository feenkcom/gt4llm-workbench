"
I am the undo of an action of the marker rule: I delete the folder it created, only through its marker.

My check is impossible for a folder without the marker of my action's key, which is never deleted, and satisfied for a folder that another operation made again since: it holds that operation's marker and is not mine to delete. I write the marker again as deleting before the first entry goes ({{gtMethod:GtLFolderMarker>>#deleteFolder:on:}}), so a delete that a locked file or a crash stopped leaves a marked folder, which another Undo, or a Plan again of the action that made it, finishes. I also delete the exit file of the command that filled the folder. {{gtMethod:GtLMarkedFolderAction>>#compensationIn:}} makes me.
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

	^ {GtLParameter named: #folder kind: #location.
		GtLParameter named: #key kind: #string.
		GtLParameter named: #operation kind: #string.
		GtLParameter named: #exitFile kind: #location}
]

{ #category : 'running' }
GtLDeleteMarkedFolderAction >> checkIn: aStep [
	| aFolder aMarker |
	aFolder := aStep fileAt: (self at: #folder).
	(aStep host exists: aFolder)
		ifFalse: [ ^ GtLCheck satisfied: aFolder basename , ' is absent' ].
	(aStep host childNamesOf: aFolder)
		ifEmpty: [ ^ GtLCheck needed: 'it is empty' ].
	aMarker := GtLFolderMarker in: aFolder on: aStep host.
	(aMarker notNil and: [ aMarker isOf: (self at: #key) ])
		ifFalse: [ ^ GtLCheck
				impossible: aFolder basename , ' holds no marker of this action: it is never deleted' ].
	aMarker operationId = (self at: #operation)
		ifFalse: [ ^ GtLCheck
				satisfied: aFolder basename , ' was made again by ' , aMarker operationId printString
						, ': it is not this undo''s to delete' ].
	^ GtLCheck needed: 'it holds the marker of this action'
]

{ #category : 'accessing' }
GtLDeleteMarkedFolderAction >> label [
	^ 'Delete ' , (self at: #folder) printString
]

{ #category : 'running' }
GtLDeleteMarkedFolderAction >> performIn: aStep [
	"The marker is written again as deleting before the first entry goes, and goes last (GtLFolderMarker>>#deleteFolder:on:): a delete that stopped half way (a locked file, a crash) leaves a folder marked by this action, which another Undo, or a Plan again of the action that made it, finishes."

	(GtLFolderMarker deleting: (self at: #key) operation: (self at: #operation))
		deleteFolder: (aStep fileAt: (self at: #folder))
		on: aStep host.
	(self at: #exitFile)
		ifNotNil: [ :anExitFile | aStep host deleteTree: (aStep fileAt: anExitFile) ]
]
