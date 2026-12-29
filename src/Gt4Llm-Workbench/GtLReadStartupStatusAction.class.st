"
I am the step that reads a work session's startup status again, after a step that made its agent image rewrite it.

The plans that resume, terminate or suspend the processes the image holds ({{gtClass:GtLHeldProcessesPlanner}}, {{gtClass:GtLSuspendRestoredProcessesPlanner}}) end with me, so the work session's status shows the effect at once. I change nothing on disk.
"
Class {
	#name : 'GtLReadStartupStatusAction',
	#superclass : 'GtLWorkSessionAction',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'declaring' }
GtLReadStartupStatusAction class >> jsonType [
	^ 'session.readStartupStatus'
]

{ #category : 'accessing' }
GtLReadStartupStatusAction >> intent [
	^ 'reads startup-status.json, which the agent image rewrote'
]

{ #category : 'accessing' }
GtLReadStartupStatusAction >> label [
	^ 'Read the startup status again'
]

{ #category : 'running' }
GtLReadStartupStatusAction >> performIn: aContext [
	| aWorkSession |
	aWorkSession := self workSessionIn: aContext.
	aWorkSession rereadStartupStatus.
	aWorkSession announceAspect: #status
]
