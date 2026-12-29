"
I am the step of a Delete that cleans up the work session's agent folder, keeping what is not the work session's own.

What I do depends on the folder ({{gtMethod:GtLWorkSessionDeletion>>#cleanAgentFolder:}}):
- inside the session folder: nothing, it goes with it;
- used by another work session: kept, I remove only what this work session alone wrote there;
- the user's own folder: kept, I remove what the workbench wrote into it;
- created by the workbench: kept with its configuration backups; {{gtClass:GtLDeleteAgentFolderAction}}, of Delete with agent folder, deletes it.

I come after the commit point of the Delete, so I have no undo. {{gtClass:GtLDeleteFinishPlanner}} adds me.
"
Class {
	#name : 'GtLCleanAgentFolderAction',
	#superclass : 'GtLDeletionAction',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'declaring' }
GtLCleanAgentFolderAction class >> jsonType [
	^ 'agent.cleanFolder'
]

{ #category : 'accessing' }
GtLCleanAgentFolderAction >> label [
	^ 'Agent folder'
]

{ #category : 'running' }
GtLCleanAgentFolderAction >> performIn: aContext [
	^ (self deletionIn: aContext) cleanAgentFolder: aContext
]
