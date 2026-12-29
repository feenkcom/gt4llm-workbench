"
I test the typed planners of the kinds that end, interrupt or suspend a work session's image.

The kinds are Stop image, Stop without saving, Kill image, Interrupt the busy process, Suspend the restored processes and the image part of Shut down. The examples plan them on a created work session of a memory workbench (fake processes, no real image) and cover:
- each kind names its planner and plans typed actions only, from the facts that are its plan's basis ({{gtMethod:GtLImageStopPlannerExamples>>#theStopFamilyIsPlannedByTypedPlanners}}, {{gtClass:GtLStopImagePlanner}}, {{gtClass:GtLEndImagePlanner}})
- Stop without saving and Kill keep the session's own work with a last step that names its changes file ({{gtMethod:GtLImageStopPlannerExamples>>#theUnsavedWorkIsKeptByAStepThatNamesItsFile}}, {{gtClass:GtLKeepUnsavedWorkAction}})
- the interrupt's steps check the image process their plan names ({{gtMethod:GtLImageStopPlannerExamples>>#theInterruptStepsCheckTheImageTheyWerePlannedFor}})
- a lifecycle hook's action that fails before a stop never stops it, and a control channel lost after admission fails the save and leaves the image running ({{gtMethod:GtLImageStopPlannerExamples>>#aChannelLostAfterAdmissionFailsTheSaveAndLeavesTheImageRunning}})

{{gtExample:GtLImageStopPlannerExamples>>#aChannelLostAfterAdmissionFailsTheSaveAndLeavesTheImageRunning|codeExpanded=false|previewExpanded=true|previewHeight=250}}
"
Class {
	#name : 'GtLImageStopPlannerExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Operations',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Operations'
}

{ #category : 'examples' }
GtLImageStopPlannerExamples >> aChannelLostAfterAdmissionFailsTheSaveAndLeavesTheImageRunning [
	"The plan promised a save, and the channel is lost after admission (a hook's action at #beforeStop closes it): the save step fails, saying why, and the image is not quit without saving; it keeps running."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-10.1 agent-workbench/rule-13 a channel lost after the plan promised a save fails the save step and leaves the image running'>
	| aWorkSession aStop |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	self assert: aWorkSession stopAgent isDone.
	aWorkSession spec lifecycleHooks: {GtLExampleChannelClosingHook new}.
	aStop := aWorkSession stopImage.
	self assert: aStop isFailed description: [ aStop summary ].
	self
		assert: (aStop steps collect: [ :each | each label -> each state ]) asArray
		equals: {'Close the control channel (example)' -> #done.
				'Save and quit image' -> #failed.
				'Wait until the image process ended' -> #pending}.
	self
		assert: (aStop summary
				includesSubstring: 'the image cannot save itself now: its control channel is not verified').
	self
		assert: (aWorkSession system host processes processesOfKind: #image) size
		equals: 1.
	^ aStop
]

{ #category : 'examples' }
GtLImageStopPlannerExamples >> aHookActionThatFailsBeforeStopWithoutSavingIsRecordedAndTheQuitGoesOn [
	"Stop must always work: a hook's action at #beforeStop that fails does not stop Stop without saving either; the image quits and its own work is kept."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-21 a lifecycle hook that cannot be read or that fails to answer adds no actions and is a problem of the work session: it never refuses an operation, Stop and Start included'>
	| aWorkSession aStop |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	self assert: aWorkSession stopAgent isDone.
	aWorkSession spec
		lifecycleHooks: {GtLExampleBrokenHook new
					failingActionPoint: #beforeStop;
					yourself}.
	aStop := aWorkSession stopImageWithoutSaving.
	self assert: aStop isDone description: [ aStop summary ].
	self assert: aStop steps first planStep isBestEffort.
	self assert: aStop steps first state equals: #failed.
	self
		assert: (aStop steps allButFirst collect: [ :each | each state ]) asArray
		equals: #(#done #done #done).
	self assert: aWorkSession status state equals: GtLWorkSessionState stopped.
	self assert: aWorkSession problems failedHookActions size equals: 1.
	^ aStop
]

{ #category : 'examples' }
GtLImageStopPlannerExamples >> aStopCancelledBeforeItsHookActionsKeepsTheFailedOnes [
	"The failed hook actions of the latest Stop that ran them stay the row's problems: a Start runs none of them, and a Stop cancelled before it ran them leaves them too."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-21 a lifecycle hook that cannot be read or that fails to answer adds no actions and is a problem of the work session: it never refuses an operation, Stop and Start included'>
	| aWorkSession aPlan aCancelled |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	self assert: aWorkSession stopAgent isDone.
	aWorkSession spec
		lifecycleHooks: {GtLExampleBrokenHook new
					failingActionPoint: #beforeStop;
					yourself}.
	self assert: aWorkSession stopImage isDone.
	self assert: aWorkSession problems failedHookActions size equals: 1.
	self assert: aWorkSession startImage isDone.
	self assert: aWorkSession problems failedHookActions size equals: 1.
	aPlan := (aWorkSession newOperation: #stopImage with: nil)
			buildSteps;
			yourself.
	aPlan cancel.
	aCancelled := aWorkSession submit: aPlan.
	self assert: aCancelled isCancelled description: [ aCancelled summary ].
	self assert: aCancelled stepRuns first state equals: #cancelled.
	self assert: aWorkSession problems failedHookActions size equals: 1.
	^ aCancelled
]

{ #category : 'private' }
GtLImageStopPlannerExamples >> planOf: aKey in: aWorkSession [
	^ (aWorkSession newOperation: aKey with: nil)
		buildSteps;
		yourself
]

{ #category : 'examples' }
GtLImageStopPlannerExamples >> theInterruptStepsCheckTheImageTheyWerePlannedFor [
	"The interrupt's steps name the image process the plan was made for: Check now finds them needed while it is alive, and impossible once it ended or another process runs in its place."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-6 the interrupt''s steps check the image process they were planned for before they act: needed while it is alive, impossible once it ended or another process runs in its place'>
	| aWorkSession aPlan aRequest aWait theChecks |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aPlan := self planOf: #interruptImage in: aWorkSession.
	aRequest := aPlan steps first.
	aWait := aPlan steps second.
	self assert: aRequest planStep action hasCheck.
	self assert: (aPlan checkNowOf: aRequest) isNeeded.
	self assert: (aPlan checkNowOf: aWait) isNeeded.
	self assert: aWorkSession stopImage isDone.
	theChecks := {aPlan checkNowOf: aRequest.
			aPlan checkNowOf: aWait}.
	self assert: (theChecks allSatisfy: [ :each | each isImpossible ]).
	self
		assert: theChecks first reason
		equals: 'no image process is alive: there is no busy process to interrupt'.
	self assert: aWorkSession startImage isDone.
	theChecks := {aPlan checkNowOf: aRequest.
			aPlan checkNowOf: aWait}.
	self assert: (theChecks allSatisfy: [ :each | each isImpossible ]).
	self
		assert: (theChecks first reason
				beginsWith: 'the image restarted since the plan was made').
	^ theChecks
]

{ #category : 'examples' }
GtLImageStopPlannerExamples >> theStopFamilyIsPlannedByTypedPlanners [
	"Each kind that ends, interrupts or suspends the image names its typed planner, and its plan holds typed actions only; Shut down's image part comes from the planner of Stop image, after the agent's step. The plans read the facts the stop decides from, so they are their basis."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-21 the steps of Start, Stop, Kill and Shut down that reach the image are typed image actions in the plan shown'>
	| aWorkSession aRegistry thePlanners thePlans |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aRegistry := aWorkSession workbench registry.
	thePlanners := #(#stopImage #stopWithoutSaving #killImage #interruptImage #suspendRestoredProcesses)
			collect: [ :aKey | (aRegistry kindAt: aKey) plannerClass ].
	self
		assert: thePlanners
		equals: {GtLStopImagePlanner.
				GtLStopWithoutSavingPlanner.
				GtLKillImagePlanner.
				GtLInterruptImagePlanner.
				GtLSuspendRestoredProcessesPlanner}.
	thePlans := OrderedDictionary new.
	#(#stopImage #stopWithoutSaving #killImage #interruptImage #suspendRestoredProcesses #shutdown)
		do: [ :aKey | thePlans at: aKey put: (self planOf: aKey in: aWorkSession) ].
	self
		assert: (self typesOf: (thePlans at: #stopImage))
		equals: #('image.saveAndQuit' 'image.waitForExit').
	self
		assert: (self typesOf: (thePlans at: #stopWithoutSaving))
		equals: #('image.quit' 'image.waitForExit' 'session.keepUnsavedWork').
	self
		assert: (self typesOf: (thePlans at: #killImage))
		equals: #('image.kill' 'image.waitForExit' 'session.keepUnsavedWork').
	self
		assert: (self typesOf: (thePlans at: #interruptImage))
		equals: #('image.requestInterrupt' 'image.waitForInterruptReport').
	self
		assert: (self typesOf: (thePlans at: #suspendRestoredProcesses))
		equals: #('image.evaluate' 'session.readStartupStatus').
	self
		assert: (self typesOf: (thePlans at: #shutdown)) allButFirst
		equals: #('image.findLive' 'image.saveAndQuit' 'image.waitForExit').
	self
		assert: (thePlans at: #stopImage) plan basis keys asSortedCollection asArray
		equals: #('agentRunAlive' 'imageIdentity' 'lifecycleHooks' 'saveRefusal').
	self
		assert: (thePlans at: #killImage) plan basis keys asSortedCollection asArray
		equals: #('imageIdentity' 'unsavedWorkReadable').
	^ thePlans
]

{ #category : 'examples' }
GtLImageStopPlannerExamples >> theUnsavedWorkIsKeptByAStepThatNamesItsFile [
	"The last step of Stop without saving is session.keepUnsavedWork: its record names the changes file and reads back as the same action; when it runs, it writes that file and records it in changes/sent.json, for the next start."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-13 agent-workbench/client-10.1 Stop without saving keeps the session''s own work too: a method added since the latest start is written to a changes file recorded in changes/sent.json, the plan loses nothing and asks nothing, and the next start replays the method'>
	| aWorkSession anOmbuDirectory aLog aPlan aKeep aStop |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	anOmbuDirectory := (aWorkSession installation directory / 'pharo-local'
			/ 'ombu-sessions') ensureCreateDirectory.
	aLog := GtLFakeEpiceaLogAccess new.
	aLog add: (EpMethodAddition method: GtLChangesApplyReport >> #summary).
	aLog add: (EpMethodAddition method: GtLSentChanges >> #files).
	(GtLEpiceaChangesFile on: anOmbuDirectory / 'Pharo-vm3.ombu')
		write: aLog log entries.
	(GtLEpiceaBaseline
		vmSessionId: 'vm-3'
		head: 'Pharo-vm3:''1'''
		at: aWorkSession now) writeIn: aWorkSession directory.
	aPlan := self planOf: #stopWithoutSaving in: aWorkSession.
	aKeep := aPlan steps last planStep action.
	self assert: (aKeep isKindOf: GtLKeepUnsavedWorkAction).
	self assert: (aKeep at: #file) equals: 'unsaved-1.ombu'.
	self assert: (GtLAction fromRecord: aKeep asRecord) equals: aKeep.
	self assert: aPlan steps last intent equals: aKeep intent.
	self
		assert: (aKeep intent
				includesSubstring: 'to changes/unsaved-1.ombu and records it in changes/sent.json').
	aStop := aWorkSession submit: aPlan.
	self assert: aStop isDone description: [ aStop summary ].
	self assert: aStop steps last state equals: #done.
	self assert: (aWorkSession directory / 'changes' / 'unsaved-1.ombu') exists.
	self
		assert: ((GtLSentChanges in: aWorkSession directory) includes: 'unsaved-1.ombu').
	^ aKeep
]

{ #category : 'private' }
GtLImageStopPlannerExamples >> typesOf: anOperation [
	"The JSON types of the plan's actions, nil for a block step."

	^ (anOperation plan steps collect: [ :each | each action jsonType ]) asArray
]
