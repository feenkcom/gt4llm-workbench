"
I am the undo of the folder step of Create ({{gtClass:GtLCreateFolderAction}}): I remove the folder Create made, and the work session's row.

I remove only the folder the work session holds: the one in creating/ until Create renamed it into place, never a folder of the same name that it does not hold. Before that I keep the Beacon files of its logs under `logs/sessions/<name>/` and free its ports. I refuse while an image of the work session still runs. My check is satisfied when the work session holds no folder of its own.
"
Class {
	#name : 'GtLRemoveCreatedFolderAction',
	#superclass : 'GtLWorkSessionAction',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'declaring' }
GtLRemoveCreatedFolderAction class >> jsonType [
	^ 'session.removeCreatedFolder'
]

{ #category : 'running' }
GtLRemoveCreatedFolderAction >> checkIn: aContext [
	| aWorkSession |
	aWorkSession := self workSessionIn: aContext.
	aWorkSession folderBeingMade exists
		ifTrue: [ ^ GtLCheckResult
				needed: 'the folder creating/' , aWorkSession name , ' that Create made is left' ].
	(aWorkSession hasOwnFolder and: [ aWorkSession directory exists ])
		ifFalse: [ ^ GtLCheckResult
				satisfied: 'the work session holds no folder of its own: nothing to remove' ].
	^ GtLCheckResult
		needed: 'the session folder ' , aWorkSession directory basename , ' exists'
]

{ #category : 'accessing' }
GtLRemoveCreatedFolderAction >> intent [
	^ 'keeps the Beacon files of the work session''s logs under logs/sessions/<name>/, since no Beacon file is ever deleted, frees its ports and removes the folder Create made, and its row'
]

{ #category : 'accessing' }
GtLRemoveCreatedFolderAction >> label [
	^ 'Remove the session folder'
]

{ #category : 'running' }
GtLRemoveCreatedFolderAction >> performIn: aContext [
	"Keeps the Beacon files of my work session's folder, then removes that folder: the one in creating until Create renamed it to its place (GtLWorkSession>>#createFolderIn:), never a folder of the work session's name that it does not hold."

	| aWorkSession aDirectory theKept |
	aWorkSession := self workSessionIn: aContext.
	aWorkSession imageController myLiveClaims
		ifNotEmpty: [ :theClaims | 
			self
				error: 'the image process ' , theClaims first value pid printString
						, ' of the work session is alive: stop or kill it first' ].
	aDirectory := aWorkSession directory ifNil: [ aWorkSession folderBeingMade ].
	theKept := aWorkSession workbench beaconLog
			keepFilesInFolder: aDirectory
			named: aWorkSession name asString.
	aContext host deleteTree: aDirectory.
	aWorkSession workbench removeWorkSession: aWorkSession.
	aContext
		message: 'removed ' , aDirectory basename , '; kept ' , theKept size printString
				, (theKept size = 1 ifTrue: [ ' Beacon file' ] ifFalse: [ ' Beacon files' ])
				, ' under logs/sessions/' , aWorkSession name asString
]
