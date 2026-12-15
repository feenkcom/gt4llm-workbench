"
I build the steps that show a problem row without changing it: Open folder shows the session folder, so that its descriptor can be repaired by hand, and Debug startup reads the failed startup step that the image wrote into startup-status.json.
"
Class {
	#name : 'GtLProblemInspection',
	#superclass : 'GtLWorkSessionPlan',
	#category : 'Gt4Llm-Workbench-Status',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Status'
}

{ #category : 'building' }
GtLProblemInspection >> addDebugStartupStepsTo: anOperation [
	(anOperation
		addStep: 'Read the failed startup step'
		do: [ :aStep | aStep decided: workSession startupFailure printString ])
		intent: 'reads the failed step, its message and the stack the image copied into startup-status.json; the image is not changed'
]

{ #category : 'building' }
GtLProblemInspection >> addOpenFolderStepsTo: anOperation [
	(anOperation
		addStep: 'Show the folder'
		do: [ :aStep | aStep decided: 'shown: ' , workSession directory fullName ])
		intent: 'shows the session folder so that its descriptor can be repaired by hand; nothing in it is changed'
]

{ #category : 'accessing' }
GtLProblemInspection >> label [
	^ 'Problem inspection'
]
