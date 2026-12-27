"
I am the step of Delete with agent folder that cleans up the agent folder.

I do what {{gtClass:GtLCleanAgentFolderAction}} does, except that a folder the workbench created goes too, with its configuration backups.

A folder another work session uses and the user's own folder are kept as by Delete. {{gtClass:GtLDeleteFinishPlanner}} adds me.
"
Class {
	#name : 'GtLDeleteAgentFolderAction',
	#superclass : 'GtLCleanAgentFolderAction',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'declaring' }
GtLDeleteAgentFolderAction class >> jsonType [
	^ 'agent.deleteFolder'
]

{ #category : 'accessing' }
GtLDeleteAgentFolderAction >> withAgentFolder [
	^ true
]
