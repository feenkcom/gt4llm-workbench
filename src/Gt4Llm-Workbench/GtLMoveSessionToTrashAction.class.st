"
I am the commit point of a Delete: the step that moves the session folder to the trash.

I am the generic move to the trash ({{gtClass:GtLMoveToTrashAction}}): one rename to `trash/<name>-<operation id>`, my output trashed. The deletion of the work session does it ({{gtMethod:GtLWorkSessionDeletion>>#move:toTrash:step:}}): the trash marker first, so whoever finds the folder there knows how to finish the Delete, then, under the work session's mutex, the rename, the work session marked deleted (its journal is never written again) and its row removed. When my operation ends, however it ends, a trash entry still there is marked interrupted, so the trash sweep finishes it.

As the commit point I have no undo: after me a Delete only cleans up. My step loses the work its plan showed, which the user confirmed. {{gtClass:GtLDeletePlanner}} adds me.
"
Class {
	#name : 'GtLMoveSessionToTrashAction',
	#superclass : 'GtLMoveToTrashAction',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'declaring' }
GtLMoveSessionToTrashAction class >> hostIntent [
	^ #deleteSession
]

{ #category : 'declaring' }
GtLMoveSessionToTrashAction class >> jsonType [
	^ 'session.moveToTrash'
]

{ #category : 'instance creation' }
GtLMoveSessionToTrashAction class >> of: aWorkSession withAgentFolder: aBoolean [
	| aWorkbench |
	aWorkbench := aWorkSession workbench.
	^ self
		with: (Dictionary new
				at: 'folder' put: (aWorkbench locationOf: aWorkSession directory);
				at: 'trash' put: (aWorkbench locationOf: aWorkbench layout trashDirectory);
				at: 'withAgentFolder' put: aBoolean;
				yourself)
]

{ #category : 'declaring' }
GtLMoveSessionToTrashAction class >> parameters [
	^ super parameters , {GtLActionParameter named: #withAgentFolder kind: #boolean}
]

{ #category : 'running' }
GtLMoveSessionToTrashAction >> deletionIn: aContext [
	^ GtLWorkSessionDeletion
		workSession: (self workSessionIn: aContext)
		withAgentFolder: self withAgentFolder
]

{ #category : 'accessing' }
GtLMoveSessionToTrashAction >> label [
	^ 'Move the folder to trash'
]

{ #category : 'running' }
GtLMoveSessionToTrashAction >> move: aFolder to: aTrashedFolder in: aContext [
	^ (self deletionIn: aContext)
		move: aFolder
		toTrash: aTrashedFolder
		step: aContext
]

{ #category : 'running' }
GtLMoveSessionToTrashAction >> undoActionIn: aContext [
	"The commit point of a Delete: after it a Delete only finishes, so the folder is never moved back."

	^ nil
]

{ #category : 'accessing' }
GtLMoveSessionToTrashAction >> withAgentFolder [
	"Written into the trash marker, so the trash sweep finishes the Delete as it was asked."

	^ (self at: #withAgentFolder) = true
]
