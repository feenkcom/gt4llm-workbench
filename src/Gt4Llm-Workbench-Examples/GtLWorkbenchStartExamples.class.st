"
I test the kinds that start a work session's image: Start image, Start with a GT window, Retry and Resume after a self-update.

Each names its typed planner, which plans typed actions from the work session's facts ({{gtClass:GtLStartImagePlanner}}, {{gtClass:GtLRetryPlanner}}, {{gtClass:GtLResumeAfterSelfUpdatePlanner}}). The examples run on a memory workbench with fake processes, where an image start runs the agent image's startup in this image ({{gtClass:GtLAgentImageStartup}} on a fake agent image environment), and cover:
- the start kinds are planned by their typed planners, with their labels, guards and commit points ({{gtMethod:GtLWorkbenchStartExamples>>#theStartKindsArePlannedByTheirTypedPlanners}})
- every start renders the agent configuration before the startup script ({{gtMethod:GtLWorkbenchStartExamples>>#everyStartRendersTheAgentConfigurationBeforeTheStartupScript}})
- the wait until the image is ready shows the startup step the image is at and names it at a timeout ({{gtMethod:GtLWorkbenchStartExamples>>#theWaitShowsTheStartupStepTheImageIsAtAndATimeoutNamesIt}})
- the image's startup steps join the trace of the wait, and a failed startup step is noted and recorded in the status ({{gtMethod:GtLWorkbenchStartExamples>>#theStartupStepsOfTheAgentImageJoinTheTraceOfTheWait}})
- Retry is planned from the descriptor's facts ({{gtMethod:GtLWorkbenchStartExamples>>#aRetryIsPlannedFromTheDescriptorsFacts}})
- Retry is refused by a download step the host cannot run, or while an interrupted Create still owns its installer ({{gtMethod:GtLWorkbenchStartExamples>>#aRetryIsRefusedWhileAnInterruptedCreateStillOwnsItsInstaller}})
- Resume after a self-update checks the restarted image first ({{gtMethod:GtLWorkbenchStartExamples>>#aResumeAfterASelfUpdateChecksTheRestartedImageFirst}})
- the GT window chosen by a failed start is kept ({{gtMethod:GtLWorkbenchStartExamples>>#theGtWindowChosenByAFailedStartIsKept}})

{{gtExample:GtLWorkbenchStartExamples>>#theWaitShowsTheStartupStepTheImageIsAtAndATimeoutNamesIt|codeExpanded=false|previewExpanded=true|previewHeight=250}}
"
Class {
	#name : 'GtLWorkbenchStartExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Operations',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Operations'
}

{ #category : 'examples' }
GtLWorkbenchStartExamples >> aFailedStartupStepIsNotedInTheWaitAndRecordedInTheStatus [
	"When a startup step of the agent image fails, its startup-status.json records the step and its message, the Start fails at the wait naming it, and the steps the status reports join the wait's trace."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-4.1 agent-workbench/client-9 when a startup step of the agent image fails, its startup-status.json records the step'>
	| aWorkSession aFirst aStart aWait aFailed |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aWorkSession system host processes imageBehavior: #failsStartup.
	aFirst := aWorkSession spec startupSteps first label.
	aStart := aWorkSession startImage.
	self assert: aStart isFailed description: [ aStart summary ].
	aFailed := 'agent image: ' , aFirst , ' failed: simulated failure'.
	self
		assert: (aStart summary endsWith: 'startup failed: ' , aFirst , ': simulated failure').
	aWait := aStart steps
			detect: [ :each | each planStep action isKindOf: GtLWaitUntilImageReadyAction ].
	self assert: ((self notesIn: aWait stepTrace) includes: aFailed).
	self
		assert: ((GtLStartupStatus readFromDirectory: aWorkSession directory) steps
				anySatisfy: [ :each | (each at: 'label') = aFirst and: [ (each at: 'state') = 'failed' ] ]).
	^ aStart
]

{ #category : 'examples' }
GtLWorkbenchStartExamples >> aResumeAfterASelfUpdateChecksTheRestartedImageFirst [
	"Resume after a self-update plans image.checkRestarted, a guard on the image the workbench image adopted, then the lifecycle hooks' actions at #resumeAfterSelfUpdate; without a verified channel to the restarted image the guard fails and nothing else runs."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-10.5 agent-workbench/client-4.3 after the agent image updated itself and the workbench image adopted the restarted image, Resume after a self-update runs the lifecycle hooks'>
	| aWorkSession aProcessService aPlan aResume |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	self assert: aWorkSession stopAgent isDone.
	self assert: aWorkSession stopImage isDone.
	aWorkSession spec
		lifecycleHooks: {GtLExampleDaemonHook starter: [ :aReserved | aReserved + 1 ]}.
	self assert: aWorkSession startImage isDone.
	aProcessService := aWorkSession system host processes.
	aProcessService crash: aWorkSession imageController identity.
	aProcessService spawnDetached: aWorkSession imageController imageCommand.
	aWorkSession workbench monitor probeAll.
	self assert: aWorkSession status state equals: GtLWorkSessionState adopted.
	aPlan := self planOf: #resumeAfterSelfUpdate in: aWorkSession.
	self assert: (self typesOf: aPlan) first equals: 'image.checkRestarted'.
	self assert: aPlan steps first isGuard.
	self assert: (aPlan plan basis includesKey: 'servicePorts').
	aWorkSession imageController replaceChannelWith: nil.
	aResume := aWorkSession submit: aPlan.
	self assert: aResume isFailed description: [ aResume summary ].
	self assert: aResume failedStep label equals: 'Check the restarted image'.
	self
		assert: aResume reason
		equals: 'no verified control channel to the restarted image'.
	self
		assert: (aResume steps allButFirst
				allSatisfy: [ :each | each state = #notRun or: [ each state = #pending ] ]).
	^ aResume
]

{ #category : 'examples' }
GtLWorkbenchStartExamples >> aRetryIsPlannedFromTheDescriptorsFacts [
	"Retry plans, from the facts of the incomplete work session's descriptor (its image source, and the conversation a Create left to bring in), the provisioning between the work session's own steps, then the start, without an agent launch, as Create would after its folder step. Its basis names both facts."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-3.8 an incomplete work session (create cancelled) is retried up to a ready image'>
	| aWorkSession aPlan aRetry theTypes |
	aWorkSession := GtLWorkbenchExamples new cancelStopsTheChildProcess workSession.
	aWorkSession system scheduler: GtLInlineScheduler new.
	aWorkSession system host processes longBehavior: #succeeds.
	aWorkSession workbench monitor probeAll.
	self assert: aWorkSession status state equals: GtLWorkSessionState incomplete.
	aPlan := self planOf: #retry in: aWorkSession.
	self assert: aPlan plan refusal isNil.
	theTypes := self typesOf: aPlan.
	self assert: theTypes first equals: 'session.beginProvisioning'.
	self
		assert: (theTypes
				copyFrom: (theTypes indexOf: 'session.recordInstallation')
				to: theTypes size)
		equals: #('session.recordInstallation' 'agent.prepareFolder' 'image.checkNoLiveImage' 'session.reservePorts' 'agent.renderConfiguration' 'session.writeStartupScript' 'image.start' 'image.waitUntilReady' 'image.connectChannel').
	self assert: (theTypes includes: 'release.unpack').
	self
		assert: (#('imageSource' 'conversationAwaitingImport')
				allSatisfy: [ :each | aPlan plan basis includesKey: each ]).
	self assert: (aPlan plan basis at: 'conversationAwaitingImport') isNil.
	aRetry := aWorkSession submit: aPlan.
	self assert: aRetry isDone description: [ aRetry summary ].
	aWorkSession workbench monitor probeAll.
	self assert: aWorkSession status state equals: GtLWorkSessionState running.
	self assert: aWorkSession status agentState equals: #none.
	^ aRetry
]

{ #category : 'examples' }
GtLWorkbenchStartExamples >> aRetryIsRefusedWhileAnInterruptedCreateStillOwnsItsInstaller [
	"A Create cut by an image start while its local build ran leaves the installer running: an interrupted operation waits for the user, so nothing signals it. The work session is incomplete, but Retry is refused while that installer still runs, since it would provision the folder the installer still writes to, with the advice of every repair that meets a process an operation still owns: only the Create's Undo, which its row offers, stops it. Once it ended, Retry is planned. The processes are a fact of the plan's basis, since the refusal is asked only when the plan is made."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-3.12 agent-workbench/rule-7 Retry is refused while an earlier operation of the work session still owns a process that runs'>
	| aSources aBridge aWorkbench aProcessService aCreate aWorkSession anInstaller aRefused aPlan |
	aSources := GtLWorkbenchAgentImageSourceExamples new.
	aBridge := GtLWorkbenchBridgeExamples new.
	aWorkbench := aSources memoryWorkbenchWithInstaller: #hangs.
	aProcessService := aWorkbench system host processes.
	aBridge inTheBackground: aWorkbench system.
	aCreate := aWorkbench create: (aSources localBuildRequestIn: aWorkbench).
	aBridge
		waitUntil: [ (aProcessService processesOfKind: #long) notEmpty
				and: [ aCreate pendingUndo actions
						anySatisfy: [ :each | each value stopsProcessTree ] ] ].
	aWorkSession := aCreate workSession.
	anInstaller := (aProcessService processesOfKind: #long) first.
	aBridge restartTheImageOf: aWorkbench.
	aBridge waitForTheEndOf: aCreate.
	aBridge waitUntil: [ aWorkSession submissions current isNil ].
	aWorkbench system scheduler: GtLInlineScheduler new.
	self assert: (anInstaller identity isAliveIn: aProcessService).
	aWorkbench monitor probe: aWorkSession.
	self assert: aWorkSession status state equals: GtLWorkSessionState incomplete.
	aRefused := self planOf: #retry in: aWorkSession.
	self
		assert: aRefused plan refusal
		equals: 'Create still owns process ' , anInstaller pid printString , ': undo it first'.
	self
		assert: ((aWorkSession operations detect: [ :each | each id = aCreate id ])
				gtUndoActionFor: GtPhlowAction noAction) label asString
		equals: 'Undo…'.
	self assert: aRefused steps isEmpty.
	self
		assert: ((aRefused plan basis at: 'processesOwnedByEarlierOperations')
				collect: [ :each | each at: 'pid' ])
		equals: {anInstaller pid}.
	self assert: (aWorkSession submit: aRefused) isRefused.
	aProcessService
		signal: 'KILL'
		identity: (aProcessService identityOf: anInstaller pid).
	aPlan := self planOf: #retry in: aWorkSession.
	self assert: aPlan plan refusal isNil.
	self assert: (aPlan plan basis at: 'processesOwnedByEarlierOperations') isEmpty.
	^ aRefused
]

{ #category : 'examples' }
GtLWorkbenchStartExamples >> aRetryOnAHostThatCannotDownloadIsRefusedByItsDownloadStep [
	"Retry plans the provisioning of the image source as a fragment of typed actions, and a step of the fragment is refused by a host that has not built its intent, as a step of the planner's own: on Windows the plan is refused by its download, the first step the host cannot do, before anything runs."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.7 an operation the host has not built is refused with the host''s text when its plan is made, by the first action the host cannot do, and nothing runs'>
	| aCreate aWorkSession aFixtures aMacHost aRetry aCount |
	aCreate := GtLWorkbenchExamples new cancelStopsTheChildProcess.
	aWorkSession := aCreate workSession.
	aFixtures := GtLOperationExampleFixtures new.
	aFixtures waitForTheEndOf: aCreate.
	aFixtures
		waitUntil: [ (aWorkSession workbench monitor isProbing: aWorkSession) not ].
	aWorkSession system scheduler: GtLInlineScheduler new.
	aWorkSession workbench monitor probeAll.
	self assert: aWorkSession status state equals: GtLWorkSessionState incomplete.
	aMacHost := aWorkSession system host.
	aWorkSession system
		host: (GtLFakeHost on: GtLHost windows processes: aWorkSession system host processes).
	aCount := aWorkSession system host processes commands size.
	[ aRetry := aWorkSession retry ] ensure: [ aWorkSession system host: aMacHost ].
	self assert: aRetry isRefused.
	self
		assert: aRetry refusalReason
		equals: 'Downloading a file is not built for Windows yet: it needs a shell and its commands'.
	self assert: aWorkSession system host processes commands size equals: aCount.
	self assert: aWorkSession status state equals: GtLWorkSessionState incomplete.
	^ aRetry
]

{ #category : 'examples' }
GtLWorkbenchStartExamples >> everyStartRendersTheAgentConfigurationBeforeTheStartupScript [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.18 every start of a work session with an agent renders the agent configuration, a typed step (agent.renderConfiguration) just before the startup script, so the agent image that starts writes the agent folder from what the workbench image gives now; a start that finds nothing changed leaves the rendered file as it is, so its step is skipped and says so'>
	| aWorkbench aCreate aWorkSession aStart theLabels aStep |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aCreate := aWorkbench create: (GtLWorkbenchExamples new requestIn: aWorkbench).
	self assert: aCreate isDone description: [ aCreate summary ].
	aWorkSession := aCreate workSession.
	self assert: aWorkSession stopAgent isDone.
	self assert: aWorkSession stopImage isDone.
	aStart := aWorkSession startImage.
	self assert: aStart isDone description: [ aStart summary ].
	theLabels := self labelsOf: aStart.
	self
		assert: (theLabels indexOf: 'Render the agent configuration')
		equals: (theLabels indexOf: 'Write startup script') - 1.
	aStep := aStart stepRuns
			detect: [ :each | each label = 'Render the agent configuration' ].
	self
		assert: (aStep planStep action isKindOf: GtLRenderAgentConfigurationAction).
	self assert: (aStep message beginsWith: 'unchanged: ').
	self
		assert: (aWorkSession directory / GtLRenderedAgentConfiguration fileName) exists.
	^ aStart
]

{ #category : 'support' }
GtLWorkbenchStartExamples >> labelsOf: anOperation [
	^ (anOperation steps collect: [ :each | each label ]) asArray
]

{ #category : 'support' }
GtLWorkbenchStartExamples >> notesIn: aStepRecord [
	^ (aStepRecord entries
		select: [ :each | each isNote and: [ each text asString beginsWith: 'agent image: ' ] ]
		thenCollect: [ :each | each text asString ]) asArray
]

{ #category : 'support' }
GtLWorkbenchStartExamples >> planOf: aKey in: aWorkSession [
	^ GtLWorkbenchPlanExamples new planOf: aKey in: aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchStartExamples >> theGtWindowChosenByAFailedStartIsKept [
	"Start with a GT window writes the choice into the descriptor before the image starts, for this start and the next ones, and records no undo of it: a start that fails after that step leaves the choice made, so a plain Start image starts with a GT window too."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-4.4 agent-workbench/client-9 Running: a running image started with a GT window offers Open a GT window (exactly one, marked with the session''s title and tint) and Close all worlds; a headless image offers neither; Stopped offers Start image and Start with a GT window'>
	| aWorkSession aProcessService aStart aWindowStep aNextStart |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aProcessService := aWorkSession system host processes.
	GtLWindowChoice headless applyTo: aWorkSession spec image.
	aWorkSession writeDescriptor.
	aProcessService imageBehavior: #failsStartup.
	aStart := aWorkSession startWithAGtWindow.
	self assert: aStart isFailed description: [ aStart summary ].
	aWindowStep := aStart steps
			detect: [ :each | each label = 'Choose a GT window' ].
	self assert: aWindowStep state equals: #done.
	self assert: (aWindowStep planStep action isKindOf: GtLUseAGtWindowAction).
	self
		assert: (aStart stepRuns detect: [ :each | each label = 'Choose a GT window' ]) undoText
		equals: ''.
	self
		assert: (aWorkSession descriptorFile onDisk spec
				in: [ :aSpec | aSpec vmMode -> aSpec initialWorlds ])
		equals: #interactive -> #oneMarkedWorld.
	aProcessService imageBehavior: #ready.
	aWorkSession workbench monitor probeAll.
	aNextStart := aWorkSession startImage.
	self assert: aNextStart isDone description: [ aNextStart summary ].
	self
		assert: ((aProcessService processesOfKind: #image) last command arguments
				includes: '--interactive').
	^ aStart
]

{ #category : 'examples' }
GtLWorkbenchStartExamples >> theRecordVersionStepSaysWhichImageItRecords [
	"An image source that sets the intent of its own step keeps it in the plan the planner makes: Record version says it records the built image in a local build's Create, and the copied image in a copy's."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-3.1 agent-workbench/client-3.7 the version of the copy is recorded'>
	| aWorkbench aSources theIntents |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aSources := GtLWorkbenchAgentImageSourceExamples new.
	theIntents := {aSources localBuildRequestIn: aWorkbench.
			aSources memoryCopyRequestIn: aWorkbench}
			collect: [ :aRequest | 
				(aRequest createPlan operation steps
					detect: [ :each | each label = 'Record version' ]) intent ].
	self
		assert: theIntents
		equals: #('records the version of the built image' 'records the version of the copied image').
	^ theIntents
]

{ #category : 'examples' }
GtLWorkbenchStartExamples >> theStartKindsArePlannedByTheirTypedPlanners [
	"Start image, Start with a GT window, Retry and Resume after a self-update each name their typed planner (GtLOperationKind>>#planner:) and keep their key, label and states. A start plans typed actions only, with the labels of their kinds, its guard first and its commit point at the control channel; the steps of the work session's own part (ports, startup script, window) are typed actions of their own."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-21 a planner of a kind builds its plan from the facts as typed actions, and its refusal is the plan''s'>
	| aWorkSession aRegistry aStart aWindowStart |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aRegistry := aWorkSession workbench registry.
	self
		assert: (#(#startImage #startWithAGtWindow #retry #resumeAfterSelfUpdate)
				collect: [ :each | (aRegistry kindAt: each) plannerClass ])
		equals: {GtLStartImagePlanner.
				GtLStartWithAGtWindowPlanner.
				GtLRetryPlanner.
				GtLResumeAfterSelfUpdatePlanner}.
	self
		assert: (aRegistry kindAt: #startWithAGtWindow) label
		equals: 'Start with a GT window'.
	aStart := self planOf: #startImage in: aWorkSession.
	self
		assert: (self typesOf: aStart)
		equals: #('image.checkNoLiveImage' 'session.reservePorts' 'agent.renderConfiguration' 'session.writeStartupScript' 'image.start' 'image.waitUntilReady' 'image.connectChannel').
	self
		assert: (self labelsOf: aStart)
		equals: #('Check that no image of the installation runs' 'Reserve ports' 'Render the agent configuration' 'Write startup script' 'Start image' 'Wait until the image is ready' 'Connect control channel').
	self assert: aStart steps first isGuard.
	self assert: aStart steps last isCommitPoint.
	self assert: (aStart steps allSatisfy: [ :each | each intent notNil ]).
	self assert: aStart plan refusal isNil.
	aWindowStart := self planOf: #startWithAGtWindow in: aWorkSession.
	self
		assert: ((self typesOf: aWindowStart) first: 3)
		equals: #('image.checkNoLiveImage' 'session.useGtWindow' 'session.reservePorts').
	self assert: aWorkSession startImage isDone.
	^ aStart
]

{ #category : 'examples' }
GtLWorkbenchStartExamples >> theStartupStepsOfTheAgentImageJoinTheTraceOfTheWait [
	"The wait until the image is ready joins the agent image's startup by the status it caused; the steps that status reports join the wait's trace, one note each, which the journal keeps with the step, so they are still there for the operation read back after a restart. While the image starts, the wait's message and progress show the step it is at (theWaitShowsTheStartupStepTheImageIsAtAndATimeoutNamesIt). The fake image keeps no Epicea log, so the first note is the row that says it recorded no baseline."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-4.1 agent-workbench/client-9 the steps of the agent image''s startup join the trace of the wait until the image is ready, and the journal keeps them'>
	| aWorkSession aStart aWait theNotes theLabels aJournaled |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aStart := aWorkSession startImage.
	self assert: aStart isDone description: [ aStart summary ].
	aWait := aStart steps
			detect: [ :each | each planStep action isKindOf: GtLWaitUntilImageReadyAction ].
	theLabels := aWorkSession spec startupSteps collect: [ :each | each label ].
	self assert: theLabels notEmpty.
	theNotes := self notesIn: aWait stepTrace.
	self
		assert: (theNotes first
				beginsWith: 'agent image: ' , GtLAgentImageStartup baselineLabel
						, ' done: no Epicea baseline recorded').
	self
		assert: theNotes allButFirst
		equals: (theLabels collect: [ :each | 'agent image: ' , each , ' done' ]) asArray.
	aJournaled := (aWorkSession journalFile contents lines
			collect: [ :each | STONJSON fromString: each ])
			detect: [ :each | 
				(each at: 'event') = 'stepEnded'
					and: [ (each at: 'operation') = aStart id
							and: [ (each at: 'step') = aWait planStep index ] ] ].
	self
		assert: (self
				notesIn: (GtLStepTrace fromDictionary: ((aJournaled at: 'data') at: 'trace')))
		equals: theNotes.
	^ aStart
]

{ #category : 'examples' }
GtLWorkbenchStartExamples >> theWaitShowsTheStartupStepTheImageIsAtAndATimeoutNamesIt [
	"While the agent image starts, each poll of the wait until it is ready shows the startup step the image is at, the first one not done, as the step's message (a note of its trace each time the image moved on), and counts the steps done as its progress. A timeout names that step, and the steps reported so far join the wait's trace. The fake image keeps no Epicea log, so its status begins with a done row that says it recorded no baseline (GtLAgentImageStartup class>>#baselineLabel)."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-4.1 agent-workbench/client-9 the wait until the image is ready shows the agent image''s startup step while the image starts, and a timeout names the step the startup was at'>
	| aWorkSession theLabels aStart aWait aRunning theNotes |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aWorkSession system host processes imageBehavior: #hangsInItsLastStartupStep.
	aWorkSession workbench settings at: #imageStartTimeout put: 1 second.
	theLabels := (aWorkSession spec startupSteps collect: [ :each | each label ])
			asArray.
	self assert: theLabels size > 1.
	aStart := aWorkSession startImage.
	self assert: aStart isFailed description: [ aStart summary ].
	aWait := aStart steps
			detect: [ :each | each planStep action isKindOf: GtLWaitUntilImageReadyAction ].
	aRunning := 'agent image: ' , theLabels last , ' running'.
	self
		assert: aWait progressText
		equals: theLabels size printString , ' / ' , (theLabels size + 1) printString
				, ' startup steps'.
	self
		assert: (aStart summary
				endsWith: 'the image did not report ready within 0:00:00:01; its startup was at '
						, aRunning).
	theNotes := self notesIn: aWait stepTrace.
	self assert: theNotes first equals: aRunning.
	self
		assert: (theNotes second
				beginsWith: 'agent image: ' , GtLAgentImageStartup baselineLabel
						, ' done: no Epicea baseline recorded').
	self
		assert: (theNotes allButFirst: 2)
		equals: (theLabels allButLast collect: [ :each | 'agent image: ' , each , ' done' ])
				, {aRunning}.
	^ aStart
]

{ #category : 'support' }
GtLWorkbenchStartExamples >> typesOf: anOperation [
	"The JSON types of the plan's actions, nil for a block step."

	^ (anOperation plan steps collect: [ :each | each action jsonType ]) asArray
]
