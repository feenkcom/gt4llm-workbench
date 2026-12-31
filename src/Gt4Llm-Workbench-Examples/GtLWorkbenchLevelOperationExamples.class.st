"
I test the operations that are not a lifecycle step of an image: a change of a setting, Rename, the held processes, Delete unused, and how a work session is busy.

They run on a memory workbench with fakes; the background group uses the forking scheduler ({{gtClass:GtLForkingScheduler}}). They cover:
- a change of a setting is an operation on the workbench target, journaled in the root journal, with the old value as its undo ({{gtClass:GtLChangeSettingAction}}, {{gtMethod:GtLWorkbenchLevelOperationExamples>>#aSettingChangeIsAnOperationOnTheWorkbench}})
- Rename is a one-step operation of the work session, refused as busy while another operation holds it ({{gtMethod:GtLWorkbenchLevelOperationExamples>>#aRenameIsAnOperationOfTheWorkSession}})
- Resume and Terminate of the held processes are operations of the work session ({{gtMethod:GtLWorkbenchLevelOperationExamples>>#theHeldProcessesAreResumedByAnOperationOfTheWorkSession}})
- Delete unused runs each Delete as a child: one that would lose work is refused and the others go on
- Delete unused keeps a work session used or busy since its plan ({{gtMethod:GtLWorkbenchLevelOperationExamples>>#deleteUnusedKeepsAWorkSessionUsedSinceItsPlan}})
- a workbench operation cancelled while it waits for its children ends cancelled ({{gtMethod:GtLWorkbenchLevelOperationExamples>>#aWorkbenchOperationCancelledBeforeItsChildEndedEndsCancelled}})
- a second submit of one operation while the first is planned is refused as already submitted, and the first runs with its steps ({{gtMethod:GtLWorkbenchLevelOperationExamples>>#aSecondSubmitWhileTheFirstPlansIsRefusedAndTheFirstRunsWithItsSteps}})
- a work session on which an operation read back from another workbench image still runs is busy here ({{gtMethod:GtLWorkbenchLevelOperationExamples>>#aWorkSessionThatAnotherWorkbenchImageRunsAnOperationOnIsBusy}})
- the operations, also those of the workbench target, run in background processes, and `change:to:` and `rename:` answer once theirs ended ({{gtMethod:GtLWorkbenchLevelOperationExamples>>#theWorkbenchOperationsRunInTheBackgroundScheduler}})

{{gtExample:GtLWorkbenchLevelOperationExamples>>#deleteUnusedRefusesAChildThatWouldLoseWorkAndGoesOn|codeExpanded=false|previewExpanded=true|previewShow=#gtStepsFor:|previewHeight=250}}
"
Class {
	#name : 'GtLWorkbenchLevelOperationExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Operations',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Operations'
}

{ #category : 'examples - admission' }
GtLWorkbenchLevelOperationExamples >> aBusyWorkSessionAnswersBusyBeforeItsStateConfirmationOrBasis [
	"A work session that another operation holds answers ""busy with …"" to every changing operation, before its kind's state, the confirmation and the basis are judged: inside a Refresh configuration, a Start image (its state would refuse it), a Stop image and a Kill image (it would need a confirmation) are all refused as busy. A plan shown while the work session is busy says it would be refused as busy, so Run is not offered, and it is judged again once the work session changed: after the end of the busy operation it would run."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-4 gates: a busy work session refuses every changing operation as busy with the operation that holds it'>
	| aWorkSession theInner aPlan anOuter aSummaryWhileBusy aBusyRow |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	anOuter := GtLExampleStepsPlanner
			submit: #refreshConfiguration
			in: aWorkSession
			steps: [ :aPlanner | 
				aPlanner
					addStep: 'Inner'
					do: [ :aStep | 
						theInner := #(#startImage #stopImage #killImage)
								collect: [ :each | aWorkSession submitOperation: each ].
						aPlan := (aWorkSession menuItems detect: [ :each | each key = #stopImage ])
								plan.
						aSummaryWhileBusy := aPlan summary.
						aBusyRow := aPlan admissionRows detect: [ :each | each first = 'busy' ] ] ].
	self assert: anOuter isDone description: [ anOuter summary ].
	theInner
		do: [ :each | 
			self assert: each refusingRuleName equals: 'busy'.
			self assert: each refusalReason equals: 'busy with Refresh configuration' ].
	self assert: aPlan isPlan.
	self
		assert: aSummaryWhileBusy
		equals: 'Stop image would be refused: busy with Refresh configuration'.
	self
		assert: aBusyRow third
		equals: 'would refuse: busy with Refresh configuration (before the mutex)'.
	self assert: aPlan previewRefusal isNil.
	^ theInner
]

{ #category : 'examples - background' }
GtLWorkbenchLevelOperationExamples >> aChangeAnswersOnceItsOperationEndedAndAFailedSaveKeepsTheOldValue [
	"In the real background scheduler changeSettingAt:to:, for a script in a process of its own, answers when its operation ended: the value is set when it answers nil, and a settings.json that cannot be written comes back as the reason, the old value kept."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-11 operations run in background processes at the background priority of the settings, also the operations of the workbench target'>
	| aWorkbench aSetting aReason aSettingsFile |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkbench system
		scheduler: GtLForkingScheduler new;
		poller: (GtLConditionPoller new
				pollInterval: 10 milliSeconds;
				yourself).
	aSetting := GtLWorkbenchSettings named: #maxRunningImages ifNone: [ nil ].
	self assert: (aWorkbench changeSettingAt: aSetting key to: '4') isNil.
	self assert: aWorkbench settings maxRunningImages equals: 4.
	aSettingsFile := aWorkbench layout settingsFile.
	aSettingsFile ensureDelete.
	aSettingsFile ensureCreateDirectory.
	(aSettingsFile / 'in the way') ensureCreateFile.
	aReason := aWorkbench changeSettingAt: aSetting key to: '5'.
	self
		assert: (aReason
				beginsWith: 'Change Running images at most failed at Set Running images at most to 5: ')
		description: [ aReason ].
	self assert: aWorkbench settings maxRunningImages equals: 4.
	aSettingsFile ensureDeleteAll.
	^ aReason
]

{ #category : 'examples' }
GtLWorkbenchLevelOperationExamples >> aPlanShownIsJudgedAgainOnceTheLeaseStateNotedChanged [
	"A plan shown is judged again from the lease state the workbench last noted, not from lease.lock: another image writing the lock makes no view of the plan read the file; once the workbench notes the other holder (here at an acquire), the plan is judged again and says why it would be refused."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-4 a plan shown is judged again without a read of a file or a process'>
	| aWorkSession aWorkbench aCount aPlan |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkbench := aWorkSession workbench.
	aCount := 0.
	aWorkbench operationEnvironment runner admission
		addRules: {GtLAdmissionRule
					named: 'example counter'
					phase: #unlocked
					question: 'How often is the admission asked?'
					check: [ :anAttempt | 
						aCount := aCount + 1.
						nil ]}
		ofClient: 'example'.
	aPlan := (aWorkSession menuItems detect: [ :each | each key = #stopImage ])
			plan.
	self assert: aCount equals: 1.
	GtLWorkbenchOneWriterExamples new writeTheLockOfAnotherImageIn: aWorkbench.
	self assert: aPlan previewAttempt refusal isNil.
	self assert: aCount equals: 1.
	self assert: aWorkbench lease acquire not.
	self assert: aWorkbench lease state equals: #heldByAnother.
	self assert: aPlan previewAttempt refusal notNil.
	^ aPlan
]

{ #category : 'examples' }
GtLWorkbenchLevelOperationExamples >> aPlanShownIsJudgedAgainOnlyWhenWhatItsRulesReadChanged [
	"A plan shown is judged again when a fact of its work session changed (the monitor's probe notes it on the target), not at each announcement of its work session: an operation's progress, a tool call or a title announce a change that no unlocked rule reads, and a pane that shows the plan runs no rule then."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-4 a plan shown says why it would be refused, from the admission''s rules asked once when it is shown'>
	| aWorkSession aCount aPlan |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aCount := 0.
	aWorkSession workbench operationEnvironment runner admission
		addRules: {GtLAdmissionRule
					named: 'example counter'
					phase: #unlocked
					question: 'How often is the admission asked?'
					check: [ :anAttempt | 
						aCount := aCount + 1.
						nil ]}
		ofClient: 'example'.
	aPlan := (aWorkSession menuItems detect: [ :each | each key = #stopImage ])
			plan.
	self assert: aCount equals: 1.
	#(#operation #imageToolCall #status)
		do: [ :each | 
			aWorkSession announceAspect: each.
			aPlan summary ].
	self assert: aCount equals: 1.
	aWorkSession operationTarget recordChangeOfFact: #startupStatus.
	aPlan summary.
	aPlan printString.
	self assert: aCount equals: 2.
	^ aPlan
]

{ #category : 'examples - admission' }
GtLWorkbenchLevelOperationExamples >> aPlanShownIsJudgedOnceNotAtEachPrint [
	"The admission's unlocked rules are asked once for a plan shown, when it is made, and again once what they read changed (previewAttempt): its summary, its print and its Outcome rows read what they found, so a list or a pane that shows the plan runs no rule. Run is judged by every rule at its submit."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-4 a plan shown says why it would be refused, from the admission''s rules asked once when it is shown'>
	| aWorkSession aCount aPlan |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aCount := 0.
	aWorkSession workbench operationEnvironment runner admission
		addRules: {GtLAdmissionRule
					named: 'example counter'
					phase: #unlocked
					question: 'How often is the admission asked?'
					check: [ :anAttempt | 
						aCount := aCount + 1.
						nil ]}
		ofClient: 'example'.
	aPlan := (aWorkSession menuItems detect: [ :each | each key = #stopImage ])
			plan.
	self assert: aPlan isPlan.
	self assert: aCount equals: 1.
	5
		timesRepeat: [ aPlan printString.
			aPlan summary.
			aPlan outcomeRows ].
	self assert: aCount equals: 1.
	self assert: aPlan judgePreview isNil.
	self assert: aCount equals: 2.
	self
		assert: (aWorkSession submissions submit: aPlan confirmed: aPlan plan digest) isDone.
	self assert: aCount equals: 3.
	^ aPlan
]

{ #category : 'examples - rename' }
GtLWorkbenchLevelOperationExamples >> aRenameIsAnOperationOfTheWorkSession [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.8 Rename is a one-step operation of the work session (session.rename, with the old title as its undo): the title is written into session.json; while another operation holds the work session the rename is refused as busy and the title stays'>
	| aWorkSession anOldTitle aScheduler aStart anOperation anAction aReason |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	anOldTitle := aWorkSession userTitle.
	self
		assert: ((aWorkSession rename: 'Parser fix') waitWithin: 10 seconds) isDone.
	self assert: aWorkSession title equals: 'Parser fix'.
	anOperation := aWorkSession submissions lastOperation.
	self assert: anOperation kindKey equals: #rename.
	self assert: anOperation isDone description: [ anOperation summary ].
	anAction := anOperation plan steps first action.
	self assert: anAction class jsonType equals: 'session.rename'.
	self assert: (anAction at: #from) equals: anOldTitle.
	self
		assert: (anAction undoActionIn: nil)
		equals: (GtLRenameWorkSessionAction from: 'Parser fix' to: anOldTitle).
	self
		assert: ((GtLWorkbenchBridgeExamples new
				anotherWorkbenchImageOn: aWorkSession workbench
				vmSession: 'vm-reader') workSessionNamed: aWorkSession name) title
		equals: 'Parser fix'.
	aScheduler := aWorkSession system scheduler.
	aWorkSession system scheduler: GtLSteppedScheduler new.
	[ aStart := aWorkSession startImage.
	aReason := (aWorkSession rename: 'Another title') reason ]
		ensure: [ aWorkSession system scheduler: aScheduler ].
	self assert: (aReason includesSubstring: 'busy with Start image').
	self assert: aWorkSession title equals: 'Parser fix'.
	^ anOperation
]

{ #category : 'examples - admission' }
GtLWorkbenchLevelOperationExamples >> aSecondSubmitWhileTheFirstPlansIsRefusedAndTheFirstRunsWithItsSteps [
	"Two submitters of one operation: the second submits it while the first still plans its steps (here from inside its planner). The first submit wins and runs the planned step; the second gets a refused record of its own at once, by the rule already submitted, before the runner, so no submit judges or runs the operation without its steps."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-4 gates: one submit of an operation wins; a second, also while the first plans its steps, is refused as already submitted'>
	| aWorkSession anOperation aSecond aFirst theRuns |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	theRuns := OrderedCollection new.
	anOperation := GtLExampleStepsPlanner
			operationOf: #refreshConfiguration
			in: aWorkSession
			steps: [ :aPlanner | 
				aSecond := aWorkSession submit: anOperation.
				aPlanner addStep: 'Note the run' do: [ :aStep | theRuns add: aStep ] ].
	aFirst := aWorkSession submit: anOperation.
	self assert: aFirst == anOperation.
	self assert: anOperation isDone description: [ anOperation summary ].
	self assert: anOperation plan steps size equals: 1.
	self assert: theRuns size equals: 1.
	self assert: aSecond ~~ anOperation.
	self assert: aSecond isRefused.
	self
		assert: aSecond refusingRuleName
		equals: GtLOperationAdmission alreadySubmittedRuleName.
	self assert: (aSecond reason beginsWith: 'already submitted: ').
	self assert: (aWorkSession submissions history identityIncludes: aSecond).
	^ aSecond
]

{ #category : 'examples - settings' }
GtLWorkbenchLevelOperationExamples >> aSettingChangeIsAnOperationOnTheWorkbench [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-20 a change of a setting is an operation on the workbench target, journaled in the root journal, with one workbench.changeSetting step from the old value to the new one; its undo sets the old value again, and its check tells another change apart; a text the setting refuses is refused with its reason, and nothing is journaled'>
	| aWorkbench aSetting anOperation anAction aLines |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aSetting := GtLWorkbenchSettings named: #maxRunningImages ifNone: [ nil ].
	anOperation := aWorkbench change: aSetting to: '4'.
	self assert: aWorkbench settings maxRunningImages equals: 4.
	self
		assert: (aWorkbench operationEnvironment workbenchTarget operations
				detect: [ :each | each plan kindKey = #changeSetting ]) == anOperation.
	self assert: anOperation isDone description: [ anOperation summary ].
	self assert: anOperation label equals: 'Change ' , aSetting label.
	anAction := anOperation plan steps first action.
	self assert: anAction class jsonType equals: 'workbench.changeSetting'.
	self assert: (anAction at: #from) equals: 6.
	self assert: (anAction at: #to) equals: 4.
	self
		assert: (anAction undoActionIn: nil)
		equals: (GtLChangeSettingAction
				setting: aSetting
				from: 4
				to: 6).
	aWorkbench settings at: #maxRunningImages put: 5.
	self
		assert: (anAction
				checkIn: (GtLStepContext operation: anOperation planStep: anOperation plan steps first))
				isImpossible.
	aLines := aWorkbench layout journalFile contents lines size.
	self
		assert: (aWorkbench change: aSetting to: 'many') reason
		equals: (aSetting set: 'many' in: GtLWorkbenchSettings new).
	self assert: aWorkbench layout journalFile contents lines size equals: aLines.
	^ anOperation
]

{ #category : 'examples - delete unused' }
GtLWorkbenchLevelOperationExamples >> aStopAllCancelledWhileItsShutDownsEndedEndsCancelled [
	"Stop all's step that waits for the Shut downs of its first pass, when its operation was cancelled before they ended, ends cancelled with its cancelled children instead of failing with them."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.4 a workbench operation whose cancel came while it waited for its children ends cancelled, also when the children have ended before the wait looked again'>
	| aWorkbench aWorkSession aPlan anOperation |
	aWorkbench := GtLWorkbenchScripterExamples new workbenchWithTwoSessions.
	aWorkSession := aWorkbench workSessions
			detect: [ :each | each title = 'Review the parser' ].
	aPlan := aWorkbench deleteUnusedPlanOf: #() since: nil.
	aPlan
		add: (GtLBlockAction
				label: 'Shut down the live work sessions'
				do: [ :aStep | 
					aStep operation cancel.
					aWorkSession
						submitChild: #shutdown
						of: aStep operation
						losingAtMost: #().
					(GtLShutdownLiveWorkSessionsAction timeout: 10 seconds) performIn: aStep ]).
	anOperation := aWorkbench submitWorkbenchPlan: aPlan.
	GtLOperationExampleFixtures new waitForTheEndOf: anOperation.
	self assert: anOperation childOperations first state equals: #cancelled.
	self assert: anOperation state equals: #cancelled.
	^ anOperation
]

{ #category : 'examples - busy' }
GtLWorkbenchLevelOperationExamples >> aWorkSessionThatAnotherWorkbenchImageRunsAnOperationOnIsBusy [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-3 agent-workbench/rule-4 a work session on which an operation read back from another workbench image still runs is busy here, as the runner holds it (runningElsewhere): its status says so and the gates refuse, so an action is not offered and then refused; the next probe reads the journal again, so the row is busy no longer than the operation runs there'>
	| aWorkSession aWorkbench aStepped aStart anOther aRow |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aWorkbench := aWorkSession workbench.
	aStepped := GtLSteppedScheduler new.
	aWorkbench system scheduler: aStepped.
	aStart := aWorkSession startImage.
	anOther := GtLWorkbenchBridgeExamples new
			anotherWorkbenchImageOn: aWorkbench
			vmSession: 'vm-reader'.
	anOther operationEnvironment
		noteLeaseHolder: aWorkbench operationEnvironment ids vmSession.
	aRow := anOther workSessionNamed: aWorkSession name.
	aRow operationTarget ensureRestored.
	self assert: aRow submissions current isNil.
	self assert: aRow operationTarget runningElsewhere notNil.
	self assert: aRow isBusy.
	self assert: aRow status state equals: GtLWorkSessionState busy.
	self
		assert: aRow status reason
		equals: 'Start image still runs in another workbench image ('
				, aRow operationTarget runningElsewhere id , ')'.
	self
		assert: aRow agentSettingsRefusal
		equals: 'an operation runs: change the settings when it has ended'.
	aStepped runNext.
	self assert: aStart isDone description: [ aStart summary ].
	self assert: aRow isBusy.
	anOther monitor probe: aRow.
	self assert: aRow isBusy not.
	^ aRow
]

{ #category : 'examples - delete unused' }
GtLWorkbenchLevelOperationExamples >> aWorkbenchOperationCancelledBeforeItsChildEndedEndsCancelled [
	"A cancel of an operation of the workbench (here a Delete unused) that came while its step waited for its child ends it cancelled, also when its cancelled child ended before the wait looked again: the child's cancelled end is not a failure of the parent."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.4 a workbench operation whose cancel came while it waited for its child ends cancelled, also when the child has ended before the wait looked again'>
	| aWorkbench aWorkSession aPlan anOperation |
	aWorkbench := GtLWorkbenchScripterExamples new workbenchWithTwoSessions.
	aWorkSession := aWorkbench workSessions
			detect: [ :each | each title = 'Review the parser' ].
	aPlan := aWorkbench deleteUnusedPlanOf: #() since: nil.
	aPlan
		add: (GtLBlockAction
				label: 'Shut down Review the parser'
				do: [ :aStep | 
					aStep operation cancel.
					(GtLRunWorkSessionChildAction
						kind: #shutdown
						of: aWorkSession
						losing: #()
						preview: nil
						timeout: 10 seconds) performIn: aStep ]).
	anOperation := aWorkbench submitWorkbenchPlan: aPlan.
	GtLOperationExampleFixtures new waitForTheEndOf: anOperation.
	self assert: anOperation childOperations first state equals: #cancelled.
	self assert: anOperation state equals: #cancelled.
	^ anOperation
]

{ #category : 'examples - delete unused' }
GtLWorkbenchLevelOperationExamples >> deleteUnusedKeepsAWorkSessionBusySinceItsPlanAtOnce [
	"A work session that became busy after Delete unused was planned (here a Start image waits behind it) is kept at once, without a wait, and the other Deletes go on. Each child Delete is waited for at most the Stop all timeout, so the workbench target is never held without a bound: right after, a change of a setting is not refused."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-13.3 Delete unused keeps at once a work session busy since its plan, and waits for each child Delete at most the Stop all timeout'>
	| aWorkSession aWorkbench aSecond aStepped aScheduler anOperation aBusy aStart aKept |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aWorkbench := aWorkSession workbench.
	aSecond := (aWorkbench create: (GtLWorkbenchExamples new requestIn: aWorkbench))
			workSession.
	self assert: aSecond shutdown isDone.
	aScheduler := aWorkbench system scheduler.
	aStepped := GtLSteppedScheduler new.
	aWorkbench system scheduler: aStepped.
	[ anOperation := aWorkbench deleteUnusedSince: aWorkbench system now + 1 hour.
	aBusy := aWorkSession submitOperation: #startImage ]
		ensure: [ aWorkbench system scheduler: aScheduler ].
	self
		assert: (anOperation plan steps
				collect: [ :each | each action at: #timeoutMilliseconds ]) asArray
		equals: (Array
				new: 2
				withAll: aWorkbench settings stopAllTimeout asMilliSeconds).
	self assert: aWorkSession isBusy.
	aStart := aWorkbench system now.
	aStepped runNext.
	self assert: anOperation isDone description: [ anOperation summary ].
	self assert: aWorkbench system now equals: aStart.
	aKept := anOperation stepRuns detect: [ :each | each state = #failed ].
	self
		assert: aKept message
		equals: aWorkSession title , ' is still busy with Start image: it is kept'.
	self assert: aWorkSession directory exists.
	self assert: aSecond directory exists not.
	self assert: (aWorkbench changeSettingAt: #maxRunningImages to: '4') isNil.
	aStepped runNext.
	self assert: aBusy isDone description: [ aBusy summary ].
	^ anOperation
]

{ #category : 'examples - delete unused' }
GtLWorkbenchLevelOperationExamples >> deleteUnusedKeepsAWorkSessionUsedSinceItsPlan [
	"Each child step of Delete unused checks again, before its Delete, that its work session was not used since the time of the plan: one used after the plan was made (here a run started while the parent waited) is kept, and the others go on."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-13.3 Delete unused re-checks before each Delete that the work session is still unused, so a work session used since the plan is not deleted'>
	| aWorkSession aWorkbench aSecond aStepped aScheduler anOperation aSince theOutputs |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aWorkbench := aWorkSession workbench.
	aSecond := (aWorkbench create: (GtLWorkbenchExamples new requestIn: aWorkbench))
			workSession.
	self assert: aSecond shutdown isDone.
	aSince := aWorkbench system now + 1 hour.
	aScheduler := aWorkbench system scheduler.
	aStepped := GtLSteppedScheduler new.
	aWorkbench system scheduler: aStepped.
	anOperation := aWorkbench deleteUnusedSince: aSince.
	aWorkbench system clock advance: 2 hours.
	aWorkSession agent currentConversation runs
		add: (GtLAgentRun new
				launchId: 'run-after-the-plan';
				startedAt: aWorkbench system now;
				yourself).
	aWorkbench system scheduler: aScheduler.
	aStepped runNext.
	self assert: anOperation isEnded.
	theOutputs := anOperation stepRuns
			detect: [ :each | each message notNil and: [ each message includesSubstring: 'was used since' ] ].
	self assert: theOutputs state equals: #failed.
	self assert: aWorkSession directory exists.
	self assert: aSecond directory exists not.
	^ anOperation
]

{ #category : 'examples - delete unused' }
GtLWorkbenchLevelOperationExamples >> deleteUnusedRefusesAChildThatWouldLoseWorkAndGoesOn [
	<gtExample>
	<return: #GtLOperation>
	<gtLRequirement: 'agent-workbench/client-13.3 agent-workbench/rule-14 Delete unused is one operation of the workbench whose steps run each Delete as a child; a Delete that would lose work is refused with what it would lose, its step says so, and the other Deletes go on'>
	| aWorkSession aWorkbench aSecond anOperation theOutputs theChildren |
	aWorkSession := GtLWorkbenchLifecycleExamples new
			stoppedWorkSessionWithOwnChanges.
	aWorkbench := aWorkSession workbench.
	aSecond := (aWorkbench create: (GtLWorkbenchExamples new requestIn: aWorkbench))
			workSession.
	self assert: aSecond shutdown isDone.
	anOperation := aWorkbench deleteUnusedSince: aWorkbench system now + 1 hour.
	self assert: anOperation isDone description: [ anOperation summary ].
	self assert: anOperation plan kindKey equals: #deleteUnused.
	self assert: anOperation plan steps size equals: 2.
	theOutputs := ((1 to: anOperation plan steps size)
			collect: [ :anIndex | anOperation outputsOfStep: anIndex ])
			detect: [ :each | (each at: 'workSession' ifAbsent: [ nil ]) = aWorkSession id ].
	self assert: (theOutputs at: 'childState') equals: 'refused'.
	self
		assert: ((theOutputs at: 'childOutcome')
				beginsWith: 'Delete refused: it would lose work that exists nowhere else').
	self assert: aWorkSession directory exists.
	theChildren := aWorkbench childOperationsOf: anOperation.
	self assert: theChildren size equals: 1.
	self assert: theChildren first workSession == aSecond.
	self
		assert: theChildren first isDone
		description: [ theChildren first summary ].
	self assert: aSecond directory exists not.
	^ anOperation
]

{ #category : 'examples - scripting' }
GtLWorkbenchLevelOperationExamples >> renameAnswersAtOnceAndAnEmptyTitleClearsTheUsersTitle [
	"In the real background scheduler rename: answers its operation at once, and a script waits for its end with waitWithin:; an empty title gives the agent's title back."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-11 operations run in background processes at the background priority of the settings, also the operations of the workbench target'>
	| aWorkSession aWorkbench |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkbench := aWorkSession workbench.
	aWorkbench system
		scheduler: GtLForkingScheduler new;
		poller: (GtLConditionPoller new
				pollInterval: 10 milliSeconds;
				yourself).
	self assert: ((aWorkSession rename: 'Parser fix') waitWithin: 5 seconds) isDone.
	self assert: aWorkSession userTitle equals: 'Parser fix'.
	self assert: ((aWorkSession rename: '') waitWithin: 5 seconds) isDone.
	self assert: aWorkSession userTitle isNil.
	^ aWorkSession
]

{ #category : 'examples - held processes' }
GtLWorkbenchLevelOperationExamples >> theHeldProcessesAreResumedByAnOperationOfTheWorkSession [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.1.10 agent-workbench/request-15.8 Resume and Terminate of the held processes are operations of the work session: an image.evaluate step on the image''s startup, then the startup status is read again; what the image holds is the fact heldProcesses of the plan''s basis, and an image that holds nothing refuses them'>
	| aWorkSession anOperation aRefused |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aWorkSession system host processes imageBehavior: #restoresABlockedEvaluation.
	self assert: aWorkSession startImage isDone.
	aWorkSession workbench monitor probe: aWorkSession.
	self assert: aWorkSession suspendRestoredProcesses isDone.
	anOperation := aWorkSession resumeHeldProcesses.
	self assert: anOperation isDone description: [ anOperation summary ].
	self assert: anOperation kindKey equals: #resumeHeldProcesses.
	self
		assert: (anOperation plan steps collect: [ :each | each action class jsonType ]) asArray
		equals: #('image.evaluate' 'session.readStartupStatus').
	self
		assert: ((anOperation plan basis at: 'heldProcesses') at: 'suspendedRestored')
		equals: #('agent request').
	self
		assert: (anOperation steps first message includesSubstring: 'running 1: agent request').
	self assert: aWorkSession hasHeldProcesses not.
	aRefused := aWorkSession terminateHeldProcesses.
	self assert: aRefused isRefused.
	self assert: (aRefused summary includesSubstring: 'the image holds no process').
	^ anOperation
]

{ #category : 'examples - admission' }
GtLWorkbenchLevelOperationExamples >> theWorkbenchAddsItsRulesToTheAdmission [
	"The workbench adds three rules to the runner's admission, after the core's busy rule and before the plan's refusal, for the operations of a work session: a deleted work session, the lease file and the deactivation of the workbench image, and the kind's states. Every operation of a work session passes them once, a submit from the menu, a script or an MCP tool alike, and a refused one names the rule."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-4 gates: every kind its state does not allow is refused with the reason, by one rule of the admission'>
	| aWorkSession anAdmission aStop |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	anAdmission := aWorkSession workbench operationEnvironment runner admission.
	self
		assert: (anAdmission rules collect: [ :each | each name ]) asArray
		equals: #('target' 'already submitted' 'busy' 'deleted work session' 'lease file and deactivation' 'kind state' 'plan refusal' 'repair rule' 'basis' 'confirmation' 'lease' 'restored' 'running elsewhere' 'tenure' 'epoch' 'facts generation' 'running limit').
	self
		assert: ((anAdmission rules select: [ :each | each client = 'workbench' ])
				collect: [ :each | each name ]) asArray
		equals: #('deleted work session' 'lease file and deactivation' 'kind state').
	aStop := aWorkSession stopImage.
	self assert: aStop isRefused.
	self assert: aStop refusingRuleName equals: 'kind state'.
	self
		assert: aStop refusalReason
		equals: (aWorkSession status refusalReasonFor: #stopImage).
	^ aStop
]

{ #category : 'examples - background' }
GtLWorkbenchLevelOperationExamples >> theWorkbenchOperationsRunInTheBackgroundScheduler [
	"The real workbench's scheduler runs an operation of the workbench target, which has no work session, in a background process at the workbench's background priority, as it runs those of work sessions: a change of a setting and Stop all end done."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-11 operations run in background processes at the background priority of the settings, also the operations of the workbench target'>
	| aWorkbench aPoller aSetting aChange aStopAll |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aPoller := GtLConditionPoller new
			pollInterval: 10 milliSeconds;
			yourself.
	aWorkbench system
		scheduler: GtLForkingScheduler new;
		poller: aPoller.
	aSetting := GtLWorkbenchSettings named: #maxRunningImages ifNone: [ nil ].
	aChange := aWorkbench change: aSetting to: '4'.
	self assert: aChange isRefused not.
	self assert: (aChange waitWithin: 5 seconds) isDone.
	self assert: aChange isDone description: [ aChange summary ].
	self
		assert: aChange process priority
		equals: aWorkbench settings backgroundPriority.
	self assert: aWorkbench settings maxRunningImages equals: 4.
	aStopAll := GtLStopAll workbench: aWorkbench.
	aStopAll run.
	self
		assert: aStopAll operation isDone
		description: [ aStopAll operation summary ].
	self assert: aStopAll operation problems isEmpty.
	^ aChange
]
