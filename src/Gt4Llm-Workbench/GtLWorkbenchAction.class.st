"
I am a typed action of an operation on the workbench target: Stop all, Delete unused, a change of a setting.

My step reaches the workbench through its operation environment ({{gtMethod:GtLWorkbenchAction>>#workbenchIn:}}), and reaches a work session only by its id, since a work session may be gone by the time the step runs. I hold what my subclasses share: {{gtMethod:GtLWorkbenchAction>>#probeAllIn:}} lets the monitor probe every work session and waits for the probes, at most the probe timeout, so the steps after it act on fresh facts; {{gtMethod:GtLWorkbenchAction>>#timeout}} bounds my waits (an hour when my plan names none).

The planners that add my subclasses are {{gtClass:GtLStopAllPlanner}}, {{gtClass:GtLDeleteUnusedPlanner}} and {{gtClass:GtLChangeSettingPlanner}}.
"
Class {
	#name : 'GtLWorkbenchAction',
	#superclass : 'GtLAction',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'testing' }
GtLWorkbenchAction class >> isAbstract [
	^ self == GtLWorkbenchAction
]

{ #category : 'running' }
GtLWorkbenchAction >> probeAllIn: aContext [
	"The monitor probes every work session in its own processes; my step waits for them, at most the probe timeout, and a cancel ends the wait."

	| aWorkbench |
	aWorkbench := self workbenchIn: aContext.
	aWorkbench monitor probeAllInBackground.
	aContext
		waitFor: 'the probes of the work sessions'
		until: [ aWorkbench monitor hasProbesInFlight not ]
		timeout: aWorkbench settings probeTimeout
]

{ #category : 'accessing' }
GtLWorkbenchAction >> timeout [
	"My timeoutMilliseconds, or an hour when the plan names none."

	^ (self at: #timeoutMilliseconds)
		ifNil: [ 1 hour ]
		ifNotNil: [ :aNumber | aNumber milliSeconds ]
]

{ #category : 'accessing' }
GtLWorkbenchAction >> workbenchIn: aContext [
	^ aContext environment workbench
]
