"
I am the planner of the example launcher's Delete folder: a move to the trash, then the delete from it.

I plan the move of `<images>/<folder>` into `<images>/trash` ({{gtClass:GtLMoveToTrashAction}}) and the delete of the folder from the trash, which reads the move's output trashed ({{gtClass:GtLDeleteFromTrashAction}}). {{gtClass:GtLInstallReleaseRepairExamples}} cuts and fails such Deletes half way.
"
Class {
	#name : 'GtLExampleTrashPlanner',
	#superclass : 'GtLPlanner',
	#category : 'Gt4Llm-Operations-Images-Examples-Support',
	#package : 'Gt4Llm-Operations-Images-Examples',
	#tag : 'Support'
}

{ #category : 'planning' }
GtLExampleTrashPlanner >> addStepsTo: aPlan for: aRequest from: aFacts [
	| aFolder |
	aFolder := GtLLocation root: 'images' path: (aRequest at: 'folder').
	aPlan
		add: (GtLMoveToTrashAction
				folder: aFolder
				trash: (GtLLocation root: 'images' path: 'trash')).
	aPlan
		add: (GtLDeleteFromTrashAction trashed: (GtLOutputReference step: 1 key: 'trashed'))
]

{ #category : 'accessing' }
GtLExampleTrashPlanner >> kindKey [
	^ 'deleteFolder'
]

{ #category : 'accessing' }
GtLExampleTrashPlanner >> labelFor: aRequest [
	^ 'Delete ' , (aRequest at: 'folder')
]
