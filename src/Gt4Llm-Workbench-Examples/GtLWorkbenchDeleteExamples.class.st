"
I test Delete, Delete with agent folder and Delete unused: what they remove, through trash, and the work they refuse to lose.

A Delete checks fresh state first (read when the step runs, not the monitor's facts; see {{gtClass:GtLWorkSession}}), then moves the session folder to the root's trash folder (its commit point) and deletes it from there; its plan says what it would lose, and a caller that cannot confirm is refused with that loss. The examples run on a memory workbench with fake processes and cover:
- the plan is made of typed actions with a guard and a commit point, and says what each Delete does with the agent folder ({{gtClass:GtLDeletePlanner}}, {{gtMethod:GtLWorkbenchDeleteExamples>>#deletePlansAreMadeOfTypedActions}})
- a Delete goes through trash, and one whose finish fails leaves its trash entry to the sweep ({{gtMethod:GtLWorkbenchDeleteExamples>>#aDeleteWhoseFinishFailsLeavesItsTrashEntryToTheSweep}})
- the guard refuses a Delete for an image started since the last probe, a launch in progress or a VM started by hand ({{gtMethod:GtLWorkbenchDeleteExamples>>#deleteRefusedWhileTheImageLivesOnFreshState}})
- the image's own Epicea changes, work that exists nowhere else, are listed in the plan and refuse a Delete that cannot be confirmed ({{gtMethod:GtLWorkbenchDeleteExamples>>#deleteUnlessItLosesWorkRefusesWithTheLossItsPlanShows}})
- Delete with agent folder removes the agent folder with its configuration backups
- the last Delete on a user's own agent folder removes only what the workbench wrote there ({{gtMethod:GtLWorkbenchDeleteExamples>>#lastDeleteCleansTheUsersAgentFolder}})
- the workbench journal keeps a line of the deleted work session ({{gtMethod:GtLWorkbenchDeleteExamples>>#deleteLeavesAWorkbenchJournalLine}})
- Delete unused deletes only what nobody used since a date ({{gtMethod:GtLWorkbenchDeleteExamples>>#deleteUnusedSinceKeepsARecentlyUsedWorkSession}})

{{gtExample:GtLWorkbenchDeleteExamples>>#deleteOfASessionWithOwnChangesListsThem|codeExpanded=false|previewExpanded=true|previewHeight=250}}
"
Class {
	#name : 'GtLWorkbenchDeleteExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Operations',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Operations'
}

{ #category : 'examples - delete' }
GtLWorkbenchDeleteExamples >> aConfirmedDeleteLosesOnlyTheWorkItsPlanShowed [
	"A Delete confirmed in the workbench runs and loses the work its plan showed; work that appears after the plan was shown refuses it at its guard, before anything moves."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-6 the delete guards read fresh state: an image started since the last probe stops the delete before anything is moved'>
	| aLossy aDelete aWorkSession aPlan aRepository aRefused |
	aLossy := GtLWorkbenchLifecycleExamples new stoppedWorkSessionWithOwnChanges.
	aDelete := aLossy queue
			submit: (aLossy menuItems detect: [ :each | each key = #delete ]) plan.
	self assert: aDelete isDone description: [ aDelete summary ].
	self assert: aLossy directory exists not.
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aPlan := (aWorkSession menuItems detect: [ :each | each key = #delete ]) plan.
	self assert: aPlan losesWork not.
	aRepository := aWorkSession installation directory / 'pharo-local' / 'iceberg'
			/ 'feenkcom' / 'gtoolkit'.
	(aRepository / '.git') ensureCreateDirectory.
	aWorkSession environment host processes shortOutputs
		at: 'status --porcelain'
		put: ' M src/GtLExample.class.st'.
	aRefused := aWorkSession queue submit: aPlan.
	self assert: aRefused isFailed.
	self assert: aRefused failedStep label equals: 'Check guards'.
	self
		assert: (aRefused reason
				includesSubstring: 'it would lose work that the plan did not show: pharo-local/iceberg/feenkcom/gtoolkit has uncommitted changes').
	self assert: aWorkSession directory exists.
	^ aRefused
]

{ #category : 'examples' }
GtLWorkbenchDeleteExamples >> aDeleteMakesItsFileChangesThroughTheWorkbenchsHost [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-7 the workbench''s steps change files through the workbench''s host, as its processes: a Delete''s trash marker, its move to trash and its deletes are changes of the host, which the fake host lists and a read-only host refuses'>
	| aWorkSession aWorkbench aHost aDirectory theBefore theChanges aRename |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aWorkbench := aWorkSession workbench.
	aHost := aWorkbench environment host.
	aDirectory := aWorkSession directory.
	theBefore := aHost changes size.
	self assert: aWorkSession delete isDone.
	theChanges := aHost changes allButFirst: theBefore.
	aRename := theChanges
			detect: [ :each | 
				(each at: 'intent') = 'rename'
					and: [ ((each at: 'native') indexOfSubCollection: aDirectory fullName) > 0 ] ]
			ifNone: [ nil ].
	self assert: aRename notNil.
	self
		assert: ((aRename at: 'native')
				indexOfSubCollection: aWorkbench layout trashDirectory fullName) > 0.
	self
		assert: (theChanges
				anySatisfy: [ :each | 
					(each at: 'intent') = 'replaceFile'
						and: [ ((each at: 'native') indexOfSubCollection: GtLTrashEntry markerName) > 0 ] ]).
	self
		assert: (theChanges
				anySatisfy: [ :each | 
					(each at: 'intent') = 'deleteTree'
						and: [ ((each at: 'native')
								indexOfSubCollection: aWorkbench layout trashDirectory fullName) > 0 ] ]).
	self assert: aDirectory exists not.
	self
		assert: ([ (GtLTrashEntry
				on: aWorkbench layout trashDirectory / 'x'
				host: aHost asReadOnly) unmark.
			false ]
				on: GtLSideEffectWhilePlanning
				do: [ :aRefusal | aRefusal return: true ]).
	^ theChanges
]

{ #category : 'examples - plan' }
GtLWorkbenchDeleteExamples >> aDeleteOnAHostThatCannotDeleteIsRefusedWhenItsPlanIsMade [
	"Each step of Delete names the host's intent deleteSession: a host that has not built it refuses the plan when it is made, with its text, before anything is submitted."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.7 a host that has not built deleting a work session refuses Delete with its text when the plan is made, and nothing runs'>
	| aWorkSession aMacHost aPlan |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aMacHost := aWorkSession environment host.
	aWorkSession environment
		host: (GtLFakeHost
				on: GtLHost windows
				processes: aWorkSession environment host processes).
	[ aPlan := (aWorkSession menuItems detect: [ :each | each key = #delete ]) plan ]
		ensure: [ aWorkSession environment host: aMacHost ].
	self assert: aPlan isPending.
	self
		assert: aPlan plan refusal
		equals: 'Deleting a work session is not built for Windows yet: it needs process identity, detaching and tree termination'.
	self assert: aWorkSession directory exists.
	^ aPlan
]

{ #category : 'examples - plan' }
GtLWorkbenchDeleteExamples >> aDeleteThatFailsBeforeItsCommitPointWritesItsJournalAgain [
	"The journal closes before the folder moves; a Delete that fails at the move undoes that close, so the work session's journal is written again."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-24 agent-workbench/rule-13 a Delete that stops before its commit point leaves the work session''s journal written again'>
	| aWorkSession aWorkbench aDelete |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aWorkbench := aWorkSession workbench.
	aWorkbench layout trashDirectory
		writeStreamDo: [ :aStream | aStream nextPutAll: 'a file where the trash folder should be' ].
	aDelete := aWorkSession delete.
	self assert: aDelete isFailed.
	self assert: aDelete failedStep label equals: 'Move the folder to trash'.
	self assert: aWorkSession journal isClosed not.
	self assert: aWorkSession directory exists.
	self assert: (aWorkbench workSessions includes: aWorkSession).
	aWorkSession journal
		appendOther: 'baseline'
		time: DateAndTime now
		data: Dictionary new.
	self assert: (aWorkSession journal lines last at: 'event') equals: 'baseline'.
	^ aDelete
]

{ #category : 'examples - delete' }
GtLWorkbenchDeleteExamples >> aDeleteWhoseFinishFailsLeavesItsTrashEntryToTheSweep [
	"After the commit point a Delete only cleans up. When a step there fails, the Delete's end marks its trash entry interrupted, so the next trash sweep finishes it instead of taking it for a move still running."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 agent-workbench/rule-13 after its commit point (the rename to trash) a delete only finishes; a delete interrupted there is finished at the next activation by the trash sweep, from the descriptor and the marker that moved with the folder'>
	| aWorkSession aWorkbench aTrustFile aDelete theEntries |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aWorkbench := aWorkSession workbench.
	aTrustFile := aWorkSession agentHome / '.claude.json'.
	aTrustFile ensureDelete.
	aTrustFile writeStreamDo: [ :aStream | aStream nextPutAll: '{ not json' ].
	aDelete := aWorkSession delete.
	self assert: aDelete isFailed.
	self assert: aDelete failedStep label equals: 'Remove trust'.
	self assert: (aWorkbench workSessions includes: aWorkSession) not.
	theEntries := aWorkbench layout trashDirectory children.
	self assert: theEntries size equals: 1.
	self
		assert: ((GtLTrashEntry on: theEntries first host: aWorkbench environment host)
				markerContents at: 'state')
		equals: 'interrupted'.
	aTrustFile ensureDelete.
	aTrustFile writeStreamDo: [ :aStream | aStream nextPutAll: '{}' ].
	self assert: aWorkbench sweepTrash isEmpty.
	self assert: aWorkbench layout trashDirectory children isEmpty.
	^ aDelete
]

{ #category : 'examples' }
GtLWorkbenchDeleteExamples >> aDeleteWhosePlanCannotBeMadeIsRefusedWithTheReason [
	"A Delete whose plan cannot be made loses nothing it showed, so a caller that cannot confirm is refused, and the refusal keeps why the plan could not be made."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.7 a Delete that cannot be planned is refused with the reason, and nothing is deleted'>
	| aWorkSession aDelete aRefusal |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aDelete := GtLExampleStepsPlanner
			operationOf: #delete
			in: aWorkSession
			steps: [ :aPlanner | self error: 'the example''s plan cannot be made' ].
	aDelete buildStepsToSubmit.
	self assert: aDelete steps isEmpty.
	aRefusal := aDelete refusalWithoutConfirmation.
	self
		assert: aRefusal
		equals: 'its plan could not be made: the example''s plan cannot be made'.
	self assert: aWorkSession directory exists.
	^ aRefusal
]

{ #category : 'examples' }
GtLWorkbenchDeleteExamples >> aWorkSessionCancelledInItsDownloadIsDeleted [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.7 agent-workbench/client-3.8 a work session whose creation was cancelled while its release downloaded has no installation folder yet, and Delete removes it'>
	| aWorkbench aCreate aWorkSession aDelete |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkbench environment host processes downloadProgram
		checksumBehavior: #cancelledInTheDownload.
	aCreate := GtLWorkbenchDownloadExamples new releaseCreateIn: aWorkbench.
	self assert: aCreate isCancelled.
	aWorkSession := aCreate workSession.
	self assert: aWorkSession installation directory exists not.
	aDelete := aWorkSession delete.
	self assert: aDelete isDone description: [ aDelete summary ].
	self assert: aWorkSession directory exists not.
	^ aDelete
]

{ #category : 'examples - delete' }
GtLWorkbenchDeleteExamples >> deleteGoesThroughTrash [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 delete: guards, then the folder is renamed to trash/<name>-<operation id>, then deleted with the monitor''s measurements of it; a late writer (the monitor, an operation) cannot bring the folder back'>
	| aWorkSession aWorkbench aDirectory aDelete aMeasurements |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aWorkbench := aWorkSession workbench.
	aDirectory := aWorkSession directory.
	aMeasurements := (aWorkbench monitor measurementsDirectoryOf: aWorkSession)
			ensureCreateDirectory.
	aMeasurements / 'disk.txt'
		writeStreamDo: [ :aStream | aStream nextPutAll: '42' ].
	aDelete := aWorkSession delete.
	self assert: aDelete isDone description: [ aDelete summary ].
	self
		assert: (aDelete steps collect: [ :each | each label ]) asArray
		equals: #('Check guards' 'Close the journal' 'Keep the Beacon files' 'Move the folder to trash' 'Remove trust' 'Agent folder' 'Delete the trashed folder').
	self
		assert: ((aDelete steps detect: [ :each | each label = 'Move the folder to trash' ])
				message includesSubstring: 'trash/' , aWorkSession name , '-' , aDelete id).
	self assert: aDirectory exists not.
	self assert: aMeasurements exists not.
	self assert: aWorkbench layout trashDirectory children isEmpty.
	aWorkSession writeDescriptor.
	self assert: aDirectory exists not.
	self assert: aWorkbench refresh isEmpty.
	^ aDelete
]

{ #category : 'examples' }
GtLWorkbenchDeleteExamples >> deleteLeavesAWorkbenchJournalLine [
	"A deleted work session's journal goes with its folder; Delete journals in the workbench target's journal, and its started line keeps, in its plan's request, which work session, its title and how its last operation ended, and who asked."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-24 a deleted work session''s journal goes with its folder, so the workbench journal keeps the delete: which work session, its title, how its last operation ended and who asked; the workbench Journal shows it'>
	| aWorkSession aWorkbench aName aLine aRequest thePlans |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aWorkbench := aWorkSession workbench.
	aName := aWorkSession name.
	aWorkSession queue
		submit: ((aWorkSession menuItems detect: [ :each | each key = #delete ]) plan
				requestedBy: 'actions menu';
				yourself).
	self assert: aWorkbench workSessions isEmpty.
	aLine := aWorkbench journalLines
			detect: [ :each | 
				(each value at: 'event') = 'started'
					and: [ (((each value at: 'data') at: 'plan') at: 'kind') = 'delete' ] ].
	self assert: aLine key equals: aName.
	aRequest := ((aLine value at: 'data') at: 'plan') at: 'request'.
	self assert: (aRequest at: 'workSession') equals: aName.
	self assert: (aRequest at: 'title') equals: aWorkSession title.
	self assert: (aRequest at: 'lastOutcome') equals: 'Stop image done'.
	self assert: ((aLine value at: 'data') at: 'requester') equals: 'actions menu'.
	thePlans := GtLWorkbenchJournalLineRow
			plansIn: (aWorkbench journalLines collect: [ :each | each value ]).
	self
		assert: (GtLWorkbenchJournalLineRow
				whatOf: aLine value
				plan: (thePlans at: (aLine value at: 'operation')))
		equals: 'asked by actions menu; 7 steps; its last operation: Stop image done'.
	^ aLine
]

{ #category : 'examples - delete' }
GtLWorkbenchDeleteExamples >> deleteOfASessionWithOwnChangesListsThem [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 the agent image''s own Epicea changes exist only in its Epicea stores: the Delete plan says how many it loses and the MCP Delete refuses'>
	| aWorkSession aPlan aStepLosingWork aTools aCall |
	aWorkSession := GtLWorkbenchLifecycleExamples new
			stoppedWorkSessionWithOwnChanges.
	aPlan := (aWorkSession menuItems detect: [ :each | each key = #delete ]) plan.
	aStepLosingWork := aPlan steps
			detect: [ :each | each losesWork ]
			ifNone: [ nil ].
	self assert: aStepLosingWork notNil.
	self
		assert: (aStepLosingWork intent
				includesSubstring: '3 own Epicea changes (kept only in this image''s Epicea stores)').
	aTools := GtLWorkbenchToolsExamples new.
	aCall := aTools
			call: (GtLDeleteWorkSessionTool deleteOne workbench: aWorkSession workbench)
			with: {'workSessionId' -> aWorkSession id} asDictionary.
	self assert: aCall result isGtLlmErrorResult.
	self
		assert: ((aTools jsonOf: aCall) at: 'errorMessage')
		equals: 'Delete refused: it would lose work that exists nowhere else: 3 own Epicea changes (kept only in this image''s Epicea stores)'.
	self assert: aWorkSession directory exists.
	^ aPlan
]

{ #category : 'examples - plan' }
GtLWorkbenchDeleteExamples >> deletePlansAreMadeOfTypedActions [
	"Both Deletes are planned by their kind's typed planner: every step is a typed action, so the plan is data, and the step that deletes the trashed folder names the folder the move gives as its output."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 the plan of Delete says which step only checks and after which step the work session is gone, before it runs'>
	| aWorkSession thePlans theTypes aSteps |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	thePlans := #(#delete #deleteWithAgentFolder)
			collect: [ :aKey | (aWorkSession menuItems detect: [ :each | each key = aKey ]) plan plan ].
	theTypes := thePlans
			collect: [ :aPlan | (aPlan steps collect: [ :each | each action class jsonType ]) asArray ].
	self
		assert: theTypes first
		equals: #('session.checkDeletable' 'journal.close' 'session.keepBeaconFiles' 'session.moveToTrash' 'agent.removeTrust' 'agent.cleanFolder' 'session.deleteTrashedFolder').
	self
		assert: theTypes last
		equals: #('session.checkDeletable' 'journal.close' 'session.keepBeaconFiles' 'session.moveToTrash' 'agent.removeTrust' 'agent.deleteFolder' 'session.deleteTrashedFolder').
	self assert: (thePlans allSatisfy: [ :each | each isSerialisable ]).
	aSteps := thePlans first steps.
	self assert: ((aSteps last action at: #trashed) isKindOf: GtLOutputReference).
	self
		assert: (aSteps last action at: #trashed) stepIndex
		equals: (aSteps detect: [ :each | each isCommitPoint ]) index.
	self
		assert: (aWorkSession workbench registry kindAt: #deleteWithAgentFolder) plannerClass
		equals: GtLDeleteWithAgentFolderPlanner.
	^ thePlans
]

{ #category : 'examples - delete' }
GtLWorkbenchDeleteExamples >> deleteRefusedWhileTheImageLivesOnFreshState [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-6 the delete guards read fresh state: an image started since the last probe stops the delete before anything is moved'>
	| aWorkSession aProcessService aDelete |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aProcessService := aWorkSession environment host processes.
	aProcessService spawnDetached: aWorkSession imageCommand.
	self assert: (aWorkSession status allows: #delete).
	aDelete := aWorkSession delete.
	self assert: aDelete isFailed.
	self assert: aDelete failedStep label equals: 'Check guards'.
	self assert: aWorkSession directory exists.
	self assert: (aWorkSession workbench workSessions includes: aWorkSession).
	^ aDelete
]

{ #category : 'examples - delete' }
GtLWorkbenchDeleteExamples >> deleteUnlessItLosesWorkRefusesWithTheLossItsPlanShows [
	"A caller that cannot confirm gets the plan's own loss as its refusal: the Delete planner reads the work that exists nowhere else when it plans, the guard holds it, and the move to trash is marked as losing it."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 the agent image''s own Epicea changes exist only in its Epicea stores: the Delete plan says how many it loses and the MCP Delete refuses'>
	| aWorkSession aDelete aLoss |
	aWorkSession := GtLWorkbenchLifecycleExamples new
			stoppedWorkSessionWithOwnChanges.
	aDelete := aWorkSession deleteUnlessItLosesWork.
	self assert: aDelete isRefused.
	aLoss := (aDelete plan steps detect: [ :each | each losesWork notNil ])
			losesWork.
	self
		assert: aLoss
		equals: '3 own Epicea changes (kept only in this image''s Epicea stores)'.
	self
		assert: aDelete refusalReason
		equals: 'it would lose work that exists nowhere else: ' , aLoss.
	self assert: (aDelete plan steps first action at: #shownLoss) equals: {aLoss}.
	self assert: aWorkSession directory exists.
	^ aDelete
]

{ #category : 'examples' }
GtLWorkbenchDeleteExamples >> deleteUnusedSinceKeepsARecentlyUsedWorkSession [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-13.3 deleteUnusedSince: deletes what nobody used since the date: a stopped work session created long ago but whose agent ran recently stays'>
	| aWorkSession aWorkbench aLaunched anOperation theOperations |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aWorkbench := aWorkSession workbench.
	aWorkbench environment clock advance: 2 hours.
	self assert: aWorkSession startImage isDone.
	aLaunched := aWorkSession
			launch: (GtLAgentLaunch newConversationWith: 'One more question').
	self assert: aLaunched isDone description: [ aLaunched summary ].
	self assert: aWorkSession shutdown isDone.
	self assert: (aWorkSession status allows: #delete).
	self assert: aWorkSession lastUsed equals: aWorkSession created + 2 hours.
	anOperation := aWorkbench deleteUnusedSince: aWorkSession created + 1 hour.
	self assert: anOperation isDone.
	self assert: anOperation plan steps isEmpty.
	self assert: aWorkSession directory exists.
	anOperation := aWorkbench deleteUnusedSince: aWorkSession lastUsed + 1 minute.
	theOperations := aWorkbench childOperationsOf: anOperation.
	self assert: theOperations size equals: 1.
	self
		assert: theOperations first isDone
		description: [ theOperations first summary ].
	^ theOperations
]

{ #category : 'work sessions' }
GtLWorkbenchDeleteExamples >> deleteWhileLaunchingIsRefused [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-4 agent-workbench/rule-14 delete during a launch is refused (busy)'>
	| aWorkSession aScheduler aLaunch aDelete |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aScheduler := GtLSteppedScheduler new.
	aWorkSession environment scheduler: aScheduler.
	aLaunch := aWorkSession startImage.
	self assert: aWorkSession isBusy.
	aDelete := aWorkSession delete.
	self assert: aDelete isRefused.
	self assert: (aDelete summary includesSubstring: 'busy with Start image').
	aScheduler runNext.
	self assert: aLaunch isDone.
	self assert: aWorkSession isBusy not.
	^ aDelete
]

{ #category : 'examples - configuration' }
GtLWorkbenchDeleteExamples >> deleteWithAgentFolderRemovesItsConfigurationBackups [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-6.2 agent-workbench/request-7.2 Delete with agent folder deletes the configuration backups next to the agent folder with it; nothing of the agent folder is left behind'>
	| aWorkbench aWorkSession aFolder aBackup aDelete |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkSession := (aWorkbench create: (GtLWorkbenchExamples new requestIn: aWorkbench)) workSession.
	aFolder := aWorkSession agentFolder.
	aBackup := aFolder backupsDirectory / 'configuration-1' / 'CLAUDE.md'.
	aBackup parent ensureCreateDirectory.
	aBackup writeStreamDo: [ :aStream | aStream nextPutAll: '# old' ].
	self assert: aWorkSession stopAgent isDone.
	self assert: aWorkSession stopImage isDone.
	aDelete := aWorkSession deleteWithAgentFolder.
	self assert: aDelete isDone description: [ aDelete summary ].
	self assert: aFolder directory exists not.
	self assert: aFolder backupsDirectory exists not.
	^ aDelete
]

{ #category : 'examples - operations' }
GtLWorkbenchDeleteExamples >> deletedUnusedWorkSessions [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-13.3 agent-workbench/rule-14 deleteUnusedSince: deletes only work sessions whose gate allows Delete and that nobody used since the date'>
	| aWorkSession aWorkbench anOperation theOperations |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aWorkbench := aWorkSession workbench.
	self
		assert: (aWorkbench
				childOperationsOf: (aWorkbench deleteUnusedSince: aWorkSession created))
				isEmpty.
	anOperation := aWorkbench deleteUnusedSince: aWorkSession created + 1 minute.
	self assert: anOperation isDone description: [ anOperation summary ].
	self assert: anOperation target id equals: 'workbench'.
	theOperations := aWorkbench childOperationsOf: anOperation.
	self assert: theOperations size equals: 1.
	self
		assert: theOperations first isDone
		description: [ theOperations first summary ].
	self assert: theOperations first parentId equals: anOperation id.
	self assert: aWorkSession directory exists not.
	self assert: aWorkbench workSessions isEmpty.
	^ theOperations
]

{ #category : 'work sessions' }
GtLWorkbenchDeleteExamples >> deletedWorkSession [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 agent-workbench/client-3.10 delete with the agent folder: files, trust and ports go, nothing else'>
	| aWorkSession aWorkbench aSessionDirectory anAgentDirectory aTrustFile |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aWorkbench := aWorkSession workbench.
	aSessionDirectory := aWorkSession directory.
	anAgentDirectory := aWorkSession agentFolder directory.
	aTrustFile := GtLClaudeTrustFile on: aWorkSession agentHome / '.claude.json'.
	self assert: (aTrustFile isTrusted: anAgentDirectory).
	self assert: aWorkSession deleteWithAgentFolder isDone.
	self assert: aSessionDirectory exists not.
	self assert: anAgentDirectory exists not.
	self assert: (aTrustFile isTrusted: anAgentDirectory) not.
	self assert: aWorkbench workSessions isEmpty.
	self assert: aWorkbench portAllocator reservations isEmpty.
	self assert: aWorkbench layout downloadsDirectory exists not.
	^ aWorkbench
]

{ #category : 'examples - delete' }
GtLWorkbenchDeleteExamples >> lastDeleteCleansTheUsersAgentFolder [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-7.2 the last delete of a work session on a user''s own agent folder removes what the manifest lists as ours (our hooks, the manifest) and keeps the user''s files and settings'>
	| aWorkbench aFolder aRequest aWorkSession aDelete theSettings |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aFolder := (aWorkbench layout root parent / 'Claude-8082')
			ensureCreateDirectory.
	aFolder / 'CLAUDE.md'
		writeStreamDo: [ :aStream | aStream nextPutAll: 'My own instructions' ].
	(aFolder / '.claude') ensureCreateDirectory.
	aFolder / '.claude' / 'settings.json'
		writeStreamDo: [ :aStream | aStream nextPutAll: '{"permissions":{"allow":["Bash(ls)"]}}' ].
	aRequest := (GtLWorkbenchExamples new requestIn: aWorkbench)
			title: 'Reuse my folder';
			agentFolderPolicy: (GtLExistingAgentFolderPolicy new path: aFolder fullName);
			yourself.
	aWorkSession := (aWorkbench create: aRequest) workSession.
	self assert: aWorkSession stopAgent isDone.
	self assert: aWorkSession stopImage isDone.
	aDelete := aWorkSession delete.
	self assert: aDelete isDone description: [ aDelete summary ].
	self assert: aFolder exists.
	self assert: (aFolder / 'CLAUDE.md') contents equals: 'My own instructions'.
	theSettings := (GtLAtomicFile on: aFolder / '.claude' / 'settings.json')
			readJson.
	self assert: (theSettings at: 'permissions') notNil.
	self assert: (theSettings includesKey: 'hooks') not.
	self assert: (aFolder / '.gtl-workbench.json') exists not.
	^ aDelete
]

{ #category : 'examples' }
GtLWorkbenchDeleteExamples >> problemRowWithAVmStartedByHandRefusesDelete [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 agent-workbench/client-1.3 a descriptor without a spec is a problem row whose Delete is guarded; without an installation record the folder''s image files are asked from the OS, so a VM started by hand in the old folder refuses the delete'>
	| aWorkbench aDirectory anImage aProcessService aByHand aRow aDelete aSecondDelete |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aDirectory := (aWorkbench layout sessionsDirectory / 'old-one')
			ensureCreateDirectory.
	(GtLAtomicFile on: aDirectory / 'session.json')
		writeJson: (OrderedDictionary new
				at: 'formatVersion' put: GtLWorkSessionDescriptor jsonFormat version;
				at: 'title' put: 'Old session';
				yourself).
	anImage := GtLFakeWorkbenchProcesses
			createInstallationIn: (aDirectory / 'image') ensureCreateDirectory.
	anImage / 'GlamorousToolkit.image'
		writeStreamDo: [ :s | s nextPutAll: 'image' ].
	aProcessService := aWorkbench environment host processes.
	aByHand := GtLCommand
			executable: './GlamorousToolkit.app/Contents/MacOS/GlamorousToolkit-cli'
			arguments: #('GlamorousToolkit.image' '--interactive').
	aByHand workingDirectory: anImage.
	aProcessService imageBehavior: #startupPending.
	aProcessService spawnDetached: aByHand.
	aProcessService imageBehavior: #ready.
	aWorkbench refresh.
	aRow := aWorkbench workSessionNamed: 'old-one'.
	self assert: aRow status state equals: GtLWorkSessionState descriptorProblem.
	self
		assert: aRow status allowedOperations
		equals: #(#delete #openFolder #rename).
	aDelete := aRow delete.
	self assert: aDelete isFailed.
	self
		assert: (aDelete reason includesSubstring: 'the image process is alive').
	self assert: aDirectory exists.
	aProcessService signal: 'TERM' pid: (aProcessService processesOfKind: #image) first pid.
	aSecondDelete := aRow delete.
	self assert: aSecondDelete isDone description: [ aSecondDelete summary ].
	self assert: aDirectory exists not.
	^ aDelete
]

{ #category : 'examples - plan' }
GtLWorkbenchDeleteExamples >> theStepsViewChecksADeleteStepAgainNow [
	"Check now in the Steps view asks a typed step of a Delete again, and writes nothing: after the Delete, its last step would not act, nor would Close the journal, whose target the Delete deleted; that step says what it did."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-6 a step run checks its precondition again now'>
	| aWorkSession aDelete aStep aCount aCheck aClose |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aDelete := aWorkSession delete.
	self assert: aDelete isDone description: [ aDelete summary ].
	aStep := aDelete steps
			detect: [ :each | each label = 'Delete the trashed folder' ].
	self assert: aStep planStep action hasCheck.
	aCount := aDelete events size.
	aCheck := aDelete checkNowOf: aStep.
	self assert: aCheck isSatisfied.
	self
		assert: aCheck reason
		equals: 'the trashed folder and the measurements of the work session are gone'.
	aClose := aDelete steps detect: [ :each | each label = 'Close the journal' ].
	self assert: aClose message equals: 'closed'.
	self assert: (aDelete checkNowOf: aClose) isSatisfied.
	self
		assert: (aDelete checkNowOf: aClose) reason
		equals: 'the journal is closed already'.
	self assert: aDelete events size equals: aCount.
	^ aCheck
]
