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

{ #category : 'examples - confirmation' }
GtLWorkbenchStopAllExamples >> aChildThatWouldLoseMoreThanItsParentShowedIsRefused [
	"A child of Stop all is confirmed only for what its parent's step showed (GtLLoss: what is lost, of which work session and image process). A Shut down whose fresh plan loses work the step did not show is refused before its submit, by the rule confirmation, with what it would lose beyond that: also the same work of another image process. The same loss told with other words is the same, so the child runs with the digest of its own plan."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-22 a child that loses work runs only when its parent''s plan showed that loss to the person who confirmed it'>
	| aWorkSession aWorkbench aParent theLosses aLoss anotherImage aRefused aRefusedForAnother aRun |
	aWorkSession := GtLWorkbenchMcpToolsExamples new
			unresponsiveWorkSessionWhoseUnsavedWorkCannotBeRead.
	aWorkbench := aWorkSession workbench.
	aParent := aWorkbench
			change: (GtLWorkbenchSettings named: #probeTimeout ifNone: [ nil ])
			to: '7'.
	theLosses := (GtLStopAll workbench: aWorkbench) lossesOf: aWorkSession.
	self assert: theLosses size equals: 1.
	aLoss := theLosses first.
	aRefused := aWorkSession
			submitChild: #shutdown
			of: aParent
			losingAtMost: {GtLLoss text: 'something else'}.
	self assert: aRefused isRefused.
	self assert: aRefused refusingRuleName equals: 'confirmation'.
	self
		assert: aRefused refusalReason
		equals: 'Shut down needs a confirmation: it would now lose ' , aLoss text
				, ', which the plan of ' , aParent label , ' did not show'.
	anotherImage := GtLLoss
			what: aLoss what
			of: aLoss targetId
			process: (GtLProcessIdentity pid: aLoss pid + 1 startTime: aLoss startTime)
			text: aLoss text.
	aRefusedForAnother := aWorkSession
			submitChild: #shutdown
			of: aParent
			losingAtMost: {anotherImage}.
	self assert: aRefusedForAnother isRefused.
	aRun := aWorkSession
			submitChild: #shutdown
			of: aParent
			losingAtMost: {GtLLoss
						what: aLoss what
						of: aLoss targetId
						process: (GtLProcessIdentity pid: aLoss pid startTime: aLoss startTime)
						text: 'its unsaved work, told otherwise'}.
	self assert: aRun isRefused not description: [ aRun summary ].
	self assert: aRun parentId equals: aParent id.
	^ aRefused
]

{ #category : 'examples - confirmation' }
GtLWorkbenchStopAllExamples >> aConfirmedStopAllRunsItsOwnPassAfterAnUnconfirmedOne [
	"The workbench agent's Stop all cannot confirm, so it leaves running a work session whose Shut down loses work. A person who confirms Stop all while that one is in flight waits for it, then runs an own pass, confirmed by the plan the person was shown, which still loses only what that plan showed: it stops that session and answers what its own pass left."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-11.2 a confirmed Stop all that follows an unconfirmed one, or one that left work sessions running, runs its own pass and answers what that pass left'>
	| aWorkSession aWorkbench aScheduler aStepped aFirst aSecond |
	aWorkSession := GtLWorkbenchMcpToolsExamples new
			unresponsiveWorkSessionWhoseUnsavedWorkCannotBeRead.
	aWorkbench := aWorkSession workbench.
	aScheduler := aWorkbench system scheduler.
	aStepped := GtLSteppedScheduler new.
	aWorkbench system scheduler: aStepped.
	[ aFirst := aWorkbench
			submitWorkbenchPlan: ((GtLStopAll workbench: aWorkbench)
					beWithoutConfirmation;
					yourself) plan ] ensure: [ aWorkbench system scheduler: aScheduler ].
	self assert: aWorkbench stopAllInFlight == aFirst.
	aSecond := GtLStopAll workbench: aWorkbench.
	self assert: aSecond shownPlan needsConfirmation.
	aWorkbench system
		poller: (GtLInterleavingConditionPoller
				clock: aWorkbench system clock
				atFirstWait: [ aStepped pending remove: aFirst.
					aFirst run ]).
	aSecond
		confirm: aSecond shownPlan;
		run.
	self assert: aFirst isEnded.
	self
		assert: ((aFirst outputsOfStep: aFirst plan steps size) at: 'left') asArray
		equals: {aWorkSession id}.
	self assert: aSecond operation ~~ aFirst.
	self
		assert: aSecond operation isDone
		description: [ aSecond operation summary ].
	self assert: aSecond left isEmpty.
	self
		assert: (aWorkSession system host processes processesOfKind: #image) isEmpty.
	self
		assert: (aWorkbench journal operations
				select: [ :each | each plan kindKey asString = 'stopAll' ]) size
		equals: 2.
	^ aSecond
]

{ #category : 'examples - confirmation' }
GtLWorkbenchStopAllExamples >> aPersonsStopAllRunsAfterAWorkSessionBecameBusy [
	"A person confirms Stop all while a work session is idle; before Run it becomes busy. The plan Stop all makes at Run says something else for that session (it cancels its operation first), but it loses what the plan shown showed, no more, so it runs under that confirmation: it cancels the operation and stops the session."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-22 a person''s confirmed Stop all runs when the plan it makes at Run loses no more than the plan shown'>
	| aWorkSession aWorkbench aStopAll aScheduler aStepped aBusy |
	aWorkSession := GtLWorkbenchMcpToolsExamples new
			unresponsiveWorkSessionWhoseUnsavedWorkCannotBeRead.
	aWorkbench := aWorkSession workbench.
	aStopAll := GtLStopAll workbench: aWorkbench.
	self assert: aStopAll shownPlan needsConfirmation.
	aScheduler := aWorkbench system scheduler.
	aStepped := GtLSteppedScheduler new.
	aWorkbench system scheduler: aStepped.
	[ aBusy := GtLExampleStepsPlanner
			submit: #refreshConfiguration
			in: aWorkSession
			steps: [ :aPlanner | aPlanner addStep: 'Render' do: [ :aStep | aStep message: 'rendered' ] ] ]
		ensure: [ aWorkbench system scheduler: aScheduler ].
	self assert: aWorkSession isBusy.
	self assert: aStopAll plan digest ~= aStopAll shownPlan digest.
	self assert: aStopAll plan losses equals: aStopAll shownPlan losses.
	aWorkbench system
		poller: (GtLInterleavingConditionPoller
				clock: aWorkbench system clock
				atFirstWait: [ aStepped pending remove: aBusy.
					aBusy run ]).
	aStopAll
		confirm: aStopAll shownPlan;
		run.
	self
		assert: aStopAll operation isDone
		description: [ aStopAll operation summary ].
	self assert: aBusy isCancelled.
	self assert: aStopAll left isEmpty.
	self
		assert: (aWorkSession system host processes processesOfKind: #image) isEmpty.
	^ aStopAll
]

{ #category : 'examples - confirmation' }
GtLWorkbenchStopAllExamples >> aPersonsStopAllThatWouldLoseMoreIsRefusedAndOffersRunAgain [
	"A person confirms Stop all while the work session's unsaved work can still be kept; before Run that work becomes unreadable, so the plan Stop all makes at Run would lose it, which the plan shown did not show. It is refused, by the rule confirmation, naming that loss, and nothing is stopped; its Plan view then shows the plan of now, with Run again, which runs."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-22 a person''s confirmed Stop all that would lose more than the plan shown is refused naming what more, and offers Run again'>
	| aWorkSession aWorkbench aStopAll aStores |
	aWorkSession := GtLWorkbenchExamples new unresponsiveImage.
	aWorkbench := aWorkSession workbench.
	aStopAll := GtLStopAll workbench: aWorkbench.
	self assert: aStopAll shownPlan losses isEmpty.
	aStopAll confirm: aStopAll shownPlan.
	(GtLEpiceaBaseline
		vmSessionId: 'vm-3'
		head: 'Pharo-vm3:''1'''
		at: aWorkSession now) writeIn: aWorkSession directory.
	aStores := aWorkSession installation directory / 'pharo-local'
			/ 'ombu-sessions'.
	aStores parent ensureCreateDirectory.
	aStores ensureDeleteAll.
	aStores
		writeStreamDo: [ :aStream | aStream nextPutAll: 'a file where the Epicea stores should be' ].
	aStopAll run.
	self assert: aStopAll operation isRefused.
	self assert: aStopAll operation refusingRuleName equals: 'confirmation'.
	self
		assert: aStopAll operation reason
		equals: 'Stop all needs a confirmation: it would now lose the unsaved work of the image of '
				, aWorkSession title , ' (pid '
				, (aWorkSession system host processes processesOfKind: #image) first pid
						printString , '), which the plan confirmed did not show'.
	self
		assert: (aWorkSession system host processes processesOfKind: #image) size
		equals: 1.
	self assert: aStopAll isPlan.
	self assert: aStopAll shownPlan losses size equals: 1.
	aStopAll
		confirm: aStopAll shownPlan;
		run.
	self
		assert: aStopAll operation isDone
		description: [ aStopAll operation summary ].
	self
		assert: (aWorkSession system host processes processesOfKind: #image) isEmpty.
	^ aStopAll
]

{ #category : 'examples' }
GtLWorkbenchStopAllExamples >> aRefusedStopAllRunFromItsPaneShowsTheRefusalAndRunAgain [
	"In the inspector, Run of a Stop all whose plan of now would lose more than the plan shown: the pane updates at the click (it runs) and again once the background run was refused, so it shows the refusal and offers Run again."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-22 a person''s confirmed Stop all that would lose more than the plan shown is refused naming what more, and offers Run again'>
	| aWorkSession aWorkbench aStopAll aStores aScheduler aScripter |
	aWorkSession := GtLWorkbenchExamples new unresponsiveImage.
	aWorkbench := aWorkSession workbench.
	aStopAll := GtLStopAll workbench: aWorkbench.
	self assert: aStopAll shownPlan losses isEmpty.
	(GtLEpiceaBaseline
		vmSessionId: 'vm-3'
		head: 'Pharo-vm3:''1'''
		at: aWorkSession now) writeIn: aWorkSession directory.
	aStores := aWorkSession installation directory / 'pharo-local'
			/ 'ombu-sessions'.
	aStores parent ensureCreateDirectory.
	aStores ensureDeleteAll.
	aStores
		writeStreamDo: [ :aStream | aStream nextPutAll: 'a file where the Epicea stores should be' ].
	aWorkbench system scheduler: (aScheduler := GtLSteppedScheduler new).
	aScripter := GtLWorkbenchScripterExamples new
			scripterOn: (GtInspectorTool forObject: aStopAll)
			model: aWorkbench.
	aScripter pulseUntilReady.
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Run Stop all';
				id: #'run-stop-all' ].
	aScripter pulseUntilReady.
	self assert: (aScripter element query // #'run-stop-all') isEmpty.
	[ aScheduler pending isEmpty ] whileFalse: [ aScheduler runNext ].
	aScripter pulseUntilReady.
	self assert: aStopAll operation isRefused.
	self assert: (aScripter element query // #'run-stop-all') isNotEmpty.
	self
		assert: ((aScripter element query // BrTab) all
				anySatisfy: [ :each | each label asString = 'Refused' ]).
	^ aStopAll
]

{ #category : 'examples - stop all' }
GtLWorkbenchStopAllExamples >> aSecondStopAllWaitsForTheStopAllThatRunsBeside [
	"Stop all must always work, also when it is asked twice: a first Stop all runs beside a Delete unused that holds the workbench target and never ends; a second one (the quit's) is not refused as busy, it waits for the first and answers what that one left."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-11.2 Stop all is never refused: while another Stop all runs, on the workbench target or beside it, a second Stop all waits for it and answers what it left'>
	| aWorkbench aScheduler aStepped aDelete aFirst aSecond |
	aWorkbench := GtLWorkbenchScripterExamples new workbenchWithTwoSessions.
	aWorkbench settings at: #stopAllTimeout put: 100 milliSeconds.
	aScheduler := aWorkbench system scheduler.
	aStepped := GtLSteppedScheduler new.
	aWorkbench system scheduler: aStepped.
	[ aDelete := aWorkbench deleteUnusedSince: aWorkbench system now - 1 day.
	aFirst := aWorkbench
			submitWorkbenchPlan: (GtLStopAll workbench: aWorkbench) plan ]
		ensure: [ aWorkbench system scheduler: aScheduler ].
	self assert: aFirst target == aWorkbench operationEnvironment stopAllTarget.
	self assert: aWorkbench stopAllInFlight == aFirst.
	aWorkbench system
		poller: (GtLInterleavingConditionPoller
				clock: aWorkbench system clock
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
	aDelete := aWorkbench deleteUnusedSince: aWorkbench system now + 1 hour.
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
	aWorkbench settings at: #stopAllTimeout put: 100 milliSeconds.
	aScheduler := aWorkbench system scheduler.
	aStepped := GtLSteppedScheduler new.
	aWorkbench system scheduler: aStepped.
	[ aDelete := aWorkbench deleteUnusedSince: aWorkbench system now - 1 day ]
		ensure: [ aWorkbench system scheduler: aScheduler ].
	self assert: aWorkbench workbenchOperationInFlight == aDelete.
	(GtLWorkbenchActivation
		workbench: aWorkbench
		imageDirectory: aWorkbench layout root) cancelRunningOperations.
	self assert: aDelete isCancelRequested.
	aStepped runNext.
	self assert: aDelete isEnded.
	self assert: aWorkbench workbenchOperationInFlight isNil.
	aWorkbench system scheduler: aStepped.
	[ aSecondDelete := aWorkbench deleteUnusedSince: aWorkbench system now - 1 day ]
		ensure: [ aWorkbench system scheduler: aScheduler ].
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
	aWorkbench settings at: #stopAllTimeout put: 300 milliSeconds.
	aBusy := aWorkbench workSessions first.
	aRunning := aWorkbench workSessions last.
	aScheduler := aWorkbench system scheduler.
	aWorkbench system scheduler: GtLSteppedScheduler new.
	[ aBusy stopAgent ] ensure: [ aWorkbench system scheduler: aScheduler ].
	self assert: aBusy submissions current notNil.
	theLeft := aWorkbench stopAllBlocking.
	self assert: theLeft asArray equals: {aBusy}.
	self assert: aBusy submissions current isCancelRequested.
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
	aWorkbench system scheduler: aScheduler.
	aWorkbench stopAllBlocking.
	theNames := aScheduler processNames.
	aProbe := 'GtL probe ' , aWorkSession name.
	self assert: theNames first equals: 'GtL operation Stop all'.
	self assert: (theNames includes: aProbe).
	self
		assert: (theNames indexOf: aProbe) < (theNames indexOf: 'GtL operation Shut down').
	self assert: aWorkSession status state equals: GtLWorkSessionState stopped.
	self assert: aWorkSession imageController imageProcess isNil.
	^ aWorkSession
]

{ #category : 'examples - parent' }
GtLWorkbenchStopAllExamples >> stopAllConfirmsItsChildrenOnlyWhenItsCallerCan [
	"A Shut down that loses work runs only under a person's confirmation. Without one (the workbench agent, a script's stopAllBlocking), Stop all's plan shows no loss and needs no confirmation: the Shut down that would lose work is refused and left running, and the second pass does not try it again and says so. Made for a person, the plan shows what the Shut down loses, so it needs the digest of the plan shown: without it Stop all is refused and stops nothing; with it the Shut down runs."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-22 agent-workbench/client-11.2 Stop all runs a Shut down that loses work only when a person confirmed the plan that showed that loss: without a confirmation (the workbench agent, a script) it is refused and left running, and the second pass does not try it again and says so'>
	| aWorkSession aWorkbench aStopAll anOperation theRefused aScript aPersonWithoutDigest aPerson |
	aWorkSession := GtLWorkbenchMcpToolsExamples new
			unresponsiveWorkSessionWhoseUnsavedWorkCannotBeRead.
	aWorkbench := aWorkSession workbench.
	aStopAll := (GtLStopAll workbench: aWorkbench)
			beWithoutConfirmation;
			run.
	anOperation := aStopAll operation.
	self assert: (anOperation plan request at: 'showsLosses') equals: false.
	self assert: anOperation plan needsConfirmation not.
	self assert: anOperation isDone description: [ anOperation summary ].
	theRefused := aWorkSession submissions history
			select: [ :each | each parentId = anOperation id ].
	self assert: theRefused size equals: 1.
	self assert: theRefused first isRefused.
	self
		assert: (theRefused first summary
				beginsWith: 'Shut down refused: Shut down needs a confirmation').
	self assert: (aStopAll left includes: aWorkSession).
	self
		assert: (anOperation stepRuns
				detect: [ :each | each label = 'Shut down the work sessions still live' ])
				why
		equals: 'none to shut down: refused in the first pass ' , aWorkSession title.
	aScript := aWorkbench stopAllBlocking.
	self assert: (aScript includes: aWorkSession).
	aPersonWithoutDigest := (GtLStopAll workbench: aWorkbench) run.
	self assert: aPersonWithoutDigest operation isRefused.
	self
		assert: aPersonWithoutDigest operation refusingRuleName
		equals: 'confirmation'.
	self
		assert: (aWorkSession system host processes processesOfKind: #image) size
		equals: 1.
	aPerson := GtLStopAll workbench: aWorkbench.
	self
		assert: aPerson shownShutdownSteps first losses
		equals: (aPerson lossesOf: aWorkSession).
	self
		assert: aPerson shownShutdownSteps first losesWork
		equals: 'the unsaved work of the image of ' , aWorkSession title , ' (pid '
				, (aWorkSession system host processes processesOfKind: #image) first pid
						printString , ')'.
	aPerson
		confirm: aPerson shownPlan;
		run.
	self
		assert: aPerson operation isDone
		description: [ aPerson operation summary ].
	self assert: aPerson operations size equals: 1.
	self assert: aPerson operations first isRefused not.
	self
		assert: (aWorkSession system host processes processesOfKind: #image) isEmpty.
	^ aPerson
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
	aSecond := GtLWorkbench root: aFirst layout root system: aFirst system.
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
	aWorkbench settings at: #stopAllTimeout put: 100 milliSeconds.
	aScheduler := aWorkbench system scheduler.
	aStepped := GtLSteppedScheduler new.
	aWorkbench system scheduler: aStepped.
	[ aDelete := aWorkbench deleteUnusedSince: aWorkbench system now - 1 day ]
		ensure: [ aWorkbench system scheduler: aScheduler ].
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
	aProcessService := aWorkSession system host processes.
	aProcessService imageBehavior: #neverReady.
	aWorkSession imageController
		lockInstallationFor: (aProcessService spawnDetached: aWorkSession imageController imageCommand).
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
	aProcessService := aWorkSession system host processes.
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
	aProcessService := aWorkSession system host processes.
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
	aWorkbench settings at: #stopAllTimeout put: 100 milliSeconds.
	aStepped := GtLSteppedScheduler new.
	aWorkbench system scheduler: aStepped.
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
	aWorkbench settings at: #stopAllTimeout put: 300 milliSeconds.
	aScheduler := aWorkbench system scheduler.
	aStepped := GtLSteppedScheduler new.
	aWorkbench system scheduler: aStepped.
	[ theBusy := aWorkbench workSessions collect: [ :each | each stopAgent ] ]
		ensure: [ aWorkbench system scheduler: aScheduler ].
	aStart := aWorkbench system now.
	aStopAll := (GtLStopAll workbench: aWorkbench) run.
	anElapsed := aWorkbench system now - aStart.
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
	aWorkbench settings at: #stopAllTimeout put: 300 milliSeconds.
	aProcessService := aWorkbench system host processes.
	aBusy := aWorkbench workSessions first.
	aScheduler := aWorkbench system scheduler.
	aStepped := GtLSteppedScheduler new.
	aWorkbench system scheduler: aStepped.
	[ anInFlight := aBusy stopAgent ]
		ensure: [ aWorkbench system scheduler: aScheduler ].
	self assert: aBusy submissions current == anInFlight.
	aStopAll := GtLStopAll workbench: aWorkbench.
	self assert: aStopAll isPlan.
	theTexts := aWorkbench workSessions
			collect: [ :each | aStopAll planTextFor: each ].
	self assert: theTexts first equals: 'cancels Stop agent, then shuts it down'.
	self assert: (theTexts last includesSubstring: 'Stop agent').
	self
		assert: (aStopAll shownShutdownSteps collect: [ :each | each intent ]) asArray
		equals: theTexts asArray.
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

{ #category : 'examples - confirmation' }
GtLWorkbenchStopAllExamples >> theQuitPolicyConfirmsItsOwnShutdowns [
	"The quit policy is the person's standing choice in the settings: at the quit its Stop all confirms its own plan, so a Shut down that loses work runs. Only the quit asks it: while the settings leave the work sessions running at the quit, a script cannot confirm Stop all by the quit policy."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-22 the quit policy, a person''s standing choice, confirms the shutdowns of the quit, and only of the quit'>
	| aWorkSession aWorkbench anActivation theLeft aRefusal |
	aWorkSession := GtLWorkbenchMcpToolsExamples new
			unresponsiveWorkSessionWhoseUnsavedWorkCannotBeRead.
	aWorkbench := aWorkSession workbench.
	aRefusal := [ (GtLStopAll workbench: aWorkbench) beConfirmedByTheQuitPolicy.
		nil ] on: Error do: [ :anError | anError return: anError messageText ].
	self
		assert: aRefusal
		equals: 'Stop all is confirmed by the quit policy only when the settings stop the work sessions at the quit'.
	aWorkbench settings at: #stopAllAtNextQuit put: true.
	anActivation := GtLWorkbenchActivation
			workbench: aWorkbench
			imageDirectory: aWorkbench layout root parent / 'workbench-image'.
	theLeft := anActivation applyQuitPolicy.
	self assert: theLeft isEmpty.
	self assert: aWorkSession submissions lastOperation label equals: 'Shut down'.
	self assert: aWorkSession submissions lastOperation isRefused not.
	self
		assert: (aWorkSession system host processes processesOfKind: #image) isEmpty.
	^ aWorkSession
]
