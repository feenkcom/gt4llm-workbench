"
I am the step of Open folder: I show the session folder, so that a broken descriptor can be repaired by hand.

The kind's toolbar action opens the folder in the next pane; my step only records it. My check is impossible when the folder is gone. I change nothing. {{gtClass:GtLOpenFolderPlanner}} adds me.
"
Class {
	#name : 'GtLShowFolderAction',
	#superclass : 'GtLWorkSessionAction',
	#category : 'Gt4Llm-Workbench-Image',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Image'
}

{ #category : 'declaring' }
GtLShowFolderAction class >> jsonType [
	^ 'session.showFolder'
]

{ #category : 'running' }
GtLShowFolderAction >> checkIn: aStep [
	(self workSessionIn: aStep) directory exists
		ifFalse: [ ^ GtLCheck impossible: 'the session folder is gone' ].
	^ GtLCheck needed: 'shows ' , (self workSessionIn: aStep) directory fullName
]

{ #category : 'accessing' }
GtLShowFolderAction >> intent [
	^ 'shows the session folder so that its descriptor can be repaired by hand; nothing in it is changed'
]

{ #category : 'accessing' }
GtLShowFolderAction >> label [
	^ 'Show the folder'
]

{ #category : 'running' }
GtLShowFolderAction >> performIn: aStep [
	aStep decided: 'shown: ' , (self workSessionIn: aStep) directory fullName
]
