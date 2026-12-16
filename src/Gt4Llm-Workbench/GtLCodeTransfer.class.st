"
I move code between the manager and a session image. My steps exchange through Epicea files: Gather reads the image's own changes from its disk, Sync writes the manager's changes as a sent file that the image applies, and Update carries the own changes to the new installation; a client transfer overrides the steps it does in another way. What varies is what I send at the first start: GtLSendAtStartCodeTransfer, chosen when the user sends changes at start, sends the manager's changes then, and GtLNothingAtStartCodeTransfer, the default, sends none. The work session may also commit and push from its own repositories.
"
Class {
	#name : 'GtLCodeTransfer',
	#superclass : 'GtLWorkbenchStrategy',
	#category : 'Gt4Llm-Workbench-Transfer',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Transfer'
}

{ #category : 'testing' }
GtLCodeTransfer class >> isAbstract [
	^ self == GtLCodeTransfer
]

{ #category : 'persistence' }
GtLCodeTransfer class >> jsonRole [
	^ #codeTransfer
]

{ #category : 'steps' }
GtLCodeTransfer >> addGatherStepsTo: anOperation for: aWorkSession [
	"The default reads the session image's own Epicea work from its stores on disk; a client transfer gathers in its own way."

	(GtLEpiceaExchange workSession: aWorkSession) addGatherStepsTo: anOperation
]

{ #category : 'steps' }
GtLCodeTransfer >> addStepsAfterEveryStartTo: anOperation for: aWorkSession [
	
]

{ #category : 'steps' }
GtLCodeTransfer >> addStepsBeforeStartTo: anOperation for: aWorkSession [
	
]

{ #category : 'steps' }
GtLCodeTransfer >> addStepsBeforeStopTo: anOperation for: aWorkSession [
	
]

{ #category : 'steps' }
GtLCodeTransfer >> addStepsForUpdateTo: anOperation for: aWorkSession [
	"The new image would start without the session's own work: it is carried into the new image as a sent file that every start replays."

	(GtLCarriedWork workSession: aWorkSession) addStepsTo: anOperation
]

{ #category : 'steps' }
GtLCodeTransfer >> addSyncStepsTo: anOperation for: aWorkSession after: aCheckpointOrNil [
	"The default sends the manager's Epicea changes after the checkpoint to the running image; a client transfer syncs in its own way."

	(GtLEpiceaExchange workSession: aWorkSession)
		addSyncStepsTo: anOperation
		after: aCheckpointOrNil
]

{ #category : 'form' }
GtLCodeTransfer >> formChoice [
	"Which choice of the form's 'changes to send at start' I am: #none, #all or #afterCheckpoint."

	^ #none
]

{ #category : 'form' }
GtLCodeTransfer >> formText [
	^ ''
]

{ #category : 'accessing' }
GtLCodeTransfer >> label [
	^ 'no changes at start (Gather, Sync and Update through Epicea files)'
]
