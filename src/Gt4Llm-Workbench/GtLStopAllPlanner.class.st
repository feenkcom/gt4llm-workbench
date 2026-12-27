"
I plan Stop all: every live work session is shut down, as children of one operation on the workbench target.

My kind is {{gtMethod:GtLOperationKind class>>#stopAll}}; {{gtClass:GtLStopAll}} holds its rules and texts. My steps:
- the operation in flight of every work session cancelled, waited for and followed by a probe ({{gtClass:GtLCancelWorkSessionOperationsAction}})
- one best-effort Shut down per work session live when I plan, each planned from fresh facts when its step runs and submitted without waiting ({{gtClass:GtLRunWorkSessionChildAction}})
- a second pass that waits for those together, then shuts down the work sessions that came alive meanwhile ({{gtClass:GtLShutdownLiveWorkSessionsAction}})
- a final probe whose output lists what is still busy or alive ({{gtClass:GtLListLiveWorkSessionsAction}})

The request's confirmsChildren says whether my confirmation covers each child: true from the UI and at quit; false from the workbench agent, whose Shut downs that would lose work are refused and left running.
"
Class {
	#name : 'GtLStopAllPlanner',
	#superclass : 'GtLWorkbenchPlanner',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'planning' }
GtLStopAllPlanner >> addStepsTo: aPlan for: aRequest from: aFacts [
	"The first pass submits one Shut down per live work session, each in a step of its own, without waiting; the second pass waits for them together, so they run side by side and the longest save bounds the wait, not their sum."

	| aWorkbench isConfirmed aTimeout aStopAll |
	aWorkbench := self workbenchOf: aFacts.
	isConfirmed := aRequest at: 'confirmsChildren' ifAbsent: [ true ].
	aTimeout := aWorkbench settings stopAllTimeout.
	aStopAll := GtLStopAll workbench: aWorkbench.
	aPlan add: (GtLCancelWorkSessionOperationsAction timeout: aTimeout).
	aStopAll liveWorkSessions
		do: [ :each | 
			(aPlan
				add: (GtLRunWorkSessionChildAction
						kind: #shutdown
						of: each
						confirmed: isConfirmed
						preview: (aStopAll planTextFor: each)
						timeout: aTimeout
						waits: false)) beBestEffort ].
	(aPlan
		add: (GtLShutdownLiveWorkSessionsAction confirmed: isConfirmed timeout: aTimeout)) beBestEffort.
	aPlan add: GtLListLiveWorkSessionsAction new.
	^ aPlan
]

{ #category : 'accessing' }
GtLStopAllPlanner >> kindKey [
	^ #stopAll
]

{ #category : 'accessing' }
GtLStopAllPlanner >> label [
	^ 'Stop all'
]
