"
I am the step that reads a work session's image status again, after a step that made its agent image rewrite it.

The plans that resume, terminate or suspend the processes the image holds ({{gtClass:GtLHeldProcessesPlanner}}, {{gtClass:GtLSuspendRestoredProcessesPlanner}}) end with me, so the work session's status shows the effect at once. I change nothing on disk.
"
Class {
	#name : 'GtLReadImageStatusAction',
	#superclass : 'GtLWorkSessionAction',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'declaring' }
GtLReadImageStatusAction class >> jsonType [
	^ 'session.readImageStatus'
]

{ #category : 'accessing' }
GtLReadImageStatusAction >> intent [
	^ 'reads startup-status.json, which the agent image rewrote'
]

{ #category : 'accessing' }
GtLReadImageStatusAction >> label [
	^ 'Read the image status again'
]

{ #category : 'running' }
GtLReadImageStatusAction >> performIn: aStep [
	| aWorkSession |
	aWorkSession := self workSessionIn: aStep.
	aWorkSession rereadImageStatus.
	aWorkSession announceAspect: #status
]
