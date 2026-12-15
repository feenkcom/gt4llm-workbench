"
I decide where the agent folder of a new work session is; I am resolved into the spec once the work session's name exists.
"
Class {
	#name : 'GtLAgentFolderPolicy',
	#superclass : 'GtLWorkbenchStrategy',
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'testing' }
GtLAgentFolderPolicy class >> isAbstract [
	^ self == GtLAgentFolderPolicy
]

{ #category : 'persistence' }
GtLAgentFolderPolicy class >> jsonRole [
	^ #agentFolderPolicy
]

{ #category : 'accessing' }
GtLAgentFolderPolicy >> existingFolderIn: aLayout [
	^ nil
]

{ #category : 'resolving' }
GtLAgentFolderPolicy >> folderFor: aSessionDirectory layout: aLayout [
	self subclassResponsibility
]

{ #category : 'form' }
GtLAgentFolderPolicy >> formChoice [
	^ #otherFolder
]

{ #category : 'form' }
GtLAgentFolderPolicy >> formText [
	^ ''
]
