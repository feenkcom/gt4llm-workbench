"
I test Stop all, which stops every live work session of a workbench and must always work, also at a quit.

Stop all ({{gtClass:GtLStopAll}}, planned by {{gtClass:GtLStopAllPlanner}}) is one operation on the workbench target: it cancels the operations in flight, probes, and runs a Shut down of each live work session as its child, then answers what is left running. The examples run on a memory workbench with fake processes and cover:
- Stop all submits the Shut downs side by side and also shuts down a session that came alive after its plan ({{gtMethod:GtLWorkbenchStopAllExamples>>#stopAllIsOneOperationOnTheWorkbenchWhoseChildrenAreTheShutdowns}})
- its Steps view names each child by its kind and work session, with its times and progress
- it stops a busy, a starting or an unresponsive image and the agent of a crashed one ({{gtMethod:GtLWorkbenchStopAllExamples>>#stopAllStopsAnUnresponsiveImage}})
- it is never refused: it cancels an operation that holds the workbench target and runs beside it, and a second Stop all waits for the first ({{gtMethod:GtLWorkbenchStopAllExamples>>#stopAllRunsBesideAnOperationThatHoldsTheWorkbenchTargetAfterItsCancel}})
- a workbench being disabled admits only the kinds of its quit policy, Stop all and its Shut downs ({{gtMethod:GtLWorkbench class>>#kindsOfTheQuitPolicy}})
- without a confirmation (the workbench agent) a Shut down that loses work is refused and left running, and a confirmed Stop all after it runs its own pass ({{gtMethod:GtLWorkbenchStopAllExamples>>#stopAllConfirmsItsChildrenOnlyWhenItsCallerCan}})
- the blocking form, used by the quit, lets the monitor probe in its own processes and answers what is left ({{gtMethod:GtLWorkbenchStopAllExamples>>#stopAllBlockingAnswersWhatIsLeft}})

{{gtExample:GtLWorkbenchStopAllExamples>>#stopAllWithABusySessionSaysItCancelsThenStopsIt|codeExpanded=false|previewExpanded=true|previewHeight=250}}
"
Class {
	#name : 'GtLWorkbenchStopAllExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Operations',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Operations'
}

{ #category : 'examples - parent' }
GtLWorkbenchStopAllExamples >> aConfirmedStopAllRunsItsOwnPassAfterAnUnconfirmedOne [
	"The workbench agent's Stop all cannot confirm, so it leaves running a work session whose Shut down loses work. The quit's Stop all, asked while that one is in flight, waits for it, then runs its own pass, confirmed, which stops that session: it answers what its own pass left."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-11.2 a confirmed Stop all that follows an unconfirmed one, or one that left work sessions running, runs its own pass and answers what that pass left'>
	| aWorkSession aWorkbench aScheduler aStepped aFirst aSecond |
	aWorkSession := GtLWorkbenchToolsExamples new
			unresponsiveWorkSessionWhoseUnsavedWorkCannotBeRead.
	aWorkbench := aWorkSession workbench.
	aScheduler := aWorkbench environment scheduler.
	aStepped := GtLSteppedScheduler new.
	aWorkbench environment scheduler: aStepped.
	[ aFirst := aWorkbench
			submitWorkbenchPlan: ((GtLStopAll workbench: aWorkbench)
					beWithoutConfirmation;
					yourself) plan ]
		ensure: [ aWorkbench environment scheduler: aScheduler ].
	self assert: aWorkbench stopAllInFlight == aFirst.
	aWorkbench environment
		waiter: (GtLInterleavingWaiter
				clock: aWorkbench environment clock
				atFirstWait: [ aStepped pending remove: aFirst.
					aFirst run ]).
	aSecond := (GtLStopAll workbench: aWorkbench) run.
	self assert: aFirst isEnded.
	self
		assert: ((aFirst outputs at: aFirst plan steps size) at: 'left') asArray
		equals: {aWorkSession id}.
	self assert: aSecond operation ~~ aFirst.
	self assert: aSecond operation isDone description: [ aSecond operation summary ].
	self assert: aSecond left isEmpty.
	self assert: (aWorkSession environment host processes processesOfKind: #image) isEmpty.
	self
		assert: (aWorkbench journal operations
				select: [ :each | each plan kindKey asString = 'stopAll' ]) size
		equals: 2.
	^ aSecond
]

{ #category : 'examples - stop all' }
GtLWorkbenchStopAllExamples >> aSecondStopAllWaitsForTheStopAllThatRunsBeside [
	"Stop all must always work, also when it is asked twice: a first Stop all runs beside a Delete unused that holds the workbench target and never ends; a second one (the quit's) is not refused as busy, it waits for the first and answers what that one left."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-11.2 Stop all is never refused: while another Stop all runs, on the workbench target or beside it, a second Stop all waits for it and answers what it left'>
	| aWorkbench aScheduler aStepped aDelete aFirst aSecond |
	aWorkbench := GtLWorkbenchScripterExamples new workbenchWithTwoSessions.
	aWorkbench settings stopAllTimeout: 100 milliSeconds.
	aScheduler := aWorkbench environment scheduler.
	aStepped := GtLSteppedScheduler new.
	aWorkbench environment scheduler: aStepped.
	[ aDelete := aWorkbench deleteUnusedSince: aWorkbench environment now - 1 day.
	aFirst := aWorkbench
			submitWorkbenchPlan: (GtLStopAll workbench: aWorkbench) plan ]
		ensure: [ aWorkbench environment scheduler: aScheduler ].
	self assert: aFirst target == aWorkbench operationEnvironment stopAllTarget.
	self assert: aWorkbench stopAllInFlight == aFirst.
	aWorkbench environment
		waiter: (GtLInterleavingWaiter
				clock: aWorkbench environment clock
				atFirstWait: [ aStepped pending remove: aFirst.
					aFirst run ]).
	aSecond := (GtLStopAll workbench: aWorkbench) run.
	self assert: aSecond operation == aFirst.
	self assert: aFirst isDone description: [ aFirst summary ].
	self assert: aSecond left isEmpty.
	self
		assert: (aWorkbench workSessions
				allSatisfy: [ :each | each status state = GtLWorkSessionState stopped ]).
	self
		assert: (aWorkbench journal operations
				select: [ :each | each plan kindKey asString = 'stopAll' ]) size
		equals: 1.
	self assert: aDelete isEnded not.
	aDelete cancel.
	aStepped runNext.
	self assert: aDelete isEnded.
	^ aSecond
]

{ #category : 'examples - parent' }
GtLWorkbenchStopAllExamples >> aWorkbenchBeingDisabledAdmitsStopAllAndRefusesItsOtherOperations [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-11.2 agent-workbench/rule-11 while a workbench image is being disabled it admits only its quit policy: Stop all and the shutdowns it runs; another operation of the workbench, such as Delete unused, is refused with the reason'>
	| aWorkSession aWorkbench theLeft aDelete |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkbench := aWorkSession workbench.
	aWorkbench beginDeactivation.
	theLeft := aWorkbench stopAllBlocking.
	self assert: theLeft isEmpty.
	self assert: aWorkSession status state equals: GtLWorkSessionState stopped.
	aDelete := aWorkbench deleteUnusedSince: aWorkbench environment now + 1 hour.
	self assert: aDelete isRefused.
	self assert: aDelete reason equals: aWorkbench deactivatingReason.
	self assert: aWorkSession directory exists.
	aWorkbench liftDeactivation.
	^ theLeft
]

{ #category : 'examples - parent' }
GtLWorkbenchStopAllExamples >> stopAllAndTheQuitCancelTheWorkbenchOperationInFlight [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-11.2 agent-workbench/rule-11 an operation that holds the workbench target, such as Delete unused, is cancelled first by Stop all and by the cancel of a quit, as the operations of the work sessions are'>
	| aWorkSession aWorkbench aScheduler aStepped aDelete aSecondDelete aStopAll |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aWorkbench := aWorkSession workbench.
	aWorkbench settings stopAllTimeout: 100 milliSeconds.
	aScheduler := aWorkbench environment scheduler.
	aStepped := GtLSteppedScheduler new.
	aWorkbench environment scheduler: aStepped.
	[ aDelete := aWorkbench deleteUnusedSince: aWorkbench environment now - 1 day ]
		ensure: [ aWorkbench environment scheduler: aScheduler ].
	self assert: aWorkbench workbenchOperationInFlight == aDelete.
	(GtLWorkbenchActivation
		workbench: aWorkbench
		imageDirectory: aWorkbench layout root) cancelRunningOperations.
	self assert: aDelete isCancelRequested.
	aStepped runNext.
	self assert: aDelete isEnded.
	self assert: aWorkbench workbenchOperationInFlight isNil.
	aWorkbench environment scheduler: aStepped.
	[ aSecondDelete := aWorkbench
			deleteUnusedSince: aWorkbench environment now - 1 day ]
		ensure: [ aWorkbench environment scheduler: aScheduler ].
	aStopAll := (GtLStopAll workbench: aWorkbench) run.
	self assert: aSecondDelete isCancelRequested.
	aStepped runNext.
	self assert: aSecondDelete isEnded.
	self assert: aWorkSession directory exists.
	^ aStopAll
]

{ #category : 'examples' }
GtLWorkbenchStopAllExamples >> stopAllBlockingAnswersWhatIsLeft [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-11.2 agent-workbench/client-13.3 Stop all (blocking, also the quit policy) is one object for every entry point: it cancels the operations in flight, shuts down every live work session and answers what is left, here the work session whose cancelled operation never ended'>
	| aWorkbench aBusy aRunning aScheduler theLeft |
	aWorkbench := GtLWorkbenchScripterExamples new workbenchWithTwoSessions.
	aWorkbench settings stopAllTimeout: 300 milliSeconds.
	aBusy := aWorkbench workSessions first.
	aRunning := aWorkbench workSessions last.
	aScheduler := aWorkbench environment scheduler.
	aWorkbench environment scheduler: GtLSteppedScheduler new.
	[ aBusy stopAgent ] ensure: [ aWorkbench environment scheduler: aScheduler ].
	self assert: aBusy queue current notNil.
	theLeft := aWorkbench stopAllBlocking.
	self assert: theLeft asArray equals: {aBusy}.
	self assert: aBusy queue current isCancelRequested.
	self assert: aRunning status state equals: GtLWorkSessionState stopped.
	^ theLeft
]

{ #category : 'examples' }
GtLWorkbenchStopAllExamples >> stopAllBlockingProbesInTheMonitor [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-11 stop all (blocking) has the monitor probe in its own background processes, never in the caller, before it shuts down; it still stops a running work session'>
	| aWorkSession aWorkbench aScheduler theNames aProbe |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkbench := aWorkSession workbench.
	aScheduler := GtLRecordingScheduler new.
	aWorkbench environment scheduler: aScheduler.
	aWorkbench stopAllBlocking.
	theNames := aScheduler processNames.
	aProbe := 'GtL probe ' , aWorkSession name.
	self assert: theNames first equals: 'GtL operation Stop all'.
	self assert: (theNames includes: aProbe).
	self
		assert: (theNames indexOf: aProbe) < (theNames indexOf: 'GtL operation Shut down').
	self assert: aWorkSession status state equals: GtLWorkSessionState stopped.
	self assert: aWorkSession imageProcess isNil.
	^ aWorkSession
]

{ #category : 'examples - parent' }
GtLWorkbenchStopAllExamples >> stopAllConfirmsItsChildrenOnlyWhenItsCallerCan [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-22 agent-workbench/client-11.2 Stop all''s request says whether it confirms its children: without a confirmation (the workbench agent) a Shut down that loses work is refused and left running, and the second pass does not try it again and says so; from the UI and at quit the same Shut down runs'>
	| aWorkSession aWorkbench aStopAll anOperation theRefused aConfirmed |
	aWorkSession := GtLWorkbenchToolsExamples new
			unresponsiveWorkSessionWhoseUnsavedWorkCannotBeRead.
	aWorkbench := aWorkSession workbench.
	aStopAll := (GtLStopAll workbench: aWorkbench)
			beWithoutConfirmation;
			run.
	anOperation := aStopAll operation.
	self assert: (anOperation plan request at: 'confirmsChildren') equals: false.
	self assert: anOperation isDone description: [ anOperation summary ].
	theRefused := aWorkSession queue history
			select: [ :each | each parentId = anOperation id ].
	self assert: theRefused size equals: 1.
	self assert: theRefused first isRefused.
	self
		assert: (theRefused first summary
				beginsWith: 'Shut down refused: Shut down needs a confirmation in the workbench').
	self assert: (aStopAll left includes: aWorkSession).
	self
		assert: (anOperation stepRuns
				detect: [ :each | each label = 'Shut down the work sessions still live' ])
				why
		equals: 'none to shut down: refused in the first pass ' , aWorkSession title.
	self
		assert: (aWorkSession environment host processes processesOfKind: #image) size
		equals: 1.
	aConfirmed := (GtLStopAll workbench: aWorkbench) run.
	self assert: (aConfirmed operation plan request at: 'confirmsChildren').
	self assert: aConfirmed operations size equals: 1.
	self assert: aConfirmed operations first isRefused not.
	self
		assert: aConfirmed operations first parentId
		equals: aConfirmed operation id.
	self
		assert: (aWorkSession environment host processes processesOfKind: #image) isEmpty.
	^ aStopAll
]

{ #category : 'examples - parent' }
GtLWorkbenchStopAllExamples >> stopAllIsOneOperationOnTheWorkbenchWhoseChildrenAreTheShutdowns [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-11.2 agent-workbench/client-13.3 Stop all is one operation on the workbench target, journaled in the root journal: it cancels the operations in flight and probes, runs a Shut down of each live work session as its child (planned from fresh facts when its step runs, linked by parent and cause), shuts down what came alive meanwhile and lists what is left'>
	| aWorkbench aStopAll anOperation theChildren |
	aWorkbench := GtLWorkbenchScripterExamples new workbenchWithTwoSessions.
	aStopAll := (GtLStopAll workbench: aWorkbench) run.
	anOperation := aStopAll operation.
	self assert: anOperation isDone description: [ anOperation summary ].
	self
		assert: anOperation target == aWorkbench operationEnvironment workbenchTarget.
	self assert: anOperation plan kindKey equals: #stopAll.
	self
		assert: (anOperation plan steps collect: [ :each | each action class jsonType ]) asArray
		equals: #('workbench.cancelOperations' 'workbench.runChild' 'workbench.runChild' 'workbench.shutdownLiveWorkSessions' 'workbench.listLiveWorkSessions').
	self
		assert: (anOperation plan steps second action label beginsWith: 'Shut down ')
		description: [ anOperation plan steps second action label ].
	self
		assert: (anOperation plan steps allButFirst first: 3)
		equals: ((anOperation plan steps allButFirst first: 3)
				select: [ :each | each isBestEffort ]).
	theChildren := aStopAll operations.
	self assert: theChildren size equals: 2.
	self
		assert: (theChildren
				allSatisfy: [ :each | 
					each isDone
						and: [ each kindKey = #shutdown
								and: [ each parentId = anOperation id and: [ each causeId = anOperation id ] ] ] ]).
	self
		assert: (aWorkbench layout journalFile contents lines
				anySatisfy: [ :each | each includesSubstring: anOperation id ]).
	self assert: aStopAll left isEmpty.
	self
		assert: (aWorkbench workSessions
				allSatisfy: [ :each | each status state = GtLWorkSessionState stopped ]).
	^ aStopAll
]

{ #category : 'examples' }
GtLWorkbenchStopAllExamples >> stopAllOfAWorkbenchMadeAgainOnItsRootRuns [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-3 a workbench made again on its root in the same VM session (the image''s workbench moved to another root and back) gives its operations other ids than the ones the root''s journals hold, so its Stop all is not refused as already submitted'>
	| aWorkSession aFirst aSecond aStopAll theFirstIds theStopAlls |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aFirst := aWorkSession workbench.
	self assert: aFirst lease acquire.
	self assert: aFirst stopAllBlocking isEmpty.
	theFirstIds := aFirst journal operations collect: [ :each | each id ].
	self assert: theFirstIds notEmpty.
	aFirst lease release.
	aSecond := GtLWorkbench
			root: aFirst layout root
			environment: aFirst environment.
	self assert: aSecond lease acquire.
	aSecond refresh.
	self assert: aSecond operationVmSession equals: aFirst operationVmSession.
	self assert: aSecond stopAllBlocking isEmpty.
	theStopAlls := aSecond operationEnvironment workbenchTarget operations
			select: [ :each | each plan kindKey = #stopAll ].
	self assert: theStopAlls size equals: 2.
	aStopAll := theStopAlls last.
	self assert: aStopAll isRefused not.
	self assert: (theFirstIds includes: aStopAll id) not.
	self
		assert: (aSecond workSessionNamed: aWorkSession name) status state
		equals: GtLWorkSessionState stopped.
	^ aStopAll
]

{ #category : 'examples - parent' }
GtLWorkbenchStopAllExamples >> stopAllRunsBesideAnOperationThatHoldsTheWorkbenchTargetAfterItsCancel [
	"Stop all must always work: an operation that holds the workbench target (here a Delete unused that never runs, so it never ends) is cancelled and waited for, at most the Stop all timeout; then Stop all runs beside it, on a target of its own journaled in the root journal, and shuts the work sessions down."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-11.2 Stop all is never refused because another operation holds the workbench target: it cancels it, and runs beside it when it has not ended within the Stop all timeout'>
	| aWorkbench aScheduler aStepped aDelete aStopAll |
	aWorkbench := GtLWorkbenchScripterExamples new workbenchWithTwoSessions.
	aWorkbench settings stopAllTimeout: 100 milliSeconds.
	aScheduler := aWorkbench environment scheduler.
	aStepped := GtLSteppedScheduler new.
	aWorkbench environment scheduler: aStepped.
	[ aDelete := aWorkbench deleteUnusedSince: aWorkbench environment now - 1 day ]
		ensure: [ aWorkbench environment scheduler: aScheduler ].
	self assert: aWorkbench workbenchOperationInFlight == aDelete.
	aStopAll := (GtLStopAll workbench: aWorkbench) run.
	self assert: aDelete isCancelRequested.
	self assert: aDelete isEnded not.
	self
		assert: aStopAll operation isDone
		description: [ aStopAll operation summary ].
	self
		assert: aStopAll operation target == aWorkbench operationEnvironment stopAllTarget.
	self assert: aStopAll left isEmpty.
	self
		assert: (aWorkbench workSessions
				allSatisfy: [ :each | each status state = GtLWorkSessionState stopped ]).
	self
		assert: ((aWorkbench journal operationAt: aStopAll operation id)
				ifNotNil: [ :each | each state ])
		equals: #done.
	aStepped runNext.
	self assert: aDelete isEnded.
	^ aStopAll
]

{ #category : 'examples - parent' }
GtLWorkbenchStopAllExamples >> stopAllShutsDownAWorkSessionThatCameAliveAfterItsPlan [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-11.2 Stop all''s second pass shuts down a work session that came alive after its plan was made'>
	| aWorkSession aWorkbench aPlan anOperation theChildren |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aWorkbench := aWorkSession workbench.
	aPlan := (GtLStopAll workbench: aWorkbench) plan.
	self
		assert: (aPlan steps collect: [ :each | each action class jsonType ]) asArray
		equals: #('workbench.cancelOperations' 'workbench.shutdownLiveWorkSessions' 'workbench.listLiveWorkSessions').
	self assert: aWorkSession startImage isDone.
	anOperation := aWorkbench submitWorkbenchPlan: aPlan.
	self assert: anOperation isDone description: [ anOperation summary ].
	theChildren := aWorkbench childOperationsOf: anOperation.
	self assert: theChildren size equals: 1.
	self
		assert: theChildren first isDone
		description: [ theChildren first summary ].
	self assert: theChildren first workSession == aWorkSession.
	self assert: aWorkSession status state equals: GtLWorkSessionState stopped.
	^ anOperation
]

{ #category : 'examples - stop all' }
GtLWorkbenchStopAllExamples >> stopAllStopsAStartingImage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-11.2 agent-workbench/rule-8 stop all (blocking) also stops an image that never reported ready, found from the installation lock the workbench image wrote for this work session'>
	| aWorkSession aProcessService aStopAll |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aProcessService := aWorkSession environment host processes.
	aProcessService imageBehavior: #neverReady.
	aWorkSession imageController
		lockInstallationFor: (aProcessService spawnDetached: aWorkSession imageCommand).
	aStopAll := (GtLStopAll workbench: aWorkSession workbench) run.
	self assert: aStopAll operations size equals: 1.
	self
		assert: aStopAll operations first isDone
		description: [ aStopAll operations first summary ].
	self assert: (aProcessService processesOfKind: #image) isEmpty.
	self assert: aStopAll left isEmpty.
	^ aStopAll
]

{ #category : 'examples - stop all' }
GtLWorkbenchStopAllExamples >> stopAllStopsAnUnresponsiveImage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-11.2 agent-workbench/rule-7 stop all (blocking) also stops an unresponsive image: the channel quit fails, TERM, then KILL after the terminate timeout'>
	| aWorkSession aProcessService aStopAll |
	aWorkSession := GtLWorkbenchExamples new unresponsiveImage.
	aProcessService := aWorkSession environment host processes.
	self assert: (aProcessService processesOfKind: #image) size equals: 1.
	aStopAll := (GtLStopAll workbench: aWorkSession workbench) run.
	self assert: aStopAll operations size equals: 1.
	self
		assert: aStopAll operations first isDone
		description: [ aStopAll operations first summary ].
	self assert: (aProcessService processesOfKind: #image) isEmpty.
	self assert: aStopAll left isEmpty.
	^ aStopAll
]

{ #category : 'examples - stop all' }
GtLWorkbenchStopAllExamples >> stopAllStopsTheAgentOfACrashedImage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-11.2 agent-workbench/client-6.6 stop all (blocking) also stops the agent of a crashed image'>
	| aWorkSession aProcessService aStopAll |
	aWorkSession := GtLWorkbenchExamples new crashedImageWithLiveAgent.
	aProcessService := aWorkSession environment host processes.
	self assert: (aProcessService processesOfKind: #agent) size equals: 1.
	aStopAll := (GtLStopAll workbench: aWorkSession workbench) run.
	self assert: aStopAll operations size equals: 1.
	self
		assert: aStopAll operations first isDone
		description: [ aStopAll operations first summary ].
	self assert: (aProcessService processesOfKind: #agent) isEmpty.
	self assert: aStopAll left isEmpty.
	self assert: aWorkSession status state equals: GtLWorkSessionState stopped.
	^ aStopAll
]

{ #category : 'examples - parent' }
GtLWorkbenchStopAllExamples >> stopAllSubmitsEveryShutdownBeforeItWaitsForThem [
	"The first pass submits the Shut down of each live work session in a step of its own and goes on without waiting, so the Shut downs run side by side; the next step waits for them together. Here the scheduler keeps them pending: both are submitted, both steps are done, and the wait, bounded by the Stop all timeout, cancels them."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-11.2 Stop all shuts the live work sessions down side by side: the wait at quit is about the longest save, not the sum of the saves'>
	| aWorkbench aStepped anOperation theFirstPass |
	aWorkbench := GtLWorkbenchScripterExamples new workbenchWithTwoSessions.
	aWorkbench settings stopAllTimeout: 100 milliSeconds.
	aStepped := GtLSteppedScheduler new.
	aWorkbench environment scheduler: aStepped.
	anOperation := aWorkbench
			submitWorkbenchPlan: (GtLStopAll workbench: aWorkbench) plan.
	aStepped runNext.
	self assert: anOperation isEnded.
	theFirstPass := anOperation stepRuns copyFrom: 2 to: 3.
	self
		assert: (theFirstPass collect: [ :each | each state ]) asArray
		equals: #(#done #done).
	self
		assert: (theFirstPass allSatisfy: [ :each | each message beginsWith: 'runs ' ]).
	self assert: aStepped pending size equals: 2.
	self assert: (aStepped pending allSatisfy: [ :each | each isCancelRequested ]).
	self
		assert: (aWorkbench childOperationsOf: anOperation) asSet
		equals: aStepped pending asSet.
	^ anOperation
]

{ #category : 'examples - stop all' }
GtLWorkbenchStopAllExamples >> stopAllWaitsOnceForSeveralBusyWorkSessions [
	"Each work session is busy with an operation that ignores its cancel. Stop all's first step waits for the cancelled operations together, at most the Stop all timeout; its first pass then waits for no work session in turn, so the wait does not grow with the number of busy work sessions, and run answers once its operation ended, within timeoutOf:."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-11.2 Stop all waits once for the operations it cancels, not once per busy work session, and answers once its operation ended'>
	| aWorkbench aScheduler aStepped theBusy aStart aStopAll theSteps anElapsed |
	aWorkbench := GtLWorkbenchScripterExamples new workbenchWithTwoSessions.
	aWorkbench settings stopAllTimeout: 300 milliSeconds.
	aScheduler := aWorkbench environment scheduler.
	aStepped := GtLSteppedScheduler new.
	aWorkbench environment scheduler: aStepped.
	[ theBusy := aWorkbench workSessions collect: [ :each | each stopAgent ] ]
		ensure: [ aWorkbench environment scheduler: aScheduler ].
	aStart := aWorkbench environment now.
	aStopAll := (GtLStopAll workbench: aWorkbench) run.
	anElapsed := aWorkbench environment now - aStart.
	self assert: aStopAll operation isEnded.
	self
		assert: aStopAll operation isDone
		description: [ aStopAll operation summary ].
	self
		assert: anElapsed < (aWorkbench settings stopAllTimeout * 2)
		description: [ 'waited ' , anElapsed printString ].
	theSteps := aStopAll operation stepRuns.
	self
		assert: ((theSteps copyFrom: 2 to: 3) collect: [ :each | each message ]) asArray
		equals: #('Fix the debugger is still busy with Stop agent: the second pass shuts it down once it ended' 'Review the parser is still busy with Stop agent: the second pass shuts it down once it ended').
	self
		assert: (theSteps at: 4) message
		equals: 'none to shut down: still busy Fix the debugger, Review the parser'.
	self
		assert: (aStopAll left collect: [ :each | each title ]) asArray
		equals: #('Fix the debugger' 'Review the parser').
	theBusy do: [ :each | each cancel ].
	[ aStepped pending isEmpty ] whileFalse: [ aStepped runNext ].
	^ aStopAll
]

{ #category : 'examples - stop all' }
GtLWorkbenchStopAllExamples >> stopAllWithABusySessionSaysItCancelsThenStopsIt [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-11.2 agent-workbench/client-13.3 Stop all from the workbench menu, with an operation in flight on a session (stepped scheduler), says in its plan that it cancels that operation and then shuts the session down; after its Run no image or agent process is alive and nothing is left running'>
	| aWorkbench aBusy aScheduler aStepped anInFlight aStopAll theTexts aProcessService |
	aWorkbench := GtLWorkbenchScripterExamples new workbenchWithTwoSessions.
	aWorkbench settings stopAllTimeout: 300 milliSeconds.
	aProcessService := aWorkbench environment host processes.
	aBusy := aWorkbench workSessions first.
	aScheduler := aWorkbench environment scheduler.
	aStepped := GtLSteppedScheduler new.
	aWorkbench environment scheduler: aStepped.
	[ anInFlight := aBusy stopAgent ]
		ensure: [ aWorkbench environment scheduler: aScheduler ].
	self assert: aBusy queue current == anInFlight.
	aStopAll := GtLStopAll workbench: aWorkbench.
	self assert: aStopAll isPlan.
	theTexts := aWorkbench workSessions
			collect: [ :each | aStopAll planTextFor: each ].
	self assert: theTexts first equals: 'cancels Stop agent, then shuts it down'.
	self assert: (theTexts last includesSubstring: 'Stop agent').
	aBusy announcer
		when: GtLWorkSessionChanged
		do: [ :anAnnouncement | 
			(anInFlight isCancelRequested and: [ aStepped pending includes: anInFlight ])
				ifTrue: [ aStepped runNext ] ]
		for: self.
	[ aStopAll runInBackground ] ensure: [ aBusy announcer unsubscribe: self ].
	self assert: anInFlight isCancelled description: [ anInFlight summary ].
	self assert: aStopAll isPlan not.
	self assert: aStopAll left isEmpty.
	self
		assert: (aWorkbench workSessions
				allSatisfy: [ :each | each status state = GtLWorkSessionState stopped ]).
	self assert: (aProcessService processesOfKind: #image) isEmpty.
	self assert: (aProcessService processesOfKind: #agent) isEmpty.
	^ aStopAll
]

{ #category : 'examples' }
GtLWorkbenchStopAllExamples >> stopAllsStepsViewShowsTimesProgressAndEachChildByKindAndSession [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-11.2 Stop all''s Steps view shows, as a work session''s does, when each step started, how long it took and how far it got, and names each child operation by its kind and its work session, not by its id; Check now asks a step''s check again'>
	| aStopAll aView theRuns aChildRun aChild |
	aStopAll := self
			stopAllIsOneOperationOnTheWorkbenchWhoseChildrenAreTheShutdowns.
	aView := aStopAll operation gtStepsFor: GtPhlowEmptyView new.
	self
		assert: (aView columns collect: [ :each | each title asString ]) asArray
		equals: #('#' 'Step' 'State' 'Started' 'Duration' 'Progress' 'Why' 'Undo').
	theRuns := aView itemsProviderComputation value.
	self assert: (theRuns allSatisfy: [ :each | each startedText notEmpty ]).
	self assert: (theRuns allSatisfy: [ :each | each durationText notEmpty ]).
	aChildRun := theRuns second.
	aChild := aStopAll operations
			detect: [ :each | each id = (aChildRun outputs at: 'childOperation') ].
	self
		assert: aChildRun progressText
		equals: aChild stepRuns size printString , ' / ' , aChild stepRuns size printString
				, ' steps'.
	self
		assert: (aChildRun planStep action childTextOf: aChild)
		equals: 'Shut down of ' , (aChildRun planStep action at: #title).
	self assert: (aChildRun why includesSubstring: aChild id) not.
	self assert: aChildRun checkNow notNil.
	^ aView
]
