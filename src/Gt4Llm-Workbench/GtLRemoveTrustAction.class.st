"
I am the step of a Delete that removes the trust entry the workbench added for the agent folder.

I keep it when another work session uses the folder or when the workbench did not add it ({{gtMethod:GtLWorkSessionDeletion>>#removeTrust:}}); the agent kind removes the entry. {{gtClass:GtLDeleteFinishPlanner}} adds me.
"
Class {
	#name : 'GtLRemoveTrustAction',
	#superclass : 'GtLDeletionAction',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'declaring' }
GtLRemoveTrustAction class >> jsonType [
	^ 'agent.removeTrust'
]

{ #category : 'accessing' }
GtLRemoveTrustAction >> label [
	^ 'Remove trust'
]

{ #category : 'running' }
GtLRemoveTrustAction >> performIn: aContext [
	^ (self deletionIn: aContext) removeTrust: aContext
]
