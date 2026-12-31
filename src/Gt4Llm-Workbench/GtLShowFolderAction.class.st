"
I am the step of Open folder: I show the session folder, so that a broken descriptor can be repaired by hand.

The kind's header button, an item of the Actions menu, opens the folder in the next pane; my step only records it. My check is impossible when the folder is gone. I change nothing. {{gtClass:GtLOpenFolderPlanner}} adds me.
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
GtLShowFolderAction >> checkIn: aContext [
	(self workSessionIn: aContext) directory exists
		ifFalse: [ ^ GtLCheckResult impossible: 'the session folder is gone' ].
	^ GtLCheckResult
		needed: 'shows ' , (self workSessionIn: aContext) directory fullName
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
GtLShowFolderAction >> performIn: aContext [
	aContext decided: 'shown: ' , (self workSessionIn: aContext) directory fullName
]
