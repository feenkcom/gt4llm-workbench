"
I plan Delete with agent folder: the steps of Delete, and an agent folder the workbench created goes too, with its configuration backups.

My kind is {{gtMethod:GtLOperationKind class>>#deleteWithAgentFolder}}. My only difference from {{gtClass:GtLDeletePlanner}} is withAgentFolder, which makes the clean-up delete the agent folder ({{gtClass:GtLDeleteAgentFolderAction}}) instead of cleaning it.
"
Class {
	#name : 'GtLDeleteWithAgentFolderPlanner',
	#superclass : 'GtLDeletePlanner',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'accessing' }
GtLDeleteWithAgentFolderPlanner >> kindKey [
	^ #deleteWithAgentFolder
]

{ #category : 'accessing' }
GtLDeleteWithAgentFolderPlanner >> withAgentFolder [
	^ true
]
