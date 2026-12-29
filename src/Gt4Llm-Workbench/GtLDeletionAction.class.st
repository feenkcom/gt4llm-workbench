"
I am a step of a Delete of a work session.

My subclasses act through the deletion of their step's work session ({{gtClass:GtLWorkSessionDeletion}}), which holds the rules (what a Delete may remove, what it keeps) and the texts the steps show; a subclass only says which of its steps it is. Delete with agent folder differs only in what happens to an agent folder the workbench created ({{gtMethod:GtLDeletionAction>>#withAgentFolder}}).

Deleting a work session is an intent of the host (#deleteSession), so a host that has not built it refuses the plan when it is made. {{gtClass:GtLDeletePlanner}} adds the steps up to the commit point, {{gtClass:GtLDeleteFinishPlanner}} the ones after it.
"
Class {
	#name : 'GtLDeletionAction',
	#superclass : 'GtLWorkSessionAction',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'declaring' }
GtLDeletionAction class >> hostIntent [
	^ #deleteSession
]

{ #category : 'testing' }
GtLDeletionAction class >> isAbstract [
	^ self == GtLDeletionAction
]

{ #category : 'running' }
GtLDeletionAction >> deletionIn: aContext [
	^ GtLWorkSessionDeletion
		workSession: (self workSessionIn: aContext)
		withAgentFolder: self withAgentFolder
]

{ #category : 'accessing' }
GtLDeletionAction >> withAgentFolder [
	"Whether the agent folder the workbench created goes too: only Delete with agent folder."

	^ false
]
