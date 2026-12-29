"
I test the status of a work session derived from its facts ({{gtClass:GtLWorkSessionStatus}}).

The status covers its state, the identity of its image process, its ports, its resources and the gates of its operations.

The examples cover:
- a live image that has not reported ready is Starting ({{gtMethod:GtLWorkSessionStatusExamples>>#imageNotReadyIsStarting}})
- an image restarted outside the workbench is adopted, and the channel to its previous VM session is closed ({{gtMethod:GtLWorkSessionStatusExamples>>#adoptedAfterOutsideRestart}})
- process identity is a pid and a start time, so a reused pid is another process ({{gtMethod:GtLWorkSessionStatusExamples>>#reusedPidIsNotAlive}})
- ports another work session holds are no Conflict: Conflict means a port held by a process the workbench does not know
- resources: the monitor measures the memory of each image process and the disk of each session folder ({{gtMethod:GtLWorkSessionStatusExamples>>#resourcesMeasuredByTheMonitor}})
- the gates refuse an operation the state does not allow with its reason, such as Create on an existing work session or a second Start image
- a full running limit shows Start image refused before a click, and a read-only workbench image refuses every action with the lease's reason, said once ({{gtMethod:GtLWorkSessionStatusExamples>>#readOnlyWorkbenchImageShowsEveryActionRefusedWithTheLeaseReason}})
- the Work view says what each stop and Delete would lose, and the objects that decide it have views with their questions ({{gtMethod:GtLWorkSessionStatusExamples>>#workObjectsHaveViewsWithQuestions}}); the example below shows the rows of the Work view

{{gtExample:GtLWorkSessionStatusExamples>>#workViewSaysWhatEachStopWouldLose|codeExpanded=false|previewExpanded=true|previewShow=#gtWorkFor:|previewHeight=300}}
"
Class {
	#name : 'GtLWorkSessionStatusExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Status',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Status'
}

{ #category : 'status' }
GtLWorkSessionStatusExamples >> adoptedAfterOutsideRestart [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-11.1 an image restarted outside the workbench is adopted'>
	| aWorkSession aProcessService anOldIdentity |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aProcessService := aWorkSession system host processes.
	anOldIdentity := aWorkSession imageController identity.
	aProcessService crash: anOldIdentity.
	aProcessService spawnDetached: aWorkSession imageController imageCommand.
	aWorkSession workbench monitor probeAll.
	self
		assert: (aWorkSession imageController identity isSameProcessAs: anOldIdentity) not.
	self assert: aWorkSession imageController imageProcess isStartedOutside.
	self assert: aWorkSession status state equals: GtLWorkSessionState adopted.
	self assert: aWorkSession imageController controlChannel isVerified.
	self
		assert: (aWorkSession imageController controlChannel
				isSameVmSessionAs: aWorkSession imageController identity).
	^ aWorkSession
]

{ #category : 'examples - image state' }
GtLWorkSessionStatusExamples >> adoptionClosesTheOldChannel [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-11.1 agent-workbench/client-5.2 adopting an image restarted outside closes the channel to the previous VM session'>
	| aWorkSession aProcessService anOldChannel |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aProcessService := aWorkSession system host processes.
	anOldChannel := aWorkSession imageController controlChannel.
	self assert: anOldChannel isConnected.
	aProcessService crash: aWorkSession imageController identity.
	aProcessService spawnDetached: aWorkSession imageController imageCommand.
	aWorkSession workbench monitor probeAll.
	self assert: aWorkSession imageController imageProcess isStartedOutside.
	self assert: anOldChannel isConnected not.
	self assert: aWorkSession imageController controlChannel ~~ anOldChannel.
	^ anOldChannel
]

{ #category : 'work sessions' }
GtLWorkSessionStatusExamples >> createOnAnExistingWorkSessionIsRefusedWithAReason [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-4 agent-workbench/rule-8 gates: Create on a work session that exists is refused with the reason, like every other kind its state does not allow'>
	| aWorkSession anOperation |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	anOperation := aWorkSession submitOperation: #create.
	self assert: anOperation isRefused.
	self
		assert: (anOperation summary
				includesSubstring: 'Create needs a new work session (now Stopped').
	^ anOperation
]

{ #category : 'examples - gates' }
GtLWorkSessionStatusExamples >> fullRunningLimitShowsStartImageRefusedWithItsReason [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-4 with the image running limit reached, Start image shows the running limit reason the submissions answer, before a click'>
	| aWorkSession anAction aStart |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aWorkSession workbench settings at: #maxRunningImages put: 0.
	anAction := aWorkSession menuItems detect: [ :each | each key = #startImage ].
	self assert: anAction isAllowed not.
	self
		assert: anAction refusalReason
		equals: '0 images are running or starting; the limit is 0'.
	aStart := aWorkSession submitOperation: #startImage.
	self assert: aStart isRefused.
	self assert: aStart refusalReason equals: anAction refusalReason.
	^ anAction
]

{ #category : 'examples - image state' }
GtLWorkSessionStatusExamples >> imageNotReadyIsStarting [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-7.1 a live image that has not reported ready is Starting, not Running or Stopped: Stop and Kill are allowed, an agent launch is not'>
	| aWorkSession aProcessService |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aProcessService := aWorkSession system host processes.
	aProcessService imageBehavior: #neverReady.
	aWorkSession imageController
		lockInstallationFor: (aProcessService spawnDetached: aWorkSession imageController imageCommand).
	aWorkSession workbench monitor probeAll.
	self assert: aWorkSession status state equals: GtLWorkSessionState starting.
	self assert: (aWorkSession status allows: #killImage).
	self assert: (aWorkSession status allows: #stopImage).
	self assert: (aWorkSession status allows: #newConversation) not.
	self assert: (aWorkSession status allows: #startImage) not.
	self assert: (aWorkSession status allows: #delete) not.
	^ aWorkSession
]

{ #category : 'examples - status' }
GtLWorkSessionStatusExamples >> portsTakenByAnotherWorkSessionAreNoConflict [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-4.5 agent-workbench/request-9.12 Conflict means a port held by an unverified process; a sibling work session holding ports that a stopped one recorded is not that'>
	| aFirst aWorkbench aSecond theSharedPorts |
	aFirst := GtLWorkbenchExamples new stoppedWorkSession.
	aWorkbench := aFirst workbench.
	aSecond := (aWorkbench
			create: ((GtLWorkbenchExamples new requestIn: aWorkbench)
					title: 'Second';
					yourself)) workSession.
	GtLWorkbenchExamples new
		record: (aSecond services collect: [ :each | each port ]) asArray
		in: aFirst.
	theSharedPorts := (aFirst services collect: [ :each | each port ])
			intersection: (aSecond services collect: [ :each | each port ]).
	self assert: theSharedPorts notEmpty.
	aWorkbench monitor probe: aFirst.
	self
		assert: aFirst latestProbe listeningPorts asSet
		equals: theSharedPorts asSet.
	self assert: aFirst latestProbe foreignPorts isEmpty.
	self assert: aFirst status state equals: GtLWorkSessionState stopped.
	^ aFirst
]

{ #category : 'examples - gates' }
GtLWorkSessionStatusExamples >> readOnlyComposerSaysReadOnlyOnce [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.15 a read-only workbench image''s refusals say read-only once, with the one reason the workbench gives (GtLWorkbench>>#readOnlyReason), never read-only twice'>
	| aSecond aWorkSession |
	aSecond := GtLWorkbenchExamples new secondWorkbenchImageOnTheSameRootIsReadOnly.
	aWorkSession := aSecond workSessions first.
	aSecond monitor probe: aWorkSession.
	self
		assert: aWorkSession promptRefusalText
		equals: 'R' , aSecond readOnlyRefusal allButFirst.
	self
		assert: (aWorkSession promptRefusalText asLowercase allRangesOfSubstring: 'read-only')
				size
		equals: 1.
	self
		assert: (aSecond refusalToChange: aSecond categories)
		equals: aSecond readOnlyRefusal.
	^ aWorkSession
]

{ #category : 'examples - gates' }
GtLWorkSessionStatusExamples >> readOnlyWorkbenchImageShowsEveryActionRefusedWithTheLeaseReason [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-4 the gate an action shows is the admission gate; in a read-only workbench image every action is refused with the lease reason, the toolbar and the menu agree, and a submit is refused with the same reason'>
	| aSecond aWorkSession theReasons aStop |
	aSecond := GtLWorkbenchExamples new secondWorkbenchImageOnTheSameRootIsReadOnly.
	aWorkSession := aSecond workSessions first.
	aSecond monitor probe: aWorkSession.
	self assert: aSecond isReadOnly.
	theReasons := (aWorkSession menuItems collect: [ :each | each refusalReason ])
			asSet.
	self assert: theReasons size equals: 1.
	self assert: theReasons anyOne equals: aSecond lease readOnlyReason.
	self assert: aWorkSession toolbarMenuItems isEmpty.
	aStop := aWorkSession submitOperation: #stopImage.
	self assert: aStop isRefused.
	self assert: aStop refusalReason equals: theReasons anyOne.
	^ aWorkSession
]

{ #category : 'examples - status' }
GtLWorkSessionStatusExamples >> resourcesMeasuredByTheMonitor [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-14.3 4.1 15 the Resources view: memory per image process (ps, ends at once) and disk per session folder (du as a long command, read at the next measurement)'>
	| aWorkSession aMonitor aProcessService |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aMonitor := aWorkSession workbench monitor.
	aProcessService := aWorkSession system host processes.
	aMonitor measureResources.
	self assert: aWorkSession resources rssText equals: '512 MB'.
	self assert: aWorkSession resources diskKilobytes isNil.
	self
		assert: (aProcessService commands
				anySatisfy: [ :each | each executable = '/usr/bin/du' ]).
	self assert: aMonitor isResourceMeasureDue not.
	aMonitor measureResources.
	self assert: aWorkSession resources diskText equals: '600 MB'.
	self
		assert: aWorkSession resources printString
		equals: 'memory 512 MB · disk 600 MB'.
	^ aWorkSession workbench
]

{ #category : 'status' }
GtLWorkSessionStatusExamples >> reusedPidIsNotAlive [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-10 identity is pid + start time: a reused pid is another process'>
	| aWorkSession aProcessService aPid |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aProcessService := aWorkSession system host processes.
	aPid := aWorkSession agent currentRun identity pid.
	aProcessService crash: aWorkSession agent currentRun identity.
	aProcessService reusePid: aPid.
	self assert: (aProcessService identityOf: aPid) notNil.
	self
		assert: (aWorkSession agent currentRun identity isAliveIn: aProcessService) not.
	aWorkSession workbench monitor probeAll.
	self assert: aWorkSession status agentState equals: #ended.
	^ aWorkSession
]

{ #category : 'work sessions' }
GtLWorkSessionStatusExamples >> startImageWhileRunningIsRefused [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-4 agent-workbench/rule-8 gates: a double start is refused with the reason'>
	| aWorkSession anOperation |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	anOperation := aWorkSession startImage.
	self assert: anOperation isRefused.
	self
		assert: (anOperation summary
				includesSubstring: 'Start image needs Stopped or Image down, agent alive (now Running').
	self
		assert: (aWorkSession system host processes processesOfKind: #image) size
		equals: 1.
	^ anOperation
]

{ #category : 'examples - status' }
GtLWorkSessionStatusExamples >> workObjectsHaveViewsWithQuestions [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-25 the objects that decide lost work (the Epicea stores, the unsaved and carried work, the sent changes, the image controller) and the plan objects have views, each with its question'>
	| aWorkSession aKill aShutdown theViews |
	aWorkSession := GtLWorkbenchLifecycleExamples new
			stoppedWorkSessionWithOwnChanges.
	aKill := (aWorkSession newOperation: #killImage with: nil)
			buildSteps;
			yourself.
	aShutdown := (aWorkSession newOperation: #shutdown with: nil)
			buildSteps;
			yourself.
	theViews := {(GtLWorkSessionEpiceaStores of: aWorkSession) -> #gtOwnChangesFor:.
			(GtLWorkSessionEpiceaStores of: aWorkSession) -> #gtBaselinesFor:.
			(GtLUnsavedWork workSession: aWorkSession) -> #gtOwnWorkFor:.
			(GtLCarriedWork workSession: aWorkSession) -> #gtOwnWorkFor:.
			(GtLSentChanges in: aWorkSession directory) -> #gtFilesFor:.
			aWorkSession imageController -> #gtImageFor:.
			aShutdown -> #gtPlanFor:.
			aKill -> #gtPlanFor:.
			aWorkSession -> #gtWorkFor:}.
	theViews
		do: [ :each | 
			| aMethod |
			aMethod := each key class lookupSelector: each value.
			self assert: aMethod notNil description: [ each value , ' is missing' ].
			self assert: (aMethod hasPragmaNamed: #gtView).
			self assert: (aMethod sendsSelector: #question:).
			self
				assert: ((each key perform: each value with: GtPhlowView empty)
						isKindOf: GtPhlowEmptyView) not ].
	self
		assert: (aKill steps detect: [ :each | each label = 'Kill image' ]) isCommitPoint.
	self
		assert: (aShutdown steps detect: [ :each | each label beginsWith: 'Quit image' ])
				isCommitPoint.
	^ theViews
]

{ #category : 'examples - status' }
GtLWorkSessionStatusExamples >> workViewSaysWhatEachStopWouldLose [
	<gtExample>
	<return: #GtLWorkSession>
	<gtLRequirement: 'agent-workbench/client-13.3 the Work view of a work session answers what own work it has, where that work is kept, how many files every start replays, and what Stop image, Stop without saving, Kill image or Delete would lose now'>
	| aWorkSession theRows aFile |
	aWorkSession := GtLWorkbenchLifecycleExamples new
			stoppedWorkSessionWithOwnChanges.
	theRows := aWorkSession workRows.
	self
		assert: (theRows detect: [ :each | each first = 'Own Epicea changes' ]) second
		equals: '3 after the baselines of 2 VM sessions'.
	self
		assert: (theRows detect: [ :each | each first = 'Files replayed at every start' ])
				second
		equals: '0 files'.
	self
		assert: ((theRows detect: [ :each | each first = 'Delete loses' ]) second
				includesSubstring: '3 own Epicea changes (kept only in this image''s Epicea stores)').
	self
		assert: ((theRows detect: [ :each | each first = 'Stop image loses' ]) second
				beginsWith: 'not allowed now: ').
	self
		assert: ((theRows detect: [ :each | each first = 'Stop without saving loses' ]) second
				beginsWith: 'not allowed now: ').
	aFile := (aWorkSession directory / 'changes' / 'own-1.ombu') ensureCreateFile.
	(GtLSentChanges in: aWorkSession directory)
		record: (GtLEpiceaChangesFile on: aFile)
		changes: 1
		at: DateAndTime now.
	self
		assert: (aWorkSession workRows
				detect: [ :each | each first = 'Files replayed at every start' ]) second
		equals: '1 file'.
	^ aWorkSession
]
