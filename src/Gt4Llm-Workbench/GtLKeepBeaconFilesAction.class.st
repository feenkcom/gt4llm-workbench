"
I am the step of a Delete that keeps the Beacon files of the work session's logs before its folder goes to the trash.

They move to `logs/sessions/<name>/` under the root ({{gtMethod:GtLWorkbenchBeaconLog>>#keepFilesOf:}}), since the workbench deletes no Beacon file. My check is satisfied when the work session's logs hold none. {{gtClass:GtLDeletePlanner}} adds me before the move.
"
Class {
	#name : 'GtLKeepBeaconFilesAction',
	#superclass : 'GtLDeletionAction',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'declaring' }
GtLKeepBeaconFilesAction class >> jsonType [
	^ 'session.keepBeaconFiles'
]

{ #category : 'running' }
GtLKeepBeaconFilesAction >> checkIn: aContext [
	| aWorkSession |
	aWorkSession := self workSessionIn: aContext.
	^ (aWorkSession workbench beaconLog filesIn: aWorkSession) isEmpty
		ifTrue: [ GtLCheckResult satisfied: 'the work session''s logs hold no Beacon file' ]
		ifFalse: [ GtLCheckResult needed: 'the work session''s logs hold Beacon files' ]
]

{ #category : 'accessing' }
GtLKeepBeaconFilesAction >> intent [
	^ 'moves the Beacon files of the work session''s logs to logs/sessions/<name>/ under the root, since no Beacon file is ever deleted'
]

{ #category : 'accessing' }
GtLKeepBeaconFilesAction >> label [
	^ 'Keep the Beacon files'
]

{ #category : 'running' }
GtLKeepBeaconFilesAction >> performIn: aContext [
	| aWorkSession theKept |
	aWorkSession := self workSessionIn: aContext.
	theKept := aWorkSession workbench beaconLog keepFilesOf: aWorkSession.
	aContext
		message: (theKept isEmpty
				ifTrue: [ 'no Beacon file to keep' ]
				ifFalse: [ 'kept ' , theKept size printString
						, (theKept size = 1 ifTrue: [ ' Beacon file' ] ifFalse: [ ' Beacon files' ])
						, ' under logs/sessions/' , aWorkSession name asString ])
]
