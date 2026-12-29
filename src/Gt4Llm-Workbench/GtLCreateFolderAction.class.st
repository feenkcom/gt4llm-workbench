"
I am the commit point of Create: the step that makes the work session's folder, with its ports and its `session.json`.

The folder is made exclusively and in one rename into place ({{gtMethod:GtLWorkSession>>#createFolderIn:}}), so a folder of the same name made meanwhile fails Create and is never removed. From this step on, a failure or a cancel leaves a visible, incomplete work session to retry or delete. My undo, decided before I run, removes that folder and keeps its Beacon files ({{gtClass:GtLRemoveCreatedFolderAction}}); it runs only when I fail: once I end done I am the commit, and it is dropped with every undo before me. My check is satisfied when the work session has its folder with its `session.json`; my output workSession is its id. {{gtClass:GtLCreatePlanner}} adds me.
"
Class {
	#name : 'GtLCreateFolderAction',
	#superclass : 'GtLWorkSessionAction',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'declaring' }
GtLCreateFolderAction class >> jsonType [
	^ 'session.createFolder'
]

{ #category : 'declaring' }
GtLCreateFolderAction class >> outputs [
	^ #('workSession')
]

{ #category : 'running' }
GtLCreateFolderAction >> checkIn: aContext [
	| aWorkSession |
	aWorkSession := self workSessionIn: aContext.
	^ aWorkSession isPersisted
		ifTrue: [ GtLCheckResult
				satisfied: 'the work session has its folder ' , aWorkSession directory basename
						, ' with its session.json'
				outputs: (Dictionary new
						at: 'workSession' put: aWorkSession id;
						yourself) ]
		ifFalse: [ GtLCheckResult
				needed: 'the work session has no folder with a session.json yet' ]
]

{ #category : 'accessing' }
GtLCreateFolderAction >> intent [
	^ 'creates the folder with its session.json: from here on a failure or a cancel leaves a visible, incomplete work session to retry or delete'
]

{ #category : 'accessing' }
GtLCreateFolderAction >> label [
	^ 'Create session folder'
]

{ #category : 'running' }
GtLCreateFolderAction >> performIn: aContext [
	| aWorkSession |
	aWorkSession := self workSessionIn: aContext.
	aWorkSession createFolderIn: aContext.
	aContext output: 'workSession' put: aWorkSession id
]

{ #category : 'running' }
GtLCreateFolderAction >> undoActionIn: aContext [
	^ GtLRemoveCreatedFolderAction new
]
