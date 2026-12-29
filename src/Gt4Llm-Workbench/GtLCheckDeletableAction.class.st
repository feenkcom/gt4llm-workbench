"
I am the guard of a Delete: on fresh state (read when I run, not the monitor's latest probe), I refuse before anything is moved.

I refuse when the folder is not a session folder, when an image or the agent run of the work session is alive, when another work session keeps its agent folder in it or links into it, and when the Delete would lose work that its plan did not show (my parameter shownLoss holds what the plan showed): a user confirms only the loss the plan showed. The rules are {{gtMethod:GtLWorkSessionDeletion>>#checkGuardsShowing:step:}}. I change nothing. {{gtClass:GtLDeletePlanner}} adds me first.
"
Class {
	#name : 'GtLCheckDeletableAction',
	#superclass : 'GtLDeletionAction',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'declaring' }
GtLCheckDeletableAction class >> jsonType [
	^ 'session.checkDeletable'
]

{ #category : 'declaring' }
GtLCheckDeletableAction class >> parameters [
	^ {GtLActionParameter named: #shownLoss kind: #json}
]

{ #category : 'instance creation' }
GtLCheckDeletableAction class >> showing: theLostWork [
	"theLostWork: the texts of the work the plan shows it loses."

	^ self
		with: (Dictionary new
				at: 'shownLoss' put: theLostWork asArray;
				yourself)
]

{ #category : 'accessing' }
GtLCheckDeletableAction >> label [
	^ 'Check guards'
]

{ #category : 'running' }
GtLCheckDeletableAction >> performIn: aContext [
	^ (self deletionIn: aContext)
		checkGuardsShowing: ((self at: #shownLoss) ifNil: [ #() ])
		step: aContext
]
