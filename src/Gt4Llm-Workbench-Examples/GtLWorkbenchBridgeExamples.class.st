"
I test the workbench's operations as operations of the operation core: their repairs, their journals, and what a cut, an image restart or another lease holder does to them.

A work session's operation ({{gtClass:GtLWorkSessionOperation}}) is a {{gtClass:GtLOperation}} on the work session's target ({{gtClass:GtLWorkSessionOperationTarget}}), admitted by the workbench's runner. The examples run on a memory workbench with fakes, cut operations at chosen steps, and play an image restart ({{gtMethod:GtLWorkbench>>#resetAfterImageStart}}) or a second workbench image on the same root. They cover:
- an operation that did not end done offers its repairs (Undo, Plan again, Retry, Accept as is) with their plans, each refused with a reason when it cannot run ({{gtMethod:GtLWorkbenchBridgeExamples>>#aCutStopOffersItsRepairsWithTheirPlans}})
- a repair is exclusive and is listed in both Operations views, also after a restart ({{gtMethod:GtLWorkbenchBridgeExamples>>#aRepairShowsInBothOperationsViewsAndAfterARestart}})
- a Create cut in its folder step leaves no session folder without its descriptor ({{gtMethod:GtLWorkbenchBridgeExamples>>#aCreateCutInItsFolderStepLeavesNoSessionFolderWithoutItsDescriptor}})
- a Refresh cut at its swap stays on its old image, and its Undo removes `image.new` ({{gtMethod:GtLWorkbenchBridgeExamples>>#aRefreshCutAtItsSwapLeavesTheSessionOnItsImageAfterARestart}})
- an Undo stops what a failed operation still owns, and only Undo repairs an operation whose process still runs ({{gtMethod:GtLWorkbenchBridgeExamples>>#anOperationThatStillOwnsAProcessThatRunsIsRepairedOnlyByItsUndo}})
- an operation in flight at an image restart reads back interrupted and waits for the user ({{gtMethod:GtLWorkbenchBridgeExamples>>#anOperationInFlightAtAnImageRestartStopsAndReadsBackInterrupted}})
- another lease holder stops this image's operations and TERMs what they own ({{gtMethod:GtLWorkbenchBridgeExamples>>#anotherLeaseHolderNotedSendsTermToTheOwnedProcesses}})
- a fact a probe changes while a plan is judged makes it stale by name, a submit twice is refused by a record, and read-only kinds run beside another operation ({{gtMethod:GtLWorkbenchBridgeExamples>>#aFactThatAProbeChangesWhileAPlanIsJudgedMakesItStaleByName}})
- Create and Delete journal in the workbench target's journal, and the work session's target has its id from the Create's first line ({{gtMethod:GtLWorkbenchBridgeExamples>>#aCreateAndADeleteJournalInTheWorkbenchTargetsJournal}})

{{gtExample:GtLWorkbenchBridgeExamples>>#aCutStopOffersItsRepairsWithTheirPlans|codeExpanded=false|previewExpanded=true|previewShow=#gtSummaryFor:|previewHeight=250}}
"
Class {
	#name : 'GtLWorkbenchBridgeExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Operations',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Operations'
}

{ #category : 'examples' }
GtLWorkbenchBridgeExamples >> aChangeOfCodePolicyCutAfterItsWriteIsUndoneToTheOldPolicy [
	"A probe of the cut between the descriptor write of Change agent image code and its stepEnded line. Read back by another workbench image, the change is interrupted at that step, with the write of the old code policy as its pending undo: Undo puts the old policy back into session.json."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.17 agent-workbench/request-17.2 a change of code policy cut after its write is undone to the old policy'>
	| aWorkSession aChange aJournal theLines aCut anOther aRow anInterrupted anUndo thePolicy |
	aWorkSession := (GtLWorkbenchCodePolicyExamples new
			createWith: #own
			imageCode: nil) workSession.
	thePolicy := [ :aSession | 
		(((GtLCanonicalJson
			readFile: (aSession fileNamed: GtLWorkSessionDescriptor fileName)) at: 'spec')
			at: 'image') at: 'codePolicy' ].
	aChange := aWorkSession
			submitOperation: #changeCodePolicy
			with: GtLNewerCodePolicy new.
	self assert: aChange isDone description: [ aChange summary ].
	self assert: ((thePolicy value: aWorkSession) at: 'type') equals: 'newer'.
	aJournal := aWorkSession directory / 'journal.jsonl'.
	theLines := aJournal contents lines.
	aCut := theLines
			detectIndex: [ :each | 
				| aLine |
				aLine := STONJSON fromString: each.
				(aLine at: 'event') = 'stepStarted'
					and: [ (aLine at: 'step') = 2 and: [ (aLine at: 'operation') = aChange id ] ] ].
	aJournal
		writeStreamDo: [ :aStream | 
			aStream truncate.
			(theLines first: aCut)
				do: [ :each | 
					aStream
						nextPutAll: each;
						lf ] ].
	anOther := self
			anotherWorkbenchImageOn: aWorkSession workbench
			vmSession: 'vm-after-the-cut'.
	anOther monitor probeAll.
	aRow := anOther workSessionNamed: aWorkSession name.
	anInterrupted := aRow operations detect: [ :each | each id = aChange id ].
	self
		assert: anInterrupted summary
		equals: 'Change agent image code interrupted at Write session.json'.
	anUndo := aRow operationTarget environment runner
			submit: (anInterrupted planUndoOn: aRow operationTarget).
	self assert: anUndo isDone description: [ anUndo summary ].
	self assert: ((thePolicy value: aRow) at: 'type') equals: 'own'.
	self assert: aRow spec codePolicy class equals: GtLOwnCodePolicy.
	^ anUndo
]

{ #category : 'examples' }
GtLWorkbenchBridgeExamples >> aCheckOfAWorkbenchOperationRunsOnAReadOnlyHost [
	"The host of a workbench's operations, the workbench's own (GtLWorkbenchSystem>>#host), has a read-only copy, on which checks run: it reads the processes of its processes service and refuses every change."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-6 checks of a workbench operation are decided on a read only host, which reads and refuses every change'>
	| aWorkbench aProcessService aProcess aHost theRefused |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aProcessService := aWorkbench system host processes.
	aProcess := aProcessService newProcess: #long command: nil.
	aHost := aWorkbench operationEnvironment host asReadOnly.
	self assert: aHost isReadOnly.
	self assert: aWorkbench operationEnvironment host isReadOnly not.
	self assert: (aHost isAlive: aProcess identity).
	self assert: (aHost processTreeOf: aProcess identity) size equals: 1.
	theRefused := {[ aHost spawn: nil ].
			[ aHost run: nil ].
			[ aHost signal: 'TERM' treeOf: aProcess identity ].
			[ aHost kill: aProcess identity ].
			[ aHost freezeTreesOf: {aProcess identity} ]}
			select: [ :each | 
				[ each value.
				false ] on: GtLReadOnlyHostRefusal do: [ :anError | anError return: true ] ].
	self assert: theRefused size equals: 5.
	self assert: (aHost isAlive: aProcess identity).
	^ aHost
]

{ #category : 'examples' }
GtLWorkbenchBridgeExamples >> aCrashSeenBeforeAStopIsAdmittedMakesItsPlanStaleThroughItsBasis [
	"The Stop image plan read saveRefusal into its basis. A probe of the monitor that finds the image crashed before the admission compares the basis again changes that fact, so the plan is stale, and the refusal names the fact."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-6 a plan has the facts it was planned from as its basis: a fact changed before the admission makes it stale, and its refusal names the fact'>
	| aWorkSession aStop |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aStop := (aWorkSession menuItems detect: [ :each | each kind key = #stopImage ])
			plan.
	self
		submit: aStop
		to: aWorkSession
		withExampleRule: [ aWorkSession system host processes
				crash: aWorkSession imageController identity.
			aWorkSession workbench monitor probe: aWorkSession.
			nil ].
	self assert: aStop isRefused.
	self assert: (aStop refusalReason beginsWith: 'the plan is stale: ').
	self
		assert: (aStop refusalReason
				includesSubstring: 'saveRefusal: was null, is "the image process is not running"').
	self assert: (aStop refusalReason endsWith: '; show the plan again').
	^ aStop
]

{ #category : 'examples' }
GtLWorkbenchBridgeExamples >> aCreateAndADeleteJournalInTheWorkbenchTargetsJournal [
	"Create makes the work session's folder and Delete removes it, so both journal in the workbench target's journal (the root's journal.jsonl); the other operations of the work session journal in its own."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-13 Create and Delete journal in the workbench target''s journal: the work session''s folder does not exist before Create nor after Delete'>
	| aRequest aCreate aWorkSession aWorkbenchJournal aStopImage aDelete |
	aRequest := GtLWorkbenchExamples new request.
	aCreate := aRequest workbench create: aRequest.
	self assert: aCreate isDone description: [ aCreate summary ].
	aWorkSession := aCreate workSession.
	aWorkbenchJournal := aRequest workbench operationEnvironment workbenchTarget journal.
	self assert: aCreate plan journalsInParent.
	self assert: ((aWorkbenchJournal operationAt: aCreate id) ifNotNil: [ :each | each isDone ]) equals: true.
	self assert: (aWorkSession operationTarget journal operationAt: aCreate id) isNil.
	self assert: aWorkSession stopAgent isDone.
	aStopImage := aWorkSession stopImage.
	self assert: aStopImage isDone.
	self assert: (aWorkbenchJournal operationAt: aStopImage id) isNil.
	self assert: (aWorkSession operationTarget journal operationAt: aStopImage id) isDone.
	aDelete := aWorkSession delete.
	self assert: aDelete isDone description: [ aDelete summary ].
	self assert: aDelete plan journalsInParent.
	self assert: (aWorkbenchJournal operationAt: aDelete id) isDone.
	^ aWorkbenchJournal
]

{ #category : 'examples' }
GtLWorkbenchBridgeExamples >> aCreateCutAtItsFolderStepIsUndoneKeepingItsBeaconFiles [
	"A probe of the cut between the folder step's perform and its stepEnded line: the root journal ends at that step's stepStarted, the folder holds its session.json and a Beacon file, and no process runs. The session is named when the plan is made, so read from disk by another workbench image the folder is a row whose operations include the interrupted Create, with the folder's removal as its pending undo. Its Undo removes the folder and the row, and keeps the Beacon file under the workbench logs."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.2 a Create cut at its folder step is an operation of its row, and its Undo removes the folder'>
	<gtLRequirement: 'agent-workbench/request-17.5 an undone Create keeps every Beacon file of its folder'>
	| aWorkSession aWorkbench aCreateId theLines aCut anOther aRow aCreate anUndo aKept |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkbench := aWorkSession workbench.
	aCreateId := (aWorkSession operations
			detect: [ :each | each kindKey = #create ]) id.
	theLines := aWorkbench layout journalFile contents lines.
	aCut := theLines
			detectIndex: [ :each | 
				| aLine |
				aLine := STONJSON fromString: each.
				(aLine at: 'event') = 'stepStarted' and: [ (aLine at: 'step') = 2 ] ].
	aWorkbench layout journalFile
		writeStreamDo: [ :aStream | 
			aStream truncate.
			(theLines first: aCut)
				do: [ :each | 
					aStream
						nextPutAll: each;
						lf ] ].
	(aWorkSession directory / 'journal.jsonl') ensureDelete.
	#(#image #agent)
		do: [ :aKind | 
			(aWorkSession system host processes processesOfKind: aKind)
				do: [ :each | aWorkSession system host processes crash: each identity ] ].
	(aWorkSession directory / 'logs') ensureCreateDirectory.
	aWorkSession directory / 'logs' / 'beacon-agent.jsonl'
		writeStreamDo: [ :aStream | aStream nextPutAll: '{}' ].
	anOther := self
			anotherWorkbenchImageOn: aWorkbench
			vmSession: 'vm-after-the-cut'.
	anOther monitor probeAll.
	aRow := anOther workSessionNamed: aWorkSession name.
	aCreate := aRow operations detect: [ :each | each id = aCreateId ].
	self
		assert: aCreate summary
		equals: 'Create interrupted at Create session folder'.
	anUndo := anOther operationEnvironment runner
			submit: (aCreate planUndoOn: aRow operationTarget).
	self assert: anUndo isDone description: [ anUndo summary ].
	self assert: aRow directory exists not.
	self assert: anOther workSessions isEmpty.
	aKept := anOther layout logsDirectory / 'sessions' / aRow name.
	self
		assert: ((aKept allChildrenMatching: 'beacon-agent.jsonl')
				collect: [ :each | each contents ]) asArray
		equals: #('{}').
	^ anUndo
]

{ #category : 'examples' }
GtLWorkbenchBridgeExamples >> aCreateCutInItsFolderStepLeavesNoSessionFolderWithoutItsDescriptor [
	"An image that quits inside the folder step of a Create, once the folder is made and its ports allocated (seen by the Beacon signal of the allocation), before its session.json is written: the folder was made under creating, so the sessions folder holds no folder without a descriptor, and the next activation removes the one left in creating."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.2 a Create cut inside its folder step leaves no session folder without its session.json, and the next activation removes what it made'>
	| aRequest aWorkbench aReached aMarker aName aSessionFolderSeen aCreate aMade aNext |
	aRequest := GtLWorkbenchExamples new request.
	aWorkbench := aRequest workbench.
	self inTheBackground: aWorkbench system.
	aWorkbench beaconLog startEmitter.
	aReached := Semaphore new.
	aMarker := Object new.
	Beacon instance announcer
		when: GtLPortSignal
		do: [ :aSignal | 
			(aSignal origin == aWorkbench
				and: [ aName isNil and: [ aSignal eventName = 'allocated' ] ])
				ifTrue: [ aName := aSignal data at: 'workSession'.
					aSessionFolderSeen := (aWorkbench layout sessionsDirectory / aName) exists.
					aReached signal.
					Semaphore new waitTimeoutSeconds: 30 ] ]
		for: aMarker.
	[ aCreate := aWorkbench create: aRequest.
	self assert: (aReached waitTimeoutSeconds: 30) not ]
		ensure: [ Beacon instance announcer unsubscribe: aMarker ].
	self restartTheImageOf: aWorkbench.
	self waitForTheEndOf: aCreate.
	self assert: aCreate state equals: #abandoned.
	self assert: aSessionFolderSeen not.
	self assert: (aWorkbench layout sessionsDirectory / aName) exists not.
	aMade := aWorkbench layout creatingDirectory / aName.
	self assert: aMade exists.
	aWorkbench lease release.
	aNext := GtLWorkbench root: aWorkbench layout root system: aWorkbench system.
	[ aNext activate ] ensure: [ aNext monitor stop ].
	self assert: aMade exists not.
	self assert: aNext workSessions isEmpty.
	self assert: aNext monitor errors isEmpty.
	^ aNext
]

{ #category : 'examples' }
GtLWorkbenchBridgeExamples >> aCreateCutWhileItsImageStartsIsUndoneWithoutACrash [
	"A probe of a GT image that quit while its Create waited for the agent image it started: the Create's lines end at that step's stepStarted and the image process lives on. Read from disk by another workbench image, the row's image is the one the interrupted Create started, which the work session holds; the Create's Undo stops that process tree once a person confirmed it (it loses the unsaved work of that image, of its work session), and the image that ended is not a crash: the Undo stopped it."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.2 the Undo of a Create cut after its image started stops that image, and the image it stopped is no crash'>
	| aWorkSession aWorkbench aCreate aCreateId aCutIndex aCutSeq anOther aRow aCreateBack anUndoPlan anUndo |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkbench := aWorkSession workbench.
	aCreate := aWorkSession operations detect: [ :each | each kindKey = #create ].
	aCreateId := aCreate id.
	aCutIndex := (aCreate plan steps
			detect: [ :each | each label = 'Wait until the image is ready' ]) index.
	aCutSeq := nil.
	{aWorkbench layout journalFile.
		aWorkSession directory / 'journal.jsonl'}
		do: [ :aFile | 
			aFile exists
				ifTrue: [ (aFile contents lines
						detect: [ :each | 
							| aLine |
							aLine := STONJSON fromString: each.
							(aLine at: 'operation' ifAbsent: [ nil ]) = aCreateId
								and: [ (aLine at: 'event') = 'stepStarted' and: [ (aLine at: 'step') = aCutIndex ] ] ]
						ifNone: [ nil ])
						ifNotNil: [ :aLine | aCutSeq := (STONJSON fromString: aLine) at: 'seq' ] ] ].
	self assert: aCutSeq notNil.
	{aWorkbench layout journalFile.
		aWorkSession directory / 'journal.jsonl'}
		do: [ :aFile | 
			| theKept |
			aFile exists
				ifTrue: [ theKept := aFile contents lines
							reject: [ :each | 
								| aLine |
								aLine := STONJSON fromString: each.
								(aLine at: 'operation' ifAbsent: [ nil ]) = aCreateId
									and: [ (aLine at: 'seq' ifAbsent: [ 0 ]) > aCutSeq ] ].
					aFile
						writeStreamDo: [ :aStream | 
							aStream truncate.
							theKept
								do: [ :each | 
									aStream
										nextPutAll: each;
										lf ] ] ] ].
	anOther := self
			anotherWorkbenchImageOn: aWorkbench
			vmSession: 'vm-after-the-cut'.
	anOther monitor probeAll.
	aRow := anOther workSessionNamed: aWorkSession name.
	aCreateBack := aRow operations detect: [ :each | each id = aCreateId ].
	self
		assert: aCreateBack summary
		equals: 'Create interrupted at Wait until the image is ready'.
	anUndoPlan := aCreateBack planUndoOn: aRow operationTarget.
	self assert: anUndoPlan needsConfirmation.
	self
		assert: (anUndoPlan losses collect: [ :each | each targetId ]) asArray
		equals: {aRow operationTarget id}.
	anUndo := anOther operationEnvironment runner
			submit: anUndoPlan
			confirmed: anUndoPlan digest
			requester: nil
			cause: nil
			parent: nil.
	self assert: anUndo isDone description: [ anUndo summary ].
	anOther monitor probe: aRow.
	self assert: aRow imageController imageProcess isNil.
	self assert: aRow imageController lastCrash isNil.
	self
		assert: (aRow status printString includesSubstring: 'no operation stopped it') not.
	^ anUndo
]

{ #category : 'examples' }
GtLWorkbenchBridgeExamples >> aCreateInFlightAtAnImageRestartLeavesItsWorkSessionOpenToTheNextOperation [
	"An image saved while Create waits for the new image starts again in a new VM session: Create stops, without its end, and its line in the workbench target's journal reads back interrupted. The image it started is left as it is, never signalled, since an interrupted operation waits for the user: the work session takes the next operations, here Stop, which stops that image, then Delete."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-3 a Create in flight at an image restart leaves its work session open to the next operation, and the image it started is not signalled'>
	| aRequest aWorkbench aCreate aWorkSession theImages aStop aDelete |
	aRequest := GtLWorkbenchExamples new request.
	aWorkbench := aRequest workbench.
	self inTheBackground: aWorkbench system.
	aWorkbench settings at: #imageStartTimeout put: 30 seconds.
	aWorkbench system host processes imageBehavior: #neverReady.
	aCreate := aWorkbench create: aRequest.
	self
		waitUntil: [ aCreate currentStep notNil
				and: [ aCreate currentStep label = 'Wait until the image is ready' ] ].
	aWorkSession := aCreate workSession.
	self restartTheImageOf: aWorkbench.
	self waitForTheEndOf: aCreate.
	self assert: aCreate state equals: #abandoned.
	self
		assert: (aCreate target operations detect: [ :each | each id = aCreate id ]) state
		equals: #interrupted.
	theImages := aWorkbench system host processes processesOfKind: #image.
	self assert: theImages size equals: 1.
	self assert: theImages first signals isEmpty.
	self waitUntil: [ aWorkSession submissions current isNil ].
	aWorkbench monitor probe: aWorkSession.
	aStop := aWorkSession stopImage.
	self assert: (aStop waitWithin: 10 seconds) kind equals: #done.
	aDelete := aWorkSession delete.
	self assert: (aDelete waitWithin: 10 seconds) kind equals: #done.
	^ aDelete
]

{ #category : 'examples' }
GtLWorkbenchBridgeExamples >> aCreateRefusedByItsRequestIsSettledAndAnswersItsWait [
	"A Create whose request has problems is refused before it is submitted; like every refusal it ends at once for a script: whenEnded: runs at once and waitWithin: answers the refused outcome."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.7 a Create refused by its request runs whenEnded: at once and answers waitWithin: with its refusal'>
	| aWorkbench aRequest aCreate isSettled |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aRequest := aWorkbench newRequest
			profile: (aWorkbench profiles
					detect: [ :each | each name = 'Existing installation + Claude in Terminal' ]);
			yourself.
	self assert: aRequest validate notEmpty.
	aCreate := aWorkbench create: aRequest.
	self assert: aCreate isRefused.
	isSettled := false.
	aCreate whenEnded: [ :anOperation | isSettled := true ].
	self assert: isSettled.
	self assert: (aCreate waitWithin: 1 second) kind equals: #refused.
	self
		assert: (aCreate waitWithin: 1 second) reason
		equals: aCreate refusalReason.
	^ aCreate
]

{ #category : 'examples' }
GtLWorkbenchBridgeExamples >> aCreateStoppedByAnImageStartBeforeItsFolderLeavesNoRow [
	"An image saved after a Create was admitted, before its folder step, starts again: the Create stops, abandoned, and runs no end hook, yet it wrote nothing, so it leaves no row and no target, as a Create cancelled there does."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-12.1 a Create stopped by an image start before its folder step leaves no row and no target'>
	| aRequest aWorkbench aScheduler theTargetsBefore aCreate |
	aRequest := GtLWorkbenchExamples new request.
	aWorkbench := aRequest workbench.
	aWorkbench system scheduler: (aScheduler := GtLSteppedScheduler new).
	theTargetsBefore := aWorkbench operationEnvironment targets size.
	aCreate := aWorkbench create: aRequest previewed: aRequest preview.
	self assert: aWorkbench workSessions size equals: 1.
	self restartTheImageOf: aWorkbench.
	[ aScheduler pending isEmpty ] whileFalse: [ aScheduler runNext ].
	aWorkbench monitor probeAll.
	self assert: aCreate state equals: #abandoned.
	self assert: aWorkbench workSessions isEmpty.
	self
		assert: aWorkbench operationEnvironment targets size
		equals: theTargetsBefore.
	^ aCreate
]

{ #category : 'fixtures' }
GtLWorkbenchBridgeExamples >> aCutStartImageReadBackBy: aBlock [
	"A Start image cut after its wait step reads back interrupted in another workbench image; its image is stopped there, so the Start can be planned again. Answers the work session's row in that image and the read-back Start, after aBlock got the row (to set up the fakes)."

	| aPair |
	aPair := self aCutStartImageReadBackWhileItsImageRuns.
	self assert: aPair key stopImage isDone.
	aBlock value: aPair key.
	^ aPair
]

{ #category : 'fixtures' }
GtLWorkbenchBridgeExamples >> aCutStartImageReadBackWhileItsImageRuns [
	"A Start image cut after its wait step reads back interrupted in another workbench image, where its image still runs: the work session holds that image (its image process). Answers the work session's row in that image and the read-back Start."

	| aWorkSession aStart aJournal theLines aCut anOther aRow aReadBack |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aStart := aWorkSession startImage.
	self assert: aStart isDone description: [ aStart summary ].
	aJournal := aWorkSession directory / 'journal.jsonl'.
	theLines := aJournal contents lines.
	aCut := theLines
			detectIndex: [ :each | 
				| aLine |
				aLine := GtLCanonicalJson read: each.
				(aLine at: 'event') = 'stepEnded'
					and: [ (aLine at: 'step') = 6
							and: [ (aLine at: 'operation' ifAbsent: [ nil ]) = aStart id ] ] ].
	aJournal
		writeStreamDo: [ :aStream | 
			aStream truncate.
			(theLines first: aCut)
				do: [ :each | 
					aStream
						nextPutAll: each;
						lf ] ].
	anOther := self
			anotherWorkbenchImageOn: aWorkSession workbench
			vmSession: 'vm-plan-again-start'.
	anOther monitor probeAll.
	aRow := anOther workSessionNamed: aWorkSession name.
	aReadBack := aRow operations detect: [ :each | each id = aStart id ].
	self assert: aReadBack state equals: #interrupted.
	^ aRow -> aReadBack
]

{ #category : 'examples' }
GtLWorkbenchBridgeExamples >> aCutStopOffersItsRepairsWithTheirPlans [
	"A cut Stop read back interrupted offers Undo, Plan again and Accept as is, as actions and in the menu of its row in the Operations view. Each shows an operation of the work session with its plan, not submitted; a refused one is named after the Stop, says why in its Outcome view and offers no Run, and Run submits the one chosen. Once repaired, the Stop offers none."

	<gtExample>
	<return: #GtLWorkSessionOperation>
	<gtLRequirement: 'agent-workbench/request-17.2 an operation that did not end done offers its repairs with their plans, and Run submits the one chosen'>
	| aPair aRow aReadBack theActions anUndo aPlanAgain anAcceptAsIs aRun |
	aPair := self aCutStopReadBackOnARunningImage.
	aRow := aPair key.
	aReadBack := aPair value.
	self assert: aReadBack isRepairable.
	theActions := {aReadBack gtUndoActionFor: GtPhlowAction noAction.
			aReadBack gtPlanAgainActionFor: GtPhlowAction noAction.
			aReadBack gtAcceptAsIsActionFor: GtPhlowAction noAction}.
	self
		assert: (theActions collect: [ :each | each label asString ])
		equals: #('Undo…' 'Plan again…' 'Accept as is…').
	self
		assert: ((aRow gtOperationsFor: GtPhlowView empty) contextMenuActions
				collect: [ :each | each label asString ]) asArray
		equals: #('Undo…' 'Plan again…' 'Accept as is…').
	anUndo := aReadBack repairOrWhyNot: #undo.
	self
		assert: anUndo outcomeRows last
		equals: 'Refused' -> 'nothing of Stop image is left to undo'.
	self assert: anUndo label equals: 'Undo Stop image'.
	self
		assert: (anUndo gtRunPlanActionFor: GtPhlowAction noAction) class
		equals: GtPhlowNoAction.
	anAcceptAsIs := aReadBack repairOrWhyNot: #acceptAsIs.
	self assert: anAcceptAsIs isPlan.
	self assert: anAcceptAsIs plan refusal isNil.
	aPlanAgain := aReadBack repairOrWhyNot: #planAgain.
	self assert: aPlanAgain isPlan.
	self assert: aPlanAgain label equals: 'Plan again Stop image'.
	self
		assert: (aPlanAgain steps collect: [ :each | each label ]) asArray
		equals: (aPlanAgain plan steps collect: [ :each | each label ]) asArray.
	self
		assert: (aPlanAgain gtRunPlanActionFor: GtPhlowAction noAction) label asString
		equals: 'Run'.
	aRun := aRow submit: aPlanAgain.
	self assert: aRun isDone description: [ aRun summary ].
	self assert: (aRow system host processes processesOfKind: #image) isEmpty.
	aReadBack := aRow operations detect: [ :each | each id = aReadBack id ].
	self assert: aReadBack isRepairable not.
	self
		assert: (aReadBack gtPlanAgainActionFor: GtPhlowAction noAction) class
		equals: GtPhlowNoAction.
	self
		assert: (aReadBack repairOrWhyNot: #undo)
		equals: 'Stop image has no repair: it was repaired by Plan again Stop image'.
	^ aRun
]

{ #category : 'examples' }
GtLWorkbenchBridgeExamples >> aCutStopReadBackOnARunningImage [
	"A Stop image cut after its first step reads back interrupted in another workbench image, whose image was started again since: a Plan again of it plans the Stop from fresh facts. The Create, the Stop and the Start start a minute apart. Answers the work session's row there and the read-back Stop."

	| aWorkSession aStop aJournal theLines aCut anOther aRow aReadBack |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkSession system clock advance: 1 minute.
	aStop := aWorkSession stopImage.
	self assert: aStop isDone description: [ aStop summary ].
	aJournal := aWorkSession directory / 'journal.jsonl'.
	theLines := aJournal contents lines.
	aCut := theLines
			detectIndex: [ :each | 
				| aLine |
				aLine := GtLCanonicalJson read: each.
				(aLine at: 'event') = 'stepEnded'
					and: [ (aLine at: 'step') = 1
							and: [ (aLine at: 'operation' ifAbsent: [ nil ]) = aStop id ] ] ].
	aJournal
		writeStreamDo: [ :aStream | 
			aStream truncate.
			(theLines first: aCut)
				do: [ :each | 
					aStream
						nextPutAll: each;
						lf ] ].
	anOther := self
			anotherWorkbenchImageOn: aWorkSession workbench
			vmSession: 'vm-cut-stop-running'.
	anOther monitor probeAll.
	aRow := anOther workSessionNamed: aWorkSession name.
	aReadBack := aRow operations detect: [ :each | each id = aStop id ].
	self assert: aReadBack state equals: #interrupted.
	aWorkSession system clock advance: 1 minute.
	self assert: aRow startImage isDone.
	^ aRow -> aReadBack
]

{ #category : 'examples' }
GtLWorkbenchBridgeExamples >> aFactThatAProbeChangesWhileAPlanIsJudgedMakesItStaleByName [
	"The runner judges a plan outside its mutex. A probe of the monitor that finds a fact changed meanwhile (here the image crashed, while the runner asks the plan's planner) makes the plan stale when the runner checks the facts' generation inside its mutex, and the refusal names the facts. The Kill plan's basis (imageIdentity, unsavedWorkReadable) does not change with the crash, so only that check catches it."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-6 a fact that a probe changes while the plan is judged makes it stale, by name'>
	| aWorkSession aKill |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aKill := (aWorkSession menuItems detect: [ :each | each kind key = #killImage ])
			plan.
	aKill plan
		planner: (GtLExampleStepsPlanner
				judging: #killImage
				refusing: [ aWorkSession system host processes
						crash: aWorkSession imageController identity.
					aWorkSession workbench monitor probe: aWorkSession.
					nil ]).
	aWorkSession submissions submit: aKill confirmed: aKill plan digest.
	self assert: aKill isRefused.
	self assert: (aKill refusalReason beginsWith: 'the plan is stale: ').
	self
		assert: (aKill refusalReason includesSubstring: 'changed while it was judged').
	self assert: (aKill refusalReason includesSubstring: 'crash').
	self assert: (aKill refusalReason endsWith: '; show the plan again').
	^ aKill
]

{ #category : 'examples' }
GtLWorkbenchBridgeExamples >> aFailedPlanAgainOfACutStartImageStopsTheImageItStarted [
	"Plan again of a cut Start image whose image fails its startup fails, and, as every Start that fails, stops the image it spawned: no image process is left, and the work session is stopped."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.2 agent-workbench/rule-7 a Plan again of a cut Start image that fails stops the image it started'>
	| aPair aRow aReadBack aRepair |
	aPair := self
			aCutStartImageReadBackBy: [ :aRowToSetUp | aRowToSetUp system host processes imageBehavior: #failsStartup ].
	aRow := aPair key.
	aReadBack := aPair value.
	aRepair := aRow workbench operationEnvironment runner
			submit: (aReadBack planAgainOn: aRow operationTarget).
	self assert: aRepair isFailed description: [ aRepair summary ].
	self assert: (aRepair isKindOf: GtLWorkSessionOperation).
	self assert: (aRow system host processes processesOfKind: #image) isEmpty.
	aRow workbench monitor probe: aRow.
	self assert: aRow status state key equals: #stopped.
	^ aRepair
]

{ #category : 'examples' }
GtLWorkbenchBridgeExamples >> aFolderStepThatFailsAfterMakingItsFolderRemovesIt [
	"Create's folder step fails after it made its folder in creating and allocated the ports: here its session.json cannot be written (a folder stands where the file belongs). The undo of the folder step removes the folder in creating; nothing is in the sessions folder and no row is left."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.2 the undo of a folder step that failed after making its folder removes the folder in creating'>
	| aRequest aWorkbench aName aCreate |
	aRequest := GtLWorkbenchExamples new request.
	aWorkbench := aRequest workbench.
	aCreate := self
			create: aRequest
			doingAtItsPortAllocation: [ :theName | 
				aName := theName.
				(aWorkbench layout creatingDirectory / theName / 'session.json' / 'a-file')
					ensureCreateFile ].
	self assert: aName notNil.
	self assert: aCreate isFailed description: [ aCreate summary ].
	self assert: aCreate failedStep label equals: 'Create session folder'.
	self
		assert: (aCreate events
				anySatisfy: [ :each | each name = #undoEnded or: [ each name = 'undoEnded' ] ]).
	self assert: (aWorkbench layout creatingDirectory / aName) exists not.
	self assert: (aWorkbench layout sessionsDirectory / aName) exists not.
	self
		assert: (aWorkbench workSessions noneSatisfy: [ :each | each name = aName ]).
	^ aCreate
]

{ #category : 'examples' }
GtLWorkbenchBridgeExamples >> aLiveUndoIsListedLikeTheOperationsOfItsWorkSession [
	"An Undo of a work session's operation is an operation of the work session, listed once among its operations. The Operations view renders every cell of each, and the Undo has the label another workbench image reads back from the journal."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.2 the operations of a work session, an Undo among them, are listed with when, what, who asked and how each ended, as another workbench image reads them back'>
	| anUndo aWorkSession aView theCells anOther aReadBack |
	anUndo := self aChangeOfCodePolicyCutAfterItsWriteIsUndoneToTheOldPolicy.
	aWorkSession := anUndo target workSession.
	self assert: (aWorkSession operations includes: anUndo).
	self assert: (anUndo isKindOf: GtLWorkSessionOperation).
	self
		assert: (aWorkSession operations select: [ :each | each == anUndo ]) size
		equals: 1.
	aView := aWorkSession gtOperationsFor: GtPhlowView empty.
	theCells := aWorkSession operations reversed
			withIndexCollect: [ :anOperation :aRow | 
				aView columns
					withIndexCollect: [ :aColumn :aColumnIndex | 
						aColumn
							computeItemValuesFor: anOperation
							rowIndex: aRow
							columnIndex: aColumnIndex ] ].
	self
		assert: (theCells
				allSatisfy: [ :aRow | aRow noneSatisfy: [ :each | each isErrorItemValue ] ]).
	self
		assert: (theCells first collect: [ :each | each itemText asString ]) allButFirst asArray
		equals: {'Undo Change agent image code'.
				'done'.
				'API'.
				'Undo Change agent image code done; repairs '
					, anUndo repairedOperation labelWithStart}.
	aWorkSession workbench lease release.
	aWorkSession workbench beaconLog stopWriting.
	anOther := self
			anotherWorkbenchImageOn: aWorkSession workbench
			vmSession: 'vm-reading-the-undo'.
	anOther monitor probeAll.
	aReadBack := (anOther workSessionNamed: aWorkSession name) operations
			detect: [ :each | each id = anUndo id ].
	self assert: aReadBack label equals: anUndo label.
	self assert: aReadBack requestedBy equals: anUndo requestedBy.
	^ aView
]

{ #category : 'examples' }
GtLWorkbenchBridgeExamples >> aPlanNeverShownIsJudgedOnceTheWorkSessionIsFree [
	"A plan that was not shown is judged once its gate found no other operation on the work session: while another operation runs it is refused as busy, also when that operation was admitted between its gate and the runner (here from inside its gate), never as stale; once that operation ended, the next plan is admitted."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-6 a plan never shown is judged once the work session is free, so the operation before never makes it stale'>
	| aWorkSession isWaiting aRunning aBusy aRaced aNext |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	self inTheBackground: aWorkSession system.
	isWaiting := false.
	aRaced := aWorkSession newOperation: #refreshConfiguration with: nil.
	self
		submit: aRaced
		to: aWorkSession
		withExampleRule: [ aRunning := GtLExampleStepsPlanner
					submit: #refreshConfiguration
					in: aWorkSession
					steps: [ :aPlanner | 
						aPlanner
							addStep: 'Wait'
							do: [ :aStep | 
								isWaiting := true.
								aStep
									waitFor: 'the example'
									until: [ isWaiting not ]
									timeout: 10 seconds ] ].
			self waitUntil: [ isWaiting ].
			nil ].
	self assert: aRaced isRefused.
	self assert: aRaced refusalReason equals: 'busy with ' , aRunning label.
	aBusy := aWorkSession submitOperation: #refreshConfiguration.
	self assert: aBusy isRefused.
	self assert: (aBusy refusalReason beginsWith: 'busy with ').
	isWaiting := false.
	aRunning waitWithin: 10 seconds.
	aNext := aWorkSession submitOperation: #refreshConfiguration.
	self assert: (aNext waitWithin: 10 seconds) kind equals: #done.
	^ aNext
]

{ #category : 'examples' }
GtLWorkbenchBridgeExamples >> aPlanShownOnAWorkSessionWhoseJournalCannotBeReadSaysWhy [
	"A work session whose journal cannot be read back (here journal.jsonl is a folder) refuses every operation that changes it; the plan a menu shows says so before anything is submitted, with the same text as the refusal at submit."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.2 agent-workbench/rule-21 a plan shown on a work session whose journal cannot be read says why it is refused'>
	| aWorkSession anOther aRow aReason aPlan aRun |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	(aWorkSession directory / 'journal.jsonl')
		ensureDelete;
		ensureCreateDirectory.
	anOther := self
			anotherWorkbenchImageOn: aWorkSession workbench
			vmSession: 'vm-journal-is-a-folder'.
	aRow := anOther workSessionNamed: aWorkSession name.
	aReason := aRow operationTarget ensureRestored.
	self assert: (aReason includesSubstring: 'cannot be read').
	aPlan := (aRow menuItems detect: [ :each | each key = #startImage ]) plan.
	self assert: aPlan plan refusal equals: aReason.
	aRun := aRow submit: aPlan.
	self assert: aRun refusalReason equals: aReason.
	^ aPlan
]

{ #category : 'examples' }
GtLWorkbenchBridgeExamples >> aRefreshCutAtItsSwapIsUndoneByTheNextWorkbenchImage [
	"A probe of a GT image that quit while its Refresh image swapped the new image in: the session's own work was carried (changes/carried-<its operation id>.ombu, recorded in changes/sent.json, with the startup step that replays it), and the swap never ran. Read back by another workbench image, the Refresh is interrupted, and its Undo forgets the carried file, so the old image, which has that work already, does not replay it at its next start."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-10.4 the undo of carrying the session''s own work removes the carried file, its sent record and the replay step it added, also for a Refresh cut at its swap and read back after a restart'>
	| aWorkSession aRefresh aSwap aMarker anOther aRow aReadBack anUndo |
	aWorkSession := GtLWorkbenchLifecycleExamples new
			stoppedWorkSessionWithOwnChanges.
	aRefresh := aWorkSession newOperation: #refreshImage with: nil.
	aRefresh buildSteps.
	aSwap := aRefresh plan steps
			detect: [ :each | each label = 'Swap in the new image' ].
	aMarker := Object new.
	aRefresh announcer
		when: GtLOperationChanged
		do: [ :anAnnouncement | 
			(aRefresh stateOfStep: aSwap) = #running
				ifTrue: [ aRefresh stopAfterRestartBecause: 'the workbench image quits at the swap' ] ]
		for: aMarker.
	[ aWorkSession submissions submit: aRefresh confirmed: nil ]
		ensure: [ aRefresh announcer unsubscribe: aMarker ].
	self
		assert: ((GtLSentChanges in: aWorkSession directory)
				includes: (GtLCarriedWork fileNameOf: aRefresh id)).
	self assert: aWorkSession replaysSentChangesAtStart.
	aWorkSession workbench lease release.
	aWorkSession workbench beaconLog stopWriting.
	anOther := self
			anotherWorkbenchImageOn: aWorkSession workbench
			vmSession: 'vm-after-the-refresh-cut'.
	anOther monitor probeAll.
	aRow := anOther workSessionNamed: aWorkSession name.
	aReadBack := aRow operations detect: [ :each | each id = aRefresh id ].
	self assert: aReadBack summary equals: 'Refresh image interrupted'.
	anUndo := anOther operationEnvironment runner
			submit: (aReadBack planUndoOn: aRow operationTarget).
	self assert: anUndo isDone description: [ anUndo summary ].
	self
		assert: ((GtLSentChanges in: aRow directory)
				includes: (GtLCarriedWork fileNameOf: aRefresh id)) not.
	self
		assert: (aRow directory / 'changes' / (GtLCarriedWork fileNameOf: aRefresh id)) exists
				not.
	self
		assert: ((GtLWorkSessionDescriptor readFromDirectory: aRow directory) spec startupSteps
				noneSatisfy: [ :each | each appliesSentChanges ]).
	^ anUndo
]

{ #category : 'examples' }
GtLWorkbenchBridgeExamples >> aRefreshCutAtItsSwapLeavesTheSessionOnItsImageAfterARestart [
	"A saved workbench image that restarts while its Refresh image swapped: the operation is inert after the restart and runs no end action. The work session's installation changes only at the swap, so after the restart the row is Stopped on its own image, as the descriptor says, and Start image starts that image, never the half-provisioned image.new."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.2 a work session''s installation changes only at the swap of its Refresh or Update: a Refresh cut before it leaves the session on its image, also after a restart of the workbench image'>
	| aWorkSession aRefresh aSwap aMarker aCount aStart theCommands |
	aWorkSession := GtLWorkbenchLifecycleExamples new
			stoppedWorkSessionWithOwnChanges.
	aRefresh := aWorkSession newOperation: #refreshImage with: nil.
	aRefresh buildSteps.
	aSwap := aRefresh plan steps
			detect: [ :each | each label = 'Swap in the new image' ].
	aMarker := Object new.
	aRefresh announcer
		when: GtLOperationChanged
		do: [ :anAnnouncement | 
			(aRefresh stateOfStep: aSwap) = #running
				ifTrue: [ aRefresh stopAfterRestartBecause: 'the workbench image restarts at the swap' ] ]
		for: aMarker.
	[ aWorkSession submissions submit: aRefresh confirmed: nil ]
		ensure: [ aRefresh announcer unsubscribe: aMarker ].
	self assert: (aWorkSession directory / 'image.new') exists.
	self restartTheImageOf: aWorkSession workbench.
	aWorkSession workbench refresh.
	aWorkSession workbench monitor probe: aWorkSession.
	self
		assert: aWorkSession installation directory
		equals: aWorkSession directory / 'image'.
	self assert: aWorkSession status state equals: GtLWorkSessionState stopped.
	aCount := aWorkSession system host processes commands size.
	aStart := aWorkSession startImage.
	self assert: aStart isDone description: [ aStart summary ].
	theCommands := (aWorkSession system host processes commands allButFirst: aCount)
			collect: [ :each | each printString ].
	self
		assert: (theCommands
				anySatisfy: [ :each | each includesSubstring: aWorkSession directory fullName , '/image/' ]).
	self
		assert: (theCommands noneSatisfy: [ :each | each includesSubstring: 'image.new' ]).
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchBridgeExamples >> aRefusedRepairAndAnInterruptedOperationSayWhyInTheirOutcome [
	"The Outcome view of a repair refused already says only that, with its reason, and a refused Plan again is labelled after what it repairs, as Undo and Accept as is are. An operation read back interrupted gives a reason (its journal has no end for it) and the step after which it stopped."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.2 a refused repair shows Refused and its reason, and an interrupted operation its reason and step'>
	| aPair aRow aReadBack anUndo aPlanAgain theRows |
	aPair := self aCutStopReadBackOnARunningImage.
	aRow := aPair key.
	aReadBack := aPair value.
	theRows := aReadBack outcomeRows.
	self
		assert: (theRows collect: [ :each | each key ]) asArray
		equals: #('Kind' 'Reason' 'Step').
	self assert: theRows first value equals: #interrupted.
	self
		assert: (theRows second value includesSubstring: 'its journal has no end for it')
		description: [ theRows second value printString ].
	self assert: theRows third value equals: 'after ' , aReadBack steps first label.
	anUndo := aReadBack repairOrWhyNot: #undo.
	self
		assert: anUndo outcomeRows
		equals: {'Refused' -> 'nothing of Stop image is left to undo'}.
	self
		assert: anUndo summary
		equals: 'Undo Stop image refused: nothing of Stop image is left to undo'.
	self assert: aRow stopImage isDone.
	aPlanAgain := aReadBack repairOrWhyNot: #planAgain.
	self assert: aPlanAgain label equals: 'Plan again Stop image'.
	self assert: aPlanAgain previewRefusal notNil.
	self
		assert: (aPlanAgain outcomeRows collect: [ :each | each key ]) asArray
		equals: #('Refused').
	self
		assert: (aPlanAgain summary beginsWith: 'Plan again Stop image would be refused: ')
		description: [ aPlanAgain summary ].
	^ aPlanAgain
]

{ #category : 'examples' }
GtLWorkbenchBridgeExamples >> aRepairIsRefusedWhileTheWorkbenchIsBeingDisabledAsAnyOperation [
	"A repair of a work session's operation passes the same admission rules as every operation of the work session: while the workbench is being disabled, a Plan again is refused with the same reason as a Stop image, also when its plan is submitted to the runner."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.2 agent-workbench/rule-11 agent-workbench/rule-19 a repair passes the gate of every operation of its work session'>
	| aPair aRow aReadBack aStop aRepair aRunnerRepair |
	aPair := self aCutStopReadBackOnARunningImage.
	aRow := aPair key.
	aReadBack := aPair value.
	aRow workbench lease beginWithdrawal.
	aStop := aRow submitOperation: #stopImage.
	self assert: aStop isRefused.
	aRepair := aRow submit: (aRow newPlanAgainOf: aReadBack).
	self assert: aRepair refusalReason equals: aStop refusalReason.
	aRunnerRepair := aRow workbench operationEnvironment runner
			submit: (aReadBack planAgainOn: aRow operationTarget).
	self assert: aRunnerRepair refusalReason equals: aStop refusalReason.
	^ aRunnerRepair
]

{ #category : 'examples' }
GtLWorkbenchBridgeExamples >> aRepairOfAnEarlierLifeIsRefusedAsSuchAlsoAfterARestart [
	"The Create of a deleted work session is of an earlier life of its name. The image that ran it still has it; after a restart only the journals have it. Both refuse its repair with the same text, which says that it ran on an earlier work session of that name."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-2 a work session''s operations are those of its own life, from its latest Create on'>
	| aWorkbench anOld anOldCreate aNew aReread theRefusals |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	anOld := (aWorkbench
			create: ((GtLWorkbenchExamples new requestIn: aWorkbench)
					folderName: 'parser-flake';
					yourself)) workSession.
	anOldCreate := anOld operationTarget operations first.
	self assert: anOld stopAgent isDone.
	self assert: anOld stopImage isDone.
	self assert: anOld delete isDone.
	aNew := (aWorkbench
			create: ((GtLWorkbenchExamples new requestIn: aWorkbench)
					folderName: 'parser-flake';
					useExistingAgentFolder: anOld agentFolder directory fullName;
					yourself)) workSession.
	aWorkbench lease release.
	aReread := GtLWorkbench root: aWorkbench layout root system: aWorkbench system.
	aReread catalog scan.
	theRefusals := {aWorkbench operationEnvironment runner
				repairRefusalOf: anOldCreate id
				on: aNew operationTarget.
			aReread operationEnvironment runner
				repairRefusalOf: anOldCreate id
				on: (aReread workSessionNamed: 'parser-flake') operationTarget}.
	self
		assert: theRefusals
		equals: (Array
				new: 2
				withAll: 'Create ran on an earlier parser-flake, which ended before this one began: it cannot be repaired here').
	self
		assert: (aReread operationEnvironment runner
				repairRefusalOf: 'no-such-operation'
				on: (aReread workSessionNamed: 'parser-flake') operationTarget)
		equals: 'no operation no-such-operation ran on parser-flake'.
	^ theRefusals
]

{ #category : 'examples' }
GtLWorkbenchBridgeExamples >> aRepairShowsInBothOperationsViewsAndAfterARestart [
	"A cut Stop repaired by Plan again: in both Operations views the Stop's row says that Plan again Stop image repaired it, and the repair's row says what it repairs; the menu of repairs is on the rows that did not end done only. A new workbench object reads the journals and shows the Stop repaired from the first time, offering no repair again."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.2 an operation that was repaired says by which repair in both Operations views and after a restart, its repair says what it repairs, and a repaired operation offers no repair again'>
	| aPair aRow aReadBack aRepair aSummaryOf aNext aNextReadBack |
	aPair := self aCutStopReadBackOnARunningImage.
	aRow := aPair key.
	aReadBack := aPair value.
	aRepair := aRow submit: (aReadBack repairOrWhyNot: #planAgain).
	self assert: aRepair isDone description: [ aRepair summary ].
	self assert: aRepair label equals: 'Plan again Stop image'.
	aSummaryOf := [ :aView :anOperation | 
		((aView columns detect: [ :each | each title asString = 'Summary' ])
			formatComputation cull: anOperation) asString ].
	{aRow gtOperationsFor: GtPhlowView empty.
		aRow workbench gtOperationsFor: GtPhlowView empty}
		do: [ :aView | 
			self
				assert: ((aSummaryOf value: aView value: aReadBack)
						includesSubstring: 'repaired by Plan again Stop image')
				description: [ aSummaryOf value: aView value: aReadBack ].
			self
				assert: ((aSummaryOf value: aView value: aRepair)
						includesSubstring: 'repairs Stop image')
				description: [ aSummaryOf value: aView value: aRepair ].
			self
				assert: (aView contextMenuActions
						allSatisfy: [ :each | each shouldShowContextActionOn: aReadBack viewSelection: 1 ]).
			self
				assert: (aView contextMenuActions
						noneSatisfy: [ :each | each shouldShowContextActionOn: aRepair viewSelection: 1 ]) ].
	aNext := self
			anotherWorkbenchImageOn: aRow workbench
			vmSession: 'vm-repaired-read-back'.
	aNextReadBack := (aNext workSessionNamed: aRow name) operations
			detect: [ :each | each id = aReadBack id ].
	self assert: aNextReadBack isRepairable not.
	self assert: aNextReadBack repairedBy label equals: 'Plan again Stop image'.
	self
		assert: (aNextReadBack gtUndoActionFor: GtPhlowAction noAction) class
		equals: GtPhlowNoAction.
	self
		assert: (aNextReadBack repairOrWhyNot: #undo)
		equals: 'Stop image has no repair: it was repaired by Plan again Stop image'.
	self
		assert: (aNextReadBack rowSummary includesSubstring: 'repaired by Plan again Stop image').
	^ aNextReadBack
]

{ #category : 'examples' }
GtLWorkbenchBridgeExamples >> aRepairSubmittedToTheRunnerAfterItsWorkSessionWasDeletedIsRefused [
	"A repair planned for a work session and submitted to the runner after the work session was deleted is refused with the reason: the runner has no target of that id any more."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.2 a repair of a deleted work session is refused with its reason, also when it is submitted to the runner'>
	| aPair aRow aReadBack aPlan aRefused |
	aPair := self aCutStartImageReadBackBy: [ :aWorkSession |  ].
	aRow := aPair key.
	aReadBack := aPair value.
	self assert: aRow delete isDone.
	aPlan := aReadBack planAcceptAsIsOn: aRow operationTarget.
	aRefused := aRow workbench operationEnvironment runner submit: aPlan.
	self assert: aRefused isRefused.
	self
		assert: (aRefused reason
				includesSubstring: 'there is no target ' , aPlan targetId printString)
		description: [ aRefused reason printString ].
	^ aRefused
]

{ #category : 'examples' }
GtLWorkbenchBridgeExamples >> aRepairTakenFromTheUiIsAskedForByIt [
	"A repair taken from an operation's actions, or from the menu of its row in an Operations view, is asked for by that part of the UI, so the Asked by column and the journal tell it from a script's (the API)."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.2 a repair taken from the UI names the UI as who asked for it, as the other operations taken from the UI do'>
	| aPair aRow aReadBack anElement aShown aFromTheMenu aRun |
	aPair := self aCutStopReadBackOnARunningImage.
	aRow := aPair key.
	aReadBack := aPair value.
	anElement := BlElement new.
	anElement
		when: GtPhlowObjectToSpawn
		do: [ :anEvent | aShown := anEvent object ].
	(aReadBack gtPlanAgainActionFor: GtPhlowAction noAction) actionBlock
		cull: anElement.
	self assert: aShown isPlan.
	self assert: aShown requestedBy equals: 'operation actions'.
	((aRow gtOperationsFor: GtPhlowView empty) contextMenuActions
		detect: [ :each | each label asString = 'Plan again…' ]) action
		cull: anElement
		cull: aReadBack.
	aFromTheMenu := aShown.
	self assert: aFromTheMenu requestedBy equals: 'operations menu'.
	self assert: (aReadBack repairOrWhyNot: #planAgain) requestedBy equals: 'API'.
	aRun := aRow submit: aFromTheMenu.
	self assert: aRun isDone description: [ aRun summary ].
	self
		assert: (aRow operations detect: [ :each | each id = aRun id ]) requestedBy
		equals: 'operations menu'.
	^ aRun
]

{ #category : 'examples' }
GtLWorkbenchBridgeExamples >> aRetryIsRefusedWhileTheCreateStillRunsInAnotherImage [
	"A Create that another workbench image runs, as this one reads it from the journal: Retry is refused with the repair rule's reason, not planned as a plain operation beside it. Once that image no longer holds the lease, the Create is interrupted and Retry repairs it."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.2 Retry repairs the last Create, and is refused while that Create still runs, here or in another workbench image'>
	| aCreate aCreator anOther aRow aRefused aRetry |
	aCreate := self
			anInterruptedCreateAfter: [ :aWorkbench | 
				aWorkbench lease beHeldByAnother.
				aWorkbench monitor probeAll ].
	aCreator := aCreate workSession workbench operationEnvironment ids vmSession.
	anOther := self
			anotherWorkbenchImageOn: aCreate workSession workbench
			vmSession: 'vm-beside-the-create'.
	anOther operationEnvironment noteLeaseHolder: aCreator.
	aRow := anOther workSessionNamed: aCreate workSession name.
	aRow operationTarget ensureRestored.
	aRefused := GtLWorkbenchStartExamples new planOf: #retry in: aRow.
	self
		assert: aRefused plan refusal
		equals: 'Create still runs in another image (' , aCreate id , ')'.
	self assert: aRefused plan repairs isNil.
	self assert: (aRow submit: aRefused) isRefused.
	anOther operationEnvironment noteLeaseHolder: 'vm-beside-the-create'.
	aRetry := GtLWorkbenchStartExamples new planOf: #retry in: aRow.
	self assert: aRetry plan refusal isNil.
	self assert: aRetry plan repairs equals: aCreate id.
	^ aRefused
]

{ #category : 'examples' }
GtLWorkbenchBridgeExamples >> aSessionFolderMadeMeanwhileFailsCreateAndIsKept [
	"A folder of the work session's name made in the sessions folder by someone else while Create's folder step runs (after its check that no such folder exists): the rename of the folder Create made fails, so Create fails with exists already. The folder made meanwhile was never the work session's, so the undo of the folder step leaves it with its file, and removes only the folder in creating."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.2 a session folder made by someone else while Create makes its own fails Create, and the undo of the folder step never removes it'>
	| aRequest aWorkbench aName aFile aCreate |
	aRequest := GtLWorkbenchExamples new request.
	aWorkbench := aRequest workbench.
	aCreate := self
			create: aRequest
			doingAtItsPortAllocation: [ :theName | 
				aName := theName.
				aFile := aWorkbench layout sessionsDirectory / theName
						/ 'notes-made-meanwhile.txt'.
				aFile parent ensureCreateDirectory.
				aFile
					writeStreamDo: [ :aStream | aStream nextPutAll: 'not the workbench''s' ] ].
	self assert: aName notNil.
	self assert: aCreate isFailed description: [ aCreate summary ].
	self
		assert: (aCreate reason includesSubstring: 'exists already')
		description: [ aCreate reason ].
	self assert: aFile exists.
	self assert: aFile contents equals: 'not the workbench''s'.
	self assert: (aWorkbench layout creatingDirectory / aName) exists not.
	self
		assert: (aWorkbench workSessions noneSatisfy: [ :each | each name = aName ]).
	^ aCreate
]

{ #category : 'examples - admission' }
GtLWorkbenchBridgeExamples >> aSubmitterTerminatedInTheAdmissionLeavesItsOperationRefused [
	"A submitter terminated while the admission's unlocked rules judge its operation (here an example's rule that waits) ends before the runner admitted the operation: the operation is refused with why, by no rule, a wait for it ends, the submissions keep no pending operation, and the next operation runs."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-7 a submitter terminated in the admission leaves its operation refused, not pending'>
	| aWorkSession anOperation isInTheRule aBlocker aSubmitter aNext |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	isInTheRule := false.
	aBlocker := Semaphore new.
	anOperation := aWorkSession newOperation: #refreshConfiguration with: nil.
	aSubmitter := [ self
			submit: anOperation
			to: aWorkSession
			withExampleRule: [ isInTheRule := true.
				aBlocker wait.
				nil ] ] forkAt: Processor activePriority - 1.
	self waitUntil: [ isInTheRule ].
	GtLProcessTerminator terminate: aSubmitter.
	self waitForTheEndOf: anOperation.
	self assert: anOperation isRefused.
	self
		assert: anOperation refusalReason
		equals: 'the submitting process was terminated before the operation was admitted'.
	self assert: anOperation refusingRuleName isNil.
	self assert: (anOperation waitWithin: 1 second) kind equals: #refused.
	self
		assert: (aWorkSession submissions history noneSatisfy: [ :each | each isPending ]).
	aNext := aWorkSession submitOperation: #refreshConfiguration.
	self assert: aNext isDone description: [ aNext summary ].
	^ anOperation
]

{ #category : 'examples' }
GtLWorkbenchBridgeExamples >> aTerminatedOperationIsAFailureToTheUser [
	"An operation whose process is terminated ends abandoned: it did not do what was asked, so the user is told as of a failure. The MCP tool answers a problem with its summary, a wait that follows it stops with that summary, the header keeps its failure line, which says why (without Debug: no error was signalled), and its outcome and summary name the step it was cut at and why. It recorded no undo, so its reason does not say that one is pending."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-7 a terminated operation is a failure to the user, with its reason and the step it was cut at'>
	| aWorkSession isWaiting anOperation aHeader |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	self inTheBackground: aWorkSession system.
	isWaiting := false.
	anOperation := GtLExampleStepsPlanner
			submit: #refreshConfiguration
			in: aWorkSession
			steps: [ :aPlanner | 
				aPlanner
					addStep: 'Wait for the terminate'
					do: [ :aStep | 
						isWaiting := true.
						aStep
							waitFor: 'the terminate'
							until: [ false ]
							timeout: 30 seconds ] ].
	self waitUntil: [ isWaiting ].
	anOperation terminate.
	self
		waitUntil: [ anOperation isEnded and: [ aWorkSession submissions current isNil ] ].
	self assert: anOperation state equals: #abandoned.
	self assert: anOperation isFailed not.
	self assert: anOperation endedWithoutDoingIt.
	self
		assert: anOperation outcome reason
		equals: 'the operation process was terminated'.
	self assert: anOperation outcome step equals: 'Wait for the terminate'.
	self
		assert: anOperation summary
		equals: anOperation label
				, ' abandoned at Wait for the terminate: the operation process was terminated'.
	self
		assert: (GtLWorkbenchMcpTool new outcomeOf: anOperation) errorMessage
		equals: anOperation summary.
	self
		assert: (aWorkSession
				reasonNotToReachState: #running
				agentState: nil
				following: anOperation)
		equals: anOperation summary.
	aHeader := GtLWorkSessionHeaderElement new workSession: aWorkSession.
	self
		assert: (aHeader query // #'progress-failure') anyOne text asString
		equals: 'the operation process was terminated'.
	self assert: (aHeader query // #debug) isEmpty.
	^ anOperation
]

{ #category : 'examples' }
GtLWorkbenchBridgeExamples >> aWorkSessionOfAReusedNameHasOnlyTheOperationsOfItsOwnLife [
	"A deleted work session's name is free again; a new work session of that name starts its own life at its Create: its Operations and Journal views show nothing of the deleted one, and a repair refuses an operation of the deleted one."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-2 a work session''s operations are those of its own life, from its latest Create on'>
	| aWorkbench anOld anOldCreate aNew theOperations |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	anOld := (aWorkbench
			create: ((GtLWorkbenchExamples new requestIn: aWorkbench)
					folderName: 'parser-flake';
					yourself)) workSession.
	anOldCreate := anOld operationTarget operations first.
	self assert: anOld stopAgent isDone.
	self assert: anOld stopImage isDone.
	self assert: anOld delete isDone.
	aNew := (aWorkbench
			create: ((GtLWorkbenchExamples new requestIn: aWorkbench)
					folderName: 'parser-flake';
					useExistingAgentFolder: anOld agentFolder directory fullName;
					yourself)) workSession.
	self assert: aNew id equals: anOld id.
	theOperations := aNew operationTarget operations.
	self
		assert: (theOperations collect: [ :each | each kindKey asString ]) asArray
		equals: #('create').
	self assert: (theOperations noneSatisfy: [ :each | each id = anOldCreate id ]).
	self
		assert: (aNew journalRows
				noneSatisfy: [ :each | each printString includesSubstring: anOldCreate id ]).
	self
		assert: ((aWorkbench operationEnvironment runner
				repairRefusalOf: anOldCreate id
				on: aNew operationTarget) includesSubstring: 'earlier').
	^ aNew
]

{ #category : 'examples' }
GtLWorkbenchBridgeExamples >> aWorkSessionShowsItsStatusAndOperationsWhileARepairHoldsIt [
	"While a Plan again of one of its operations runs, the work session is busy with it as with any of its operations: its status says so, its Operations view lists the repair, and another operation is refused as busy."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.2 agent-workbench/rule-12 a repair that runs holds its work session as any operation of it: the status says busy and another operation is refused'>
	| aPair aRow aReadBack aScheduler aRepair aView theCells aStop |
	aPair := self aCutStopReadBackOnARunningImage.
	aRow := aPair key.
	aReadBack := aPair value.
	aScheduler := GtLSteppedScheduler new.
	aRow workbench system scheduler: aScheduler.
	aRepair := aRow submit: (aRow newPlanAgainOf: aReadBack).
	self assert: aScheduler pending size equals: 1.
	self assert: aRow submissions current == aRepair.
	self assert: (aRow status reason includesSubstring: 'Stop image').
	self assert: (aRow operations identityIncludes: aRepair).
	aView := aRow gtOperationsFor: GtPhlowView empty.
	theCells := aRow operations reversed
			withIndexCollect: [ :anOperation :aRowIndex | 
				aView columns
					withIndexCollect: [ :aColumn :aColumnIndex | 
						aColumn
							computeItemValuesFor: anOperation
							rowIndex: aRowIndex
							columnIndex: aColumnIndex ] ].
	self
		assert: (theCells
				allSatisfy: [ :each | each noneSatisfy: [ :aCell | aCell isErrorItemValue ] ]).
	aStop := aRow submitOperation: #stopImage.
	self assert: aStop refusalReason equals: 'busy with Plan again Stop image'.
	[ aScheduler pending notEmpty ] whileTrue: [ aScheduler runNext ].
	self assert: aRepair isDone description: [ aRepair summary ].
	^ aRepair
]

{ #category : 'examples' }
GtLWorkbenchBridgeExamples >> aWorkSessionsTargetHasItsIdFromCreateToDelete [
	"A work session's target has the work session's id, the name its request gives. Previews and a refused Create leave no target in the operation environment; a Create registers it, the Create's step outputs journal the id and the later operations' plans carry it; Delete takes the target out of the environment."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-2 a work session target has the work session id from its Create to its Delete, and only targets that can run again stay in the environment'>
	| aRequest aWorkbench anEnvironment theTargetsBefore aRefused aCreate aWorkSession aTarget aStopAgent aDelete |
	aRequest := GtLWorkbenchExamples new request.
	aWorkbench := aRequest workbench.
	anEnvironment := aWorkbench operationEnvironment.
	theTargetsBefore := anEnvironment targets size.
	3 timesRepeat: [ aRequest preview ].
	self assert: anEnvironment targets size equals: theTargetsBefore.
	aWorkbench settings at: #maxRunningImages put: 0.
	aRefused := aWorkbench create: aRequest.
	self assert: aRefused isRefused.
	self assert: anEnvironment targets size equals: theTargetsBefore.
	aWorkbench settings at: #maxRunningImages put: 6.
	aCreate := aWorkbench create: aRequest.
	self assert: aCreate isDone description: [ aCreate summary ].
	aWorkSession := aCreate workSession.
	aTarget := aWorkSession operationTarget.
	self assert: aTarget id equals: aWorkSession id.
	self assert: (anEnvironment targetAt: aWorkSession id) == aTarget.
	self assert: anEnvironment targets size equals: theTargetsBefore + 1.
	self assert: (aTarget operations anySatisfy: [ :each | each id = aCreate id ]).
	self
		assert: ((anEnvironment workbenchTarget journal operationAt: aCreate id) events
				anySatisfy: [ :each | 
					each name = #stepEnded
						and: [ ((each data at: 'outputs' ifAbsent: [ Dictionary new ])
								at: 'workSession'
								ifAbsent: [ nil ]) = aWorkSession id ] ]).
	aStopAgent := aWorkSession stopAgent.
	self assert: aStopAgent plan targetId equals: aWorkSession id.
	self assert: aWorkSession stopImage isDone.
	aDelete := aWorkSession delete.
	self assert: aDelete isDone description: [ aDelete summary ].
	self assert: aDelete plan targetId equals: aWorkSession id.
	self assert: (anEnvironment targetAt: aWorkSession id) isNil.
	self assert: anEnvironment targets size equals: theTargetsBefore.
	^ aTarget
]

{ #category : 'fixtures' }
GtLWorkbenchBridgeExamples >> addAnOwnChangeOfANewVmSessionTo: aWorkSession [
	"One more own change of the session, in the store of a VM session after those of GtLWorkbenchLifecycleExamples>>#stoppedWorkSessionWithOwnChanges, past its baseline."

	| aLog |
	aLog := GtLFakeEpiceaLogAccess new.
	aLog add: (EpMethodAddition method: GtLEpiceaBaseline >> #vmSessionId).
	aLog add: (EpMethodAddition method: GtLCarriedWork >> #carry:).
	(GtLEpiceaChangesFile
		on: aWorkSession installation directory / 'pharo-local' / 'ombu-sessions'
				/ 'Pharo-vm3.ombu') write: aLog log entries.
	(GtLEpiceaBaseline
		vmSessionId: 'vm-3'
		head: 'Pharo-vm3:''1'''
		at: aWorkSession now + 2 hours) writeIn: aWorkSession directory
]

{ #category : 'examples' }
GtLWorkbenchBridgeExamples >> anImageOfACutStartThatItsWorkSessionHoldsIsHandedOver [
	"A Start image cut after its wait step, read back in another workbench image where its image still runs: the work session holds that image, so the cut Start no longer owns it. Accept as is is admitted and ends done, leaving the image running. Undo is still offered: its one step names the agent image it stops, loses the image's unsaved work, and needs a confirmation."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.2 agent-workbench/rule-7 the image of a cut Start that its work session holds is handed over: Accept as is is admitted, and Undo says that it stops the agent image and loses its unsaved work, and needs a confirmation'>
	| aPair aRow aReadBack anUndo aStep anAccept aRun |
	aPair := self aCutStartImageReadBackWhileItsImageRuns.
	aRow := aPair key.
	aReadBack := aPair value.
	self assert: aRow imageController identity notNil.
	self
		assert: (aReadBack pendingUndo liveProcessesOn: aRow operationTarget environment host)
				isEmpty.
	anUndo := aReadBack repairOrWhyNot: #undo.
	self assert: anUndo planRefusal isNil.
	self assert: anUndo steps size equals: 1.
	aStep := anUndo steps first.
	self
		assert: aStep label
		equals: 'Undo: Stop process started ' , aRow imageController identity startTime
				, ' (pid ' , aRow imageController identity pid printString , ')'.
	self
		assert: (aStep intent
				beginsWith: 'stops the agent image of this work session (pid '
						, aRow imageController identity pid printString , ') without saving')
		description: [ aStep intent printString ].
	self assert: aStep losesWork.
	self assert: anUndo plan needsConfirmation.
	self
		assert: (anUndo environment runner admission refusalWithoutConfirmationOf: anUndo)
				notNil.
	anAccept := aReadBack repairOrWhyNot: #acceptAsIs.
	self assert: anAccept planRefusal isNil description: [ anAccept planRefusal ].
	aRun := aRow submit: anAccept.
	self assert: aRun isDone description: [ aRun summary ].
	self assert: aReadBack repairedBy == aRun.
	self
		assert: (aRow system host processes processesOfKind: #image) size
		equals: 1.
	^ aRun
]

{ #category : 'examples' }
GtLWorkbenchBridgeExamples >> anImageStartKnowsTheLeaseOnlyOnceTheMonitorNotedIt [
	"After an image start the lease is not known until the monitor's first cycle notes it: until then the line without an end of the earlier VM session cannot be told, and a plan on its work session is refused; once the lease is noted, the operation reads back interrupted and the next one runs."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-10 an operation without an end of another VM session refuses the plans of its target while the lease is not known, and reads back interrupted once the monitor noted it'>
	| aWorkSession isWaiting anOperation aRefused aNext |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	self inTheBackground: aWorkSession system.
	isWaiting := false.
	anOperation := GtLExampleStepsPlanner
			submit: #refreshConfiguration
			in: aWorkSession
			steps: [ :aPlanner | 
				aPlanner
					addStep: 'Wait for the restart'
					do: [ :aStep | 
						isWaiting := true.
						aStep
							waitFor: 'the restart'
							until: [ false ]
							timeout: 30 seconds ] ].
	self waitUntil: [ isWaiting ].
	aWorkSession workbench system vmSessionId: 'vm-after-restart'.
	aWorkSession workbench resetAfterImageStart.
	self
		waitUntil: [ anOperation isEnded and: [ aWorkSession submissions current isNil ] ].
	self
		assert: (aWorkSession journal read operations
				detect: [ :each | each id = anOperation id ]) state
		equals: #livenessUnknown.
	aRefused := GtLExampleStepsPlanner
			submit: #refreshConfiguration
			in: aWorkSession
			steps: [ :aPlanner | aPlanner addStep: 'Nothing to do' do: [ :aStep |  ] ].
	self assert: aRefused isRefused.
	self
		assert: (aRefused refusalReason includesSubstring: 'the lease holder is not known yet')
		description: [ aRefused refusalReason ].
	aWorkSession workbench noteLease.
	self
		assert: (aWorkSession journal read operations
				detect: [ :each | each id = anOperation id ]) state
		equals: #interrupted.
	aNext := GtLExampleStepsPlanner
			submit: #refreshConfiguration
			in: aWorkSession
			steps: [ :aPlanner | aPlanner addStep: 'Nothing to do' do: [ :aStep |  ] ].
	self assert: (aNext waitWithin: 10 seconds) kind equals: #done.
	^ aNext
]

{ #category : 'examples' }
GtLWorkbenchBridgeExamples >> anImageThatEndsAfterAnInterruptedOperationNamesIt [
	"An image start interrupts the operation that ran; when the agent image then ends, the monitor does not say that no operation stopped it: it names the interrupted operation, which may have."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.1.3 an image that ended after its work session''s last operation was interrupted names that operation, not a crash while no operation stopped it'>
	| aWorkSession isWaiting anOperation aReason |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	self inTheBackground: aWorkSession system.
	isWaiting := false.
	anOperation := GtLExampleStepsPlanner
			submit: #refreshConfiguration
			in: aWorkSession
			steps: [ :aPlanner | 
				aPlanner
					addStep: 'Wait for the restart'
					do: [ :aStep | 
						isWaiting := true.
						aStep
							waitFor: 'the restart'
							until: [ false ]
							timeout: 30 seconds ] ].
	self waitUntil: [ isWaiting ].
	self restartTheImageOf: aWorkSession workbench.
	self
		waitUntil: [ anOperation isEnded and: [ aWorkSession submissions current isNil ] ].
	aWorkSession system host processes crash: aWorkSession imageController identity.
	aWorkSession workbench monitor probeAll.
	aWorkSession workbench monitor probeAll.
	aReason := 'the image ended after ' , anOperation label
			, ' was interrupted, and left no crash report'.
	self
		assert: (aWorkSession status reason beginsWith: aReason)
		description: [ aWorkSession status reason ].
	self
		assert: (((aWorkSession journal lines detect: [ :each | (each at: 'event') = 'crash' ])
				at: 'data') at: 'summary')
		equals: aReason.
	^ aWorkSession latestProbe crash
]

{ #category : 'examples' }
GtLWorkbenchBridgeExamples >> anImageThatEndsAfterAnUndoIsACrash [
	"After the Undo of a cut Create, a work session's operations include that Undo, an operation of the core. Its image started again and then ended while no operation stopped it: the probe finds the operation it ran last among them all, and the end is a crash."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.2 an image that ends after an Undo while no operation stops it is a crash'>
	| anUndo aRow aStart aMonitor |
	anUndo := self aCreateCutWhileItsImageStartsIsUndoneWithoutACrash.
	aRow := anUndo target workSession.
	aMonitor := aRow workbench monitor.
	aStart := aRow submitOperation: #startImage.
	self assert: aStart isDone description: [ aStart summary ].
	aMonitor probe: aRow.
	(aRow system host processes processesOfKind: #image)
		do: [ :each | aRow system host processes crash: each identity ].
	aMonitor probe: aRow.
	self assert: aRow imageController lastCrash notNil.
	self
		assert: (aRow status printString includesSubstring: 'no operation stopped it').
	^ aRow
]

{ #category : 'examples' }
GtLWorkbenchBridgeExamples >> anImageThatEndsWhileARepairThatDoesNotStopItRunsIsACrash [
	"A probe of a GT image that quit while its Create waited for the agent process, once its image was ready. Read from disk by another workbench image, the row's image runs; it then ends on its own, before the monitor's next probe, while Accept as is repairs the Create. Accept as is stops no process, so the end is a crash, as it would be without the repair."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.2 a repair forgets only the image process it stopped: an image that ends on its own while another repair runs is a crash'>
	| aWorkSession aWorkbench aCreateId aCutIndex aCutSeq anOther aRow aCreateBack anAccept |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkbench := aWorkSession workbench.
	aCreateId := (aWorkSession operations
			detect: [ :each | each kindKey = #create ]) id.
	aCutIndex := ((aWorkSession operations detect: [ :each | each id = aCreateId ])
			plan steps detect: [ :each | each label = 'Wait for the agent process' ])
			index.
	{aWorkbench layout journalFile.
		aWorkSession directory / 'journal.jsonl'}
		do: [ :aFile | 
			(aFile contents lines
				detect: [ :each | 
					| aLine |
					aLine := STONJSON fromString: each.
					(aLine at: 'operation' ifAbsent: [ nil ]) = aCreateId
						and: [ (aLine at: 'event') = 'stepStarted' and: [ (aLine at: 'step') = aCutIndex ] ] ]
				ifNone: [ nil ])
				ifNotNil: [ :aLine | aCutSeq := (STONJSON fromString: aLine) at: 'seq' ] ].
	self assert: aCutSeq notNil.
	{aWorkbench layout journalFile.
		aWorkSession directory / 'journal.jsonl'}
		do: [ :aFile | 
			| theKept |
			theKept := aFile contents lines
					reject: [ :each | 
						| aLine |
						aLine := STONJSON fromString: each.
						(aLine at: 'operation' ifAbsent: [ nil ]) = aCreateId
							and: [ (aLine at: 'seq' ifAbsent: [ 0 ]) > aCutSeq ] ].
			aFile
				writeStreamDo: [ :aStream | 
					aStream truncate.
					theKept
						do: [ :each | 
							aStream
								nextPutAll: each;
								lf ] ] ].
	anOther := self
			anotherWorkbenchImageOn: aWorkbench
			vmSession: 'vm-after-the-cut'.
	anOther monitor probeAll.
	aRow := anOther workSessionNamed: aWorkSession name.
	self assert: aRow imageController imageProcess notNil.
	aCreateBack := aRow operations detect: [ :each | each id = aCreateId ].
	(aRow system host processes processesOfKind: #image)
		do: [ :each | aRow system host processes crash: each identity ].
	anAccept := anOther operationEnvironment runner
			submit: (aCreateBack planAcceptAsIsOn: aRow operationTarget).
	self assert: anAccept isDone description: [ anAccept summary ].
	self assert: anAccept isRepair.
	anOther monitor probe: aRow.
	self assert: aRow imageController lastCrash notNil.
	self
		assert: (aRow status printString includesSubstring: 'no operation stopped it').
	^ anAccept
]

{ #category : 'fixtures' }
GtLWorkbenchBridgeExamples >> anInterruptedCreateAfter: aStopBlock [
	"A Create that waits until its image is ready, stopped by aStopBlock (a restart, another lease holder) once its work session has its folder and id: it never ends on disk. It is stopped once the started line of that step is on disk, not only in memory (an event is noted before its bytes are written)."

	| aRequest aWorkbench aCreate anIndex |
	aRequest := GtLWorkbenchExamples new request.
	aWorkbench := aRequest workbench.
	self inTheBackground: aWorkbench system.
	aWorkbench settings at: #imageStartTimeout put: 30 seconds.
	aWorkbench system host processes imageBehavior: #neverReady.
	aCreate := aWorkbench create: aRequest.
	self
		waitUntil: [ aCreate currentStep notNil
				and: [ aCreate currentStep label = 'Wait until the image is ready' ] ].
	anIndex := aCreate currentStep planStep index.
	self
		waitUntil: [ aWorkbench journal lines
				anySatisfy: [ :each | 
					(each at: 'operation' ifAbsent: [ nil ]) = aCreate id
						and: [ (each at: 'event' ifAbsent: [ nil ]) = 'stepStarted'
								and: [ (each at: 'step' ifAbsent: [ nil ]) = anIndex ] ] ] ].
	aStopBlock value: aWorkbench.
	self waitForTheEndOf: aCreate.
	self assert: aCreate state equals: #abandoned.
	^ aCreate
]

{ #category : 'examples' }
GtLWorkbenchBridgeExamples >> anInterruptedCreateIsRepairableAfterTheDiskIsReadAgain [
	"The workbench image that ran a Create cut by an image start reads its root again: the work session it reads names its target by its own id only, and still finds the Create, interrupted, and can repair it."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.2 an interrupted operation can be repaired on its target by the image that holds the lease'>
	| aCreate aWorkbench |
	aCreate := self anInterruptedCreateAfter: [ :theWorkbench | self restartTheImageOf: theWorkbench ].
	aWorkbench := aCreate workSession workbench.
	aWorkbench forgetWhatWasReadFromDisk.
	aWorkbench catalog scan.
	aWorkbench noteLease.
	self assert: (aWorkbench workSessionNamed: aCreate workSession name) ~~ aCreate workSession.
	^ self assertTheInterruptedCreate: aCreate isRepairableIn: aWorkbench
]

{ #category : 'examples' }
GtLWorkbenchBridgeExamples >> anInterruptedCreateIsRepairableByTheNextLeaseHolder [
	"A Create stopped because another workbench image took the lease: that image never saw the Create in memory, yet the work session's target finds it, interrupted, and the new holder can repair it."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.2 an interrupted operation can be repaired on its target by the image that holds the lease'>
	| aCreate anOther |
	aCreate := self
			anInterruptedCreateAfter: [ :aWorkbench | 
				aWorkbench lease beHeldByAnother.
				aWorkbench monitor probeAll ].
	anOther := self anotherWorkbenchImageOn: aCreate workSession workbench vmSession: 'vm-next-holder'.
	^ self assertTheInterruptedCreate: aCreate isRepairableIn: anOther
]

{ #category : 'examples' }
GtLWorkbenchBridgeExamples >> anInterruptedCreateIsRepairableInAnImageStartedFromAnOlderSnapshot [
	"A Create cut by an image start, seen from an image started from a snapshot taken before it: the Create's lines name the work session's id, so the work session's target finds it, interrupted, and can repair it."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.2 an interrupted operation can be repaired on its target by the image that holds the lease'>
	| aCreate anOther |
	aCreate := self
			anInterruptedCreateAfter: [ :aWorkbench | self restartTheImageOf: aWorkbench ].
	anOther := self
			anotherWorkbenchImageOn: aCreate workSession workbench
			vmSession: 'vm-older-snapshot'.
	^ self assertTheInterruptedCreate: aCreate isRepairableIn: anOther
]

{ #category : 'examples' }
GtLWorkbenchBridgeExamples >> anOperationInFlightAtAnImageRestartStopsAndReadsBackInterrupted [
	"An image saved while an operation ran starts again in a new VM session (GtLWorkbench>>#resetAfterImageStart): the operation stops at once, without its end, is abandoned here and writes nothing more, and its work session's target reads it back interrupted. The next operation of the work session runs: once the monitor noted the lease, the workbench is the lease holder of the new VM session, so the line without an end is never taken for an operation that may still run elsewhere."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-3 an operation in flight at an image restart stops and reads back interrupted, and the next operation runs'>
	| aWorkSession isWaiting anOperation aNext |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	self inTheBackground: aWorkSession system.
	isWaiting := false.
	anOperation := GtLExampleStepsPlanner
			submit: #refreshConfiguration
			in: aWorkSession
			steps: [ :aPlanner | 
				aPlanner
					addStep: 'Wait for the restart'
					do: [ :aStep | 
						isWaiting := true.
						aStep
							waitFor: 'the restart'
							until: [ false ]
							timeout: 30 seconds ] ].
	self waitUntil: [ isWaiting ].
	self restartTheImageOf: aWorkSession workbench.
	self waitForTheEndOf: anOperation.
	self assert: anOperation state equals: #abandoned.
	self assert: (anOperation events noneSatisfy: [ :each | each name = #ended ]).
	self
		assert: (aWorkSession operationTarget operations
				detect: [ :each | each id = anOperation id ]) state
		equals: #interrupted.
	self waitUntil: [ aWorkSession submissions current isNil ].
	aNext := GtLExampleStepsPlanner
			submit: #refreshConfiguration
			in: aWorkSession
			steps: [ :aPlanner | aPlanner addStep: 'Nothing to do' do: [ :aStep |  ] ].
	self assert: (aNext waitWithin: 10 seconds) kind equals: #done.
	^ aNext
]

{ #category : 'examples' }
GtLWorkbenchBridgeExamples >> anOperationShowsTheProblemsOfItsEnd [
	"A problem the end of an operation noted (here its end hook failed, so its work session's status may be stale) is a row of its Outcome view and of the core's Summary view, which comes after the workbench's own views."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-24 the problems noted at the end of an operation are shown in its Outcome and Summary views'>
	| aWorkSession anOperation theTitles |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkSession operationTarget
		endHook: [ :anEnded :aSettle | self error: 'the probe broke' ].
	anOperation := GtLExampleStepsPlanner
			submit: #refreshConfiguration
			in: aWorkSession
			steps: [ :aPlanner | aPlanner addStep: 'Nothing to do' do: [ :aStep |  ] ].
	self waitForTheEndOf: anOperation.
	self assert: anOperation isDone.
	self
		assert: anOperation problems asArray
		equals: #('the end hook failed: the probe broke: its status may be stale').
	self
		assert: (anOperation outcomeRows includes: 'Problem' -> anOperation problems first).
	theTitles := ((anOperation gtViewsInContext: GtPhlowContext new)
			collect: [ :each | each title asString ]) asArray.
	self assert: (theTitles indexOf: 'Summary') > (theTitles indexOf: 'Trace').
	self assert: (theTitles indexOf: 'Trace') > 0.
	^ anOperation
]

{ #category : 'examples' }
GtLWorkbenchBridgeExamples >> anOperationSubmittedTwiceIsRefusedByARecordOfItsWorkSession [
	"An operation submitted to the runner again, once it was admitted, is refused by a record of its own that its target makes, as every operation on it: on a work session, a work session's operation."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.2 every operation on a work session, the refused record of a second submit included, is an operation of that work session'>
	| aWorkSession aStop aRecord |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aStop := aWorkSession stopImage.
	self assert: aStop isDone description: [ aStop summary ].
	aRecord := aWorkSession workbench operationEnvironment runner
			submitOperation: aStop
			confirmed: nil.
	self assert: aRecord ~~ aStop.
	self assert: aRecord isRefused.
	self assert: (aRecord reason beginsWith: 'already submitted: ').
	self assert: aRecord class equals: GtLWorkSessionOperation.
	self assert: aRecord workSession equals: aWorkSession.
	self assert: aStop isDone.
	^ aRecord
]

{ #category : 'examples - repairs' }
GtLWorkbenchBridgeExamples >> anOperationThatStillOwnsAProcessThatRunsIsRepairedOnlyByItsUndo [
	"An operation interrupted by an image restart while it owned a process that still runs: its pending undo stops that process. Plan again and Accept as is are refused while the process runs, since either, once done, would leave it with no row to reach it from; its Undo stops it and repairs the operation."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.2 agent-workbench/rule-7 Plan again and Accept as is are refused while the operation still owns a process that runs: only its Undo, which stops it, repairs it'>
	| aWorkSession aProcessService aHelper isWaiting anOperation aReadBack aText anUndo |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	self inTheBackground: aWorkSession system.
	aProcessService := aWorkSession system host processes.
	aHelper := aProcessService newProcess: #long command: nil.
	isWaiting := false.
	anOperation := GtLExampleStepsPlanner
			submit: #refreshConfiguration
			in: aWorkSession
			steps: [ :aPlanner | 
				aPlanner addStep: 'Own a helper' do: [ :aStep | aStep own: aHelper identity ].
				aPlanner
					addStep: 'Wait for the restart'
					do: [ :aStep | 
						isWaiting := true.
						aStep
							waitFor: 'the restart'
							until: [ false ]
							timeout: 30 seconds ] ].
	self waitUntil: [ isWaiting ].
	self restartTheImageOf: aWorkSession workbench.
	self waitForTheEndOf: anOperation.
	self waitUntil: [ aWorkSession submissions current isNil ].
	self assert: (aProcessService processes includesKey: aHelper pid).
	aReadBack := aWorkSession operationTarget operations
			detect: [ :each | each id = anOperation id ].
	self assert: aReadBack state equals: #interrupted.
	aText := 'Refresh configuration still owns process ' , aHelper pid printString
			, ': undo it first'.
	self
		assert: (aReadBack planAgainOn: aWorkSession operationTarget) refusal
		equals: aText.
	self
		assert: (aReadBack planAcceptAsIsOn: aWorkSession operationTarget) refusal
		equals: aText.
	anUndo := aWorkSession workbench operationEnvironment runner
			submit: (aReadBack planUndoOn: aWorkSession operationTarget).
	self waitForTheEndOf: anUndo.
	self assert: anUndo isDone description: [ anUndo summary ].
	self assert: (aProcessService processes includesKey: aHelper pid) not.
	^ anUndo
]

{ #category : 'examples' }
GtLWorkbenchBridgeExamples >> anOwnedProcessOfAFailedOperationIsStoppedByItsUndo [
	"A process that a workbench step owns gets the core's process.stopTree undo (GtLStopProcessTreeAction), journaled when the step owns it: when the operation fails, the undo stops the process's tree, and the step's undo says so."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-7 a process a workbench step owns has the core process.stopTree undo, which stops it when the operation fails'>
	| aWorkSession aProcessService aHelper anOperation |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aProcessService := aWorkSession system host processes.
	aHelper := aProcessService newProcess: #long command: nil.
	anOperation := GtLExampleStepsPlanner
			submit: #refreshConfiguration
			in: aWorkSession
			steps: [ :aPlanner | 
				aPlanner addStep: 'Own a helper' do: [ :aStep | aStep own: aHelper identity ].
				aPlanner addStep: 'Break' do: [ :aStep | self error: 'the helper broke' ] ].
	self assert: anOperation isFailed.
	self assert: (anOperation stepRuns first undoText includesSubstring: '(done)').
	self assert: anOperation pendingUndo actions isEmpty.
	self assert: (aProcessService processes includesKey: aHelper pid) not.
	^ anOperation
]

{ #category : 'examples' }
GtLWorkbenchBridgeExamples >> anOwnedProcessThatEndedBeforeTheFailureLeavesNoUndoPending [
	"The process a step owned ended by itself before the operation failed: the process.stopTree undo finds it gone, is satisfied without signalling anything, and nothing stays pending."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-7 the process.stopTree undo of an owned process that already ended is satisfied, and leaves nothing pending'>
	| aWorkSession aProcessService aHelper anOperation |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aProcessService := aWorkSession system host processes.
	aHelper := aProcessService newProcess: #long command: nil.
	anOperation := GtLExampleStepsPlanner
			submit: #refreshConfiguration
			in: aWorkSession
			steps: [ :aPlanner | 
				aPlanner addStep: 'Own a helper' do: [ :aStep | aStep own: aHelper identity ].
				aPlanner
					addStep: 'The helper ends'
					do: [ :aStep | aProcessService endProcess: aHelper ].
				aPlanner addStep: 'Break' do: [ :aStep | self error: 'the helper broke' ] ].
	self assert: anOperation state equals: #failed.
	self assert: anOperation pendingUndo actions isEmpty.
	self
		assert: (anOperation stepRuns first undoText includesSubstring: 'impossible') not
		description: [ anOperation stepRuns first undoText ].
	self assert: aHelper signals isEmpty.
	^ anOperation
]

{ #category : 'examples' }
GtLWorkbenchBridgeExamples >> anUndoOfACutRefreshKeepsTheReplayOfALaterCutRefresh [
	"Two Refreshes cut at their swaps, the second in the workbench image that read back the first, after one more own change: each carried a file, neither swapped, so the Undo of the first is admitted. It forgets only its own carried file and record; the replay step stays, since changes/sent.json still records the second carry. A third Refresh then carries into a file of its own name, never one an earlier carry had, and swaps in; after that the second Refresh can no longer be undone."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-10.4 the undo of a carry forgets only its own file and record, and removes the replay step only when changes/sent.json then records no file; a later carry never takes the name of an earlier one'>
	| aWorkSession aCut aRow aFirst aSecond anUndo theSent aThird aCarry |
	aWorkSession := GtLWorkbenchLifecycleExamples new
			stoppedWorkSessionWithOwnChanges.
	aCut := self rowAfterARefreshCutAtItsSwap: aWorkSession.
	aRow := aCut key.
	aFirst := aCut value.
	self addAnOwnChangeOfANewVmSessionTo: aRow.
	aSecond := self
			cutAtItsSwap: (aRow newOperation: #refreshImage with: nil)
			in: aRow.
	self assert: aSecond isDone not.
	self
		assert: ((GtLSentChanges in: aRow directory)
				includes: (GtLCarriedWork fileNameOf: aSecond id)).
	anUndo := aRow workbench operationEnvironment runner
			submit: (aFirst planUndoOn: aRow operationTarget).
	self assert: anUndo isDone description: [ anUndo summary ].
	theSent := GtLSentChanges in: aRow directory.
	self assert: (theSent includes: (GtLCarriedWork fileNameOf: aFirst id)) not.
	self
		assert: (aRow directory / 'changes' / (GtLCarriedWork fileNameOf: aFirst id)) exists not.
	self assert: (theSent includes: (GtLCarriedWork fileNameOf: aSecond id)).
	self assert: aRow replaysSentChangesAtStart.
	self
		assert: ((GtLWorkSessionDescriptor readFromDirectory: aRow directory) spec startupSteps
				anySatisfy: [ :each | each appliesSentChanges ]).
	aThird := aRow refreshImage.
	self assert: aThird isDone description: [ aThird summary ].
	aCarry := aThird steps
			detect: [ :each | each label = 'Carry the session''s own work' ].
	self assert: aCarry state equals: #done.
	self
		assert: ((GtLSentChanges in: aRow directory)
				includes: (GtLCarriedWork fileNameOf: aThird id)).
	self
		assert: ((aSecond planUndoOn: aRow operationTarget) refusal
				includesSubstring: 'swapped in a newer image').
	^ anUndo
]

{ #category : 'examples' }
GtLWorkbenchBridgeExamples >> anUndoOfARefreshCutAtItsSwapRemovesImageNew [
	"A Refresh cut at its swap leaves the new image it provisioned in image.new, and runs no end action. The image that ran it forgets that new installation, since the Refresh ended there without its swap. Read back by another workbench image, the Undo of the Refresh removes image.new, the undo of the step that began it; the row stays on its image."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-10.4 the Undo of a Refresh cut before its swap removes image.new, and the work session that ran it forgets the new installation'>
	| aWorkSession aCut aRow aRefresh anUndo |
	aWorkSession := GtLWorkbenchLifecycleExamples new
			stoppedWorkSessionWithOwnChanges.
	aCut := self rowAfterARefreshCutAtItsSwap: aWorkSession.
	aRow := aCut key.
	aRefresh := aCut value.
	self assert: (aRow directory / 'image.new') exists.
	self assert: aWorkSession replacement isNil.
	self assert: aWorkSession installation directory basename equals: 'image'.
	anUndo := aRow workbench operationEnvironment runner
			submit: (aRefresh planUndoOn: aRow operationTarget).
	self assert: anUndo isDone description: [ anUndo summary ].
	self
		assert: (anUndo stepRuns collect: [ :each | each planStep label -> each state ]) asArray
		equals: {'Undo: Forget the carried work' -> #done.
				'Undo: Remove image.new' -> #done}.
	self assert: (aRow directory / 'image.new') exists not.
	self assert: aRow installation directory basename equals: 'image'.
	^ anUndo
]

{ #category : 'examples' }
GtLWorkbenchBridgeExamples >> anUndoOfARefreshIsRefusedOnceALaterRefreshSwappedInItsImage [
	"A Refresh cut at its swap, read back by another workbench image, where a second Refresh runs to its end: the second one's image replays the session's work from its own carried file. The Undo of the first Refresh is refused, since it would undo into an image that is gone; the second carry and the replay step stay. Each carry has a file named by its operation, so no later carry takes a name an earlier one had."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-10.4 the Undo of a Refresh or Update is refused once a later one swapped in a newer image; each carried file is named by the operation that carried it'>
	| aWorkSession aCut aRow aFirst aSecond aPlan theSent |
	aWorkSession := GtLWorkbenchLifecycleExamples new
			stoppedWorkSessionWithOwnChanges.
	aCut := self rowAfterARefreshCutAtItsSwap: aWorkSession.
	aRow := aCut key.
	aFirst := aCut value.
	aSecond := aRow refreshImage.
	self assert: aSecond isDone description: [ aSecond summary ].
	theSent := GtLSentChanges in: aRow directory.
	self assert: (theSent includes: (GtLCarriedWork fileNameOf: aFirst id)).
	self
		assert: (GtLCarriedWork fileNameOf: aSecond id)
				~= (GtLCarriedWork fileNameOf: aFirst id).
	aPlan := aFirst planUndoOn: aRow operationTarget.
	self assert: aPlan refusal notNil.
	self
		assert: (aPlan refusal includesSubstring: 'swapped in a newer image')
		description: [ aPlan refusal ].
	self assert: (aPlan refusal includesSubstring: aSecond id).
	self assert: aRow replaysSentChangesAtStart.
	^ aPlan
]

{ #category : 'examples' }
GtLWorkbenchBridgeExamples >> anotherLeaseHolderNotedSendsTermToTheOwnedProcesses [
	"Another workbench image noted as the lease holder stops this image's operations at once, without undo: the processes they own get TERM, as at a cancel, while an image start signals nothing (aCreateInFlightAtAnImageRestartLeavesItsWorkSessionOpenToTheNextOperation)."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-3 another lease holder noted stops this image''s operations without undo, and their owned processes get TERM'>
	| aWorkSession aProcessService aHelper isWaiting anOperation |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	self inTheBackground: aWorkSession system.
	aProcessService := aWorkSession system host processes.
	aHelper := aProcessService newProcess: #long command: nil.
	isWaiting := false.
	anOperation := GtLExampleStepsPlanner
			submit: #refreshConfiguration
			in: aWorkSession
			steps: [ :aPlanner | 
				aPlanner addStep: 'Own a helper' do: [ :aStep | aStep own: aHelper identity ].
				aPlanner
					addStep: 'Wait for the other holder'
					do: [ :aStep | 
						isWaiting := true.
						aStep
							waitFor: 'the other holder'
							until: [ false ]
							timeout: 30 seconds ] ].
	self waitUntil: [ isWaiting ].
	aWorkSession workbench operationEnvironment
		noteLease: (GtLLeaseReading holder: 'vm-another-workbench' stale: false).
	self waitForTheEndOf: anOperation.
	self assert: anOperation state equals: #abandoned.
	self assert: (aHelper signals includes: 'TERM').
	self assert: anOperation pendingUndo actions notEmpty.
	^ anOperation
]

{ #category : 'examples' }
GtLWorkbenchBridgeExamples >> anotherLeaseHolderSeenByTheMonitorStopsTheOperations [
	"The monitor notes the lease first in each cycle: once another workbench image holds it, this image's operation stops at once, without undo, abandoned with the holder, though it wrote nothing yet that the lease would refuse."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-3 the monitor notes the lease in each cycle, and another holder noted stops this image''s operations at once without undo'>
	| aWorkSession isWaiting anOperation |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	self inTheBackground: aWorkSession system.
	isWaiting := false.
	anOperation := GtLExampleStepsPlanner
			submit: #refreshConfiguration
			in: aWorkSession
			steps: [ :aPlanner | 
				aPlanner
					addStep: 'Wait for the other image'
					do: [ :aStep | 
						isWaiting := true.
						aStep
							waitFor: 'the other image'
							until: [ false ]
							timeout: 30 seconds ] ].
	self waitUntil: [ isWaiting ].
	aWorkSession workbench lease beHeldByAnother.
	aWorkSession workbench monitor probeAll.
	self waitForTheEndOf: anOperation.
	self assert: anOperation state equals: #abandoned.
	self
		assert: (anOperation summary includesSubstring: 'this image lost the lease to ')
		description: [ anOperation summary ].
	^ anOperation
]

{ #category : 'fixtures' }
GtLWorkbenchBridgeExamples >> anotherWorkbenchImageOn: aWorkbench vmSession: aString [
	"A workbench image that never saw what aWorkbench holds in memory: it reads the root, and the monitor's first cycle notes the lease."

	| anOther |
	anOther := GtLWorkbench
			root: aWorkbench layout root
			system: (aWorkbench system copy
					vmSessionId: aString;
					yourself).
	anOther catalog scan.
	anOther noteLease.
	^ anOther
]

{ #category : 'fixtures' }
GtLWorkbenchBridgeExamples >> assertTheInterruptedCreate: aCreate isRepairableIn: aWorkbench [
	"The work session, as read from disk, knows its Create by its own id, which the Create's plan named from the first: interrupted, with the start of the step it was cut at, listed among its operations and journal rows, and repairable on its target."

	| aWorkSession aTarget aReadBack |
	aWorkSession := aWorkbench workSessionNamed: aCreate workSession name.
	aTarget := aWorkSession operationTarget.
	self assert: aTarget id equals: aWorkSession id.
	self assert: aCreate plan targetId equals: aWorkSession id.
	aReadBack := aTarget operations detect: [ :each | each id = aCreate id ].
	self assert: aReadBack state equals: #interrupted.
	self assert: aReadBack plan targetId equals: aWorkSession id.
	self
		assert: (aReadBack steps
				detect: [ :each | each label = 'Wait until the image is ready' ]) stepTrace
				startedAt notNil.
	self
		assert: (aWorkSession operations anySatisfy: [ :each | each id = aCreate id ]).
	self
		assert: (aWorkbench operationEnvironment runner repairRefusalOf: aCreate id on: aTarget)
				isNil.
	self
		assert: (aWorkSession journalRows anySatisfy: [ :each | each operationText = 'create' ]).
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchBridgeExamples >> bothWaysOfPlanningAKindTakeTheSameFromIt [
	"An operation of a work session and the core's planning of its kind (Plan again) take the label, the journal and the running limit from the kind in one place (GtLOperationRegistry>>#describe:): a Start counts in the image running limit, a Delete journals in the workbench's journal."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.2 agent-workbench/rule-4 a kind gives its plans the same label, journal and running limit however they are planned'>
	| aPair aRow aReadBack aPlanAgain aStart theSame aDelete |
	aPair := self aCutStartImageReadBackBy: [ :aRowToSetUp |  ].
	aRow := aPair key.
	aReadBack := aPair value.
	aPlanAgain := aReadBack planAgainOn: aRow operationTarget.
	aStart := (aRow newOperation: #startImage with: nil) plan.
	theSame := [ :aPlan | 
		{aPlan label.
			aPlan journalsInParent.
			aPlan runningLimitName} ].
	self
		assert: (theSame value: aPlanAgain)
		equals: {'Plan again ' , aStart label.
				aStart journalsInParent.
				aStart runningLimitName}.
	self
		assert: (theSame value: aStart)
		equals: {'Start image'.
				false.
				GtLWorkbench imageRunningLimitName}.
	aDelete := (aRow newOperation: #delete with: nil) plan.
	self
		assert: (theSame value: aDelete)
		equals: {'Delete'.
				true.
				nil}.
	^ aPlanAgain
]

{ #category : 'fixtures' }
GtLWorkbenchBridgeExamples >> create: aRequest doingAtItsPortAllocation: aBlock [
	"Runs Create of aRequest; once its folder step allocated the ports (the Beacon signal of the allocation, through the workbench's own Beacon emitter, started as a lease would start it), aBlock runs with the work session's name, inside that step. Answers the Create, or the error it signalled."

	| aWorkbench aMarker aName |
	aWorkbench := aRequest workbench.
	aWorkbench beaconLog startEmitter.
	aMarker := Object new.
	Beacon instance announcer
		when: GtLPortSignal
		do: [ :aSignal | 
			(aSignal origin == aWorkbench
				and: [ aName isNil and: [ aSignal eventName = 'allocated' ] ])
				ifTrue: [ aName := aSignal data at: 'workSession'.
					aBlock value: aName ] ]
		for: aMarker.
	^ [ [ aWorkbench create: aRequest ]
		on: Error
		do: [ :anError | anError return: anError ] ]
		ensure: [ Beacon instance announcer unsubscribe: aMarker ]
]

{ #category : 'fixtures' }
GtLWorkbenchBridgeExamples >> cutAtItsSwap: aRefresh in: aWorkSession [
	"Runs aRefresh (built, not submitted) until its swap starts, where the workbench image quits: its lines end there."

	| aSwap aMarker |
	aRefresh buildSteps.
	aSwap := aRefresh plan steps
			detect: [ :each | each label = 'Swap in the new image' ].
	aMarker := Object new.
	aRefresh announcer
		when: GtLOperationChanged
		do: [ :anAnnouncement | 
			(aRefresh stateOfStep: aSwap) = #running
				ifTrue: [ aRefresh stopAfterRestartBecause: 'the workbench image quits at the swap' ] ]
		for: aMarker.
	[ aWorkSession submissions submit: aRefresh confirmed: nil ]
		ensure: [ aRefresh announcer unsubscribe: aMarker ].
	^ aRefresh
]

{ #category : 'fixtures' }
GtLWorkbenchBridgeExamples >> inTheBackground: aWorkbenchEnvironment [
	"As in the workbench image: operations run in processes of their own, and waits poll in real time."

	aWorkbenchEnvironment
		scheduler: GtLForkingScheduler new;
		poller: (GtLConditionPoller new
				pollInterval: 10 milliSeconds;
				yourself)
]

{ #category : 'examples' }
GtLWorkbenchBridgeExamples >> planAgainOfACutStartImageOwnsTheImageItStarts [
	"Plan again of a cut Start image runs as an operation of the work session, through its submissions: its start step owns the image it spawns, as every Start does, and hands it over at the end, so the work session runs that image and the Start is repaired."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.2 Plan again of a cut Start image is an operation of its work session that owns the image it starts and hands it over'>
	| aPair aRow aReadBack aRepair |
	aPair := self aCutStartImageReadBackBy: [ :aRowToSetUp |  ].
	aRow := aPair key.
	aReadBack := aPair value.
	aRepair := aRow workbench operationEnvironment runner
			submit: (aReadBack planAgainOn: aRow operationTarget).
	self assert: aRepair isDone description: [ aRepair summary ].
	self assert: (aRepair isKindOf: GtLWorkSessionOperation).
	self assert: aRepair workSession == aRow.
	self assert: (aRow operations identityIncludes: aRepair).
	aRow workbench monitor probe: aRow.
	self assert: aRow status state key equals: #running.
	self assert: aRow imageController imageProcess notNil.
	self
		assert: (aRow system host processes processesOfKind: #image) size
		equals: 1.
	self
		assert: (aRow operationTarget operations detect: [ :each | each id = aReadBack id ])
				repairedBy id
		equals: aRepair id.
	^ aRepair
]

{ #category : 'examples - repairs' }
GtLWorkbenchBridgeExamples >> planAgainOfACutStopStopsTheImageAgain [
	"A Stop cut after its first step reads back interrupted. Its image was started again since, so Plan again plans the Stop from fresh facts through its typed planner, its preview asks the admission's rules (the kind's state), and stops the image; the Stop is repaired."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.2 Plan again of a cut Stop plans the Stop again from fresh facts and stops the image'>
	| aWorkSession aStop aStopped aJournal theLines aCut anOther aRow aReadBack aStart aPlan aRepair |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aStop := aWorkSession stopImage.
	self assert: aStop isDone description: [ aStop summary ].
	aStopped := aWorkSession status state key.
	aJournal := aWorkSession directory / 'journal.jsonl'.
	theLines := aJournal contents lines.
	aCut := theLines
			detectIndex: [ :each | 
				| aLine |
				aLine := GtLCanonicalJson read: each.
				(aLine at: 'event') = 'stepEnded'
					and: [ (aLine at: 'step') = 1
							and: [ (aLine at: 'operation' ifAbsent: [ nil ]) = aStop id ] ] ].
	aJournal
		writeStreamDo: [ :aStream | 
			aStream truncate.
			(theLines first: aCut)
				do: [ :each | 
					aStream
						nextPutAll: each;
						lf ] ].
	anOther := self
			anotherWorkbenchImageOn: aWorkSession workbench
			vmSession: 'vm-plan-again-stop'.
	anOther monitor probeAll.
	aRow := anOther workSessionNamed: aWorkSession name.
	aReadBack := aRow operations detect: [ :each | each id = aStop id ].
	self assert: aReadBack state equals: #interrupted.
	self
		assert: (aReadBack repairOrWhyNot: #planAgain) previewRefusal
		equals: (aRow status refusalReasonFor: #stopImage).
	aStart := aRow startImage.
	self assert: aStart isDone description: [ aStart summary ].
	aPlan := aReadBack planAgainOn: aRow operationTarget.
	self assert: aPlan refusal isNil description: [ aPlan refusal ].
	self assert: aPlan label equals: 'Plan again Stop image'.
	aRepair := anOther operationEnvironment runner submit: aPlan.
	self assert: aRepair isDone description: [ aRepair summary ].
	anOther monitor probe: aRow.
	self assert: aRow status state key equals: aStopped.
	self
		assert: (aRow operationTarget operations detect: [ :each | each id = aStop id ])
				repairedBy id
		equals: aRepair id.
	^ aRepair
]

{ #category : 'examples - repairs' }
GtLWorkbenchBridgeExamples >> planAgainOfAKindPlannedFromWhatItWasAskedWithIsRefused [
	"Plan again plans a kind again from what its journal kept. A kind planned from what it was asked with (a prompt, a new name, an answer), which the journal does not keep, refuses Plan again with that reason, through the same planner the operation environment finds for Plan again."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.2 Plan again of a kind planned from what it was asked with, which the journal does not keep, is refused with that reason'>
	| aWorkSession anEnvironment theKinds theRefusals |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	anEnvironment := aWorkSession workbench operationEnvironment.
	theKinds := aWorkSession workbench registry kinds
			select: [ :each | 
				(each plannerClass respondsTo: #plansFromItsArguments)
					and: [ each plannerClass plansFromItsArguments ] ].
	self assert: (theKinds anySatisfy: [ :each | each key = #rename ]).
	theRefusals := theKinds
			collect: [ :each | 
				((anEnvironment plannerAt: each key)
					planFor: Dictionary new
					on: aWorkSession operationTarget) refusal ].
	self
		assert: (theRefusals
				allSatisfy: [ :each | 
					each notNil
						and: [ each
								endsWith: 'is planned from what it was asked with, which its journal does not keep: ask for it again' ] ])
		description: [ theRefusals printString ].
	^ theRefusals
]

{ #category : 'examples - repairs' }
GtLWorkbenchBridgeExamples >> planAgainOfARefreshCutAtItsSwapRunsTheRefreshAgain [
	"A Refresh cut at its swap (the workbench image quit there) reads back interrupted in the next workbench image. Plan again plans the kind again from fresh facts through its typed planner, which the operation environment finds in the registry (GtLWorkbench>>#plannerAt:), with the kind's label, and runs it as a repair: once it ended done, the Refresh is repaired and its Undo is refused."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.2 Plan again of a work session''s kind plans it again through the kind''s typed planner, runs as a repair, and the operation is repaired'>
	| aWorkSession aRefresh aSwapIndex aJournal theLines aCut anOther aRow aReadBack aPlan aRepair |
	aWorkSession := GtLWorkbenchLifecycleExamples new
			stoppedWorkSessionWithOwnChanges.
	aRefresh := aWorkSession refreshImage.
	self assert: aRefresh isDone description: [ aRefresh summary ].
	aSwapIndex := (aRefresh plan steps
			detect: [ :each | each label = 'Swap in the new image' ]) index.
	aJournal := aWorkSession directory / 'journal.jsonl'.
	theLines := aJournal contents lines.
	aCut := theLines
			detectIndex: [ :each | 
				| aLine |
				aLine := GtLCanonicalJson read: each.
				(aLine at: 'event') = 'stepStarted'
					and: [ (aLine at: 'step') = aSwapIndex
							and: [ (aLine at: 'operation' ifAbsent: [ nil ]) = aRefresh id ] ] ].
	aJournal
		writeStreamDo: [ :aStream | 
			aStream truncate.
			(theLines first: aCut)
				do: [ :each | 
					aStream
						nextPutAll: each;
						lf ] ].
	anOther := self
			anotherWorkbenchImageOn: aWorkSession workbench
			vmSession: 'vm-plan-again-refresh'.
	anOther monitor probeAll.
	aRow := anOther workSessionNamed: aWorkSession name.
	aReadBack := aRow operations detect: [ :each | each id = aRefresh id ].
	self assert: aReadBack state equals: #interrupted.
	aPlan := aReadBack planAgainOn: aRow operationTarget.
	self assert: aPlan refusal isNil description: [ aPlan refusal ].
	self assert: aPlan label equals: 'Plan again Refresh image'.
	self assert: aPlan repairs equals: aRefresh id.
	self
		assert: (aPlan steps anySatisfy: [ :each | each label = 'Swap in the new image' ]).
	aRepair := anOther operationEnvironment runner submit: aPlan.
	self assert: aRepair isDone description: [ aRepair summary ].
	self
		assert: (aRow operationTarget operations detect: [ :each | each id = aRefresh id ])
				repairedBy id
		equals: aRepair id.
	self
		assert: ((aRow operations detect: [ :each | each id = aRefresh id ])
				planUndoOn: aRow operationTarget) refusal
		equals: 'Refresh image was repaired by Plan again Refresh image ('
				, aRepair id , ')'.
	^ aRepair
]

{ #category : 'examples' }
GtLWorkbenchBridgeExamples >> planAgainOfAnOperationThatEndedDoneIsRefusedAsItsOtherRepairsAre [
	"Undo, Plan again and Accept as is of an operation that ended done are all refused with the repair rule's reason, each labelled after the operation."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.2 the repairs of an operation that ended done are refused with one reason: it ended done'>
	| aWorkSession aCreate theRepairs |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aCreate := aWorkSession operations detect: [ :each | each kindKey = #create ].
	self assert: aCreate isDone.
	theRepairs := {aWorkSession newUndoOf: aCreate.
			aWorkSession newPlanAgainOf: aCreate.
			aWorkSession newAcceptAsIsOf: aCreate}.
	self
		assert: (theRepairs collect: [ :each | each label ])
		equals: #('Undo Create' 'Plan again Create' 'Accept as is Create').
	self
		assert: (theRepairs collect: [ :each | each planRefusal ])
		equals: (Array new: 3 withAll: 'nothing of Create is left to repair: it ended done').
	^ theRepairs
]

{ #category : 'examples' }
GtLWorkbenchBridgeExamples >> readOnlyOperationsRunWhileAnotherHoldsTheWorkSession [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-9 Debug and Open folder change nothing: they are admitted while another operation holds the work session, count in no epoch and their journal lines carry none'>
	| aWorkSession aStatus isWaiting aRunning anEpoch aDebug aStarted |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aStatus := GtLStartupStatus readFromDirectory: aWorkSession directory.
	aStatus
		step: 'Start MCP server (mcp)'
			state: #failed
			fatal: true
			message: 'port 8300 is taken';
		state: #failed.
	aStatus writeToDirectory: aWorkSession directory.
	aWorkSession workbench monitor probe: aWorkSession.
	self inTheBackground: aWorkSession system.
	isWaiting := false.
	aRunning := GtLExampleStepsPlanner
			submit: #refreshConfiguration
			in: aWorkSession
			steps: [ :aPlanner | 
				aPlanner
					addStep: 'Wait'
					do: [ :aStep | 
						isWaiting := true.
						aStep
							waitFor: 'the example'
							until: [ isWaiting not ]
							timeout: 10 seconds ] ].
	self waitUntil: [ isWaiting ].
	anEpoch := aRunning target epoch.
	aDebug := (aWorkSession workbench registry kindAt: #debugStartup)
			performOn: aWorkSession
			from: BlElement new.
	self assert: (aDebug waitWithin: 10 seconds) kind equals: #done.
	self assert: aDebug plan isReadOnly.
	self assert: aRunning isEnded not.
	self assert: aRunning target epoch equals: anEpoch.
	aStarted := aDebug events detect: [ :each | each name = #started ].
	self assert: (aStarted data includesKey: 'epoch') not.
	self assert: (aWorkSession submitOperation: #refreshConfiguration) isRefused.
	isWaiting := false.
	self assert: (aRunning waitWithin: 10 seconds) kind equals: #done.
	self assert: aRunning target epoch equals: anEpoch + 1.
	^ aDebug
]

{ #category : 'fixtures' }
GtLWorkbenchBridgeExamples >> restartTheImageOf: aWorkbench [
	"What an image start does to a workbench saved in a snapshot: a new VM session, then resetAfterImageStart, then the first cycle of its monitor, which notes the lease."

	aWorkbench system vmSessionId: 'vm-after-restart'.
	aWorkbench resetAfterImageStart.
	aWorkbench noteLease
]

{ #category : 'fixtures' }
GtLWorkbenchBridgeExamples >> rowAfterARefreshCutAtItsSwap: aWorkSession [
	"The work session read back by another workbench image after its Refresh image was cut at its swap; answers the row and the Refresh read back."

	| aRefresh anOther aRow |
	aRefresh := self
			cutAtItsSwap: (aWorkSession newOperation: #refreshImage with: nil)
			in: aWorkSession.
	aWorkSession workbench lease release.
	aWorkSession workbench beaconLog stopWriting.
	anOther := self
			anotherWorkbenchImageOn: aWorkSession workbench
			vmSession: 'vm-after-the-refresh-cut'.
	anOther monitor probeAll.
	aRow := anOther workSessionNamed: aWorkSession name.
	^ aRow -> (aRow operations detect: [ :each | each id = aRefresh id ])
]

{ #category : 'fixtures' }
GtLWorkbenchBridgeExamples >> submit: anOperation to: aWorkSession withExampleRule: aBlock [
	"Submits anOperation through aWorkSession's submissions with aBlock asked as a rule of the runner's admission, after the workbench's rules (GtLWorkbench>>#admissionRules) and before the core's plan refusal: an example's own rule, one that waits or that changes the world at that moment; its answer, nil or a reason, is the rule's. The rule judges only anOperation, and only while this submit runs: the example's workbench is thrown away after it."

	| anAdmission isAsked |
	anAdmission := aWorkSession workbench operationEnvironment runner admission.
	isAsked := true.
	anAdmission
		addRules: {GtLAdmissionRule
					named: 'example rule'
					phase: #unlocked
					question: 'The example''s own rule'
					check: [ :anAttempt | 
						(isAsked and: [ anAttempt operation == anOperation ])
							ifTrue: [ aBlock value ]
							ifFalse: [ nil ] ]}
		ofClient: 'example'.
	^ [ aWorkSession submissions submit: anOperation confirmed: nil ]
		ensure: [ isAsked := false ]
]

{ #category : 'examples' }
GtLWorkbenchBridgeExamples >> theCreateOfAWorkSessionIsARepairableOperationOfItsTarget [
	"Create journals under its work session's id from its first line, the id the request gave when it made the plan: the repair rule matches it by its plan's target id, so a repair of a Create that did not end done is judged on its merits, not refused as one of another target."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.2 a Create is an operation of its work session''s target for the repair rule, under the one id the target has from the Create''s first line'>
	| aWorkSession aCreate aTarget |
	aWorkSession := GtLWorkbenchExamples new cancelStopsTheChildProcess workSession.
	aCreate := aWorkSession operations detect: [ :each | each kindKey = #create ].
	aTarget := aWorkSession operationTarget.
	self assert: aCreate state equals: #cancelled.
	self assert: aTarget id equals: aWorkSession id.
	self assert: aCreate plan targetId equals: aTarget id.
	self
		assert: (aWorkSession workbench operationEnvironment runner
				repairRefusalOf: aCreate id
				on: aTarget)
		equals: nil.
	^ aCreate
]

{ #category : 'examples' }
GtLWorkbenchBridgeExamples >> theImageAnInterruptedStartLaunchedIsNotAChangeNoOperationMade [
	"A Start image is cut by an image start while it waits for its image. The image it launched runs on, and the first probe that sees it is not a change no operation made: an image start forgets the state each work session observed before, and the journal's last lines are the Start's, so the state probed becomes the baseline."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-13 an operation''s own change of state is not an observation; the state it left is the baseline'>
	| aWorkSession aWorkbench aStart |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aWorkbench := aWorkSession workbench.
	self inTheBackground: aWorkbench system.
	aWorkbench monitor probeAll.
	self assert: aWorkSession stateLines baseline equals: #stopped.
	aWorkbench settings at: #imageStartTimeout put: 30 seconds.
	aWorkbench system host processes imageBehavior: #neverReady.
	aStart := aWorkSession startImage.
	self
		waitUntil: [ aStart currentStep notNil
				and: [ aStart currentStep label = 'Wait until the image is ready' ] ].
	self restartTheImageOf: aWorkbench.
	self waitForTheEndOf: aStart.
	self assert: aWorkSession stateLines baseline isNil.
	aWorkSession stateLines observe: #running.
	self assert: aWorkSession observations isEmpty.
	self
		assert: ((aWorkSession journal otherLines last at: 'data') at: 'state')
		equals: 'running'.
	^ aWorkSession journal
]

{ #category : 'examples' }
GtLWorkbenchBridgeExamples >> theWorkbenchListsTheOperationsOfItsWorkSessionsWithTheirRepairs [
	"The workbench's Operations view lists the operations of all its work sessions, each once, newest first (the fixture starts them a minute apart), with the title of its work session; a cut Stop read back interrupted is among them, and a row's menu offers the repairs, as the work session's Operations view does."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.2 the workbench lists the operations of its work sessions, and an operation that did not end done offers its repairs in the menu of its row'>
	| aPair aRow aReadBack aWorkbench theOperations theStarted aView |
	aPair := self aCutStopReadBackOnARunningImage.
	aRow := aPair key.
	aReadBack := aPair value.
	aWorkbench := aRow workbench.
	theOperations := aWorkbench operationsOfWorkSessions asArray.
	aReadBack := theOperations detect: [ :each | each id = aReadBack id ].
	self assert: aReadBack state equals: #interrupted.
	self assert: aReadBack workSession equals: aRow.
	self
		assert: (theOperations collect: [ :each | each id ]) asSet size
		equals: theOperations size.
	self
		assert: (theOperations collect: [ :each | each id ]) asSet
		equals: (aRow operations collect: [ :each | each id ]) asSet.
	theStarted := (theOperations collect: [ :each | each startedAt ])
			reject: [ :each | each isNil ].
	self assert: theStarted asSet size equals: theStarted size.
	self
		assert: theStarted
		equals: (theStarted asSortedCollection: [ :a :b | a >= b ]) asArray.
	aView := aWorkbench gtOperationsFor: GtPhlowView empty.
	self
		assert: ((aView columns detect: [ :each | each title asString = 'Work session' ])
				formatComputation cull: aReadBack) asString
		equals: aRow title.
	self
		assert: (aView contextMenuActions collect: [ :each | each label asString ]) asArray
		equals: #('Undo…' 'Plan again…' 'Accept as is…').
	self assert: (aReadBack repairOrWhyNot: #planAgain) isPlan.
	self
		assert: (aWorkbench operationsOfWorkSessions detect: [ :each | each isDone ])
				isRepairable not.
	^ theOperations
]

{ #category : 'fixtures' }
GtLWorkbenchBridgeExamples >> waitForTheEndOf: anOperation [
	GtLOperationExampleFixtures new waitForTheEndOf: anOperation
]

{ #category : 'fixtures' }
GtLWorkbenchBridgeExamples >> waitUntil: aBlock [
	| aDeadline |
	aDeadline := DateAndTime now + 10 seconds.
	[ aBlock value ] whileFalse: [
		DateAndTime now > aDeadline ifTrue: [ ^ self error: 'the condition did not hold within 10 s' ].
		(Delay forMilliseconds: 10) wait ]
]
