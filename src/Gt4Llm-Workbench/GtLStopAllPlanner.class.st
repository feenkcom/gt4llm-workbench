"
I plan Stop all: every live work session is shut down, as children of one operation on the workbench target.

My kind is {{gtMethod:GtLOperationKind class>>#stopAll}}; {{gtClass:GtLStopAll}} holds its rules and texts. My steps:
- the operation in flight of every work session cancelled, waited for and followed by a probe ({{gtClass:GtLCancelWorkSessionOperationsAction}})
- one best-effort Shut down per work session live when I plan, each planned from fresh facts when its step runs and submitted without waiting ({{gtClass:GtLRunWorkSessionChildAction}})
- a second pass that waits for those together, then shuts down the work sessions that came alive meanwhile ({{gtClass:GtLShutdownLiveWorkSessionsAction}})
- a final probe whose output lists what is still busy or alive ({{gtClass:GtLListLiveWorkSessionsAction}})

The request's showsLosses says whether a person will see my plan, from the UI or through the quit policy: then each Shut down step says what it would lose ({{gtMethod:GtLPlanStep>>#beLosing:}}), so the plan needs that confirmation, which {{gtClass:GtLStopAll}} describes. Without it, from a script or the workbench agent, no step shows a loss and a Shut down that would lose work is refused and left running.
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
	"The first pass submits one Shut down per live work session, each in a step of its own, without waiting; the second pass waits for them together, so they run side by side and the longest save bounds the wait, not their sum. Made for a person (the request's showsLosses), each step shows what its Shut down would lose now, so my plan needs the person's confirmation when one loses work, and each Shut down runs only when it loses no more than shown."

	| aWorkbench showsLosses aTimeout aStopAll |
	aWorkbench := self workbenchOf: aFacts.
	showsLosses := aRequest at: 'showsLosses' ifAbsent: [ false ].
	aTimeout := aWorkbench settings stopAllTimeout.
	aStopAll := GtLStopAll workbench: aWorkbench.
	aPlan add: (GtLCancelWorkSessionOperationsAction timeout: aTimeout).
	aStopAll liveWorkSessions
		do: [ :each | 
			| theLosses aText aStep |
			theLosses := showsLosses ifTrue: [ aStopAll lossesOf: each ] ifFalse: [ #() ].
			aStep := aPlan
					add: (GtLRunWorkSessionChildAction
							kind: #shutdown
							of: each
							losing: theLosses
							preview: (aText := aStopAll planTextFor: each)
							timeout: aTimeout
							waits: false).
			aStep
				intent: aText;
				beBestEffort.
			theLosses do: [ :aLoss | aStep beLosing: aLoss ] ].
	(aPlan add: (GtLShutdownLiveWorkSessionsAction timeout: aTimeout)) beBestEffort.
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
