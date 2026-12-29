"
I am the planner of Resume and Terminate of the processes an agent image holds for the user: the process its watchdog interrupted and the restored processes it suspended.

For each kind of held process there is one step, an evaluation in the image ({{gtClass:GtLEvaluateInImageAction}}) that asks its startup or its watchdog to resume or terminate it, then the startup status is read again ({{gtClass:GtLReadStartupStatusAction}}). I refuse while the image holds no process. What it holds is read as the fact heldProcesses, so a plan shown before that changed is stale.

A subclass answers its verb, resume or terminate. The work session's Processes view offers both kinds with its buttons ({{gtMethod:GtLWorkSession>>#gtInterruptedProcessFor:}}), not a menu.
"
Class {
	#name : 'GtLHeldProcessesPlanner',
	#superclass : 'GtLWorkSessionPlanner',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'testing' }
GtLHeldProcessesPlanner class >> isAbstract [
	^ self == GtLHeldProcessesPlanner
]

{ #category : 'planning' }
GtLHeldProcessesPlanner >> addStepsTo: aPlan for: aRequest from: aFacts [
	"The image's startup and its watchdog do it, through image.evaluate; the startup rewrites the startup status, which is read again."

	| theHeld aVerb |
	theHeld := aFacts at: 'heldProcesses'.
	aVerb := self verb.
	(theHeld at: 'interrupted')
		ifTrue: [ aPlan
				add: (GtLEvaluateInImageAction
						label: aVerb capitalized , ' the interrupted process'
						source: self interruptedSource) ].
	(theHeld at: 'suspendedRestored')
		ifNotEmpty: [ :theNames | 
			aPlan
				add: (GtLEvaluateInImageAction
						label: aVerb capitalized , ' the suspended restored processes ' , (', ' join: theNames)
						source: self restoredProcessesSource) ].
	aPlan add: GtLReadStartupStatusAction new.
	^ aPlan
]

{ #category : 'accessing' }
GtLHeldProcessesPlanner >> interruptedSource [
	^ self subclassResponsibility
]

{ #category : 'planning' }
GtLHeldProcessesPlanner >> refusalOf: aRequest from: aFacts [
	"Read from the fact heldProcesses, so it is in the plan's basis."

	| theHeld |
	theHeld := aFacts at: 'heldProcesses'.
	((theHeld at: 'interrupted') or: [ (theHeld at: 'suspendedRestored') notEmpty ])
		ifFalse: [ ^ 'the image holds no process: none interrupted by its watchdog, none restored and suspended' ].
	^ nil
]

{ #category : 'accessing' }
GtLHeldProcessesPlanner >> restoredProcessesSource [
	^ self subclassResponsibility
]

{ #category : 'accessing' }
GtLHeldProcessesPlanner >> verb [
	^ self subclassResponsibility
]
