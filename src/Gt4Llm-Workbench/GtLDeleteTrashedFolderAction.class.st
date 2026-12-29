"
I am the last step of a Delete: I delete the session folder from the trash, with the monitor's measurements of the work session.

I am the generic delete from the trash ({{gtClass:GtLDeleteFromTrashAction}}): the folder is marked as being deleted first, so a folder half deleted is never moved back. My parameter trashed is the output of the move to the trash, or the entry's location when the trash sweep finishes a Delete cut after its commit point. A Beacon file still in the folder is kept first, since the workbench deletes no Beacon file. My check is satisfied when the trashed folder and the measurements are gone. {{gtClass:GtLDeleteFinishPlanner}} adds me.
"
Class {
	#name : 'GtLDeleteTrashedFolderAction',
	#superclass : 'GtLDeleteFromTrashAction',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'declaring' }
GtLDeleteTrashedFolderAction class >> hostIntent [
	^ #deleteSession
]

{ #category : 'declaring' }
GtLDeleteTrashedFolderAction class >> jsonType [
	^ 'session.deleteTrashedFolder'
]

{ #category : 'running' }
GtLDeleteTrashedFolderAction >> checkIn: aContext [
	| aCheck |
	aCheck := super checkIn: aContext.
	aCheck isSatisfied ifFalse: [ ^ aCheck ].
	^ (self deletionIn: aContext) hasMeasurements
		ifTrue: [ GtLCheckResult needed: 'the measurements of the work session are still there' ]
		ifFalse: [ GtLCheckResult
				satisfied: 'the trashed folder and the measurements of the work session are gone' ]
]

{ #category : 'running' }
GtLDeleteTrashedFolderAction >> deleteTrashed: aFolder in: aContext [
	"The monitor's measurements of the work session go with it; a Beacon file still in the trashed folder (left by a Delete that did not keep it) is kept first: no Beacon file is ever deleted."

	| aDeletion theDeletions |
	aDeletion := self deletionIn: aContext.
	aDeletion keepBeaconFilesIn: aFolder.
	theDeletions := super deleteTrashed: aFolder in: aContext.
	^ theDeletions , {aDeletion deleteMeasurementsIn: aContext}
]

{ #category : 'running' }
GtLDeleteTrashedFolderAction >> deletionIn: aContext [
	^ GtLWorkSessionDeletion
		workSession: (self workSessionIn: aContext)
		withAgentFolder: false
]

{ #category : 'accessing' }
GtLDeleteTrashedFolderAction >> intent [
	^ 'deletes the session folder from the trash, with the monitor''s measurements of the work session'
]
